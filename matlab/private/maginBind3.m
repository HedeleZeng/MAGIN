function G = maginBind3(X,A,B)
% Store each original surface ID in its measured arm frame. CGAL restricts
% membership so a nearby curling arm cannot steal a surface observation.
n = size(X,1);
G.Branch = zeros(n,1); G.S = zeros(n,1);
G.Offset = zeros(n,3); G.Ratio = ones(n,1);
G.Weight = zeros(n,1); G.Strain = zeros(n,1);
for k = 1:numel(A)
    a = A(k); b = B(k);
    i = a.Members;
    j = maginNearest(a.C,X(i,:),1);
    s = a.s(j)+sum((X(i,:)-a.C(j,:)).*a.T(j,:),2);
    s = max(0,min(a.L,s));
    [center,N,H,T,r] = maginSection3(a,s);
    [~,~,~,~,radius] = maginSection3(b,s*b.L/a.L);
    v = X(i,:)-center;
    G.Branch(i) = k;
    G.S(i) = s;
    G.Offset(i,:) = [sum(v.*N,2) sum(v.*H,2) sum(v.*T,2)];
    G.Ratio(i) = radius./r;
    w = min(1,s/(0.32*a.Scale));
    G.Weight(i) = w.^2.*(3-2*w);
    stretch = abs(log(b.L/a.L))*(0.42+0.85*s/a.L);
    G.Strain(i) = min(1,stretch+abs(log(radius./r))).*G.Weight(i);
end
end
