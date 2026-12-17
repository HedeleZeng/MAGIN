function tests = testRegistration
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'matlab')));
[testCase.TestData.G,testCase.TestData.R] = MAGIN_demo(false);
end

function testFitAndAdaptation(testCase)
G = testCase.TestData.G;
R = testCase.TestData.R;
for item = {G,R}
    S = item{1};
    verifyTrue(testCase,S.Completed)
    verifyEqual(testCase,numel(S.Guide.Tips),8)
    verifyLessThan(testCase,S.Stats.MeanDistance(end),0.006*S.Stats.MeanDistance(1))
    verifyLessThan(testCase,S.Stats.Hausdorff(end),0.16*S.Options.ElementSize)
    verifyGreaterThan(testCase,numel(unique(S.Controls{32}.CellSize)),1)
    verifySize(testCase,S.Pairing.Trajectory,[size(S.Source.Vertices,1),2,65])
    verifyGreaterThanOrEqual(testCase,min(S.Pairing.Length-S.Pairing.Chord),-1e-10)
    verifyEqual(testCase,S.Pairing.Trajectory(:,:,end),S.Pairing.Registered,'AbsTol',1e-12)
    verifyEqual(testCase,S.Guide.SourceU,mod(S.Guide.SourceU,1))
end
verifyGreaterThan(testCase,G.Stats.Faces(end),2*G.Stats.Faces(1))
verifyLessThan(testCase,R.Stats.Faces(end),0.5*R.Stats.Faces(1))
verifyTrue(testCase,all(size(R.History{1}.Vertices)~=0))
end

function testDiskAndLineage(testCase)
for item = {testCase.TestData.G,testCase.TestData.R}
    S = item{1};
    for i = 1:numel(S.History)
        P = S.History{i};
        V = P.Vertices; F = P.Faces; n = numel(P.u);
        assert(all(isfinite(V(:))) && all(diff(P.u)>0))
        assert(numel(unique(P.ID))==size(V,1))
        E = sort([F(:,[1 2]);F(:,[2 3]);F(:,[3 1])],2);
        [E,~,g] = unique(E,'rows');
        multiplicity = accumarray(g,1);
        assert(all(multiplicity<=2) && nnz(multiplicity==1)==n)
        actual = E(multiplicity==1,:);
        expected = sortrows(sort([(1:n)' [2:n 1]'],2));
        assert(isequal(actual,expected))
        assert(size(V,1)-size(E,1)+size(F,1)==1)
        a = V(F(:,2),:)-V(F(:,1),:); b = V(F(:,3),:)-V(F(:,1),:);
        area = (a(:,1).*b(:,2)-a(:,2).*b(:,1))/2;
        assert(all(area>0) && abs(sum(area)-polyarea(V(1:n,1),V(1:n,2)))<1e-9)
        if i==1, continue, end
        old = S.History{i-1};
        split = S.SplitList{i-1}; merge = S.CollapseList{i-1};
        assert(isequal(sort(setdiff(P.ID,old.ID)),sort(split(:,3))))
        assert(isequal(sort(setdiff(old.ID,P.ID)),sort(merge(:,1))))
        assert(all(split(:,3)>old.LastID) && all(split(:,1:2)<split(:,3),'all'))
        assert(all(merge(:,4)>=0 & merge(:,4)<=1))
        [valid,ix] = ismember(split,P.ID);
        assert(all(valid(:)))
        if ~isempty(split)
            midpoint = (V(ix(:,1),:)+V(ix(:,2),:))/2;
            assert(max(abs(midpoint-V(ix(:,3),:)),[],'all')<1e-11)
        end
    end
    verifyEqual(testCase,S.History{end}.LastID,S.Stats.Vertices(1)+sum(S.Stats.Splits))
end
end

function testTrackLifetimes(testCase)
G = testCase.TestData.G; R = testCase.TestData.R;
P = G.History{1}; [~,ix] = min(abs(P.u-G.Guide.Tips(2)));
T = MAGIN_track(G,P.ID(ix));
verifyTrue(testCase,all(T.Active))
verifyGreaterThan(testCase,T.Length,1.4*T.Chord)
for k = 2:numel(G.History)
    H = G.History{k};
    id = intersect(H.ID(1:numel(H.u)),G.SplitList{k-1}(:,3));
    if ~isempty(id), break, end
end
child = MAGIN_track(G,id(1));
verifyEqual(testCase,child.Birth,k-1)
verifyTrue(testCase,all(child.Virtual(1:k-1)))
verifyEqual(testCase,child.Parents,G.SplitList{k-1}(G.SplitList{k-1}(:,3)==id(1),1:2))
P = R.History{1};
retired = setdiff(P.ID(1:numel(P.u)),R.History{end}.ID);
T = MAGIN_track(R,retired(1));
verifyTrue(testCase,T.Virtual(end) && ~T.Active(end))
verifyTrue(testCase,all(isfinite(T.XY),'all'))
end
