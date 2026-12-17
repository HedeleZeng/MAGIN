function D = maginBlend3(V,guide,D,N,weight,h,t)
% Limit remote surface votes while a tip is still growing. Increase the
% contribution from nearby surface evidence toward the final iterations.
d = vecnorm(D,2,2);
surface = D.*min(1,0.95*h./max(d,eps(h)));
normal = sum(surface.*N,2).*N;
surface = 0.88*normal+0.12*surface;
alpha = 0.24+weight.*(0.67-0.28*t^4);
gate = (0.06+0.94*t^4)./(1+(d/(2.2*h)).^2);
D = alpha.*(guide-V)+(1-alpha).*gate.*surface;
end
