function [Q,s,L] = maginSample(P,n)
% Closed polygon, normalized arclength. Do not duplicate the seam.
d = vecnorm(diff(P([1:end 1],:)),2,2);
L = sum(d);
s = [0;cumsum(d(1:end-1))]/L;
Q = interp1([s;1],P([1:end 1],:),(0:n-1)'/n,'linear');
end
