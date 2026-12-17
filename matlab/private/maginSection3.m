function [C,N,B,T,r] = maginSection3(A,s)
% Interpolate and re-orthogonalize a transported cross-section frame.
p = interp1(A.s,[A.C A.N A.T A.r],min(A.L,max(0,s)),'linear');
C = p(:,1:3); N = p(:,4:6); T = p(:,7:9); r = p(:,10);
T = T./vecnorm(T,2,2);
B = cross(T,N,2);
B = B./vecnorm(B,2,2);
N = cross(B,T,2);
end
