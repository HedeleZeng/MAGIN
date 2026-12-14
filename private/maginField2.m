function [dV,Ctrl] = maginField2(P,G,t,tNext,h,Options)
% Two scales, as in MAGIN. Long-range motion first, then local residuals.
n = numel(P.u);
X = P.Vertices(1:n,:);
D = maginGuide(G,P.u,1);
old = maginGuide(G,P.u,t);
goal = maginGuide(G,P.u,tNext);
% Move along the local branch tangent, feeding back the current residual.
velocity = goal-old + 0.78*(old-X);
e = vecnorm(D-X,2,2);
bend = min(1,max(maginTurn(X),maginTurn(D))/0.72);
change = min(1,e/(4*h));
% Density of actual observations falling into the current material cells.
den = observationCount(P.u,G.SourceU)+observationCount(P.u,G.TargetU);
density = min(1,den/max(2*mean(den),1));
gradient = vecnorm(circshift(velocity,1)-circshift(velocity,-1),2,2);
score = min(1,0.52*bend+0.27*change+0.21*density+0.35*min(1,gradient/h));
if ~Options.Adaptive, score = 0.24*ones(n,1); end
W = 1+1.25*score;
coarse = maginGrid(X,score,W,4.25*h,[]);
[wide,A] = maginFit(X,velocity,coarse,3.1*h,0.015,W,P.Vertices);
residual = velocity-wide(1:n,:);
if Options.Adaptive
    score = max(score,min(1,vecnorm(residual,2,2)/(0.092*h)));
    if tNext==1
        score = max(score,min(1,vecnorm(goal-X,2,2)/(0.038*h)));
    end
end
if Options.Adaptive
    [local,width,center] = maginGrid(X,score,W,3.35*h,[0.28 0.56 0.78]);
else
    [local,width,center] = maginGrid(X,score,W,1.25*h,[]);
end
sigma = min(1.62*h,0.84*width);
[fine,B] = maginFit(X,residual,local,sigma,Options.Lambda,W,P.Vertices);
dV = wide+fine;
Ctrl.Coarse = coarse; Ctrl.Fine = local;
Ctrl.CoarseWidth = 3.1*h; Ctrl.FineWidth = sigma;
Ctrl.Modes = {A,B}; Ctrl.Score = score; Ctrl.SampleCount = den;
Ctrl.CellCenter = center;
Ctrl.CellSize = width;
end

function count = observationCount(u,observed)
edges = (u+[u(2:end);u(1)+1])/2;
start = edges(end)-1;
s = mod(observed-start,1)+start;
count = histcounts(s,[start;edges])';
end
