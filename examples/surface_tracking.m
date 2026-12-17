function [Results,R,Path] = surface_tracking
%SURFACE_TRACKING Test three ways to supply the same two shapes.
%   addpath('matlab','examples')
%   [Results,R,Path] = surface_tracking;
%   writetable(Path,'path.csv')
%   The synthetic source and target share known IDs only for evaluation.
%   In each solve the registration sees positions, and faces when supplied.

M = MAGIN_phantom3D("bump",0);
F = MAGIN_phantom3D("bump",1);
Mesh = MAGIN3D(M,F,Iterations=8);
assert(Mesh.Guidance.Mode=="spatial")
disp(Mesh.Guidance.Reason)
Cloud = MAGIN3D(M.Vertices,F.Vertices,Iterations=8);
Mixed = MAGIN3D(M,F.Vertices,Iterations=8);

%% Measure both geometric fit and error at the original material samples
names = ["Mesh to mesh";"Points to points";"Mesh to points"];
runs = {Mesh,Cloud,Mixed};
n = size(M.Vertices,1);
d0 = mean(vecnorm(M.Vertices-F.Vertices,2,2));
values = zeros(3,6);
for j = 1:numel(runs)
    S = runs{j};
    d = vecnorm(S.RegisteredV(1:n,:)-F.Vertices,2,2);
    values(j,:) = [S.Stats.MeanDistance(1) S.Stats.MeanDistance(end) ...
        d0 mean(d) max(d) sum(S.Stats.Splits)];
end
Results = array2table(values,'VariableNames',{'Before','After','KnownBefore',...
    'KnownAfter','KnownMax','Splits'},'RowNames',cellstr(names));
disp(Results)

%% Follow one target sample back to a new mesh vertex, when available
R = Mesh;
j = find(R.Pairing.TargetToID>n,1);
if isempty(j), j = 1; end
id = R.Pairing.TargetToID(j);
[T,Path] = MAGIN_track(R,id);
assert(norm(T.Position(1,:)-R.Pairing.Initial(j,:))<1e-10)
assert(norm(T.Position(end,:)-R.Pairing.Registered(j,:))<1e-10)
fprintf('Target row %d is associated with ID %d at distance %.5g\n',...
    j,id,R.Pairing.Residual(j))
end
