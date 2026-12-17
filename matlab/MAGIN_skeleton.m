function S = MAGIN_skeleton(mesh,Options)
%MAGIN_SKELETON Extract a mean curvature flow graph with the CGAL helper.
%   S = MAGIN_skeleton(M) returns Nodes, Edges, Component and NodeOfVertex.
%   S.NodeOfVertex(S.InputToVertex) maps input rows to skeleton node IDs.
%   To reuse an extraction, pass Skeletons={S,T} to MAGIN3D.
%   Set Executable to an absolute path for a nonstandard build location.
arguments
    mesh
    Options.Executable (1,1) string = ""
end

P = maginInput3(mesh,[]);
if isempty(P.Faces)
    error('MAGIN:SurfaceRequired','CGAL requires a closed triangular surface.')
end
S = maginCGAL3(P,Options.Executable,false);
end
