function [R,M,F] = MAGIN_demo3D(showFigure)
%MAGIN_DEMO3D Register a synthetic surface with two growing protrusions.
%   [R,M,F] = MAGIN_demo3D(false);       % no graphics
%   cloud = MAGIN3D(M.Vertices,F.Vertices);
%   Input rows correspond only for evaluation. The fit uses spatial queries.

if nargin==0, showFigure = true; end
%% Synthetic triangular surface, sampled on a Fibonacci sphere
n = 1600;
z = (1:2:2*n-1)'/n-1;
phi = (1:n)'*pi*(3-sqrt(5));
X = [sqrt(1-z.^2).*[cos(phi) sin(phi)] z];
F0 = convhull(X);
D = [1 -0.2 0.22;-0.26 -0.44 1];
D = D./vecnorm(D,2,2);
bump = exp(-max(0,2-2*X*D')./[0.18 0.11]);
M.Faces = F0;
M.Vertices = X+(bump.*[0.22 0.12])*D;
F.Faces = F0;
F.Vertices = X+(bump.*[0.77 0.57])*D;

%% Only coordinates and connectivity are passed to the solver
R = MAGIN3D(M,F,Iterations=8);
err0 = mean(vecnorm(M.Vertices-F.Vertices,2,2));
err1 = mean(vecnorm(R.RegisteredV(1:n,:)-F.Vertices,2,2));
fprintf('Mean error at known source IDs   %.5f -> %.5f\n',err0,err1)
if ~showFigure, return, end

%% Surface, samples and the fitted mesh at the same scale and pose
bg = [246 249 251]/255;
ink = [21 45 61]/255;
sub = [72 96 115]/255;
teal = [0 123 112]/255;
orange = [201 69 31]/255;
fig = figure('Color',bg,'Position',[40 40 1200 480],...
    'MenuBar','none','ToolBar','none','InvertHardcopy','off','Name','MAGIN   |   Surface registration');
head = axes(fig,'Position',[0 0 1 1],'Color','none');
hold(head,'on'); axis(head,[0 1200 0 480]); axis(head,'off')
plot(head,[400 400 nan 800 800],[86 454 nan 86 454],'-','Color',[0.66 0.75 0.81])
plot(head,[28 1172],[79 79],'-','Color',[0.66 0.75 0.81])
names = {'Source mesh','Target samples','Registered mesh'};
details = {sprintf('%d vertices    /    %d faces',n,size(F0,1)),...
    sprintf('%d points from the target surface',n),...
    sprintf('%d new vertices marked in orange',sum(R.Stats.Splits))};
for k = 1:3
    x = (k-1)*400;
    caption(head,x+28,442,names{k},26,ink,'bold')
    caption(head,x+28,405,details{k},18,sub,'normal')
    ax = axes(fig,'Position',[(x+12)/1200 88/480 376/1200 296/480]);
    hold(ax,'on')
    if k==2
        V = F.Vertices;
        lightness = (V(:,2)-min(V(:,2)))/(max(V(:,2))-min(V(:,2)));
        color = [0.03 0.26 0.38]+lightness.*[0.10 0.53 0.39];
        scatter3(ax,V(:,1),V(:,2),V(:,3),9,color,'filled')
    else
        if k==1
            V = M.Vertices; faces = M.Faces;
        else
            V = R.RegisteredV; faces = R.RegisteredF;
        end
        patch(ax,'Faces',faces,'Vertices',V,'FaceColor',[0.31 0.81 0.74],...
            'EdgeColor',[0.07 0.32 0.36],'LineWidth',0.4,'FaceLighting','gouraud',...
            'AmbientStrength',0.51,'DiffuseStrength',0.57,'SpecularStrength',0.08)
        if k==3
            pt = V(n+1:end,:);
            scatter3(ax,pt(:,1),pt(:,2),pt(:,3),28,orange,'filled','MarkerEdgeColor','w')
        end
    end
    axis(ax,'equal'); axis(ax,'off')
    xlim(ax,[-1.15 1.95]); ylim(ax,[-1.15 1.15]); zlim(ax,[-1.15 1.75])
    view(ax,[-15 16]); camlight(ax,'headlight')
end
caption(head,28,39,'Mean distance at known IDs',19,sub,'normal')
caption(head,306,39,sprintf('%.4f   to   %.4f',err0,err1),21,teal,'bold')
caption(head,624,39,'Mean nearest-vertex distance',19,sub,'normal')
caption(head,918,39,sprintf('%.4f   to   %.4f',R.Stats.MeanDistance([1 end])),21,teal,'bold')
end

function caption(ax,x,y,s,sz,c,weight)
text(ax,x,y,s,'FontName','Helvetica','FontUnits','pixels','FontSize',sz,...
    'Color',c,'FontWeight',weight,'VerticalAlignment','middle','Interpreter','none')
end
