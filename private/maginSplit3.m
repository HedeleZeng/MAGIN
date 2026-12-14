function [P,Split] = maginSplit3(P,rest,h,factor,limit)
% Mark global edges once. Every incident face must use the same midpoint.
% Rotate the face indices cyclically so orientation survives subdivision.
Split = zeros(0,3);
F = P.Faces; V = P.Vertices;
if isempty(F) || limit<=0 || isinf(factor), return, end
[E,~,bin] = unique(sort([F(:,[1 2]);F(:,[2 3]);F(:,[3 1])],2),'rows');
len = vecnorm(V(E(:,1),:)-V(E(:,2),:),2,2);
old = vecnorm(rest(E(:,1),:)-rest(E(:,2),:),2,2);
take = find(len>factor*h & len>1.12*old);
if isempty(take), return, end
if numel(take)>limit
    [~,ix] = maxk(len(take),limit);
    take = take(ix);
end
id = size(V,1)+(1:numel(take))';
a = E(take,1); b = E(take,2);
Split = [a b id];
P.Vertices(id,:) = (V(a,:)+V(b,:))/2;
P.Region(id,:) = P.Region(a) | P.Region(b);
idx = zeros(size(E,1),1); idx(take) = id;
mid = reshape(idx(bin),size(F));
num = sum(mid>0,2);
out = cell(8,1); out{1} = F(num==0,:);
for k = 1:3
    p = circshift(1:3,1-k);
    one = num==1 & mid(:,k)>0;
    tri = F(one,p); x = mid(one,k);
    out{1+k} = [tri(:,1) x tri(:,3);x tri(:,2:3)];
    two = num==2 & mid(:,p(3))==0;
    tri = F(two,p); x = mid(two,p(1)); y = mid(two,p(2));
    i = tri(:,1); j = tri(:,2); l = tri(:,3);
    V = P.Vertices;
    use = sum((V(i,:)-V(y,:)).^2,2)<=sum((V(x,:)-V(l,:)).^2,2);
    out{4+k} = [x j y;i(use) x(use) y(use);i(use) y(use) l(use);...
        i(~use) x(~use) l(~use);x(~use) y(~use) l(~use)];
end
tri = F(num==3,:); m = mid(num==3,:);
out{8} = [tri(:,1) m(:,[1 3]);m(:,1) tri(:,2) m(:,2);...
          m(:,[3 2]) tri(:,3);m];
P.Faces = vertcat(out{:});
end
