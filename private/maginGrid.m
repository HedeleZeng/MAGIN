function [C,width,cellCenter] = maginGrid(X,score,W,spacing,threshold)
% Split only occupied grid cells. Works for both XY and XYZ samples.
% Each accepted cell contributes one center. Fit the center to the
% weighted sample locations with a small penalty for leaving the cell center.
active = (1:size(X,1))';
origin = mean(X,1)-spacing/2;
d = size(X,2);
C = zeros(size(X)); cellCenter = C;
width = zeros(size(X,1),1);
k = 0;
for level = 1:(numel(threshold)+1)
    if isempty(active), break, end
    [bin,~,ix] = unique(floor((X(active,:)-origin)/spacing),'rows');
    peak = accumarray(ix,score(active),[],@max);
    split = false(size(peak));
    if level<=numel(threshold)
        split = peak>threshold(level) & accumarray(ix,1)>1;
    end
    which = k+(1:nnz(~split));
    centers = (bin(~split,:)+0.5)*spacing+origin;
    total = accumarray(ix,W(active));
    for j = 1:d
        average = accumarray(ix,W(active).*X(active,j))./total;
        C(which,j) = 0.94*average(~split)+0.06*centers(:,j);
    end
    cellCenter(which,:) = centers;
    width(which) = spacing;
    k = k+numel(which);
    active = active(split(ix));
    spacing = spacing/2;
end
C = C(1:k,:); width = width(1:k); cellCenter = cellCenter(1:k,:);
end
