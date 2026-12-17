function [scores,h] = MAGIN_metrics3D(current,target,Options)
%MAGIN_METRICS3D Compare a mesh or a cell array of states to a fixed target.
%   S = MAGIN_metrics3D(R.History,F) returns one row per state.
%   [S,h] = MAGIN_metrics3D(M,F,Resolution=256) also returns the voxel edge.
%   Hausdorff and Chamfer use Euclidean nearest-vertex distances, without
%   squaring. Chamfer averages the two directed means with equal weight.
%   Dice3D uses voxel centers inside closed meshes. Open surfaces or XYZ
%   point sets have undefined volume overlap (NaN). No rigid realignment.
%
%   Bounds=[lo;hi] fixes a common grid across runs. Each row is XYZ. The
%   longest side spans Resolution voxels. The grid extends beyond Bounds.
%   By default use a joint box around all input vertices and the target.
arguments
    current
    target
    Options.Resolution (1,1) double {mustBeInteger,mustBePositive} = 256
    Options.Bounds double = []
end
if ~iscell(current), current = {current}; end
assert(~isempty(current),'MAGIN:EmptyStates','Supply at least one state.')
F = maginInput3(target,[]);
T = F.Vertices;
lo = min(T); hi = max(T);
for j = 1:numel(current)
    P = maginInput3(current{j},[]);
    current{j} = P;
    lo = min(lo,min(P.Vertices));
    hi = max(hi,max(P.Vertices));
end
if ~isempty(Options.Bounds)
    validateattributes(Options.Bounds,{'double'},{'size',[2 3],'finite','real'})
    lo = Options.Bounds(1,:); hi = Options.Bounds(2,:);
    assert(all(hi>=lo) && any(hi>lo),'MAGIN:GridBounds','Bounds need positive extent.')
end
h = max(hi-lo)/Options.Resolution;
[targetHits,volumeF] = hits(F,lo,h);
values = nan(numel(current),3);
for j = 1:numel(current)
    P = current{j}; V = P.Vertices;
    [~,a] = maginNearest(T,V,1);
    [~,b] = maginNearest(V,T,1);
    values(j,1:2) = [max(max(a),max(b)) 0.5*(mean(a)+mean(b))];
    if isnan(volumeF), continue, end
    [movingHits,volumeM] = hits(P,lo,h);
    if volumeF+volumeM>0
        % Merging the two sets of ray events toggles the symmetric difference.
        xorCount = voxelCount([movingHits;targetHits]);
        values(j,3) = 1-xorCount/(volumeF+volumeM);
    end
end
scores = array2table(values,'VariableNames',{'Hausdorff','Chamfer','Dice3D'});
end

function [events,n] = hits(P,lo,h)
% Rasterize projected triangles at voxel centers using a half-open edge
% convention. Shared edges are counted once. Each Z ray alternates between
% exterior and interior, independent of face winding. No dense array and
% no clipping of arms outside the nominal comparison box.
F = P.Faces; events = zeros(0,3); n = NaN;
if isempty(F), return, end
edges = sort([F(:,[1 2]);F(:,[2 3]);F(:,[3 1])],2);
[~,~,ix] = unique(edges,'rows');
if any(accumarray(ix,1)~=2), return, end
V = (P.Vertices-lo)/h-0.5;
% Fixed-point XY eliminates roundoff disagreements at shared edges.
V(:,1:2) = round(V(:,1:2)*16384)/16384;
A = V(F(:,1),:); B = V(F(:,2),:); C = V(F(:,3),:);
area = (B(:,1)-A(:,1)).*(C(:,2)-A(:,2))-(B(:,2)-A(:,2)).*(C(:,1)-A(:,1));
flip = area<0;
temp = B(flip,:); B(flip,:) = C(flip,:); C(flip,:) = temp;
first = ceil(min(A(:,1:2),min(B(:,1:2),C(:,1:2))));
last = floor(max(A(:,1:2),max(B(:,1:2),C(:,1:2))));
span = max(0,last-first+1);
count = prod(span,2); count(area==0) = 0;
% Limit temporary storage for long, oblique triangles.
prefix = cumsum(count); start = 1; parts = cell(0,1);
while start<=numel(count)
    stop = find(prefix<=prefix(start)+200000,1,'last');
    block = (start:stop)'; block(count(block)==0) = [];
    start = stop+1;
    if isempty(block), continue, end
    sizeBlock = count(block);
    idx = repelem(block,sizeBlock);
    idx = idx(:);
    base = repelem(cumsum(sizeBlock)-sizeBlock,sizeBlock);
    offset = (0:numel(idx)-1)'-base(:);
    u = first(idx,1)+mod(offset,span(idx,1));
    v = first(idx,2)+floor(offset./span(idx,1));
    [a,inA] = side(B,C,idx,u,v);
    [b,inB] = side(C,A,idx,u,v);
    [c,inC] = side(A,B,idx,u,v);
    keep = inA & inB & inC;
    f = idx(keep);
    depth = (a(keep).*A(f,3)+b(keep).*B(f,3)+c(keep).*C(f,3))./abs(area(f));
    parts{end+1,1} = [u(keep) v(keep) ceil(round(depth,9))]; %#ok<AGROW>
end
if ~isempty(parts), events = vertcat(parts{:}); end
n = voxelCount(events);
end

function [edge,inside] = side(A,B,k,x,y)
dx = B(k,1)-A(k,1); dy = B(k,2)-A(k,2);
edge = dx.*(y-A(k,2))-dy.*(x-A(k,1));
inside = edge>0 | (edge==0 & (dy>0 | (dy==0 & dx<0)));
end

function n = voxelCount(events)
% Pair consecutive events on each ray. Coincident hits enclose no voxels.
e = sortrows(events);
assert(mod(height(e),2)==0 && isequal(e(1:2:end,1:2),e(2:2:end,1:2)),...
    'MAGIN:RayParity','Unpaired surface events on the voxel grid.')
n = sum(e(2:2:end,3)-e(1:2:end,3));
end
