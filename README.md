# MAGIN

**Track a changing shape, even when its mesh gains or loses vertices.** MAGIN is a MATLAB implementation of morphology-adaptive non-rigid registration for binary masks, outlines, triangular meshes and point clouds.

[Quick start](#quick-start) · [中文说明](README.zh-CN.md) · [How it works](docs/method.md) · [Function graph](#function-dependencies) · [Validation](docs/validation.md) · [Paper](https://doi.org/10.1016/j.celbio.2025.100216)

![A circle grows eight curved arms while a separate solve contracts the eight-arm shape to a circle. Dashed outlines mark the targets and gold trails follow the tips.](assets/magin.gif)

The gold trails follow eight tip IDs over **64 registration steps**. The left mesh grows from **493 to 1,522 faces**. The right mesh starts from the curled outline and contracts from **1,408 to 532 faces** in a separate run. Both start from measured contours alone.

## Quick start

[Download the ZIP](https://github.com/HedeleZeng/MAGIN/archive/refs/heads/main.zip) or clone this repository. Open its root folder in MATLAB and run

```matlab
MAGIN_demo
```

Press **Space** to pause or replay. Use **← / →** to step through the solve and **1 / 2 / 3** to switch between trajectories, control points and branch guides. Click the timeline to jump.

The demos generate their own data. Tested in **MATLAB R2025a**. The core works with base MATLAB. The 3D solver uses `knnsearch` when available and otherwise runs a slower, blocked search.

## Watch one edge split

![An adaptive control grid, a close-up of a mesh edge splitting at step 33, and the trajectory of its new vertex.](assets/split.gif)

At step **33**, vertices **276** and **293** gain a child, **655**. The hollow marker follows the weighted position of its ancestors. The solid marker follows the actual child from its first appearance.

| Mechanism | What to look for | Where to inspect it |
| --- | --- | --- |
| **Adaptive control points** | Smaller cells and more Gaussian centers around bends, dense samples and large residuals. | `G.Controls{k}.Fine`, `CellSize`, `Score` |
| **Mesh growth and contraction** | Stretched edges split. Short or redundant elements can retire as the outline retracts. The updated mesh enters the next fit. | `G.SplitList{k}`, `R.CollapseList{k}` |
| **Tracking** | A stable ID links positions across changing connectivity. Parent weights and activity flags distinguish inferred and active positions. | `MAGIN_track`, `G.Pairing.Trajectory` |

```matlab
[G,R] = MAGIN_demo(false);           % solve both ways without a viewer
child = MAGIN_detail(G);             % select and display a lasting split
[T,path] = MAGIN_track(G,child.ID);
disp(path(path.Step == T.Birth,:))
writetable(path,'track.csv')
```

![Adaptive cells near the moving outline and a single tip's curved path compared with its endpoint chord.](assets/trace.png)

Tip **15** travels **2.064** units along its recorded path. Its start and end are only **1.204** units apart. Branch guides estimated from the two flanks steer the motion. Each accepted step refits the deformation field. These paths describe the solver's motion. Two shapes alone cannot identify a unique physical trajectory.

## Bring your own data

Pass the **source first**. Use the same coordinate system and units for both inputs.

| Data | MATLAB call |
| --- | --- |
| Two logical masks, one object each | `G = MAGIN2D(movingBW,fixedBW);` |
| Ordered closed XY contours or planar triangular meshes | `G = MAGIN2D(M,F,Iterations=64);` |
| Densely sampled, unordered XY boundary | `loop = MAGIN_outline(P,'cloud');` |
| Prealigned XYZ samples or triangular surfaces | `S = MAGIN3D(M,F);` |

The 2D solver extracts one simple outer boundary and builds a new interior mesh. It handles segmented images, with no intensity matching or holes. The 3D solver can split shared edges of a source mesh. Point-only inputs retain their sampling. See [runnable input examples](examples/registration_inputs.m) and the [input and output guide](docs/method.md).

## Try a 3D surface

![Source mesh, target samples and the registered surface. New vertices concentrate near the ends of two protrusions.](assets/surface.png)

```matlab
[S,M,F] = MAGIN_demo3D;
j = 1;                               % row in the target input
id = S.Pairing.TargetToID(j);
[track,xyz] = MAGIN_track(S,id);
disp(xyz)
```

The synthetic surface has **1,600 known point pairs** for evaluation. The mean error at these original IDs drops from **0.0370 to 0.0235**. The mean nearest-vertex distance drops to **0.0042**. A close surface fit can still hide correspondence error. [See the three input modes and all 12 archived mesh pairs](docs/validation.md).

## Reproduce the figures and tests

```matlab
[G,R] = MAGIN_demo(false);
MAGIN_export(G,R,'output')                     % GIF, statistics, pairs and events
MAGIN_detail(G,[],'output/split.gif')
MAGIN_explain(G,'output/trace.png')
results = runtests('tests');
assertSuccess(results)
```

For more examples, [compare mesh settings](examples/compare_settings.m), [measure 3D tracking](examples/surface_tracking.m) or [run the Zenodo validation](examples/validate_zenodo.m).

## Function dependencies

Follow the arrows from a caller to the functions it uses. The purple nodes show the routines [MAGIN2D](MAGIN2D.m) and [MAGIN3D](MAGIN3D.m) share to place control points and fit Gaussian fields. [MAGIN_track](MAGIN_track.m) follows vertex IDs in either solver.

[![MAGIN function dependency graph with direct calls across 2D registration, 3D registration, shared Gaussian fitting and tracking.](assets/function-dependencies.png)](assets/function-dependencies.png)

MATLAB identified 57 direct dependencies across 37 function files in the root and `private/`. Local functions are grouped with their files. Tests, example scripts and external dependencies are omitted.

## Research background

MAGIN stands for **morphology-adaptive Gaussian radial basis function-based iterative non-rigid registration**. This repository generalizes the original research workflow. It adds a planar example, adaptive refinement and explicit trajectory histories. The [original Zenodo archive](https://doi.org/10.5281/zenodo.14957740) preserves the study code and sample workspace. [Method notes and related work](docs/method.md#research-context) describe the differences.

Hedele Zeng, Takanori Sano, Jun-ichi Kawabe and Yukiko T. Matsunaga. [Spatiotemporal analysis of pericyte-induced nascent angiogenic morphogenesis dynamics and heterogeneity using microvessel-on-a-chips](https://doi.org/10.1016/j.celbio.2025.100216). *Cell Biomaterials* 2, 100216 (2026). Please include the Git commit you used when reporting results.

## Contributors

- **Hedele Zeng** — Developed MAGIN and designed the growth, contraction and tracking examples.
- **OpenAI Codex** (AI assistant) — Helped generalize the MATLAB implementation, build the animations and validate the results.
