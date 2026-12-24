# 第 8 回「離散コサイン変換」 整理したスライドの覚え書き (先生の確認用)

元: AtipSlides `atip2027-08.tex` (Discrete Cosine Transforms, 24 枚)。図はすべて描き直し (TikZ / pgfplots)。

| 整理したスライド | 元のスライド (frame の題) | 言い換え・まとめ方 |
|---|---|---|
| 入口「この建物で学ぶこと」 | Title / Contents / Applications of Image Transforms | 学ぶこと 3 つに絞った。応用 (圧縮・復元・認識) はセリフで一言だけ |
| 変換で相関を減らす | Effect of Signal Transforms、Example of Scatter Plot、Example of Transform | 散布図を模式図で描き直し (点は乱数の作り物、写真の画素ではない)。数値は、元のスライドの 0.846 → 0.010 ではなく、MsipText の「自然画像では相関係数 ρ は 0.95 程度」(chapter06.tex 618) に合わせて「0.95 → ほぼ 0」に (点の作り方の相関も約 0.95)。H2 の式を 1 つ |
| 画像は基底画像の重ね合わせ | Expansion with Basis Images、Example of Expansion with Basis Images、Separable Transform、Expansion with Separable Basis、Basis Images | 2×2 の例 X = (0 2; 4 6)、係数 6・−2・−4・0 を図で。基底画像は白 = +1/2、黒 = −1/2。「テンソル積 (外積)」の一言だけ残した |
| ブロック DCT: 大きな係数は左上に | Discrete Cosine Transform (DCT)、Block DCT of Images、Transform Coding | 係数の大きさを 8×8 の格子の濃さで模式的に (実際の係数ではない)。5%・PSNR 27.33 dB はそのまま |

## 省いた所
- MATLAB に依存した内容 (blockproc・dct2・idct2・dctmtx、Sample Codes)。先生の指示 (2026-12-23)
- 標本共分散行列・相関係数行列の式、基底ベクトルの 1 次元の例 (Expansion with Basis Vectors、Role of Transforms、Basis Vectors)
- DCT の定義式、KLT との関係、符号化利得 (Coding Gain)、変換符号化のブロック図、演習

## クイズ
- 問: 8×8 のブロック DCT で、大きな係数が集まるのはブロックのどこ？ 選択肢「右下の高い周波数|ブロックの中央|左上の直流の近く」、答え 3 (今の台本と同じ)
- 手がかりは「ブロック DCT: 大きな係数は左上に」のスライド (格子の図と下のまとめ)
- 不正解 1 (右下): 係数の大きさの棒グラフ (模式) で高い周波数は小さい。不正解 2 (中央): 8×8 の格子で左上・中央・右下の周波数を示す

## MsipText に合わせた直し (2026-12-24)
- 「外積」→「テンソル積（外積）」(chapter06.tex 257・322 付近、基底画像は基底ベクトルのテンソル積)
- 第 1 枚の相関のラベルを 0.85 → 0.95、0.01 → ほぼ 0 に。乱数の点 (幅 ±0.42 と ±0.07 の一様乱数) の相関は計算上 約 0.95 で、以前のラベル 0.85 と合っていなかった
