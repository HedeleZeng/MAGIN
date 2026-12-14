function [C,Profiles] = maginContract(right,left)
% Two flanks sampled from base to cap. Contract the transverse edges of
% this strip while smoothing along its length. Keep both endpoints of the
% midline fixed. The resulting guide is a planar approximation, not a
% topological or Euclidean medial-axis transform.
n = size(right,1);
I = speye(n);
L = diff(I,2,1);
axial = blkdiag(L,L);
cross = [I -I];
P = [right;left];
fixed = [1 n n+1 2*n];
free = setdiff(1:2*n,fixed);
Profiles = cell(5,1); Profiles{1} = P;
for k = 1:4
    A = speye(2*n)+1.6*(axial'*axial)+2^(k-2)*(cross'*cross);
    Q = P;
    base = mean(P([1 n+1],:),1);
    Q([1 n+1],:) = base+0.5*(P([1 n+1],:)-base);
    Q(free,:) = A(free,free)\(P(free,:)-A(free,fixed)*Q(fixed,:));
    P = Q;
    Profiles{k+1} = P;
end
C = (P(1:n,:)+P(n+1:end,:))/2;
end
