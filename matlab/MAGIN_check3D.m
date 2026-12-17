function Checks = MAGIN_check3D(R,Options)
%MAGIN_CHECK3D Inspect every recorded state of a triangular surface.
%   C = MAGIN_check3D(R,Intersections=true) also calls the CGAL helper.
%   SelfIntersection is 1 for a crossing, 0 for a pass and NaN if untested.
%   A consistent edge count alone cannot exclude distant intersections.
arguments
    R (1,1) struct
    Options.Intersections (1,1) logical = false
    Options.Executable (1,1) string = ""
end

K = numel(R.History);
step = (0:K-1)';
closed = false(K,1); euler = zeros(K,1);
area = zeros(K,1); angle = area; crossing = nan(K,1);
for k = 1:K
    P = R.History{k}; V = P.Vertices; F = P.Faces;
    if isempty(F), error('MAGIN:SurfaceRequired','There are no triangles to check.'), end
    E = [F(:,[1 2]);F(:,[2 3]);F(:,[3 1])];
    [edges,~,ic] = unique(sort(E,2),'rows');
    closed(k) = all(accumarray(ic,1)==2) && ...
        ~any(accumarray(ic,sign(E(:,1)-E(:,2))));
    euler(k) = size(V,1)-size(edges,1)+size(F,1);
    a = V(F(:,2),:)-V(F(:,1),:); b = V(F(:,3),:)-V(F(:,1),:);
    twiceArea = vecnorm(cross(a,b,2),2,2);
    area(k) = min(twiceArea)/2;
    lengths = sort([vecnorm(a,2,2) vecnorm(b,2,2) vecnorm(a-b,2,2)],2);
    angle(k) = min(asind(min(1,twiceArea./max(realmin,prod(lengths(:,2:3),2)))));
    if Options.Intersections
        crossing(k) = maginCGAL3(P,Options.Executable,true);
    end
end
Checks = table(step,closed,euler,area,angle,crossing,'VariableNames',...
    {'Step','ClosedOrientedEdges','Euler','MinArea','MinAngleDeg','SelfIntersection'});
end
