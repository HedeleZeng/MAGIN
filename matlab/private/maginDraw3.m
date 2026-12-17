function maginDraw3(ax,D,j,mode,yaw,tilt)
% Draw a shared orthographic view. All positions come from saved iterations.
cla(ax)
W = 1200; H = 682;
set(ax,'XLim',[0 W],'YLim',[0 H],'YDir','reverse','Visible','off',...
    'SortMethod','childorder','Clipping','off','NextPlot','add')
ink = [21 43 62]/255; sub = [69 94 115]/255;
red = [180 66 31]/255; teal = [0 112 102]/255; gold = [255 192 42]/255;
blue = [47 74 176]/255; rule = [194 209 218]/255;
white = [1 1 1]; K = size(D.Truth,3)-1;
names = ["Baseline","Skeleton"];
titles = ["Baseline MAGIN","Skeleton-guided MAGIN"];
if mode=="sh"
    names = ["SH","Hybrid"];
    titles = ["MAGIN + spherical harmonics","Skeleton + spherical harmonics"];
end
colors = [red;teal]; base = [1 0.56 0.31;0.16 0.79 0.70];
if D.Shape=="Y", el = 8; else, el = 60; end
if nargin>=6, el = el+tilt; end
right = [cosd(yaw);sind(yaw);0];
front = [sind(yaw)*cosd(el);-cosd(yaw)*cosd(el);sind(el)];
cam = [right -cross(front,right) front];
V = D.Target.Vertices*cam;
mid = (min(V)+max(V))/2;
scale = min([516 418]./(max(V(:,1:2))-min(V(:,1:2))));
line(ax,[600 600],[26 585],'Color',rule)
line(ax,[30 1170],[601 601],'Color',rule)
for panel = 1:2
    x = 600*(panel-1);
    c = colors(panel,:);
    R = D.(names(panel));
    P = R.History{j}; y = 314;
    origin = [x+300 y 0]-scale*mid;
    label(x+33,36,titles(panel),28,c,true)
    label(x+34,72,sprintf('%d vertices    /    %d fine controls    /    %d splits',...
        P.LastID,R.Stats.LocalControls(j),R.Stats.Splits(j)),19,sub,false)
    paint(V*scale+origin,D.Target.Faces,[0.83 0.87 0.91],true)
    X = P.Vertices*cam*scale+origin;
    paint(X,P.Faces,base(panel,:),false)
    if mode=="controls" && j>1
        C = R.Controls{j-1}.Fine*cam*scale+origin;
        dots(C,4.5,blue,white,0.6)
        ids = R.SplitList{j-1}(:,3);
        dots(X(ids,:),4.5,gold,ink,0.45)
    elseif panel==2 && mode~="controls"
        for b = 1:numel(R.Guidance.Path{j})
            L = R.Guidance.Path{j}{b}*cam*scale+origin;
            stroke(L,white,2.9)
            stroke(L,blue,1.45)
        end
    end
    if mode~="controls"
        paths = zeros(numel(D.Tips),3,j);
        for k = 1:j
            paths(:,:,k) = R.History{k}.Vertices(D.Tips,:);
        end
        for b = 1:numel(D.Tips)
            L = reshape(paths(b,:,:),3,j)'*cam*scale+origin;
            stroke(L,ink,3.6)
            stroke(L,gold,1.9)
        end
        dots(X(D.Tips,:),8.5,gold,ink,1.0)
    end
    label(x+34,563,'Mean ID error',19,sub,false)
    label(x+181,563,sprintf('%.4f',D.Frames.("ID"+names(panel))(j)),23,c,true)
    label(x+317,563,'Tip error',19,sub,false)
    label(x+415,563,sprintf('%.4f',D.Frames.("Tips"+names(panel))(j)),23,c,true)
end
if mode=="controls"
    dots([43 640],7,blue,white,0.4)
    label(58,641,'Fine controls',18,ink,false)
    dots([202 640],7,gold,ink,0.5)
    label(218,641,'New IDs',18,ink,false)
else
    stroke([34 640;66 640],ink,4)
    stroke([34 640;66 640],gold,2)
    label(80,641,'Original tips',18,ink,false)
    stroke([224 640;258 640],blue,2.1)
    label(270,641,'Moving guide',18,ink,false)
end
patch(ax,[438 459 459 438],[631 631 649 649],[0.83 0.87 0.91],'EdgeColor',rule)
label(472,641,'Target',18,ink,false)
label(651,641,sprintf('Step   %02d / %02d',j-1,K),19,ink,true)
stroke([821 640;1163 640],rule,4)
p = 821+342*(j-1)/K;
stroke([821 640;p 640],teal,4)
dots([p 640],9,teal,white,1.1)

    function paint(X,F,color,background)
        % Smooth lighting on the actual mesh, with back-to-front faces.
        n = cross(X(F(:,2),:)-X(F(:,1),:),X(F(:,3),:)-X(F(:,1),:),2);
        B = sparse(F(:),repmat((1:size(F,1))',3,1),1,size(X,1),size(F,1));
        N = B*n; N = -N./max(vecnorm(N,2,2),eps);
        light = max(0,N*[-0.36;-0.53;0.76]);
        if background
            rgb = (0.96+0.06*light).*color;
        else
            highlight = max(0,N*[-0.20;-0.28;0.94]).^18;
            rgb = (0.46+0.55*light).*color+0.18*highlight;
        end
        [~,order] = sort(mean(reshape(X(F,3),size(F)),2));
        faces = F(order,:);
        h = patch(ax,'Vertices',X(:,1:2),'Faces',faces,...
            'FaceVertexCData',min(1,rgb),'FaceColor','interp','EdgeColor','none');
        if ~background
            set(h,'EdgeColor',0.37*color+0.63*ink,'EdgeAlpha',0.19,'LineWidth',0.36)
        end
    end

    function label(x,y,msg,sizePx,color,bold)
        weight = 'normal'; if bold, weight = 'bold'; end
        text(ax,x,y,msg,'FontName','Helvetica','FontUnits','pixels','FontSize',sizePx,...
            'Color',color,'FontWeight',weight,'VerticalAlignment','middle','Interpreter','none')
    end
    function stroke(V,color,width)
        line(ax,V(:,1),V(:,2),'Color',color,'LineWidth',width)
    end
    function dots(V,r,face,edge,width)
        line(ax,V(:,1),V(:,2),'LineStyle','none','Marker','o','MarkerSize',r,...
            'MarkerFaceColor',face,'MarkerEdgeColor',edge,'LineWidth',width)
    end
end
