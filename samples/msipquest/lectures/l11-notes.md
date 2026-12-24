# 第 11 回「画像の雑音除去」 整理したスライドの覚え書き (先生の確認用)

元: AtipSlides `atip2027-11.tex` (Image Denoising, 解説 16 枚)。図はすべて描き直し (TikZ)。

| 整理したスライド | 元のスライド (frame の題) | 言い換え・まとめ方 |
|---|---|---|
| 入口「この建物で学ぶこと」 | Title / Contents / Image Denoising | 学ぶこと 3 つ (MAP 推定・ソフト閾値処理・ISTA) に絞った |
| ノイズ除去は MAP 推定 | Image Denoising、AWGN、Bayes' Theorem、Stochastic Model、Denoising as MAP Estimation、Image Denoising Model | 写真の代わりに 4×4 の格子 (なめらか → ざらざら → なめらか)。式は「忠実項 + 正則化項」の 1 つだけ |
| 小さい係数を消す: ソフト閾値処理 | AWGN and Image Transforms、Prior Knowledge on Image Data、ℓ1-Norm Regularization、Orthonormal Basis Case、Wavelet Shrinkage Denoising | φ_ST のグラフを描き直し。場合分けの式は言葉 (「\|c\|≦λ は 0、大きい係数は λ だけ 0 に近づける」) に |
| くり返して解く: ISTA | Proximal Gradient (PG)、Iterative Shrinkage-Thresholding Algorithm (ISTA) | 「勾配で 1 歩 → 近接写像」の輪の図。「ℓ1 ノルムの近接写像 = ソフト閾値処理」を式の箱に |

## 省いた所
- MATLAB に依存した内容 (サンプルコード、AtipWork のスクリプト名、Demonstration の節)。先生の指示 (2026-12-23)
- ℓ2 正則化 (リッジ)・正規方程式・最急降下法 (ℓ2 Norm Regularization、Normal Equation、Gradient Descent)
- ガウス分布・ラプラス分布の式、BPDN と誤差つき BP の関係、ステップ幅の条件、フィルタバンクの随伴の表
- 数値の例 (PSNR 22.13 dB → 26.99 dB など)。声にも入れていない

## クイズ
- 問: 1-ノルムの近接写像は、どんな処理？ 選択肢「ハード閾値処理|ソフト閾値処理|平均値フィルタ」、答え 2
- 手がかり: 「くり返して解く: ISTA」の式の箱 (ℓ1 ノルムの近接写像 = ソフト閾値処理)。「小さい係数を消す」のスライドにもソフト閾値処理の形がある
- 不正解の解説: ハード閾値処理 (ハードとソフトのグラフを並べる)、平均値フィルタ (近くの 3 つの平均をとる図)

## MsipText に合わせた直し (2026-12-24)
- 「雑音」→「ノイズ」(MsipText は「雑音」を使わない。ノイズ chapter08.tex:32、ノイズ除去)。回の題「画像の雑音除去」はそのまま
- 「元 x」→「原画像 x」(chapter08.tex:17)
- 「ℓ1 ノルム」「ℓ1 正則化」→「1-ノルム」「1-ノルム正則化」(chapter08.tex:728,749、appendix.tex:111)。スライド・声・クイズの問い
- 「辞書が正規直交なら」→「直交なら」(直交 DWT、chapter08.tex:805,811)
- 「ℓ1 正則化で雑音を消す」→「1-ノルム正則化でノイズを抑える」(chapter08.tex:823「ノイズを抑制」)
- 選択肢「移動平均」→「平均値フィルタ」(chapter03.tex:59。MsipText に「移動平均」は出てこない)。不正解 3 のスライドの題・文・声も
- 気になる点: 声の「1-ノルム」を読み上げが「いちマイナスノルム」と読まないか、msipquest_dict.csv で確かめたい
