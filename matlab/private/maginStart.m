function P = maginStart(M,G,h)
% Initial stations sampled in physical arclength. Keep paired tips and roots.
n = max(32,ceil(M.Length/h));
s = (0:n-1)'/n;
U = unwrap(2*pi*G.SourceU)/(2*pi);
u = mod(interp1([M.u;1],[U;U(1)+1],s),1);
anchor = [G.Tips;mod(G.Roots(1:end-1),1)];
for i = 1:numel(anchor)
    delta = abs(u-anchor(i));
    [~,j] = min(min(delta,1-delta));
    u(j) = anchor(i);
end
u = unique(u);
V = maginGuide(G,u,0);
% Resolve a rounded cap or a corner before the first deformation.
for pass = 1:3
    next = [2:numel(u) 1]';
    mid = mod(u+0.5*mod(u(next)-u,1),1);
    gap = maginGuide(G,mid,0)-(V+V(next,:))/2;
    len = vecnorm(V-V(next,:),2,2);
    refine = (vecnorm(gap,2,2)>0.068*h & len>0.52*h) | len>1.43*h;
    if ~any(refine), break, end
    u = sort([u;mid(refine)]);
    V = maginGuide(G,u,0);
end
if ~maginSimple(V)
    error('MAGIN:Resolution','The initial loop crosses itself. Use a smaller ElementSize.');
end
% Offset rows of a triangular lattice. Omit points too close to a constraint.
lo = min(V); hi = max(V);
[x,y] = meshgrid(lo(1):h:hi(1),lo(2):sqrt(3)*h/2:hi(2));
x(2:2:end,:) = x(2:2:end,:)+h/2;
in = inpolygon(x,y,V(:,1),V(:,2));
Z = [x(in) y(in)];
if ~isempty(Z)
    d = maginDistance(Z,V);
    Z = Z(d>0.56*h,:);
end
P.Vertices = [V;Z];
P.Faces = maginTriangulate(P.Vertices,numel(u));
P.ID = (1:size(P.Vertices,1))'; P.LastID = numel(P.ID);
P.u = u;
end
