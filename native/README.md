# CGAL skeleton extraction

[Overview](../README.md) · [How the guide works](../docs/method.md#three-dimensional-surfaces-and-point-clouds) · [Comparison](../docs/comparison.md)

The [MATLAB wrapper](../matlab/MAGIN_skeleton.m) runs [mesh_contraction.cpp](mesh_contraction.cpp) as a separate process. The three benchmark shapes and the small-bulge test include saved CGAL graphs in [matlab/data](../matlab/data). Build this helper to extract new graphs or check mesh self-intersections.

## Build from the repository root

Use CMake 3.22 or later, a C++17 compiler, CGAL and Eigen3. MATLAB uses a JVM to start the program. No MEX compilation is needed.

With these libraries on the CMake search path, run

```sh
cmake -S native -B native/build -DCMAKE_BUILD_TYPE=Release
cmake --build native/build --config Release
```

On Windows with Visual Studio 2022 and vcpkg, set `VCPKG_ROOT` to your vcpkg directory. Install the dependencies if needed and configure the build with the toolchain file.

```powershell
& "$env:VCPKG_ROOT\vcpkg.exe" install cgal:x64-windows eigen3:x64-windows
cmake -S native -B native/build -G "Visual Studio 17 2022" -A x64 "-DCMAKE_TOOLCHAIN_FILE=$env:VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake"
cmake --build native/build --config Release
```

Tested on Windows with MSVC 19.43, CGAL 6.0.1, Eigen 3.4.0 and MATLAB R2025a. MATLAB looks in `native/build/Release` and `native/build`. Keep runtime libraries accessible to the executable. To use another location, supply `Executable` with the full path.

## MATLAB

```matlab
addpath('matlab')
M = MAGIN_phantom3D("Y",0);
F = MAGIN_phantom3D("Y",1,true);
S = MAGIN_skeleton(M);
T = MAGIN_skeleton(F);
R = MAGIN3D(M,F,Skeletons={S,T},Iterations=28);
disp(R.Guidance.Mode)
disp(R.Guidance.Reason)
C = MAGIN_check3D(R,Intersections=true);
assertSuccess(runtests('tests/native'))
```

For direct use, `R = MAGIN3D(M,F)` attempts extraction automatically. A missing program, open or intersecting mesh, or unreliable branch pair selects XYZ matching. Calling `MAGIN_skeleton` directly reports extraction errors. In the comparison driver, `Reextract=true` requests live graphs and fails explicitly if they are unavailable, so a fallback cannot be scored under another method's name.

## Input and output

1. Supply a closed, consistently oriented triangle mesh. The wrapper removes duplicate coordinates and writes an isolated temporary OFF file. The [CGAL skeletonization API](https://doc.cgal.org/latest/Surface_mesh_skeletonization/index.html) operates on one component at a time. The helper checks the mesh, separates components and preserves input vertex IDs.
2. Contract each component by mean curvature flow to convergence, then convert it to a graph. Both quality/speed and medial centering/speed parameters are set to 0.5. A node may have no associated surface vertices.
3. Read `S.Nodes` (XYZ), `S.Edges` (node pairs) and `S.Component` (one label per node). Use `S.NodeOfVertex(S.InputToVertex)` to recover the node for every original input row. Cached graphs also store the cleaned vertices and faces. The registration guide currently requires one suitable tree per shape.

The standalone command `magin_skeleton input.off output_prefix` also accepts PLY meshes. It writes `_vertices.csv`, `_edges.csv` and `_map.csv` with one-based indices. `magin_skeleton --check input.off` returns 0 for a valid mesh with no detected intersections, 2 when it detects self-intersection and 1 for a read or mesh error.

CGAL and Eigen are external dependencies. The CGAL surface mesh skeletonization package is offered under GPL-3.0-or-later or a commercial license. See [CGAL licensing](https://www.cgal.org/license.html) and the [package documentation](https://doc.cgal.org/latest/Surface_mesh_skeletonization/index.html). This repository supplies source and example data, with no compiled CGAL libraries or executables.
