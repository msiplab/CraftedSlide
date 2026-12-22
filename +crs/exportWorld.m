function [mcworld, info] = exportWorld(cfg, outDir, opts)
% EXPORTWORLD  PDF と台本から、Minecraft Education (統合版) のワールド (.mcworld) を作る
%
%   [mcworld, info] = crs.exportWorld(cfg, outDir)
%   cfg.pdfFile・cfg.scriptFile・cfg.title (crs.defaultConfig の項目)
%
%   1 枚のスライド = 1 つの部屋。部屋の北の壁にスライドの絵 (光る独自のブロックを並べる)、話すキャラクター (NPC) が
%   セリフを言い (字幕 + 声)、ボタンで次の部屋へ。クイズのある部屋は、選んだ答えで行き先が変わる (crs.routes)。
%   ワールドの中身:
%     level.dat (resources/template の写しの名前・出現地点・ゲームモードを変える)・levelname.txt
%     behavior_packs/crs_bp: functions (初めて開いたとき部屋を作る crs/init → 2 秒後 crs/build)・blocks (スライドのタイル)・
%       dialogue (NPC の会話)
%     resource_packs/crs_rp: textures/blocks (タイルの絵)・sounds/crs (セリフの声 .ogg)
%   部屋はワールドを初めて開いたときに作る (ワールドの地形のデータ db/ は持たない)。
%   info: rooms (部屋の位置)・routes・msgs・worldDir

arguments
    cfg struct
    outDir (1, 1) string
    opts.Name (1, 1) string = ""            % 出力の名前 (既定: 題)
    opts.MapData = []                       % 地図 (crs.geo.makeMap の結果) を直接渡す (テスト用。空なら cfg.mapCenter から作る)
end
msgs = strings(0, 1);
if ~isfolder(outDir), mkdir(outDir); end
title = string(cfg.title);
lang = string(getf(cfg, "language", "ja"));             % ワールドの中の言葉 (ボタン・ヒント): "ja" / "en"
L_ = @(key, varargin) crs.ui(key, lang, varargin{:});
if lang ~= "ja" && string(cfg.npcName) == crs.ui("npc", "ja"), cfg.npcName = L_("npc"); end   % 既定の名前は言葉に合わせる
if strlength(title) == 0, [~, title] = fileparts(cfg.scriptFile); end
name = opts.Name; if strlength(name) == 0, name = title; end

% --- スライドの絵: ページの縦横比から縦のブロックの数を決め、その大きさで画像にする ---
pdfs = string(cfg.pdfFile);                              % PDF は 1 つか、いくつか (ページを順につなぐ)
pinfo = pdfinfo(pdfs(1));
ps = pinfo.PageSize(1, :);
cols = cfg.slideCols; rows = max(1, round(cols * ps(4) / ps(3)));
px = cfg.tilePixels;
work = fullfile(outDir, "work");
c2 = cfg; c2.width = cols * px; c2.height = rows * px;
imgs = strings(0, 1);
for i = 1:numel(pdfs)
    sub = "slides"; if i > 1, sub = sprintf("slides%d", i); end
    imgs = [imgs; reshape(string(slc.pdfToImages(pdfs(i), fullfile(work, sub), c2)), [], 1)]; %#ok<AGROW>
end
n = numel(imgs);
pages = getf(cfg, "pages", []);                         % 使うページ (台本のスライド k = PDF の pages(k) ページ。同じページを何度使ってもよい)
if ~isempty(pages)
    if any(pages < 1 | pages > n | pages ~= round(pages)), error("crs:pages", "cfg.pages は 1〜%d のページの番号にしてください", n); end
    imgs = imgs(pages); n = numel(pages);
end

% --- 台本と行き先 ---
[S, T] = crs.readScript(cfg.scriptFile, n, work);
R = crs.routes(T, n);
for k = 1:n, msgs = [msgs; R(k).msgs(:)]; end %#ok<AGROW>

% --- 部屋の位置 (地図のワールドは地点の位置) ---
layout = string(getf(cfg, "layout", "rooms"));
W = cols + 4; D = 11; H = rows + 4;                     % 部屋の内側の大きさ (x・z・y)
rooms = struct("x0", {}, "z0", {}, "y0", {}, "spawn", {}, "npc", {}, "look", {});
G = []; Mp = [];
if layout == "map"
    Mp = opts.MapData;
    if isempty(Mp), Mp = crs.geo.makeMap(cfg.mapCenter, Size=[1 1] .* cfg.mapSize(:)', Scale=cfg.mapScale, Cache=cfg.mapCache); end
    G = crs.geo.buildMap(Mp, R, cols, rows);
    [R, m2] = intoBuilding(R, G); msgs = [msgs; m2];
    if lang == "en"
        Mp.attribution = replace(Mp.attribution, ["地図データ", "標高: 国土地理院 標高タイル", "・"], ["Map data", "Elevation: GSI Japan elevation tiles", ", "]);
    end
    for k = 1:n
        nd = G.nodes(k);
        rooms(k) = struct(x0=NaN, z0=NaN, y0=nd.g, spawn=nd.spawn, npc=nd.npc, look=nd.look);
    end
end
for k = 1:n * (layout ~= "map")
    col = mod(k - 1, cfg.roomsPerRow); row = floor((k - 1) / cfg.roomsPerRow);
    x0 = col * cfg.roomGap; z0 = row * cfg.roomGap; y0 = cfg.baseY;
    rooms(k) = struct(x0=x0, z0=z0, y0=y0, spawn=[x0 + 1 + floor(W / 2), y0 + 1, z0 + D - 1], npc=[x0 + 2, y0 + 1, z0 + 5], ...
        look=[x0 + 2 + ceil(cols / 2), y0 + 2 + floor(rows / 2), z0]);   % 出てくるとき向く所 = スライドの真ん中
end

% --- 書き出し先 ---
wd = fullfile(outDir, "world");
if isfolder(wd), rmdir(wd, "s"); end
bp = fullfile(wd, "behavior_packs", "crs_bp"); rp = fullfile(wd, "resource_packs", "crs_rp");
mk = @(d) mkdir(d);
cellfun(mk, {fullfile(bp, "functions", "crs"), fullfile(bp, "blocks"), fullfile(bp, "dialogue"), ...
    fullfile(rp, "textures", "blocks"), fullfile(rp, "sounds", "crs"), fullfile(rp, "texts")});
id = struct(bp=uuid(), bpm=uuid(), rp=uuid(), rpm=uuid());
ver = [0 1 0]; eng = [1 26 30];
writeJson(fullfile(bp, "manifest.json"), struct(format_version=2, ...
    header=struct(name="CraftedSlide: " + title, description="CraftedSlide " + crs.version(), uuid=id.bp, version=ver, min_engine_version=eng), ...
    modules={{struct(type="data", uuid=id.bpm, version=ver)}}, dependencies={{struct(uuid=id.rp, version=ver)}}));
writeJson(fullfile(rp, "manifest.json"), struct(format_version=2, ...
    header=struct(name="CraftedSlide: " + title, description="CraftedSlide " + crs.version(), uuid=id.rp, version=ver, min_engine_version=eng), ...
    modules={{struct(type="resources", uuid=id.rpm, version=ver)}}));
writeJson(fullfile(wd, "world_behavior_packs.json"), {struct(pack_id=id.bp, version=ver)});
writeJson(fullfile(wd, "world_resource_packs.json"), {struct(pack_id=id.rp, version=ver)});

% --- 話すキャラクターの姿: ミッピー (独自のエンティティ crs:mippy) は最初・問題・最後のスライド、ほかは標準の NPC (ガイド) ---
ents = repmat("npc", 1, n); names = repmat(string(cfg.npcName), 1, n);
model = string(getf(cfg, "npcModel", "mippy"));
if ismember(model, ["mippy", "mippyFlat"])
    main = false(1, n); main(1) = true;
    for k = 1:n, main(k) = main(k) || ~isempty(R(k).quiz) || (R(k).next <= 0 && isempty(R(k).quiz)); end
    ents(main) = "crs:mippy"; names(~main) = L_("guide");
    writeMippy(bp, rp, model);
end
% ブロックの体のミッピーは、会話が開くと杖を振る (会話を開いたときの命令。声の playsound と別に、もう一度聞くのボタンには入れない)
wave = cell(1, n);
for k = find(model == "mippy" & ents == "crs:mippy"), wave{k} = {sprintf("/playanimation @e[tag=crs_npc%d] animation.crs_mippy.wave", k)}; end
ent = "crs:mippy";
nameArg = " " + jsonencode(string(cfg.npcName));          % summon の名札 (引用符つき)

% --- タイル: 独自のブロックと絵 ---
tex = struct();
names_ = strings(0, 1);                                  % 言葉のファイル (.lang) の行
for k = 1:n
    img = imread(imgs(k));
    for r = 1:rows
        for c = 1:cols
            bid = sprintf("s%d_%d_%d", k, r, c); tn = "crs_" + bid;
            imwrite(img((r - 1) * px + (1:px), (c - 1) * px + (1:px), :), fullfile(rp, "textures", "blocks", tn + ".png"));
            tex.(tn) = struct(textures="textures/blocks/" + tn);
            % 形 (geometry) は必須: 無いと統合版 (1.26.71 相当) は format の版にかかわらずブロックを捨て「?」にする
            % (2026-12-21 先生の確かめ。公式サーバー 1.26.30.5 は format 1.26.30 のときだけエラーにする)
            comp = struct(mc_geom="minecraft:geometry.full_block", ...
                mc_material=struct(x_=struct(texture=tn, render_method="opaque")), mc_light=15, mc_destruct=false);
            blk = struct(format_version="1.21.40", mc_block=struct( ...
                description=struct(identifier="crs:" + bid, menu_category=struct(category="none")), components=comp));
            writeJson(fullfile(bp, "blocks", bid + ".json"), blk);
            names_(end+1) = sprintf("tile.crs:%s.name=%s %d", bid, title, k); %#ok<AGROW>
        end
    end
end
% --- 飾りの絵 (@art): 横 9・縦 4 ブロックのタイル。外の地点は板の上、建物の入口は門の上、部屋は南の壁 ---
artDir = string(getf(cfg, "artDir", "")); if strlength(artDir) == 0, artDir = fullfile(crs.root(), "resources", "msiplab-featured"); end
artCmds = strings(1, 0); aw = 9; ah = 4;
for k = 1:n
    if strlength(R(k).art) == 0, continue; end
    if ~isempty(R(k).qr)
        msgs(end+1) = sprintf("スライド %d: @art と @qr は同じ場所なので、QR コードだけを貼ります", k); %#ok<AGROW>
        continue
    end
    if layout == "map"
        a = G.nodes(k).art;
    else
        r = rooms(k); a = struct(name=R(k).art, topLeft=[r.x0 + 1 + floor(W / 2) + 4, r.y0 + 6, r.z0 + D + 1], right=[-1 0]);
    end
    if isempty(a), continue; end
    f = fullfile(artDir, a.name + ".png"); if ~isfile(f), f = fullfile(artDir, a.name + "_featured.png"); end
    if ~isfile(f), error("crs:art", "スライド %d: 飾りの絵「%s」が %s にありません", k, a.name, artDir); end
    [img, map, al] = imread(f);
    if ~isempty(map), img = ind2rgb(img, map); end
    img = im2double(img); if size(img, 3) == 1, img = repmat(img, 1, 1, 3); end
    if ~isempty(al), al = im2double(al); img = img .* al + (1 - al); end   % 透明な所は白に
    img = im2uint8(imresize(img, [ah * px, aw * px]));
    for r = 1:ah
        for c = 1:aw
            bid = sprintf("a%d_%d_%d", k, r, c); tn = "crs_" + bid;
            imwrite(img((r - 1) * px + (1:px), (c - 1) * px + (1:px), :), fullfile(rp, "textures", "blocks", tn + ".png"));
            tex.(tn) = struct(textures="textures/blocks/" + tn);
            comp = struct(mc_geom="minecraft:geometry.full_block", ...
                mc_material=struct(x_=struct(texture=tn, render_method="opaque")), mc_light=15, mc_destruct=false);
            writeJson(fullfile(bp, "blocks", bid + ".json"), struct(format_version="1.21.40", mc_block=struct( ...
                description=struct(identifier="crs:" + bid, menu_category=struct(category="none")), components=comp)));
            names_(end+1) = sprintf("tile.crs:%s.name=%s", bid, a.name); %#ok<AGROW>
            q = a.topLeft + [a.right(1), 0, a.right(2)] * (c - 1) - [0, r - 1, 0];
            artCmds(end+1) = sprintf("setblock %d %d %d crs:%s", q, bid); %#ok<AGROW>
        end
    end
end
% --- QR コード (@qr): 飾りの絵の場所の真ん中に 4×4 ブロック (白いふち付きの絵を、点をぼかさず大きく) ---
for k = 1:n
    if isempty(R(k).qr), continue; end
    if layout == "map"
        sl = G.nodes(k).slot;
    else
        r = rooms(k); sl = struct(topLeft=[r.x0 + 1 + floor(W / 2) + 4, r.y0 + 6, r.z0 + D + 1], right=[-1 0]);
    end
    if isempty(sl), continue; end                       % 金の博士の帽子の地点: 板の上は帽子なので、ボタンだけ (QR コードはスライドに入れる)
    f = R(k).qr.name; if ~isfile(f), f = fullfile(crs.root(), "resources", "qr", f + ".png"); end
    if ~isfile(f), error("crs:qr", "スライド %d: QR コードの絵がありません: %s (tools/makeQr で作る)", k, f); end
    qn = 4; [img, map] = imread(f);
    if ~isempty(map), img = ind2rgb(img, map); end
    img = im2uint8(img);                                % qrencode の絵は 1 ビット (logical で読まれる)
    if size(img, 3) == 1, img = repmat(img, 1, 1, 3); end
    img = imresize(img, [qn * px, qn * px], "nearest");
    tl = sl.topLeft + [sl.right(1), 0, sl.right(2)] * 2.5;   % 横 9 の場所の真ん中に横 4
    for r = 1:qn
        for c = 1:qn
            bid = sprintf("q%d_%d_%d", k, r, c); tn = "crs_" + bid;
            imwrite(img((r - 1) * px + (1:px), (c - 1) * px + (1:px), :), fullfile(rp, "textures", "blocks", tn + ".png"));
            tex.(tn) = struct(textures="textures/blocks/" + tn);
            comp = struct(mc_geom="minecraft:geometry.full_block", ...
                mc_material=struct(x_=struct(texture=tn, render_method="opaque")), mc_light=15, mc_destruct=false);
            writeJson(fullfile(bp, "blocks", bid + ".json"), struct(format_version="1.21.40", mc_block=struct( ...
                description=struct(identifier="crs:" + bid, menu_category=struct(category="none")), components=comp)));
            names_(end+1) = sprintf("tile.crs:%s.name=QR", bid); %#ok<AGROW>
            q = round(tl + [sl.right(1), 0, sl.right(2)] * (c - 1) - [0, r - 1, 0]);
            artCmds(end+1) = sprintf("setblock %d %d %d crs:%s", q, bid); %#ok<AGROW>
        end
    end
end
% --- エンディングの金の博士の帽子 (@trophy、地図のワールドだけ): 胴の南の面にロゴ (金の地に、縦横比のまま) ---
for k = 1:n
    if isempty(R(k).trophy), continue; end
    if layout ~= "map" || isempty(G.nodes(k).trophy)
        msgs(end+1) = sprintf("スライド %d: @trophy (金の博士の帽子) は地図のワールドの外の地点だけです", k); %#ok<AGROW>
        continue
    end
    t = G.nodes(k).trophy;
    f = t.logo; if strlength(f) == 0, f = fullfile(crs.root(), "resources", "logomsiplab.png"); end
    if ~isfile(f), error("crs:trophy", "スライド %d: 帽子のロゴの絵がありません: %s", k, f); end
    img = trophyImage(f, t.w * px, t.h * px);
    for r = 1:t.h
        for c = 1:t.w
            bid = sprintf("t%d_%d_%d", k, r, c); tn = "crs_" + bid;
            imwrite(img((r - 1) * px + (1:px), (c - 1) * px + (1:px), :), fullfile(rp, "textures", "blocks", tn + ".png"));
            tex.(tn) = struct(textures="textures/blocks/" + tn);
            comp = struct(mc_geom="minecraft:geometry.full_block", ...
                mc_material=struct(x_=struct(texture=tn, render_method="opaque")), mc_light=15, mc_destruct=false);
            writeJson(fullfile(bp, "blocks", bid + ".json"), struct(format_version="1.21.40", mc_block=struct( ...
                description=struct(identifier="crs:" + bid, menu_category=struct(category="none")), components=comp)));
            names_(end+1) = sprintf("tile.crs:%s.name=MSIP Lab", bid); %#ok<AGROW>
            q = t.topLeft + [t.right(1), 0, t.right(2)] * (c - 1) - [0, r - 1, 0];
            artCmds(end+1) = sprintf("setblock %d %d %d crs:%s", q, bid); %#ok<AGROW>
        end
    end
end
% --- 名前の板 (地図のワールド): 外の地点は板の枠の上、建物の入口は門の上に、場所の名前 (先生の頼み 2026-12-22) ---
if layout == "map"
    for k = 1:n
        pl = G.nodes(k).plate;
        if isempty(pl) || G.nodes(k).base ~= k, continue; end
        img = nameImage(G.nodes(k).name, pl.width, px);
        for c = 1:pl.width
            bid = sprintf("n%d_%d", k, c); tn = "crs_" + bid;
            imwrite(img(:, (c - 1) * px + (1:px), :), fullfile(rp, "textures", "blocks", tn + ".png"));
            tex.(tn) = struct(textures="textures/blocks/" + tn);
            comp = struct(mc_geom="minecraft:geometry.full_block", ...
                mc_material=struct(x_=struct(texture=tn, render_method="opaque")), mc_light=15, mc_destruct=false);
            writeJson(fullfile(bp, "blocks", bid + ".json"), struct(format_version="1.21.40", mc_block=struct( ...
                description=struct(identifier="crs:" + bid, menu_category=struct(category="none")), components=comp)));
            names_(end+1) = sprintf("tile.crs:%s.name=%s", bid, G.nodes(k).name); %#ok<AGROW>
            q = pl.topLeft + [pl.right(1), 0, pl.right(2)] * (c - 1);
            artCmds(end+1) = sprintf("setblock %d %d %d crs:%s", q, bid); %#ok<AGROW>
        end
    end
end
writeJson(fullfile(rp, "textures", "terrain_texture.json"), struct(resource_pack_name="crs", texture_name="atlas.terrain", ...
    padding=8, num_mip_levels=4, texture_data=tex));
if any(ents == ent), names_(end+1) = "entity." + ent + ".name=" + string(cfg.npcName); end   % 名前 (名札が無いときの既定)
writelines(names_, fullfile(rp, "texts", "en_US.lang"), Encoding="UTF-8");
writelines(names_, fullfile(rp, "texts", "ja_JP.lang"), Encoding="UTF-8");

% --- セリフ: 字幕の文と声 ---
D_ = slc.readDict(string(getf(cfg, "dictFile", "")));
D_ = D_(D_.lang == lang, :);                            % 辞書は声の言葉の行だけ
sounds = struct(); hasVoice = false(n, 1); texts = strings(n, 1); hasCorrect = false(n, 1);
if layout ~= "map"                                      % 部屋のワールド: 正解の知らせ (@correct) はセリフの前に
    for k = find(strlength([R.correctText]) > 0), S.text(k) = R(k).correctText + " " + S.text(k); end
end
for k = 1:n
    [plain, marks] = slc.parseMarkers(S.text(k));
    texts(k) = plain;
    if ~cfg.speech || strlength(strtrim(plain)) == 0, continue; end
    try
        tts = slc.ttsText(plain, marks, D_);
        y = slc.synthesize(tts, cfg);
        if isempty(y), continue; end
        wav = fullfile(work, sprintf("s%d.wav", k)); ogg = fullfile(rp, "sounds", "crs", sprintf("s%d.ogg", k));
        audiowrite(wav, y, cfg.sampleRate);
        [st, out] = system(sprintf('"%s" -v error -y -i "%s" -ac 1 -ar 44100 -c:a libvorbis -q:a 4 "%s"', cfg.ffmpeg, wav, ogg));
        if st ~= 0, msgs(end+1) = "声を .ogg にできません: " + strtrim(string(out)); continue; end %#ok<AGROW>
        sounds.(sprintf("crs_s%d", k)) = struct(category="neutral", sounds={{struct(name=sprintf("sounds/crs/s%d", k), stream=true)}});
        hasVoice(k) = true;
    catch e
        msgs(end+1) = sprintf("スライド %d の声を作れません: %s", k, e.message); %#ok<AGROW>
    end
end
for k = find(strlength([R.correctText]) > 0 & cfg.speech & layout == "map")   % 地図のワールド: 正解の知らせの声 (入口の人)
    try
        [p_, m_] = slc.parseMarkers(R(k).correctText); y = slc.synthesize(slc.ttsText(p_, m_, D_), cfg);
        if isempty(y), continue; end
        wav = fullfile(work, sprintf("c%d.wav", k)); ogg = fullfile(rp, "sounds", "crs", sprintf("c%d.ogg", k));
        audiowrite(wav, y, cfg.sampleRate);
        [st, out] = system(sprintf('"%s" -v error -y -i "%s" -ac 1 -ar 44100 -c:a libvorbis -q:a 4 "%s"', cfg.ffmpeg, wav, ogg));
        if st ~= 0, msgs(end+1) = "声を .ogg にできません: " + strtrim(string(out)); continue; end %#ok<AGROW>
        sounds.(sprintf("crs_c%d", k)) = struct(category="neutral", sounds={{struct(name=sprintf("sounds/crs/c%d", k), stream=true)}});
        hasCorrect(k) = true;
    catch e
        msgs(end+1) = sprintf("スライド %d の正解の知らせの声を作れません: %s", k, e.message); %#ok<AGROW>
    end
end
sd = struct(format_version="1.20.20", sound_definitions=sounds);
writeJson(fullfile(rp, "sounds", "sound_definitions.json"), sd, ["""crs_s", """crs.s"; """crs_c", """crs.c"]);

% --- NPC の会話 ---
scenes = {};
if layout == "map", scenes = mapScenes(R, G, Mp, texts, hasVoice, names, L_, wave, hasCorrect); end
tp = @(t) tpCmd(rooms, t);
for k = 1:n * (layout ~= "map")
    body = texts(k);
    if ~isempty(R(k).says), body = strjoin([body; R(k).says(:)], newline); end
    if k == 1, body = body + newline + L_("controls"); end   % 最初の話に操作の説明
    open = {}; if hasVoice(k), open = {sprintf("/playsound crs.s%d @initiator", k)}; end
    btn = {};
    if ~isempty(R(k).quiz)
        btn{end+1} = button(L_("toQuiz"), {sprintf("/dialogue open @e[tag=crs_npc%d] @initiator crs_q%d", k, k)});
    elseif R(k).next > 0
        btn{end+1} = button(L_("next"), tp(R(k).next));
    else
        btn{end+1} = button(L_("goal"), {"/title @initiator title " + L_("clear"), "/playsound random.levelup @initiator"});
        btn{end+1} = button(L_("restart"), tp(1));
    end
    if hasVoice(k), btn{end+1} = button(L_("again"), open); end
    btn = [btn, qrButton(R(k), L_)]; %#ok<AGROW>
    scenes{end+1} = scene(sprintf("crs_s%d", k), names(k), body, [open, wave{k}], btn); %#ok<AGROW>
    q = R(k).quiz;
    if isempty(q), continue; end
    qb = {};
    for i = 1:numel(q.choices)
        t = R(k).dest(i); cmds = [{"/title @initiator title " + answerTitle(R(k), i, k, L_)}, goTo(tp, t, L_)];
        qb{end+1} = button(q.choices(i), cmds); %#ok<AGROW>
    end
    scenes{end+1} = scene(sprintf("crs_q%d", k), names(k), q.q, {}, qb); %#ok<AGROW>
end
dlg = struct(format_version="1.17", mc_dialogue=struct(scenes={scenes}));
writeJson(fullfile(bp, "dialogue", "crs.diag.json"), dlg);

% --- 部屋を作る関数 ---
if layout == "map"
    mapFunctions(bp, G, rooms, Mp.attribution, ents, nameArg, artCmds);
    area = G.areas;
else
xs = [rooms.x0]; zs = [rooms.z0];
area = [min(xs), cfg.baseY, min(zs), max(xs) + W + 1, cfg.baseY + H + 1, max(zs) + D + 1];
writelines(["{""values"": [""crs/tick""]}"], fullfile(bp, "functions", "tick.json"));
writelines(["execute unless score init crs matches 1 run function crs/init"
    "execute if score init crs matches 1 unless score built crs matches 1 run scoreboard players add wait crs 1"
    "execute if score init crs matches 1 unless score built crs matches 1 if score wait crs matches 40.. run function crs/build"], ...
    fullfile(bp, "functions", "crs", "tick.mcfunction"));
writelines(["scoreboard objectives add crs dummy", "scoreboard players set init crs 1", "scoreboard players set wait crs 0", ...
    sprintf("tickingarea add %d %d %d %d %d %d crs_rooms", area)], fullfile(bp, "functions", "crs", "init.mcfunction"));
b = ["scoreboard players set built crs 1", "gamerule domobspawning false", "gamerule dodaylightcycle false", ...
    "gamerule doweathercycle false", "gamerule mobgriefing false", "time set noon", "weather clear", ...
    "difficulty peaceful", "effect @a saturation 1000000 255 true"];   % 空腹で困らないよう (ピースフル + 満腹)
for k = 1:n
    r = rooms(k); x0 = r.x0; y0 = r.y0; z0 = r.z0;
    th = "stone"; if strlength(R(k).theme) > 0, th = R(k).theme; end, th = crs.themes(th);   % 部屋の雰囲気 (@theme)
    b(end+1) = sprintf("fill %d %d %d %d %d %d %s hollow", x0, y0, z0, x0 + W + 1, y0 + H + 1, z0 + D + 1, th.wall); %#ok<AGROW>
    b(end+1) = sprintf("fill %d %d %d %d %d %d %s", x0 + 1, y0, z0 + 1, x0 + W, y0, z0 + D, th.floor); %#ok<AGROW>
    b(end+1) = sprintf("fill %d %d %d %d %d %d %s", x0 + 2, y0 + H + 1, z0 + 2, x0 + W - 1, y0 + H + 1, z0 + 2, th.light); %#ok<AGROW>
    for rr = 1:rows
        for cc = 1:cols
            b(end+1) = sprintf("setblock %d %d %d crs:s%d_%d_%d", x0 + 2 + cc, y0 + rows - rr + 2, z0, k, rr, cc); %#ok<AGROW>
        end
    end
    b(end+1) = summonCmd(ents(k), r.npc, nameArg); %#ok<AGROW>
    b(end+1) = sprintf("tag @e[type=%s,x=%d,y=%d,z=%d,r=1] add crs_npc%d", ents(k), r.npc, k); %#ok<AGROW>
    b(end+1) = sprintf("dialogue change @e[tag=crs_npc%d] crs_s%d", k, k); %#ok<AGROW>
end
b = [b, artCmds];
b(end+1) = sprintf("setworldspawn %d %d %d", rooms(1).spawn);
b(end+1) = sprintf("tp @a %d %d %d facing %d %d %d", rooms(1).spawn, rooms(1).look);   % 開いた直後は部屋が無く地面に降ろされるので、建てたら 1 枚目の部屋へ
writelines(b, fullfile(bp, "functions", "crs", "build.mcfunction"));
end

% --- level.dat ---
L = crs.nbt.readLevelDat(fullfile(crs.root(), "resources", "template", "level.dat"));
L = crs.nbt.set(L, "LevelName", 8, title);
L = crs.nbt.set(L, "SpawnX", 3, rooms(1).spawn(1));
L = crs.nbt.set(L, "SpawnY", 3, rooms(1).spawn(2));
L = crs.nbt.set(L, "SpawnZ", 3, rooms(1).spawn(3));
L = crs.nbt.set(L, "GameType", 3, gameType(getf(cfg, "gameMode", "adventure")));
L = crs.nbt.set(L, "Generator", 3, 2);                   % 平らな世界 (部屋の下の地形を作らない)
L = crs.nbt.set(L, "Difficulty", 3, 0);                  % ピースフル
L = crs.nbt.set(L, "educationFeaturesEnabled", 1, 1);
L = crs.nbt.set(L, "texturePacksRequired", 1, 1);
L = crs.nbt.set(L, "MinimumCompatibleClientVersion", 9, struct(et=3, items={{int32(1), int32(26), int32(0), int32(0), int32(0)}}));
crs.nbt.writeLevelDat(fullfile(wd, "level.dat"), L);
writelines(title, fullfile(wd, "levelname.txt"), Encoding="UTF-8");

% --- .mcworld (中身は zip。MATLAB の zip は拡張子が .zip でないと .zip を足すので、作ってから名前を変える) ---
mcworld = fullfile(outDir, name + ".mcworld");
tmp = fullfile(outDir, name + ".zip");
if isfile(tmp), delete(tmp); end
zip(tmp, "*", wd);
movefile(tmp, mcworld, "f");
info = struct(rooms=rooms, routes=R, msgs=msgs, worldDir=wd, rows=rows, cols=cols, W=W, D=D, H=H, n=n, area=area, hasVoice=hasVoice, ...
    layout=layout, map=G);
end

function scenes = mapScenes(R, G, Mp, texts, hasVoice, names, L_, wave, hasCorrect)
% 地図のワールドの会話: ボタンで移らず、行き先の柵を開け、ヒント (方角・距離・座標) を出す。
% 同じ建物の中の部屋へは、ボタンでその部屋へ移る
n = numel(R); scenes = {};
for k = 1:n
    body = texts(k);
    if ~isempty(R(k).says), body = strjoin([body; R(k).says(:)], newline); end
    if k == 1, body = body + newline + L_("controls"); end   % 操作の説明 (地図の出典は別の画面。長いと枠の下で切れるため)
    open = {}; if hasVoice(k), open = {sprintf("/playsound crs.s%d @initiator", k)}; end
    off = {}; if ~isempty(G.nodes(k).beam), off = {"/function crs/beam_off"}; end   % 着いたら光の柱を消す
    btn = {};
    if ~isempty(R(k).quiz)
        btn{end+1} = button(L_("toQuiz"), {sprintf("/dialogue open @e[tag=crs_npc%d] @initiator crs_q%d", k, k)}); %#ok<AGROW>
    elseif R(k).next > 0
        btn{end+1} = button(L_("next"), goMap(R, G, Mp, k, R(k).next, "", L_)); %#ok<AGROW>
    else
        btn{end+1} = button(L_("goal"), {"/title @initiator title " + L_("clear"), "/playsound random.levelup @initiator"}); %#ok<AGROW>
        btn{end+1} = button(L_("toFirst"), {sprintf("/tp @initiator %d %d %d facing %d %d %d", G.nodes(1).spawn, G.nodes(1).look)}); %#ok<AGROW>
    end
    if hasVoice(k), btn{end+1} = button(L_("again"), open); end %#ok<AGROW>
    btn = [btn, qrButton(R(k), L_)]; %#ok<AGROW>
    if k == 1                                           % 地図の出典の画面 (最初の話のボタンから)
        btn{end+1} = button(L_("credits"), {"/dialogue open @e[tag=crs_npc1] @initiator crs_src"}); %#ok<AGROW>
        scenes{end+1} = scene("crs_src", names(1), strjoin(Mp.attribution, newline), {}, ...
            {button(L_("firstTalk"), {"/dialogue open @e[tag=crs_npc1] @initiator crs_s1"})}); %#ok<AGROW>
    end
    scenes{end+1} = scene(sprintf("crs_s%d", k), names(k), body, [open, wave{k}, off], btn); %#ok<AGROW>
    q = R(k).quiz;
    dests = [];
    if ~isempty(q)
        qb = {};
        for i = 1:numel(q.choices)
            t = R(k).dest(i); ttl = answerTitle(R(k), i, k, L_);
            qb{end+1} = button(q.choices(i), goMap(R, G, Mp, k, t, ttl, L_)); %#ok<AGROW>
            dests(end+1) = t; %#ok<AGROW>
        end
        scenes{end+1} = scene(sprintf("crs_q%d", k), names(k), q.q, {}, qb); %#ok<AGROW>
    elseif R(k).next > 0
        dests = R(k).next;
    end
    % 建物の入口の NPC: 話すと中の部屋へ
    nd = G.nodes(k);
    if ~isempty(nd.door)
        enter = {sprintf("/tp @initiator %d %d %d facing %d %d %d", nd.spawn, nd.look), "/title @initiator title " + nd.room};
        if hasVoice(k), enter{end+1} = sprintf("/playsound crs.s%d @initiator", k); end
        dtext = L_("doorText", nd.name, nd.room); dopen = {};
        if ~isempty(nd.beam), dopen = {"/function crs/beam_off"}; end   % 着いたら光の柱を消す
        if strlength(R(k).correctText) > 0                 % 正解の知らせは入口の人が (先生の頼み 2026-12-22)
            dtext = R(k).correctText + newline + dtext;
            if hasCorrect(k), dopen = [{sprintf("/playsound crs.c%d @initiator", k)}, dopen]; end
        end
        dbtn = {button(L_("enter", nd.room), enter)};
        if hasCorrect(k), dbtn{end+1} = button(L_("again"), {sprintf("/playsound crs.c%d @initiator", k)}); end
        scenes{end+1} = scene(sprintf("crs_d%d", k), L_("entrance", nd.name), dtext, dopen, dbtn); %#ok<AGROW>
    end
    % ヒントの場面 (ボタンを押した後に NPC に話しかけると、もう一度ヒントが出る。同じ建物の中の行き先には無い)
    dests = dests(dests > 0 & dests ~= k);
    dests = dests([G.nodes(dests).base] ~= nd.base);
    for t = reshape(unique(dests), 1, [])                % unique([]) は 0×1 (列) なので行に
        hb = {};
        if ~isempty(q), hb{end+1} = button(L_("quizAgain"), {sprintf("/dialogue open @e[tag=crs_npc%d] @initiator crs_q%d", k, k)}); end %#ok<AGROW>
        hb{end+1} = button(L_("firstTalk"), {sprintf("/dialogue open @e[tag=crs_npc%d] @initiator crs_s%d", k, k)}); %#ok<AGROW>
        scenes{end+1} = scene(sprintf("crs_h%d_%d", k, t), names(k), hintText(R, G, Mp, k, t, L_), {}, hb); %#ok<AGROW>
    end
end
end

function s = answerTitle(r, i, k, L_)
% 答えたときの title: 選んだ答えだけ (正解かどうかは行き先のセリフで分かる。先生の決定 2026-12-22)。
% 行き先がその場 (もう一度答える) なら「ざんねん」、終わり (クリア) なら「正解」 (ほかに知らせる所が無いため)
t = r.dest(i);
if t == k, s = L_("wrong");
elseif t == 0, s = L_("correct");
else, s = L_("chose", r.quiz.choices(i));
end
end

function c = goMap(R, G, Mp, k, t, ttl, L_)
% 地図のワールドで行き先 t へのボタンの命令: 柵を開け、ヒントをチャットに、NPC はヒントの場面に。
% 同じ建物の中の部屋へは、その部屋へ移る
c = {};
if strlength(ttl) > 0, c{end+1} = "/title @initiator title " + ttl; end
if t == 0, c = [c, {"/title @initiator subtitle " + L_("clear"), "/playsound random.levelup @initiator"}]; return; end
if t == k, c{end+1} = "/title @initiator subtitle " + L_("thinkAgain"); return; end
nt = G.nodes(t);
if nt.base == G.nodes(k).base                           % 同じ建物の中: 歩いて移る (行き先の向きを出す)
    nk = G.nodes(k); right = nt.board(1) > nk.board(1);
    if nt.room == nk.room
        if right, w = L_("walkRight"); else, w = L_("walkLeft"); end
    elseif right, w = L_("walkRoom", nt.room);
    else, w = L_("walkRoomLeft", nt.room);
    end
    if strlength(ttl) > 0, c{end+1} = "/title @initiator subtitle " + w; else, c{end+1} = "/title @initiator actionbar " + w; end
    c{end+1} = sprintf("/scoreboard players set goto crs %d", t);   % 行き先の印 (ゲームでは何もしない。プレビューが行き先を知るため)
    return
end
if G.nodes(nt.base).fenced, c{end+1} = sprintf("/function crs/open_%d", nt.base); end
if ~isempty(G.nodes(nt.base).beam), c{end+1} = sprintf("/function crs/beam_%d", nt.base); end   % 行き先に光の柱
dk = G.nodes(G.nodes(k).base).door;
if ~isempty(dk)                                          % 建物の中から入口の外へ (行き先の方を向いて。先生の決定 2026-12-23)
    f = [G.nodes(nt.base).c(1) - 1, dk.spawn(2) + 1, G.nodes(nt.base).c(2) - 1];
    c{end+1} = sprintf("/tp @initiator %d %d %d facing %d %d %d", dk.spawn, f);
end
h = hintText(R, G, Mp, k, t, L_);
c{end+1} = "/tellraw @initiator " + jsonencode(struct(rawtext={{struct(text=h)}}));
c{end+1} = "/title @initiator subtitle " + L_("nextPlace", placeName(G.nodes(t), L_));
c{end+1} = sprintf("/dialogue change @e[tag=crs_npc%d] crs_h%d_%d", k, k, t);
end

function h = hintText(R, G, Mp, k, t, L_)
a = G.nodes(k).c; b = G.nodes(t).c; d = b - a;
names = split(L_("dirs"), "|");                         % x 東・z 南 (東から時計回り)
ang = mod(atan2d(d(2), d(1)), 360); dir = names(mod(round(ang / 45), 8) + 1);
dist = round(hypot(d(1), d(2)) / 5) * 5;
h = L_("hint", placeName(G.nodes(t), L_), dir, dist, round(dist * Mp.scale), b(1) - 1, b(2) - 1);
if strlength(G.nodes(t).room) > 0, h = h + L_("hintRoom", G.nodes(t).room); end
if strlength(R(t).hint) > 0, h = h + L_("space") + R(t).hint; end
end

function s = placeName(nd, L_)
s = nd.name; if strlength(nd.room) > 0, s = L_("placeRoom", nd.name, nd.room); end
end

function [R, msgs] = intoBuilding(R, G)
% 外から建物の続きの部屋へは行けない (入口は最初の部屋に通じる) ので、行き先を建物の最初の部屋にする
msgs = strings(0, 1);
for k = 1:numel(R)
    for f = ["next", "correct", "wrong", "dest"]
        for j = 1:numel(R(k).(f))
            t = R(k).(f)(j);
            if t <= 0 || G.nodes(t).base == t || G.nodes(t).base == G.nodes(k).base, continue; end
            if f ~= "dest"
                msgs(end+1) = sprintf("スライド %d: 建物の続き (スライド %d) へは外から行けないので、建物の入口から入ります (中の最初はスライド %d)", k, t, G.nodes(t).base); %#ok<AGROW>
            end
            R(k).(f)(j) = G.nodes(t).base;
        end
    end
end
end

function mapFunctions(bp, G, rooms, attribution, ents, nameArg, artCmds)
% 地図のワールドの関数: init (ticking area) → 40 tick 後から 1 tick に 1 つずつ地形 (t1, t2, …) → build (広場・NPC)
fd = fullfile(bp, "functions", "crs");
chunk = 400;
T = G.terrain; nt = ceil(numel(T) / chunk);
for i = 1:nt
    writelines(T((i - 1) * chunk + 1:min(i * chunk, numel(T))), fullfile(fd, sprintf("t%d.mcfunction", i)));
end
tick = ["execute unless score init crs matches 1 run function crs/init"
    "execute if score init crs matches 1 unless score built crs matches 1 run scoreboard players add wait crs 1"];
for i = 1:nt
    tick(end+1) = sprintf("execute if score init crs matches 1 unless score built crs matches 1 if score wait crs matches %d run function crs/t%d", 39 + i, i); %#ok<AGROW>
end
tick(end+1) = sprintf("execute if score init crs matches 1 unless score built crs matches 1 if score wait crs matches %d.. run function crs/build", 40 + nt);
writelines("{""values"": [""crs/tick""]}", fullfile(bp, "functions", "tick.json"));
writelines(tick, fullfile(fd, "tick.mcfunction"));
init = ["scoreboard objectives add crs dummy", "scoreboard players set init crs 1", "scoreboard players set wait crs 0"];
for a = 1:size(G.areas, 1)
    init(end+1) = sprintf("tickingarea add %d %d %d %d %d %d crs_map%d", G.areas(a, :), a); %#ok<AGROW>
end
writelines(init, fullfile(fd, "init.mcfunction"));
nd1 = G.nodes(1).board; rows = nd1(5) - nd1(2) + 1; cols = nd1(4) - nd1(1) + 1;
b = ["scoreboard players set built crs 1", "gamerule domobspawning false", "gamerule dodaylightcycle false", ...
    "gamerule doweathercycle false", "gamerule mobgriefing false", "gamerule showcoordinates true", "gamerule falldamage false", ...
    "time set noon", "weather clear", "difficulty peaceful", "effect @a saturation 1000000 255 true"];
b = [b, G.plaza(:)', artCmds];
for k = 1:numel(G.nodes)
    nd = G.nodes(k);
    for rr = 1:rows
        for cc = 1:cols
            b(end+1) = sprintf("setblock %d %d %d crs:s%d_%d_%d", nd.board(1) + cc - 1, nd.board(5) - rr + 1, nd.board(3), k, rr, cc); %#ok<AGROW>
        end
    end
    b(end+1) = summonCmd(ents(k), nd.npc, nameArg); %#ok<AGROW>
    b(end+1) = sprintf("tag @e[type=%s,x=%d,y=%d,z=%d,r=1] add crs_npc%d", ents(k), nd.npc, k); %#ok<AGROW>
    if nd.base ~= k                                     % 建物の続きの部屋 (プレビューが建物を知るため)
        b(end+1) = sprintf("tag @e[tag=crs_npc%d] add crs_in%d", k, nd.base); %#ok<AGROW>
    end
    b(end+1) = sprintf("dialogue change @e[tag=crs_npc%d] crs_s%d", k, k); %#ok<AGROW>
    if ~isempty(G.open{k}), writelines(G.open{k}, fullfile(fd, sprintf("open_%d.mcfunction", k))); end
end
for k = 1:numel(G.nodes)                                % 建物の入口の NPC (地点の NPC の後に。番号がずれないよう)
    d = G.nodes(k).door;
    if isempty(d), continue; end
    b(end+1) = sprintf("summon npc %d %d %d", d.npc); %#ok<AGROW>
    b(end+1) = sprintf("tag @e[type=npc,x=%d,y=%d,z=%d,r=1] add crs_door%d", d.npc, k); %#ok<AGROW>
    b(end+1) = sprintf("dialogue change @e[tag=crs_door%d] crs_d%d", k, k); %#ok<AGROW>
end
bm = {G.nodes.beam}; has = find(~cellfun(@isempty, bm));   % 光の柱: beam_k で k の床をガラスに (ほかは石に戻す)
off = "# 光の柱を消す";
for k = has, off(end+1, 1) = sprintf("setblock %d %d %d polished_andesite", bm{k}); end %#ok<AGROW>
writelines(off, fullfile(fd, "beam_off.mcfunction"));
for k = has
    writelines(["function crs/beam_off"; sprintf("setblock %d %d %d light_blue_stained_glass", bm{k})], fullfile(fd, sprintf("beam_%d.mcfunction", k)));
end
b(end+1) = sprintf("setworldspawn %d %d %d", rooms(1).spawn);
b(end+1) = sprintf("tp @a %d %d %d facing %d %d %d", rooms(1).spawn, rooms(1).look);
b(end+1) = "tellraw @a " + jsonencode(struct(rawtext={{struct(text=strjoin(attribution, " / "))}}));   % 地図の出典
writelines(b, fullfile(fd, "build.mcfunction"));
end

function c = summonCmd(ent, p, nameArg)
% 話すキャラクターを出す。独自のエンティティは名札つき (summon <種類> <x y z> <yRot> <xRot> <出てくる出来事> <名札>)。
% 統合版 1.26.30 は、出来事の前に向き (yRot xRot) が無いと読めない (関数がまるごと動かない。公式サーバーで判明)。yRot 0 = 南向き
if ent == "npc", c = sprintf("summon npc %d %d %d", p); return; end
c = sprintf("summon %s %d %d %d 0 0 minecraft:entity_spawned", ent, p) + nameArg;
end

function img = nameImage(name, w, px)
% 名前の板の絵 (縦 1 ブロック × 横 w ブロック): MSIP Lab の青の地に白い太字。長い名前は縮める
f = figure(Visible="off", Units="pixels", Position=[0 0 w * 160 160], Color=[0.18 0.46 0.71]);
cl = onCleanup(@() close(f));
ax = axes(f, Units="normalized", Position=[0 0 1 1], Visible="off", XLim=[0 1], YLim=[0 1]);
t = text(ax, 0.5, 0.5, name, Color="w", FontWeight="bold", HorizontalAlignment="center", VerticalAlignment="middle", ...
    FontName=crs.Render.Font, FontUnits="pixels", FontSize=96);
e = t.Extent; if e(3) > 0.92, t.FontSize = floor(96 * 0.92 / e(3)); end
img = print(f, "-RGBImage", "-r0");
img = imresize(img, [px, w * px]);
end

function img = trophyImage(f, w, h)
% 帽子のロゴの絵: 金の地 (gold_block の色) に、ロゴを縦横比のまま真ん中へ (まわりに少し余白)
[im, map, al] = imread(f);
if ~isempty(map), im = ind2rgb(im, map); end
im = im2double(im); if size(im, 3) == 1, im = repmat(im, 1, 1, 3); end
if isempty(al), al = ones(size(im, 1), size(im, 2)); else, al = im2double(al); end
gold = reshape([245 205 55] / 255, 1, 1, 3);
img = repmat(gold, h, w);
s = 0.86 * min(w / size(im, 2), h / size(im, 1));
im = imresize(im, s); al = imresize(al, s); im = min(max(im, 0), 1); al = min(max(al, 0), 1);
r0 = floor((h - size(im, 1)) / 2); c0 = floor((w - size(im, 2)) / 2);
rr = r0 + (1:size(im, 1)); cc = c0 + (1:size(im, 2));
img(rr, cc, :) = im .* al + img(rr, cc, :) .* (1 - al);
img = im2uint8(img);
end

function writeMippy(bp, rp, model)
% ミッピー (AnimatedSlide のキャラクター) を、話せる独自のエンティティ crs:mippy にする。姿は 2 つ:
%   "mippy"     ブロックの体 (resources/mippy/mippy_blocky.*。tools/makeMippyBlocky で作る)。
%               からだはロゴの立方体、顔は M・S・I・P。相手を見る・待つあいだ揺れる・話しかけると杖を振る
%   "mippyFlat" 絵の板 (厚さ 1/16) の表と裏にミッピーの絵 (resources/mippy/mippy.png。tools/makeMippyTexture で作る)
mdir = fullfile(crs.root(), "resources", "mippy");
mkdir(fullfile(bp, "entities")); mkdir(fullfile(rp, "entity")); mkdir(fullfile(rp, "models", "entity")); mkdir(fullfile(rp, "textures", "entity"));
blocky = model == "mippy";
% 振る舞い: 標準の npc に近い (動かない・押されない・壊れない・名札を出す)
npcData = struct(portrait_offsets=struct(translate=[-7 50 0], scale=[1.75 1.75 1.75]), ...
    picker_offsets=struct(translate=[0 20 0], scale=[1.7 1.7 1.7]), skin_list={{struct(variant=0)}});
comp = struct(mc_npc=struct(npc_data=npcData), mc_collision=struct(width=0.8, height=1.8), ...
    mc_physics=struct(), mc_pushable=struct(is_pushable=false, is_pushable_by_piston=false), ...
    mc_damage=struct(triggers=struct(cause="all", deals_damage="no")), mc_nameable=struct(always_show=true, allow_name_tag_renaming=false), ...
    mc_persistent=struct(), mc_fireimmune=struct());
extra = strings(0, 2);
if blocky   % 近くの人のほうを向く (動かない。向きだけ)
    comp.mc_lookat = struct(priority=1, look_distance=8, probability=0.6);
    extra = ["""mc_lookat""", """minecraft:behavior.look_at_player"""];
end
writeJson(fullfile(bp, "entities", "crs_mippy.json"), struct(format_version="1.21.40", mc_entity=struct( ...
    description=struct(identifier="crs:mippy", is_spawnable=false, is_summonable=true), components=comp)), extra);
% 見た目: 形・絵・動き・描き方 (標準の render controller)
desc = struct(identifier="crs:mippy", materials=struct(default="entity_alphatest"), textures=struct(default="textures/entity/crs_mippy"), ...
    geometry=struct(default="geometry.crs_mippy"), render_controllers={{"controller.render.default"}});
if blocky
    copyfile(fullfile(mdir, "mippy_blocky.png"), fullfile(rp, "textures", "entity", "crs_mippy.png"));
    copyfile(fullfile(mdir, "mippy_blocky.geo.json"), fullfile(rp, "models", "entity", "crs_mippy.geo.json"));
    mkdir(fullfile(rp, "animations"));
    copyfile(fullfile(mdir, "mippy_blocky.animation.json"), fullfile(rp, "animations", "crs_mippy.animation.json"));
    desc.animations = struct(look="animation.crs_mippy.look_at_target", idle="animation.crs_mippy.idle", wave="animation.crs_mippy.wave");
    desc.scripts = struct(animate={{"look", "idle"}});
else
    src = fullfile(mdir, "mippy.png");
    [~, ~, al] = imread(src); n = size(al, 1);
    cols = find(any(al > 0, 1)); u0 = cols(1) - 1; uw = numel(cols);
    H = 28; Wd = round(H * uw / n);                      % 高さ 28/16 = 1.75 ブロック
    copyfile(src, fullfile(rp, "textures", "entity", "crs_mippy.png"));
    face = @(u, w) struct(uv=[u 0], uv_size=[w n]);
    none = struct(uv=[0 0], uv_size=[1 1]);              % 透明な隅
    cube = struct(origin=[-Wd / 2, 0, -0.5], size=[Wd, H, 1], uv=struct(north=face(u0, uw), south=face(u0 + uw, -uw), ...
        east=none, west=none, up=none, down=none));
    geo = struct(format_version="1.12.0", mc_geometry={{struct(description=struct(identifier="geometry.crs_mippy", ...
        texture_width=n, texture_height=n, visible_bounds_width=2, visible_bounds_height=3, visible_bounds_offset=[0 1.5 0]), ...
        bones={{struct(name="body", pivot=[0 0 0], cubes={{cube}})}})}});
    writeJson(fullfile(rp, "models", "entity", "crs_mippy.geo.json"), geo);
end
writeJson(fullfile(rp, "entity", "crs_mippy.entity.json"), struct(format_version="1.10.0", mc_client=struct(description=desc)));
end

function c = tpCmd(rooms, t)
c = {sprintf("/tp @initiator %d %d %d facing %d %d %d", rooms(t).spawn, rooms(t).look)};
end

function c = goTo(tp, t, L_)
if t == 0, c = {"/title @initiator subtitle " + L_("clear"), "/playsound random.levelup @initiator"};
else, c = tp(t);
end
end

function b = qrButton(r, L_)
% QR コードの url を開くボタン (統合版: チャットに url を出す。ブラウザ版: 新しいタブで開く)
b = {};
if isempty(r.qr) || strlength(r.qr.url) == 0, return; end
lab = r.qr.label; if strlength(lab) == 0, lab = L_("website"); end
b = {button(lab, {"/tellraw @initiator " + jsonencode(struct(rawtext={{struct(text=r.qr.url)}}))})};
end

function b = button(name, cmds)
b = struct(name=struct(rawtext={{struct(text=string(name))}}), commands={cellstr(string(cmds))});
end

function s = scene(tag, npc, text, open, btns)
s = struct(scene_tag=tag, npc_name=struct(rawtext={{struct(text=npc)}}), text=struct(rawtext={{struct(text=string(text))}}), ...
    on_open_commands={cellstr(string(open))}, buttons={btns});
end

function g = gameType(m)
switch lower(string(m))
    case "survival", g = 0;
    case "creative", g = 1;
    otherwise, g = 2;                                   % adventure (ブロックを壊せない)
end
end

function u = uuid()
h = lower(dec2hex(randi([0 15], 1, 32)))';
h(13) = '4'; h(17) = lower(dec2hex(8 + randi([0 3])));
u = string([h(1:8) '-' h(9:12) '-' h(13:16) '-' h(17:20) '-' h(21:32)]);
end

function v = getf(s, name, def)
if isfield(s, name), v = s.(name); else, v = def; end
end

function writeJson(file, v, extra)
% jsonencode の後で、構造体のフィールド名にできないキー (minecraft:… や *) を直す。extra = [前 後] の組を足す
t = jsonencode(v, PrettyPrint=true);
keys = ["""mc_block""", """minecraft:block"""; """mc_geom""", """minecraft:geometry"""; """mc_material""", """minecraft:material_instances"""; ...
    """mc_light""", """minecraft:light_emission"""; """mc_destruct""", """minecraft:destructible_by_mining"""; ...
    """mc_dialogue""", """minecraft:npc_dialogue"""; """x_""", """*"""; """mc_entity""", """minecraft:entity"""; ...
    """mc_npc""", """minecraft:npc"""; """mc_collision""", """minecraft:collision_box"""; """mc_physics""", """minecraft:physics"""; ...
    """mc_pushable""", """minecraft:pushable"""; """mc_damage""", """minecraft:damage_sensor"""; """mc_nameable""", """minecraft:nameable"""; ...
    """mc_persistent""", """minecraft:persistent"""; """mc_fireimmune""", """minecraft:fire_immune"""; """mc_geometry""", """minecraft:geometry"""; ...
    """mc_client""", """minecraft:client_entity"""];
if nargin >= 3 && ~isempty(extra), keys = [keys; reshape(extra, [], 2)]; end
for i = 1:size(keys, 1), t = replace(t, keys(i, 1), keys(i, 2)); end
fid = fopen(file, "w", "n", "UTF-8"); fprintf(fid, "%s", t); fclose(fid);
end
