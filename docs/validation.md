# Validation

[Overview](../README.md) · [Method and API](method.md) · [中文说明](../README.zh-CN.md)

These are reproducibility checks on synthetic shapes and a public example workspace. The 3D development runs used these data to inspect algorithm settings. They provide no independent test of biological accuracy. All numbers below come from MATLAB R2025a on Windows. Small differences can arise from triangulation, floating point arithmetic and ties in nearest-neighbor search.

## Two independent planar solves

Both runs use 64 outer iterations and default spacing. We sample 768 uniformly spaced arc lengths on each contour and measure the exact distance from each sample to the nearest segment of the other polygon. The mean averages the two directed means. The sampled Hausdorff distance is the largest sampled distance in either direction. Distances use the coordinates of the demo.

| Run | Vertices | Faces | Splits | Retired | Mean before | Mean after | Sampled Hausdorff after |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Growth | 274 → 943 | 493 → 1,522 | 689 | 20 | 0.486380 | 0.001291 | 0.008007 |
| Contraction | 868 → 295 | 1,408 → 532 | 23 | 596 | 0.486151 | 0.001210 | 0.003564 |

The initial meshes differ because each run samples its own source. Local splits can occur during contraction. Face count need not change monotonically. On the default synthetic run, tip 15 remains active for all 65 states. It travels 2.064 units over a chord of 1.204 units.

### What changes when refinement is disabled?

Run `addpath('examples')` and `compare_settings`. A uniform grid places control sites at a fixed spatial resolution for the local fit. The number of occupied cells still changes. Disabling remeshing removes elective splits and coarsening. The code still removes interior points swept outside the boundary and rebuilds a valid triangulation. Half spacing also changes Gaussian widths and the initial mesh density.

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

## 3D checks with known point identities

Run `addpath('examples')` and `[Results,R,Path] = surface_tracking;`. The [synthetic example](../MAGIN_demo3D.m) deforms a Fibonacci sphere toward two protrusions. The source and target use the same 1,600 sample identities, withheld from the matching algorithm. We evaluate after eight iterations.

* **Nearest** averages the two directed means of the distance to the nearest sampled vertex. Target samples can share the same closest vertex.
* **Known ID** measures Euclidean error between each original source ID and its known target position. New vertices are excluded. A good geometric fit can still shift points tangentially.

| Source → target | Nearest before | Nearest after | Known ID before | Known ID after | Max ID error after | Splits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Mesh → mesh | 0.028339 | 0.004189 | 0.037024 | 0.023486 | 0.339087 | 59 |
| Points → points | 0.028339 | 0.004583 | 0.037024 | 0.023539 | 0.358351 | 0 |
| Mesh → points | 0.028339 | 0.004240 | 0.037024 | 0.023277 | 0.342842 | 59 |

The mesh run ends at 1,659 vertices and 3,314 faces. Each undirected edge has two incident faces in every saved state. Reordering target vertices and reversing face winding preserves the final mean distance within the test tolerance. Mesh and cloud examples were also run with MATLAB's Statistics and Machine Learning Toolbox directory removed from the search path.

## Twelve archived surface pairs

Use the original `MAGIN.zip` from [Zenodo](https://doi.org/10.5281/zenodo.14957740). Extract it outside this repository. The optional example requires support for the stored `surfaceMesh` objects (Lidar Toolbox) and `knnsearch` (Statistics and Machine Learning Toolbox). No download is needed for the synthetic demos or tests.

```matlab
addpath('examples')
file = fullfile('path','to','MAGIN','Sample_workspace.mat');
one = validate_zenodo(file,1);                     % first pair
report = validate_zenodo(file,[],'report.csv');    % all 12 pairs
mean(report{:,{'Start','SavedMean','NewMean','SavedFixedN','NewFixedN'}})
```

[The script](../examples/validate_zenodo.m) takes the outer surfaces from `SplitedMesh{i,k,2}` and `SplitedMesh{i,k,4}`, and region masks from `DeformPS{i,k,3}` and `DeformPS{i,k,6}`. **Saved** uses the coordinates already in `RegMesh{i,k,1}`. **New** uses the final output of ten iterations with default settings. This comparison starts from the archived meshes and skips raw image segmentation, pose estimation and downstream cell analyses.

Distances are symmetric nearest-vertex means in workspace units. **Fixed N** repeats the calculation using only the original source rows in the saved and new outputs to limit the influence of a larger point set. Target rows stay unchanged. **Best step** is the new run's minimum internal sampled distance, shown for diagnosis. All comparisons below use the final step, including when an earlier step fits better.

| Sample / time | Start | Saved | New | Saved fixed N | New fixed N | New splits | Best step |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 / 1 | 7.748 | 2.011 | 1.905 | 1.987 | 1.323 | 32,412 | 5 |
| 2 / 1 | 9.962 | 1.986 | 1.421 | 2.025 | 1.292 | 23,402 | 8 |
| 3 / 1 | 5.037 | 1.984 | 1.439 | 1.940 | 1.219 | 21,248 | 8 |
| 4 / 1 | 8.568 | 2.213 | 1.544 | 2.248 | 1.701 | 54,006 | 10 |
| 5 / 1 | 12.185 | 2.381 | 2.207 | 2.470 | 1.649 | 52,291 | 5 |
| 6 / 1 | 15.685 | 2.281 | 1.900 | 2.325 | 1.473 | 38,035 | 6 |
| 1 / 2 | 6.217 | 1.842 | 1.227 | 1.845 | 1.160 | 15,649 | 8 |
| 2 / 2 | 5.579 | 1.885 | 1.201 | 1.897 | 1.198 | 14,669 | 10 |
| 3 / 2 | 12.581 | 2.060 | 2.065 | 2.140 | 1.514 | 58,080 | 5 |
| 4 / 2 | 6.710 | 1.982 | 2.522 | 2.035 | 1.440 | 58,694 | 4 |
| 5 / 2 | 8.669 | 2.587 | 1.503 | 2.590 | 1.391 | 25,298 | 8 |
| 6 / 2 | 6.771 | 2.255 | 1.953 | 2.109 | 1.357 | 30,138 | 6 |
| **Pair mean** | **8.809** | **2.122** | **1.741** | **2.134** | **1.393** | **35,327** | — |

The final distance is lower than the archived output in **10 of 12** comparisons and higher in **3 / 2** and **4 / 2**. With a fixed number of source rows the new mean is lower in each pair. The two measures answer different questions. Additional samples can expose local surface mismatch. There is no ground-truth material pairing in this workspace.

The script verified **423,922 splits** across 12 runs. Each midpoint matched its parent coordinates at birth and in the reference geometry. The Euler characteristic stayed unchanged for every pair. The largest starting-position error for the last ID in each run was below 2.3 × 10⁻¹³. Some inputs are open and splitting an open edge increases the count of open edges. The topology and midpoint checks cannot rule out distant surface intersections or validate a biological lineage.

## Automated checks

```matlab
results = runtests('tests');
assertSuccess(results)
```

The [test suite](../tests) checks all 130 planar states and traces every ID created in the two demos (963 + 891 on the reference run). It also checks masks, ordered and shuffled boundary points, seam shifts, identity, scale changes, topology rejection, area, consistent 3D subdivision, reindexing of duplicate target samples and the difference between active and inferred positions.
