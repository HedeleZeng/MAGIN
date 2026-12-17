function Scene = maginScene(Growth,Regression)
% Shared transform for both panels. Choose tip samples by their material IDs.
runs = {Growth,Regression};
Scene.Runs = runs;
Scene.Label = {'Growth','Contraction'};
Scene.Color = {[91 232 207]/255,[255 147 110]/255};
Scene.BG = [10 19 31]/255;
Scene.Frames = numel(Growth.History);
if Scene.Frames~=numel(Regression.History)
    error('MAGIN:Playback','Use the same Iterations for both runs.');
end
V = [Growth.Source.Vertices;Growth.Target.Vertices;Regression.Source.Vertices;Regression.Target.Vertices];
Scene.Center = (max(V)+min(V))/2;
Scene.Scale = 480/max(max(V)-min(V));
Scene.Origin = [300 347;900 347];
for j = 1:2
    S = runs{j}; P = S.History{1};
    landmarks = S.Guide.Tips;
    if isempty(landmarks), landmarks = (0:7)'/8; end
    tracks = zeros(Scene.Frames,2,numel(landmarks));
    ids = zeros(numel(landmarks),1);
    for k = 1:numel(landmarks)
        delta = abs(P.u-landmarks(k));
        [~,ix] = min(min(delta,1-delta));
        ids(k) = P.ID(ix);
        T = MAGIN_track(S,ids(k));
        tracks(:,:,k) = T.XY;
    end
    Scene.Trails{j} = tracks; Scene.ID{j} = ids;
end
end
