function [R,M,F,D] = MAGIN_demo3D(showFigure)
%MAGIN_DEMO3D Track original tips while eight octopus arms extend.
%   [R,M,F,D] = MAGIN_demo3D(false) skips graphics. R is the skeleton run.
%   D holds the histories and evaluation tables. M and F are sampled
%   independently, so their row indices do not identify corresponding tips.
%   Use MAGIN_viewer3D(D) to replay, or MAGIN_compare3D("mixed") for growth and regression.
if nargin==0, showFigure = true; end
D = MAGIN_compare3D("octopus");
R = D.Skeleton;
M = D.Source;
F = D.Target;
if showFigure, MAGIN_viewer3D(D); end
end
