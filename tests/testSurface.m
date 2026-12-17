function tests = testSurface
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'matlab')));
end

function testWatertightAndTracking(testCase)
[R,M,F] = legacySurface;
verifyLessThan(testCase,R.Stats.MeanDistance(end),0.55*R.Stats.MeanDistance(1))
n = size(M.Vertices,1);
verifyLessThan(testCase,mean(vecnorm(R.RegisteredV(1:n,:)-F.Vertices,2,2)),...
    mean(vecnorm(M.Vertices-F.Vertices,2,2)))
verifyGreaterThan(testCase,sum(R.Stats.Splits),0)
for k = 1:numel(R.History)
    P = R.History{k}; faces = P.Faces;
    edges = [faces(:,[1 2]);faces(:,[2 3]);faces(:,[3 1])];
    verifyEqual(testCase,sortrows(edges),sortrows(fliplr(edges)))
    [E,~,bin] = unique(sort(edges,2),'rows');
    verifyTrue(testCase,all(accumarray(bin,1)==2))
    verifyEqual(testCase,P.LastID-size(E,1)+size(faces,1),2)
    if k>1
        L = R.SplitList{k-1};
        verifyEqual(testCase,size(unique(sort(L(:,1:2),2),'rows'),1),size(L,1))
        verifyEqual(testCase,P.Vertices(L(:,3),:),...
            (P.Vertices(L(:,1),:)+P.Vertices(L(:,2),:))/2,'AbsTol',1e-12)
    end
end
T = MAGIN_track(R,R.History{end}.LastID);
verifyTrue(testCase,T.Virtual(1) && T.Active(end))
verifyEqual(testCase,T.XY(1,:),R.ReferenceV(end,:),'AbsTol',1e-11)
end

function testDuplicatesAndReordering(testCase)
[~,M,F] = smallCase;
mask = [false(size(F.Vertices,1),1);true];
order = [4:size(F.Vertices,1),1:3,4]';
F.Vertices = F.Vertices(order,:);
[~,ix] = ismember(F.Faces,order);
F.Faces = ix;
R = MAGIN3D(M,F,TargetRegion=mask,Guidance="baseline",Iterations=2);
verifyTrue(testCase,R.Target.Region(R.Target.InputToVertex(end)))
verifyEqual(testCase,sum(R.Target.Region),1)
verifyEqual(testCase,R.Pairing.TargetToID(1),R.Pairing.TargetToID(end))
verifyEqual(testCase,R.Pairing.Displacement(1,:),R.Pairing.Displacement(end,:))
end

function testPointsAndIdentity(testCase)
[X,M,F] = smallCase;
P = MAGIN3D(X,F.Vertices,Iterations=5);
verifyEmpty(testCase,P.RegisteredF)
verifyLessThan(testCase,P.Stats.MeanDistance(end),P.Stats.MeanDistance(1))
R = MAGIN3D(M,M,Iterations=2);
verifyEqual(testCase,R.RegisteredV,X,'AbsTol',1e-10)
verifyTrue(testCase,all(cellfun(@isempty,R.SplitList)))
end

function [X,M,F] = smallCase
X = [1 0 0;0 1 0;-1 0 0;0 -1 0;0 0 1;0 0 -1];
M.Vertices = X; M.Faces = convhull(X);
F.Vertices = X+[0.01 -0.03 0.04]; F.Faces = M.Faces;
end
