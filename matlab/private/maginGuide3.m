function [Q,spine] = maginGuide3(X,G,A,B,t)
% Travel along the longer measured arc in either growth or retraction.
% Correct for the difference between its proximal shape and the other arm.
Q = X;
spine = cell(1,numel(A));
for k = 1:numel(A)
    a = A(k); b = B(k);
    i = a.Members; s = G.S(i);
    u = s/a.L;
    scale = 1+t*(G.Ratio(i)-1);
    off = G.Offset(i,:);
    long = b;
    if a.L>b.L, long = a; end
    lengthNow = (1-t)*a.L+t*b.L;
    target = carry(long,u*lengthNow,off,scale);
    if a.L>b.L
        target = target+t*(carry(b,u*b.L,off,G.Ratio(i))-carry(a,u*b.L,off,G.Ratio(i)));
    else
        target = target+(1-t)*(X(i,:)-carry(b,s,off,ones(size(s))));
    end
    Q(i,:) = X(i,:)+G.Weight(i).*(target-X(i,:));
    v = linspace(0,1,65)';
    line = maginSection3(long,v*lengthNow);
    if a.L>b.L
        line = line+t*(maginSection3(b,v*b.L)-maginSection3(a,v*b.L));
    else
        line = line+(1-t)*(maginSection3(a,v*a.L)-maginSection3(b,v*a.L));
    end
    spine{k} = [(1-t)*a.Hub+t*b.Hub;line];
end
end

function p = carry(A,s,off,scale)
[C,N,B,T] = maginSection3(A,s);
p = C+scale.*(off(:,1).*N+off(:,2).*B+off(:,3).*T);
end
