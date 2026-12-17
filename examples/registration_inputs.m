%% Run from the repository root with run('examples/registration_inputs.m')
% All shapes share a frame. No Image Processing Toolbox is required.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'matlab'))
[Circle,Octopus] = MAGIN_shapes;

%% 1. Geometric registration from binary images
n = 256;
[x,y] = meshgrid(linspace(-2.65,2.65,n),linspace(2.65,-2.65,n));
Moving = inpolygon(x,y,Circle(:,1),Circle(:,2));
Fixed = inpolygon(x,y,Octopus(:,1),Octopus(:,2));
ImageResult = MAGIN2D(Moving,Fixed);

%% 2. Unordered samples of one densely sampled boundary
stream = RandStream('mt19937ar','Seed',23);
order = randperm(stream,size(Octopus,1));
[Loop,OriginalRow] = MAGIN_outline(Octopus(order,:),'cloud');
CloudResult = MAGIN2D(Circle,Loop);

%% 3. Reuse the boundary of a planar mesh as the next input
Mesh = CloudResult.History{end};
MeshResult = MAGIN2D(Mesh,Circle);
disp(ImageResult.Stats([1 end],:))
disp(CloudResult.Stats([1 end],:))
disp(MeshResult.Stats([1 end],:))
