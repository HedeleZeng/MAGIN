function tests = testTracking
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'matlab')));
end

function testAllPlanarIDs(testCase)
[G,R] = MAGIN_demo(false);
for item = {G,R}
    S = item{1}; initial = S.History{1};
    for id = 1:S.History{end}.LastID
        T = MAGIN_track(S,id);
        assert(all(isfinite(T.Position),'all'))
        assert(all(T.Active==(~T.Virtual)))
        assert(all(T.SourceWeight>=0) && abs(sum(T.SourceWeight)-1)<1e-10)
        x = T.SourceWeight'*initial.Vertices(T.SourceID,:);
        assert(norm(x-T.Position(1,:))<1e-10)
        assert(all(diff(find(T.Active))==1))
    end
    verifyGreaterThan(testCase,S.History{end}.LastID,initial.LastID)
end
child = G.SplitList{1}(1,3);
[T,P] = MAGIN_track(G,child);
verifyEqual(testCase,P.Active,T.Active)
verifyEqual(testCase,P.State(1),"before birth")
verifyEqual(testCase,P.State(2),"active")
verifyEqual(testCase,P.Distance(end),T.Length,'AbsTol',1e-10)
retired = setdiff(R.History{1}.ID,R.History{end}.ID);
[~,P] = MAGIN_track(R,retired(1));
verifyEqual(testCase,P.State(end),"retired")
verifyEqual(testCase,P.Step,(0:R.Options.Iterations)')
end

function testSurfacePathsAndPermutedTarget(testCase)
[R,M,F] = legacySurface;
n = size(M.Vertices,1);
for id = n+1:size(R.RegisteredV,1)
    [T,P] = MAGIN_track(R,id);
    assert(norm(T.Position(1,:)-R.ReferenceV(id,:))<1e-10)
    assert(all(P.State(1:T.Birth)=="before birth"))
    assert(isequal([P.X P.Y P.Z],T.Position))
end
order = n:-1:1;
F.Vertices = F.Vertices(order,:);
F.Faces = n+1-F.Faces(:,[1 3 2]);
Q = MAGIN3D(M,F,Guidance="baseline",Iterations=8);
verifyEqual(testCase,Q.Stats.MeanDistance(end),R.Stats.MeanDistance(end),'AbsTol',1e-8)
verifyEqual(testCase,Q.Pairing.Target,Q.Target.Vertices(Q.Target.InputToVertex,:))
verifyEqual(testCase,Q.Pairing.Initial,Q.ReferenceV(Q.Pairing.TargetToID,:))
verifyEqual(testCase,Q.Pairing.Target-Q.Pairing.Initial,Q.Pairing.Displacement)
verifyEqual(testCase,Q.Pairing.Residual,vecnorm(Q.Pairing.Target-Q.Pairing.Registered,2,2),'AbsTol',1e-10)
verifyLessThanOrEqual(testCase,max(Q.Stats.LocalControls),Q.Options.MaxControls)
end

function testCloudAndMixed(testCase)
[~,M,F] = legacySurface;
for source = {M,M.Vertices}
    R = MAGIN3D(source{1},F.Vertices,Iterations=8);
    verifyLessThan(testCase,R.Stats.MeanDistance(end),R.Stats.MeanDistance(1)/3)
    V = R.RegisteredV(R.Pairing.SourceInputToID,:);
    verifyLessThan(testCase,mean(vecnorm(V-F.Vertices,2,2)),0.028)
    if isnumeric(source{1})
        verifyEqual(testCase,sum(R.Stats.Splits),0)
        verifyEmpty(testCase,R.RegisteredF)
    end
end
end
