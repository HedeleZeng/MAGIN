function G = maginGuidance3(M,F,opts)
% Select one matching mode before the first step. Never carry a rejected
% skeleton or harmonic term into the spatial fallback.
G.Requested = opts.Guidance;
G.Mode = opts.Guidance;
G.Reason = "";
G.Source = [];
G.Target = [];
G.Path = {};
if any(G.Mode==["baseline","spatial","sh"]), return, end

G.Mode = "spatial";
if isempty(M.Faces) || isempty(F.Faces)
    G.Reason = "Both inputs need closed triangular surfaces.";
    return
end
try
    raw = opts.Skeletons;
    if isempty(raw)
        raw = {MAGIN_skeleton(M,Executable=opts.Executable),...
               MAGIN_skeleton(F,Executable=opts.Executable)};
    end
    [A,msg] = maginBranches3(M,raw{1});
    if msg~="", G.Reason = "Source: "+msg; return, end
    [B,msg] = maginBranches3(F,raw{2});
    if msg~="", G.Reason = "Target: "+msg; return, end
catch err
    if ~any(strcmp(err.identifier,{'MAGIN:NoCGAL','MAGIN:ExtractionFailed'}))
        rethrow(err)
    end
    G.Reason = string(err.message);
    return
end
if numel(A)~=numel(B)
    G.Reason = "Different numbers of reliable branches.";
    return
end

% Reciprocal, well separated headings avoid forced matches at a fork.
cost = acosd(max(-1,min(1,vertcat(A.Heading)*vertcat(B.Heading)')));
[angles,order] = sort(cost,2);
[reverse,back] = sort(cost,1);
ids = order(:,1);
if any(angles(:,1)>35) || any(back(1,ids)~=(1:numel(A))) || ...
        any(angles(:,2)-angles(:,1)<10) || any(reverse(2,:)-reverse(1,:)<10)
    G.Reason = "Ambiguous or misaligned branch directions.";
    return
end
B = B(ids);
for j = 1:numel(A)
    % Both sections use the same initial transverse axis.
    [~,k] = min(abs(A(j).T(1,:))+abs(B(j).T(1,:)));
    axis = zeros(1,3); axis(k) = 1;
    [A(j).T,A(j).N,A(j).B] = maginFrame3(A(j).C,axis);
    [B(j).T,B(j).N,B(j).B] = maginFrame3(B(j).C,axis);
end
G.Mode = "skeleton";
if opts.Guidance=="hybrid", G.Mode = "hybrid"; end
G.Source = A; G.Target = B;
G.Angles = angles(:,1);
G.TargetOrder = ids;
end
