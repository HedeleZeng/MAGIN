function [scores,tips,steps] = compare_tracking(folder,useCGAL)
%COMPARE_TRACKING Write synthetic endpoint, ID and step tables.
%   addpath('matlab','examples')
%   compare_tracking('output')          % saved CGAL graphs
%   compare_tracking('output',true)     % also extract and check the meshes
arguments
    folder (1,1) string = "output"
    useCGAL (1,1) logical = false
end
if ~isfolder(folder), mkdir(folder), end
scores = table; tips = table; steps = table;
for shape = ["octopus","mixed","Y"]
    D = MAGIN_compare3D(shape,Reextract=useCGAL,Intersections=useCGAL);
    keys = ["BSpline" "Baseline" "Skeleton" "SH" "Hybrid"];
    if ~isfield(D,'BSpline'), keys = keys(2:end); end
    T = D.Summary(cellstr(keys),:);
    method = keys'; method(method=="BSpline") = "B-spline + ICP";
    T.Properties.RowNames = {};
    scores = [scores;addvars(T,repmat(shape,height(T),1),method,'Before',1,...
        'NewVariableNames',{'Shape','Method'})]; %#ok<AGROW>
    Q = D.Points(D.Tips,:);
    if ~isfield(D,'BSpline')
        Q.EndBSpline = nan(height(Q),1);
        Q.PathBSpline = Q.EndBSpline; Q.LengthBSpline = Q.EndBSpline;
    end
    tips = [tips;addvars(Q,repmat(shape,height(Q),1),'Before',1,...
        'NewVariableNames','Shape')]; %#ok<AGROW>
    writetable(D.Points,fullfile(folder,shape+"_points.csv"))
    writetable(D.Frames,fullfile(folder,shape+"_steps.csv"))
    for j = 1:numel(keys)
        name = keys(j); count = height(D.Frames);
        growth = nan(count,1); regression = growth;
        if shape=="mixed"
            growth = D.Frames.("GrowthTips"+name);
            regression = D.Frames.("RegressionTips"+name);
        elseif shape=="octopus"
            growth = D.Frames.("Tips"+name);
        end
        tracks = table(repmat(shape,count,1),repmat(method(j),count,1),D.Frames.Step,...
            D.Frames.("ID"+name),D.Frames.("Tips"+name),growth,regression,...
            'VariableNames',{'Shape','Method','Step','MeanIDError','TipError',...
            'GrowthTipError','RegressionTipError'});
        steps = [steps;[tracks D.Metrics.(name)]]; %#ok<AGROW>
        writetable(D.Checks.(name),fullfile(folder,shape+"_"+name+"_quality.csv"))
    end
end
writetable(scores,fullfile(folder,"scores.csv"))
writetable(tips,fullfile(folder,"tips.csv"))
writetable(steps,fullfile(folder,"steps.csv"))
end
