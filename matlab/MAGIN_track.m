function [Track,Path] = MAGIN_track(R,id)
%MAGIN_TRACK Follow an ID through accepted 2-D or 3-D iterations.
%   T = MAGIN_track(R,id) returns the actual position while the ID exists.
%   Before a split it follows a weighted combination of the parents.
%   Retired boundary IDs use their material coordinate. Retired interior
%   IDs follow the surviving vertices recorded at each collapse.
%   Check T.Active before interpreting any position as a mesh vertex.
%   [T,Path] = MAGIN_track(R,id) also returns a table for writetable.
%   T.Position is N-by-2 or N-by-3. N includes the initial position.

validateattributes(id,{'numeric'},{'positive','integer','scalar','<=',R.History{end}.LastID});
K = numel(R.History);
dim = size(R.History{1}.Vertices,2);
xy = nan(K,dim);
active = false(K,1);
u = [];
for k = 1:K
    P = R.History{k};
    ix = find(P.ID==id,1);
    if isempty(ix), continue, end
    xy(k,:) = P.Vertices(ix,:);
    active(k) = true;
    if ix<=numel(P.u), u = P.u(ix); end
end
first = find(active,1);
last = find(active,1,'last');
parents = [];
if first>1
    split = R.SplitList{first-1};
    parents = split(split(:,3)==id,1:2);
end

%% Trace ancestry. A later split can use a midpoint born in the same step.
ids = id; weights = 1;
for k = first-1:-1:1
    L = R.SplitList{k};
    event = [L(:,3) L(:,1:2) 0.5*ones(size(L,1),1)];
    [xy(k,:),ids,weights] = carry(R.History{k},event,ids,weights);
end
Track.SourceID = ids;
Track.SourceWeight = weights;
if dim==3
    j = maginNearest(R.Target.Vertices,xy(end,:),1);
    matched = R.Target.Vertices(j,:);
elseif isempty(u)
    ids = id; weights = 1;
    for k = last+1:K
        [xy(k,:),ids,weights] = carry(R.History{k},R.CollapseList{k-1},ids,weights);
    end
    matched = [nan nan]; % No observed target for the interior of a 2-D mask.
else
    for k = last+1:K
        P = R.History{k};
        xy(k,:) = maginPeriodic(P.u,P.Vertices(1:numel(P.u),:),u);
    end
    matched = maginGuide(R.Guide,u,1);
end
Track.ID = id;
Track.Parents = parents;
Track.Birth = first-1;
Track.LastActive = last-1;
Track.u = u;
Track.Position = xy;
Track.XY = xy;   % Same array, retained for plotting code.
Track.Active = active;
Track.Virtual = ~active;
Track.Target = matched;
Track.Length = sum(vecnorm(diff(xy),2,2));
Track.Chord = norm(xy(end,:)-xy(1,:));
Track.ActiveLength = sum(vecnorm(diff(xy(active,:)),2,2));
if nargout>1
    state = repmat("active",K,1);
    state(1:first-1) = "before birth";
    state(last+1:end) = "retired";
    Path = table((0:K-1)',repmat(id,K,1),active,state,xy(:,1),xy(:,2),...
        'VariableNames',{'Step','ID','Active','State','X','Y'});
    if dim==3, Path.Z = xy(:,3); end
    Path.Distance = [0;cumsum(vecnorm(diff(xy),2,2))];
end
end

function [p,ids,w] = carry(H,event,ids,w)
for depth = 0:size(event,1)
    [ok,idx] = ismember(ids,H.ID);
    if all(ok)
        p = w'*H.Vertices(idx,:);
        return
    end
    [known,row] = ismember(ids(~ok),event(:,1));
    if ~all(known), break, end
    a = event(row,4);
    mass = [w(ok);w(~ok).*(1-a);w(~ok).*a];
    [ids,~,bin] = unique([ids(ok);event(row,2);event(row,3)]);
    w = accumarray(bin,mass);
    keep = w>0; ids = ids(keep); w = w(keep);
end
error('MAGIN:Lineage','Missing or circular vertex ancestry.');
end
