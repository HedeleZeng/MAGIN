function [R,M,F,D] = MAGIN_demo3D(showFigure)
%MAGIN_DEMO3D Compare four ways to register short and extended octopus arms.
%   [R,M,F,D] = MAGIN_demo3D(false) skips graphics. R is the skeleton run.
%   D holds all four histories and evaluation tables. M and F are sampled
%   independently, so their row indices do not identify corresponding tips.
%   Use MAGIN_viewer3D(D) to replay, or MAGIN_compare3D("Y") for the fork.
if nargin==0, showFigure = true; end
D = MAGIN_compare3D("octopus");
R = D.Skeleton;
M = D.Source;
F = D.Target;
if showFigure, MAGIN_viewer3D(D); end
end
