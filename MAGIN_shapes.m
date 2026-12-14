function [Circle,Octopus] = MAGIN_shapes
%MAGIN_SHAPES Two independent outlines for the 2-D registration example.
%   Each row is [x y]. Neither a point map nor a growth path is supplied.

%% Moving outline
theta = (0:143)'*2*pi/144;
Circle = 0.86*[cos(theta),sin(theta)];

%% Fixed outline
% Sweep a tapered ribbon along each arm. Round the tip and join the roots.
% Only the outline leaves this function. The solver has no arm parameters.
armLength = [1.84 1.36 1.98 1.57 1.80 1.46 1.93 1.62];
turnAngle = [130 84 146 96 114 66 137 102];
wave = [-0.30 0.12 -0.39 0.18 -0.22 -0.10 -0.36 0.14];
z = linspace(0,1,101)';
arm = cell(numel(armLength),1);
for i = 1:numel(armLength)
    alpha = (i-1)*pi/4 + 0.12;
    phi = alpha + deg2rad(turnAngle(i))*z.^2.2 + wave(i)*sin(2*pi*z);
    tangent = [cos(phi) sin(phi)];
    axisV = 0.92*[cos(alpha) sin(alpha)] + armLength(i)*cumtrapz(z,tangent);
    width = 0.075 + 0.177*(1-z).^1.5;
    offset = width.*[sin(phi) -cos(phi)];
    cap = phi(end) + linspace(-pi/2,pi/2,17)';
    tipV = axisV(end,:) + width(end)*[cos(cap) sin(cap)];
    arm{i} = [axisV+offset;tipV(2:end-1,:);flipud(axisV-offset)];
end
V = vertcat(arm{:});
% Round the gaps between arms on an evenly sampled loop.
[V,~] = maginSample(V,1024);
for k = 1:7
    V = 0.25*(circshift(V,1)+2*V+circshift(V,-1));
end
Octopus = maginSample(V,800);
end
