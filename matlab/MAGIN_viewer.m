function fig = MAGIN_viewer(Growth,Regression)
%MAGIN_VIEWER Interactive MATLAB replay of saved registration steps.
%   Space pauses/restarts, arrows step, 1/2/3 change the visible layers.
%   Click the time line to jump. No registration is recomputed.
S = maginScene(Growth,Regression);
fig = figure('Name','MAGIN   |   Space to play / pause     Arrows to step     1  Paths     2  Controls     3  Guides',...
    'NumberTitle','off','MenuBar','none','ToolBar','none','Color',S.BG,...
    'Units','pixels','Position',[60 60 1200 678],'Resize','off');
movegui(fig,'center')
ax = axes(fig,'Position',[0 0 1 1],'Color',S.BG);
k = 1;
mode = 'tracks';
running = false;
set(fig,'WindowKeyPressFcn',@keyPress,'WindowButtonDownFcn',@jump)
play()

    function play()
        if running, return, end
        if k==S.Frames, k = 1; end
        running = true;
        while isgraphics(fig) && running
            start = tic;
            maginDraw(ax,S,k,mode)
            drawnow
            if k==S.Frames, break, end
            pause(max(0,0.075-toc(start)))
            if running, k = k+1; end
        end
        running = false;
    end

    function keyPress(~,event)
        switch event.Key
            case 'space'
                if running, running = false; else, play(), end
                return
            case {'leftarrow','rightarrow'}
                running = false;
                k = min(S.Frames,max(1,k+2*strcmp(event.Key,'rightarrow')-1));
            case '1'
                mode = 'tracks';
            case '2'
                mode = 'controls';
            case '3'
                mode = 'spine';
            otherwise
                return
        end
        maginDraw(ax,S,k,mode)
    end

    function jump(~,~)
        xy = get(ax,'CurrentPoint');
        if abs(xy(1,2)-52)>25, return, end
        running = false;
        t = max(0,min(1,(xy(1,1)-421)/529));
        k = 1+round(t*(S.Frames-1));
        maginDraw(ax,S,k,mode)
    end
end
