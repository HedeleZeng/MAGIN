function [F,E] = maginTriangulate(V,n)
% A single constrained disk. Boundary vertices occupy rows 1:n.
edgesB = [(1:n)' [2:n 1]'];
DT = delaunayTriangulation(V,edgesB);
F = DT.ConnectivityList(isInterior(DT),:);
if size(F,1)~=2*size(V,1)-n-2
    error('MAGIN:Triangulation','A vertex or face was lost during disk remeshing.');
end
if nargout>1
    E = unique(sort([F(:,[1 2]);F(:,[2 3]);F(:,[3 1])],2),'rows');
end
end
