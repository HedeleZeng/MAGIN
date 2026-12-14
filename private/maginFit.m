function [flow,modes] = maginFit(X,Y,C,sigma,lambda,W,allV)
% Weighted Tikhonov fit. Solve for all displacement components together.
chunk = max(1,floor(2e6/size(C,1)));
gram = zeros(size(C,1));
rhs = zeros(size(C,1),size(Y,2));
for k = 1:chunk:size(X,1)
    use = k:min(k+chunk-1,size(X,1));
    w = sqrt(W(use));
    A = maginKernel(X(use,:),C,sigma).*w;
    gram = gram+A'*A;
    rhs = rhs+A'*(Y(use,:).*w);
end
modes = (gram+lambda*eye(size(C,1)))\rhs;
flow = zeros(size(allV));
for k = 1:chunk:size(flow,1)
    use = k:min(k+chunk-1,size(flow,1));
    flow(use,:) = maginKernel(allV(use,:),C,sigma)*modes;
end
end
