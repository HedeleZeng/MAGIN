function R = MAGIN3D(source,target,Options)
%MAGIN3D Coarse-to-fine Gaussian registration for prealigned XYZ data.
%   R = MAGIN3D(M,F) accepts XYZ rows, a pointCloud, a triangulation or
%   a mesh with Vertices and Faces. Split edges are shared by all faces.
%   Optional SourceRegion and TargetRegion are masks in original input order.
%   Use MAGIN_track(R,id) to query a registered vertex through every step.
%   SplitFactor=Inf disables splits. Smooth sets the fraction of a mesh
%   update averaged over edge neighbors. Clouds have no edge connectivity.
%   LocalPasses controls the number of refinements after each field fit.
%   The history stores outer iterations. Inspect R.Stats before interpreting
%   pairings. Nearest-sample matches can be many-to-one.
%   Guidance="auto" uses a reliable CGAL branch pair or spatial matching.
%   "baseline" keeps the original position/normal metric. "spatial" uses
%   XYZ alone for pairing. "sh" adds local spherical harmonics to baseline.
%   "skeleton" requests branch guidance. "hybrid" also adds harmonics.
%   An unavailable or rejected skeleton falls back to spatial matching
%   for auto, skeleton and hybrid. See R.Guidance.Mode and .Reason.
%   Skeletons={S,T} reuses two MAGIN_skeleton outputs, in source-first order.

arguments
    source
    target
    Options.Guidance (1,1) string {mustBeMember(Options.Guidance,...
        ["auto","baseline","spatial","sh","skeleton","hybrid"])} = "auto"
    Options.Skeletons cell = {}
    Options.Executable (1,1) string = ""
    Options.SHWeight (1,1) double {mustBeFinite,mustBeNonnegative} = 2.5
    Options.Iterations (1,1) double {mustBeInteger,mustBePositive} = 10
    Options.SourceRegion = []
    Options.TargetRegion = []
    Options.LocalPasses (1,1) double {mustBeInteger,mustBeNonnegative} = 2
    Options.Smooth (1,1) double {mustBeNonnegative,mustBeLessThanOrEqual(Options.Smooth,1)} = 0.48
    Options.MaxControls (1,1) double {mustBeInteger,mustBePositive} = 240
    Options.Step (1,1) double {mustBePositive,mustBeLessThanOrEqual(Options.Step,1)} = 0.68
    Options.LocalWeight (1,1) double {mustBeNonnegative,mustBeLessThanOrEqual(Options.LocalWeight,1)} = 0.22
    Options.NormalWeight (1,1) double {mustBeFinite,mustBeNonnegative} = 0.65
    Options.SplitFactor (1,1) double {mustBeGreaterThan(Options.SplitFactor,1)} = 2.25
    Options.Verbose (1,1) logical = false
end

%% Read the geometry and compute the scale once in physical units
M = maginInput3(source,Options.SourceRegion);
F = maginInput3(target,Options.TargetRegion);
if ~isempty(Options.Skeletons) && numel(Options.Skeletons)~=2
    error('MAGIN:SkeletonPair','Supply both source and target skeletons.')
end
R.Source = M;
V0 = M.Vertices; T = F.Vertices;
[N,src,h] = maginGeometry3(M);
[NF,tgt] = maginGeometry3(F);
if ~isempty(M.Faces) && ~isempty(F.Faces)
    idx = maginNearest(T,V0,1);
    if sum(N.*NF(idx,:),'all')<0, NF = -NF; end
end
K = Options.Iterations;
G = maginGuidance3(M,F,Options);
guided = any(G.Mode==["skeleton","hybrid"]);
useSH = any(G.Mode==["sh","hybrid"]) && Options.SHWeight>0;
metric = struct('Normal',Options.NormalWeight,'Regions',true,'SourceSH',[],'TargetSH',[]);
if G.Mode=="spatial"
    metric.Normal = 0; metric.Regions = false;
end
if useSH
    G.SHRadius = 3.5*h;
    G.TargetSH = maginHarmonics3(F,G.SHRadius);
    metric.TargetSH = Options.SHWeight*h*G.TargetSH;
end
if guided
    binding = maginBind3(V0,G.Source,G.Target);
    ancestry = speye(size(V0,1));
    R.Binding = binding;
    G.Path = cell(K+1,1);
    [~,G.Path{1}] = maginGuide3(V0,binding,G.Source,G.Target,0);
end
if Options.Verbose, fprintf('Matching: %s  %s\n',G.Mode,G.Reason), end
History = cell(K+1,1); Controls = cell(K,1);
SplitList = cell(K,1);
History{1} = snapshot(M);
stats = zeros(K+1,6);
stats(1,:) = measure(M,T,0,0,0);
rest = V0;
for i = 1:K
    V = M.Vertices;
    if i>1, [N,src] = maginGeometry3(M); end

    %% General deformation, followed by a morphology-weighted local solve
    if useSH
        % Freeze this step's descriptor during the inner rigid passes.
        H = maginHarmonics3(M,G.SHRadius);
        metric.SourceSH = Options.SHWeight*h*H;
        if i==1, G.SourceSH = H; end
    end
    [D,W,feature,err] = maginMatch3(M,F,N,NF,metric,src,tgt,h);
    density = min(1,W/(2*mean(W)));
    score = min(1,0.42*feature+0.40*min(1,err/(2*h))+0.18*density);
    if guided
        [Q,G.Path{i+1}] = maginGuide3(V0,binding,G.Source,G.Target,i/K);
        guide = ancestry*Q;
        weight = ancestry*binding.Weight;
        D = maginBlend3(V,guide,D,N,weight,h,i/K);
        score = min(1,0.70*score+0.40*(ancestry*binding.Strain));
    end
    extent = max(max(V)-min(V));
    maxSites = Options.MaxControls;
    [C,width] = boundedGrid(V,score,W,max(h*4,extent/5),[],ceil(maxSites/3));
    [globalFlow,A] = maginFit(V,D,C,1.05*width,0.02,W,V);
    [L,localWidth] = boundedGrid(V,score,W,max(3*h,extent/8),[0.29 0.56 0.78],maxSites);
    sigma = max(0.9*h,0.86*localWidth);
    [localFlow,B] = maginFit(V,D-globalFlow,L,sigma,0.045,W,V);
    dV = globalFlow+localFlow;

    %% Local rigid adjustment and step control
    if Options.LocalWeight>0
        adjustment = maginLocal3(V,V+D,N,h)-V;
        dV = (1-Options.LocalWeight)*dV+Options.LocalWeight*adjustment;
    end
    % Diffuse displacements along the existing mesh edges. This couples
    % neighbors that move far apart under closest-point matching.
    Q = M.Faces;
    if ~isempty(Q) && Options.Smooth>0
        n = size(V,1);
        adj = sparse(Q(:),reshape(Q(:,[2 3 1]),[],1),1,n,n);
        adj = spones(adj+adj');
        adj = (1-Options.Smooth)*speye(n)+Options.Smooth*spdiags(1./sum(adj,2),0,n,n)*adj;
        dV = adj*dV;
    else
        adj = 1;
    end
    [step,fraction,nRepair] = maginSafe3(V,M.Faces,Options.Step*dV);
    alpha = Options.Step*fraction;
    M.Vertices = V+step;
    Controls{i} = struct('Coarse',C,'Fine',L,'CoarseWidth',1.05*width,...
        'FineWidth',sigma,'Modes',{{A,B}},'Step',alpha,'Score',score,'RepairCount',nRepair);

    % Resolve local shape after the smooth field. Local neighborhood
    % predictions use fresh correspondences after each update.
    localRepair = 0;
    for sub = 1:Options.LocalPasses
        X = M.Vertices;
        [normals,salient] = maginGeometry3(M);
        offset = maginMatch3(M,F,normals,NF,metric,salient,tgt,h);
        if guided, offset = maginBlend3(X,guide,offset,normals,weight,h,i/K); end
        % Use most of the rigid neighborhood motion and a small data
        % term to retain detail without snapping all samples to a neighbor.
        local = maginLocal3(X,X+offset,normals,h)-X;
        correction = adj*(0.82*local+0.18*offset);
        [increment,~,repaired] = maginSafe3(X,M.Faces,Options.Step*correction);
        M.Vertices = X+increment;
        localRepair = localRepair+repaired;
    end
    Controls{i}.LocalRepairCount = localRepair;

    %% Insert new IDs after their parents. Keep the reference coordinates.
    budget = 2*size(V0,1)-size(V,1);
    [M,split] = maginSplit3(M,rest,h,Options.SplitFactor,budget);
    rest(split(:,3),:) = (rest(split(:,1),:)+rest(split(:,2),:))/2;
    if guided && ~isempty(split)
        % New IDs inherit the two parent guides, even across a branch collar.
        ancestry = [ancestry;(ancestry(split(:,1),:)+ancestry(split(:,2),:))/2]; %#ok<AGROW>
    end
    SplitList{i} = split;
    History{i+1} = snapshot(M);
    stats(i+1,:) = measure(M,T,size(L,1),size(split,1),alpha);
    if Options.Verbose
        fprintf('%2d / %d    %d vertices    %d local sites    mean distance %.5g\n',...
            i,K,stats(i+1,1),stats(i+1,3),stats(i+1,5));
    end
end

%% Map every original target sample to a registered ID and virtual origin
[id,residual] = maginNearest(M.Vertices,T(F.InputToVertex,:),1);
origin = rest(id,:);
R.Pairing.TargetToID = id;
R.Pairing.Initial = origin;
R.Pairing.Registered = M.Vertices(id,:);
R.Pairing.Target = T(F.InputToVertex,:);
R.Pairing.Residual = residual;
R.Pairing.Displacement = T(F.InputToVertex,:)-origin;
R.Pairing.SourceInputToID = M.InputToVertex;
R.Pairing.SourceToTarget = F.FirstInput(maginNearest(T,M.Vertices(M.InputToVertex,:),1));
R.Target = F;
R.Options = Options;
R.Guidance = G;
R.History = History;
R.Controls = Controls;
R.SplitList = SplitList;
R.RegisteredV = M.Vertices;
R.RegisteredF = M.Faces;
R.ReferenceV = rest;
[~,best] = min(stats(:,5));
R.BestStep = best-1;
R.Stats = array2table(stats,'VariableNames',{'Vertices','Faces','LocalControls',...
    'Splits','MeanDistance','StepSize'});
end

function [C,width] = boundedGrid(X,score,W,spacing,threshold,budget)
% Grow the cells until the linear solve fits the requested control budget.
for attempt = 1:40
    [C,width] = maginGrid(X,score,W,spacing,threshold);
    if numel(width)<=budget, return, end
    spacing = spacing*max(1.18,(numel(width)/budget)^0.35);
end
% Very small budgets can straddle the center of every refined grid.
[C,width] = maginGrid(X,score,W,spacing,[]);
end

function P = snapshot(M)
P.Vertices = M.Vertices;
P.Faces = M.Faces;
P.ID = (1:size(P.Vertices,1))';
P.LastID = numel(P.ID);
P.u = [];
end

function a = measure(P,T,count,split,step)
[~,d1] = maginNearest(P.Vertices,T,1);
[~,d2] = maginNearest(T,P.Vertices,1);
a = [size(P.Vertices,1),size(P.Faces,1),count,split,(mean(d1)+mean(d2))/2,step];
end
