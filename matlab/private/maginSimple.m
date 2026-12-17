function ok = maginSimple(V)
% Non-adjacent closed segments must not touch or cross. Work in blocks.
n = size(V,1);
W = circshift(V,-1);
A = min(V,W); B = max(V,W);
e = W-V;
tol = 64*eps(max(max(B)-min(A)));
ok = all(vecnorm(e,2,2)>tol);
if ~ok, return, end
f = circshift(e,1);
if any(abs(cross2(e,f))<=tol.*vecnorm(e,2,2) & sum(e.*f,2)<0)
    ok = false;
    return
end
for k = 1:384:n
    p = (k:min(k+383,n))';
    overlap = A(p,1)<=B(:,1)'+tol & B(p,1)>=A(:,1)'-tol & ...
              A(p,2)<=B(:,2)'+tol & B(p,2)>=A(:,2)'-tol;
    [a,b] = find(overlap);
    a = p(a);
    keep = b>a+1 & b-a<n-1;
    a = a(keep); b = b(keep);
    if isempty(a), continue, end
    ab = cross2(e(a,:),V(b,:)-V(a,:)).*cross2(e(a,:),W(b,:)-V(a,:));
    ba = cross2(e(b,:),V(a,:)-V(b,:)).*cross2(e(b,:),W(a,:)-V(b,:));
    if any(ab<=0 & ba<=0)
        ok = false;
        return
    end
end
end

function d = cross2(u,v)
d = u(:,1).*v(:,2)-u(:,2).*v(:,1);
end
