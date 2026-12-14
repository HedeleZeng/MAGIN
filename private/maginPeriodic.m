function Y = maginPeriodic(t,X,u)
% Piecewise linear interpolation on a closed curve with a movable seam.
q = mod(u-t(1),1)+t(1);
Y = interp1([t;t(1)+1],X([1:end 1],:),q,'linear','extrap');
end
