function [index,D] = maginNearest(V,Q,k)
% Use a search tree if available. The blocked fallback is exact but slower.
k = min(k,size(V,1));
if exist('knnsearch','file')==2 && license('test','Statistics_Toolbox')
    [index,D] = knnsearch(V,Q,'K',k);
    return
end
index = zeros(size(Q,1),k); D = index;
chunk = max(1,floor(1e6/size(V,1)));
for i = 1:chunk:size(Q,1)
    j = i:min(i+chunk-1,size(Q,1));
    D2 = zeros(numel(j),size(V,1));
    for c = 1:size(V,2)
        D2 = D2+(Q(j,c)-V(:,c)').^2;
    end
    [best,index(j,:)] = mink(D2,k,2);
    D(j,:) = sqrt(best);
end
end
