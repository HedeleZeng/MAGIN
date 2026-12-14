function A = maginKernel(X,C,sigma)
% Shared 2-D / 3-D Gaussian basis. One physical width per control point.
d2 = zeros(size(X,1),size(C,1));
for j = 1:size(X,2)
    d2 = d2+(X(:,j)-C(:,j)').^2;
end
A = exp(-0.5*d2./(sigma(:)'.^2));
end
