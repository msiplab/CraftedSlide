function cfg = defaultConfig()
% DEFAULTCONFIG  CraftedSlide の設定の既定値 (SlideCore の共通の項目 + CraftedSlide の項目)
%
%   cfg = crs.defaultConfig()

cfg = slc.defaultConfig();
cfg.converter   = "pdftoppm";     % PDF → 画像は Poppler の pdftoppm (Photoshop を試して待たない。Windows で 2 分ほど待っていた)
cfg.title       = "";             % ワールドの名前 (空なら台本の名前)
cfg.outDir      = "";             % 書き出す先 (crs.make・アプリ。空なら台本の隣の <台本の名前>_out)
cfg.slideCols   = 8;              % スライドの横のブロックの数 (縦は画像の縦横比から)
cfg.tilePixels  = 128;            % ブロック 1 つの絵の画素
cfg.pages       = [];             % 使う PDF のページ (空 = 全部。[1 3 5 5] のように選ぶ・同じページを何度でも。台本のスライド k = pages(k) ページ)
cfg.roomGap     = 20;             % 部屋の間隔 (ブロック)
cfg.roomsPerRow = 5;              % 1 列に並べる部屋の数
cfg.baseY       = 100;            % 部屋の床の高さ
cfg.speech      = true;           % セリフの声を作る (音声合成が使えるとき)
cfg.npcName     = "ミッピー";     % 話すキャラクターの名前 (language が "en" で既定のままなら Mippy)
cfg.npcModel    = "mippy";        % 話すキャラクターの姿: "mippy" (ミッピーのブロックの体) / "mippyFlat" (ミッピーの絵の板) / "npc" (標準の NPC)。ミッピーは独自のエンティティ crs:mippy
cfg.artDir      = "";             % 飾りの絵 (@art) のフォルダ。"" なら resources/msiplab-featured (MSIP Lab のアイキャッチ、MIT)
cfg.language    = "ja";           % ワールドの中の言葉 (ボタン・title・ヒント): "ja" (日本語) / "en" (英語)
cfg.ffmpeg      = "ffmpeg";       % 声を .ogg にする ffmpeg
cfg.layout      = "rooms";        % "rooms" (部屋をボタンで移る) か "map" (本物の地図の上を歩く)
cfg.mapSource   = "geo";          % 地図の作り方: "geo" (地理データ: OpenStreetMap・国土地理院) / "generated" (生成: 架空のキャンパス) / "file" (手で決める: mapFile の絵)
cfg.mapCenter   = [37.8678 138.9393];   % 地図の真ん中の緯度・経度 (既定: 新潟大学 五十嵐キャンパス)
cfg.mapSize     = 200;            % 地図の大きさ (ブロック)。数 1 つなら正方形、[東西 南北] で長方形
cfg.mapScale    = 2;              % 1 ブロックの m
cfg.mapCache    = crs.geo.cacheDir();   % 地図のデータを取っておく所 (地理データのとき)
cfg.mapSeed     = 1;              % 生成の地図の種 (同じなら同じ地図)
cfg.mapRemap    = true;           % 台本の @at place= のうち地図に無い名前を、地図の場所 (門・広場・建物) に割り当てる (crs.geo.remapPlaces)。切ると地図に無い名前はエラー
cfg.mapFile     = "";             % 手で決める地図の絵 (PNG。1 画素 = 1 ブロック、色は crs.geo.mapPalette)。隣に同じ名前の .csv (name,x,z,kind,floors) があれば読む
cfg.ollamaUrl   = "http://localhost:11434";   % ヘルプ (［？ 聞く］) で使う PC の中の LLM (Ollama) の URL
cfg.html        = true;           % 書き出すとき (crs.make・アプリ)、ブラウザ版 (.html、crs.exportHtml) も書く
end
