function files = makeBlockProbe(outDir)
% MAKEBLOCKPROBE  独自のブロックが統合版で「不明なブロック (?)」になる原因を絞る、確かめ用のワールドを作る
%
%   files = makeBlockProbe(outDir)
%
%   1 つの部屋の北の壁に、書き方を 1 か所ずつ変えたブロックを左から順に並べる (番号 1〜11)。
%   番号は、ブロックの絵 (読めるとき) と、ブロックの下の防具立ての名札で分かる。
%   作るワールドは 2 つ: A は 0.1.0 と同じ level.dat の設定 (Education の機能をオン)、
%   B は公式サーバーが作った level.dat のまま (名前・出現地点・クリエイティブだけ変える)。
%
%   番号                      変えたところ
%    1  stone                 標準のブロック (比べる元)
%    2  crs:p02               0.1.0 と同じ (format 1.21.40・独自の絵 128 px・光る・壊せない・menu_category none)
%    3  crs:p03               絵を標準の石 (texture "stone") に
%    4  crs:p04               光る・壊せないを外す
%    5  crs:p05               components を空に (絵なし)
%    6  crs:p06               format_version 1.26.30 と minecraft:geometry (新しい版は形と絵の両方が要る。公式サーバー 1.26.30.5 のエラー)
%    7  crs:p07               format_version 1.20.80
%    8  crs:p08               minecraft:geometry (geometry.full_block) を足す
%    9  crs:p09               絵を 16 px に
%   10  crs:p10               menu_category を外す
%   11  crs:p11               無い絵の名前 (紫と黒の市松になれば、定義そのものは読まれている)
%   12  crs:p12               format_version 1.26.30 と geometry、光る・壊せないなし
%   ブロックは 1 つずつ別の関数で置く (読めないブロックが 1 つあると、関数がまるごと読み込まれないため)。

arguments
    outDir (1, 1) string
end
if ~isfolder(outDir), mkdir(outDir); end
V = variants();
files = strings(0, 1);
for w = ["A", "B"]
    name = "CraftedSlide確かめ" + w;
    wd = fullfile(outDir, "probe" + w);
    if isfolder(wd), rmdir(wd, "s"); end
    bp = fullfile(wd, "behavior_packs", "crs_probe_bp"); rp = fullfile(wd, "resource_packs", "crs_probe_rp");
    cellfun(@mkdir, {fullfile(bp, "functions", "crs"), fullfile(bp, "blocks"), fullfile(rp, "textures", "blocks")});
    id = struct(bp=uuid(), bpm=uuid(), rp=uuid(), rpm=uuid());
    ver = [0 1 0]; eng = [1 26 30];
    writeJson(fullfile(bp, "manifest.json"), struct(format_version=2, ...
        header=struct(name="CraftedSlide 確かめ " + w, description="block probe", uuid=id.bp, version=ver, min_engine_version=eng), ...
        modules={{struct(type="data", uuid=id.bpm, version=ver)}}, dependencies={{struct(uuid=id.rp, version=ver)}}));
    writeJson(fullfile(rp, "manifest.json"), struct(format_version=2, ...
        header=struct(name="CraftedSlide 確かめ " + w, description="block probe", uuid=id.rp, version=ver, min_engine_version=eng), ...
        modules={{struct(type="resources", uuid=id.rpm, version=ver)}}));
    writeJson(fullfile(wd, "world_behavior_packs.json"), {struct(pack_id=id.bp, version=ver)});
    writeJson(fullfile(wd, "world_resource_packs.json"), {struct(pack_id=id.rp, version=ver)});

    tex = struct();
    for i = 2:numel(V)
        v = V(i);
        tn = "crs_" + v.id;
        if v.px > 0
            imwrite(numberTile(i, v.px), fullfile(rp, "textures", "blocks", tn + ".png"));
            tex.(tn) = struct(textures="textures/blocks/" + tn);
        end
        writeText(fullfile(bp, "blocks", v.id + ".json"), blockJson(v, tn));
    end
    writeJson(fullfile(rp, "textures", "terrain_texture.json"), struct(resource_pack_name="crs_probe", ...
        texture_name="atlas.terrain", padding=8, num_mip_levels=4, texture_data=tex));

    % 部屋 (初めて開いたとき建てる。0.1.0 と同じ 2 段)
    n = numel(V); x1 = 2 * n + 2;
    vals = ["crs/tick", "crs/v" + compose("%02d", (1:n)')'];
    writeText(fullfile(bp, "functions", "tick.json"), jsonencode(struct(values=vals)));
    writeText(fullfile(bp, "functions", "crs", "tick.mcfunction"), join([ ...
        "execute unless score init crs matches 1 run function crs/init"
        "execute if score init crs matches 1 unless score built crs matches 1 run scoreboard players add wait crs 1"
        "execute if score init crs matches 1 unless score built crs matches 1 if score wait crs matches 40.. run function crs/build"], newline));
    writeText(fullfile(bp, "functions", "crs", "init.mcfunction"), join([ ...
        "scoreboard objectives add crs dummy", "scoreboard players set init crs 1", "scoreboard players set wait crs 0", ...
        sprintf("tickingarea add 0 100 0 %d 106 12 crs_probe", x1)], newline));
    b = ["scoreboard players set built crs 1", "gamerule domobspawning false", "gamerule dodaylightcycle false", ...
        "time set noon", "weather clear", ...
        sprintf("fill 0 100 0 %d 106 12 stone_bricks hollow", x1), sprintf("fill 1 100 1 %d 100 11 smooth_stone", x1 - 1), ...
        sprintf("fill 2 106 3 %d 106 3 sea_lantern", x1 - 2)];
    for i = 1:n
        x = 2 * i;
        if i == 1, blk = "stone"; else, blk = "crs:" + V(i).id; end
        writeText(fullfile(bp, "functions", "crs", sprintf("v%02d.mcfunction", i)), join([ ...
            sprintf("execute if score built crs matches 1 unless score v%02d crs matches 1 run setblock %d 102 0 %s", i, x, blk)
            sprintf("execute if score built crs matches 1 run scoreboard players set v%02d crs 1", i)], newline));
        b(end+1) = sprintf("setblock %d 101 0 gold_block", x); %#ok<AGROW>
        b(end+1) = sprintf("summon armor_stand ""%d"" %d.5 101 1.5", i, x); %#ok<AGROW>
    end
    b(end+1) = sprintf("setworldspawn %d 101 8", n + 1);
    b(end+1) = sprintf("tp @a %d 101 8 facing %d 102 0", n + 1, n + 1);     % 開いた直後は部屋が無く地面に降ろされるので、建てたら部屋へ
    writeText(fullfile(bp, "functions", "crs", "build.mcfunction"), join(b, newline));

    % level.dat
    L = crs.nbt.readLevelDat(fullfile(crs.root(), "resources", "template", "level.dat"));
    L = crs.nbt.set(L, "LevelName", 8, name);
    L = crs.nbt.set(L, "SpawnX", 3, n + 1); L = crs.nbt.set(L, "SpawnY", 3, 101); L = crs.nbt.set(L, "SpawnZ", 3, 8);
    L = crs.nbt.set(L, "Generator", 3, 2);
    L = crs.nbt.set(L, "GameType", 3, 1);                    % クリエイティブ (飛んで近くで見られる)
    if w == "A"
        L = crs.nbt.set(L, "Difficulty", 3, 0);
        L = crs.nbt.set(L, "educationFeaturesEnabled", 1, 1);
        L = crs.nbt.set(L, "texturePacksRequired", 1, 1);
        L = crs.nbt.set(L, "MinimumCompatibleClientVersion", 9, struct(et=3, items={{int32(1), int32(26), int32(0), int32(0), int32(0)}}));
    end
    crs.nbt.writeLevelDat(fullfile(wd, "level.dat"), L);
    writeText(fullfile(wd, "levelname.txt"), name);

    mc = fullfile(outDir, name + ".mcworld"); tmp = fullfile(outDir, name + ".zip");
    if isfile(tmp), delete(tmp); end
    zip(tmp, "*", wd); movefile(tmp, mc, "f");
    files(end+1) = mc; %#ok<AGROW>
end
end

function V = variants()
base = struct(id="", fmt="1.21.40", px=128, light=true, menu=true, geom=false, tex="own", empty=false);
V = repmat(base, 12, 1);
V(1).id = "stone";
for i = 2:12, V(i).id = sprintf("p%02d", i); end
V(3).tex = "stone"; V(3).px = 0;
V(4).light = false;
V(5).empty = true; V(5).px = 0;
V(6).fmt = "1.26.30"; V(6).geom = true;
V(7).fmt = "1.20.80";
V(8).geom = true;
V(9).px = 16;
V(10).menu = false;
V(11).tex = "missing"; V(11).px = 0;
V(12).fmt = "1.26.30"; V(12).geom = true; V(12).light = false;
end

function t = blockJson(v, tn)
q = '"';
desc = string(sprintf('"identifier": "crs:%s"', v.id));
if v.menu, desc = desc + ', "menu_category": {"category": "none"}'; end
c = strings(0, 1);
if ~v.empty
    switch v.tex
        case "own", tx = tn;
        case "stone", tx = "stone";
        otherwise, tx = "crs_no_such_texture";
    end
    c(end+1) = sprintf('"minecraft:material_instances": {"*": {"texture": "%s", "render_method": "opaque"}}', tx);
    if v.geom, c(end+1) = '"minecraft:geometry": "minecraft:geometry.full_block"'; end
    if v.light
        c(end+1) = '"minecraft:light_emission": 15';
        c(end+1) = '"minecraft:destructible_by_mining": false';
    end
end
if isempty(c), cs = ""; else, cs = join(c, ", "); end
t = sprintf('{\n  "format_version": %s%s%s,\n  "minecraft:block": {\n    "description": {%s},\n    "components": {%s}\n  }\n}\n', ...
    q, v.fmt, q, desc, cs);
end

function I = numberTile(k, px)
% 番号を大きく書いた絵 (色は番号ごとに変える)
cols = [lines(7); 0.6 0.2 0.6; 0.2 0.6 0.6; 0.6 0.6 0.2; 0.3 0.3 0.8; 0.8 0.3 0.3];
f = figure(Visible="off", Units="pixels", Position=[0 0 256 256], Color=cols(k, :));
ax = axes(f, Position=[0 0 1 1], Visible="off", XLim=[0 1], YLim=[0 1]);
text(ax, 0.5, 0.5, string(k), FontSize=110, FontWeight="bold", Color="w", HorizontalAlignment="center");
fr = getframe(f); close(f);
I = imresize(fr.cdata, [px px]);
end

function writeText(file, t)
fid = fopen(file, "w", "n", "UTF-8"); fprintf(fid, "%s", t); fclose(fid);   % 改行は \n のまま (Windows でも)
end

function writeJson(file, v)
writeText(file, jsonencode(v, PrettyPrint=true));
end

function u = uuid()
h = lower(dec2hex(randi([0 15], 1, 32)))';
h(13) = '4'; h(17) = lower(dec2hex(8 + randi([0 3])));
u = string([h(1:8) '-' h(9:12) '-' h(13:16) '-' h(17:20) '-' h(21:32)]);
end
