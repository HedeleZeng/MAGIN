function out = maginLocal3(V,goal,N,h)
% Fit a proper rigid transform to each local neighborhood. Use the center
% prediction to damp shear, without imposing a globally rigid object.
[ix,~] = maginNearest([V h*N],[V h*N],10);
n = size(V,1);
X = permute(reshape(V(ix(:),:),n,[],3),[2 3 1]);
Y = permute(reshape(goal(ix(:),:),n,[],3),[2 3 1]);
mx = mean(X,1); my = mean(Y,1);
A = pagemtimes(X-mx,'transpose',Y-my,'none');
[U,~,W] = pagesvd(A);
rot = pagemtimes(U,'none',W,'transpose');
negative = dot(cross(rot(:,1,:),rot(:,2,:),1),rot(:,3,:),1)<0;
U(:,3,negative(:)) = -U(:,3,negative(:));
rot = pagemtimes(U,'none',W,'transpose');
out = reshape(pagemtimes(permute(V,[3 2 1])-mx,rot)+my,3,n)';
end
