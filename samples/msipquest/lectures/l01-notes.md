# 第 1 回「デジタル画像の表現」 整理したスライドの覚え書き (先生の確認用)

元: AtipSlides `atip2027-01.tex` (Digital Image Representation, 24 枚)。図はすべて描き直し (TikZ)。

| 整理したスライド | 元のスライド (frame の題) | 言い換え・まとめ方 |
|---|---|---|
| 入口「この建物で学ぶこと」 | Title / Contents | 学ぶこと 3 つに絞った |
| 画像は配列 | Digital Image Representation、Array representation of images | 次元 (2・3・4 次元) と画素・ボクセルだけに。標準基底での展開は省いた |
| データ量 = ビット数 × 要素の数 | Data Amount | 式 1 つと 2 つの例 (8 MB・191 MB) を棒グラフに |
| 8 ビットは 256 段階 | Data Amount (bit depth) | 段階の数 = 2 のビット数乗を、グラデーションの帯で |

## 省いた所
- MATLAB に依存した内容 (データの型 uint8・double、im2double、飽和、imread などの関数)。先生の指示 (2026-12-23)
- 標準基底による展開、サンプリングの前後の図、演習

## クイズ
- 問: 8 ビットの画素が取れる値は何通り？ (答え 256 通り)。手がかりは「8 ビットは 256 段階」のスライド
- 前の問 (uint8(200) + uint8(100)) は MATLAB に依存するので差し替えた
