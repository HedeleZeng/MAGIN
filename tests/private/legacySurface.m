function [R,M,F] = legacySurface
% Keep the original two-protrusion regression case separate from the demos.
n = 1600;
z = (1:2:2*n-1)'/n-1;
phi = (1:n)'*pi*(3-sqrt(5));
X = [sqrt(1-z.^2).*[cos(phi) sin(phi)] z];
F0 = convhull(X);
D = [1 -0.2 0.22;-0.26 -0.44 1];
D = D./vecnorm(D,2,2);
bump = exp(-max(0,2-2*X*D')./[0.18 0.11]);
M.Faces = F0;
M.Vertices = X+(bump.*[0.22 0.12])*D;
F.Faces = F0;
F.Vertices = X+(bump.*[0.77 0.57])*D;
R = MAGIN3D(M,F,Guidance="baseline",Iterations=8);
end
