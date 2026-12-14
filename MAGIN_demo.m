function [Growth,Regression] = MAGIN_demo(showFigure)
%MAGIN_DEMO Register a circle and a curled eight-arm outline both ways.
%   MAGIN_demo                          play the result
%   [G,R] = MAGIN_demo(false);          compute without a figure
%   MAGIN_export(G,R,'output')          render the two runs
if nargin==0, showFigure = true; end

%% Prepare two independent outlines
[Circle,Octopus] = MAGIN_shapes;

%% Growth and regression
Growth = MAGIN2D(Circle,Octopus);
Regression = MAGIN2D(Octopus,Circle);

%% Inspect the actual steps
printStats('Growth',Growth)
printStats('Contraction',Regression)
if showFigure
    MAGIN_viewer(Growth,Regression)
end
end

function printStats(name,R)
T = R.Stats;
fprintf('%s   %d -> %d faces   mean contour distance %.5f -> %.5f\n',...
    name,T.Faces(1),T.Faces(end),T.MeanDistance(1),T.MeanDistance(end));
end
