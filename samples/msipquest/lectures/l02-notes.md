# 第 2 回「画像の入出力」 整理したスライドの覚え書き (先生の確認用)

元: AtipSlides `atip2027-02.tex` (Input and Output of Images, 24 枚)。図はすべて描き直し (TikZ / pgfplots)。

| 整理したスライド | 元のスライド (frame の題) | 言い換え・まとめ方 |
|---|---|---|
| 入口「この建物で学ぶこと」 | Title / Contents / Input and Output of Images | 画素ごとの処理 (同じ変換をすべての画素に) を入口のセリフで。学ぶこと 3 つに絞った |
| べき乗変換（ガンマ） | Power-Law Transform | $y=x^\gamma$ ($c=1$) と 3 本の曲線 ($\gamma=0.5$・1・2)。例 64 → 128 / 16 はまとめの帯に (127.75・16.06 は丸めた値だけ) |
| ヒストグラム平坦化 | Histogram、Histogram Equalization、Example / Results of Histogram Equalization | 変換表の式 $y=(L-1)\sum_{v\le x}p_v$ を 1 つ。ヒストグラムの前後は棒の形 (作った値) で表した。丸め $\lfloor\cdot\rceil$ は省いた |
| 色の表し方: RGB と HSV | RGB Colour Space、HSV Colour Space、Relation between RGB and HSV | 立方体を灰色の軸から見た六角形で、色相 = 角度・彩度 = 距離。明度 = 最大の成分 |

## 言い換えた所
- 「Power-law transform」→「べき乗変換（ガンマ）」、「Histogram equalization」→「ヒストグラム平坦化」、「lookup table」→「変換表」
- 六角形の頂点の色は、決まり (ロゴの三色と白黒だけ) に合わせて、色を塗らず字 (赤・黄・緑…) で示した。元のスライドは頂点を実際の色で塗っている

## 省いた所
- MATLAB に依存した内容 (Image / Video Input・Display・Output in MATLAB、Video Processing の 7 枚、imadjust・histeq・rgb2hsv・rgb2ycbcr などの関数名)。先生の指示 (2026-12-23)
- YCbCr Colour Space (行列の数値が多く、板では読めない)、HSV の求め方の場合分けとオレンジの例、連続の場合の平坦化の原理 (確率密度)、8 段階の平坦化の計算例、Sample Codes・演習

## クイズ
- 問: べき乗変換で、ガンマを 1 より小さくすると？ 選択肢「画像が暗くなる｜一様な分布になる｜画像が明るくなる」、答え 3 (今の台本のまま)
- 手がかりは「べき乗変換（ガンマ）」のスライド ($\gamma<1$: 明るく)。不正解 2「一様な分布になる」は「ヒストグラム平坦化」のスライドの言葉に対応
