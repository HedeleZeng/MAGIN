# How MAGIN works

[Overview](../README.md) · [Comparisons](comparison.md) · [简体中文](../README.zh-CN.md) · [日本語](../README.ja.md)

MAGIN stands for **morphology-adaptive Gaussian radial basis function-based iterative non-rigid registration**. From the repository root, run `addpath('matlab')`. The input order is always **source, target**. Both shapes must be in a common frame and use the same units. The solver returns the registered mesh, every accepted outer iteration, fitted controls, vertex events and endpoint associations. The [original study](https://doi.org/10.1016/j.celbio.2025.100216) used a dedicated 3D microvessel workflow. This implementation separates registration from segmentation and downstream analysis.

## Inputs

| Input | Expected representation | Assumptions |
| --- | --- | --- |
| Segmented image | Logical matrix, or `MAGIN_outline(I,'mask')` for numeric zeros and ones | One component without holes. The 0.5 contour uses x = column and y = height + 1 − row. Supply ordered physical coordinates for anisotropic pixels. |
| Closed 2D contour | N × 2 numeric rows | Adjacent samples follow the boundary. A repeated final point is optional. Winding is normalized to counterclockwise. |
| Unordered 2D boundary samples | `[loop,index] = MAGIN_outline(X,'cloud')` | Dense samples on one curve. The two nearest neighbors must form a single mutual cycle. Inspect the reconstructed loop. Clutter and filled regions are unsupported. |
| Planar mesh | `triangulation` or a struct with `Vertices` and `Faces` | One simple disk. The solver extracts its boundary and resamples the interior. Old interior vertex IDs do not transfer automatically. |
| 3D mesh | XYZ `Vertices` and one-based triangular `Faces`, a `triangulation` or a `surfaceMesh` | Prealigned. Each point should belong to a valid triangle. Use consistent face winding. Open surfaces use the spatial fallback in automatic mode. |
| 3D point cloud | Finite N × 3 array or a MATLAB `pointCloud` | Prealigned with at least four distinct points. Numeric arrays avoid dependencies on point cloud classes. |

The [input example](../examples/registration_inputs.m) builds masks, shuffles boundary points and reuses a planar mesh. A point cloud in 3D needs no prior ordering. Image registration here uses extracted shape boundaries. It does not optimize intensity similarity.

## Two scales of deformation

Each iteration fits a broad Gaussian field to the current displacement samples, then a narrower field to the residual. For sample $x_i$, control center $c_j$ and width $\sigma_j$, the design matrix and regularized fit are

$$
K_{ij} = \exp\left(-\frac{\lVert x_i-c_j\rVert^2}{2\sigma_j^2}\right),\qquad
(K^\mathsf{T} W K + \lambda I) A = K^\mathsf{T} W D.
$$

$D$ contains the requested displacements and $W$ is diagonal. [The fit](../matlab/private/maginFit.m) accumulates the normal equations in blocks and evaluates the same Gaussian kernel at all mesh vertices. The deformation controls are distinct from mesh vertices. A new mesh vertex need not add a control site.

[The control grid](../matlab/private/maginGrid.m) visits occupied cells only. It subdivides a cell if it contains multiple samples and the largest priority exceeds a level threshold. Each retained cell receives a center at 94% of the weighted sample centroid plus 6% of the cell center. The width depends on the local cell size. Sites are recomputed after the geometry changes.

* In [2D](../matlab/private/maginField2.m), priorities combine turning on the current and paired target contours, remaining displacement, counts of input samples in the local boundary interval, changes in requested motion and the residual of the broad fit. Dense sampling alone does not establish a sharp feature.
* In [3D](../matlab/MAGIN3D.m), surface normal variation or local point covariance, optional region labels, match distances and accumulated correspondence weights inform refinement. Increasing the cell size enforces a control budget.

## Growth and regression in 2D

1. [Measure both contours](../matlab/private/maginMorphology.m) with uniform samples. Compute an area centroid, compactness, signed turns and radii.
2. [Pair the boundaries](../matlab/private/maginPair.m) using a shared cyclic coordinate `u`. For a compact shape paired with a branched outline, detect recessed bases and convex tips. Each side of a branch maps to an interval between a base and its paired tip. The solver receives no tip labels or paths from the shape generator. For ordinary outlines a cyclic correlation of positions and turns estimates the phase.
3. [Contract the two flanks](../matlab/private/maginContract.m) of each detected arm. Four regularized solves progressively penalize transverse width and smooth along the arm. The means of the contracted strips define a centerline with a local tangent and a width profile measured on the original outline. This approximation works for separable arms. It does not extract a general medial axis or a 3D skeleton.
4. [Advance along each centerline](../matlab/private/maginGuide.m) in a moving tangent frame and compare the current mesh with the guide. The increment combines the change in the guide with feedback on the current residual. Each field fit moves the actual mesh, with backtracking if the boundary would intersect itself or reverse orientation. The last steps reduce endpoint residuals. In the cyclic fallback, the guide follows a linear continuation between paired boundary positions.
5. [Update the mesh](../matlab/private/maginRemesh.m). Split long edges or undersampled bends at midpoints, protect branch landmarks and retire redundant vertices during regression. Remove interior samples that leave the disk. Rebuild a constrained Delaunay triangulation. New boundary samples become observations for the next fit.

Growth and regression are separate solves. Regression traverses the same geometric guide in the opposite direction, but the initial mesh, feedback, splits and retirements depend on the current state. The results need not be exact inverses. Guidance supplies the direction of motion. A split adds resolution and changes subsequent fitting. The method does not assign a physical force or elapsed time to a split.

### Planar controls

| Option | Default | Effect |
| --- | --- | --- |
| `Iterations` | 64 | Number of accepted deformation steps to attempt. More steps can help a difficult curl. |
| `ElementSize` | 0 | Zero selects the largest input axis span divided by 43. Smaller values increase sampling and computational cost. |
| `Guide` | `"auto"` | Fall back to `"cyclic"` if branch detection fails. Choose `"branches"` to require valid paired flanks. |
| `Adaptive` | `true` | Set false for a uniform local grid and constant fitting weights. |
| `Remesh` | `true` | Set false to disable elective subdivision and simplification. Interior cleanup and triangulation stay active. |
| `Lambda` | 0.002 | Tikhonov penalty for the local field. Larger values damp the fitted coefficients. |

If `R.Completed` is false or `R.Stats.Progress(end)` is below one, inspect the guide, pairing and resolution. A self-crossing update that survives every backtracking attempt raises `MAGIN:Fold`. Check input order, try a smaller `ElementSize` or increase `Iterations`. A nearly symmetric shape may admit several plausible correspondences.

## Following a vertex

![An edge splits at step 33. The child inherits the two parent trajectories before it exists.](../assets/split.gif)

At step 33, IDs 276 and 293 gain a child, ID 655. A hollow marker shows the position inferred from its parents before birth. A filled marker follows the actual vertex.

```matlab
[G,R] = MAGIN_demo(false);
child = MAGIN_detail(G);
[T,path] = MAGIN_track(G,child.ID);
disp([T.SourceID T.SourceWeight])
disp(path(max(1,T.Birth-1):min(height(path),T.Birth+3),:))
```

State `History{1}` is step zero. `Controls{k}` acts on `History{k}` and produces `History{k+1}` after remeshing. The 2D detail animation previews the next grid. The 3D controls view shows the sites used to produce the current step. The statistics table reports the fit that produced each state. The first row has zero update counts.

| Value | Meaning |
| --- | --- |
| `History{k}.ID` | Stable IDs in current row order. Triangle indices are local row numbers. An ID must be looked up again if rows change. |
| `SplitList{k}` | One row per child, `[parentA parentB child]`. A midpoint gives each parent weight 0.5. |
| `CollapseList{k}` | 2D only. Each retiring ID records `[retired carrierA carrierB weightB]`. The weight of A is one minus the weight of B. |
| `T.SourceID` and `T.SourceWeight` | Original mesh IDs and accumulated interpolation weights. Repeated ancestors are combined. |
| `T.Position`, `T.Active` and `T.Virtual` | One coordinate and lifetime flag per saved step. A virtual sample has no independent vertex at that step. |
| `T.Length`, `T.ActiveLength` and `T.Chord` | Distance along all positions, distance during the active lifetime and endpoint distance. All use input units. |
| `G.Pairing` and `G.BackPairing` | Source and target boundary samples paired through `u`. `InputIndex` links to the cleaned input rows when available. `Trajectory` in the forward pairing samples the evolving mesh at fixed `u`. |
| `R.RegisteredV` and `R.RegisteredF` | Final vertex coordinates and triangular connectivity. |

Before a vertex appears, [tracking](../matlab/MAGIN_track.m) expands its parent edges recursively through the saved events. A retired boundary point follows its `u` coordinate. A retired interior vertex follows its weighted carrier IDs. There is no measured target location for an interior point of a binary mask, so `T.Target` is undefined there. Input samples and mesh IDs use different indexing. Small differences between `Pairing.Input` and the first trajectory sample reflect boundary resampling.

`MAGIN_export(G,R,'output')` writes the replay and one set of CSV files per direction, prefixed `growth_` and `regression_`. `*_boundary.csv` contains the boundary probe positions. `*_pairs.csv` links their sample numbers to input rows and endpoint associations. `*_splits.csv` and `*_retired.csv` record mesh events by global ID. Use `[T,path] = MAGIN_track(G,id)` and `writetable(path,'track.csv')` for an individual ID. Save the MATLAB result with `save` to retain every mesh.

![Adaptive Gaussian centers and a curved 2D tip trajectory compared to its chord.](../assets/trace.png)

## Three-dimensional surfaces and point clouds

1. **[Read the surfaces](../matlab/private/maginInput3.m).** Merge duplicate positions and keep input-to-vertex maps. Estimate normals, local bending and the median edge length `h` on meshes. For clouds, use nearest-neighbor spacing and local covariance.
2. **[Extract two skeletons](../matlab/MAGIN_skeleton.m).** The [CGAL helper](../native/README.md) contracts each closed component by mean curvature flow and exports nodes, edges and original vertex associations. Keep a single usable tree on each side. [Filter branches](../matlab/private/maginBranches3.m) by length and surface support, then [pair their headings](../matlab/private/maginGuidance3.m). An unsuitable pair activates spatial matching before the first update.
3. **[Bind the source](../matlab/private/maginBind3.m).** For each retained arm, project its associated surface vertices onto the measured centerline. Store arc position and the three components of the offset in a [parallel-transport frame](../matlab/private/maginFrame3.m). Fade the arm weight near the junction.
4. **[Advance the guide](../matlab/private/maginGuide3.m).** Move along the longer of the two observed arcs and correct its proximal shape toward the other arm. Interpolate cross-section size from the estimated radii. An equal fraction of centerline length gives a modeling prior for correspondence. [Blend](../matlab/private/maginBlend3.m) this motion with bounded surface residuals and increase surface influence near the end. The hub receives a weak rest-position anchor.
5. **[Refit and split](../matlab/MAGIN3D.m).** Combine geometry, residual and match weights with axial and radial strain to choose Gaussian sites. Apply the two field fits and local updates. A new ID inherits the mean guide of its parents through the same weights used for its virtual origin. The child contributes its own surface observations at the next step.

### Choosing a matching mode

| `Guidance` | Correspondence and motion |
| --- | --- |
| `"auto"` (default) | Use skeleton guidance if the two graphs pass the checks. Otherwise use `"spatial"`. |
| `"spatial"` | Use XYZ alone for forward and reverse sample pairing. Keep the original adaptive grid, local regularization and mesh update. |
| `"baseline"` | Original MAGIN3D position and normal metric with optional region preferences. |
| `"sh"` | Add local spherical harmonic features to baseline matching. No skeleton needed. |
| `"skeleton"` | Request the branch guide with baseline surface votes. Fall back to `"spatial"` if it is unavailable. |
| `"hybrid"` | Use the same guide with SH-enhanced surface votes. A rejected guide disables both additions. |

Inspect `R.Guidance.Mode` and `R.Guidance.Reason`. The [example with a small bulge](comparison.md#when-a-skeleton-is-too-short) checks the fallback against baseline MAGIN. Region masks follow original row order. Merged duplicates inherit any positive label. Region preference applies only when both labels exist and the proposed match is nearby. In spatial mode labels may still refine the control grid.

### Which branches qualify?

Let `R` be the largest distance from a skeleton node to its nearest mesh vertex. The corresponding node is the hub. A leaf must be farther than `1.45 R` from the hub. Outside the hub sphere, a branch needs at least three nodes, twelve supporting surface vertices, and arc length at least the larger of `0.55 R` and twice its median estimated radius. Smooth the sampled centerline before computing tangents. Reject shared distal stems, severe reversals and degenerate radii.

Require at least two qualified branches, the same count in both trees and reciprocal closest headings. Each match must lie within 35° and beat its next choice by at least 10° in both directions. These conservative heuristics target one dominant junction, as in the Y and octopus. They can reject tubes, loops, multiple junctions, changed branch counts and strongly rotated shapes. No tip labels or hub coordinates come from the generator.

### Local spherical harmonics

[View all three bands on the octopus](comparison.md#local-spherical-harmonic-features).

The [SH descriptor](../matlab/private/maginHarmonics3.m) measures angular structure **around each vertex**. Take up to 96 nearest neighbors within a common radius of `3.5 h`. The compact weight is `(1 - (distance/radius)^2)^2`, multiplied on a mesh by each neighbor's incident triangle area. Normalize the weights and project the directions onto [real spherical harmonics](https://dlmf.nist.gov/14.30) of degrees 1, 2 and 3 using [associated Legendre functions](https://www.mathworks.com/help/matlab/ref/legendre.html). Keep the coefficient norm within each degree, scaled to one for a single direction. This discards phase and does not require a global spherical parametrization.

Append the three band norms, multiplied by `SHWeight * h`, to the [matching coordinates](../matlab/private/maginMatch3.m). Only XYZ differences determine the displacement vectors. Recompute source bands each outer step and hold them fixed for the inner passes. The target bands are computed once. `R.Guidance.SourceSH` and `TargetSH` expose the initial descriptors.

### Safety and outputs

The Gaussian fit is combined with local proper rigid transforms from neighborhood SVDs. On meshes, the code smooths displacements along connected edges. The [local orientation guard](../matlab/private/maginSafe3.m) projects unsafe triangle updates and backtracks if needed. It cannot exclude all self-intersections. [Shared-edge refinement](../matlab/private/maginSplit3.m) inserts one midpoint for each selected undirected edge and updates every incident triangle. The 3D implementation supports growth by refinement and has no 3D edge-collapse stage.

| Option | Default | Effect |
| --- | --- | --- |
| `Guidance` | `"auto"` | Matching mode from the table above. |
| `SHWeight` | 2.5 | Relative scale of harmonic bands in SH modes. Zero disables them. |
| `Skeletons` | `{}` | Reuse `{S,T}` from `MAGIN_skeleton`, checked against vertices and connectivity. |
| `Executable` | `""` | Optional absolute path to the compiled CGAL helper. |
| `Iterations` | 10 | Outer updates retained in the history. `BestStep` is the zero-based step with smallest sampled distance. The final result always uses the last accepted state. |
| `SourceRegion`, `TargetRegion` | empty | Binary region mask per input row. |
| `MaxControls` | 240 | Budget for local sites. The coarse fit uses up to one third, rounded up. |
| `Step` | 0.68 | Scale of a trial update before geometric checks. |
| `LocalWeight`, `LocalPasses` | 0.22, 2 | Rigid contribution to the initial update and number of extra local matching passes. The passes are internal to one recorded step. |
| `Smooth`, `NormalWeight` | 0.48, 0.65 | Mesh-neighbor smoothing and relative normal weight in matching. |
| `SplitFactor` | 2.25 | Split when current length exceeds this multiple of initial median edge length **and** 1.12 times reference length. `Inf` disables splitting. Refinement stops at twice the initial number of unique source vertices. |

For target row `j`, `S.Pairing.TargetToID(j)` selects the closest registered ID. `Initial` is its weighted source position, `Registered` its fitted position, `Target` the target sample and `Residual` their final separation. `Displacement` measures target minus initial position. `SourceInputToID` and `SourceToTarget` provide mappings from source rows. Nearest matches are many-to-one and may be ambiguous. These associations do not guarantee a bijection, material identity or a diffeomorphic flow.

[MAGIN_metrics3D](../matlab/MAGIN_metrics3D.m) compares meshes or point sets to a fixed target. Use `scores = MAGIN_metrics3D(R.History,F)` to get one row per step. Hausdorff and Chamfer distances use nearest vertices in both directions. The global 3D Dice coefficient measures volume overlap for closed meshes. The [metric definitions](comparison.md#how-to-read-the-numbers) explain sampling and voxel resolution. To reuse one grid across different runs, pass the same `Bounds=[lo;hi]` and `Resolution=256`, with XYZ rows defining the grid origin and scale.

[MAGIN_check3D](../matlab/MAGIN_check3D.m) reports edge pairing, Euler characteristic, minimum triangle area and minimum angle by state. With `Intersections=true` it also calls CGAL on every stored surface. [See the measured trade-offs](comparison.md).

## Function dependencies

Follow the arrows from callers to callees. MATLAB identified 87 direct calls across 55 function files using `matlab.codetools.requiredFilesAndProducts` with `'toponly'`. The diagram groups local functions with their files and omits tests, examples and external code.

[![MATLAB dependencies for the two solvers, shared Gaussian fitting, CGAL wrapper and tracking.](../assets/function-dependencies.png)](../assets/function-dependencies.png)

## Research context

The original MAGIN workflow credits Manu's [nonrigidICP](https://www.mathworks.com/matlabcentral/fileexchange/41396-nonrigidicp). This implementation adds explicit vertex ancestry, planar remeshing and optional 3D guides.

* [CPD](https://arxiv.org/abs/0905.2635) models coherent point-set motion. [Adaptive hierarchical B-splines](https://doi.org/10.1201/b19241-3) also allocate local degrees of freedom during registration.
* [LDDMM](https://www.cis.jhu.edu/~younes/LDDMM.html) optimizes time-dependent transformations. [TubULAR](https://www.nature.com/articles/s41592-023-02081-w) analyzes evolving tissue surfaces. [ERNet](https://arxiv.org/abs/2510.15800) addresses non-rigid registration over point sequences. MAGIN records solver steps between two given geometries.
* [Skeleton extraction by mesh contraction](https://doi.org/10.1145/1360612.1360643) studies thinning a general mesh. [BijectiveRemesh](https://arxiv.org/abs/2605.30744) addresses bijective transfer across remeshing. Here the planar arm guide and explicit ID events solve a narrower tracking problem.
* [Growth Algorithms](https://nshelton.github.io/home/growth/) and [Shepherding Random Growth](https://inconvergent.net/2016/shepherding-random-growth/) inspired the visual emphasis on local refinement. The demos generate all geometry and render the accepted MATLAB iterations.

The useful combination here is that control placement, changing connectivity and vertex ancestry can all be inspected in one run. No claim of priority or physical reconstruction follows from the demonstrations.
