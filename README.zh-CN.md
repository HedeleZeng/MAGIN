# MAGIN

**如果网格在变形时不断分裂、减面，还能追踪同一个点吗？** MAGIN 用 MATLAB 实现形态自适应的非刚性配准。输入可以是二值图像、轮廓、三角网格或三维点云。

[English](README.md) · [方法与接口](docs/method.md) · [函数依赖图](#函数依赖图) · [验证数据](docs/validation.md) · [论文](https://doi.org/10.1016/j.celbio.2025.100216)

![左侧从圆形长出八条弯曲的腕，右侧从展开的章鱼形状收缩成圆形。虚线为各自的目标，金色为腕尖轨迹。](assets/magin.gif)

左侧从圆形出发，网格由 **493 个面增加到 1,522 个面**。右侧从展开的八腕轮廓独立求解，网格由 **1,408 个面减少到 532 个面**。两次求解各经过 64 步。金线连起每一步的腕尖位置，虚线表示目标轮廓。

## 先试一次

[下载压缩包](https://github.com/HedeleZeng/MAGIN/archive/refs/heads/main.zip)并解压，在 MATLAB 中进入项目根目录，运行

```matlab
MAGIN_demo
```

用**空格**暂停或重播，用 **← / →** 逐帧查看。按 **1、2、3** 切换腕尖轨迹、控制点和分支中心线。点击时间轴可以跳转。

示例自己生成数据，已在 MATLAB R2025a 上验证。核心示例可用基础 MATLAB 运行。三维搜索会优先使用 `knnsearch`，缺少统计工具箱时自动采用分块计算。

## 看清一次顶点分裂

![左侧显示自适应控制点，中间放大网格分裂，右侧追踪新生顶点的轨迹。](assets/split.gif)

第 **33** 步，连接 **276** 和 **293** 号顶点的边分裂，新顶点 **655** 出现。分裂前，空心圆表示由父节点加权推算的位置。分裂后，实心圆表示新顶点的实际位置。

| 机制 | 画面里能看到什么 | 在哪里查看 |
| --- | --- | --- |
| **自适应控制点** | 转弯急、采样密、偏差大的位置会优先细分控制网格。每个占用单元都有一个根据样本权重调整位置的高斯中心。 | `G.Controls{k}.Fine`、`CellSize`、`Score` |
| **网格生长与收缩** | 被拉长的边分裂，收缩中冗余的顶点逐步退出。新网格继续参与下一步求解。 | `G.SplitList{k}`、`R.CollapseList{k}` |
| **顶点追踪** | 网格中行号可能变化，顶点 ID 保持不变。父节点权重和活跃标记说明哪些位置由模型推算。 | `MAGIN_track`、`G.Pairing.Trajectory` |

```matlab
[G,R] = MAGIN_demo(false);            % 分别计算生长和收缩
child = MAGIN_detail(G);              % 自动选出一个持续存在的新顶点
[T,path] = MAGIN_track(G,child.ID);
disp(path(path.Step == T.Birth,:))
writetable(path,'track.csv')
```

`path.Active` 为真时，该 ID 存在于当前网格。`T.SourceID` 和 `T.SourceWeight` 给出它与初始网格的关系。`T.ActiveLength` 只计算实际存在期间的路程。

![左图是控制网格，右图将逐步记录的腕尖轨迹与起终点连线对照。](assets/trace.png)

15 号腕尖走过的路径长 **2.064**，起终点直线距离是 **1.204**。程序从分支的两侧轮廓估计中心线，沿局部切向推进，每一步重新拟合形变场。**这里的轨迹描述求解过程。** 仅凭两个形状，无法唯一确定真实的生物运动或时间尺度。

## 用自己的数据

两个输入应使用相同的单位和坐标系。第一个参数是源数据，第二个参数是目标数据。

| 输入 | MATLAB 调用 |
| --- | --- |
| 两张逻辑型二值图像 | `G = MAGIN2D(movingBW,fixedBW);` |
| 有序 XY 轮廓或二维三角网格 | `G = MAGIN2D(M,F,Iterations=64);` |
| 稠密、近似等间距的无序边界点 | `loop = MAGIN_outline(P,'cloud');` |
| 已粗对齐的 XYZ 点云或三角曲面 | `S = MAGIN3D(M,F);` |

二维接口处理单个无孔轮廓，会根据边界重建内部网格。图像输入需要先完成分割。三维接口可细分源曲面的共享边，纯点云输入保留原有采样。可直接运行[输入示例](examples/registration_inputs.m)。

## 三维曲面验证

![源网格、目标采样和配准后的网格，橙色点为新增顶点。](assets/surface.png)

```matlab
[S,M,F] = MAGIN_demo3D;
j = 1;                                 % 原始目标数据中的行号
id = S.Pairing.TargetToID(j);
[track,xyz] = MAGIN_track(S,id);
disp(xyz)
```

合成曲面有 1,600 个已知对应点。原始 ID 的平均对应误差从 **0.0370 降到 0.0235**，双向最近顶点平均距离降到 **0.0042**。前者衡量点跟得准不准，后者衡量两个点集贴得近不近。三维最近邻配对允许多个目标点指向同一个源 ID。

[验证页](docs/validation.md)列出了三种三维输入模式和原始 Zenodo 工作区的 12 组结果，包括新版本误差较高的两组。

## 导出与测试

```matlab
[G,R] = MAGIN_demo(false);
MAGIN_export(G,R,'output')            % 动画、统计、配对、轨迹和顶点事件
MAGIN_detail(G,[],'output/split.gif')
MAGIN_explain(G,'output/trace.png')
results = runtests('tests');
assertSuccess(results)
```

更多示例可查看[网格参数对照](examples/compare_settings.m)、[三维追踪](examples/surface_tracking.m)与 [Zenodo 数据验证](examples/validate_zenodo.m)。

## 函数依赖图

箭头从调用者指向被调用的函数。紫色部分是 [MAGIN2D](MAGIN2D.m) 和 [MAGIN3D](MAGIN3D.m) 共用的控制网格与高斯拟合函数。[MAGIN_track](MAGIN_track.m) 可以追踪两种配准结果中的顶点 ID。

[![MAGIN 函数依赖图，展示二维配准、三维配准、共享高斯拟合和顶点追踪之间的直接调用关系。](assets/function-dependencies.png)](assets/function-dependencies.png)

MATLAB 在根目录和 `private/` 的 37 个函数文件中识别出 57 条直接依赖。文件内的局部函数合并到所属文件，图中省略了测试、示例脚本和外部依赖。

## 研究背景

MAGIN 的全称是 *Morphology-adaptive Gaussian radial basis function-based iterative non-rigid registration*。这个版本把通用配准从特定实验的分割与统计流程中独立出来，增加了二维演示、动态网格细化和逐步追踪。[Zenodo](https://doi.org/10.5281/zenodo.14957740) 保留原研究代码和样例工作区。

Hedele Zeng、Takanori Sano、Jun-ichi Kawabe、Yukiko T. Matsunaga，[原始论文](https://doi.org/10.1016/j.celbio.2025.100216)，*Cell Biomaterials* 2, 100216 (2026)。报告计算结果时，请同时记录所用 Git 提交号。

## 贡献者

- **Hedele Zeng** — 开发了 MAGIN 方法，设计了生长、收缩和顶点追踪示例。
- **OpenAI Codex**（AI 助手）— 协助将 MATLAB 代码通用化、制作动画并验证结果。
