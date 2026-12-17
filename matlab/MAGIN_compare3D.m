function D = MAGIN_compare3D(shape,Options)
%MAGIN_COMPARE3D Compare tracking and global shape on independent endpoint meshes.
%   D = MAGIN_compare3D("octopus");   % also accepts "mixed" and "Y"
%   D = MAGIN_compare3D("Y",Reextract=true,Intersections=true);
%   D = MAGIN_compare3D("mixed",BSpline="fit");  % external point fitter
%   The two octopus demos include saved B-spline + ICP positions at 28
%   steps. Use BSpline="off" for the four MAGIN runs alone. Reextract and
%   Intersections require CGAL. Individual diagnostics stay in D.Checks.
%   D.Summary compares endpoints. D.Metrics contains one row per state.
arguments
    shape (1,1) string {mustBeMember(shape,["octopus","mixed","Y"])} = "octopus"
    Options.Iterations (1,1) double {mustBeInteger,mustBePositive} = 28
    Options.Reextract (1,1) logical = false
    Options.Intersections (1,1) logical = false
    Options.BSpline (1,1) string {mustBeMember(Options.BSpline,["auto","off","fit"])} = "auto"
    Options.Resolution (1,1) double {mustBeInteger,mustBePositive} = 256
    Options.Executable (1,1) string = ""
end

%% Same shapes, controls, split budget and step count in all MAGIN fits
M = MAGIN_phantom3D(shape,0);
F = MAGIN_phantom3D(shape,1,true);
if Options.Reextract
    S = MAGIN_skeleton(M,Executable=Options.Executable);
    T = MAGIN_skeleton(F,Executable=Options.Executable);
else
    pair = load(fullfile(fileparts(mfilename('fullpath')),'data',shape+".mat"),'S','T');
    S = pair.S; T = pair.T;
    % Keep the exact triangulations used by CGAL across Qhull versions.
    % Guard against stale data if a synthetic shape is edited locally.
    assert(isequal(size(S.Vertices),size(M.Vertices)) && ...
        isequal(size(T.Vertices),size(F.Vertices)) && ...
        max(abs(S.Vertices-M.Vertices),[],'all')<1e-9 && ...
        max(abs(T.Vertices-F.Vertices),[],'all')<1e-9,...
        'MAGIN:ExampleGeometry','Example vertices changed. Run with Reextract=true.')
    M.Vertices = S.Vertices; M.Faces = S.Faces;
    F.Vertices = T.Vertices; F.Faces = T.Faces;
end
K = Options.Iterations;
D.Shape = shape;
D.Source = M; D.Target = F;
methods = ["Baseline";"SH";"Skeleton";"Hybrid"];
for j = 1:numel(methods)
    mode = lower(methods(j));
    args = {};
    if j>2, args = {S,T}; end
    R = MAGIN3D(M,F,Guidance=mode,Skeletons=args,Iterations=K);
    if R.Guidance.Mode~=mode
        error('MAGIN:ComparisonMode','Cannot report %s. %s',mode,R.Guidance.Reason)
    end
    D.(methods(j)) = R;
end

% Precomputed B-spline positions always refer to the exact saved endpoints.
if Options.BSpline=="fit" || (Options.BSpline=="auto" && shape~="Y" && K==28)
    D.BSpline = maginBSpline3(M,F,shape,K,Options.BSpline=="fit");
    methods(end+1,1) = "BSpline";
end
D.Bounds = [min([M.Vertices;F.Vertices]);max([M.Vertices;F.Vertices])];
D.Resolution = Options.Resolution;

%% Create the reference only after all fits. Its IDs never enter pairing.
[~,branch,tips,u] = MAGIN_phantom3D(shape,0);
n = size(M.Vertices,1);
truth = zeros(n,3,K+1);
for k = 0:K
    P = MAGIN_phantom3D(shape,k/K);
    truth(:,:,k+1) = P.Vertices;
end
D.Truth = truth;
D.Tips = tips;
if shape=="mixed", D.Growing = mod(branch(tips),2)==1; end
[reference,len] = uniformPaths(truth);
D.Points = table((1:n)',branch,u,len,'VariableNames',{'ID','Branch','Fraction','LengthRef'});
D.Frames = table((0:K)','VariableNames',{'Step'});
results = zeros(numel(methods),8);
for j = 1:numel(methods)
    name = methods(j);
    R = D.(name);
    A = zeros(size(truth));
    for k = 1:K+1
        A(:,:,k) = R.History{k}.Vertices(1:n,:);
    end
    [path,len] = uniformPaths(A);
    err = reshape(vecnorm(A-truth,2,2),n,[]);
    pathError = sqrt(mean(sum((path-reference).^2,2),3));
    D.Points.("End"+name) = err(:,end);
    D.Points.("Path"+name) = pathError;
    D.Points.("Length"+name) = len;
    D.Frames.("ID"+name) = mean(err,1)';
    D.Frames.("Tips"+name) = mean(err(tips,:),1)';
    if shape=="mixed"
        D.Frames.("GrowthTips"+name) = mean(err(tips(D.Growing),:),1)';
        D.Frames.("RegressionTips"+name) = mean(err(tips(~D.Growing),:),1)';
    end
    [scores,D.VoxelSize] = MAGIN_metrics3D(R.History,F,Bounds=D.Bounds,Resolution=Options.Resolution);
    D.Metrics.(name) = scores;
    D.Frames.("Distance"+name) = scores.Chamfer; % legacy frame column
    C = MAGIN_check3D(R,Intersections=Options.Intersections,Executable=Options.Executable);
    assert(all(C.ClosedOrientedEdges & C.Euler==2 & C.MinArea>0),'MAGIN:Topology',...
        'Inconsistent surface in the %s run.',name)
    D.Checks.(name) = C;
    results(j,:) = [mean(err(:,end)) mean(pathError) mean(err(tips,end))...
        scores{end,:} size(R.RegisteredV,1)-n min(C.MinAngleDeg)];
end
D.Summary = array2table(results,'RowNames',cellstr(methods),'VariableNames',...
    {'IDEnd','PathRMS','TipEnd','Hausdorff','Chamfer','Dice3D','Splits','MinAngleDeg'});
disp(D.Summary)
end

function [P,len] = uniformPaths(X)
% Sample every trajectory at 33 positions of equal normalized arclength.
% Stationary IDs keep their initial position. Repeated locations are valid.
n = size(X,1);
s = [zeros(n,1) cumsum(reshape(vecnorm(diff(X,1,3),2,2),n,[]),2)];
len = s(:,end);
P = zeros(n,3,33);
for j = 1:n
    [d,keep] = unique(s(j,:),'stable');
    if isscalar(d)
        P(j,:,:) = repmat(X(j,:,1),1,1,33);
    else
        V = reshape(X(j,:,keep),3,[])';
        v = interp1(d,V,linspace(0,len(j),33)','linear');
        P(j,:,:) = permute(v,[3 2 1]);
    end
end
end
