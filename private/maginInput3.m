function M = maginInput3(data,feature)
% Preserve the old-to-new index map when duplicate coordinates are removed.
F = zeros(0,3);
if isnumeric(data)
    X = data;
elseif isa(data,'triangulation')
    X = data.Points; F = data.ConnectivityList;
elseif isa(data,'pointCloud')
    X = reshape(data.Location,[],3);
else
    X = data.Vertices; F = data.Faces;
end
validateattributes(X,{'numeric'},{'real','finite','ncols',3,'2d','nonempty'})
n = size(X,1);
if isempty(feature)
    feature = false(n,1);
else
    validateattributes(feature,{'logical','numeric'},{'vector','numel',n,'binary'})
end
[V,first,map] = unique(double(X),'rows','stable');
if size(V,1)<4
    error('MAGIN:Samples','Supply at least four different XYZ points.');
end
if ~isempty(F)
    validateattributes(F,{'numeric'},{'2d','integer','positive','finite','ncols',3,'<=',n})
    F = reshape(map(F),size(F));
    a = V(F(:,2),:)-V(F(:,1),:); b = V(F(:,3),:)-V(F(:,1),:);
    F(vecnorm(cross(a,b,2),2,2)<=eps(max(max(V)-min(V))^2),:) = [];
    [~,keep] = unique(sort(F,2),'rows','stable');
    F = F(keep,:);
    if isempty(F) || numel(unique(F(:)))~=size(V,1)
        error('MAGIN:Mesh','Remove unused vertices and check triangle areas.');
    end
end
M.Vertices = V; M.Faces = double(F);
M.Region = logical(accumarray(map,double(feature(:)),[],@max));
M.InputToVertex = map; M.FirstInput = first;
end
