function T = MAGIN_detail(G,id,filename)
%MAGIN_DETAIL Follow a boundary split through the grid, mesh and trajectory.
%   [G,R] = MAGIN_demo(false);
%   T = MAGIN_detail(G)                    % inspect at the split
%   MAGIN_detail(G,[],'split.gif')         % replay the selected event
%   MAGIN_detail(G,655,'split.png')        % select a child by global ID
%   A hollow marker means that only the parents exist at this step.
%   The GIF shows the time window around the split when both parents exist.

if nargin<2 || isempty(id), id = selectChild(G); end
T = MAGIN_track(G,id);
if T.Birth==0 || isempty(T.u)
    error('MAGIN:Child','Select a new boundary ID from the growth run.')
end
A = MAGIN_track(G,T.Parents(1));
B = MAGIN_track(G,T.Parents(2));
k0 = 1+max([A.Birth B.Birth T.Birth-23]);
k1 = 1+min([A.LastActive B.LastActive T.LastActive]);
if k0>T.Birth || k1<=T.Birth
    error('MAGIN:Child','Select a split whose two parents span its birth.')
end
visible = 'on'; frames = T.Birth+1; movie = false;
if nargin>2
    visible = 'off';
    [~,~,ext] = fileparts(filename);
    movie = strcmpi(ext,'.gif');
    if movie
        frames = k0:k1;
    elseif ~strcmpi(ext,'.png')
        error('MAGIN:Format','Choose a .gif or .png file.')
    end
end

%% Two local views travel together. The trajectory has a fixed frame.
bg = [246 249 251]/255; ink = [21 45 61]/255;
sub = [72 96 115]/255; rule = [158 183 197]/255;
teal = [0 123 112]/255; orange = [195 68 33]/255;
fig = figure('Color',bg,'Position',[30 30 1200 450],'Visible',visible,...
    'MenuBar','none','ToolBar','none','InvertHardcopy','off','Name','MAGIN   |   One edge split');
if nargin>2, cleanup = onCleanup(@()close(fig)); end
header = axes(fig,'Position',[0 0 1 1],'Color','none');
hold(header,'on'); axis(header,[0 1200 0 450]); axis(header,'off')
plot(header,[400 400 nan 800 800],[24 426 nan 24 426],'-','Color',rule);
titleText = {'Adaptive controls','Mesh growth','Tracking'};
ax = gobjects(3,1);
for i = 1:3
    x = (i-1)*400;
    caption(header,x+28,412,titleText{i},26,ink,'bold');
    ax(i) = axes(fig,'Position',[(x+28)/1200 75/450 344/1200 265/450]);
end
p = T.XY;
center = (max(p)+min(p))/2;
s = max((max(p)-min(p))./[300 231]);
h = G.Options.ElementSize;
label = gobjects(6,1);
for k = frames
    delete(label(isgraphics(label)))
    H = G.History{k}; X = H.Vertices;
    V = X([1:numel(H.u) 1],:);
    C = G.Controls{min(k,numel(G.Controls))};
    for i = 1:3
        cla(ax(i)); hold(ax(i),'on')
        if i<3
            width = h*(12-8*(i-1));
            q = T.XY(k,:); span = width*[1 265/344]/2;
        else
            q = center; span = s*[172 132.5];
        end
        axis(ax(i),'equal')
        xlim(ax(i),q(1)+[-1 1]*span(1)); ylim(ax(i),q(2)+[-1 1]*span(2))
        set(ax(i),'Color','w','XTick',[],'YTick',[],'Box','on','XColor',rule,'YColor',rule)
    end

    %% Actual occupied cells and optimized Gaussian centers
    a = ax(1);
    patch(a,V(:,1),V(:,2),[0.85 0.94 0.93],'EdgeColor',teal,'LineWidth',1.3)
    left = C.CellCenter(:,1)+C.CellSize.*[-1 1 1 -1 -1 nan]/2;
    top = C.CellCenter(:,2)+C.CellSize.*[-1 -1 1 1 -1 nan]/2;
    plot(a,reshape(left',[],1),reshape(top',[],1),'-','Color',rule,'LineWidth',1);
    plot(a,C.Fine(:,1),C.Fine(:,2),'.','Color',teal,'MarkerSize',13)
    % The rectangle has the same width and height as the middle panel.
    box = 2*h*[1 265/344];
    rectangle(a,'Position',[p(k,:)-box 2*box],'LineStyle','--','EdgeColor',ink,'LineWidth',1)
    label(1) = caption(header,28,375,sprintf('Step %02d    /    %d local controls',k-1,size(C.Fine,1)),18,sub,'normal');
    label(2) = caption(header,28,36,'Dashed box shows the mesh detail',18,sub,'normal');

    %% Two original parents and their child, drawn over the current mesh
    a = ax(2);
    patch(a,'Faces',H.Faces,'Vertices',X,'FaceColor',[0.87 0.95 0.94],...
        'EdgeColor',rule,'LineWidth',1.1)
    plot(a,V(:,1),V(:,2),'-','Color',teal,'LineWidth',1.8)
    plot(a,X(:,1),X(:,2),'.','Color',sub,'MarkerSize',11)
    pair = [A.XY(k,:);B.XY(k,:)];
    if k<=T.Birth+1
        plot(a,pair(:,1),pair(:,2),'-','Color',ink,'LineWidth',2.8)
    end
    plot(a,pair(:,1),pair(:,2),'o','MarkerSize',9,'MarkerFaceColor',ink,'MarkerEdgeColor','w')
    active = 'w'; state = 'Before split    /    virtual midpoint';
    if T.Active(k)
        active = orange;
        state = sprintf('After split    /    active ID %d',id);
        if k==T.Birth+1, state = sprintf('Edge split    /    new ID %d',id); end
    end
    plot(a,p(k,1),p(k,2),'o','MarkerSize',11,'LineWidth',2,'MarkerFaceColor',active,'MarkerEdgeColor',orange)
    label(3) = caption(header,428,375,sprintf('Parent IDs %d and %d',T.Parents),18,sub,'normal');
    label(4) = caption(header,428,36,state,18,orange,'bold');

    %% Recorded ID positions after birth, weighted ancestor positions before
    a = ax(3);
    plot(a,p(:,1),p(:,2),'-','Color',[0.88 0.91 0.93],'LineWidth',1.8)
    use = 1:min(T.Birth+1,k);
    plot(a,p(use,1),p(use,2),'--','LineWidth',2.2,'Color',sub)
    use = T.Birth+1:k;
    plot(a,p(use,1),p(use,2),'-','LineWidth',3,'Color',orange)
    plot(a,p(k,1),p(k,2),'o','MarkerSize',9,'LineWidth',2,'MarkerFaceColor',active,'MarkerEdgeColor',orange)
    label(5) = caption(header,828,375,sprintf('ID %d    /    born at step %d',id,T.Birth),18,sub,'normal');
    label(6) = caption(header,828,36,'Dashed  =  virtual      Solid  =  active',18,sub,'normal');
    if nargin<3, return, end
    I = print(fig,'-RGBImage','-r0');
    if ~movie
        imwrite(I,filename)
    else
        [im,map] = rgb2ind(I,128,'nodither');
        pauseTime = 0.10;
        if k==T.Birth || k==k1, pauseTime = 0.85; end
        if k==T.Birth+1, pauseTime = 1.35; end
        if k==k0
            imwrite(im,map,filename,'gif','LoopCount',inf,'DelayTime',0.45)
        else
            imwrite(im,map,filename,'gif','WriteMode','append','DelayTime',pauseTime)
        end
    end
end
end

function h = caption(ax,x,y,s,sz,c,weight)
h = text(ax,x,y,s,'FontName','Helvetica','FontUnits','pixels','FontSize',sz,...
    'Color',c,'FontWeight',weight,'VerticalAlignment','middle','Interpreter','none');
end

function id = selectChild(G)
K = numel(G.SplitList);
[~,order] = sort(abs((1:K)-(floor(K/2)+1)));
for k = order
    children = G.SplitList{k}(:,3);
    P = G.History{k+1};
    boundary = P.ID(1:numel(P.u));
    ids = intersect(children,boundary);
    best = -inf;
    for i = ids'
        T = MAGIN_track(G,i);
        group = [i,T.Parents];
        if ~all(ismember(group,G.History{end}.ID)), continue, end
        if ~all(ismember(T.Parents,G.History{k}.ID)), continue, end
        if T.Length-T.Chord>best
            id = i; best = T.Length-T.Chord;
        end
    end
    if isfinite(best), return, end
end
error('MAGIN:Child','No lasting boundary split found. Use the growth example.')
end
