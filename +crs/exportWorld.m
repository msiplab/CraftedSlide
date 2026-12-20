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
end
msgs = strings(0, 1);
if ~isfolder(outDir), mkdir(outDir); end
title = string(cfg.title);
if strlength(title) == 0, [~, title] = fileparts(cfg.scriptFile); end
name = opts.Name; if strlength(name) == 0, name = title; end

% --- スライドの絵: ページの縦横比から縦のブロックの数を決め、その大きさで画像にする ---
pinfo = pdfinfo(cfg.pdfFile);
n = pinfo.NumPages;
ps = pinfo.PageSize(1, :);
cols = cfg.slideCols; rows = max(1, round(cols * ps(4) / ps(3)));
px = cfg.tilePixels;
work = fullfile(outDir, "work");
c2 = cfg; c2.width = cols * px; c2.height = rows * px;
imgs = slc.pdfToImages(cfg.pdfFile, fullfile(work, "slides"), c2);

% --- 台本と行き先 ---
[S, T] = crs.readScript(cfg.scriptFile, n, work);
R = crs.routes(T, n);
for k = 1:n, msgs = [msgs; R(k).msgs(:)]; end %#ok<AGROW>

% --- 部屋の位置 ---
W = cols + 4; D = 11; H = rows + 4;                     % 部屋の内側の大きさ (x・z・y)
rooms = struct("x0", {}, "z0", {}, "y0", {}, "spawn", {}, "npc", {}, "look", {});
for k = 1:n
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

% --- タイル: 独自のブロックと絵 ---
tex = struct();
lang = strings(0, 1);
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
            lang(end+1) = sprintf("tile.crs:%s.name=%s %d", bid, title, k); %#ok<AGROW>
        end
    end
end
writeJson(fullfile(rp, "textures", "terrain_texture.json"), struct(resource_pack_name="crs", texture_name="atlas.terrain", ...
    padding=8, num_mip_levels=4, texture_data=tex));
writelines(lang, fullfile(rp, "texts", "en_US.lang"), Encoding="UTF-8");
writelines(lang, fullfile(rp, "texts", "ja_JP.lang"), Encoding="UTF-8");

% --- セリフ: 字幕の文と声 ---
D_ = slc.readDict(string(getf(cfg, "dictFile", "")));
sounds = struct(); hasVoice = false(n, 1); texts = strings(n, 1);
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
sd = struct(format_version="1.20.20", sound_definitions=sounds);
writeJson(fullfile(rp, "sounds", "sound_definitions.json"), sd, ["""crs_s", """crs.s"]);

% --- NPC の会話 ---
scenes = {};
tp = @(t) tpCmd(rooms, t);
for k = 1:n
    body = texts(k);
    if ~isempty(R(k).says), body = strjoin([body; R(k).says(:)], newline); end
    open = {}; if hasVoice(k), open = {sprintf("/playsound crs.s%d @initiator", k)}; end
    btn = {};
    if ~isempty(R(k).quiz)
        btn{end+1} = button("問題へ", {sprintf("/dialogue open @e[type=npc,tag=crs_npc%d] @initiator crs_q%d", k, k)});
    elseif R(k).next > 0
        btn{end+1} = button("次へ", tp(R(k).next));
    else
        btn{end+1} = button("ゴール！", {"/title @initiator title クリア！", "/playsound random.levelup @initiator"});
        btn{end+1} = button("最初から", tp(1));
    end
    if hasVoice(k), btn{end+1} = button("もう一度聞く", open); end
    scenes{end+1} = scene(sprintf("crs_s%d", k), cfg.npcName, body, open, btn); %#ok<AGROW>
    q = R(k).quiz;
    if isempty(q), continue; end
    qb = {};
    for i = 1:numel(q.choices)
        if i == q.answer
            t = R(k).correct; cmds = [{"/title @initiator title 正解！"}, goTo(tp, t)];
        else
            t = R(k).wrong; cmds = [{"/title @initiator title ざんねん"}, goTo(tp, t)];
        end
        qb{end+1} = button(q.choices(i), cmds); %#ok<AGROW>
    end
    scenes{end+1} = scene(sprintf("crs_q%d", k), cfg.npcName, q.q, {}, qb); %#ok<AGROW>
end
dlg = struct(format_version="1.17", mc_dialogue=struct(scenes={scenes}));
writeJson(fullfile(bp, "dialogue", "crs.diag.json"), dlg);

% --- 部屋を作る関数 ---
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
    "gamerule doweathercycle false", "gamerule mobgriefing false", "time set noon", "weather clear"];
for k = 1:n
    r = rooms(k); x0 = r.x0; y0 = r.y0; z0 = r.z0;
    b(end+1) = sprintf("fill %d %d %d %d %d %d stone_bricks hollow", x0, y0, z0, x0 + W + 1, y0 + H + 1, z0 + D + 1); %#ok<AGROW>
    b(end+1) = sprintf("fill %d %d %d %d %d %d smooth_stone", x0 + 1, y0, z0 + 1, x0 + W, y0, z0 + D); %#ok<AGROW>
    b(end+1) = sprintf("fill %d %d %d %d %d %d sea_lantern", x0 + 2, y0 + H + 1, z0 + 2, x0 + W - 1, y0 + H + 1, z0 + 2); %#ok<AGROW>
    for rr = 1:rows
        for cc = 1:cols
            b(end+1) = sprintf("setblock %d %d %d crs:s%d_%d_%d", x0 + 2 + cc, y0 + rows - rr + 2, z0, k, rr, cc); %#ok<AGROW>
        end
    end
    b(end+1) = sprintf("summon npc %d %d %d", r.npc); %#ok<AGROW>
    b(end+1) = sprintf("tag @e[type=npc,x=%d,y=%d,z=%d,r=1] add crs_npc%d", r.npc, k); %#ok<AGROW>
    b(end+1) = sprintf("dialogue change @e[type=npc,tag=crs_npc%d] crs_s%d", k, k); %#ok<AGROW>
end
b(end+1) = sprintf("setworldspawn %d %d %d", rooms(1).spawn);
b(end+1) = sprintf("tp @a %d %d %d facing %d %d %d", rooms(1).spawn, rooms(1).look);   % 開いた直後は部屋が無く地面に降ろされるので、建てたら 1 枚目の部屋へ
writelines(b, fullfile(bp, "functions", "crs", "build.mcfunction"));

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
info = struct(rooms=rooms, routes=R, msgs=msgs, worldDir=wd, rows=rows, cols=cols, W=W, D=D, H=H, n=n, area=area, hasVoice=hasVoice);
end

function c = tpCmd(rooms, t)
c = {sprintf("/tp @initiator %d %d %d facing %d %d %d", rooms(t).spawn, rooms(t).look)};
end

function c = goTo(tp, t)
if t == 0, c = {"/title @initiator subtitle クリア！", "/playsound random.levelup @initiator"};
else, c = tp(t);
end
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
    """mc_dialogue""", """minecraft:npc_dialogue"""; """x_""", """*"""];
if nargin >= 3, keys = [keys; reshape(extra, 1, 2)]; end
for i = 1:size(keys, 1), t = replace(t, keys(i, 1), keys(i, 2)); end
fid = fopen(file, "w", "n", "UTF-8"); fprintf(fid, "%s", t); fclose(fid);
end
