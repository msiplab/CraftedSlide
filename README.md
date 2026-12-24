# CraftedSlide

PDF のスライドと台本から、**Minecraft Education** のワールドを作る MATLAB のアプリです（開発中、0.3.0）。1 枚のスライドが 1 つの部屋になり、部屋の壁にスライドが掲げられ、話すキャラクター（NPC）がセリフを字幕と声で伝えます。クイズに答えると、正解なら次の部屋（最後は最終問題）へ、間違えると別のルート（説明の部屋など）へ案内されます。姉妹のアプリ [AnimatedSlide](https://github.com/msiplab/AnimatedSlide) の発表を、仮想空間で歩いて回る形にしたものです。

詳しい使い方は [ユーザーマニュアル](docs/manual/craftedslide-manual.tex)（LaTeX。`latexmk craftedslide-manual.tex` で PDF に）にまとめています。

## できること（0.3.0）

- 台本（Markdown）の書き方は AnimatedSlide と同じ: `# slide N` の下にセリフ、`@quiz`・`@branch`・`@goto`・`@say`
- 書き出すもの: `<題>.mcworld`（Minecraft Education・統合版で開くワールド。ビヘイビアパックとリソースパックを中に含む）
  - スライド: 光る独自のブロックを並べて北の壁に（既定は横 8 ブロック）
  - セリフ: NPC の会話（字幕）と、音声合成の声（`.ogg`）
  - クイズ: NPC の会話のボタン。正解・間違いで行き先の部屋へ移る
  - 部屋は、ワールドを初めて開いたときに自動で作られる
- 受講者はアドベンチャー モード（ブロックを壊せない）で遊ぶ
- 地図のワールド: 部屋の代わりに地図を作り（作り方は 3 つ: 地理データ = OpenStreetMap の道・建物・川と国土地理院の標高を Mapping Toolbox で、生成 = 架空のキャンパス、手で決める = 6 色で塗った PNG と名前の CSV。`cfg.mapSource`）、スライドごとの地点をヒントを頼りに歩いて回る。クイズの答えで行き先（正解なら近道、間違いなら遠回り）が変わり、行き先の地点の柵だけが開く（`cfg.layout = "map"`、見本は `makeMapDemo`）
- 話すキャラクターは AnimatedSlide のミッピー（独自のエンティティ `crs:mippy`）。Minecraft のキャラクターのようなブロックの体（からだはロゴの立方体、顔は M・S・I・P）で、相手を見て、話しかけると杖を振る。最初・問題・最後のスライドに立ち、ほかの解説にはガイド（標準の NPC）。`cfg.npcModel="npc"` でどれも標準の NPC
- 日本語と英語: ボタン・ヒントの言葉を `cfg.language`（`"ja"`/`"en"`）で。`cfg.pages` で PDF のページを選ぶ・使い直す
- 第 3 回の試作 `samples/atip03` とクイズ集 `samples/atipquiz` は 2026-12-23 に管理から外した（MSIP Quest にまとめた）
- 特別な教材「MSIP Quest」: `addpath samples/msipquest; makeMsipQuest`。画像処理特論の第 1〜13 回を 1 つのワールドに（13 の建物をめぐり、回ごとに部屋の雰囲気が変わる。スライドは CraftedSlide 用に整理して作り直した 93 枚。行き先に光の柱と名前の板、正解は入口の人が知らせる。ゴールは MSIP Lab のロゴの入った金の博士の帽子。受講案内のパンフレットは `samples/msipquest/guide`）
- 研究室紹介「MSIP Lab ツアー」: `addpath samples/labtour; makeLabTour`。研究室を選ぶ学部生に、ホームページの内容から研究室を紹介する（9 つの建物で研究の柱・研究室の方針・ソフトウェアと教材、ゴールは工学部 A棟）。`makeLabTour(MapSource="generated")` で生成の地図（架空のキャンパス）の上にも作れる（台本の本物の名前は地図の場所に自動で割り当てる。アプリでも同じ）
- MATLAB との連携（試作）: ゲームの `/connect` で MATLAB (`crs.Link`、MATLAB だけで書いた WebSocket のサーバー) とつなぎ、チャットの命令で MATLAB が画像を処理して壁にブロックで描く（`crs.linkDemo`）。ワールドは MATLAB 無しでも遊べる（簡易版）。統合版 1.26.71 でつながった（Minecraft の設定「暗号化された WebSocket を必須にする」をオフ、Windows はループバックの許可、MATLAB は Instrument Control Toolbox が要る）。Education は未確認
- アプリ: 窓の `CraftedSlideApp` で、PDF と台本を選んで書き出す（設定はすべてタブに。前の設定を覚える・`project.json` に保存）。MATLAB Compiler で単独アプリにもできる（`tools/buildApp`）。［？ 聞く］でマニュアルをもとに使い方の質問に答える（PC の中の Ollama・ChatGPT・Claude・Gemini、または検索だけ。AI は無くても全部動く）
- ブラウザ版: 同じワールドを、Minecraft なしでブラウザで遊べる 1 つの HTML に（`crs.exportHtml`。3D の中を歩き、人と話し、クイズに答えて進む。外のファイルを使わないので、そのまま配れる）
- プレビュー: 書き出したワールドを MATLAB の中で動かし、部屋の景色・会話の画面・ボタンの行き先・統合版で分かった間違い（「?」になるブロックなど）を、Minecraft を開かずに確かめる（`crs.preview`、中を歩ける窓も）

## アプリ

```matlab
crsSetup
CraftedSlideApp                    % 窓: PDF と台本を選んで［▶ ワールドを書き出す］→ .mcworld とブラウザ版の .html
```

設定はすべて窓のタブ（書き出し・ワールド・地図・声とツール・AI (ヘルプ)・画面）にあります。MATLAB を持たない人には、MATLAB Compiler で単独アプリとインストーラーを作れます（`addpath tools; buildApp`。Windows 版は Windows で）。

## 使い方（MATLAB）

```matlab
crsSetup                           % CraftedSlide と、隣の SlideCore をパスに
addpath samples/demo; makeDemo     % 見本 (4 枚・クイズ 2 問) → samples/demo/demo_out/CraftedSlide見本.mcworld
```

地図のワールドの見本（新潟大学 五十嵐キャンパスの正門から、工学部 A棟の MSIPLab まで。東西 480 × 南北 160 ブロック・1 ブロック 2 m。Mapping Toolbox とインターネットが要る。地図のデータは `~/.cache/craftedslide/geo` などに取っておく）:

```matlab
addpath samples/mapdemo; makeMapDemo   % → samples/mapdemo/mapdemo_out/CraftedSlide地図見本.mcworld
```

台本では `@at place="中央図書館"`（地点を置く所）と `@hint "正門から西へ。"`（その地点へのヒント）を足します。`@at place="工学部　A棟" room="MSIPLab" side=east` と書くと、地点は建物の東の入口になり、入口の人と話すと建物の中の部屋 MSIPLab に入ります（研究室をゴールに）。その後のスライドに `@at room="解説の広間"` とだけ書くと、同じ建物の続きになります。同じ room= のスライドは 1 つの広間の壁に並び、違う room= は入口でつながった隣の部屋です（建物の中は歩いて移る）。地図のデータは © OpenStreetMap contributors（ODbL）と国土地理院の標高タイルです。ワールドを配るときは出典を示してください（ワールドの中にも出ます）。

自分の資料では:

```matlab
cfg = crs.defaultConfig();
cfg.pdfFile = "talk.pdf"; cfg.scriptFile = "talk.md"; cfg.title = "講義 第 1 回";
mcworld = crs.exportWorld(cfg, "talk_out");
```

`.mcworld` をダブルクリックすると、Minecraft Education（または統合版）に取り込まれます。配る前の下見は:

```matlab
P = crs.preview(mcworld, "talk_preview");   % 問題の一覧 (P.issues) と talk_preview/index.html
crs.preview(mcworld, Show=true);             % 中を歩ける窓 (W・S・A・D、T で NPC と話す)
crs.exportHtml(mcworld);                     % ブラウザ版 (Minecraft なしで遊べる 1 つの HTML)
```

## 台本の例

```markdown
# slide 2
問題です。PSNR の単位は、何でしょう。
@quiz id=q1 q="PSNR の単位は？" choices="dB|%|秒" answer=1
@branch on=q1 correct=slide:3 wrong=slide:4

# slide 4
ざんねん。PSNR の単位は dB です。
@goto slide:2
```

行き先: `next`（次）・`slide:N`・`end`（終わり = クリア）・`stay`（その部屋でもう一度）。

## 必要なもの

- MATLAB（R2026b で確認）と、共通の部品 [SlideCore](https://github.com/msiplab/SlideCore)（隣のフォルダに clone）
- Poppler（`pdftoppm`）、ffmpeg（声を `.ogg` に）、音声合成（Windows の標準の声、または pyopenjtalk）
- 遊ぶ側: Minecraft Education（26.34 以降。元の統合版は 26.30）

## 開発者向け: 自動の確かめ

統合版の公式サーバー（Bedrock Dedicated Server 1.26.30.5、Linux）を `~/.local/share/craftedslide/bds/1.26.30.5`（環境変数 `CRS_BDS_DIR`）に置くと、`runtests("tests")` が書き出したワールドをサーバーで開き、部屋・スライド・NPC・会話のボタンの行き先をコマンドで確かめます。

## ライセンス

コードは MIT License です（[LICENSE](LICENSE)。共通の部品 SlideCore も MIT）。Minecraft は Mojang・Microsoft の商標で、このアプリは公式のものではありません。書き出したワールドの利用は Minecraft の利用規約に従ってください。
