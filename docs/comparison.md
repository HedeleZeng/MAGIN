# Does the original tip reach the new tip?

[Overview](../README.md) · [Method](method.md) · [Scores as CSV](results/scores.csv) · [Individual tips](results/tips.csv) · [Run the comparison](#run-the-comparison)

On the synthetic octopus, all four methods brought samples close to the target. Only the two skeleton-guided runs carried the original eight tips around the bends. **The closest surface samples and the best ID tracks came from different methods.**

## Eight curved arms

![Equal-scale views of the same source, target and original tip IDs for baseline and skeleton-guided MAGIN.](../assets/octopus.gif)

The source has 1,745 vertices. The extended target has 4,230 independently sampled vertices. Gold dots follow source IDs. Blue curves show the moving centerlines, drawn through the surface for visibility. The gray background is the fixed target. The camera tilts after step 28 while the mesh stays fixed.

| Method | ID endpoint ↓ | Path RMS ↓ | Tip endpoint ↓ | Sample distance ↓ | Splits | Minimum angle | States with crossings |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline | 0.64793 | 0.38622 | 1.30306 | 0.02354 | 1,745 | 0.004° | 27 / 29 |
| Baseline + SH | 0.63926 | 0.38050 | 1.29926 | **0.02348** | 1,012 | 0.016° | 26 / 29 |
| Skeleton | 0.06249 | 0.03634 | **0.02138** | 0.03760 | 1,285 | 6.667° | 0 / 29 |
| Skeleton + SH | **0.06242** | **0.03629** | 0.02146 | 0.03763 | 1,280 | 6.598° | 0 / 29 |

Follow **ID 646**. Its synthetic reference travels 1.797 model units. Baseline MAGIN moves this vertex 0.424 units. Skeleton guidance moves it 1.755 units. The endpoint error drops from 1.473 to 0.031.

## A Y-shaped junction

![The right arm grows upward. In the baseline the marked tip stays below the new end. In the guided run it travels up the branch.](../assets/fork.gif)

The left branch thickens, the right branch lengthens and bends, and the stem stays fixed. The source and target have 1,632 and 2,637 vertices. The original right tip, **ID 1191**, ends 1.683 units from its reference under baseline MAGIN and 0.055 units away with skeleton guidance. At the stationary stem tip the baseline is more accurate (0.001 versus 0.015).

| Method | ID endpoint ↓ | Path RMS ↓ | Tip endpoint ↓ | Sample distance ↓ | Splits | Minimum angle | States with crossings |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline | 0.31692 | 0.18978 | 0.60832 | **0.02220** | 239 | 0.212° | 21 / 29 |
| Baseline + SH | 0.31532 | 0.18886 | 0.60453 | 0.02263 | 221 | 0.147° | 21 / 29 |
| Skeleton | 0.08516 | 0.04971 | 0.03997 | 0.04145 | 150 | 12.586° | 0 / 29 |
| Skeleton + SH | **0.08515** | **0.04971** | **0.03995** | 0.04146 | 150 | 12.608° | 0 / 29 |

## Local spherical harmonic features

![Degree 1, 2 and 3 band magnitudes on the same independently sampled target mesh, using one color scale.](../assets/harmonics.png)

All three maps use the same color scale. In this example degree 1 has a stronger response near the rounded tips, while degree 2 is strongest on the broad central body. Each column of `D.SH.Guidance.TargetSH` supplies one map. Colors show descriptor magnitude, independent of the registration error.

**What changed with SH?** Adding [local spherical harmonic features](method.md#local-spherical-harmonics) alone slightly reduced average ID and tip errors on both shapes. Adding SH to the skeleton runs changed mean ID error by less than 0.0001 model units in each case. These two experiments give little reason to enable it by default.

## How to read the numbers

1. **Generate separate endpoints.** The [synthetic generator](../matlab/MAGIN_phantom3D.m) changes axial and ring sampling, angular phase, hub triangulation and target vertex order. Both meshes are prealigned. The solver receives neither landmark labels nor reference paths. Both endpoint meshes and the scoring reference use the same continuous shape law, including stronger distal stretching and a small twist. Independent rings sample different arc lengths. The generator inverts the stretching law before computing their radius and twist.
2. **Keep the fit comparable.** Each [run](../matlab/MAGIN_compare3D.m) uses 28 outer steps, two local passes, at most 240 fine controls, a 0.68 step and a split factor of 2.25. Baseline uses the original position and normal matching. SH adds the same three local harmonic bands to baseline or skeleton guidance. The skeleton option changes motion, the balance of surface votes and control placement together.
3. **Score original IDs.** ID endpoint is mean Euclidean error against the synthetic reference at the final step. Tip endpoint averages only the original tips. Path RMS resamples each recorded and reference path separately at 33 equal fractions of its own arc length. It averages the per-ID root mean square distance, including endpoint error. Newly split IDs have no reference trajectories and are excluded.
4. **Score the surface separately.** Sample distance averages both directed mean nearest-vertex distances. It depends on sampling density. Minimum angle is the smallest triangle angle over all stored states. Every run kept consistently paired edges, positive triangle areas and Euler characteristic two.
5. **Check intersections.** [CGAL](https://doc.cgal.org/latest/Polygon_mesh_processing/group__PMP__intersection__grp.html) tested the initial mesh and each of 28 accepted meshes. A crossing count is the number of states with at least one self-intersection. The thin bridges in the baseline animation are actual fitting failures. No intersections were detected in the guided states. The test says nothing about continuous motion between states.

The reference is one possible synthetic motion. The experiment does not establish biological accuracy, a unique material map or a general advantage on other shapes. Numbers were measured in MATLAB R2025a on Windows with CGAL 6.0.1. Triangulation, numerical precision and nearest-neighbor ties can affect individual results.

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

Start at the repository root. Both demos use graphs extracted by the [included C++ program](../native/mesh_contraction.cpp). MATLAB computes the registrations and scores when you run them.

```matlab
addpath('matlab','examples')
D = MAGIN_compare3D("octopus");     % or "Y"
MAGIN_viewer3D(D,Mode="sh")        % compare SH with and without skeletons
id = D.Tips(1);
[track,path] = MAGIN_track(D.Skeleton,id);
disp(D.Points(id,:))
compare_tracking('output')         % both examples, per-ID and per-step CSVs
assertSuccess(runtests('tests'))
```

Without intersection checks, `CrossingStates` is `NaN`. After [building CGAL](../native/README.md), run the live extraction and intersection tests with

```matlab
[scores,tips] = compare_tracking('output',true);
assertSuccess(runtests('tests/native'))
```

## Two independent planar solves

Both runs use 64 outer iterations and default spacing. We sample 768 uniformly spaced arc lengths on each contour and measure the exact distance from each sample to the nearest segment of the other polygon. The mean averages the two directed means. The sampled Hausdorff distance is the largest sampled distance in either direction. Distances use the coordinates of the demo.

| Run | Vertices | Faces | Splits | Retired | Mean before | Mean after | Sampled Hausdorff after |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Growth | 274 → 943 | 493 → 1,522 | 689 | 20 | 0.486380 | 0.001291 | 0.008007 |
| Contraction | 868 → 295 | 1,408 → 532 | 23 | 596 | 0.486151 | 0.001210 | 0.003564 |

The initial meshes differ because each run samples its own source. Local splits can occur during contraction. Face count need not change monotonically. On the default synthetic run, tip 15 remains active for all 65 states. It travels 2.064 units over a chord of 1.204 units.

### What changes when refinement is disabled?

Run `addpath('matlab','examples')` and [compare_settings](../examples/compare_settings.m). A uniform grid places control sites at a fixed spatial resolution for the local fit. The number of occupied cells still changes. Disabling remeshing removes elective splits and coarsening. The code still removes interior points swept outside the boundary and rebuilds a valid triangulation. Half spacing also changes Gaussian widths and the initial mesh density.

| Run | Local grid and mesh | Average local sites | Final faces | Mean distance | Sampled Hausdorff |
| --- | --- | ---: | ---: | ---: | ---: |
| Growth | Adaptive | 155.50 | 1,522 | 0.001291 | 0.008007 |
| Growth | Uniform | 140.34 | 1,512 | 0.001556 | 0.009034 |
| Growth | Adaptive, no splits | — | — | Stopped at step 49 | — |
| Growth | Adaptive, no splits, half spacing | 107.56 | 1,964 | 0.013531 | 0.071378 |
| Contraction | Adaptive | 129.31 | 532 | 0.001210 | 0.003564 |
| Contraction | Uniform | 129.05 | 558 | 0.002389 | 0.010949 |
| Contraction | Adaptive, no splits | 143.52 | 1,358 | 0.000489 | 0.002764 |
| Contraction | Adaptive, no splits, half spacing | 249.98 | 5,660 | 0.000205 | 0.001587 |

The default growth mesh needs more samples to resolve the curl. Without splits the boundary guard rejects the proposed update at step 49 even after backtracking. The denser starting mesh can finish. In contraction, keeping extra detail reduces the endpoint error at the cost of many more faces. The adaptive and uniform grids use different site counts, so this experiment does not establish a speed advantage.
