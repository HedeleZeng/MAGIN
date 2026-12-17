function maginDraw3(ax,D,j,mode,yaw,tilt)
% Shared orthographic projection. All points are from accepted mesh states.
cla(ax)
[W,H] = maginViewSize3(D,mode);
set(ax,'XLim',[0 W],'YLim',[0 H],'YDir','reverse','Visible','off',...
    'SortMethod','childorder','Clipping','off','NextPlot','add')
ink = [21 43 62]/255; sub = [69 94 115]/255;
red = [180 66 31]/255; teal = [0 112 102]/255; gold = [255 192 42]/255;
blue = [47 74 176]/255; rule = [194 209 218]/255;
pink = [1 0.39 0.71]; gray = [0.83 0.87 0.91];
white = [1 1 1]; K = size(D.Truth,3)-1;
mixed = D.Shape=="mixed";
names = ["Baseline","Skeleton"];
titles = ["Baseline MAGIN","Skeleton-guided MAGIN"];
colors = [red;teal]; base = [1 0.56 0.31;0.16 0.79 0.70];
if mode=="sh"
    names = ["SH","Hybrid"];
    titles = ["MAGIN + spherical harmonics","Skeleton + spherical harmonics"];
elseif W==1800
    names = ["BSpline" names];
    titles = ["B-spline + ICP" titles];
    colors = [0.12 0.32 0.64;colors];
    base = [0.34 0.65 0.98;base];
end
if D.Shape=="Y", el = 8; else, el = 60; end
if nargin>=6, el = el+tilt; end
right = [cosd(yaw);sind(yaw);0];
front = [sind(yaw)*cosd(el);-cosd(yaw)*cosd(el);sind(el)];
cam = [right -cross(front,right) front];
V = D.Target.Vertices*cam;
box = V;
if mixed, box = [V;D.Source.Vertices*cam]; end
mid = (min(box)+max(box))/2;
scale = min([516 418]./(max(box(:,1:2))-min(box(:,1:2))));
for i = 1:numel(names)-1
    line(ax,600*[i i],[24 H-97],'Color',rule)
end
line(ax,[30 W-30],[H-81 H-81],'Color',rule)
for panel = 1:numel(names)
    x = 600*(panel-1); name = names(panel); c = colors(panel,:);
    R = D.(name); P = R.History{j};
    origin = [x+300 314 0]-scale*mid;
    label(x+33,36,titles(panel),28,c,true)
    if name=="BSpline"
        info = sprintf('%d vertices    /    fixed mesh    /    MaxRef %d',P.LastID,R.Options.MaxRef);
    else
        info = sprintf('%d vertices    /    %d fine controls    /    %d splits',...
            P.LastID,R.Stats.LocalControls(j),R.Stats.Splits(j));
    end
    label(x+34,72,info,19,sub,false)
    paint(V*scale+origin,D.Target.Faces,gray,true)
    X = P.Vertices*cam*scale+origin;
    paint(X,P.Faces,base(panel,:),false)
    if mode=="controls" && j>1
        C = R.Controls{j-1}.Fine*cam*scale+origin;
        dots(C,4.5,blue,white,0.6)
        ids = R.SplitList{j-1}(:,3);
        dots(X(ids,:),4.5,gold,ink,0.45)
    elseif panel==numel(names) && mode~="controls"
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
            color = gold;
            if mixed && ~D.Growing(b), color = pink; end
            L = reshape(paths(b,:,:),3,j)'*cam*scale+origin;
            stroke(L,ink,3.6)
            stroke(L,color,1.9)
            dots(X(D.Tips(b),:),8.5,color,ink,1.0)
        end
    end
    if mixed
        first = 'Growth tips'; second = 'Regression tips';
        a = D.Frames.("GrowthTips"+name)(j);
        b = D.Frames.("RegressionTips"+name)(j);
    else
        first = 'Mean ID error'; second = 'Tip error';
        a = D.Frames.("ID"+name)(j);
        b = D.Frames.("Tips"+name)(j);
    end
    label(x+34,563,first,19,sub,false)
    label(x+181,563,sprintf('%.4f',a),23,c,true)
    label(x+305,563,second,19,sub,false)
    label(x+466,563,sprintf('%.4f',b),23,c,true)
    if H==780
        line(ax,x+[33 567],[599 599],'Color',rule)
        scores = D.Metrics.(name);
        label(x+34,630,'Hausdorff ↓',20,sub,false)
        label(x+235,630,'Chamfer ↓',20,sub,false)
        label(x+433,630,'3D Dice ↑',20,sub,false)
        label(x+34,666,sprintf('%.4f',scores.Hausdorff(j)),25,c,true)
        label(x+235,666,sprintf('%.4f',scores.Chamfer(j)),25,c,true)
        label(x+433,666,sprintf('%.4f',scores.Dice3D(j)),25,c,true)
    end
end
y = H-41;
if mode=="controls"
    dots([43 y],7,blue,white,0.4); label(58,y,'Fine controls',18,ink,false)
    dots([202 y],7,gold,ink,0.5); label(218,y,'New IDs',18,ink,false)
    pos = 390;
else
    stroke([34 y;66 y],ink,4); stroke([34 y;66 y],gold,2)
    if mixed
        label(80,y,'Growth',18,ink,false)
        stroke([175 y;207 y],ink,4); stroke([175 y;207 y],pink,2)
        label(222,y,'Regression',18,ink,false)
        pos = 350;
    else
        label(80,y,'Original tips',18,ink,false)
        pos = 222;
    end
    stroke([pos y;pos+33 y],blue,2.1)
    label(pos+46,y,'Guide',18,ink,false)
    pos = pos+134;
end
patch(ax,pos+[0 21 21 0],y+[-9 -9 9 9],gray,'EdgeColor',rule)
label(pos+34,y,'Target',18,ink,false)
if W==1800
    if mixed
        caption = 'Rough surface    /    Mean 3D tip error';
    elseif D.Shape=="Y"
        caption = 'Y-shaped junction';
    else
        caption = 'Smooth surface    /    All eight arms grow';
    end
    label(744,y,caption,19,sub,true)
end
label(W-549,y,sprintf('Step   %02d / %02d',j-1,K),19,ink,true)
stroke([W-379 y;W-37 y],rule,4)
p = W-379+342*(j-1)/K;
stroke([W-379 y;p y],teal,4)
dots([p y],9,teal,white,1.1)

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
        text(ax,x,y,msg,'FontName','Helvetica','FontUnits','normalized','FontSize',sizePx/H,...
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
