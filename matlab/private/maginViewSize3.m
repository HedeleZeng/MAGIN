function [w,h] = maginViewSize3(D,mode)
% Use the same canvas dimensions for playback, hit testing and export.
w = 1200; h = 682;
if mode=="tracks" && isfield(D,'BSpline'), w = 1800; end
if isfield(D,'Metrics') && (D.Shape~="Y" || w==1800), h = 780; end
end
