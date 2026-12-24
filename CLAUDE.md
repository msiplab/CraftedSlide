# CraftedSlide 引継ぎ資料（開発者・Claude 向け）

利用者向けは [README.md](README.md)。姉妹は `../AnimatedSlide`（台本の書き方の元）、共通の部品は `../SlideCore`（`+slc`）。

## 目的と決まり（先生の決定、2026-12-20）

- PDF と台本から **Minecraft Education** のワールド（`.mcworld`）を作る。1 スライド = 1 部屋、NPC が字幕と声でセリフ、クイズの答えで行き先の部屋が変わる（正解の先が最終問題、間違いは別のルート）。
- **Education 版にした理由**: Java 版は受講者が一人ずつ買って規約に同意する。Education は大学の Microsoft 365 で受講者が使える（新潟大学は**学生だけ**。教員は使えない）。
- 合わせる版: Education **26.34**（元の統合版 **26.30**）。パックの `min_engine_version` は `[1, 26, 30]`、`level.dat` の `MinimumCompatibleClientVersion` は `[1, 26, 0, 0, 0]`。
- 確かめ: Claude は **統合版の公式サーバー（Bedrock Dedicated Server 1.26.30.5）** で中身（ブロック・NPC・ボタンの行き先）を確かめる。見た目・会話の画面・声は人が開かないと分からない（先生が統合版を別の端末で、または研究室の学生が Education で）。
- リポジトリは非公開（msiplab/CraftedSlide）。コミットは先生の「commit push」のときだけ。

## 作り（0.3.0）

```
crsSetup.m              … パス (SlideCore を探す: ./SlideCore → ../SlideCore → SLIDECORE_ROOT)
+crs/defaultConfig      … slc.defaultConfig + 部屋・タイル・NPC の項目
+crs/readScript         … @quiz/@branch/@goto/@say/@at/@hint を抜き、残りを slc.readScript に
+crs/parseDirective     … asl.parseDirective の写し (後で SlideCore に移して共通に)
+crs/routes             … 部屋ごとの行き先 (next・correct・wrong。0 = 終わり)
+crs/exportWorld        … 書き出しの本体 (下)
+crs/nbt                … level.dat (little-endian NBT) の読み書き。読んで書くと同じバイト列 (テスト)
+crs/Bds                … 公式サーバーを動かしてコマンドで確かめる (Linux。stdin を mkfifo、run.log を読む)
+crs/World              … プレビューの本体: 書き出したワールドを読み、関数を tick ごとに真似て動かし (命令の小さな解釈器)、問題・部屋・行き先を出す
+crs/Render             … World を描く (3D の面・向く壁の正面・上から見た図・会話の画面)
+crs/preview            … World + Render で絵と index.html を書く。Show=true で previewWindow
CraftedSlideApp.m       … アプリの窓 (AnimatedSlide に合わせた作り: 上の帯・3 つのカード・手順の帯・スライドの一覧・［スライド］［設定］のタブ・左下のボタンと記録。色は slc.uiTheme)。設定の項目は Spec の表 (名前・置き場所 (card か設定のタブ)・見出し・種類・引数・説明) から作る。**設定を足すときは crs.defaultConfig・Spec・resources/i18n_en.csv・マニュアルの付録の表を同じコミットで** (テスト appSettings が、画面に無い設定と訳の無い文を見つける)。最後の設定は prefdir/CraftedSlide/last.json (テストは Remember=false)
+crs/make               … アプリの［書き出す］の本体: exportWorld + (cfg.html なら) exportHtml。cfg.outDir が空なら台本の隣の <名前>_out
+crs/normConfig         … 設定の形をそろえる (project.json・画面から)
+crs/tr                 … アプリの画面の文の訳 (resources/i18n_en.csv → slc.tr)。ワールドの中の言葉は crs.ui
tools/buildApp          … MATLAB Compiler で単独アプリ (dist/app-<arch>/。AnimatedSlide と同じ作り)。入口は tools/crsAppMain (--make project.json で窓なし)。Linux で組み立てて動いた (run_CraftedSlide.sh <MATLAB の場所> で Runtime の代わりに MATLAB を使える)。データは crs.root が slc.deployedRoot で探す
+crs/exportHtml         … ブラウザ版: World で動かしたワールド (ブロック・NPC・会話・関数・声) を 1 つの HTML に (resources/html/player.html に差し込む。WebGL2 を自前で、外のファイル無し)。HTML の中の小さな命令の解釈器は dialogue・playsound・title・tellraw・tp・setblock・fill・function だけ。会話のボタンに新しい命令を使うときは player.html の run() にも足す
+crs/previewWindow      … 中を歩く窓 (WASD・T で話す・ボタンで World.exec)。様子は f.UserData とベースの crsPreview
+crs/Link              … MATLAB との連携: WebSocket のサーバー (tcpserver、MATLAB だけ。SHA-1 も自前)。/connect でゲームがつなぐ
resources/mippy/mippy_blocky.{png,geo.json,animation.json} … ミッピーのブロックの体 (npcModel="mippy"、既定)。tools/makeMippyBlocky で AnimatedSlide の characters/msip の顔の部品から作る。形は右手系 (Blockbench と同じ、前 = -z、見て左 = +x) で組み、.geo.json に書くとき x を反転 (原点 x → -(x+幅)、軸 x → -x、回転 → [-x -y z])
resources/mippy/mippy.png … ミッピーの絵の板 (npcModel="mippyFlat") の絵 (256×256 RGBA。tools/makeMippyTexture で作る)
+crs/entityQuads.m … .geo.json の形を、絵を貼った四角の並び (南向き、ブロック単位) にする。World.NpcSkins の quads → 下見 (crs.Render) とブラウザ版が同じ形を描く
tools/makeManualCover  … マニュアルの表紙の絵 (マニュアル用のスライドを正門の地点に置いてプレビューで描く)
+crs/ui                … ワールドの中の言葉 (ボタン・title・ヒント) の日本語・英語 (cfg.language)
+crs/linkDemo          … 連携の見本: チャットの !image・!filter・!noise で画像を処理して壁にコンクリートで描く
tests/MockGame         … テスト用のゲームの役 (tcpclient の WebSocket クライアント)
+crs/+geo/makeMap       … 本物の地図 (Mapping Toolbox): OSM の建物・道・水 + 国土地理院 DEM → 地面の高さ・地表の種類・建物の高さ・名前の付いた場所
+crs/+geo/loadMap       … 地図の作り方 cfg.mapSource で分ける入口: "geo" → makeMap、"generated" → genMap (cfg.mapSeed)、"file" → readMap (cfg.mapFile)。どれも同じ形の M (proj は geo だけ。ほかは空なので @at lat/lon はエラー、@at x= z= はどれでも)
+crs/+geo/genMap        … 架空のキャンパス (碁盤の目の道・区画に建物 1〜2・池・中央広場・正門・図書館・N号館、ゆるい丘)。ツールボックスもネットも要らない
+crs/+geo/readMap       … 手で塗った PNG (1 画素 = 1 ブロック、色は mapPalette の 6 色の近いもの、建物はつながった所ごと) + 同名 CSV (name,x,z,kind,floors)。地面は平ら
+crs/+geo/remapPlaces   … 台本の @at place= のうち地図に無い名前を割り当てる (cfg.mapRemap、exportWorld が buildMap の前に呼ぶ): 最初 → 門、最後 → 広場、room= → 建物 (真ん中のまわりを門の側から一回り)、ほか → 直前の建物の近く。name= が無ければ元の名前を付ける。お知らせは info.msgs
+crs/helpText          … マニュアル (tex) → ヘルプ用の Markdown。tools/makeHelpText で resources/help-ja.md に書く (マニュアルを直したら回す。テスト helpAssist が古いと落ちる)。アプリの［？ 聞く］= slc.helpWindow (Ollama・ChatGPT・Claude・Gemini・検索だけ)。設定 localOnly・ollamaUrl は［AI (ヘルプ)］のタブ
+crs/+geo/writeMapImage … M を PNG + CSV に書く (readMap の下書き。アプリの［地図を絵に書き出す…］)
+crs/+geo/buildMap      … 地図の上に地点 (広場・板・NPC・柵) を置き、地形の fill を作る (ticking area はチャンクにそろえた z の帯)
+crs/+geo/cacheDir      … 地図のデータの置き場所 (Windows は %LOCALAPPDATA%\craftedslide\geo、他は ~/.cache/craftedslide/geo)
resources/template/level.dat … 公式サーバー 1.26.30.5 が作った level.dat (名前・出現地点・ゲームモードなどを書き換えて使う)
samples/demo/makeDemo   … 見本 (4:3 の 4 枚・クイズ 2 問・分岐)
samples/mapdemo/makeMapDemo … 地図の見本 (五十嵐キャンパスの正門 → 工学部 A棟の MSIPLab。480×160・地点 5 つ・@at と @hint・建物の中の部屋)
samples/atip03/        … 第 3 回の試作。2026-12-23 先生の決定で不要・git の管理から外した (.gitignore。手元に残す)
samples/atipquiz … 第 3 回のクイズ集。先生の決定 (2026-12-23) で git の管理から外した (手元のフォルダは .gitignore)。MSIP Quest のクイズは MSIP Quest のスライドにある
samples/msipquest/makeMsipQuest … 特別な教材「MSIP Quest」: 画像処理特論の第 1〜13 回を 1 つの地図に (日本語、93 地点)。正門 → 13 の建物 (入口「この建物で学ぶこと」・要点 3 枚・クイズ 1 問・不正解の解説 2 枚、@theme) → 工学部 A棟の前の金の博士の帽子 (@trophy)。スライドは作り直し (lectures/lNN.tex・lNN-wrong.tex、questslides.sty、基調は緑 008855・図はロゴの三色、MATLAB 依存なし、図は TikZ)。makeMsipQuestSlides → 93 ページの PDF (ページ = スライドの番号。PDF も git)、makeMsipQuestScript → lectures/lNN-script.md から台本 msipquest-ja.md にセリフ・@quiz・@branch・@correct。先生の確認用は lectures/lNN-notes.md。msipquest_dict.csv (値 → あたい)
samples/msipquest/guide … MSIP Quest の受講案内のパンフレット (msipquest-pamphlet-ja.tex、A4 両面。latexmk で組む。PDF は Drive で配り git に置かない)。図は makeQuestFigures (答えと答えごとの行き先は書かない)
samples/labtour/makeLabTour … 研究室紹介「MSIP Lab ツアー」(研究室を選ぶ学部生向け。ホームページの内容から。9 つの建物 + ゴール、56 枚)。スライドは stops/sNN.tex と makeLabTourSlides (tourslides.sty)、台本 labtour-ja.md は手で直す (MSIP Quest のような差し込みの道具は無い)、確かめてほしいことは labtour-notes.md。MapSource="generated" で生成の地図に (本物の名前は cfg.mapRemap = crs.geo.remapPlaces で地図の場所に割り当てる、看板は元の名前)
tests/tCrs.m            … 12 件 (台本と行き先・level.dat・書き出したファイル・サーバーで開いて確かめる・プレビュー・プレビューが分かった間違いを見つける・地図・地図で行けない所・地図をサーバーで・連携の握手・連携をゲームの役と・建物の続きの部屋と英語)
```

`exportWorld` が作るワールド:
- `db/`（地形）は持たない。**部屋はワールドを初めて開いたときに作る**: `functions/tick.json` → `crs/tick` が `crs/init`（スコアボード・`tickingarea add`）→ 40 tick 待つ → `crs/build`（`fill … hollow`・スライドの `setblock`・`summon npc`・`tag`・`dialogue change`・`setworldspawn`・`tp @a` で 1 枚目の部屋へ。開いた直後は部屋が無く、統合版が地面に降ろすため）。読めないブロックが 1 つでもあると、関数はまるごと読み込まれない（確かめ用のワールドでは 1 つずつ別の関数にした）。**ticking area を足した直後はまだ読み込まれていないので、同じ tick で置くと「Cannot place block outside of the world」になる**（だから 2 段に分けた）。
- スライド: ページの縦横比から縦のブロック数 (`rows = round(cols·h/w)`)、`slc.pdfToImages` をその大きさ (`cols·px × rows·px`) で呼び、`px` 四方のタイルごとに独自のブロック `crs:sK_R_C`（`minecraft:geometry.full_block`・`minecraft:material_instances` の `*`、光 15、壊せない）と絵。部屋の北の壁 (z = z0) に置く。**geometry は必須**: 無いと統合版のクライアント（1.26.71 相当）は format の版にかかわらずブロックを捨てて「?」（不明なブロック）にする。公式サーバー 1.26.30.5 は format 1.26.30 のときしかエラーにしないので、サーバーの確かめでは気づけなかった（2026-12-21、`tools/makeBlockProbe.m` の確かめ用のワールドで先生が確かめた）。絵の左右の向きは正しい（確かめ用のワールドの番号で確かめた）。
- 声: `slc.parseMarkers` → `slc.ttsText`（辞書）→ `slc.synthesize` → wav → ffmpeg で `.ogg`（44.1 kHz モノラル）。`sound_definitions.json` の `crs.sK`、会話を開いたときと［もう一度聞く］で `/playsound`。
- 会話: `dialogue/crs.diag.json` の場面 `crs_sK`（セリフ + ［次へ］か［問題へ］）と `crs_qK`（選択肢のボタン → `/title` と `/tp @initiator … facing <スライドの真ん中>`）。ボタンは 6 個まで。
- JSON のキーに `:`・`*` は構造体のフィールド名にできないので、`mc_block` などで作って `writeJson` が置き換える。
- `level.dat`: LevelName・Spawn・GameType 2（アドベンチャー）・Generator 2（平ら）・Difficulty 0・`educationFeaturesEnabled`・`texturePacksRequired`。

## 公式サーバーの注意（この PC: temsip0a、Ubuntu 22.04 の実機）

- 置き場所 `~/.local/share/craftedslide/bds/1.26.30.5`（`CRS_BDS_DIR`）。RCON は無い。待ち受けを 127.0.0.1 に絞れないので **allow-list=true で空**（誰も入れない）。
- コマンドの書き方は新しい形（`fill … stone_bricks hollow`、データ値なし）。人がいないと場所が読み込まれない（ticking area）。`summon npc` はこのサーバーでも通る。
- 返事は run.log の 1 行（`Successfully found the block…` / `The block at … is …`）。`crs.Bds.found` が成功の返事かを見る。

## プレビュー（0.2.0、2026-12-21）

- 書き出しは MATLAB 無しで遊べる `.mcworld` のまま。プレビューは**読むだけ**（ワールドを変えない）。先生の方針: 単独のワールド生成を担保した上で、MATLAB との連携にも広げる。
- `crs.World` が真似るのは CraftedSlide が書く命令だけ（scoreboard・execute if/unless score・function・tickingarea add・fill・setblock・summon npc・tag・dialogue・setworldspawn・tp・title・playsound）。知らない命令は「情報」で飛ばす。統合版の命令の一覧 (`World.Commands`) に無い命令・定義の無い独自のブロックがあると、本物と同じく関数をまるごと読まない扱い。
- 分かった決まりは `World` に足していく（geometry が無い→「?」、format 1.26.30 以上で geometry が無い→サーバーが捨てる→関数が動かない、ticking area は次の tick から、fill は 32768 まで、ticking area は 100 チャンク・10 個まで）。**新しく分かった決まりは、ここに足して `previewFindsKnownMistakes` にも足す。**
- 座標: tp・summon の整数の x・z は +0.5（ブロックの真ん中）。描くときは MATLAB の (X, Y, Z) = (x, -z, y)（右手系のまま）。面の絵は外から見て上が上・左右そのまま（南の面だけ統合版で確かめた）。
- 標準のブロックの絵は Minecraft の絵を使わず、色と簡単な模様（`World.vanillaTexture`）。
- 見つけたこと: 着いたとき向く所 (facing) の x がスライドの真ん中より 0.5 左（`look` の x を整数で書くので +0.5 され、スライドの真ん中は x0+7.0）。人の立つ x も 0.5 右。見た目はわずかに斜め。直すなら exportWorld で小数を書く（統合版での確かめが要る）。

## 地図のワールド（0.3.0、2026-12-21）

- `cfg.layout = "map"`。先生の決定: 本物の場所・間違えたら遠回りの道を教える・歩きが中心（跳ぶ・泳ぐ難所は無し）。
- 地図: `projcrs(6676)`（平面直角 VIII 系）。OSM は `api.openstreetmap.org/api/0.6/map?bbox=` を **`Accept: application/xml` の見出し付き**で（無いと JSON が返る）。Overpass は 502 が多かった。標高は `dem5a_png/15`、無ければ `dem10b_png/14`（`h = (R·65536+G·256+B)·0.01`、2^23 は無し）。取ったものは `cacheDir` に（無いタイルは `.none`）。テストは作り物の地図 (`MapData`、`synthMap`) でネットを使わない。
- 地点: 13×13 の広場（平らにし、まわり 5 ブロックを 1 段ずつの坂に）、北の端に板、NPC、出現地点。行き先になる地点（1 番目以外）は oak_fence で囲み、ボタンで `crs/open_k` が柵を消す。ヒントは `tellraw`（名前・8 方位・距離・座標 + `@hint`）、NPC の会話はヒントの場面 `crs_hK_T` に替わる。gamerule showcoordinates true・falldamage false。
- 地形は数千の fill になるので、関数 `crs/t1..tN`（400 行ずつ）を 1 tick に 1 つ。ticking area は 100 チャンク・10 個までなので、x の幅に合わせた z の帯（9 個を超えたらエラー）。
- **統合版には `dirt_path` が無い（`grass_path`）**。公式サーバーで「Function crs/t6 failed to load」になって分かった。`World.WrongBlocks` で見つけ、`World.KnownBlocks` に無い標準のブロックは注意を出す。
- プレビューの歩く確かめ (`World.walk`): 足と頭が空いていて下が固い（柵は不可）か水の所に立てる。1 段の上りは可、落ちるのは何段でも可、柵・barrier は通れない。ボタンごとに柵を開けた後、今の地点から行き先まで歩けるかを見る（行けない→エラー、柵を開けなくても行ける→注意）。
- 地図は長方形にできる (`cfg.mapSize = [東西 南北]`)。正門 (OSM では門の点「新大中門」、バス停の名前は「新大正門」) から A棟までは東西に約 780 m。places には面 (建物など、bid 付き) と点 (門・バス停、readgeotable の points) が入る。
- 建物の中の部屋 (`@at ... room="MSIPLab" side=east`、先生の決定 2026-12-21): 地点を建物の side の面の外に置き、広場に門柱と入口の NPC (tag `crs_doorK`、場面 `crs_dK`、地点の NPC の後に summon)。部屋は部屋のワールドと同じ作りで地図の下 (`lo - Hr - 6`) に。部屋から次の地点へのボタンは、入口の外へ tp してからヒント。`World` は `crs_door` の NPC を地点にせず `Rooms(k).door` に (`NpcRoom` で NPC → 地点)、歩く確かめの行き先は入口の NPC、出発はボタンを押した後に人のいる所。
- 建物の続き (`@at room=…`、place・lat・lon なし。2026-12-22 に作り替え、先生の「いちいち部屋を移動するのが煩わしい」から): 同じ room= のスライドは 1 つの部屋 (広間) の北の壁に左から並べ (板の間隔 `cols+4`、人は板の左前 `[bx1-2, y0+1, z0+3]`)、違う room= は東へ並べた隣の部屋で、東の壁の南寄りの入口 (幅 2・高さ 3) でつなぐ。建物の中の［次へ］は tp せず、`title actionbar` で向きを出し、`scoreboard players set goto crs K` (ゲームでは何もしない印) を置く。`World.analyzeMap` はこの印で行き先を知り、板の正面まで歩けるかを確かめる。建物の並びが地図の下で重なれば下の段 (`Hr+8` ずつ、y < -60 はエラー)。`boardPose` は板がいくつかあれば NPC にいちばん近い板 (bwlabeln) だけ。柵・入口・ヒントの場面は無い。外へ出るボタンは base の入口の外へ。外から続きへの行き先は `intoBuilding` が base に直して注意。NPC に tag `crs_inK` (K = base)、`World` は `Rooms.base`。
- 言葉 (`cfg.language`): `crs.ui(key, lang)`。辞書 (`dictFile`) は `lang` の行だけ (`slc.applyDict` は言葉で分けない)。英語は npcName が既定なら Mippy、地図の出典も英語に。`World` のクリアの判定は「クリア」か `random.levelup` の音。
- ページの選び方 (`cfg.pages`): `slc.pdfToImages` で全ページを絵にしてから `imgs(pages)`。回り道で同じスライドを使い直せる。
- AtipSlides の試作 (先生の決定 2026-12-21): 全 14 回・地図と部屋の組み合わせ・日本語と英語・クイズは Claude がスライドから作る。まず 03 回を見せる。研究室は「MSIPLab」と呼ぶ (A516 ではなく)。PDF は `../../Overleaf/AtipSlides` (ATIPSLIDES_ROOT)。
- `unique([])` は 0×1 (列) を返すので、`for t = unique(...)` が空のまま 1 回まわる。行にしてから回す。
- 出典: 「地図データ © OpenStreetMap contributors (ODbL)」「標高: 国土地理院 標高タイル」を 1 番目の NPC の会話とでき上がりの tellraw に入れる。

## MATLAB との連携（試作、2026-12-21）

- 先生の決定: 単独で遊べるワールド (簡易版) は保ち、MATLAB とつないだ完全版を足す。ワールドは 1 つ、完全版は MATLAB 側の `crs.Link` と実験室 (これから)。
- `crs.Link`: `tcpserver` (この PC の R2026b では使えた。JVM は無い) で WebSocket を自前 (握手・フレーム・SHA-1)。**受け取りはコールバックにしない**: tcpserver のコールバックの中では、pause しても新しいバイトが届かず、命令の返事を待てずに固まる (1 度 30 分止まった)。読むのは `poll` (waitConnected・cmd・flush・run の中)、出来事は `Queue` にためて `run` の中で `on` の関数を呼ぶ。
- 統合版の作法: 命令は `commandRequest` (body.commandLine・origin.type=player)、返事は `commandResponse` (header.requestId)。出来事は `subscribe` → `event` (header.eventName)。返事待ちは 100 まで (MaxPending=50)。人の位置は `querytarget @s` の details (JSON、y は目の高さ +1.62)。
- 未確認: Education 26.34 で `/connect` が使えるか、暗号化 (`enableencryption`、ECDH P-384 + AES-CFB8) が要るか。要るなら自前で書くのは重い。Windows で確かめる。
- テストは `tests/MockGame` (同じ MATLAB の中なので、Link が待つ間は `PollHook` で MockGame も読ませる)。

## 答えごとの行き先と飾りの絵 (2026-12-22、先生の頼み)

- `@branch on=q1 c1=slide:N c2=… c3=…`: 選択肢ごとの行き先 (`R(k).dest`)。答えたときの title は、どのクイズも「「…」を選んだ」(`crs.ui("chose")`、先生の決定。行き先が stay なら「ざんねん」、end なら「正解」、`answerTitle`)。地図の出典は最初の話から別の画面 `crs_src` (［地図の出典］のボタン) へ (枠の下で切れたため)。正解・不正解は行き先のセリフで伝える。間違いの行き先から `@goto` で問題の所へ戻す (建物の続きへは `intoBuilding` が入口に直す。注意が出るのは想定どおり)。`correct`・`wrong` は `dest` から作り直して残す (古い台本・テストのため)。
- `@art <名前>`: `cfg.artDir` (既定 `resources/msiplab-featured`、MSIP Lab のアイキャッチ 40 枚、MIT、作者は先生) の `<名前>.png` か `<名前>_featured.png` を 9×4 ブロック (`crs:a<k>_<r>_<c>`、光る) に。外の地点は板の上 (`[x-4, g+rows+6, bz]`、右 = +x)、建物の入口は門の上 (y g+6〜g+9)、建物の続き・部屋のワールドは南の壁 (右 = -x、北を向いて読む)。`World.boardPose` は `crs:a`・`crs:t`・`crs:q` を板と数えない。床は未実装 (上の面の絵の向きが分からないため)。
- `@theme <名前>`: 部屋の壁・床・明かり (`crs.themes`、16 種。ブロックは公式サーバーで確かめ、`World.KnownBlocks` と `vanillaTexture` にも足す)。地図は建物ごと (建物のどのスライドでも)。
- `@trophy`: 金の博士の帽子 (地図の外の地点だけ)。板の上に浮かべ (`buildMap` の `trophyAt`、胴の下 = g+rows+4)、胴の南の面に `resources/logomsiplab.png` を 5×3 (`crs:t<k>_<r>_<c>`)。板の上の `@art` は出さない。
- `@qr <名前> url=… label=…`: `resources/qr/<名前>.png` (tools/makeQr、qrencode。Windows には無いので PNG を git に) を飾りの絵の場所 (`nodes(k).slot`) の真ん中に 4×4 (`crs:q…`)。会話に url のボタン (`/tellraw` で url。player.html の `linkOf` が新しいタブで開く)。帽子の地点はボタンだけ。
- `@correct "正解です！…"` (2026-12-23): `R(k).correctText`。地図では建物の入口の人の会話 (crs_d) の頭に付け、声は `crs.c<k>`。部屋のワールドではセリフの前に。
- 行き先の光の柱 (2026-12-23): 柵のある地点 (`nodes(k).beam`) の広場の真ん中の床の下にビーコン + 鉄 3×3。`crs/beam_<k>` で床を水色のガラスに (光る)、`crs/beam_off` で石 (polished_andesite) に。答えのボタンで beam_k、着いた地点の会話の on_open で beam_off。入口の外へ出すときの tp は行き先を向く。
- 名前の板 (2026-12-23): `nodes(k).plate` (外の地点は板の枠の上の段 横 cols+2、入口は門の上の横木 横 5)。`crs:n<k>_<c>`、青の地に白い字 (nameImage)。World の板の判定から外す。
- 選択肢の長さ: 全角を含むなら幅 16 (全角 8 文字)、英数字だけなら 20 を越えると `routes` が注意 (統合版のボタンからはみ出す。先生の確かめ 2026-12-22)。
- exportWorld の `lang` (言葉) を .lang の行に使い回していて、辞書を言葉で選ぶ所 (`D_.lang == lang`) が効いていなかったのを直した (`names_`)。

## これから

MATLAB との連携（Education の `/connect` で MATLAB の WebSocket につなぎ、ゲームの出来事を受け取り命令を送る。`crs.World` と同じ `exec` の口にして、同じスクリプトでプレビューと本物を動かす）、部屋に入ったら会話を自動で開く、アプリの画面（AnimatedSlide のように uifigure）、SlideCore への `parseDirective` の移し替え。

表紙の絵 (`figures/cover-view.png`) は `tools/makeManualCover` で作る (マニュアル用に作ったスライド。講義のスライドは使わない、先生の希望)。## ミッピー (話すキャラクター、2026-12-21)

- 2026-12-22: Windows の画面でミッピー・名札・会話の顔を確かめた。先生の頼みで、ミッピーは最初・問題・最後のスライドだけ (`exportWorld` の `ents`・`names`)、ほかは標準の NPC「ガイド」(`crs.ui("guide")`)。入口の人も標準の NPC。

- 先生の決定 (2026-12-22): ミッピーは Minecraft のキャラクターのようなブロックの体に (からだ = ロゴの立方体、顔 = M・S・I・P、角は外へ開く、杖の先は人差し指の手)。npcModel="mippy" は振る舞いに minecraft:behavior.look_at_player、RP に animations (look_at_target・idle・wave)、会話の on_open に playanimation … wave。前の板は "mippyFlat"。
- 先生の決定: AnimatedSlide のミッピーの姿 (人の形のスキンではない)。`cfg.npcModel="mippy"` (既定) で独自のエンティティ `crs:mippy` (BP `entities/crs_mippy.json`: minecraft:npc・collision・pushable なし・damage_sensor・nameable・persistent。RP `entity/crs_mippy.entity.json`・`models/entity/crs_mippy.geo.json` (厚さ 1 の板、north に絵・south に左右反転、高さ 28/16)・`textures/entity/crs_mippy.png`、material `entity_alphatest`、`controller.render.default`)。入口の人は標準の npc のまま (区別)。
- 選び方の selector は `@e[tag=crs_npcK]` (type を書かない)。tag を付けるときだけ `@e[type=crs:mippy,x=…,r=1]`。
- **公式サーバーで分かった決まり** (World と previewFindsKnownMistakes に入れた): `summon <種類> <x y z> <出来事> <名札>` は 1.26.30 では読めない (「Unexpected minecraft:entity_spawned」で関数がまるごと動かない)。`summon <種類> <x y z> 0 0 minecraft:entity_spawned "名前"` と向きを入れる。`minecraft:damage_sensor` の `deals_damage` は文字 ("no")。真偽値は `[Json] … unknown child schema option type` のエラー。
- 未確認: Education・統合版の画面での見え方 (板の向き・会話の画面の顔 portrait_offsets)。Windows で確かめてもらう。
- 外の地点のミッピーは板の左前 `[x-5, g+1, z-2]` (前は x-3・z で人の正面を塞いだ)。プレビューの `boardPose` は板の厚みの無い向きで正面を決め、歩く確かめの行き先は板の正面 (NPC の 2 ブロック以内だと柵の外でも着いた扱いになった)。

## 小さな直し (2026-12-21、Windows の報告から)

- ピースフル + `effect @a saturation 1000000 255 true` (空腹)。最初の会話に操作の説明 (`crs.ui("controls")`)。
- `crs.linkDemo`: 横 24 ブロック、`!stop` で描いた絵を消す (`Keep=true` で残す)。`Link.drawImage` は描いた箱を返す。
- 連携の準備 (統合版 1.26.71 で確かめた): 「暗号化された WebSocket を必須にする」をオフ (既定オン、オンだと握手の直後に閉じる。要求に `Sec-WebSocket-Protocol: com.microsoft.minecraft.wsencrypt`)、ループバック (`CheckNetIsolation LoopbackExempt -a -n="Microsoft.MinecraftUWP_8wekyb3d8bbwe"`)、Instrument Control Toolbox (tcpserver。Windows の R2026b は JVM も無い)。
- プレビューの窓: title は景色の下の端、地図は 1 ブロック・Shift で 4 倍、番号で飛んだら前のヒントを出さない。

マニュアルは `docs/manual/craftedslide-manual.tex`（LuaLaTeX、`latexmk`）。機能を変えたら同じコミットでマニュアルも直す。PDF は git に入れず、MATLAB Drive の `craftedslide-review/` に置く。
