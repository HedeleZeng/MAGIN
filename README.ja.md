# MAGIN

**成長や退縮の過程で、同じ頂点がどこへ移動するかを追跡します。** MAGIN は MATLAB で動作する非剛体位置合わせツールです。二値マスク、輪郭、三角形メッシュ、点群を扱えます。

[English](README.md) · [简体中文](README.zh-CN.md) · [手法の詳細](docs/method.md) · [比較実験](docs/comparison.md) · [関数の依存関係](assets/function-dependencies.png) · [論文](https://doi.org/10.1016/j.celbio.2025.100216)

![滑らかな表面を持つタコのモデル。左から B-spline + ICP、基本版 MAGIN、骨格誘導型 MAGIN。金色の点が元の腕の先端を示す。](assets/octopus.gif)

**腕の先端にあった頂点は、成長後も先端にあるでしょうか。** 金色の点を追ってみてください。この合成モデルでの先端の平均位置誤差は、B-spline + ICP で **1.2873**、基本版 MAGIN で **1.3031**、骨格誘導型 MAGIN で **0.0214** でした。

## 使い方

[ZIP ファイル](https://github.com/HedeleZeng/MAGIN/archive/refs/heads/main.zip)を展開し、MATLAB でプロジェクトのルートフォルダーを開いて実行します。

```matlab
addpath('matlab')
[R,M,F,D] = MAGIN_demo3D;
[tip,path] = MAGIN_track(R,D.Tips(1));
```

**スペース**で一時停止・再生、**← / →** でコマ送りができます。**1** で軌跡、**2** で球面調和関数を用いた比較、**3** で制御点と追加された頂点を表示します。**A/D** で視点を回転し、**W/S** で傾きを変えます。

デモには CGAL で抽出した骨格と B-spline の計算済み軌跡を同梱しています。MAGIN の位置合わせと評価は手元の MATLAB で実行します。R2025a で動作を確認しています。ご自身のメッシュから骨格を抽出する場合は、[CGAL ツールをビルド](native/README.md)してください。

## 凹凸のある表面で成長と退縮が同時に起こる例

![金色の点で示した4本の腕が伸び、ピンク色の点で示した4本の腕が退縮する。灰色は目標形状。](assets/octopus-mixed.gif)

金色の4本が伸び、ピンク色の4本が退縮します。基本版のほうが骨格誘導型よりも体積の重なりは大きくなりました（3D Dice は 0.9654 と 0.9589）。一方、腕の先端の平均位置誤差は骨格誘導型のほうが小さくなりました（基本版 1.4289、骨格誘導型 0.0497）。

`MAGIN_viewer3D(MAGIN_compare3D("mixed"))` で再生できます。Hausdorff 距離と Chamfer 距離は小さいほど頂点集合が近く、3D Dice は 1 に近いほど体積の重なりが大きいことを示します。[指標の定義と結果](docs/comparison.md) · [各ステップの CSV](docs/results/steps.csv)

## 処理の流れ

1. [形状の対応付け](docs/method.md#three-dimensional-surfaces-and-point-clouds)。信頼できる骨格の枝を対応付けます。どちらかの骨格が使えない場合、自動モードでは XYZ 座標間の距離を使います。
2. [制御点の適応配置](docs/method.md#two-scales-of-deformation)。曲がりの強い部分や残差の大きい領域にガウス関数の中心を密に配置します。
3. [メッシュの更新](docs/method.md#growth-and-regression-in-2d)。伸びた辺を分割します。二次元の退縮では余分な頂点を取り除き、更新したメッシュを次の計算に使います。
4. [頂点 ID の追跡](docs/method.md#following-a-vertex)。各ステップで採用した位置と、新しい頂点の親 ID を記録します。得られる軌跡は、二つの形状を結ぶ動きの一例です。

## 二次元の成長と退縮

![左は円から8本の腕が伸びる成長過程。右は腕が退縮して円に戻る過程。](assets/magin.gif)

`MAGIN_demo` は成長（Growth）と退縮（Regression）を別々に計算します。64 ステップで三角形の数は、成長時に **493 から 1,522**、退縮時に **1,408 から 532** に変化します。[辺の分割例](docs/method.md#following-a-vertex)

## 自分のデータを使う

変形前のデータを第1引数に、目標データを第2引数に指定します。座標系と単位はそろえてください。

```matlab
G = MAGIN2D(movingMask,fixedMask);  % 二値マスクまたは順序付きの XY 輪郭
S = MAGIN3D(M,F);                   % 三角形メッシュまたは XYZ 座標
scores = MAGIN_metrics3D(S.History,F);
```

[入力例](examples/registration_inputs.m) · [点群](examples/surface_tracking.m) · [オプション](docs/method.md) · [テスト](docs/comparison.md#run-the-comparison)

## 開発・協力

**Hedele Zeng** が MAGIN を開発し、追跡実験を設計しました。**OpenAI Codex**（AI アシスタント）が実装の汎用化、アニメーションの作成、比較実験を支援しました。

引用時には[原著論文](https://doi.org/10.1016/j.celbio.2025.100216)と使用したコミットを明記してください。
