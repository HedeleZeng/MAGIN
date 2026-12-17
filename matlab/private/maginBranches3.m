function [branches,msg] = maginBranches3(P,S)
% Reduce an MCF tree to distinct, supported arms around a compact hub.
% The largest distance to the sampled surface sets the length scale.
branches = []; msg = "";
V = P.Vertices;
if ~validGraph(P,S)
    msg = "Skeleton data do not match this mesh.";
    return
end
C = S.Nodes; E = S.Edges;
n = size(C,1);
if numel(unique(S.Component))~=1 || size(E,1)~=n-1
    msg = "Expected a single connected skeleton tree.";
    return
end
distance = vecnorm(C(E(:,1),:)-C(E(:,2),:),2,2);
tree = graph(E(:,1),E(:,2),distance,n);
if any(conncomp(tree)~=1) || any(distance<=0)
    msg = "Disconnected or degenerate skeleton.";
    return
end
[~,width] = maginNearest(V,C,1);
[R,root] = max(width);
hub = C(root,:);
if R<=eps(max(max(V)-min(V)))
    msg = "No interior hub.";
    return
end
dist = vecnorm(C-hub,2,2);
leaves = find(degree(tree)==1 & dist>1.45*R);
used = false(n,1);
for leaf = leaves'
    path = shortestpath(tree,root,leaf);
    first = find(dist(path)>=R,1);
    ids = path(first:end);
    if numel(ids)<3 || nnz(ismember(S.NodeOfVertex,ids))<12, continue, end
    if any(used(ids))
        msg = "Two distal branches share a stem outside the hub.";
        return
    end
    % Intersect the first outgoing segment with the estimated hub sphere.
    a = C(path(first-1),:)-hub;
    d = C(path(first),:)-hub-a; d = d/norm(d);
    p = hub+a+(sqrt(max(0,(a*d')^2+R^2-a*a'))-a*d')*d;
    curve = [p;C(ids,:)];
    curve = curve([true;vecnorm(diff(curve),2,2)>1e-7*R],:);
    s = [0;cumsum(vecnorm(diff(curve),2,2))];
    if s(end)<max(0.55*R,2*median(width(ids))), continue, end
    % Smooth CGAL sampling jitter before computing transport tangents.
    u = linspace(0,s(end),min(257,max(11,ceil(s(end)/(0.085*R))+1)))';
    line = interp1(s,curve,u);
    line(2:end-1,:) = (line(1:end-2,:)+2*line(2:end-1,:)+line(3:end,:))/4;
    delta = diff(line);
    if any(vecnorm(delta,2,2)<1e-6*R) || any(sum(delta(2:end,:).*delta(1:end-1,:),2)<=0)
        msg = "A skeleton branch doubles back at the sampling scale.";
        return
    end
    [~,r] = maginNearest(V,line,1);
    if min(r)<=eps(R), msg = "Degenerate branch radius."; return, end
    A.C = line; A.s = [0;cumsum(vecnorm(delta,2,2))]; A.L = A.s(end);
    A.r = movmedian(r,3);
    A.Hub = hub; A.Scale = R;
    axis = line(3,:)-hub;
    A.Heading = axis/norm(axis);
    A.T = delta(1,:)/norm(delta(1,:));
    A.N = []; A.B = [];
    A.Members = find(ismember(S.NodeOfVertex,ids));
    A.Nodes = ids;
    if isempty(branches), branches = A; else, branches(end+1) = A; end %#ok<AGROW>
    used(ids) = true;
end
if numel(branches)<2, msg = "Fewer than two long, supported branches."; end
end

function ok = validGraph(P,S)
fields = {'Nodes','Edges','Component','NodeOfVertex','Vertices','Faces'};
n = size(P.Vertices,1);
ok = isstruct(S) && isscalar(S) && all(isfield(S,fields)) && ...
    isequal(size(S.Vertices),size(P.Vertices)) && ...
    max(abs(S.Vertices-P.Vertices),[],'all')<=1e-9*max(max(P.Vertices)-min(P.Vertices)) && ...
    isequal(sortrows(sort(S.Faces,2)),sortrows(sort(P.Faces,2))) && ...
    size(S.Nodes,2)==3 && ~isempty(S.Nodes) && all(isfinite(S.Nodes),'all') && ...
    size(S.Edges,2)==2 && numel(S.Component)==size(S.Nodes,1) && ...
    isequal(size(S.NodeOfVertex),[n 1]);
if ok
    ids = [S.NodeOfVertex;S.Edges(:)];
    ok = all(ids>=1 & ids<=size(S.Nodes,1) & ids==fix(ids));
end
end
