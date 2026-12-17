# MAGIN

**网格在生长或收缩时，原来的顶点去了哪里？** MAGIN 用 MATLAB 做形态自适应非刚性配准，支持二值图像、轮廓、三角网格和点云。

[English](README.md) · [方法与参数](docs/method.md) · [四组对照](docs/comparison.md) · [函数依赖图](assets/function-dependencies.png) · [论文](https://doi.org/10.1016/j.celbio.2025.100216)

![同一只三维章鱼的两次配准。左侧为基础版，右侧为骨骼引导版。金点是原始腕尖，蓝线表示移动的引导骨骼。](assets/octopus.gif)

看金色的腕尖。两边的网格都接近灰色目标，但左侧有些原始腕尖留在了腕的中段。右侧沿蓝色骨骼推进，八个腕尖的平均终点误差从 **1.3031** 降至 **0.0214**。基础版的最近采样点距离反而更小，但部分腕之间出现了错误的连接。[查看章鱼与 Y 形分支的四组对照](docs/comparison.md)，包括单独使用球谐特征和与骨骼结合的结果。

## 快速开始

[下载仓库](https://github.com/HedeleZeng/MAGIN/archive/refs/heads/main.zip)，解压后在 MATLAB 中进入项目根目录，运行

```matlab
addpath('matlab')
[R,M,F,D] = MAGIN_demo3D;
[tip,path] = MAGIN_track(R,D.Tips(1));
```

按**空格**暂停或重播，**← / →** 逐步查看。按 **1** 看追踪，**2** 看球谐对照，**3** 看控制点和新增顶点。用 **A/D** 旋转，**W/S** 改变俯仰角。

示例自带 CGAL 提取的骨骼，下载后无需编译。已在 MATLAB R2025a 测试。给自己的网格提取骨骼时，请先[编译 CGAL 工具](native/README.md)。

## 配准过程

1. **[匹配形态](docs/method.md#three-dimensional-surfaces-and-point-clouds)**。三维网格先匹配可靠的分支，再沿中心线携带表面偏移。任一侧缺少可用骨骼时，自动用基础 MAGIN 按 XYZ 空间距离配对。
2. **[自适应布置控制点](docs/method.md#two-scales-of-deformation)**。在弯曲明显或残差较大的区域加密高斯控制点。先拟合整体形变，再修正局部残差。
3. **[更新网格](docs/method.md#growth-and-contraction-in-2d)**。长边分裂，二维收缩时还会移除冗余顶点。新网格参与下一次拟合。
4. **[按 ID 追踪](docs/method.md#following-a-vertex)**。保存每次接受的位置和新增顶点的两个父 ID。轨迹记录求解过程。仅凭起点和终点无法唯一确定真实运动。

## 二维生长与收缩

![圆形逐步展开八条弯曲的腕。右侧从八腕形状独立求解，收缩回圆形。](assets/magin.gif)

运行 `MAGIN_demo` 查看两个方向的独立求解。经过 64 步，左侧从 **493 面增至 1,522 面**，右侧从 **1,408 面减至 532 面**。[观察一条边的分裂和子顶点的轨迹](docs/method.md#following-a-vertex)。

## 使用自己的数据

源数据放在前面，两组数据需要使用同一坐标系和单位。

```matlab
G = MAGIN2D(movingMask,fixedMask);   % 逻辑掩膜或有序 XY 轮廓
S = MAGIN3D(M,F);                    % 三角网格或 XYZ 坐标
disp(S.Guidance.Mode)
```

[图像与轮廓](examples/registration_inputs.m) · [点云](examples/surface_tracking.m) · [选项与输出](docs/method.md) · [运行测试](docs/comparison.md#run-the-comparison)

## 贡献者

**Hedele Zeng** 开发 MAGIN 并设计追踪实验。**OpenAI Codex**（AI 助手）协助通用化实现、动画制作与对照测试。

引用时请注明[原始论文](https://doi.org/10.1016/j.celbio.2025.100216)和所用提交版本。
