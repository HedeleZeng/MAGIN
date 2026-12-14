function [V,idx] = MAGIN_outline(data,kind)
%MAGIN_OUTLINE Convert image, planar mesh or boundary points to a CCW loop.
%   V = MAGIN_outline(BW,'mask')              logical binary image
%   V = MAGIN_outline(P,'cloud')              unordered boundary samples
%   V = MAGIN_outline(TR,'mesh')              triangulation or Vertices/Faces
%   [V,idx] = MAGIN_outline(P,'contour')      ordered N-by-2 points
%   Mask coordinates are x = column, y = height+1-row. idx is empty for masks.
%   Only a single, hole-free component is supported. Check cloud order visually.

if nargin<2
    if islogical(data)
        kind = 'mask';
    elseif isstruct(data) || isa(data,'triangulation')
        kind = 'mesh';
    else
        kind = 'contour';
    end
end
switch lower(kind)
    case 'mask'
        if ~ismatrix(data) || isempty(data) || ~isreal(data) || ...
                ~all(data(:)==0 | data(:)==1) || ~any(data(:))
            error('MAGIN:Mask','Use a nonempty 2-D binary mask.');
        end
        I = zeros(size(data)+2);
        I(2:end-1,2:end-1) = flipud(double(data));
        c = contourc(0:size(I,2)-1,0:size(I,1)-1,I,[0.5 0.5]);
        if c(2,1)+1~=size(c,2)
            error('MAGIN:Topology','Expected one component and no holes.');
        end
        V = c(:,2:end)'; idx = [];
    case 'mesh'
        if isa(data,'triangulation')
            TR = data;
        else
            TR = triangulation(double(data.Faces),double(data.Vertices));
        end
        if size(TR.Points,2)~=2 || size(TR.ConnectivityList,2)~=3
            error('MAGIN:Mesh','Expected a planar triangular mesh with XY coordinates.');
        end
        E = freeBoundary(TR);
        if isempty(E) || any(nonzeros(accumarray(E(:),1))~=2)
            error('MAGIN:Topology','Expected a mesh with a simple outer boundary.');
        end
        % Follow the two-neighbor boundary graph, independent of face winding.
        [a,b] = sort([E(:,1);E(:,2)]);
        other = [E(:,2);E(:,1)];
        adj = zeros(size(TR.Points,1),2);
        adj(a(1:2:end),:) = reshape(other(b),2,[])';
        idx = zeros(size(E,1),1); idx(1:2) = E(1,:);
        for i = 3:numel(idx)
            next = adj(idx(i-1),:);
            idx(i) = next(next~=idx(i-2));
        end
        if numel(unique(idx))~=size(E,1)
            error('MAGIN:Topology','Remove holes or separate disconnected components.');
        end
        V = double(TR.Points(idx,:));
    case {'cloud','contour'}
        validateattributes(data,{'numeric'},{'2d','real','finite','ncols',2,'nonempty'});
        V = double(data);
        idx = (1:size(V,1))';
        if strcmpi(kind,'cloud')
            [V,idx] = unique(V,'rows','stable');
            [V,order] = maginOrderCloud(V);
            idx = idx(order);
        end
    otherwise
        error('MAGIN:InputType','Use contour, mask, mesh or cloud.');
end
scale = max(max(V)-min(V));
tol = 1e-11*scale;
keep = [true;vecnorm(diff(V),2,2)>tol];
V = V(keep,:);
if ~isempty(idx), idx = idx(keep); end
if size(V,1)>1 && norm(V(end,:)-V(1,:))<=tol
    V(end,:) = [];
    if ~isempty(idx), idx(end) = []; end
end
if size(V,1)<3 || ~maginSimple(V)
    error('MAGIN:Topology','Expected a simple closed contour without crossings.');
end
X = V-mean(V,1);
area2 = sum(X(:,1).*circshift(X(:,2),-1)-X(:,2).*circshift(X(:,1),-1));
if abs(area2)<1e-12*scale^2
    error('MAGIN:Topology','The input contour has negligible area.');
end
if area2<0
    V = flipud(V); idx = flipud(idx);
end
end
