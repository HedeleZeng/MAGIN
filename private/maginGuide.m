function Q = maginGuide(G,u,t)
% Desired positions for one increment, not the registered vertices.
% Carry each side along the measured centerline in its own turning frame.
h = t;
if G.Reverse, h = 1-t; end
if h==0, Q = maginPeriodic(G.b,G.Y,u); return, end
if h==1, Q = maginPeriodic(G.a,G.X,u); return, end
D = maginPeriodic(G.a,G.X,u);
B = maginPeriodic(G.b,G.Y,u);
Q = (1-h)*B+h*D;
if ~G.Branched, return, end
s = mod(u-G.Roots(1),1)+G.Roots(1);
for i = 1:numel(G.Spine)
    use = s>=G.Roots(i) & s<G.Roots(i+1);
    if ~any(use), continue, end
    z = (s(use)-G.Roots(i))/diff(G.Roots(i:i+1));
    side = sign(z-0.5);
    z = 2*min(z,1-z);
    rail = G.Spine{i};
    start = rail(1,2:4);
    finish = interp1(rail(:,1),rail(:,2:4),z);
    local = interp1(rail(:,1),rail(:,2:4),h*z);
    baseOffset = rotate2(B(use,:)-start(1:2),local(:,3)-start(3));
    endOffset = rotate2(D(use,:)-finish(:,1:2),local(:,3)-finish(:,3));
    offset = (1-h)*baseOffset+h*endOffset;
    % Carry the measured flank width toward the advancing tip. A circular
    % cap bounds the transverse correction where the two sides meet.
    width = interp1(rail(:,1),rail(:,5),h*z);
    lengthAxis = sum(vecnorm(diff(rail(:,2:3)),2,2));
    radius = rail(round(0.92*size(rail,1)),5);
    dx = min(radius,h*lengthAxis*(1-z));
    width = min(width,sqrt(max(0,dx.*(2*radius-dx))));
    normal = side.*[-sin(local(:,3)),cos(local(:,3))];
    expansion = max(0,width-sum(offset.*normal,2));
    Q(use,:) = local(:,1:2)+offset + (4*h*(1-h)*z.*expansion).*normal;
end
end

function W = rotate2(V,a)
W = [cos(a).*V(:,1)-sin(a).*V(:,2),sin(a).*V(:,1)+cos(a).*V(:,2)];
end
