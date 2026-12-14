function angle = maginTurn(V)
% Absolute angle between successive unit tangents in radians.
a = V-circshift(V,1);
b = circshift(a,-1);
angle = abs(atan2(a(:,1).*b(:,2)-a(:,2).*b(:,1),sum(a.*b,2)));
end
