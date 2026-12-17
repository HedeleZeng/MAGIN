# MAGIN

**网格生长或回缩时，原来的顶点去了哪里？** MAGIN 用 MATLAB 做非刚性配准，支持二值掩膜、轮廓、三角网格和点云。

[English](README.md) · [日本語](README.ja.md) · [快速开始](#快速开始) · [方法与参数](docs/method.md) · [对比实验](docs/comparison.md) · [函数依赖图](assets/function-dependencies.png) · [论文](https://doi.org/10.1016/j.celbio.2025.100216)

![光滑章鱼的八条腕足同时伸长。从左到右依次是 B-spline + ICP、基础 MAGIN 和骨骼引导 MAGIN。金色圆点标记原始腕尖。](assets/octopus.gif)

**腕足伸长后，原来的腕尖还在最前端吗？** 沿着金色轨迹看。在这组合成数据上，B-spline + ICP、基础 MAGIN 和骨骼引导 MAGIN 的腕尖平均终点误差依次为 **1.2873、1.3031、0.0214**。

## 快速开始

[下载仓库](https://github.com/HedeleZeng/MAGIN/archive/refs/heads/main.zip)，解压后在 MATLAB 中进入项目根目录，运行

```matlab
addpath('matlab')
[R,M,F,D] = MAGIN_demo3D;
[tip,path] = MAGIN_track(R,D.Tips(1));
```

按**空格**暂停或重播，**← / →** 逐步查看。按 **1** 看轨迹，**2** 看球谐对照，**3** 看控制点和新增顶点。用 **A/D** 旋转视角，**W/S** 改变俯仰角。

示例自带 CGAL 提取的骨骼和预先计算的 B-spline 轨迹。MATLAB 在本机计算 MAGIN 配准结果与评分。已在 R2025a 测试。为自己的网格提取骨骼时，请先[编译 CGAL 工具](native/README.md)。

## 粗糙表面同时生长与回缩

![金色标记的四条腕足向外生长，粉色标记的四条向内回缩。源网格和目标网格都有表面起伏，灰色表示目标。](assets/octopus-mixed.gif)

金色的四条腕足伸长，粉色的四条回缩。基础 MAGIN 的体积重合度略高于骨骼引导版（3D Dice 为 0.9654 和 0.9589），但腕尖平均终点误差更大（1.4289 和 0.0497）。

运行 `MAGIN_viewer3D(MAGIN_compare3D("mixed"))` 查看。Hausdorff 和 Chamfer 距离越小，顶点集合越接近。3D Dice 越接近 1，体积重合度越高。[指标定义和完整对照](docs/comparison.md) · [逐步数据](docs/results/steps.csv)

## 配准过程

1. [匹配形态](docs/method.md#three-dimensional-surfaces-and-point-clouds)。配对可靠的骨骼分支。任一侧缺少可用骨骼时，自动模式按 XYZ 空间距离配对。
2. [自适应布置控制点](docs/method.md#two-scales-of-deformation)。在弯曲明显或残差较大的区域加密高斯控制点。
3. [更新网格](docs/method.md#growth-and-regression-in-2d)。分裂受拉伸的长边，二维回缩时移除冗余顶点。新网格参与下一次拟合。
4. [按 ID 追踪](docs/method.md#following-a-vertex)。保存每次接受的位置和新增顶点的两个父 ID。轨迹记录了起点和终点之间一种可能的运动。

## 二维生长与回缩

![左侧 Growth 从圆形长出八条弯曲的腕足，右侧 Regression 从八腕轮廓回缩成圆。](assets/magin.gif)

运行 `MAGIN_demo` 查看两个方向的独立求解。经过 64 步，生长侧从 **493 面增至 1,522 面**，回缩侧从 **1,408 面减至 532 面**。[观察一条边的分裂](docs/method.md#following-a-vertex)。

## 使用自己的数据

源数据放在前面，两组数据使用同一坐标系和单位。

```matlab
G = MAGIN2D(movingMask,fixedMask);  % 逻辑掩膜或有序 XY 轮廓
S = MAGIN3D(M,F);                   % 三角网格或 XYZ 坐标
scores = MAGIN_metrics3D(S.History,F);
```

[输入示例](examples/registration_inputs.m) · [点云](examples/surface_tracking.m) · [选项与输出](docs/method.md) · [测试](docs/comparison.md#run-the-comparison)

## 贡献者

**Hedele Zeng** 开发 MAGIN 并设计追踪实验。**OpenAI Codex**（AI 助手）协助通用化实现、动画制作与对照测试。

引用时请注明[原始论文](https://doi.org/10.1016/j.celbio.2025.100216)和所用提交版本。
