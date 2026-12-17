function tests = testGeneralization
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'matlab')));
end

function testRasterInputAndSeam(testCase)
[C,O] = MAGIN_shapes;
[x,y] = meshgrid(linspace(-2.65,2.65,128),linspace(2.65,-2.65,128));
M = inpolygon(x,y,C(:,1),C(:,2));
F = inpolygon(x,y,O(:,1),O(:,2));
S = MAGIN2D(M,F,Iterations=36);
verifyEqual(testCase,numel(S.Guide.Tips),8)
verifyTrue(testCase,S.Completed)
verifyLessThan(testCase,S.Stats.MeanDistance(end),0.2)
S = MAGIN2D(flipud(circshift(O,279)),circshift(C,36),Iterations=36);
verifyEqual(testCase,numel(S.Guide.Tips),8)
verifyLessThan(testCase,S.Stats.Hausdorff(end),0.025)
end

function testEllipseAndIdentity(testCase)
[C,~] = MAGIN_shapes;
T = C.*[1.35 0.76]+[0.16 0.1];
R = MAGIN2D(C,T,Iterations=24);
verifyFalse(testCase,R.Guide.Branched)
verifyLessThan(testCase,R.Stats.MeanDistance(end),0.002)
I = MAGIN2D(C,flipud(C),Iterations=8);
verifyLessThan(testCase,max(I.Pairing.Length),1e-8)
end

function testScaleAndMesh(testCase)
[C,O] = MAGIN_shapes;
A = MAGIN2D(9*C,9*O,Iterations=32);
verifyTrue(testCase,A.Completed)
verifyLessThan(testCase,A.Stats.MeanDistance(end)/9,0.004)
M = A.History{end};
B = MAGIN2D(M,9*C,Iterations=32);
verifyTrue(testCase,B.Completed)
verifyLessThan(testCase,B.Stats.MeanDistance(end)/9,0.005)
end
