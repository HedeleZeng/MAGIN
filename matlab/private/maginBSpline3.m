function R = maginBSpline3(M,F,shape,K,refit)
% B-spline + ICP comparison. Keep the input faces and original vertex IDs.
% Only the saved positions of synthetic meshes ship with the examples.
V = M.Vertices; T = F.Vertices;
n = size(V,1);
step = 0.68; levels = 6;
if refit
    if isempty(which('point_registration'))
        error('MAGIN:BSplineToolbox',...
            'Add the folder containing point_registration.m. See docs/comparison.md.')
    end
    % The external function changes search paths and warning settings.
    dirs = path; state = warning;
    restore = onCleanup(@()restoreSession(dirs,state));
    warning('off','MATLAB:dispatcher:nameConflict')
    box = [V;T];
    center = (max(box)+min(box))/2;
    scale = 112/max(max(box)-min(box));
    options = struct('MaxRef',levels,'Verbose',false);
else
    file = fullfile(fileparts(fileparts(mfilename('fullpath'))),'data','bspline.mat');
    data = load(file,char(shape));
    points = data.(shape).Trace;
    assert(size(points,3)==K+1 && isequal(points(:,:,1),V) && ...
        isequal(data.(shape).Target,T),'MAGIN:SavedBaseline',...
        'The example endpoints changed. Run with BSpline="fit".')
end

R.Source = M; R.Target = F; R.ReferenceV = V;
R.Options = struct('Iterations',K,'Step',step,'MaxRef',levels,'Refit',refit);
R.SplitList = repmat({zeros(0,3)},K,1);
R.History = cell(K+1,1);
for k = 0:K
    if ~refit
        V = points(:,:,k+1);
    elseif k>0
        % One vote per moving vertex, then one per target in reverse.
        % All copies of a repeated moving point get the same fitted value.
        forward = maginNearest(T,V,1);
        backward = maginNearest(V,T,1);
        X = ([V;V(backward,:)]-center)*scale+64;
        Y = ([T(forward,:);T]-center)*scale+64;
        assert(all(X>0 & X<128,'all'),'MAGIN:BSplineDomain','Grid domain exceeded.')
        [~,~,fit] = point_registration([128 128 128],X,Y,options);
        moved = (fit(1:n,:)-64)/scale+center;
        V = V+step*(moved-V);
    end
    R.History{k+1} = struct('Vertices',V,'Faces',M.Faces,...
        'ID',(1:n)','LastID',n,'u',[]);
end
R.RegisteredV = V; R.RegisteredF = M.Faces;
end

function restoreSession(dirs,state)
path(dirs)
warning(state)
end
