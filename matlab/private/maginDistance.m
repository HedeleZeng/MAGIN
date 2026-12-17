function [distance,idx] = maginDistance(X,Q)
% Nearest point on a closed polygon, not nearest sampled vertex.
R = circshift(Q,-1)-Q;
len2 = sum(R.^2,2)';
distance = zeros(size(X,1),1);
idx = distance;
chunk = max(1,floor(5e5/size(Q,1)));
for j = 1:chunk:size(X,1)
    i = j:min(j+chunk-1,size(X,1));
    dx = X(i,1)-Q(:,1)'; dy = X(i,2)-Q(:,2)';
    t = min(1,max(0,(dx.*R(:,1)'+dy.*R(:,2)')./max(len2,realmin)));
    d2 = (dx-t.*R(:,1)').^2+(dy-t.*R(:,2)').^2;
    [best,idx(i)] = min(d2,[],2);
    distance(i) = sqrt(best);
end
end
