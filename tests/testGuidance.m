function tests = testGuidance
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'matlab')));
testCase.TestData.Data = fullfile(root,'matlab','data');
end

function testSmallBumpIsExactlySpatial(testCase)
[M,F,pair] = inputs(testCase,"bump");
B = MAGIN3D(M,F,Guidance="baseline",NormalWeight=0,Iterations=5);
for mode = ["auto","skeleton","hybrid"]
    A = MAGIN3D(M,F,Skeletons=pair,Guidance=mode,Iterations=5);
    verifyEqual(testCase,A.Guidance.Mode,"spatial")
    verifyTrue(testCase,contains(A.Guidance.Reason,"branches"))
    verifyEmpty(testCase,A.Guidance.Path)
    verifyFalse(testCase,isfield(A.Guidance,'SourceSH'))
    verifyEqual(testCase,A.History,B.History)
    verifyEqual(testCase,A.Controls,B.Controls)
    verifyEqual(testCase,A.Pairing,B.Pairing)
end
end

function testUnavailableOrUnsuitable(testCase)
[M,F,pair] = inputs(testCase,"Y");
missing = fullfile(tempdir,'no-such-magin-executable');
A = MAGIN3D(M,F,Executable=missing,Iterations=1);
B = MAGIN3D(M,F,Guidance="spatial",Iterations=1);
verifyEqual(testCase,A.Guidance.Mode,"spatial")
verifyTrue(testCase,contains(A.Guidance.Reason,"helper"))
verifyEqual(testCase,A.RegisteredV,B.RegisteredV)
Q = MAGIN3D(M.Vertices,F,Iterations=1);
verifyEqual(testCase,Q.Guidance.Mode,"spatial")
verifyEmpty(testCase,Q.RegisteredF)
Q = MAGIN3D(M,F,Skeletons=fliplr(pair),Iterations=1);
verifyEqual(testCase,Q.Guidance.Mode,"spatial")
verifyEqual(testCase,Q.History,B.History)
[~,octopus,arms] = inputs(testCase,"octopus");
Q = MAGIN3D(M,octopus,Skeletons={pair{1},arms{2}},Iterations=1);
verifyTrue(testCase,contains(Q.Guidance.Reason,"Different numbers"))
verifyEqual(testCase,Q.Guidance.Mode,"spatial")
p = pair; p{2}.Edges(end+1,:) = [1 2];
Q = MAGIN3D(M,F,Skeletons=p,Iterations=1);
verifyEqual(testCase,Q.Guidance.Mode,"spatial")
verifyTrue(testCase,contains(Q.Guidance.Reason,"tree"))
verifyError(testCase,@()MAGIN3D(M,F,Skeletons=pair(1)),'MAGIN:SkeletonPair')
end

function testHarmonicBands(testCase)
[M,~,~] = inputs(testCase,"bump");
X = M.Vertices(1:3:end,:);
A = MAGIN3D(X,X,Guidance="sh",Iterations=1);
% Rotate, scale and translate. The degree norms should be unchanged.
u = [1 2 3]; u = u/norm(u);
rot = 2*(u'*u)-eye(3);
Y = 7*X*rot+[6 -2 1];
B = MAGIN3D(Y,Y,Guidance="sh",Iterations=1);
H = A.Guidance.SourceSH;
verifySize(testCase,H,[size(X,1) 3])
verifyGreaterThan(testCase,std(H(:,2)),1e-4)
verifyTrue(testCase,all(isfinite(H) & H>=0 & H<=1+1e-12,'all'))
verifyEqual(testCase,B.Guidance.SourceSH,H,'AbsTol',1e-10)
verifyEqual(testCase,A.RegisteredV,X,'AbsTol',1e-10)
end

function testFourMatchedFits(testCase)
D = MAGIN_compare3D("octopus",Iterations=12);
verifyEqual(testCase,numel(D.Skeleton.Guidance.Source),8)
verifyEqual(testCase,numel(D.Hybrid.Guidance.Target),8)
verifyNotEqual(testCase,size(D.Source.Vertices,1),size(D.Target.Vertices,1))
verifyEqual(testCase,D.SH.Guidance.SourceSH,D.Hybrid.Guidance.SourceSH)
verifyGreaterThan(testCase,norm(D.SH.RegisteredV(1:200,:)-D.Baseline.RegisteredV(1:200,:),'fro'),1e-5)
verifyGreaterThan(testCase,norm(D.Hybrid.RegisteredV(1:200,:)-D.Skeleton.RegisteredV(1:200,:),'fro'),1e-8)
verifyLessThan(testCase,D.Summary.IDEnd(3),D.Summary.IDEnd(1)/2)
verifyLessThan(testCase,D.Summary.PathRMS(3),D.Summary.PathRMS(1)/2)
verifyLessThan(testCase,D.Summary.TipEnd(3),D.Summary.TipEnd(1)/2)
verifyFalse(testCase,isfield(D,'BSpline'))
verifyTrue(testCase,all(isnan(D.Checks.Skeleton.SelfIntersection)))
verifyEqual(testCase,D.Summary.Chamfer(1),D.Baseline.Stats.MeanDistance(end),'AbsTol',1e-12)
verifyEqual(testCase,D.Summary.Hausdorff(3),D.Metrics.Skeleton.Hausdorff(end))
verifyEqual(testCase,D.Summary.Dice3D(3),D.Metrics.Skeleton.Dice3D(end))
for name = ["Baseline","SH","Skeleton","Hybrid"]
    R = D.(name);
    verifyEqual(testCase,R.Source.Vertices,D.Source.Vertices)
    verifyEqual(testCase,R.Target.Vertices,D.Target.Vertices)
    verifyEqual(testCase,R.Guidance.Mode,lower(name))
    verifyEqual(testCase,R.Options.Iterations,12)
    verifyLessThanOrEqual(testCase,max(R.Stats.LocalControls),R.Options.MaxControls)
    verifyGreaterThan(testCase,sum(R.Stats.Splits),0)
    T = MAGIN_track(R,R.History{end}.LastID);
    verifyTrue(testCase,T.Virtual(1) && T.Active(end))
    verifyEqual(testCase,T.Position(1,:),R.ReferenceV(end,:),'AbsTol',1e-11)
end
end

function testContractionAndPermutedTarget(testCase)
[M,F,pair] = inputs(testCase,"Y");
R = MAGIN3D(F,M,Skeletons=fliplr(pair),Iterations=8);
verifyEqual(testCase,R.Guidance.Mode,"skeleton")
verifyLessThan(testCase,R.Stats.MeanDistance(end),R.Stats.MeanDistance(1))
verifyEqual(testCase,numel(R.Guidance.Path),9)
P = MAGIN3D(M,F,Skeletons=pair,Iterations=3);
n = size(F.Vertices,1);
F.Vertices = flipud(F.Vertices); F.Faces = n+1-F.Faces;
pair{2}.Vertices = F.Vertices; pair{2}.Faces = F.Faces;
pair{2}.NodeOfVertex = flipud(pair{2}.NodeOfVertex);
Q = MAGIN3D(M,F,Skeletons=pair,Iterations=3);
verifyEqual(testCase,Q.Guidance.Mode,"skeleton")
verifyEqual(testCase,Q.RegisteredV,P.RegisteredV,'AbsTol',1e-10)
end

function [M,F,pair] = inputs(testCase,shape)
raw = load(fullfile(testCase.TestData.Data,shape+".mat"),'S','T');
pair = {raw.S,raw.T};
M = MAGIN_phantom3D(shape,0);
F = MAGIN_phantom3D(shape,1,true);
end
