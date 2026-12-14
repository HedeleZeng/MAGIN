function [P,Split,Collapse] = maginRemesh(P,G,h,t,Options)
% Remesh after an accepted step. ID is global, row numbers are frame-local.
% Split = [parent A, parent B, child]. Collapse = [old, A, B, weight B].
n = numel(P.u);
X = P.Vertices(1:n,:); Z = P.Vertices(n+1:end,:);
id = P.ID(1:n); iz = P.ID(n+1:end);
u = P.u;
Split = zeros(0,3); Collapse = zeros(0,4);

%% Remove a boundary station only when its two neighbors can carry it.
% Branch landmarks remain distinct throughout retraction.
if Options.Remesh
    next = [2:n 1]'; prev = [n 1:n-1]';
    len = vecnorm(X-X(next,:),2,2);
    across = vecnorm(X(prev,:)-X(next,:),2,2);
    angle = maginTurn(X);
    important = ismember(u,[G.Tips;mod(G.Roots(1:end-1),1)]);
    score = min(len,len(prev))/h + 0.22*angle;
    eligible = ~important & score<0.68 & across<1.38*h & angle<0.55;
    % Do not coarsen a stationary contour merely because it was finely sampled.
    F = maginGuide(G,u,1);
    wanted = vecnorm(F(prev,:)-F(next,:),2,2);
    eligible = eligible & wanted<1.35*h & wanted<0.98*across;
    mergedMid = mod(u(prev)+0.5*mod(u(next)-u(prev),1),1);
    expected = maginGuide(G,u,t);
    gap = maginGuide(G,mergedMid,t)-(expected(prev,:)+expected(next,:))/2;
    eligible = eligible & vecnorm(gap,2,2)<0.048*h;
    [~,priority] = sort(score);
    drop = false(n,1);
    for i = priority(eligible(priority))'
        if ~drop(prev(i)) && ~drop(next(i)) && n-nnz(drop)>24
            drop(i) = true;
        end
    end
    if any(drop) && maginSimple(X(~drop,:))
        a = prev(drop); b = next(drop);
        w = mod(u(drop)-u(a),1)./mod(u(b)-u(a),1);
        Collapse = [id(drop) id(a) id(b) w];
        X(drop,:) = []; id(drop) = []; u(drop) = [];
    end

    %% Split long edges or unresolved bends. Children start at true midpoints.
    n = numel(u); next = [2:n 1]';
    len = vecnorm(X-X(next,:),2,2);
    mid = mod(u+0.5*mod(u(next)-u,1),1);
    midV = (X+X(next,:))/2;
    guide = maginGuide(G,u,t);
    delta = vecnorm(maginGuide(G,mid,t)-(guide+guide(next,:))/2,2,2);
    turn = maginTurn(guide);
    threshold = h*(1.43-0.42*min(1,max(turn,turn(next))/0.90));
    add = len>threshold | (delta>0.075*h & len>0.52*h);
    if G.Reverse
        add = (len>1.75*h | delta>0.12*h) & len>0.65*h;
    end
    if any(add)
        child = P.LastID+(1:nnz(add))';
        P.LastID = P.LastID+numel(child);
        Split = [id(add) id(next(add)) child];
        [u,ord] = sort([u;mid(add)]);
        X = [X;midV(add,:)]; X = X(ord,:);
        id = [id;child]; id = id(ord);
    end
end

%% Transport the interior and retire points swept out by the boundary.
% Projecting the lost ID onto a boundary edge preserves its last association.
n = numel(u);
if ~isempty(Z)
    [d,j] = maginDistance(Z,X);
    remove = ~inpolygon(Z(:,1),Z(:,2),X(:,1),X(:,2)) | d<0.38*h;
    a = j(remove); b = mod(a,n)+1;
    e = X(b,:)-X(a,:);
    w = min(1,max(0,sum((Z(remove,:)-X(a,:)).*e,2)./sum(e.^2,2)));
    Collapse = [Collapse;iz(remove) id(a) id(b) w];
    Z(remove,:) = []; iz(remove) = [];
end
V = [X;Z]; id = [id;iz];
[F,E] = maginTriangulate(V,n);

%% Simplify short interior edges, then bisect overstretched ones.
% Rebuild the local connectivity with a constrained Delaunay triangulation.
if Options.Remesh
    ii = E(:,1)>n;
    d = vecnorm(V(E(:,1),:)-V(E(:,2),:),2,2);
    short = find(ii & d<0.59*h);
    used = false(numel(id),1); drop = used;
    extra = zeros(numel(short),4); k = 0;
    for j = short'
        edge = E(j,:);
        if any(used(edge)), continue, end
        used(edge) = true; drop(edge(2)) = true;
        k = k+1;
        extra(k,:) = [id(edge(2)) id(edge(1)) id(edge(1)) 0];
    end
    if k>0
        Collapse = [Collapse;extra(1:k,:)];
        V(drop,:) = []; id(drop) = [];
        [F,E] = maginTriangulate(V,n);
    end
    d = vecnorm(V(E(:,1),:)-V(E(:,2),:),2,2);
    long = find(d>(1.55+0.38*G.Reverse)*h);
    if ~isempty(long)
        [~,order] = sort(d(long),'descend');
        candidates = E(long(order),:);
        mid = (V(candidates(:,1),:)+V(candidates(:,2),:))/2;
        valid = maginDistance(mid,X)>0.46*h;
        take = false(size(valid));
        for j = find(valid)'
            z = mid(j,:);
            if all(sum((V-z).^2,2)>(0.62*h)^2) && all(sum((mid(take,:)-z).^2,2)>(0.66*h)^2)
                take(j) = true;
            end
        end
        if any(take)
            child = P.LastID+(1:nnz(take))';
            P.LastID = P.LastID+numel(child);
            Split = [Split;id(candidates(take,1)) id(candidates(take,2)) child];
            V = [V;mid(take,:)]; id = [id;child];
            F = maginTriangulate(V,n);
        end
    end
end
P.ID = id; P.Vertices = V; P.Faces = F; P.u = u;
end
