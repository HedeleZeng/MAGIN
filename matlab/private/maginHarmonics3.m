function H = maginHarmonics3(P,radius)
% Local real spherical harmonics of the angular distribution of neighbors.
% Return one rotation-invariant band norm per degree, with unit point-mass
% response. Non-star-shaped surfaces need no global radial parametrization.
V = P.Vertices; F = P.Faces; n = size(V,1);
area = ones(n,1);
if ~isempty(F)
    a = V(F(:,2),:)-V(F(:,1),:); b = V(F(:,3),:)-V(F(:,1),:);
    area = accumarray(F(:),repmat(vecnorm(cross(a,b,2),2,2),3,1),[n 1]);
end
[ix,d] = maginNearest(V,V,97);
ix = ix(:,2:end); d = d(:,2:end);
w = area(ix).*max(0,1-(d/radius).^2).^2;
w = w./max(sum(w,2),realmin);
[row,col] = find(w);
p = sub2ind(size(w),row,col);
H = zeros(n,3);
if isempty(row), return, end
q = (V(ix(p),:)-V(row,:))./d(p);
azimuth = atan2(q(:,2),q(:,1));
z = max(-1,min(1,q(:,3)));
for ell = 1:3
    % The shared sqrt((2*l+1)/(4*pi)) normalization cancels when
    % dividing the band norm by its response to one direction.
    L = legendre(ell,z');
    c = accumarray(row,w(p).*L(1,:)',[n 1]);
    power = c.^2;
    for m = 1:ell
        scale = sqrt(2*factorial(ell-m)/factorial(ell+m));
        basis = w(p).*L(m+1,:)'.*scale;
        cm = accumarray(row,basis.*cos(m*azimuth),[n 1]);
        sm = accumarray(row,basis.*sin(m*azimuth),[n 1]);
        power = power+cm.^2+sm.^2;
    end
    H(:,ell) = sqrt(power);
end
end
