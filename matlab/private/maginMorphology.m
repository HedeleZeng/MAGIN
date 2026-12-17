function M = maginMorphology(V)
% Describe a measured outline without assuming a number of branches.
[Q,u,L] = maginSample(V,768);
x = Q-mean(Q,1);
y = circshift(x,-1);
w = x(:,1).*y(:,2)-x(:,2).*y(:,1);
center = mean(Q,1) + sum(w.*(x+y),1)/(3*sum(w));
radius = vecnorm(Q-center,2,2);
prev = Q-circshift(Q,5);
next = circshift(Q,-5)-Q;
bend = atan2(prev(:,1).*next(:,2)-prev(:,2).*next(:,1),sum(prev.*next,2));
M.Vertices = V; M.u = u; M.Length = L;
M.Center = center; M.Samples = Q; M.Turn = bend;
M.Radius = radius; M.Compactness = 2*pi*sum(w)/L^2;
M.Valleys = []; M.Tips = [];
% Detect well-separated inward turns. Group the two sides of a broad notch.
if M.Compactness>0.72, return, end
r = sort(radius);
k = find(bend < -0.28 & radius < r(round(numel(r)*0.26)));
if isempty(k), return, end
n = numel(radius);
gap = find(diff([k;k(1)+n])>12);
if numel(gap)<2, return, end
first = k(mod(gap,numel(k))+1);
last = k(gap([2:end 1]));
valley = zeros(numel(first),1);
for i = 1:numel(first)
    range = mod(first(i)-1+(0:mod(last(i)-first(i),n)),n)+1;
    [~,p] = min(radius(range));
    valley(i) = range(p);
end
valley = sort(valley);
tip = zeros(size(valley));
for i = 1:numel(valley)
    j = mod(i,numel(valley))+1;
    span = mod(valley(j)-valley(i),n);
    a = mod(valley(i)-1+(ceil(0.24*span):floor(0.76*span)),n)+1;
    if isempty(a), return, end
    [strength,p] = max(bend(a));
    tip(i) = a(p);
    if strength<0.42 || radius(tip(i))<1.17*mean(radius(valley([i j])))
        return
    end
end
M.Valleys = valley;
M.Tips = tip;
end
