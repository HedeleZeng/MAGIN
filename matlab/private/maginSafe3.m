function [step,alpha,nRepair] = maginSafe3(V,F,dV)
% A small triangle should not set the step size of the entire surface.
% Project violated signed area constraints onto their linearizations first.
% Backtrack globally only when the projections cannot resolve all violations.
% This local check cannot rule out intersections between distant triangles.
alpha = 1; step = dV; nRepair = 0;
if isempty(F), return, end
a = F(:,1); b = F(:,2); c = F(:,3);
N0 = cross(V(b,:)-V(a,:),V(c,:)-V(a,:),2);
area = sum(N0.^2,2);
touched = false(size(area));
while alpha>=2^-14
    step = alpha*dV;
    for iter = 1:24
        Q = V+step;
        ab = Q(b,:)-Q(a,:); ac = Q(c,:)-Q(a,:);
        signed = sum(cross(ab,ac,2).*N0,2);
        bad = signed<0.18*area;
        if ~any(bad)
            nRepair = nnz(touched);
            return
        end
        touched = touched | bad;
        gb = cross(ac(bad,:),N0(bad,:),2);
        gc = cross(N0(bad,:),ab(bad,:),2);
        ga = -gb-gc;
        amount = (0.55*area(bad)-signed(bad))./max(sum(ga.^2+gb.^2+gc.^2,2),realmin);
        ids = F(bad,:);
        [v,~,ix] = unique(ids(:));
        weights = sparse(ix,(1:numel(ix))',1,numel(v),numel(ix));
        adjust = weights*[amount.*ga;amount.*gb;amount.*gc];
        step(v,:) = step(v,:)+adjust./sum(weights,2);
    end
    alpha = 0.5*alpha;
end
error('MAGIN:Fold3','The surface update is unstable. Check geometry and initial pose.');
end
