function Report = validate_zenodo(file,pairs,outputFile)
%VALIDATE_ZENODO Check registration on the saved, prealigned mesh pairs.
%   addpath('examples')
%   T = validate_zenodo('Sample_workspace.mat',1)             % one pair
%   T = validate_zenodo('Sample_workspace.mat',[],'run.csv') % all pairs
%   Download MAGIN.zip separately from doi.org/10.5281/zenodo.14957740.
%   This optional example reads surfaceMesh objects and uses knnsearch.
%   It does not rerun segmentation or downstream biological analyses.

arguments
    file (1,1) string
    pairs double {mustBeInteger,mustBePositive} = []
    outputFile (1,1) string = ""
end
W = load(file,'SplitedMesh','RegMesh','DeformPS');
shape = [size(W.SplitedMesh,1),size(W.SplitedMesh,2)];
if isempty(pairs), pairs = 1:prod(shape); end
rows = cell(numel(pairs),1);
for j = 1:numel(pairs)
    [i,k] = ind2sub(shape,pairs(j));
    M = W.SplitedMesh{i,k,2};
    F = W.SplitedMesh{i,k,4};
    a = W.DeformPS{i,k,3}>0;
    b = W.DeformPS{i,k,6}>0;
    tic
    R = MAGIN3D(M,F,SourceRegion=a,TargetRegion=b);
    elapsed = toc;

    %% Measure the same sampled distance on all three point sets.
    % Keep the original source row count as a second comparison. New
    % samples alone can reduce a distance to the nearest vertex.
    fixed = double(F.Vertices);
    saved = double(W.RegMesh{i,k,1});
    n = size(M.Vertices,1);
    [initial,~] = distances(double(M.Vertices),fixed);
    [previous,maxPrevious] = distances(saved,fixed);
    [current,maxCurrent] = distances(R.RegisteredV,fixed);
    samePrevious = distances(saved(1:n,:),fixed);
    sameCurrent = distances(R.RegisteredV(R.Pairing.SourceInputToID,:),fixed);

    %% Check that splitting preserves connectivity and midpoint lineage.
    [e0,open0] = topology(R.History{1});
    [e1,open1] = topology(R.History{end});
    assert(e0==e1,'Euler characteristic changed during refinement.')
    maxError = checkSplits(R);
    last = MAGIN_track(R,R.History{end}.LastID);
    err = norm(last.XY(1,:)-R.ReferenceV(end,:));
    assert(err<1e-9*max(1,max(abs(fixed),[],'all')))
    rows{j} = table(i,k,initial,previous,current,samePrevious,sameCurrent,...
        maxPrevious,maxCurrent,n,size(R.RegisteredV,1),sum(R.Stats.Splits),...
        open0,open1,e0,e1,maxError,err,R.BestStep,elapsed,'VariableNames',...
        {'Sample','Time','Start','SavedMean','NewMean','SavedFixedN','NewFixedN',...
        'SavedMax','NewMax','InputRows','Vertices','Splits','OpenBefore','OpenAfter',...
        'EulerBefore','EulerAfter','SplitError','LastIDError','BestStep','Seconds'});
    fprintf('Pair %d,%d    input %.4g    saved %.4g    new %.4g    %.1f s\n',...
        i,k,initial,previous,current,elapsed)
    if strlength(outputFile)>0
        writetable(vertcat(rows{1:j}),outputFile)
    end
end
Report = vertcat(rows{:});
end

function [d,m] = distances(X,Y)
[~,a] = knnsearch(X,Y);
[~,b] = knnsearch(Y,X);
d = (mean(a)+mean(b))/2;
m = max([a;b]);
end

function [chi,open] = topology(P)
F = P.Faces;
E = sort([F(:,[1 2]);F(:,[2 3]);F(:,[3 1])],2);
[E,~,ix] = unique(E,'rows');
open = nnz(accumarray(ix,1)==1);
chi = size(P.Vertices,1)-size(E,1)+size(F,1);
end

function err = checkSplits(R)
err = 0;
for j = 1:numel(R.SplitList)
    L = R.SplitList{j};
    if isempty(L), continue, end
    assert(size(unique(sort(L(:,1:2),2),'rows'),1)==size(L,1))
    assert(all(L(:,1:2)<=R.History{j}.LastID,'all'))
    assert(isequal(L(:,3),(R.History{j}.LastID+1:R.History{j+1}.LastID)'))
    V = R.History{j+1}.Vertices;
    mid = (V(L(:,1),:)+V(L(:,2),:))/2;
    start = (R.ReferenceV(L(:,1),:)+R.ReferenceV(L(:,2),:))/2;
    err = max([err;vecnorm(V(L(:,3),:)-mid,2,2);vecnorm(R.ReferenceV(L(:,3),:)-start,2,2)]);
end
assert(err<1e-9*max(1,max(abs(R.RegisteredV),[],'all')))
end
