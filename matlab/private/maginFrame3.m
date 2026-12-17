function [T,N,B] = maginFrame3(C,a)
% Parallel transport a transverse axis along a sampled curve.
D = diff(C);
D = D./vecnorm(D,2,2);
T = [D(1,:);D(1:end-1,:)+D(2:end,:);D(end,:)];
T = T./vecnorm(T,2,2);
N = zeros(size(C));
N(1,:) = a-(a*T(1,:)')*T(1,:);
N(1,:) = N(1,:)/norm(N(1,:));
for j = 2:size(C,1)
    w = T(j-1,:)+T(j,:);
    N(j,:) = N(j-1,:)-2*(N(j-1,:)*w')/(w*w')*w;
end
B = cross(T,N,2);
end
