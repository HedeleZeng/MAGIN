function MAGIN_export(Growth,Regression,folder,Options)
%MAGIN_EXPORT Write a GIF, mesh statistics, boundary tracks and ID events.
%   [G,R] = MAGIN_demo(false);
%   MAGIN_export(G,R,'output')
%   MAGIN_export(G,R,'output',Mode="controls",SaveFrames=true)
%   Existing output files with these names are replaced.

arguments
    Growth
    Regression
    folder (1,1) string
    Options.Mode (1,1) string {mustBeMember(Options.Mode,["tracks","controls","spine"])} = "tracks"
    Options.SaveFrames (1,1) logical = false
    Options.FrameRate (1,1) double {mustBePositive,mustBeFinite} = 12.5
end
if ~isfolder(folder), mkdir(folder); end
S = maginScene(Growth,Regression);
name = "MAGIN_"+Options.Mode;
outFile = fullfile(folder,name+".gif");
fig = figure('Visible','off','Color',S.BG,'Position',[30 40 1200 678],...
    'MenuBar','none','ToolBar','none','InvertHardcopy','off');
cleanup = onCleanup(@()close(fig));
ax = axes(fig,'Position',[0 0 1 1],'Color',S.BG);
for k = 1:S.Frames
    maginDraw(ax,S,k,Options.Mode)
    I = print(fig,'-RGBImage','-r0');
    if Options.SaveFrames
        imwrite(I,fullfile(folder,sprintf('%s_%03d.png',name,k-1)))
    end
    delay = 1/Options.FrameRate;
    if k==S.Frames, delay = 1.25; end
    [im,map] = rgb2ind(I,192,'nodither');
    if k==1
        imwrite(im,map,outFile,'gif','LoopCount',inf,'DelayTime',0.7)
    else
        imwrite(im,map,outFile,'gif','WriteMode','append','DelayTime',delay)
    end
end
for j = 1:2
    R = S.Runs{j};
    stats = addvars(R.Stats,(0:S.Frames-1)','Before',1,'NewVariableNames','Step');
    stem = lower(string(S.Label{j}));
    writetable(stats,fullfile(folder,stem+"_stats.csv"))
    [step,id] = ndgrid(0:S.Frames-1,1:size(R.Pairing.Input,1));
    x = squeeze(R.Pairing.Trajectory(:,1,:))';
    y = squeeze(R.Pairing.Trajectory(:,2,:))';
    tracks = table(step(:),id(:),x(:),y(:),'VariableNames',{'Step','Sample','X','Y'});
    writetable(tracks,fullfile(folder,stem+"_boundary.csv"))
    pair = [R.Pairing.Input R.Pairing.Matched R.Pairing.Registered R.Pairing.Length R.Pairing.Chord];
    endpoint = array2table([(1:size(pair,1))' pair],'VariableNames',...
        {'Sample','SourceX','SourceY','TargetX','TargetY','RegisteredX','RegisteredY','Length','Chord'});
    inputRow = R.Pairing.InputIndex;
    if isempty(inputRow), inputRow = nan(height(endpoint),1); end
    endpoint = addvars(endpoint,inputRow,R.Pairing.u,'After','Sample',...
        'NewVariableNames',{'InputRow','MaterialU'});
    writetable(endpoint,fullfile(folder,stem+"_pairs.csv"))
    events(R.SplitList,{'ParentA','ParentB','Child'},fullfile(folder,stem+"_splits.csv"))
    events(R.CollapseList,{'Retired','CarrierA','CarrierB','WeightB'},...
        fullfile(folder,stem+"_retired.csv"))
end
fprintf('Saved %s\n',outFile)
end

function events(list,names,filename)
steps = repelem((1:numel(list))',cellfun(@(q)size(q,1),list));
out = array2table([steps vertcat(list{:})],'VariableNames',[{'Step'},names]);
writetable(out,filename)
end
