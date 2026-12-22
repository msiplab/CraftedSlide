# 第 4 回「線形シフト不変システム」 整理したスライドの覚え書き (先生の確認用)

元: AtipSlides `atip2027-04.tex` (Linear Shift-Invariant Systems, 24 枚)。図はすべて描き直し (TikZ)。

| 整理したスライド | 元のスライド (frame の題) | 言い換え・まとめ方 |
|---|---|---|
| 入口「この建物で学ぶこと」 | Title / Contents / Linear Shift-Invariant Systems | 学ぶこと 3 つに絞った |
| 線形性とシフト不変性 | Multidimensional Systems | 定義を 2 行の図 ($a_1x_1+a_2x_2 \to a_1y_1+a_2y_2$、$x[n-m] \to y[n-m]$) に。多次元の添字 $\boldsymbol{n}$ は 1 次元の $n$ に |
| インパルス応答と畳み込み | Standard-Basis Expansion、Convolution、Example: Univariate Convolution、Impulse Response and Filter Kernel | 式は $y[n]=\sum_m h[m]x[n-m]$ を 1 つ。元の 1 次元の例 (1,2,3 と 1/3 が 3 つ → 1/3, 1, 2, 5/3, 1) を 1 行で。証明 (標準基底での展開) は省いた |
| 行列で表す | Column Vectorization、Linear Systems and Matrix Representation、Commutative Diagram | 2×3 の配列を列ごとに並べて 6 要素のベクトルに。$\mathbf{y}=\mathbf{T}\mathbf{x}$ と「各列 = 1 か所だけ 1 の画像への応答」 |

## 言い換えた所
- 「standard-basis array (標準基底の配列)」→「1 か所だけ 1 の画像」、「column vectorization」→「列ごとに上から並べる」
- 「system: a map from arrays to arrays」→「配列を受け取って配列を返す写像」
- 1 次元の例の分数は、板で読めるよう 1/3・5/3 と斜線で書いた (セリフは「3 分の 1」)

## 省いた所
- MATLAB に依存した内容 (conv・conv2・imfilter の "conv"/"corr"・rot90・convmtx・circshift・reshape・X(:) などの関数名とコード)。先生の指示 (2026-12-23)
- 畳み込みと相関 (カーネルの反転)・局所的な内積としての見方、2 次元の畳み込みの計算例、分離可能なシステム (SVD・階数)、FIR / IIR、周期信号・基本周期・巡回シフト・巡回畳み込みとその行列、Sample Codes・演習

## クイズ
- 問: 線形シフト不変システムの働きを、ひとつで決めるものは？ 選択肢「インパルス応答｜ヒストグラム｜近傍の中央値」、答え 1 (今の台本は「ヒストグラム｜インパルス応答｜近傍の中央値」で答え 2。第 01〜04 回の答えの位置が 1・3・2・1 とばらけるよう並べ替えた)
- 手がかりは「インパルス応答と畳み込み」のスライド (まとめの帯「働きはインパルス応答ひとつで決まり」)
- 不正解 3「近傍の中央値」の解説は、第 3 回の順序統計フィルタ (非線形) を受けて、9,0,0 と 0,0,9 の例で線形でないことを示した
