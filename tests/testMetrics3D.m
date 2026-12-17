function tests = testMetrics3D
tests = functiontests(localfunctions);
end

function setupOnce(t)
root = fileparts(fileparts(mfilename('fullpath')));
t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'matlab')));
end

function testVertexDistanceConvention(t)
% The last target point has no nearby source sample. Reversing the order
% must give the same maximum and the same mean of directed means.
A = [zeros(1,3);eye(3)];
B = [A;4 0 0];
s = MAGIN_metrics3D(A,B);
verifyEqual(t,s.Hausdorff,3)
verifyEqual(t,s.Chamfer,0.3,'AbsTol',1e-12)
verifyTrue(t,isnan(s.Dice3D))
verifyTrue(t,isequaln(s,MAGIN_metrics3D(B,A)))
end

function testBoxes(t)
A = cube;
s = MAGIN_metrics3D(A,A);
verifyEqual(t,s{1,:},[0 0 1])
for d = 1:3
    B = A; B.Vertices(:,d) = B.Vertices(:,d)+0.5;
    C = A; C.Vertices(:,d) = C.Vertices(:,d)+2;
    [s,h] = MAGIN_metrics3D({A;B;C},A,Resolution=48,Bounds=[0 0 0;1 1 1]);
    verifyEqual(t,h,1/48)
    verifyEqual(t,s.Dice3D,[1;0.5;0],'AbsTol',1e-12)
    verifyEqual(t,s{2,1:2},[0.5 0.5])
end
B = A; B.Vertices = A.Vertices/2;
s = MAGIN_metrics3D(A,B,Resolution=64);
verifyEqual(t,s.Dice3D,2/9,'AbsTol',1e-12)
end

function testWindingAndScale(t)
A = cube;
B = A; B.Faces = flipud(B.Faces(:,[1 3 2]));
B.Vertices = B.Vertices+[0.25 -0.125 0.375];
C = A; C.Vertices = 7*C.Vertices+[5.1 1.2 -3.9];
D = B; D.Vertices = 7*D.Vertices+[5.1 1.2 -3.9];
a = MAGIN_metrics3D(A,B,Resolution=88);
b = MAGIN_metrics3D(D,C,Resolution=88);
verifyEqual(t,a.Dice3D,0.75*0.875*0.625,'AbsTol',1e-12)
verifyEqual(t,b.Dice3D,a.Dice3D)
verifyEqual(t,b{1,1:2},7*a{1,1:2},'AbsTol',1e-12)
B.Faces(1,:) = [];
s = MAGIN_metrics3D(A,B);
verifyTrue(t,isnan(s.Dice3D))
end

function testMixedOctopus(t)
D = MAGIN_compare3D("mixed");
verifyEqual(t,D.Growing,mod((1:8)',2)==1)
verifyEqual(t,D.Skeleton.Guidance.Mode,"skeleton")
verifyEqual(t,D.BSpline.History{1}.Vertices,D.Source.Vertices)
verifyEqual(t,D.BSpline.History{end}.Faces,D.Source.Faces)
verifyFalse(t,D.BSpline.Options.Refit)
verifyFalse(t,ismember('CrossingStates',D.Summary.Properties.VariableNames))
for key = ["BSpline","Baseline","Skeleton"]
    s = D.Metrics.(key);
    verifySize(t,s,[29 3])
    verifyTrue(t,all(isfinite(s{:,:}),'all'))
    verifyTrue(t,all(s.Hausdorff>=s.Chamfer & s.Dice3D>=0 & s.Dice3D<=1))
    verifyEqual(t,s{1,:},D.Metrics.Baseline{1,:})
    verifyEqual(t,D.Summary{char(key),{'Hausdorff','Chamfer','Dice3D'}},s{end,:})
    err = (D.Frames.("GrowthTips"+key)+D.Frames.("RegressionTips"+key))/2;
    verifyEqual(t,err,D.Frames.("Tips"+key),'AbsTol',1e-10)
end
end

function P = cube
[x,y,z] = ndgrid(0:1,0:1,0:1);
P.Vertices = [x(:) y(:) z(:)];
P.Faces = convhull(P.Vertices);
end
