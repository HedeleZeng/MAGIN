function [N,feature,h] = maginGeometry3(P)
V = P.Vertices; F = P.Faces; n = size(V,1);
% Local bending and physical scale from surface normals, or from spacing
% and neighborhood covariance in the point-only case.
if isempty(F)
    [ix,D] = maginNearest(V,V,12);
    h = median(D(:,2));
    N = zeros(n,3);
    [~,s,~] = pagesvd(centerRows(V,ix),'econ');
    feature = min(1,5*reshape(s(3,3,:)./max(s(1,1,:),eps(h)),[],1));
else
    normal = cross(V(F(:,2),:)-V(F(:,1),:),V(F(:,3),:)-V(F(:,1),:),2);
    incidence = sparse(F(:),repmat((1:size(F,1))',3,1),1,n,size(F,1));
    N = incidence*normal;
    N = N./max(vecnorm(N,2,2),realmin);
    E = unique(sort([F(:,[1 2]);F(:,[2 3]);F(:,[3 1])],2),'rows');
    h = median(vecnorm(V(E(:,1),:)-V(E(:,2),:),2,2));
    bend = vecnorm(N(E(:,1),:)-N(E(:,2),:),2,2);
    feature = min(1,2*accumarray(E(:),[bend;bend],[n 1],@mean));
end
feature = max(double(P.Region),feature);
end

function X = centerRows(V,ix)
X = permute(reshape(V(ix(:),:),size(ix,1),size(ix,2),3),[2 3 1]);
X = X-mean(X,1);
end
