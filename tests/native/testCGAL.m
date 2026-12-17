function tests = testCGAL
% Run after building native/magin_skeleton, using runtests('tests/native').
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'matlab')));
end

function testExtractAndGuide(testCase)
M = MAGIN_phantom3D("octopus",0);
F = MAGIN_phantom3D("octopus",1,true);
S = MAGIN_skeleton(M); T = MAGIN_skeleton(F);
for P = [S T]
    verifySize(testCase,P.NodeOfVertex,[size(P.Vertices,1) 1])
    verifyTrue(testCase,all(P.NodeOfVertex>=1 & P.NodeOfVertex<=size(P.Nodes,1)))
    verifyEqual(testCase,numel(unique(P.Component)),1)
    verifyEqual(testCase,size(P.Edges,1),size(P.Nodes,1)-1)
end
R = MAGIN3D(M,F,Iterations=8,Skeletons={S,T});
verifyEqual(testCase,R.Guidance.Mode,"skeleton")
verifyEqual(testCase,numel(R.Guidance.Source),8)
C = MAGIN_check3D(R,Intersections=true);
verifyTrue(testCase,all(C.ClosedOrientedEdges & C.SelfIntersection==0))
end

function testVertexMapAcrossComponents(testCase)
M = MAGIN_phantom3D("Y",0);
n = size(M.Vertices,1);
% Interleave vertex rows so local component indices cannot pass as input IDs.
P.Vertices(1:2:2*n,:) = M.Vertices;
P.Vertices(2:2:2*n,:) = M.Vertices+[12 0 0];
P.Faces = [2*M.Faces;2*M.Faces-1];
S = MAGIN_skeleton(P);
verifyEqual(testCase,numel(unique(S.Component)),2)
verifyTrue(testCase,all(S.Component(S.Edges(:,1))==S.Component(S.Edges(:,2))))
verifyTrue(testCase,all(S.Nodes(S.NodeOfVertex(1:2:end),1)<6))
verifyTrue(testCase,all(S.Nodes(S.NodeOfVertex(2:2:end),1)>6))
R = MAGIN3D(P,P,Iterations=1,Skeletons={S,S});
verifyEqual(testCase,R.Guidance.Mode,"spatial")
end

function testCompactAndOpenFallback(testCase)
M = MAGIN_phantom3D("bump",0);
F = MAGIN_phantom3D("bump",1,true);
A = MAGIN3D(M,F,Iterations=3);
B = MAGIN3D(M,F,Guidance="spatial",Iterations=3);
verifyEqual(testCase,A.Guidance.Mode,"spatial")
verifyTrue(testCase,contains(A.Guidance.Reason,"branches"))
verifyEqual(testCase,A.History,B.History)
M.Faces(1,:) = [];
verifyError(testCase,@()MAGIN_skeleton(M),'MAGIN:ExtractionFailed')
A = MAGIN3D(M,F,Guidance="hybrid",Iterations=1);
verifyEqual(testCase,A.Guidance.Mode,"spatial")
verifyTrue(testCase,contains(A.Guidance.Reason,"closed"))
end

function testSelfIntersection(testCase)
X = [1 0 0;0 1 0;-1 0 0;0 -1 0;0 0 1;0 0 -1];
M.Vertices = [X; X+[0.55 0.13 -0.2]];
T = convhull(X);
M.Faces = [T;T+6];
R.History = {M};
C = MAGIN_check3D(R,Intersections=true);
verifyEqual(testCase,C.SelfIntersection,1)
verifyError(testCase,@()MAGIN_skeleton(M),'MAGIN:ExtractionFailed')
end
