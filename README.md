# CraftedSlide

<p align="center"><img src="resources/msiplab-featured/crs_featured_logo.png" alt="CraftedSlide: スライドから、歩いて学べるワールドへ" width="720"></p>

バージョン 0.3.0 (2026-12-21)（開発中）

PDF のスライドと台本から、**Minecraft Education** のワールドを作る MATLAB のアプリです。

- 1 枚のスライドが 1 つの部屋（または地図の上の 1 つの場所）になり、壁にスライドが掲げられます。
- キャラクター「ミッピー」とガイドが、セリフを字幕と声で伝えます。
- クイズの答えで、行き先が変わります（正解なら次の部屋、間違えたら説明の部屋など）。
- 同じワールドを、Minecraft なしでブラウザで遊べる 1 つの HTML にもできます。

関連するリポジトリは次のとおりです。

| リポジトリ | 何をするか |
|---|---|
| [AnimatedSlide](https://github.com/msiplab/AnimatedSlide) | スライドにキャラクター・吹き出し・声を重ねて映すライブ発表ビューワー。台本の記法（`# slide N`・`@quiz`・`@branch`・`@goto`・`@say`）は共通 |
| [VoicedSlide](https://github.com/msiplab/VoicedSlide) | スライドとセリフから、ナレーション付きの動画を作る |
| [SlideCore](https://github.com/msiplab/SlideCore) | これらのアプリの共通の部品（台本の読み込み・PDF の画像化・音声合成・ヘルプ） |

CraftedSlide は、AnimatedSlide と VoicedSlide が無くても動きます。

## 説明の場所

| 読むもの | 場所 |
|---|---|
| ユーザーマニュアル | [docs/manual/craftedslide-manual.tex](docs/manual/craftedslide-manual.tex)（LaTeX。`latexmk craftedslide-manual.tex` で PDF に） |
| アプリの中のヘルプ | ［？ 聞く］。マニュアルから作った [resources/help-ja.md](resources/help-ja.md) をもとに答える |

## 入れ方

| 使う人 | 入れるもの | 起動 |
|---|---|---|
| **MATLAB を持っている** | CraftedSlide と SlideCore を、同じ親フォルダに並べて取り出す（下のコマンド） | CraftedSlide のフォルダで `crsSetup` → `CraftedSlideApp` |
| **MATLAB を持っていない** | 単独アプリは公開していません。MATLAB Compiler を持つ人が `tools/buildApp` で作って渡せます（Windows 版は Windows で） | スタート メニューの CraftedSlide |
| **遊ぶだけ** | Minecraft Education（または統合版）か、ブラウザ | `.mcworld` か `.html` をダブルクリック |

```bash
git clone https://github.com/msiplab/CraftedSlide.git
git clone https://github.com/msiplab/SlideCore.git     # 共通の部品。CraftedSlide の隣 (同じ親フォルダ) に置く
```

## 使い方

```matlab
crsSetup                           % CraftedSlide と、隣の SlideCore をパスに
CraftedSlideApp                    % 窓: PDF と台本を選んで［▶ ワールドを書き出す］→ .mcworld とブラウザ版の .html
```

- 設定はすべて窓のタブ（書き出し・ワールド・地図・声とツール・AI (ヘルプ)・画面）にあります。前の設定を覚え、`project.json` にも保存できます。
- 単独アプリは `CraftedSlide.exe --make project.json` で、窓を開かずに書き出せます。

画面を使わない流れは次のとおりです。

```matlab
cfg = crs.defaultConfig();
cfg.pdfFile = "talk.pdf"; cfg.scriptFile = "talk.md"; cfg.title = "講義 第 1 回";
mcworld = crs.exportWorld(cfg, "talk_out");          % Minecraft のワールド
crs.exportHtml(mcworld);                             % ブラウザ版 (1 つの HTML)
P = crs.preview(mcworld, "talk_preview");            % 配る前の下見: 問題の一覧 (P.issues) と index.html
crs.preview(mcworld, Show=true);                     % 中を歩ける窓 (W・S・A・D、T で話す)
```

## できること

マニュアルの章の名前を右の列に書いています。

| 分野 | できること | マニュアル |
|---|---|---|
| 部屋のワールド | スライドを光る独自のブロックで北の壁に並べ（既定は横 8 ブロック）、部屋をつなぐ。部屋はワールドを初めて開いたときに自動で作られる | ワールドを書き出す・ワールドの中 |
| 地図のワールド | 部屋の代わりに地図の上の場所を回る。ヒント・光の柱・名前の板を頼りに歩き、答えに応じて行き先の柵だけが開く（`cfg.layout = "map"`） | 地図のワールド（場所を歩く） |
| 地図の作り方 | 地理データ（OpenStreetMap と国土地理院の標高。Mapping Toolbox）・生成（架空のキャンパス）・手で決める（6 色で塗った PNG と名前の CSV）から選ぶ（`cfg.mapSource`） | 地図の作り方を選ぶ |
| 話すキャラクター | ミッピー（独自のエンティティ `crs:mippy`）が最初・問題・最後のスライドに立ち、ほかはガイド（標準の NPC）。セリフは字幕と音声合成の声 | ワールドの中 |
| クイズと分岐 | 会話のボタンで答える `@quiz`・`@branch`。地図のワールドでは、正解・不正解を次の場所の入口で知らせる | 台本の書き方 |
| 部屋の雰囲気・ゴール | 回ごとの部屋の雰囲気 `@theme`、ゴールの金の博士の帽子 `@trophy`、壁の QR `@qr` | 台本の書き方 |
| ブラウザ版 | 同じワールドを 1 つの HTML に。3D の中を歩き、人と話し、クイズに答えて進む。外のファイルを使わないので、そのまま配れる | ブラウザ版（HTML） |
| プレビュー | 書き出したワールドを MATLAB の中で動かし、景色・会話・ボタンの行き先・統合版で分かった間違いを、Minecraft を開かずに確かめる | プレビュー |
| ヘルプ | ［？ 聞く］で使い方を聞く（PC の中の Ollama・ChatGPT・Claude・Gemini、または検索だけ。AI が無くても全部動く） | アプリで作る |
| MATLAB との連携（試作） | ゲームの `/connect` で MATLAB とつなぎ、チャットの命令で MATLAB が画像を処理して壁に描く（`crs.linkDemo`） | MATLAB との連携（試作） |
| 言語 | ボタン・ヒントの言葉を日本語・英語で（`cfg.language`） | 設定の一覧 |

受講者は、アドベンチャー モード（ブロックを壊せない）で遊びます。

## 台本の記法

台本は AnimatedSlide と同じ Markdown です。

```markdown
# slide 2
問題です。PSNR の単位は、何でしょう。
@quiz id=q1 q="PSNR の単位は？" choices="dB|%|秒" answer=1
@branch on=q1 correct=slide:3 wrong=slide:4

# slide 4
ざんねん。PSNR の単位は dB です。
@goto slide:2
```

- 行き先: `next`（次）・`slide:N`・`end`（終わり = クリア）・`stay`（その場所でもう一度）。
- 地図のワールドでは、`@at place="中央図書館"`（地点を置く建物）と `@hint "正門から西へ。"`（その地点へのヒント）を足します。
- `@at place="工学部　A棟" room="MSIPLab" side=east` で、建物の東の入口から中の部屋に入ります。続くスライドに `@at room="解説の広間"` とだけ書くと、同じ建物の続きになります。
- 選択肢は、ボタンの幅に収まるように短く書きます（目安: 全角 8 字、英数 20 字）。

`@` 行の一覧は、マニュアルの「台本の書き方」にあります。

## 見本

| 見本 | 作り方 | 中身 |
|---|---|---|
| 見本 | `addpath samples/demo; makeDemo` | 4 枚・クイズ 2 問の部屋のワールド |
| 地図見本 | `addpath samples/mapdemo; makeMapDemo` | 新潟大学 五十嵐キャンパスの正門から、工学部 A棟の MSIP Lab まで（Mapping Toolbox とインターネットが要る） |
| MSIP Quest | `addpath samples/msipquest; makeMsipQuest`（英語版は `makeMsipQuest(Language="en")`） | 画像処理の 13 回分を 1 つのワールドに（研究室のメンバーへのプレゼント）。13 の建物を回り、ゴールの部屋に金の博士の帽子。案内のパンフレットは `samples/msipquest/guide` |
| MSIP Lab ツアー | `addpath samples/labtour; makeLabTour` | 研究室を選ぶ学部生向けの研究室紹介。9 つの建物を回り、ゴールで研究室のホームページの QR に着く。`makeLabTour(MapSource="generated")` で架空のキャンパスの上にも作れる |
| 文字の確かめ | `addpath samples/fonttest; makeFontTest` | 統合版の文字で重なるおそれのある字（件・術・衛・務・渡・娘）を、会話・ボタン・字幕・チャットに出す小さいワールド |

## 必要なもの

**ワールドを作る側（教員の PC）**

| もの | 何に使うか | 必要 |
|---|---|---|
| MATLAB（R2026b で確認） | アプリ本体 | 必須（単独アプリでは MATLAB Runtime） |
| [SlideCore](https://github.com/msiplab/SlideCore) | 共通の部品。隣のフォルダ `../SlideCore` に置く | 必須 |
| Poppler（`pdftoppm`・`pdfinfo`） | PDF を画像にする | 必須 |
| ffmpeg | 声を `.ogg` にする | 声を入れるとき |
| 音声合成（Windows の標準の声、または pyopenjtalk など） | セリフの声 | 声を入れるとき |
| Mapping Toolbox とインターネット | 地図の作り方「地理データ」 | 地理データの地図のとき |
| Instrument Control Toolbox | MATLAB との連携 | 連携のとき |
| MATLAB Compiler | 単独アプリを組み立てる | 配る人だけ |

**遊ぶ側（受講者）**

| もの | 説明 |
|---|---|
| Minecraft Education 26.34 以降 | 大学の Microsoft 365 のアカウントで使う。統合版（26.30 以降）でも開ける |
| または、ブラウザ（WebGL2 の使えるもの） | ブラウザ版の HTML で遊ぶとき。Minecraft は要らない |

全部の一覧は、マニュアルの「必要なもの」にあります。

## 構成

| 場所 | 役割 |
|---|---|
| `CraftedSlideApp.m` | アプリ本体 |
| `crsSetup.m` | パスの設定（隣の SlideCore を探す） |
| `+crs/` | 処理の本体（台本の読み込み、ワールドの書き出し、ブラウザ版、プレビュー、MATLAB との連携） |
| `+crs/+geo/` | 地図のワールド（地図の読み込み・生成・名前の割り当て・建物と道） |
| `resources/html/` | ブラウザ版のページ（`player.html`、WebGL2。外部ライブラリなし） |
| `resources/mippy/` | ミッピーの姿（ブロックの体・動き） |
| `resources/msiplab-featured/` | 研究室のホームページのアイキャッチ（壁や床に飾る） |
| `resources/qr/` | 研究室のホームページの QR |
| `resources/template/` | ワールドのひな形（`level.dat`） |
| `resources/help-ja.md` | ［？ 聞く］が使うヘルプの文（`tools/makeHelpText` がマニュアルから作る） |
| `resources/i18n_en.csv` | 画面の英語の訳 |
| `samples/` | 見本（demo・mapdemo・msipquest・labtour） |
| `tools/` | 単独アプリの組み立て（`buildApp`）と、ミッピーの姿・QR・ヘルプの文などを作る道具 |
| `docs/manual/` | ユーザーマニュアルの TeX |
| `tests/` | 自動の確かめ（`runtests("tests")`） |

## 開発者向け: 自動の確かめ

統合版の公式サーバー（Bedrock Dedicated Server 1.26.30.5、Linux）を `~/.local/share/craftedslide/bds/1.26.30.5`（環境変数 `CRS_BDS_DIR`）に置くと、`runtests("tests")` が書き出したワールドをサーバーで開き、部屋・スライド・NPC・会話のボタンの行き先をコマンドで確かめます。サーバーが無いときは、その確かめを飛ばします。

## 開発について

開発には MATLAB Agentic Toolkit と Claude Code を利用しました。

## 公式の配布元

- 公式の配布元は、このリポジトリ（<https://github.com/msiplab/CraftedSlide>）だけです。ほかの場所で配られているものの中身は、作者は保証しません。
- ライセンスが許すのは、ソフトウェアの利用・改変・再配布です。作者や研究室（MSIP Lab, Niigata University）の名前を、改変したものの宣伝や保証に使う許可は含みません。改変して配るときは、改変したものであることが分かるようにしてください。

## 著作権とライセンス

Copyright (c) 2026 Shogo Muramatsu (MSIP Lab, Niigata University)

- コードは MIT License です（[LICENSE](LICENSE)。共通の部品 SlideCore も MIT）。
- **MSIP Lab のロゴ（`resources/logomsiplab.png`）とキャラクター「ミッピー」の意匠（`resources/mippy/` と、そこから作った絵 `docs/manual/figures/mippy-*.png`・`samples/msipquest/guide/figures/mippy-*.png`）、ツアーの挿絵（`samples/labtour/figures/`、研究室のホームページの図）は研究室のもので、MIT の対象外**です。研究室以外での転用はできません。
- Minecraft は Mojang Synergies AB・Microsoft の商標で、CraftedSlide は Mojang・Microsoft の公式のものではありません。書き出したワールドの利用は、Minecraft の利用規約（Minecraft Education の利用条件）に従ってください。
- 地図のワールドの「地理データ」は、© OpenStreetMap contributors（Open Database License）と国土地理院の標高タイルを使います。ワールドを配るときは出典を示してください（ワールドの中にも出ます）。
