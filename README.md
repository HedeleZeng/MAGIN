# MAGIN (v2 261217)

**Track the same vertices through growth and regression.** MAGIN (morphology-adaptive Gaussian radial basis function-based iterative non-rigid registration) is a MATLAB toolkit for binary masks, outlines, triangle meshes and point clouds  registration.

[简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [Quick start](#quick-start) · [Method](docs/method.md) · [Comparisons](docs/comparison.md) · [Function graph](assets/function-dependencies.png) · [Paper](https://doi.org/10.1016/j.celbio.2025.100216)

![Eight smooth arms grow. From left to right, B-spline + ICP, baseline MAGIN and skeleton-guided MAGIN. Gold marks the original tips.](assets/octopus.gif)

**Where do the original tips end up?** Follow the gold dots around the bends. On this synthetic octopus, mean tip error was **1.2873** for B-spline + ICP, **1.3031** for baseline MAGIN and **0.0214** with skeleton guidance.

## Quick start

[Download the ZIP](https://github.com/HedeleZeng/MAGIN/archive/refs/heads/main.zip), open the extracted folder in MATLAB and run

```matlab
addpath('matlab')
[R,M,F,D] = MAGIN_demo3D;
[tip,path] = MAGIN_track(R,D.Tips(1));
```

Press **Space** to pause or replay, **← / →** to step, **1** for tracks, **2** for spherical harmonics and **3** for controls and new vertices. Rotate with **A/D** and tilt with **W/S**.

The demos include CGAL skeletons and saved B-spline trajectories. MATLAB computes the MAGIN fits and scores locally. Tested in R2025a. [Build CGAL](native/README.md) to extract skeletons from your own meshes.

## Growth and regression on a rough surface

![Gold tips grow and pink tips recede on two independently sampled rough meshes. The gray surface is the target.](assets/octopus-mixed.gif)

Gold trails mark four growing arms. Pink trails mark four regressing arms. Baseline MAGIN achieved a higher **3D Dice** than skeleton-guided MAGIN (0.9654 vs. 0.9589), yet its original tips finished farther from their reference positions (1.4289 vs. 0.0497).

Run `MAGIN_viewer3D(MAGIN_compare3D("mixed"))`. Lower Hausdorff and Chamfer distances indicate closer vertex sets. Higher 3D Dice indicates greater volume overlap. [Metric definitions and results](docs/comparison.md) · [Per-step CSV](docs/results/steps.csv)

## How it works

1. [Match the shapes](docs/method.md#three-dimensional-surfaces-and-point-clouds). Pair reliable skeleton branches. If either mesh lacks a usable skeleton, automatic mode matches by XYZ distance.
2. [Adapt the controls](docs/method.md#two-scales-of-deformation). Concentrate Gaussian centers near sharp bends and large residuals.
3. [Update the mesh](docs/method.md#growth-and-regression-in-2d). Split stretched edges and retire redundant vertices during 2D regression. The next fit uses the updated mesh.
4. [Track each ID](docs/method.md#following-a-vertex). Save every accepted position and the parents of new vertices. Each path describes one possible motion.

## Growth and regression in 2D

![A circle grows eight curved arms on the left. An independent regression returns an eight-arm outline to a circle on the right.](assets/magin.gif)

Run `MAGIN_demo` for two independent solves. Over 64 steps, growth takes the mesh from **493 to 1,522 faces** and regression from **1,408 to 532**. [Watch an edge split](docs/method.md#following-a-vertex).

## Use your own data

Pass the source first. Use the same coordinate system and units for both shapes.

```matlab
G = MAGIN2D(movingMask,fixedMask);  % logical masks or ordered XY outlines
S = MAGIN3D(M,F);                   % triangular meshes or XYZ rows
scores = MAGIN_metrics3D(S.History,F);
```

[Input examples](examples/registration_inputs.m) · [Point clouds](examples/surface_tracking.m) · [Options](docs/method.md) · [Tests](docs/comparison.md#run-the-comparison)

## Contributors

**Hedele Zeng** developed MAGIN and designed the tracking experiments. **OpenAI Codex** (AI assistant) helped generalize the implementation, create the animations and run the comparisons.

Please cite the [original study](https://doi.org/10.1016/j.celbio.2025.100216) and identify the commit used.
