function [scores,tips] = compare_tracking(folder,useCGAL)
%COMPARE_TRACKING Write matched synthetic scores, per-ID and per-step data.
%   addpath('matlab','examples')
%   compare_tracking('output')          % saved CGAL graphs
%   compare_tracking('output',true)     % re-extract and test crossings
arguments
    folder (1,1) string = "output"
    useCGAL (1,1) logical = false
end
if ~isfolder(folder), mkdir(folder), end
scores = table; tips = table;
for shape = ["octopus","Y"]
    D = MAGIN_compare3D(shape,Reextract=useCGAL,Intersections=useCGAL);
    T = D.Summary;
    method = string(T.Properties.RowNames);
    T.Properties.RowNames = {};
    scores = [scores;addvars(T,repmat(shape,height(T),1),method,'Before',1,...
        'NewVariableNames',{'Shape','Method'})]; %#ok<AGROW>
    Q = D.Points(D.Tips,:);
    tips = [tips;addvars(Q,repmat(shape,height(Q),1),'Before',1,...
        'NewVariableNames','Shape')]; %#ok<AGROW>
    writetable(D.Points,fullfile(folder,shape+"_points.csv"))
    writetable(D.Frames,fullfile(folder,shape+"_steps.csv"))
    for name = method'
        writetable(D.Checks.(name),fullfile(folder,shape+"_"+name+"_quality.csv"))
    end
end
writetable(scores,fullfile(folder,"scores.csv"))
writetable(tips,fullfile(folder,"tips.csv"))
end
