function fig = MAGIN_viewer3D(D,Options)
%MAGIN_VIEWER3D Inspect the same IDs and view across 3-D histories.
%   Space pauses or replays. Left/right step. Click the timeline to jump.
%   Press 1 for tracking, 2 for SH/hybrid or 3 for control points.
%   A/D rotate, W/S tilt, R resets the view. No registration is rerun.
%   MAGIN_viewer3D(D,Mode="sh",GIF="harmonics.gif") exports instead.
arguments
    D (1,1) struct
    Options.Mode (1,1) string {mustBeMember(Options.Mode,["tracks","sh","controls"])} = "tracks"
    Options.GIF (1,1) string = ""
end

bg = [246 249 251]/255;
mode = Options.Mode;
[width,height] = maginViewSize3(D,mode);
fig = figure('Name',['MAGIN 3D   |   Space  Play/pause    Arrows  Step    1  Tracking'...
    '    2  Harmonics    3  Controls    A/D  Rotate    W/S  Tilt    R  Reset view'],...
    'Visible','off','NumberTitle','off','MenuBar','none','ToolBar','none',...
    'Units','pixels','Position',[40 40 width height],'Color',bg,'InvertHardcopy','off');
ax = axes(fig,'Position',[0 0 1 1],'Color',bg);
k = 1; frames = numel(D.Skeleton.History);
yaw = -12; tilt = 0;
running = false;

if Options.GIF~=""
    cleanup = onCleanup(@()close(fig));
    for frame = 1:frames
        maginDraw3(ax,D,frame,mode,yaw,tilt)
        rgb = print(fig,'-RGBImage','-r0');
        [I,map] = rgb2ind(rgb,256,'nodither');
        delay = 0.14;
        if frame==frames, delay = 1.8; end
        if frame==1
            imwrite(I,map,Options.GIF,'gif','LoopCount',inf,'DelayTime',0.9)
        else
            imwrite(I,map,Options.GIF,'gif','WriteMode','append','DelayTime',delay)
        end
    end
    fig = [];
    return
end

fitWindow()
set(fig,'WindowKeyPressFcn',@keypress,'WindowButtonDownFcn',@jump,'Visible','on')
play()

    function fitWindow()
        [width,height] = maginViewSize3(D,mode);
        screen = get(groot,'ScreenSize');
        factor = min([1,(screen(3)-72)/width,(screen(4)-110)/height]);
        fig.Position(3:4) = round(max(0.25,factor)*[width height]);
        movegui(fig,'center')
    end
    function play()
        if running, return, end
        if k==frames, k = 1; end
        running = true;
        while isgraphics(fig) && running
            start = tic;
            maginDraw3(ax,D,k,mode,yaw,tilt)
            drawnow
            if k==frames, break, end
            pause(max(0,0.14-toc(start)))
            if running, k = k+1; end
        end
        running = false;
    end
    function keypress(~,event)
        before = mode;
        switch event.Key
            case 'space'
                if running, running = false; else, play(), end
                return
            case {'leftarrow','rightarrow'}
                running = false;
                k = min(frames,max(1,k+2*strcmp(event.Key,'rightarrow')-1));
            case '1'
                mode = "tracks";
            case '2'
                mode = "sh";
            case '3'
                mode = "controls";
            case 'a'
                yaw = yaw-10;
            case 'd'
                yaw = yaw+10;
            case 'w'
                tilt = tilt+10;
            case 's'
                tilt = tilt-10;
            case 'r'
                yaw = -12; tilt = 0;
            otherwise
                return
        end
        if mode~=before, fitWindow(), end
        maginDraw3(ax,D,k,mode,yaw,tilt)
    end
    function jump(~,~)
        xy = get(ax,'CurrentPoint');
        if abs(xy(1,2)-(height-41))>25 || xy(1,1)<width-395, return, end
        running = false;
        k = 1+round(max(0,min(1,(xy(1,1)-(width-379))/342))*(frames-1));
        maginDraw3(ax,D,k,mode,yaw,tilt)
    end
end
