function [D,W,feature,err] = maginMatch3(M,F,N,NF,weight,src,tgt,h)
% Bidirectional matches in position / normal space. Several target
% samples can vote for a single source point. Retain their total weight.
V = M.Vertices; T = F.Vertices; n = size(V,1);
if isempty(M.Faces) || isempty(F.Faces), weight = 0; end
[forward,d1] = maginNearest([T weight*h*NF],[V weight*h*N],1);
[back,d2] = maginNearest([V weight*h*N],[T weight*h*NF],1);
% Region masks are supplied in input order. A missing counterpart is
% allowed, for example when a new protrusion appears.
if any(M.Region) && any(F.Region)
    a = find(M.Region); b = find(F.Region);
    [i,d] = maginNearest(T(b,:),V(a,:),1);
    valid = d<max(4*h,2*d1(a));
    forward(a(valid)) = b(i(valid));
    [i,d] = maginNearest(V(a,:),T(b,:),1);
    valid = d<max(4*h,2*d2(b));
    back(b(valid)) = a(i(valid));
end
a = [ (1:n)';back ];
b = [ forward;(1:size(T,1))' ];
offset = T(b,:)-V(a,:);
len = vecnorm(offset,2,2);
% Keep long-range votes from growing features. Downweight isolated outliers.
saliency = max(src(a),tgt(b));
wt = (1+1.35*saliency).*min(1,(3+4*saliency)*h./max(len,eps(h)));
W = accumarray(a,wt);
D = zeros(n,3);
for j = 1:3
    D(:,j) = accumarray(a,wt.*offset(:,j))./W;
end
feature = accumarray(a,saliency,[],@max);
err = accumarray(a,len,[],@max);
end
