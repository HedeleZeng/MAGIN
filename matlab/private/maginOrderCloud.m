function [V,idx] = maginOrderCloud(P)
% Dense samples of a single boundary, not a filled or cluttered cloud.
% A mutual 2-neighbor cycle is unambiguous. Reject broken cycles explicitly.
n = size(P,1);
if n<4
    error('MAGIN:Cloud','Supply at least four distinct boundary points.');
end
nbr = zeros(n,2);
for k = 1:512:n
    p = (k:min(k+511,n))';
    d2 = (P(p,1)-P(:,1)').^2+(P(p,2)-P(:,2)').^2;
    d2(sub2ind(size(d2),(1:numel(p))',p)) = inf;
    [~,nbr(p,:)] = mink(d2,2,2);
end
G = sparse([(1:n)';(1:n)'],nbr(:),1,n,n);
if ~isequal(G,G') || max(conncomp(graph(G)))>1
    error('MAGIN:Cloud',['The two-neighbor graph is not one loop. ' ...
        'Use denser, evenly spaced boundary samples or supply an ordered contour.']);
end
idx = zeros(n,1);
idx(1:2) = [1;nbr(1,1)];
for i = 3:n
    next = nbr(idx(i-1),:);
    idx(i) = next(next~=idx(i-2));
end
V = P(idx,:);
end
