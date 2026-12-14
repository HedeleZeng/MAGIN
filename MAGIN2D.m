function R = MAGIN2D(source,target,Options)
%MAGIN2D Morphology-adaptive registration of two planar closed outlines.
%   R = MAGIN2D(source,target) takes ordered XY points, logical masks or
%   planar meshes in a common coordinate system. Source comes first.
%   R = MAGIN2D(...,Iterations=72,ElementSize=0.1,Guide="auto")
%   See MAGIN_outline, MAGIN_track and MAGIN_demo.

arguments
    source
    target
    Options.Iterations (1,1) double {mustBeInteger,mustBePositive} = 64
    Options.ElementSize (1,1) double {mustBeFinite,mustBeNonnegative} = 0
    Options.Guide (1,1) string {mustBeMember(Options.Guide,["auto","branches","cyclic"])} = "auto"
    Options.Adaptive (1,1) logical = true
    Options.Remesh (1,1) logical = true
    Options.Lambda (1,1) double {mustBeFinite,mustBePositive} = 0.002
    Options.Verbose (1,1) logical = false
end

%% Source and target morphology
[S,sourceIndex] = MAGIN_outline(source);
[T,targetIndex] = MAGIN_outline(target);
M = maginMorphology(S);
F = maginMorphology(T);
G = maginPair(M,F,Options.Guide);
h = Options.ElementSize;
if h==0
    h = max([max(S)-min(S),max(T)-min(T)])/43;
end
Options.ElementSize = h;
P = maginStart(M,G,h);

%% Keep the actual iterations, including the undeformed mesh at step 0.
K = Options.Iterations;
History = cell(K+1,1);
SplitList = cell(K,1); CollapseList = cell(K,1);
Controls = cell(K,1);
A = zeros(K+1,9);
History{1} = P;
A(1,:) = measure(P,F,0,0,0,0);
t = 0;
for i = 1:K
    % The last few solves reduce remaining registration error at fixed target.
    next = min(1,t+(1-t)/max(1,K-i+1-floor(K/12)));
    [dV,Ctrl] = maginField2(P,G,t,next,h,Options);
    n = numel(P.u);
    % Backtrack before accepting a boundary that folds or touches itself.
    alpha = 1;
    while alpha>=2^-12
        trial = P.Vertices+alpha*dV;
        loop = trial(1:n,:);
        if maginSimple(loop) && sum(loop(:,1).*circshift(loop(:,2),-1)- ...
                loop(:,2).*circshift(loop(:,1),-1))>0
            break
        end
        alpha = alpha/2;
    end
    if alpha<2^-12
        error('MAGIN:Fold','No simple update at iteration %d. Refine the mesh or check the pairing.',i);
    end
    t = t+alpha*(next-t);
    P.Vertices = trial;
    Ctrl.Step = alpha; Ctrl.Progress = t;
    Controls{i} = Ctrl;
    [P,SplitList{i},CollapseList{i}] = maginRemesh(P,G,h,t,Options);
    History{i+1} = P;
    A(i+1,:) = measure(P,F,size(Ctrl.Fine,1),size(SplitList{i},1),size(CollapseList{i},1),t);
    if Options.Verbose
        fprintf('%3d / %d   %4d faces   %3d local controls   mean distance %.4g\n',...
            i,K,A(i+1,2),A(i+1,3),A(i+1,6));
    end
end
R.Options = Options;
R.Source = M; R.Target = F; R.Guide = G;
R.History = History; R.Controls = Controls;
R.SplitList = SplitList; R.CollapseList = CollapseList;
R.RegisteredV = P.Vertices; R.RegisteredF = P.Faces;
R.Stats = array2table(A,'VariableNames',{'Vertices','Faces','LocalControls',...
    'Splits','Retired','MeanDistance','Hausdorff','Area','Progress'});

%% Both directions use the same ordered coordinate. Independent of mesh IDs.
R.Pairing = pair(S,sourceIndex,G.SourceU,T,G.TargetU,P);
R.BackPairing = pair(T,targetIndex,G.TargetU,S,G.SourceU,P);
R.Pairing.Trajectory = zeros(size(S,1),2,K+1);
for i = 1:K+1
    H = History{i};
    R.Pairing.Trajectory(:,:,i) = maginPeriodic(H.u,H.Vertices(1:numel(H.u),:),G.SourceU);
end
R.Pairing.Length = sum(vecnorm(diff(R.Pairing.Trajectory,1,3),2,2),3);
R.Pairing.Chord = vecnorm(R.Pairing.Trajectory(:,:,end)-R.Pairing.Trajectory(:,:,1),2,2);
R.Completed = t>=1-1e-12;
if ~R.Completed
    warning('MAGIN:Incomplete','Continuation stopped at %.1f%%. Check the final fit.',100*t);
end
end

function out = pair(X,idx,u,Y,v,P)
[v,ix] = sort(v);
out.InputIndex = idx;
out.u = u;
out.Input = X;
out.Matched = maginPeriodic(v,Y(ix,:),u);
out.Registered = maginPeriodic(P.u,P.Vertices(1:numel(P.u),:),u);
end

function a = measure(P,F,count,split,retired,t)
loop = P.Vertices(1:numel(P.u),:);
x = maginSample(loop,size(F.Samples,1));
d1 = maginDistance(x,F.Vertices);
d2 = maginDistance(F.Samples,loop);
a = [size(P.Vertices,1) size(P.Faces,1) count split retired ...
    (mean(d1)+mean(d2))/2 max([d1;d2]) polyarea(loop(:,1),loop(:,2)) t];
end
