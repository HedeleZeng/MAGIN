function S = maginCGAL3(P,exe,checkOnly)
% One isolated CGAL process per extraction or surface check.
if exe==""
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    folder = fullfile(root,'native','build');
    name = 'magin_skeleton';
    if ispc, name = [name '.exe']; end
    exe = string(fullfile(folder,'Release',name));
    if ~isfile(exe), exe = string(fullfile(folder,name)); end
end
if ~isfile(exe)
    error('MAGIN:NoCGAL','CGAL helper not found. See native/README.md.')
end
if ~usejava('jvm')
    error('MAGIN:NoCGAL','Start MATLAB with Java to run the CGAL helper.')
end

%% Isolate each invocation. Pass file names as arguments without a shell.
folder = tempname;
mkdir(folder)
cleanup = onCleanup(@()rmdir(folder,'s'));
input = fullfile(folder,'mesh.off');
prefix = fullfile(folder,'skeleton');
log = fullfile(folder,'diagnostics.txt');
writeOFF(input,P)
try
    args = {char(exe),input,prefix};
    if checkOnly, args = {char(exe),'--check',input}; end
    command = java.lang.ProcessBuilder(args);
    command.redirectErrorStream(true);
    command.redirectOutput(java.io.File(log));
    process = command.start();
catch err
    error('MAGIN:NoCGAL','Cannot start the CGAL helper. %s',err.message)
end
stop = onCleanup(@()process.destroyForcibly());
status = process.waitFor();
if checkOnly && any(status==[0 2])
    S = status==2;
    return
end
if status~=0
    error('MAGIN:ExtractionFailed','CGAL extraction failed. %s',strtrim(fileread(log)))
end
A = readRows([prefix '_vertices.csv'],5);
B = readRows([prefix '_edges.csv'],3);
C = readRows([prefix '_map.csv'],3);
n = size(P.Vertices,1);
if isempty(A) || ~isequal(A(:,1),(1:size(A,1))') || ...
        ~isequal(sort(C(:,1)),(1:n)') || any(~isfinite(A),'all') || ...
        any(C(:,2)<1 | C(:,2)>size(A,1))
    error('MAGIN:ExtractionFailed','CGAL did not return a complete vertex map.')
end
S.Nodes = A(:,2:4);
S.Edges = B(:,1:2);
S.Component = A(:,5);
S.NodeOfVertex = zeros(n,1);
S.NodeOfVertex(C(:,1)) = C(:,2);
S.InputToVertex = P.InputToVertex;
% Bind reusable graphs to the geometry that was actually contracted.
S.Vertices = P.Vertices;
S.Faces = P.Faces;
end

function writeOFF(file,P)
f = fopen(file,'wt');
assert(f>=0,'MAGIN:WriteOFF','Cannot write the temporary OFF mesh.')
cleanup = onCleanup(@()fclose(f));
fprintf(f,'OFF\n%d %d 0\n',size(P.Vertices,1),size(P.Faces,1));
fprintf(f,'%.17g %.17g %.17g\n',P.Vertices');
fprintf(f,'3 %d %d %d\n',P.Faces'-1);
end

function A = readRows(file,n)
f = fopen(file,'rt');
assert(f>=0,'MAGIN:ExtractionFailed','Missing CGAL output file.')
cleanup = onCleanup(@()fclose(f));
fgetl(f);
data = textscan(f,repmat('%f',1,n),'Delimiter',',','CollectOutput',true);
A = reshape(data{1},[],n);
end
