function fig = MAGIN_explain(G,filename)
%MAGIN_EXPLAIN Inspect an adaptive grid and compare a path to its chord.
%   MAGIN_explain(G)  or  MAGIN_explain(G,'output/trace.png')
if isempty(G.Guide.Tips)
    error('MAGIN:Guide','This example needs an outline with paired branches.');
end
% Highlight the tip with the largest absolute path excess.
P = G.History{1};
largest = -inf;
for i = 1:numel(G.Guide.Tips)
    [~,id] = min(abs(P.u-G.Guide.Tips(i)));
    candidate = MAGIN_track(G,P.ID(id));
    if candidate.Length-candidate.Chord>largest
        largest = candidate.Length-candidate.Chord;
        T = candidate;
    end
end
if nargin<2, visible = 'on'; else, visible = 'off'; end
fig = figure('Color',[0.968 0.978 0.985],'Position',[40 30 1200 522],...
    'MenuBar','none','ToolBar','none','InvertHardcopy','off','Visible',visible);
ax = axes(fig,'Position',[0 0 1 1]);
hold(ax,'on')
axis(ax,'equal'); axis(ax,'off')
set(ax,'XLim',[0 1200],'YLim',[0 522])
ink = [23 44 60]/255;
sub = [73 96 113]/255;
teal = [0 126 117]/255;
red = [196 71 36]/255;
rule = [175 195 206]/255;
plot(ax,[600 600],[34 488],'-','Color',rule)
% Left view shows the actual occupied cells of a single solve.
k = max(1,round(numel(G.Controls)*0.55));
C = G.Controls{k}; H = G.History{k};
loop = H.Vertices(1:numel(H.u),:);
sites = C.Fine;
origin = (max(loop)+min(loop))/2;
scale = 315/max(max(loop)-min(loop));
toLeft = @(x) [300 242]+scale*(x-origin);
p = toLeft(loop);
fill(ax,p(:,1),p(:,2),[0.86 0.94 0.94],'EdgeColor',teal,'LineWidth',1.2)
x = toLeft(C.CellCenter);
a = C.CellSize*scale/2;
xx = x(:,1)+a.*[-1 1 1 -1 -1 nan];
yy = x(:,2)+a.*[-1 -1 1 1 -1 nan];
plot(ax,reshape(xx',[],1),reshape(yy',[],1),'-','Color',rule,'LineWidth',0.68)
p = toLeft(sites);
plot(ax,p(:,1),p(:,2),'.','MarkerSize',8,'Color',teal)
caption(ax,38,477,'Where the grid refines',29,ink,'bold')
caption(ax,38,440,sprintf('Step %d   /   %d local Gaussian centers',k,numel(a)),19,sub,'normal')
caption(ax,38,36,'Smaller cells resolve sharp turns and larger residuals.',18,sub,'normal')

% Right view shows the real solver path, enlarged without distorting axes.
q = T.XY;
origin = (max(q)+min(q))/2;
scale = min([430 280]./max(max(q)-min(q),eps));
p = [900 246]+scale*(q-origin);
plot(ax,p([1 end],1),p([1 end],2),'--','Color',sub,'LineWidth',1.7)
plot(ax,p(:,1),p(:,2),'-','Color',red,'LineWidth',3)
mark = 1:4:numel(p(:,1));
plot(ax,p(mark,1),p(mark,2),'o','MarkerSize',5.5,'LineWidth',1.4,...
    'MarkerEdgeColor',red,'MarkerFaceColor',[1 1 1])
plot(ax,p([1 end],1),p([1 end],2),'o','MarkerSize',8,'MarkerFaceColor',ink,'MarkerEdgeColor',ink)
caption(ax,p(1,1)-14,p(1,2)-25,'Start',17,ink,'bold')
caption(ax,p(end,1)-20,p(end,2)+26,'End',17,ink,'bold')
caption(ax,638,477,sprintf('One tip, %d steps',numel(T.Active)-1),29,ink,'bold')
caption(ax,638,440,sprintf('Vertex %d   /   Path length %.2f times the chord',T.ID,T.Length/T.Chord),19,sub,'normal')
plot(ax,[640 680],[36 36],'-','Color',red,'LineWidth',2.8)
caption(ax,694,36,sprintf('Path  %.3f',T.Length),19,red,'bold')
plot(ax,[902 942],[36 36],'--','Color',sub,'LineWidth',1.7)
caption(ax,954,36,sprintf('Chord  %.3f',T.Chord),19,ink,'bold')
if nargin>1
    imwrite(print(fig,'-RGBImage','-r0'),filename)
    close(fig)
end
end

function caption(ax,x,y,str,sz,col,w)
text(ax,x,y,str,'FontName','Helvetica','FontUnits','pixels','FontSize',sz,...
    'FontWeight',w,'Color',col,'VerticalAlignment','middle','Interpreter','none')
end
