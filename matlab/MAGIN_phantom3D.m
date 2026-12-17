function [P,label,tips,uMaterial] = MAGIN_phantom3D(shape,t,independent)
%MAGIN_PHANTOM3D Watertight test surfaces and synthetic tracking references.
%   M = MAGIN_phantom3D("octopus",0);
%   F = MAGIN_phantom3D("octopus",1,true);   % independent mesh
%   [truth,branch,tip,u] = MAGIN_phantom3D("octopus",1);
%   Use "mixed" for a rough octopus with four growing and four regressing
%   arms. Other shapes are "Y" and "bump". Only M and F enter registration.
arguments
    shape (1,1) string {mustBeMember(shape,["octopus","mixed","Y","bump"])}
    t (1,1) double {mustBeGreaterThanOrEqual(t,0),mustBeLessThanOrEqual(t,1)}
    independent (1,1) logical = false
end

phase = 0.079*independent;
mixed = shape=="mixed";
octopus = mixed || shape=="octopus";
progress = t;
switch shape
    case "bump"
        % A compact surface with one shallow bulge and no long arms.
        X = sphereSamples(800+201*independent,phase);
        d = [1 -0.2 0.22]; d = d/norm(d);
        P.Faces = convhull(X);
        bump = exp(-max(0,2-2*X*d')/0.095);
        P.Vertices = X+0.095*t*bump*d;
        label = zeros(size(bump)); tips = []; uMaterial = label;
        return
    case "Y"
        n = 410+90*independent; m = 20+3*independent;
        R = 0.710; r = [0.344 0.316 0.388];
        d = [-sind(44) 0 cosd(44); sind(44) 0 cosd(44); 0 0 -1];
        normals = repmat([0 1 0],3,1);
        L = [1.85 1.53 1.91]; extension = [0.46 1.92 0];
        segments = [18 16 18];
        if independent, segments = [26 37 21]; end
        collar = 0.044;
    case {"octopus","mixed"}
        n = 510+141*independent; m = 12+3*independent;
        R = 0.85; r = [0.224 0.209 0.219 0.230 0.220 0.214 0.205 0.224];
        theta = (0:7)'*pi/4;
        d = [cosd(14)*[cos(theta) sin(theta)] -sind(14)*ones(8,1)];
        normals = [-sin(theta) cos(theta) zeros(8,1)];
        L = [0.97 0.93 0.98 1.05 0.94 1.04 0.92 1.00];
        extension = [1.78 1.41 1.61 1.44 1.85 1.38 1.58 1.68];
        segments = repmat(9+17*independent,1,8);
        if mixed, segments = repmat(17+9*independent,1,8); end
        collar = 0.020;
end
%% Remove the caps of a spherical hub, then seal the openings with arms.
a = 2*pi*(0:m-1)'/m + phase;
height = sqrt(R^2-r.^2);
V = R*sphereSamples(n,phase);
V(any(V*d' > height-collar,2),:) = [];
nBranch = size(d,1);
label = zeros(size(V,1),1);
uMaterial = zeros(size(label));
rim = cell(nBranch,1);
for b = 1:nBranch
    rim{b} = size(V,1)+(1:m)';
    n0 = normals(b,:); b0 = cross(d(b,:),n0);
    V(rim{b},:) = height(b)*d(b,:)+r(b)*(cos(a)*n0+sin(a)*b0);
    label(rim{b},1) = b;
    uMaterial(rim{b},1) = 0;
end
F = convhull(V);
for b = 1:nBranch
    F(all(ismember(F,rim{b}),2),:) = [];
end
nrm = cross(V(F(:,2),:)-V(F(:,1),:),V(F(:,3),:)-V(F(:,1),:),2);
flip = sum(nrm.*V(F(:,1),:),2)<0;
F(flip,[2 3]) = F(flip,[3 2]);

if octopus
    V(:,3) = V(:,3)+0.83*max(0,V(:,3)-0.13).^1.35;
end

%% Bias extension toward distal material and add a small unobservable twist.
tips = zeros(nBranch,1);
for b = 1:nBranch
    t = progress;
    if mixed && mod(b,2)==0, t = 1-progress; end
    u = (1:segments(b))'/segments(b);
    linear = L(b)+0.56*extension(b)*t;
    quadratic = 0.44*extension(b)*t;
    if independent
        % Sample at a different set of arc lengths. Invert the growth law
        % so the section radius and twist still refer to the same material.
        s = (L(b)+extension(b)*t)*(u+0.005*sin(2*pi*u));
        u = 2*s./(linear+sqrt(linear^2+4*quadratic*s));
    else
        s = linear*u+quadratic*u.^2;
    end
    tArc = (0:0.015:3.60)';
    if octopus
        % Integrate changing yaw and elevation to form curved 3-D arms.
        yaw = [125 108 115 98 129 96 112 118];
        zSwing = [32 -18 29 -11 35 -14 26 -10];
        arc = (tArc-0.42)/(L(b)+extension(b)-0.42);
        angle = yaw(b)*saturate(arc);
        elevation = -14+zSwing(b)*sin(pi*saturate(arc))+18*saturate(arc);
        az = theta(b)+deg2rad(angle);
        tangent = [cos(az).*cosd(elevation) sin(az).*cosd(elevation) sind(elevation)];
    else
        switch b
            case 1
                q = saturate((tArc-0.28)/2.15);
                tilt = -44-35*q; depth = -25*q;
            case 2
                q = saturate((tArc-0.25)/1.15);
                v = saturate((tArc-1.42)/2.06);
                tilt = 44+23*q-105*v; depth = 18*q-44*v;
            case 3
                tilt = 180+0*tArc; depth = 0*tArc;
        end
        tangent = [sind(tilt).*cosd(depth),sind(depth),cosd(tilt).*cosd(depth)];
    end
    C = height(b)*d(b,:)+cumtrapz(tArc,tangent);
    [~,N,B] = maginFrame3(C,normals(b,:));
    centers = interp1(tArc,C,s,'pchip');
    n1 = interp1(tArc,N,s,'pchip');
    b1 = interp1(tArc,B,s,'pchip');
    taper = saturate((u-0.05)/0.80);
    if octopus
        radial = 1-0.47*taper+0.07*t*sin(pi*u).^2;
        oval = 0.045*taper;
        spin = 0.15*t*taper*(-1)^b;
    else
        switch b
            case 1
                radial = 1+0.34*t*taper+0.13*t*sin(pi*u).^2;
                oval = 0.085*taper; spin = 0.14*t*taper;
            case 2
                radial = 1-0.16*taper+0.13*t*sin(pi*u).^2;
                oval = 0.060*taper; spin = -0.18*t*taper;
            case 3
                radial = 1+0.04*sin(pi*u).^2;
                oval = zeros(size(u)); spin = oval;
        end
    end
    last = rim{b};
    for k = 1:numel(u)
        q = a+spin(k);
        section = r(b)*radial(k)*((1+oval(k))*cos(q)*n1(k,:)+(1-oval(k))*sin(q)*b1(k,:));
        next = size(V,1)+(1:m)';
        V(next,:) = centers(k,:)+section;
        F = [F;strip(last,next)]; %#ok<AGROW>
        label(next,1) = b;
        uMaterial(next,1) = u(k);
        last = next;
    end
    axisEnd = cross(n1(end,:),b1(end,:));
    for angle = pi/10:pi/10:2*pi/5
        next = size(V,1)+(1:m)';
        V(next,:) = centers(end,:)+cos(angle)*section+sin(angle)*radial(end)*r(b)*axisEnd;
        F = [F;strip(last,next)]; %#ok<AGROW>
        label(next,1) = b;
        uMaterial(next,1) = 1;
        last = next;
    end
    tips(b) = size(V,1)+1;
    V(tips(b),:) = centers(end,:)+radial(end)*r(b)*axisEnd;
    label(tips(b),1) = b;
    uMaterial(tips(b),1) = 1;
    F = [F;last circshift(last,-1) repmat(tips(b),m,1)]; %#ok<AGROW>
end
if mixed, V = roughen(V,F,progress); end
if independent
    stream = RandStream('mt19937ar','Seed',127);
    p = randperm(stream,size(V,1))';
    invp(p,1) = (1:numel(p))';
    V = V(p,:); label = label(p); uMaterial = uMaterial(p);
    tips = invp(tips); F = invp(F);
end
P = struct('Vertices',V,'Faces',F);
end

function F = strip(i,j)
ip = circshift(i,-1); jp = circshift(j,-1);
F = [i ip j;ip jp j];
end

function s = saturate(s)
s = min(1,max(0,s));
s = s.^2.*(3-2*s);
end

function X = sphereSamples(n,phase)
z = (1:2:2*n-1)'/n-1;
phi = (1:n)'*pi*(3-sqrt(5)) + phase;
X = [sqrt(1-z.^2).*[cos(phi) sin(phi)] z];
end

function V = roughen(V,F,progress)
% The two surface patterns vary smoothly in time. Independent tessellations
% sample the same pattern at the same time without sharing point IDs.
tri = cross(V(F(:,2),:)-V(F(:,1),:),V(F(:,3),:)-V(F(:,1),:),2);
incidence = sparse(F(:),repmat((1:size(F,1))',3,1),1,size(V,1),size(F,1));
normal = incidence*tri;
normal = normal./vecnorm(normal,2,2);
waves = [11 14 5;-16 6 9;6 -8 15;12 -14 -7;-8 -12 13;15 4 -15;2 19 7;18 -5 6];
phases = [0.7 1.4 5.7 3.9 2.3 0.2 4.7 3.4]+progress*[1.1 -0.8 0.3 -1.5 1.4 -1.1 0.6 1.2];
noise = 0.040*tanh(0.48*sum(sin(V*waves'+phases),2));
V = V+noise.*normal;
end
