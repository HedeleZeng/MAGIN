function G = maginPair(M,F,method)
% Establish a cyclic material coordinate shared by the two measured loops.
% A protrusion has two flanks. Match their common base to the simpler loop,
% and average the two flanks to estimate an internal growth direction.
G.Branched = false;
G.Spine = {};
G.Contraction = {};
G.Reverse = M.Compactness<F.Compactness;
if G.Reverse
    D = M; B = F;
else
    D = F; B = M;
end
if ~strcmp(method,'cyclic') && ~isempty(D.Valleys) && B.Compactness>0.74
    G = branchMap(G,D,B);
end
if ~G.Branched
    if strcmp(method,'branches')
        error('MAGIN:Pairing','No reliable flank pairing. Try Guide = cyclic or check the outlines.');
    end
    G = cyclicMap(G,D,B);
end
if G.Reverse
    G.SourceU = G.DetailU; G.TargetU = B.u;
else
    G.SourceU = B.u; G.TargetU = G.DetailU;
end
[G.a,ix] = sort(G.DetailU);
G.X = D.Vertices(ix,:);
G.b = B.u;
G.Y = B.Vertices;

end

function G = branchMap(G,D,B)
n = numel(D.Radius);
k = numel(D.Valleys);
root = D.Samples(D.Valleys,:)-D.Center;
simple = B.Samples-B.Center;
dist = (root(:,1)-simple(:,1)').^2+(root(:,2)-simple(:,2)').^2;
[~,id] = min(dist,[],2);
b = (id-1)/n;
span = mod(diff([b;b(1)]),1);
if any(span<0.028) || abs(sum(span)-1)>1e-8, return, end
b = b(1)+[0;cumsum(span)];
a = (D.Valleys-1)/n;
tip = (D.Tips-1)/n;
tip = a + mod(tip-a,1);
a = [a;a(1)+1];
x = reshape([a(1:k),tip]',[],1);
y = reshape([b(1:k),b(1:k)+span/2]',[],1);
f = mod(D.u-a(1),1)+a(1);
G.DetailU = mod(interp1([x;a(end)],[y;b(end)],f,'linear','extrap'),1);
G.Roots = b;
G.Tips = mod(b(1:k)+span/2,1);
% Average corresponding positions from the two flanks. Smooth the
% centerline before estimating a tangent, especially at a rounded cap.
z = linspace(0,1,101)';
spine = cell(k,1);
profiles = cell(k,1);
for i = 1:k
    right = maginPeriodic(D.u,D.Vertices,a(i)+z*(tip(i)-a(i)));
    left = maginPeriodic(D.u,D.Vertices,a(i+1)-z*(a(i+1)-tip(i)));
    [c,profiles{i}] = maginContract(right,left);
    if mean(inpolygon(c(:,1),c(:,2),D.Vertices(:,1),D.Vertices(:,2)))<0.9
        return
    end

    angle = unwrap(atan2(gradient(c(:,2)),gradient(c(:,1))));
    angle = movmean(angle,9);
    halfWidth = 0.5*vecnorm(right-left,2,2);
    spine{i} = [z,c,angle,halfWidth];
end
G.Spine = spine;
G.Contraction = profiles;
G.Branched = true;
end

function G = cyclicMap(G,D,B)
% No distinctive branches. Find the least-cost cyclic shift, retaining order.
n = numel(D.Radius);
X = (D.Samples-D.Center)/D.Length;
Y = (B.Samples-B.Center)/B.Length;
corr = sum(real(ifft(conj(fft(Y)).*fft(X))),2);
corr = corr + 0.004*real(ifft(conj(fft(B.Turn)).*fft(D.Turn)));
[~,shift] = max(corr);
G.DetailU = mod(D.u-(shift-1)/n,1);
G.Roots = [];
G.Tips = [];
end
