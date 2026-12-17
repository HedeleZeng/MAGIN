function tests = testInputs
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'matlab')));
end

function testBoundaryCloud(testCase)
[~,outline] = MAGIN_shapes;
stream = RandStream('mt19937ar','Seed',42);
order = randperm(stream,size(outline,1));
shuffled = outline(order,:);
[X,idx] = MAGIN_outline(shuffled,'cloud');
verifyEqual(testCase,X,shuffled(idx,:))
verifyEqual(testCase,X,circshift(outline,1-order(idx(1))))
end

function testBadInputs(testCase)
verifyError(testCase,@() MAGIN_outline([0 0;2 1;0 1;2 0]),'MAGIN:Topology')
I = true(5); I(3,3) = false;
verifyError(testCase,@() MAGIN_outline(I),'MAGIN:Topology')
verifyError(testCase,@() MAGIN_outline(eye(4)>0),'MAGIN:Topology')
verifyError(testCase,@() MAGIN_outline(false(4)),'MAGIN:Mask')
verifyError(testCase,@() MAGIN_outline([0 0;1 0;1 1;0 1;0.5 0.5],'cloud'),'MAGIN:Cloud')
verifyError(testCase,@() MAGIN_outline([0 0;1 1;2 2]),'MAGIN:Topology')
end

function testMaskMeshAndContour(testCase)
I = false(10,15); I(2:6,3:10) = true;
V = MAGIN_outline(I);
verifyEqual(testCase,[min(V);max(V)],[2.5 4.5;10.5 9.5])
P = [0 0;3 0;3 1;0 1;1.5 0.5];
T = triangulation([1 2 5;2 3 5;3 4 5;4 1 5],P);
[W,idx] = MAGIN_outline(T);
verifyEqual(testCase,W,P(idx,:))
verifyEqual(testCase,sort(idx),(1:4)')
[Q,ix] = MAGIN_outline(flipud(P([1:4 1],:)));
verifyEqual(testCase,sortrows(Q),sortrows(P(1:4,:)))
verifyEqual(testCase,numel(ix),4)
end
