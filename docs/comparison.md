# Does the original tip reach the new tip?

[Overview](../README.md) · [Method](method.md) · [Final scores](results/scores.csv) · [All steps](results/steps.csv) · [Individual tips](results/tips.csv) · [Run the comparison](#run-the-comparison)

The first three rows of each octopus table follow the animation from left to right. The two additional runs test local spherical harmonics (SH). All scores use the actual solver output before any mesh repair. Distances are in model units.

## Eight curved arms

![Eight smooth arms extend. Gold trails follow original tip IDs in B-spline + ICP, baseline MAGIN and skeleton-guided MAGIN.](../assets/octopus.gif)

The source has 1,745 vertices and the independently sampled target has 4,230. The camera tilts after step 28 while the mesh stays fixed. Follow **ID 646**. Its reference path is 1.797 units long. B-spline + ICP moves it 0.394 units, baseline MAGIN 0.424 and skeleton-guided MAGIN 1.755.

| Method | Tip error ↓ | ID error ↓ | Path RMS ↓ | Hausdorff ↓ | Chamfer ↓ | 3D Dice ↑ |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| B-spline + ICP | 1.2873 | 0.6568 | 0.3902 | 0.1751 | 0.0382 | 0.9464 |
| Baseline MAGIN | 1.3031 | 0.6479 | 0.3862 | 0.1318 | 0.0235 | 0.9802 |
| Skeleton-guided MAGIN | 0.0214 | 0.0625 | 0.0363 | 0.1154 | 0.0376 | 0.9851 |
| Baseline + SH | 1.2993 | 0.6393 | 0.3805 | 0.1155 | 0.0235 | 0.9863 |
| Skeleton + SH | 0.0215 | 0.0624 | 0.0363 | 0.1154 | 0.0376 | 0.9852 |

## Simultaneous growth and regression

![Gold tracks mark the four growing arms and pink tracks the four regressing arms. Both meshes have surface roughness.](../assets/octopus-mixed.gif)

Both surfaces have smooth spatial variations in the normal direction, with RMS displacements of 0.0252 and 0.0253. The source has 2,513 vertices and the target 4,230. Arms 1, 3, 5 and 7 grow while arms 2, 4, 6 and 8 regress. The two sets of tips are scored separately in the animation. Skeleton guidance gives mean errors of **0.0529** for growth and **0.0466** for regression.

| Method | Tip error ↓ | ID error ↓ | Path RMS ↓ | Hausdorff ↓ | Chamfer ↓ | 3D Dice ↑ |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| B-spline + ICP | 1.4328 | 0.6039 | 0.3742 | 0.2174 | 0.0345 | 0.9558 |
| Baseline MAGIN | 1.4289 | 0.5938 | 0.3682 | 0.1700 | 0.0213 | 0.9654 |
| Skeleton-guided MAGIN | 0.0497 | 0.0969 | 0.0620 | 0.1148 | 0.0392 | 0.9589 |
| Baseline + SH | 1.4491 | 0.6073 | 0.3780 | 0.1622 | 0.0262 | 0.9559 |
| Skeleton + SH | 0.0495 | 0.0968 | 0.0619 | 0.1186 | 0.0394 | 0.9586 |

The baseline has the highest volume overlap here. It also connects some neighboring arms with stretched triangles. A high Dice score can coexist with large tracking errors.

## How to read the numbers

- **Tracking.** ID error is the mean final Euclidean error of all original vertices against their synthetic reference positions. Tip error uses the original tips only. Path RMS resamples each tracked and reference path at 33 equal fractions of its own arc length, then averages the per-ID root mean square distances. Newly split vertices have no reference tracks.
- **Hausdorff ↓.** For every registered vertex find the nearest target vertex, then reverse the search. Take the largest distance across both lists.
- **Chamfer ↓.** Average the two directed means of those Euclidean distances, without squaring. This is the earlier `SampleDistance` measure. Both distances use the vertex sets, including new vertices. They depend on sampling density and can miss errors inside large triangles.
- **3D Dice ↑.** The [Dice coefficient](https://www.mathworks.com/help/images/ref/dice.html) is twice the number of shared interior voxels divided by the sum of the two interior voxel counts. A score of 1 means identical voxel occupancy. The [MATLAB scorer](../matlab/MAGIN_metrics3D.m) uses the same cubic lattice for every method and step within a case. Its spacing is the longest side of the joint source and target bounding box divided by 256. Odd-even ray parity determines occupancy at voxel centers. The grid extends beyond the box. Overlap in a folded region depends on this fill convention. Open surfaces and point clouds return `NaN` for Dice.

The animation compares each mesh to the **fixed target** for shape scores and to the **same step of the synthetic reference** for tracking errors. Increasing the grid resolution from 256 to 512 changed the six animated endpoint Dice scores by less than 0.00015. The reference is one plausible motion. These synthetic results do not establish biological accuracy.

## How the runs differ

The [generator](../matlab/MAGIN_phantom3D.m) changes ring sampling, angular phase, hub triangulation and target vertex order. The fits receive only the prealigned endpoint meshes and, when used, their extracted skeletons. Arm labels and intermediate reference positions are withheld.

- **B-spline + ICP** keeps the original faces. At each of 28 steps, the [wrapper](../matlab/private/maginBSpline3.m) pairs each moving vertex to its nearest target vertex and each target vertex to its nearest moving vertex. It fits the paired rows with `point_registration` on a shared isotropic 128³ domain, `MaxRef=6`, then applies 0.68 of the displacement. This compares a complete matching and fitting procedure.
- **Baseline MAGIN** uses positions and normals. Each MAGIN run uses 28 steps, two local passes, at most 240 fine controls, step size 0.68 and split factor 2.25.
- **Skeleton-guided MAGIN** uses paired CGAL branches to guide motion, blend surface observations and adjust control placement.
- **SH** adds [three local harmonic bands](method.md#local-spherical-harmonics) to either MAGIN variant. The combined run is called `Hybrid` in MATLAB and in the CSV files.

## A Y-shaped junction

![The right arm grows upward. In the baseline the marked tip stays below the new end. In the guided run it travels up the branch.](../assets/fork.gif)

The left branch thickens, the right branch lengthens and bends, and the stem stays fixed. The source and target have 1,632 and 2,637 vertices. The original right tip, **ID 1191**, ends 1.683 units from its reference under baseline MAGIN and 0.055 away with skeleton guidance. At the stationary stem tip the baseline is more accurate (0.001 versus 0.015).

| Method | Tip error ↓ | ID error ↓ | Path RMS ↓ | Hausdorff ↓ | Chamfer ↓ | 3D Dice ↑ |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline MAGIN | 0.6083 | 0.3169 | 0.1898 | 0.1157 | 0.0222 | 0.9921 |
| Skeleton-guided MAGIN | 0.0400 | 0.0852 | 0.0497 | 0.1210 | 0.0415 | 0.9873 |
| Baseline + SH | 0.6045 | 0.3153 | 0.1889 | 0.1199 | 0.0226 | 0.9920 |
| Skeleton + SH | 0.0399 | 0.0852 | 0.0497 | 0.1207 | 0.0415 | 0.9873 |

## Local spherical harmonic features

![Degree 1, 2 and 3 band magnitudes on the independently sampled target mesh.](../assets/harmonics.png)

All three maps share one color scale. Degree 1 responds strongly near rounded tips, while degree 2 is strongest on the central body. The columns of `D.SH.Guidance.TargetSH` give descriptor magnitudes. Adding SH to the guided fits changes the mean ID error by less than 0.0002 units in these three cases.

## When a skeleton is too short

On a sphere and an independently sampled sphere with a shallow bulge, CGAL returned 2 and 21 nodes. Neither graph supplied a usable pair of arms. The default chose `"spatial"`. All 11 stored meshes and all control records matched a baseline run with `NormalWeight=0` exactly. Mean symmetric sample distance fell from 0.04547 to 0.02044.

```matlab
addpath('matlab')
M = MAGIN_phantom3D("bump",0);
F = MAGIN_phantom3D("bump",1,true);
P = load(fullfile('matlab','data','bump.mat'));
A = MAGIN3D(M,F,Skeletons={P.S,P.T});
B = MAGIN3D(M,F,Guidance="baseline",NormalWeight=0);
assert(A.Guidance.Mode=="spatial" && isequal(A.History,B.History))
disp(A.Guidance.Reason)
```

## Run the comparison

Start at the repository root in MATLAB. The two octopus examples include CGAL graphs and B-spline positions for all 29 recorded states. MAGIN fits and all scores are recomputed. Nondefault step counts omit the saved B-spline run.

```matlab
addpath('matlab','examples')
D = MAGIN_compare3D("mixed");    % also "octopus" and "Y"
MAGIN_viewer3D(D)
disp(D.Summary)
disp(D.Metrics.Skeleton)
[track,path] = MAGIN_track(D.Skeleton,D.Tips(1));
[scores,tips,steps] = compare_tracking('output');
assertSuccess(runtests('tests'))
```

To rerun the B-spline baseline, put `point_registration.m` from the [B-spline toolbox](https://www.mathworks.com/matlabcentral/fileexchange/20057-b-spline-grid-image-and-point-based-registration) on the MATLAB path and use `MAGIN_compare3D("mixed",BSpline="fit")`. Version 1.33.0 was used for the examples. Use `BSpline="off"` to run only the four MAGIN variants.

After [building CGAL](../native/README.md), `compare_tracking('output',true)` repeats skeleton extraction and runs the optional mesh checks. Use `assertSuccess(runtests('tests/native'))` to test the native helper. Results were obtained in MATLAB R2025a on Windows with CGAL 6.0.1. Triangulation, numerical precision and nearest-neighbor ties can affect the results.

## Two independent planar solves

Both runs use 64 outer iterations and default spacing. We sample 768 uniformly spaced arc lengths on each contour and measure the exact distance from each sample to the nearest segment of the other polygon. The mean averages the two directed means. The sampled Hausdorff distance is the largest sampled distance in either direction. Distances use the coordinates of the demo.

| Run | Vertices | Faces | Splits | Retired | Mean before | Mean after | Sampled Hausdorff after |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Growth | 274 → 943 | 493 → 1,522 | 689 | 20 | 0.486380 | 0.001291 | 0.008007 |
| Regression | 868 → 295 | 1,408 → 532 | 23 | 596 | 0.486151 | 0.001210 | 0.003564 |

The initial meshes differ because each run samples its own source. Local splits can occur during regression. Face count need not change monotonically. On the default synthetic run, tip 15 remains active for all 65 states. It travels 2.064 units over a chord of 1.204 units.

### What changes when refinement is disabled?

Run `addpath('matlab','examples')` and [compare_settings](../examples/compare_settings.m). A uniform grid places control sites at a fixed spatial resolution for the local fit. The number of occupied cells still changes. Disabling remeshing removes elective splits and coarsening. The code still removes interior points swept outside the boundary and rebuilds a valid triangulation. Half spacing also changes Gaussian widths and the initial mesh density.

| Run | Local grid and mesh | Average local sites | Final faces | Mean distance | Sampled Hausdorff |
| --- | --- | ---: | ---: | ---: | ---: |
| Growth | Adaptive | 155.50 | 1,522 | 0.001291 | 0.008007 |
| Growth | Uniform | 140.34 | 1,512 | 0.001556 | 0.009034 |
| Growth | Adaptive, no splits | — | — | Stopped at step 49 | — |
| Growth | Adaptive, no splits, half spacing | 107.56 | 1,964 | 0.013531 | 0.071378 |
| Regression | Adaptive | 129.31 | 532 | 0.001210 | 0.003564 |
| Regression | Uniform | 129.05 | 558 | 0.002389 | 0.010949 |
| Regression | Adaptive, no splits | 143.52 | 1,358 | 0.000489 | 0.002764 |
| Regression | Adaptive, no splits, half spacing | 249.98 | 5,660 | 0.000205 | 0.001587 |

The default growth mesh needs more samples to resolve the curl. Without splits the boundary guard rejects the proposed update at step 49 even after backtracking. The denser starting mesh can finish. In regression, keeping extra detail reduces the endpoint error at the cost of many more faces. The adaptive and uniform grids use different site counts, so this experiment does not establish a speed advantage.
