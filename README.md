# MAGIN

**Track the same vertices as a shape grows or contracts.** MAGIN fits a non-rigid deformation in MATLAB for binary masks, outlines, triangle meshes and point clouds.

[中文](README.zh-CN.md) · [Quick start](#quick-start) · [Method](docs/method.md) · [3D comparison](docs/comparison.md) · [Function graph](assets/function-dependencies.png) · [Paper](https://doi.org/10.1016/j.celbio.2025.100216)

![Baseline and skeleton-guided MAGIN fitting the same eight-arm surface. Gold trails track the original tips. Blue lines show the moving guide.](assets/octopus.gif)

**Where did the original tips go?** Both meshes approach the gray target. Follow the gold dots. On this synthetic octopus, mean tip error fell from **1.3031** with baseline MAGIN to **0.0214** with skeleton guidance. The baseline had a smaller nearest-sample distance, yet it formed thin bridges between arms. [Compare all four runs, including spherical harmonics](docs/comparison.md).

## Quick start

[Download the ZIP](https://github.com/HedeleZeng/MAGIN/archive/refs/heads/main.zip), open the extracted folder in MATLAB and run

```matlab
addpath('matlab')
[R,M,F,D] = MAGIN_demo3D;
[tip,path] = MAGIN_track(R,D.Tips(1));
```

Press **Space** to pause or replay, **← / →** to step, **1** for tracking, **2** for the spherical harmonic comparison and **3** for controls and new vertices. Rotate with **A/D** and tilt with **W/S**.

The demos include precomputed CGAL graphs and run without compilation. Tested in MATLAB R2025a. [Build the optional CGAL helper](native/README.md) for new meshes.

## How it works

1. **[Match the shapes](docs/method.md#three-dimensional-surfaces-and-point-clouds).** In 3D, pair reliable branches and carry surface offsets along their centerlines. If either skeleton is missing or unsuitable, match by XYZ distance.
2. **[Adapt the controls](docs/method.md#two-scales-of-deformation).** Concentrate Gaussian centers near sharp turns and large residuals. A broad field moves the shape and a finer field corrects local errors.
3. **[Update the mesh](docs/method.md#growth-and-contraction-in-2d).** Split stretched edges. During 2D contraction, retire redundant vertices. The next fit uses the updated mesh.
4. **[Track each ID](docs/method.md#following-a-vertex).** Save every accepted step and both parents of each new vertex. The path records solver motion. Physical motion cannot be inferred uniquely from two shapes.

## Growth and contraction in 2D

![A circle grows eight curved arms while an independent solve contracts an eight-arm mesh into a circle.](assets/magin.gif)

Run `MAGIN_demo` for both directions. Over 64 steps the growing mesh goes from **493 to 1,522 faces** and the contracting mesh from **1,408 to 532**. [Watch a single edge split](docs/method.md#following-a-vertex).

## Use your own data

Pass the source first, in the same coordinate system and units as the target.

```matlab
G = MAGIN2D(movingMask,fixedMask);   % logical masks or ordered XY outlines
S = MAGIN3D(M,F);                    % triangular meshes or XYZ rows
disp(S.Guidance.Mode)
```

[Input examples](examples/registration_inputs.m) · [Point clouds](examples/surface_tracking.m) · [Options and outputs](docs/method.md) · [Tests](docs/comparison.md#run-the-comparison)

## Contributors

**Hedele Zeng** developed MAGIN and designed the tracking experiments. **OpenAI Codex** (AI assistant) helped generalize the implementation, create the animations and run the comparisons.

Please cite the [original study](https://doi.org/10.1016/j.celbio.2025.100216) and identify the commit used.
