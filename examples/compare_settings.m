function Results = compare_settings
%COMPARE_SETTINGS Compare control placement and mesh updates, in both directions.
%   addpath('matlab','examples')
%   Results = compare_settings;
%   A guarded failure remains visible. The uniform control grid has a
%   different number of sites, so these comparisons do not isolate cost.

[Circle,Octopus] = MAGIN_shapes;
data = {Circle,Octopus;Octopus,Circle};
direction = ["Growth";"Contraction"];
setting = ["Adaptive";"Uniform";"No splits";"Fine, no splits"];
h = max([max(Circle)-min(Circle),max(Octopus)-min(Octopus)])/43;
rows = cell(8,1);
for i = 1:2
    for j = 1:4
        status = "OK"; stats = nan(1,7);
        spacing = h;
        if j==4, spacing = h/2; end
        try
            R = MAGIN2D(data{i,1},data{i,2},Adaptive=j~=2,Remesh=j<3,ElementSize=spacing);
            S = R.Stats;
            stats = [S.Faces(1) S.Faces(end) mean(S.LocalControls(2:end))...
                sum(S.Splits) sum(S.Retired) S.MeanDistance(end) S.Hausdorff(end)];
            if ~R.Completed, status = "Incomplete"; end
        catch ME
            if ~strcmp(ME.identifier,'MAGIN:Fold'), rethrow(ME), end
            status = string(ME.message);
        end
        values = array2table(stats,'VariableNames',{'StartFaces','EndFaces','MeanSites',...
            'Splits','Retired','MeanDistance','SampledHausdorff'});
        rows{4*(i-1)+j} = [table(direction(i),setting(j),status,...
            'VariableNames',{'Direction','Setting','Status'}),values];
    end
end
Results = vertcat(rows{:});
disp(Results)
end
