function maginDraw(ax,S,k,mode)
% One frame of the two MATLAB solves. Positions come directly from History.
cla(ax)
hold(ax,'on')
axis(ax,[0 1200 0 678])
axis(ax,'equal')
axis(ax,'off')
set(ax,'XLim',[0 1200],'YLim',[0 678],'YDir','normal','Clipping','off')
white = [238 245 249]/255;
dim = [158 179 196]/255;
muted = [63 85 105]/255;
gold = [255 217 119]/255;
lineColor = [38 55 74]/255;
stroke(ax,[600 90;600 652],lineColor,1)
for j = 1:2
    R = S.Runs{j};
    P = R.History{k};
    base = (j-1)*600;
    color = S.Color{j};
    toXY = @(v) (v-S.Center)*S.Scale+S.Origin(j,:);
    x = toXY(P.Vertices);
    b = x(1:numel(P.u),:);
    target = toXY(R.Target.Vertices);
    % Stationary reference dots make size and location comparable.
    [gx,gy] = meshgrid(base+(48:28:552),117:28:573);
    plot(ax,gx(:),gy(:),'.','MarkerSize',2.5,'Color',lineColor);

    % Shade the interior by distance from the global center.
    normR = min(1,vecnorm(x-S.Origin(j,:),2,2)/255);
    shade = S.BG+(color-S.BG).*(0.08+0.20*normR);
    edge = S.BG+0.36*(color-S.BG);
    if strcmp(mode,'controls')
        edge = 'none';
    end
    patch(ax,'Faces',P.Faces,'Vertices',x,'FaceVertexCData',shade,...
        'FaceColor','interp','EdgeColor',edge,'LineWidth',0.42)
    stroke(ax,target([1:end 1],:),0.68*dim+0.32*muted,1.3,'--')
    stroke(ax,b([1:end 1],:),color,1.65)
    % Display the control lattice used to take the next step.
    if strcmp(mode,'controls')
        C = R.Controls{min(k,S.Frames-1)};
        center = toXY(C.CellCenter);
        a = C.CellSize*S.Scale/2;
        xx = center(:,1)+a.*[-1 1 1 -1 -1 nan];
        yy = center(:,2)+a.*[-1 -1 1 1 -1 nan];
        stroke(ax,[reshape(xx',[],1),reshape(yy',[],1)],muted,0.68);
        sites = toXY(C.Fine);
        plot(ax,sites(:,1),sites(:,2),'.','MarkerSize',9,'Color',gold)
    elseif strcmp(mode,'spine')
        for arm = 1:numel(R.Guide.Spine)
            C = toXY(R.Guide.Spine{arm}(:,2:3));
            stroke(ax,C,gold,1.3)
        end
    else
        z = S.Trails{j}(1:k,:,:);
        for p = 1:size(z,3)
            path = toXY(z(:,:,p));
            stroke(ax,path,S.BG,3.5)
            stroke(ax,path,gold,1.65)
            plot(ax,path(1,1),path(1,2),'o','MarkerSize',4.3,...
                'MarkerFaceColor',S.BG,'MarkerEdgeColor',gold,'LineWidth',1)
        end
        heads = toXY(reshape(z(end,:,:),2,[])');
        plot(ax,heads(:,1),heads(:,2),'o','MarkerSize',6.4,...
            'MarkerFaceColor',gold,'MarkerEdgeColor',S.BG,'LineWidth',1.2)
    end
    % Large text and tabular numerals for the GitHub preview.
    label(ax,base+38,637,S.Label{j},31,color,'left','bold')
    label(ax,base+560,638,sprintf('%d faces',size(P.Faces,1)),22,white,'right','bold')
    label(ax,base+38,604,sprintf('%d vertices',size(P.Vertices,1)),17,dim,'left')
    count = size(R.Controls{min(k,S.Frames-1)}.Fine,1);
    label(ax,base+560,604,sprintf('%d local controls',count),17,dim,'right')
end
stroke(ax,[38 87;1162 87],lineColor,1)
stroke(ax,[40 52;78 52],dim,1.1,'--')
label(ax,90,52,'Target',18,dim,'left')
switch mode
    case 'controls'
        what = 'Control sites';
    case 'spine'
        what = 'Branch guides';
    otherwise
        what = 'Tip paths';
end
stroke(ax,[187 52;216 52],gold,1.6)
plot(ax,216,52,'o','MarkerEdgeColor',gold,'MarkerFaceColor',gold,'MarkerSize',4)
label(ax,228,52,what,18,white,'left')
stroke(ax,[421 52;950 52],muted,2.1)
p = (k-1)/(S.Frames-1)*529+421;
stroke(ax,[421 52;p 52],white,2.1)
plot(ax,p,52,'o','MarkerSize',6.8,'MarkerFaceColor',white,'MarkerEdgeColor',white)
label(ax,1162,52,sprintf('Step %02d / %02d',k-1,S.Frames-1),20,white,'right','bold')
end

function stroke(ax,V,col,lw,varargin)
style = '-';
if ~isempty(varargin), style = varargin{1}; end
line(ax,V(:,1),V(:,2),'Color',col,'LineWidth',lw,'LineStyle',style);
end

function label(ax,x,y,str,sz,col,align,varargin)
weight = 'normal';
if ~isempty(varargin), weight = varargin{1}; end
text(ax,x,y,str,'FontName','Helvetica','FontUnits','pixels','FontSize',sz,...
    'FontWeight',weight,'Color',col,'HorizontalAlignment',align,...
    'VerticalAlignment','middle','Interpreter','none');
end
