classdef World < handle
    % WORLD  書き出したワールドを読んで、Minecraft (統合版) の代わりに中で動かしてみる (プレビュー・確かめ用)
    %
    %   W = crs.World(world)              % world: 書き出したフォルダか .mcworld
    %   W.Issues                          % 見つかった問題 (表: Level・Where・Message)。Level は "エラー"・"注意"・"情報"
    %   W.Rooms                           % 部屋 (NPC ごと): npc・comp・box・arrive (着く所と向き)
    %   W.Routes                          % 会話のボタンの行き先 (表)
    %   W.exec("/tp @initiator 7 101 10") % 命令を 1 つ動かす (プレビューの窓で会話のボタンを押したとき)
    %
    %   真似るもの: 関数 (tick.json から毎 tick)・scoreboard・execute if/unless score … run・function・tickingarea add・
    %   fill・setblock・summon npc・tag・dialogue change/open・setworldspawn・tp・title・playsound。
    %   確かめて分かった統合版の決まりも真似る:
    %     ・独自のブロックに minecraft:geometry が無いと、クライアントは「?」(不明なブロック) にする (2026-12-21)。
    %       format_version が 1.26.30 以上だと公式サーバーもブロックを捨てるので、それを置く関数は読み込まれない
    %     ・関数の 1 行でも読めない (知らない命令・知らないブロック) と、その関数はまるごと読み込まれない
    %     ・tickingarea add と同じ tick では、まだその場所が読み込まれておらず、ブロックを置けない
    %     ・fill は 32768 ブロックまで、ticking area は 1 つ 100 チャンクまで
    %   本物の描き方 (光・影・ブロックの模様) は分からないので、見た目は近い絵 (標準のブロックは色と簡単な模様だけ)。

    properties (SetAccess = private)
        Dir string = ""                 % ワールドのフォルダ
        Name string = ""                % ワールドの名前 (level.dat)
        GameType double = NaN
        Spawn double = [0 0 0]          % level.dat の出現地点 (setworldspawn で変わる)
        Defs struct = struct("id", {}, "file", {}, "tex", {}, "texFile", {}, "img", {}, "hasGeom", {}, "format", {}, "serverOk", {}, "front", {}, "backImg", {})
        Palette string = "air"          % Grid の番号 → ブロックの名前 (1 = air)
        Grid uint16 = uint16([])        % (x, y, z) のブロック (Palette の番号)
        Origin double = [0 0 0]         % Grid(1,1,1) の座標
        Npcs struct = struct("pos", {}, "tags", {}, "scene", {}, "tick", {}, "type", {})
        NpcTypes string = "npc"         % 話せるエンティティ (標準の npc と、パックの minecraft:npc を持つ独自のエンティティ)
        NpcSkins = dictionary(string.empty, {})   % 独自のエンティティの姿 (type → {img・alpha (絵) と quads (crs.entityQuads の四角)})
        Scenes struct = struct("tag", {}, "npc", {}, "text", {}, "open", {}, "buttons", {}, "file", {})
        Sounds struct = struct("id", {}, "file", {}, "exists", {})
        Functions struct = struct("name", {}, "lines", {}, "broken", {}, "why", {})
        TickFns string = strings(1, 0)
        Player struct = struct("pos", [0 0 0], "look", [NaN NaN NaN])
        Tick double = 0
        BuildTick double = NaN          % 初めてブロックが置かれた tick
        Issues table = table(strings(0, 1), strings(0, 1), strings(0, 1), VariableNames=["Level", "Where", "Message"])
        Rooms struct = struct("npc", {}, "comp", {}, "box", {}, "arrive", {}, "scene", {}, "board", {}, "door", {}, "base", {})   % door: 建物の入口の NPC の番号 (0 = 無し)、base: 建物の最初の部屋 (続きの部屋 tag crs_inK。ほかは自分)
        NpcRoom double = []             % NPC の番号 → 地点 (部屋) の番号 (入口の NPC はその地点)
        Layout string = "rooms"         % "rooms" (閉じた部屋) か "map" (地図の上の地点)
        Chat string = strings(0, 1)     % tellraw で出した文 (ヒント)
        LastTick double = NaN           % 最後にブロックが置かれた tick
        Routes table = table()
        Comp double = []                % 空気のつながり (0 = ブロック、-1 = 外につながる空気)
        Titles string = strings(0, 1)   % 出した title (プレビューの窓が読む)
        Played string = strings(0, 1)   % 鳴らした音
        OpenScene string = ""           % dialogue open で開いた場面
        Log string = strings(0, 1)      % 動かした命令
    end

    properties (Access = private)
        TempDir string = ""
        Bp string = ""
        Rp string = ""
        Scores = dictionary(string.empty, double.empty)
        Objectives string = strings(0, 1)
        Areas double = zeros(0, 6)
        Pending double = zeros(0, 6)
        Depth double = 0
        Warned string = strings(0, 1)
        TexCache = dictionary(string.empty, {})
        DefIdx = dictionary(string.empty, double.empty)   % ブロックの id → Defs の番号 (毎回 Defs を頭から探すと、56 地点の地図で数分かかった)
    end

    properties (Constant)
        EyeHeight = 1.62
        % 統合版の命令 (この一覧に無い命令が関数にあると、その関数はまるごと読み込まれない)
        Commands = ["ability" "agent" "alwaysday" "camera" "camerashake" "classroommode" "clear" "clearspawnpoint" "clone" ...
            "code" "connect" "damage" "daylock" "deop" "dialogue" "difficulty" "effect" "enchant" "event" "execute" "fill" ...
            "fog" "function" "gamemode" "gamerule" "gametest" "give" "help" "hud" "immutableworld" "inputpermission" "kick" ...
            "kill" "list" "locate" "loot" "me" "mobevent" "msg" "music" "op" "particle" "place" "playanimation" "playsound" ...
            "recipe" "reload" "replaceitem" "ride" "say" "schedule" "scoreboard" "script" "scriptevent" "setblock" ...
            "setmaxplayers" "setworldspawn" "spawnpoint" "spreadplayers" "stopsound" "structure" "summon" "tag" "teleport" ...
            "tell" "tellraw" "testfor" "testforblock" "testforblocks" "tickingarea" "time" "title" "titleraw" ...
            "toggledownfall" "tp" "transfer" "w" "wb" "weather" "worldbuilder" "wsserver" "xp"]
        % 統合版の公式サーバー (1.26.30.5) で置けると確かめた標準のブロック。これに無いブロックは「注意」
        KnownBlocks = ["air", "stone_bricks", "smooth_stone", "sea_lantern", "stone", "dirt", "grass_block", "grass_path", ...
            "gray_concrete", "white_concrete", "light_gray_concrete", "water", "oak_fence", "barrier", "gold_block", ...
            "bookshelf", "oak_planks", "spruce_planks", "birch_planks", "dark_oak_planks", "quartz_block", "smooth_quartz", ...
            "prismarine", "dark_prismarine", "sandstone", "smooth_sandstone", "deepslate_bricks", "polished_deepslate", ...
            "polished_blackstone_bricks", "polished_blackstone", "mossy_stone_bricks", "moss_block", "brick_block", ...
            "end_bricks", "purpur_block", "copper_block", "cut_copper", "amethyst_block", "calcite", "nether_brick", ...
            "red_nether_brick", "glowstone", "shroomlight", "ochre_froglight", "verdant_froglight", "pearlescent_froglight", ...
            "yellow_wool", "beacon", "iron_block", "polished_andesite", "light_blue_stained_glass"]   % 光の柱 (2026-12-23)。部屋の雰囲気 (crs.themes) と金の帽子 (@trophy) のブロックも (2026-12-22 に公式サーバーで確かめた)
        % 統合版に無いと分かったブロック (Java 版の名前など) → 正しい名前
        WrongBlocks = dictionary("dirt_path", "grass_path")
        % 真似ずに飛ばしてよい命令 (見た目・行き先に関わらない)
        Ignored = ["gamerule" "time" "weather" "say" "tell" "tellraw" "msg" "w" "me" "stopsound" "music" "difficulty" ...
            "alwaysday" "daylock" "hud" "fog" "particle" "camerashake" "effect" "clear" "give" "kill" "inputpermission" "gamemode"]
    end

    methods
        function obj = World(world, opts)
            arguments
                world (1, 1) string
                opts.Ticks (1, 1) double = 200          % 動かす tick (20 tick = 1 秒)
            end
            if isfile(world)
                obj.TempDir = string(tempname); unzip(world, obj.TempDir); obj.Dir = obj.TempDir;
            elseif isfolder(world)
                obj.Dir = world;
            else
                error("crs:world", "ワールドがありません: %s", world);
            end
            obj.loadLevel();
            obj.loadPacks();
            obj.loadEntities();
            obj.loadBlocks();
            obj.loadDialogue();
            obj.loadSounds();
            obj.loadFunctions();
            obj.makeGrid();
            obj.Player.pos = obj.Spawn + [0.5 0 0.5];
            obj.run(opts.Ticks);
            obj.analyze();
        end

        function setPlayer(obj, pos, look)
            % 人の位置と向く所 (プレビューの窓で歩いたとき)
            obj.Player = struct(pos=pos, look=look);
        end

        function t = takeScene(obj)
            % dialogue open で開いた場面を受け取って空にする (プレビューの窓)
            t = obj.OpenScene; obj.OpenScene = "";
        end

        function delete(obj)
            if strlength(obj.TempDir) > 0 && isfolder(obj.TempDir), rmdir(obj.TempDir, "s"); end
        end

        function run(obj, nTicks)
            % tick.json の関数を nTicks 回動かす
            for t = 1:nTicks
                obj.Tick = obj.Tick + 1;
                obj.Areas = [obj.Areas; obj.Pending]; obj.Pending = zeros(0, 6);   % 前の tick に足した場所が読み込まれる
                for f = obj.TickFns, obj.callFunction(f, "tick"); end
            end
        end

        function ok = exec(obj, cmd, where)
            % 命令を 1 つ動かす。where: 問題を書くときの場所 (既定 "命令")
            if nargin < 3, where = "命令"; end
            cmd = strtrim(string(cmd));
            if startsWith(cmd, "/"), cmd = extractAfter(cmd, 1); end
            ok = true;
            if strlength(cmd) == 0 || startsWith(cmd, "#"), return; end
            obj.Log(end+1, 1) = cmd;
            t = split(cmd)';
            name = lower(t(1));
            try
                switch name
                    case "scoreboard", ok = obj.cmdScoreboard(t, where);
                    case "execute", ok = obj.cmdExecute(t, where);
                    case "function", ok = obj.callFunction(t(2), where);
                    case "tickingarea", ok = obj.cmdTickingArea(t, where);
                    case "fill", ok = obj.cmdFill(t, where);
                    case "setblock", ok = obj.cmdSetblock(t, where);
                    case "summon", ok = obj.cmdSummon(t, where);
                    case "tag", ok = obj.cmdTag(t, where);
                    case "dialogue", ok = obj.cmdDialogue(t, where);
                    case "setworldspawn", obj.Spawn = obj.coords(t(2:4), false);
                    case {"tp", "teleport"}, ok = obj.cmdTp(t, where);
                    case {"title", "titleraw"}
                        if numel(t) >= 4, obj.Titles(end+1, 1) = t(3) + ": " + strjoin(t(4:end), " "); end
                    case "tellraw"
                        j = jsondecode(char(strjoin(t(3:end), " ")));
                        r = j.rawtext; if ~iscell(r), r = num2cell(r); end
                        obj.Chat(end+1, 1) = strjoin(cellfun(@(e) string(e.text), r), "");
                    case "playsound"
                        obj.Played(end+1, 1) = t(2);
                        if startsWith(t(2), "crs") && ~any(string({obj.Sounds.id}) == t(2))
                            obj.issue("エラー", where, "音 " + t(2) + " が sound_definitions.json にありません");
                        end
                    case cellstr(obj.Ignored)
                    otherwise
                        obj.issueOnce("情報", where, "プレビューは「" + name + "」を真似ません (飛ばしました)");
                end
            catch e
                obj.issue("注意", where, "プレビューが読めない命令: " + cmd + " (" + e.message + ")");
                ok = false;
            end
        end

        function b = blockAt(obj, p)
            % 座標 p のブロックの名前 (Grid の外は air)
            i = floor(p) - obj.Origin + 1;
            if any(i < 1) || any(i > size(obj.Grid, 1:3)), b = "air"; return; end
            b = obj.Palette(obj.Grid(i(1), i(2), i(3)));
        end

        function c = compAt(obj, p)
            % 座標 p の空気のつながりの番号 (0 = ブロック、-1 = 外)
            i = floor(p) - obj.Origin + 1;
            if any(i < 1) || any(i > size(obj.Grid, 1:3)), c = -1; return; end
            c = obj.Comp(i(1), i(2), i(3));
        end

        function k = roomAt(obj, p)
            % 座標 p がある部屋の番号 (0 = どの部屋でもない)。地図のワールドでは、12 ブロック以内で一番近い地点
            k = 0;
            if obj.Layout == "map"
                if isempty(obj.Npcs), return; end
                P = vertcat(obj.Npcs.pos);
                d = max(abs(P(:, 1) - p(1)), abs(P(:, 3) - p(3))); d(abs(P(:, 2) - p(2)) > 4) = Inf;
                [m, i] = min(d);
                if m <= 12
                    k = i; if numel(obj.NpcRoom) >= i && obj.NpcRoom(i) > 0, k = obj.NpcRoom(i); end
                end
                return
            end
            c = obj.compAt(p);
            if c <= 0, return; end
            k = find([obj.Rooms.comp] == c, 1); if isempty(k), k = 0; end
        end

        function tf = isSolid(obj, p)
            % 座標 p のブロックが人を通さないか (空気・水・光のブロック以外)
            tf = obj.solid(p);
        end

        function s = scene(obj, tag)
            i = find(string({obj.Scenes.tag}) == tag, 1);
            if isempty(i), s = []; else, s = obj.Scenes(i); end
        end

        function img = texture(obj, name, T)
            % ブロックの面の絵 (T×T×3 の uint8)。独自のブロックは絵のファイル、標準のブロックは色と模様
            key = name + "@" + T;
            if isKey(obj.TexCache, key), img = obj.TexCache{key}; return; end
            i = obj.defIndex(name);
            if ~isempty(i)
                d = obj.Defs(i);
                if ~d.hasGeom, img = crs.World.questionTexture(T);
                elseif isempty(d.img), img = crs.World.missingTexture(T);
                else, img = crs.World.resizeTo(d.img, T);
                end
            elseif contains(name, ":") && ~startsWith(name, "minecraft:")
                img = crs.World.questionTexture(T);                 % 定義の無い独自のブロック
            else
                img = crs.World.vanillaTexture(name, T);
            end
            obj.TexCache{key} = img;
        end

        function [f, back] = faceInfo(obj, name, T)
            % 絵が表の面だけのブロック: f = 表の面 (crs.Render.Dirs の行、0 = 全部の面が同じ)、back = ほかの面の絵 (T×T×3)
            f = 0; back = [];
            i = obj.defIndex(name);
            if isempty(i) || obj.Defs(i).front == 0, return; end
            f = obj.Defs(i).front;
            if ~isempty(obj.Defs(i).backImg), back = crs.World.resizeTo(obj.Defs(i).backImg, T); else, back = crs.World.vanillaTexture("stone_bricks", T); end
        end

        function tf = visible(obj, name)
            tf = ~ismember(name, ["air", "barrier", "light_block", "structure_void"]);
        end
    end

    % ---------------------------------------------------------------- 読み込み
    methods (Access = private)
        function loadLevel(obj)
            f = fullfile(obj.Dir, "level.dat");
            if ~isfile(f), obj.issue("エラー", "level.dat", "level.dat がありません (.mcworld の一番上に要る)"); return; end
            L = crs.nbt.readLevelDat(f);
            obj.Name = string(crs.nbt.get(L, "LevelName"));
            obj.GameType = double(crs.nbt.get(L, "GameType"));
            obj.Spawn = double([crs.nbt.get(L, "SpawnX"), crs.nbt.get(L, "SpawnY"), crs.nbt.get(L, "SpawnZ")]);
        end

        function loadPacks(obj)
            obj.Bp = obj.findPack("world_behavior_packs.json", "behavior_packs");
            obj.Rp = obj.findPack("world_resource_packs.json", "resource_packs");
        end

        function p = findPack(obj, listFile, sub)
            p = "";
            f = fullfile(obj.Dir, listFile);
            if ~isfile(f), obj.issue("エラー", listFile, listFile + " がありません (パックが有効にならない)"); return; end
            L = jsondecode(fileread(f));
            if iscell(L), L = [L{:}]; end
            for e = L(:)'
                ds = dir(fullfile(obj.Dir, sub, "*", "manifest.json"));
                hit = "";
                for d = ds'
                    m = jsondecode(fileread(fullfile(d.folder, d.name)));
                    if string(m.header.uuid) == string(e.pack_id), hit = string(d.folder); end
                end
                if strlength(hit) == 0
                    obj.issue("エラー", listFile, "パック " + e.pack_id + " が " + sub + " にありません");
                elseif strlength(p) == 0
                    p = hit;
                end
            end
        end

        function loadEntities(obj)
            % 独自のエンティティ (behavior_packs/*/entities)。minecraft:npc を持つものは話せる NPC。
            % 見た目 (resource_packs の entity・geometry・絵) が無いと、ゲームでは見えない
            if strlength(obj.Bp) == 0, return; end
            for f = dir(fullfile(obj.Bp, "entities", "*.json"))'
                where = "エンティティ " + f.name;
                try
                    e = jsondecode(fileread(fullfile(f.folder, f.name)));
                    d = e.minecraft_entity; id = string(d.description.identifier);
                catch
                    obj.issue("エラー", where, "エンティティの定義を読めません"); continue
                end
                if ~isfield(d, "components") || ~isfield(d.components, "minecraft_npc"), continue; end
                if isfield(d.components, "minecraft_damage_sensor")              % deals_damage は文字 ("no" など)。真偽値は読めない (公式サーバーで判明)
                    tr = d.components.minecraft_damage_sensor.triggers;
                    if iscell(tr), tr = [tr{:}]; end
                    if any(arrayfun(@(x) isfield(x, "deals_damage") && islogical(x.deals_damage), tr))
                        obj.issue("エラー", where, "minecraft:damage_sensor の deals_damage は文字 (""no"" など) にしてください (真偽値は読めない)");
                    end
                end
                obj.NpcTypes(end+1) = id;
                ok = false;
                if strlength(obj.Rp) > 0
                    for g = dir(fullfile(obj.Rp, "entity", "*.json"))'
                        c = jsondecode(fileread(fullfile(g.folder, g.name))); c = c.minecraft_client_entity.description;
                        if string(c.identifier) ~= id, continue; end
                        tf = fullfile(obj.Rp, string(c.textures.default) + ".png");
                        geo = string(c.geometry.default); hasGeo = false; theGeo = [];
                        for m = dir(fullfile(obj.Rp, "models", "entity", "*.json"))'
                            G = jsondecode(fileread(fullfile(m.folder, m.name))); G = G.minecraft_geometry;
                            if ~iscell(G), G = num2cell(G); end
                            hit = find(cellfun(@(x) string(x.description.identifier) == geo, G), 1);
                            if ~isempty(hit), hasGeo = true; theGeo = G{hit}; end
                        end
                        if ~isfile(tf), obj.issue("注意", where, id + " の絵 " + c.textures.default + ".png がありません (ゲームでは見えない)");
                        elseif ~hasGeo, obj.issue("注意", where, id + " の形 " + geo + " がありません (ゲームでは見えない)");
                        else
                            [im, ~, al] = imread(tf); ok = true;
                            quads = crs.entityQuads(theGeo, al > 0);   % 形 (箱) を、絵を貼った四角の並びに
                            obj.NpcSkins(id) = {struct(img=im, alpha=al, quads=quads)};
                        end
                    end
                end
                if ~ok && ~isKey(obj.NpcSkins, id), obj.issueOnce("注意", where, id + " の見た目 (resource_packs の entity) がありません (ゲームでは見えない)"); end
            end
        end

        function loadBlocks(obj)
            if strlength(obj.Bp) == 0, return; end
            tt = struct();
            if strlength(obj.Rp) > 0
                f = fullfile(obj.Rp, "textures", "terrain_texture.json");
                if isfile(f), t = jsondecode(fileread(f)); tt = t.texture_data; end
            end
            fs = dir(fullfile(obj.Bp, "blocks", "**", "*.json"));
            defs = obj.Defs;
            for f = fs'
                file = string(fullfile(f.folder, f.name));
                j = jsondecode(fileread(file));
                if ~isfield(j, "minecraft_block"), continue; end
                b = j.minecraft_block;
                d = struct(id=string(b.description.identifier), file=file, tex="", texFile="", img=[], hasGeom=false, ...
                    format=string(j.format_version), serverOk=true, front=0, backImg=[]);
                c = struct(); if isfield(b, "components"), c = b.components; end
                d.hasGeom = isfield(c, "minecraft_geometry");
                where = "ブロック " + d.id;
                if ~d.hasGeom
                    if crs.World.verAtLeast(d.format, [1 26 30])
                        d.serverOk = false;
                        obj.issue("エラー", where, "minecraft:geometry がありません。format " + d.format + ...
                            " では公式サーバーもブロックを捨て、これを置く関数はまるごと動きません");
                    else
                        obj.issue("エラー", where, "minecraft:geometry がありません。統合版のクライアントは「?」にします");
                    end
                end
                if isfield(c, "minecraft_material_instances")
                    mi = c.minecraft_material_instances; fn = fieldnames(mi);
                    if ~isempty(fn) && isfield(mi.(fn{1}), "texture"), d.tex = string(mi.(fn{1}).texture); end
                    % 絵が 1 つの面だけ (表) で、ほかの面 ("*") は別の絵: 表の面の番号 (crs.Render.Dirs の行) と裏の絵
                    faces = ["east", "west", "up", "down", "south", "north"];
                    hit = find(ismember(faces, string(fn)), 1);
                    if ~isempty(hit) && isfield(mi.(faces(hit)), "texture")
                        d.tex = string(mi.(faces(hit)).texture); d.front = hit;
                        star = setdiff(string(fn), faces);
                        if ~isempty(star) && isfield(mi.(star(1)), "texture")
                            [d.backImg, ~] = obj.readTex(tt, string(mi.(star(1)).texture), where);
                        end
                    end
                end
                if strlength(d.tex) > 0, [d.img, d.texFile] = obj.readTex(tt, d.tex, where); end
                defs(end+1) = d; %#ok<AGROW>
            end
            obj.Defs = defs;
            if ~isempty(defs), ids = string({defs.id}); [~, first] = unique(ids, "first"); obj.DefIdx = dictionary(ids(first), first(:)'); end
        end

        function [img, texFile] = readTex(obj, tt, tex, where)
            % terrain_texture.json の名前 tex の絵を読む (無ければ注意を出して空)
            img = []; texFile = "";
            key = matlab.lang.makeValidName(tex);
            if ~isfield(tt, key), obj.issue("エラー", where, "terrain_texture.json に絵 " + tex + " がありません"); return; end
            p = tt.(key).textures; if iscell(p), p = p{1}; end
            if isstruct(p), p = p(1).path; end
            p = string(p);
            for ext = [".png", ".tga", ".jpg"]
                cand = fullfile(obj.Rp, p + ext);
                if isfile(cand), texFile = cand; break; end
            end
            if strlength(texFile) == 0
                obj.issue("エラー", where, "絵のファイルがありません: " + p + ".png");
            elseif endsWith(texFile, ".tga")
                obj.issue("情報", where, "絵が .tga なので、プレビューでは描けません");
            else
                [im, map] = imread(texFile);
                if ~isempty(map), im = ind2rgb(im, map); end
                if isfloat(im), im = uint8(im * 255); end
                if size(im, 3) == 1, im = repmat(im, 1, 1, 3); end
                img = im(:, :, 1:3);
            end
        end

        function loadDialogue(obj)
            if strlength(obj.Bp) == 0, return; end
            fs = dir(fullfile(obj.Bp, "dialogue", "**", "*.json"));
            sc = obj.Scenes;
            for f = fs'
                file = string(fullfile(f.folder, f.name));
                j = jsondecode(fileread(file));
                if ~isfield(j, "minecraft_npc_dialogue"), continue; end
                ss = j.minecraft_npc_dialogue.scenes; if ~iscell(ss), ss = num2cell(ss); end
                for i = 1:numel(ss)
                    s = ss{i};
                    e = struct(tag=string(s.scene_tag), npc=rawText(getf(s, "npc_name", "")), text=rawText(getf(s, "text", "")), ...
                        open=strs(getf(s, "on_open_commands", {})), buttons=struct("name", {}, "cmds", {}), file=file);
                    bs = getf(s, "buttons", {}); if ~iscell(bs), bs = num2cell(bs); end
                    for b = bs(:)'
                        e.buttons(end+1) = struct(name=rawText(b{1}.name), cmds=strs(getf(b{1}, "commands", {})));
                    end
                    if numel(e.buttons) > 6
                        obj.issue("注意", "場面 " + e.tag, "ボタンが " + numel(e.buttons) + " 個あります (統合版の会話の画面は 6 個まで)");
                    end
                    if any(string({sc.tag}) == e.tag), obj.issue("エラー", "場面 " + e.tag, "同じ名前の場面が 2 つあります"); end
                    sc(end+1) = e; %#ok<AGROW>
                end
            end
            obj.Scenes = sc;
        end

        function loadSounds(obj)
            if strlength(obj.Rp) == 0, return; end
            f = fullfile(obj.Rp, "sounds", "sound_definitions.json");
            if ~isfile(f), return; end
            txt = fileread(f);
            j = jsondecode(txt);
            if ~isfield(j, "sound_definitions"), return; end
            % jsondecode は crs.s1 を crs_s1 にするので、元の名前は文字から拾う
            ids = string(regexp(txt, '"([^"]+)"\s*:\s*\{', "tokens"));
            ids = ids(ids ~= "sound_definitions");
            for id = ids(:)'
                key = matlab.lang.makeValidName(id);
                if ~isfield(j.sound_definitions, key), continue; end
                s = j.sound_definitions.(key).sounds; if iscell(s), s = s{1}; end
                if isstruct(s), s = s(1).name; end
                file = ""; ok = false;
                for ext = [".ogg", ".wav", ".fsb"]
                    cand = fullfile(obj.Rp, string(s) + ext);
                    if isfile(cand), file = cand; ok = true; break; end
                end
                if ~ok, obj.issue("エラー", "音 " + id, "音のファイルがありません: " + s + ".ogg"); end
                obj.Sounds(end+1) = struct(id=id, file=file, exists=ok);
            end
        end

        function loadFunctions(obj)
            if strlength(obj.Bp) == 0, return; end
            root = fullfile(obj.Bp, "functions");
            fs = dir(fullfile(root, "**", "*.mcfunction"));
            for f = fs'
                rel = extractAfter(string(fullfile(f.folder, f.name)), strlength(root) + 1);
                name = replace(extractBefore(rel, strlength(rel) - strlength(".mcfunction") + 1), "\", "/");
                lines = readlines(fullfile(f.folder, f.name), Encoding="UTF-8");
                lines = strip(erase(lines, char(13)));
                obj.Functions(end+1) = struct(name=name, lines=lines, broken=false, why="");
            end
            for i = 1:numel(obj.Functions)
                for n = 1:numel(obj.Functions(i).lines)
                    why = obj.checkLine(obj.Functions(i).lines(n));
                    if strlength(why) > 0
                        obj.Functions(i).broken = true;
                        obj.Functions(i).why = sprintf("%d 行目: %s", n, why);
                        obj.issue("エラー", "関数 " + obj.Functions(i).name, obj.Functions(i).why + ...
                            " → この関数はまるごと読み込まれません");
                        break
                    end
                end
            end
            tj = fullfile(root, "tick.json");
            if isfile(tj)
                v = jsondecode(fileread(tj)); obj.TickFns = string(v.values(:))';
            else
                obj.issue("注意", "functions", "tick.json がありません (部屋を作る関数が動きません)");
            end
        end

        function why = checkLine(obj, line)
            % 統合版が関数を読み込むときに通らない行か (理由。通るなら "")
            why = "";
            if strlength(line) == 0 || startsWith(line, "#"), return; end
            t = split(line)';
            name = lower(erase(t(1), "/"));
            if ~ismember(name, obj.Commands), why = "知らない命令「" + name + "」"; return; end
            switch name
                case "execute"
                    r = find(t == "run", 1);
                    if ~isempty(r) && r < numel(t), why = obj.checkLine(strjoin(t(r+1:end), " ")); end
                case "fill", if numel(t) >= 8, why = obj.checkBlock(t(8)); end
                case "setblock", if numel(t) >= 5, why = obj.checkBlock(t(5)); end
                case "summon"
                    if numel(t) >= 2 && contains(t(2), ":") && ~startsWith(t(2), "minecraft:") && ~ismember(t(2), obj.NpcTypes)
                        why = "定義の無いエンティティ " + t(2);
                    elseif numel(t) >= 6 && isnan(str2double(erase(t(6), ["~", "^"]))) && ~ismember(t(6), ["~", "^"]) && ~isnan(str2double(t(3)))
                        why = "summon の出来事 (" + t(6) + ") の前に向き (yRot xRot) が要ります";   % 1.26.30 の公式サーバーで判明
                    end
                case "function"
                    if numel(t) >= 2 && ~any(string({obj.Functions.name}) == t(2)), why = "関数 " + t(2) + " がありません"; end
            end
        end

        function i = defIndex(obj, name)
            % ブロックの id の Defs の番号 (無ければ [])
            i = [];
            if isConfigured(obj.DefIdx) && isKey(obj.DefIdx, string(name)), i = obj.DefIdx(string(name)); end
        end

        function why = checkBlock(obj, b)
            why = "";
            b = regexprep(b, "\[.*$", "");
            v = regexprep(b, "^minecraft:", "");
            if isKey(obj.WrongBlocks, v), why = "統合版に無いブロック " + v + " (統合版では " + obj.WrongBlocks(v) + ")"; return; end
            if ~contains(v, ":") && ~ismember(v, obj.KnownBlocks)
                obj.issueOnce("注意", "ブロック " + v, "公式サーバーで確かめていないブロックです (統合版に無いと、その関数がまるごと動きません)");
            end
            if contains(b, ":") && ~startsWith(b, "minecraft:")
                i = obj.defIndex(b);
                if isempty(i), why = "知らないブロック " + b;
                elseif ~obj.Defs(i).serverOk, why = "サーバーが捨てたブロック " + b + " (geometry が無い)";
                end
            end
        end

        function makeGrid(obj)
            % 置かれうる場所の範囲 (fill・setblock・summon・tp の座標) から Grid を作る
            L = vertcat(obj.Functions.lines);
            for s = obj.Scenes, L = [L; s.open(:); vertcat(s.buttons.cmds)]; end %#ok<AGROW>
            L = string(L(:));
            P = zeros(0, 3);
            tok = regexp(L, '(?:^|\s)/?(?:fill|setblock|summon \w+|tp @\w+|tickingarea add|setworldspawn)((?:\s+-?[\d.]+){3,6})', "tokens");
            for i = 1:numel(tok)
                for k = 1:numel(tok{i})
                    v = str2double(split(strtrim(string(tok{i}{k}))))';
                    P = [P; v(1:3)]; %#ok<AGROW>
                    if numel(v) == 6, P = [P; v(4:6)]; end %#ok<AGROW>
                end
            end
            if any(contains(L, "~")) || any(contains(L, "^"))
                obj.issue("情報", "関数", "相対座標 (~ ^) はプレビューの範囲の計算に入れていません");
            end
            P = [P; obj.Spawn];
            lo = floor(min(P, [], 1)) - 2; hi = floor(max(P, [], 1)) + 2;
            obj.Origin = lo;
            obj.Grid = ones(hi - lo + 1, "uint16");
        end
    end

    % ---------------------------------------------------------------- 命令
    methods (Access = private)
        function ok = callFunction(obj, name, where)
            ok = false;
            i = find(string({obj.Functions.name}) == name, 1);
            if isempty(i), obj.issueOnce("エラー", where, "関数 " + name + " がありません"); return; end
            f = obj.Functions(i);
            if f.broken, obj.issueOnce("エラー", "関数 " + name, "読み込まれていない関数を呼びました (何も起きません)"); return; end
            if obj.Depth > 50, obj.issueOnce("エラー", "関数 " + name, "関数の呼び出しが深すぎます"); return; end
            obj.Depth = obj.Depth + 1; c = onCleanup(@() obj.leave());
            for n = 1:numel(f.lines)
                obj.exec(f.lines(n), sprintf("関数 %s %d 行目", name, n));
            end
            ok = true;
        end

        function leave(obj), obj.Depth = obj.Depth - 1; end

        function ok = cmdScoreboard(obj, t, where)
            ok = true;
            if t(2) == "objectives" && t(3) == "add"
                obj.Objectives = union(obj.Objectives, t(4));
            elseif t(2) == "players" && ismember(t(3), ["set", "add", "remove"])
                if ~ismember(t(5), obj.Objectives), obj.issue("エラー", where, "スコアの項目 " + t(5) + " がありません"); ok = false; return; end
                k = t(4) + "|" + t(5); v = str2double(t(6)); old = 0;
                if isKey(obj.Scores, k), old = obj.Scores(k); end
                switch t(3)
                    case "set", obj.Scores(k) = v;
                    case "add", obj.Scores(k) = old + v;
                    case "remove", obj.Scores(k) = old - v;
                end
            else
                obj.issueOnce("情報", where, "プレビューは scoreboard " + t(2) + " " + t(3) + " を真似ません");
            end
        end

        function ok = cmdExecute(obj, t, where)
            i = 2;
            while i <= numel(t)
                switch t(i)
                    case {"if", "unless"}
                        if t(i+1) ~= "score" || t(i+4) ~= "matches"
                            obj.issueOnce("情報", where, "プレビューは execute " + t(i) + " " + t(i+1) + " を真似ません"); ok = false; return;
                        end
                        k = t(i+2) + "|" + t(i+3);
                        has = isKey(obj.Scores, k);
                        m = has && crs.World.inRange(obj.Scores(k), t(i+5));
                        if (t(i) == "if") ~= m, ok = false; return; end
                        i = i + 6;
                    case "run"
                        ok = obj.exec(strjoin(t(i+1:end), " "), where); return;
                    otherwise
                        obj.issueOnce("情報", where, "プレビューは execute " + t(i) + " を真似ません"); ok = false; return;
                end
            end
            ok = true;
        end

        function ok = cmdTickingArea(obj, t, where)
            ok = true;
            if t(2) ~= "add" || t(3) == "circle"
                obj.issueOnce("情報", where, "プレビューは tickingarea " + t(2) + " " + t(3) + " を真似ません"); return;
            end
            a = obj.coords(t(3:8), false);
            a = [min(a([1 2 3]), a([4 5 6])), max(a([1 2 3]), a([4 5 6]))];
            nch = (floor(a(4) / 16) - floor(a(1) / 16) + 1) * (floor(a(6) / 16) - floor(a(3) / 16) + 1);
            if nch > 100
                obj.issue("エラー", where, sprintf("ticking area が %d チャンクあります (100 まで)", nch)); ok = false; return;
            end
            if size(obj.Areas, 1) + size(obj.Pending, 1) >= 10
                obj.issue("エラー", where, "ticking area は 10 個まで"); ok = false; return;
            end
            obj.Pending(end+1, :) = a;
        end

        function ok = canPlace(obj, a, where)
            % a = [x1 y1 z1 x2 y2 z2]: 読み込まれている場所か
            ok = true;
            [cx, cz] = meshgrid(floor(a(1) / 16):floor(a(4) / 16), floor(a(3) / 16):floor(a(6) / 16));
            need = [cx(:), cz(:)];
            if covers(obj.Areas, need), return; end
            if covers([obj.Areas; obj.Pending], need)
                obj.issue("エラー", where, "tickingarea add と同じ tick に置いています。まだ読み込まれていないので置けません " + ...
                    "(Cannot place block outside of the world)");
                ok = false; return;
            end
            p = obj.Player.pos;                                   % 人のまわりは読み込まれている (ここでは 4 チャンク)
            if all(abs(need(:, 1) - floor(p(1) / 16)) <= 4 & abs(need(:, 2) - floor(p(3) / 16)) <= 4), return; end
            obj.issueOnce("注意", where, "ticking area の外に置いています (人が近くにいないと置けません)");
        end

        function ok = cmdFill(obj, t, where)
            a = obj.coords(t(2:7), false); b = normBlock(t(8));
            mode = "replace"; if numel(t) >= 9, mode = t(9); end
            lo = min(a(1:3), a(4:6)); hi = max(a(1:3), a(4:6));
            if prod(hi - lo + 1) > 32768
                obj.issue("エラー", where, sprintf("fill が %d ブロックあります (32768 まで)", prod(hi - lo + 1))); ok = false; return;
            end
            ok = obj.canPlace([lo hi], where); if ~ok, return; end
            if isnan(obj.BuildTick), obj.BuildTick = obj.Tick; end
            obj.LastTick = obj.Tick;
            v = obj.paletteIndex(b);
            [i0, i1] = deal(lo - obj.Origin + 1, hi - obj.Origin + 1);
            if any(i0 < 1) || any(i1 > size(obj.Grid, 1:3)), obj.issue("注意", where, "プレビューの範囲の外です"); return; end
            R = obj.Grid(i0(1):i1(1), i0(2):i1(2), i0(3):i1(3));
            shell = true(size(R));
            if all(size(R) > 2), shell(2:end-1, 2:end-1, 2:end-1) = false; end
            switch mode
                case {"replace", "destroy"}
                    if numel(t) >= 10
                        R(R == obj.paletteIndex(normBlock(t(10)))) = v;
                    else
                        R(:) = v;
                    end
                case "hollow", R(shell) = v; R(~shell) = 1;
                case "outline", R(shell) = v;
                case "keep", R(R == 1) = v;
                otherwise, obj.issueOnce("情報", where, "プレビューは fill の " + mode + " を真似ません"); R(:) = v;
            end
            obj.Grid(i0(1):i1(1), i0(2):i1(2), i0(3):i1(3)) = R;
        end

        function ok = cmdSetblock(obj, t, where)
            p = obj.coords(t(2:4), false); b = normBlock(t(5));
            ok = obj.canPlace([p p], where); if ~ok, return; end
            if isnan(obj.BuildTick), obj.BuildTick = obj.Tick; end
            obj.LastTick = obj.Tick;
            i = p - obj.Origin + 1;
            if any(i < 1) || any(i > size(obj.Grid, 1:3)), obj.issue("注意", where, "プレビューの範囲の外です"); return; end
            if numel(t) >= 6 && t(6) == "keep" && obj.Grid(i(1), i(2), i(3)) ~= 1, return; end
            obj.Grid(i(1), i(2), i(3)) = obj.paletteIndex(b);
        end

        function ok = cmdSummon(obj, t, where)
            ok = true;
            type = normBlock(t(2));
            if ~ismember(type, obj.NpcTypes), obj.issueOnce("情報", where, "プレビューは " + type + " を描きません"); return; end
            p = obj.coords(t(3:5));
            obj.Npcs(end+1) = struct(pos=p, tags=strings(1, 0), scene="", tick=obj.Tick, type=type);
        end

        function ok = cmdTag(obj, t, where)
            idx = obj.selectNpcs(t(2));
            ok = ~isempty(idx);
            if ~ok, obj.issue("エラー", where, "tag: " + t(2) + " に当てはまる NPC がいません"); return; end
            if t(3) == "add"
                for i = idx, obj.Npcs(i).tags = union(obj.Npcs(i).tags, t(4)); end
            elseif t(3) == "remove"
                for i = idx, obj.Npcs(i).tags = setdiff(obj.Npcs(i).tags, t(4)); end
            end
        end

        function ok = cmdDialogue(obj, t, where)
            ok = true;
            switch t(2)
                case "change"
                    idx = obj.selectNpcs(t(3));
                    if isempty(idx), obj.issue("エラー", where, "dialogue: " + t(3) + " に当てはまる NPC がいません"); ok = false; return; end
                    if isempty(obj.scene(t(4))), obj.issue("エラー", where, "場面 " + t(4) + " がありません"); ok = false; return; end
                    for i = idx, obj.Npcs(i).scene = t(4); end
                case "open"
                    idx = obj.selectNpcs(t(3));
                    if isempty(idx), obj.issue("エラー", where, "dialogue open: " + t(3) + " に当てはまる NPC がいません"); ok = false; return; end
                    tag = obj.Npcs(idx(1)).scene; if numel(t) >= 5, tag = t(5); end
                    if isempty(obj.scene(tag)), obj.issue("エラー", where, "場面 " + tag + " がありません"); ok = false; return; end
                    obj.OpenScene = tag;
            end
        end

        function ok = cmdTp(obj, t, where)
            ok = true;
            if ~ismember(t(2), ["@a", "@p", "@s", "@initiator", "@r"])
                obj.issueOnce("情報", where, "プレビューは人のほかの tp を真似ません"); return;
            end
            p = obj.coords(t(3:5));
            look = [NaN NaN NaN];
            if numel(t) >= 9 && t(6) == "facing", look = obj.coords(t(7:9)); end
            obj.Player = struct(pos=p, look=look);
        end

        function idx = selectNpcs(obj, sel)
            % @e[type=npc,tag=…,x=…,y=…,z=…,r=…] に当てはまる NPC の番号
            idx = 1:numel(obj.Npcs);
            if ~startsWith(sel, "@e"), idx = []; return; end
            f = regexp(sel, '\[(.*)\]', "tokens", "once");
            if isempty(f), return; end
            kv = split(string(f{1}), ",");
            c = struct(x=NaN, y=NaN, z=NaN, r=Inf);
            for e = kv'
                p = split(e, "=");
                if numel(p) < 2, continue; end
                [k, v] = deal(strtrim(p(1)), strtrim(p(2)));
                switch k
                    case "type", idx = idx(arrayfun(@(i) obj.Npcs(i).type == normBlock(erase(v, "!")), idx));
                    case "tag"
                        if startsWith(v, "!"), idx = idx(arrayfun(@(i) ~any(obj.Npcs(i).tags == extractAfter(v, 1)), idx));
                        else, idx = idx(arrayfun(@(i) any(obj.Npcs(i).tags == v), idx));
                        end
                    case {"x", "y", "z", "r"}, c.(k) = str2double(v);
                end
            end
            if ~isnan(c.x) && isfinite(c.r)
                q = [c.x c.y c.z];
                idx = idx(arrayfun(@(i) norm(obj.Npcs(i).pos - q) <= c.r, idx));
            end
        end

        function p = coords(~, t, center)
            % 座標の文字 → 数。center (人・NPC の位置) のとき、統合版は整数の x・z をブロックの真ん中 (+0.5) にする
            if nargin < 3, center = true; end
            p = str2double(t);
            if any(isnan(p)), error("crs:coords", "座標が数ではありません: %s", strjoin(t, " ")); end
            if ~center, p = floor(p); return; end
            for k = 1:numel(p)
                if mod(k - 1, 3) ~= 1 && ~contains(t(k), "."), p(k) = p(k) + 0.5; end
            end
        end

        function v = paletteIndex(obj, b)
            v = find(obj.Palette == b, 1);
            if isempty(v), obj.Palette(end+1) = b; v = numel(obj.Palette); end
            v = uint16(v);
        end
    end

    % ---------------------------------------------------------------- できた後の確かめ
    methods (Access = private)
        function analyze(obj)
            if isnan(obj.BuildTick)
                obj.issue("エラー", "関数", sprintf("%d tick 動かしても、ブロックが 1 つも置かれませんでした", obj.Tick));
            elseif obj.LastTick == obj.BuildTick
                obj.issue("情報", "関数", sprintf("部屋は %d tick 目 (%.1f 秒後) に作られます", obj.BuildTick, obj.BuildTick / 20));
            else
                obj.issue("情報", "関数", sprintf("%d tick 目 (%.1f 秒後) から作り始め、%d tick 目 (%.1f 秒後) にできあがります", ...
                    obj.BuildTick, obj.BuildTick / 20, obj.LastTick, obj.LastTick / 20));
            end
            obj.labelAir();
            % 部屋 = NPC のいる、閉じた空気のつながり。どの NPC も閉じた所にいなければ地図のワールド (地点)
            inside = arrayfun(@(n) obj.compAt(n.pos) > 0, obj.Npcs);
            isDoor = arrayfun(@(n) any(startsWith(n.tags, "crs_door")), obj.Npcs);
            if ~isempty(inside) && (~any(inside) || any(isDoor)), obj.Layout = "map"; end
            obj.NpcRoom = zeros(1, numel(obj.Npcs));
            for i = 1:numel(obj.Npcs)
                n = obj.Npcs(i); where = sprintf("NPC %d", i);
                c = obj.compAt(n.pos);
                if c == 0, obj.issue("エラー", where, "NPC がブロックの中にいます");
                elseif c < 0 && obj.Layout == "rooms", obj.issue("注意", where, "NPC が閉じた部屋の中にいません");
                end
                if ~obj.solid(n.pos - [0 1 0]), obj.issue("注意", where, "NPC の足もとが床ではありません"); end
                if strlength(n.scene) == 0, obj.issue("注意", where, "NPC に会話の場面がありません (dialogue change)"); end
                box = obj.compBox(c);
                if obj.Layout == "map", box = [floor(n.pos) - [40 6 40], floor(n.pos) + [40 16 40]]; end
                if isDoor(i), continue; end
                obj.Rooms(end+1) = struct(npc=i, comp=c, box=box, arrive=struct("pos", {}, "look", {}), scene=n.scene, board=NaN(1, 6), door=0, base=0);
                obj.NpcRoom(i) = numel(obj.Rooms);
            end
            % 建物の入口の NPC (tag crs_doorK) → 地点 K (tag crs_npcK の NPC の地点)
            for i = find(isDoor)
                t = obj.Npcs(i).tags(startsWith(obj.Npcs(i).tags, "crs_door")); kk = "crs_npc" + extractAfter(t(1), "crs_door");
                k = find(arrayfun(@(r) any(obj.Npcs(r.npc).tags == kk), obj.Rooms), 1);
                if isempty(k), obj.issue("注意", sprintf("NPC %d", i), "入口の NPC の地点 (" + kk + ") がありません"); continue; end
                obj.Rooms(k).door = i; obj.NpcRoom(i) = k;
            end
            % 建物の続きの部屋 (tag crs_inK) → 建物の最初の部屋 (tag crs_npcK の NPC の部屋)
            for k = 1:numel(obj.Rooms)
                obj.Rooms(k).base = k;
                t = obj.Npcs(obj.Rooms(k).npc).tags; t = t(startsWith(t, "crs_in"));
                if isempty(t), continue; end
                kk = "crs_npc" + extractAfter(t(1), "crs_in");
                b = find(arrayfun(@(r) any(obj.Npcs(r.npc).tags == kk), obj.Rooms), 1);
                if isempty(b), obj.issue("注意", sprintf("地点 %d", k), "続きの部屋の建物 (" + kk + ") がありません"); else, obj.Rooms(k).base = b; end
            end
            % 最初に立つ所
            start = obj.roomAt(obj.Player.pos);
            obj.checkStand(obj.Player.pos, "ワールドを開いたとき");
            if start > 0, obj.Rooms(start).arrive(end+1) = obj.Player; end
            if start == 0
                if obj.Layout == "map", obj.issue("エラー", "ワールドを開いたとき", "人が最初の地点の近くにいません");
                else, obj.issue("エラー", "ワールドを開いたとき", "人が部屋の中にいません");
                end
            end
            if obj.Layout == "map"
                obj.analyzeMap(start);
            else
                obj.analyzeRooms();
            end
            % たどり着けるか
            if start > 0 && ~isempty(obj.Rooms)
                seen = false(1, numel(obj.Rooms)); seen(start) = true; q = start;
                while ~isempty(q)
                    k = q(1); q(1) = [];
                    to = obj.Routes.To(obj.Routes.Room == k & obj.Routes.To > 0)';
                    for j = to(~seen(to)), seen(j) = true; q(end+1) = j; end %#ok<AGROW>
                end
                for k = find(~seen), obj.issue("注意", sprintf("%s %d", obj.placeWord(), k), "最初の" + obj.placeWord() + "からたどり着けません"); end
                reach = ismember(obj.Routes.Room, find(seen));
                if ~any(reach & contains(obj.Routes.Action, ["クリア", "random.levelup"]))
                    obj.issue("注意", "行き先", "クリアにたどり着く道がありません");
                end
            end
        end

        function w = placeWord(obj)
            if obj.Layout == "map", w = "地点"; else, w = "部屋"; end
        end

        function analyzeRooms(obj)
            rows = {};
            for k = 1:numel(obj.Rooms)
                tags = obj.Rooms(k).scene; done = strings(0, 1);
                while ~isempty(tags)
                    tag = tags(1); tags(1) = [];
                    if strlength(tag) == 0 || any(done == tag), continue; end
                    done(end+1) = tag; %#ok<AGROW>
                    s = obj.scene(tag);
                    if isempty(s), continue; end
                    for c = s.open(:)', obj.checkSound(c, "場面 " + tag); end
                    for b = s.buttons
                        [act, to, nextTag] = obj.buttonAction(b, tag);
                        rows(end+1, :) = {k, tag, b.name, act, to}; %#ok<AGROW>
                        if strlength(nextTag) > 0, tags(end+1) = nextTag; end %#ok<AGROW>
                        if to > 0
                            p = obj.parseTp(b.cmds);
                            obj.Rooms(to).arrive(end+1) = p;
                        end
                    end
                end
            end
            obj.Routes = routeTable(rows);
            for k = 1:numel(obj.Rooms)
                if numel(obj.Rooms(k).arrive) > 1, obj.Rooms(k).arrive = obj.Rooms(k).arrive(1); end
            end
        end

        function analyzeMap(obj, start)
            % 地図のワールド: ボタンを押したら何が変わるか (柵が消える・場面・title・ヒント) を、実際に命令を動かして調べ、
            % 柵を開けた後に、今の地点から行き先の地点まで歩いて行けるか (開ける前は行けないか) を確かめる
            base = obj.Grid; st0 = obj.saveState();
            for k = 1:numel(obj.Rooms)
                [pose, board] = obj.boardPose(k);
                obj.Rooms(k).board = board;
                if k ~= start || isempty(obj.Rooms(k).arrive), obj.Rooms(k).arrive = pose; end
            end
            B = struct("k", {}, "tag", {}, "name", {}, "opened", {}, "to", {}, "parts", {}, "tp", {}, "from", {});
            for k = 1:numel(obj.Rooms)
                tags = obj.Rooms(k).scene; done = strings(0, 1); me = obj.Rooms(k).npc;
                if obj.Rooms(k).door > 0, tags(end+1) = obj.Npcs(obj.Rooms(k).door).scene; end %#ok<AGROW>
                while ~isempty(tags)
                    tag = tags(1); tags(1) = [];
                    if strlength(tag) == 0 || any(done == tag), continue; end
                    done(end+1) = tag; %#ok<AGROW>
                    s = obj.scene(tag);
                    if isempty(s), continue; end
                    for c = s.open(:)', obj.checkSound(c, "場面 " + tag); end
                    for b = s.buttons
                        where = "場面 " + tag + " の［" + b.name + "］";
                        obj.restoreState(st0);
                        obj.Player = obj.Rooms(k).arrive;
                        nT = numel(obj.Titles); nC = numel(obj.Chat); nP = numel(obj.Played); sc0 = obj.Npcs(me).scene; p0 = obj.Player.pos;
                        obj.OpenScene = "";
                        if isKey(obj.Scores, "goto|crs"), obj.Scores = remove(obj.Scores, "goto|crs"); end
                        for c = b.cmds(:)', obj.exec(c, where); end
                        parts = strings(1, 0); to = 0; isTp = false;
                        for t = obj.Titles(nT + 1:end)', parts(end+1) = "「" + extractAfter(t, ": ") + "」"; end %#ok<AGROW>
                        ch = find(obj.Grid ~= base);
                        opened = ch(obj.isSolidIdx(base(ch)) & ~obj.isSolidIdx(obj.Grid(ch)));
                        if ~isempty(opened)
                            [x, y, z] = ind2sub(size(base), opened);
                            c = mean([x y z], 1) + obj.Origin - 1;
                            d = arrayfun(@(n) norm(n.pos([1 3]) - c([1 3])) + 1000 * (abs(n.pos(2) - c(2)) > 8), obj.Npcs);   % 柵と同じ高さの NPC (地下の部屋の NPC は真下にいても違う)
                            [~, to] = min(d); if obj.NpcRoom(to) > 0, to = obj.NpcRoom(to); end
                            parts(end+1) = sprintf("柵を開ける → 地点 %d", to); %#ok<AGROW>
                        end
                        if ~isequal(obj.Player.pos, p0)
                            j = obj.roomAt(obj.Player.pos);
                            obj.checkStand(obj.Player.pos, where);
                            bk = obj.Rooms(k).base;
                            if j == k && obj.Rooms(k).door > 0 && obj.compAt(obj.Player.pos) > 0, to = j; isTp = true; parts(end+1) = "建物の中の部屋へ入る"; %#ok<AGROW>
                            elseif j == bk && obj.Rooms(bk).door > 0 && obj.compAt(obj.Player.pos) < 0, parts(end+1) = "建物の外へ出る"; %#ok<AGROW>
                            elseif j > 0 && obj.Rooms(j).base == bk, to = j; isTp = true; parts(end+1) = sprintf("建物の中の部屋 %d へ移る", j); %#ok<AGROW>
                            elseif j > 0, to = j; isTp = true; parts(end+1) = sprintf("地点 %d へ移る", j); %#ok<AGROW>
                            else, parts(end+1) = "地点の外へ"; obj.issue("エラー", where, "移る先が地点の近くではありません"); %#ok<AGROW>
                            end
                        end
                        if to == 0 && isKey(obj.Scores, "goto|crs")       % 建物の中の行き先の印 (歩いて移る)
                            kk = "crs_npc" + obj.Scores("goto|crs");
                            j = find(arrayfun(@(r) any(obj.Npcs(r.npc).tags == kk), obj.Rooms), 1);
                            if isempty(j), obj.issue("エラー", where, "行き先の印の地点 (" + kk + ") がありません");
                            else, to = j; parts(end+1) = sprintf("建物の中を歩いて地点 %d へ", j); %#ok<AGROW>
                            end
                        end
                        if numel(obj.Chat) > nC, parts(end+1) = "ヒント"; end %#ok<AGROW>
                        for t = obj.Played(nP + 1:end)', parts(end+1) = "音 " + t; end %#ok<AGROW>
                        if strlength(obj.OpenScene) > 0, parts(end+1) = "場面 " + obj.OpenScene + " を開く"; tags(end+1) = obj.OpenScene; end %#ok<AGROW>
                        if obj.Npcs(me).scene ~= sc0, tags(end+1) = obj.Npcs(me).scene; end %#ok<AGROW>
                        if isempty(parts), parts = "何もしない"; obj.issue("注意", where, "ボタンを押しても何も起きません"); end
                        B(end+1) = struct(k=k, tag=tag, name=b.name, opened=opened, to=to, parts=parts, tp=isTp, from=obj.Player.pos); %#ok<AGROW>
                    end
                end
            end
            obj.restoreState(st0);
            % 歩いて行けるか
            rows = {};
            for i = 1:numel(B)
                b = B(i); act = strjoin(b.parts, "、");
                if b.to > 0 && b.to ~= b.k && ~b.tp
                    tos = [B.to]; sel = tos > 0; bk = obj.Rooms(b.k).base;   % この地点 (建物なら建物のどの部屋でも) へ来るときに開けた柵
                    sel(sel) = [obj.Rooms(tos(sel)).base] == bk;
                    into = vertcat(B(sel).opened);
                    G = base; G(into) = 1; G(b.opened) = 1;
                    goal = obj.boardPose(b.to); goal = goal.pos;                      % 行き先の板の正面 (広場の中。建物の地点は入口の NPC)
                    if obj.Rooms(b.to).door > 0 && obj.Rooms(b.to).base ~= bk, goal = obj.Npcs(obj.Rooms(b.to).door).pos; end
                    [ok, len] = obj.walk(G, b.from, goal);
                    where = "場面 " + b.tag + " の［" + b.name + "］";
                    if ok
                        act = act + sprintf(" (歩いて %d ブロック)", len);
                        if ~isempty(b.opened)
                            G0 = base; G0(into) = 1;
                            if obj.walk(G0, b.from, goal)
                                obj.issue("注意", where, sprintf("柵を開けなくても地点 %d に行けます", b.to));
                            end
                        end
                    else
                        act = act + " (歩いて行けない)";
                        obj.issue("エラー", where, sprintf("地点 %d から地点 %d まで歩いて行けません", b.k, b.to));
                    end
                end
                rows(end+1, :) = {b.k, b.tag, b.name, act, b.to}; %#ok<AGROW>
            end
            obj.Routes = routeTable(rows);
        end

        function [pose, board] = boardPose(obj, k)
            % 地点 k のスライドの板 (NPC の近くの独自のブロック) と、板を正面から見る立つ所
            n = obj.Npcs(obj.Rooms(k).npc); pose = struct(pos=n.pos + [0 0 2], look=[NaN NaN NaN]); board = NaN(1, 6);
            cust = find(contains(obj.Palette, ":") & ~startsWith(obj.Palette, ["minecraft:", "crs:a", "crs:t", "crs:q", "crs:n"]));   % 飾りの絵 (crs:a…)・金の帽子のロゴ (crs:t…)・QR コード (crs:q…)・名前の板 (crs:n…) は板でない
            lo = max(floor(n.pos) - [12 4 12] - obj.Origin + 1, 1); hi = min(floor(n.pos) + [12 16 12] - obj.Origin + 1, size(obj.Grid, 1:3));
            sub = obj.Grid(lo(1):hi(1), lo(2):hi(2), lo(3):hi(3));
            [x, y, z] = ind2sub(size(sub), find(ismember(sub, cust)));
            if isempty(x), return; end
            if numel(x) > 1                                                    % 板がいくつか (建物の広間): NPC にいちばん近い板だけ
                lab = bwlabeln(ismember(sub, cust), 26);
                d = (x + lo(1) - 1 + obj.Origin(1) - 1 - n.pos(1)) .^ 2 + (z + lo(3) - 1 + obj.Origin(3) - 1 - n.pos(3)) .^ 2;
                [~, i] = min(d); keep = lab(sub2ind(size(sub), x, y, z)) == lab(x(i), y(i), z(i));
                x = x(keep); y = y(keep); z = z(keep);
            end
            P = [x y z] + lo - 1 + obj.Origin - 1;
            board = [min(P, [], 1), max(P, [], 1)];
            c = (board(1:3) + board(4:6)) / 2 + 0.5;
            ext = board(4:6) - board(1:3);                                     % 板は薄い面: 厚みの無い向き (x か z) が正面
            if ext(1) == 0 && ext(3) > 0, a = 1; elseif ext(3) == 0 && ext(1) > 0, a = 3; else, v = n.pos - c; v(2) = 0; [~, a] = max(abs(v)); end
            nv = zeros(1, 3); nv(a) = sign(n.pos(a) - c(a)); if nv(a) == 0, nv(a) = 1; end   % NPC のいる側を向く
            p = c + nv * 8; p(2) = n.pos(2);
            pose = struct(pos=p, look=c);
        end

        function s = saveState(obj)
            s = struct(Grid=obj.Grid, Npcs=obj.Npcs, Player=obj.Player, Scores=obj.Scores, Titles=obj.Titles, Chat=obj.Chat, ...
                Played=obj.Played, OpenScene=obj.OpenScene, Log=obj.Log);
        end

        function restoreState(obj, s)
            for f = string(fieldnames(s))', obj.(f) = s.(f); end
        end

        function [ok, len] = walk(obj, G, from, goal)
            % G の上を from から goal (の 2 ブロック以内) まで歩いて行けるか。
            % 歩ける所: 足と頭が空き、足もとが柵でないブロックか水。1 段は跳んで登れる (頭の上も空き)。落ちるのはいくらでも
            ok = false; len = NaN;
            sz = size(G, 1:3);
            S = obj.isSolidIdx(G); F = obj.isFenceIdx(G); Wt = obj.isWaterIdx(G);
            up = @(A) cat(2, A(:, 2:end, :), true(sz(1), 1, sz(3)));
            dn = @(A) cat(2, false(sz(1), 1, sz(3)), A(:, 1:end-1, :));
            St = ~S & ~up(S) & ((dn(S) & ~dn(F)) | Wt | dn(Wt));
            i0 = floor(from) - obj.Origin + 1;
            if any(i0 < 1) || any(i0 > sz), return; end
            while i0(2) > 1 && ~St(i0(1), i0(2), i0(3)) && ~S(i0(1), i0(2) - 1, i0(3)), i0(2) = i0(2) - 1; end
            if ~St(i0(1), i0(2), i0(3)), return; end
            gi = floor(goal) - obj.Origin + 1;
            dist = zeros(sz, "int32"); dist(:) = -1;
            q = zeros(nnz(St) + 1, 1); head = 1; tail = 1;
            s1 = sz(1); s12 = sz(1) * sz(2);                    % 番号の計算はその場で (sub2ind・ind2sub を 1 歩ごとに呼ぶと遅かった)
            q(1) = i0(1) + (i0(2) - 1) * s1 + (i0(3) - 1) * s12; dist(q(1)) = 0;
            D = [1 0; -1 0; 0 1; 0 -1];
            while head <= tail
                cur = q(head); head = head + 1;
                r = cur - 1; z = floor(r / s12) + 1; r = r - (z - 1) * s12; y = floor(r / s1) + 1; x = r - (y - 1) * s1 + 1;
                if abs(x - gi(1)) <= 2 && abs(z - gi(3)) <= 2 && abs(y - gi(2)) <= 1
                    ok = true; len = double(dist(cur)); return
                end
                for d = 1:4
                    a = x + D(d, 1); c = z + D(d, 2);
                    if a < 1 || c < 1 || a > sz(1) || c > sz(3), continue; end
                    t = 0;
                    if ~S(a, y, c) && y < sz(2) && ~S(a, y + 1, c)
                        yy = y;
                        while yy > 1 && ~St(a, yy, c) && ~S(a, yy - 1, c), yy = yy - 1; end
                        if St(a, yy, c), t = a + (yy - 1) * s1 + (c - 1) * s12; end
                    elseif y + 2 <= sz(2) && St(a, y + 1, c) && ~S(x, y + 2, z)
                        t = a + y * s1 + (c - 1) * s12;
                    end
                    if t > 0 && dist(t) < 0
                        dist(t) = dist(cur) + 1; tail = tail + 1; q(tail) = t;
                    end
                end
            end
        end

        function m = isSolidIdx(obj, G)
            s = ~ismember(obj.Palette, ["air", "light_block", "structure_void", "water"]);
            m = s(G);
        end

        function m = isFenceIdx(obj, G)
            s = contains(obj.Palette, ["fence", "_wall"]) | obj.Palette == "barrier";
            m = s(G);
        end

        function m = isWaterIdx(obj, G)
            s = obj.Palette == "water";
            m = s(G);
        end

        function [act, to, nextTag] = buttonAction(obj, b, tag)
            act = ""; to = 0; nextTag = "";
            where = "場面 " + tag + " の［" + b.name + "］";
            parts = strings(1, 0);
            for c = b.cmds(:)'
                t = split(strtrim(erase(c, textBoundary("start") + "/")))';
                switch lower(t(1))
                    case {"tp", "teleport"}
                        p = obj.parseTp(c);
                        to = obj.roomAt(p.pos);
                        obj.checkStand(p.pos, where);
                        if to == 0, parts(end+1) = "部屋の外へ"; obj.issue("エラー", where, "行き先が部屋の中ではありません");
                        else, parts(end+1) = sprintf("部屋 %d へ", to);
                        end
                        if any(isnan(p.look)), obj.issue("注意", where, "行き先で向く所 (facing) がありません");
                        elseif ~obj.visible(obj.lookBlock(p)), obj.issue("注意", where, "行き先で向く先にブロックが見えません");
                        end
                    case "dialogue"
                        if numel(t) >= 5 && t(2) == "open"
                            nextTag = t(5); parts(end+1) = "場面 " + nextTag + " を開く";
                            if isempty(obj.scene(nextTag)), obj.issue("エラー", where, "場面 " + nextTag + " がありません"); end
                        end
                    case {"title", "titleraw"}
                        if numel(t) >= 4, parts(end+1) = "「" + strjoin(t(4:end), " ") + "」"; end
                    case "playsound", obj.checkSound(c, where); parts(end+1) = "音 " + t(2);
                end
            end
            if isempty(parts), parts = "何もしない"; obj.issue("注意", where, "ボタンを押しても何も起きません"); end
            act = strjoin(parts, "、");
        end

        function p = parseTp(obj, cmds)
            p = struct(pos=[NaN NaN NaN], look=[NaN NaN NaN]);
            for c = string(cmds(:))'
                t = split(strtrim(erase(c, textBoundary("start") + "/")))';
                if ismember(lower(t(1)), ["tp", "teleport"]) && numel(t) >= 5
                    p.pos = obj.coords(t(3:5));
                    if numel(t) >= 9 && t(6) == "facing", p.look = obj.coords(t(7:9)); end
                    return
                end
            end
        end

        function b = lookBlock(obj, p)
            % 立った所から向く先へまっすぐ進んで、最初に当たるブロック
            e = p.pos + [0 obj.EyeHeight 0]; d = p.look - e; L = norm(d); b = "air";
            if L == 0, return; end
            for s = 0:0.1:min(L + 2, 64)
                b = obj.blockAt(e + d / L * s);
                if obj.visible(b), return; end
            end
        end

        function checkStand(obj, p, where)
            if any(isnan(p)), return; end
            if ~obj.solid(p - [0 1 0]), obj.issue("エラー", where, "足もとが床ではありません (落ちます)"); end
            if obj.solid(p) || obj.solid(p + [0 1 0]), obj.issue("エラー", where, "立つ所がブロックで埋まっています"); end
        end

        function checkSound(obj, c, where)
            t = split(strtrim(erase(c, textBoundary("start") + "/")))';
            if lower(t(1)) == "playsound" && startsWith(t(2), "crs") && ~any(string({obj.Sounds.id}) == t(2))
                obj.issueOnce("エラー", where, "音 " + t(2) + " が sound_definitions.json にありません");
            end
        end

        function tf = solid(obj, p)
            b = obj.blockAt(p); tf = ~ismember(b, ["air", "light_block", "structure_void", "water"]);
        end

        function labelAir(obj)
            % 空気のつながりに番号をつける。Grid の端につながるものは外 (-1)
            G = obj.Grid; sz = size(G, 1:3);
            air = G == 1 | ismember(G, find(ismember(obj.Palette, ["light_block", "structure_void"])));
            if license("test", "image_toolbox") && exist("bwconncomp", "file")
                cc = bwconncomp(air, 6); C = zeros(sz); n = 0;
                for i = 1:cc.NumObjects
                    [x, y, z] = ind2sub(sz, cc.PixelIdxList{i});
                    if any(x == 1 | y == 1 | z == 1 | x == sz(1) | y == sz(2) | z == sz(3)), C(cc.PixelIdxList{i}) = -1;
                    else, n = n + 1; C(cc.PixelIdxList{i}) = n;
                    end
                end
                obj.Comp = C; return
            end
            C = zeros(sz); C(~air) = 0; C(air) = NaN;
            n = 0;
            off = [1 0 0; -1 0 0; 0 1 0; 0 -1 0; 0 0 1; 0 0 -1];
            q = zeros(numel(G), 1);
            for s = find(isnan(C))'
                if ~isnan(C(s)), continue; end
                n = n + 1; C(s) = n; head = 1; tail = 1; q(1) = s; edge = false;
                while head <= tail
                    [x, y, z] = ind2sub(sz, q(head)); head = head + 1;
                    if x == 1 || y == 1 || z == 1 || x == sz(1) || y == sz(2) || z == sz(3), edge = true; end
                    for o = 1:6
                        v = [x y z] + off(o, :);
                        if any(v < 1) || any(v > sz), continue; end
                        j = v(1) + (v(2) - 1) * sz(1) + (v(3) - 1) * sz(1) * sz(2);
                        if isnan(C(j)), C(j) = n; tail = tail + 1; q(tail) = j; end
                    end
                end
                if edge, C(C == n) = -1; n = n - 1; end
            end
            obj.Comp = C;
        end

        function b = compBox(obj, c)
            % つながりの範囲 [x1 y1 z1 x2 y2 z2] (座標)
            if c <= 0, b = NaN(1, 6); return; end
            [x, y, z] = ind2sub(size(obj.Comp), find(obj.Comp == c));
            b = [min(x) min(y) min(z) max(x) max(y) max(z)] + [obj.Origin obj.Origin] - 1;
        end

        function issue(obj, level, where, msg)
            obj.Issues(end+1, :) = {string(level), string(where), string(msg)};
        end

        function issueOnce(obj, level, where, msg)
            key = string(where) + "|" + string(msg);
            key = regexprep(key, '\d+ 行目', '');
            if any(obj.Warned == key), return; end
            obj.Warned(end+1) = key;
            obj.issue(level, where, msg);
        end
    end

    % ---------------------------------------------------------------- 絵
    methods (Static)
        function img = vanillaTexture(name, T)
            % 標準のブロックの近い絵 (Minecraft の絵は使わず、色と簡単な模様で描く)
            name = normBlock(name);
            rng0 = rng; rng(sum(double(char(name)))); c = onCleanup(@() rng(rng0));
            n = 16; base = [128 128 128]; pat = zeros(n);
            switch name
                case "stone_bricks"
                    base = [122 122 122];
                    pat([4 8 12 16], :) = -40;                     % 横の目地
                    pat([1:3 9:11], 8) = -40; pat([5:7 13:15], 16) = -40;   % 縦の目地 (段ごとにずらす)
                case "smooth_stone", base = [168 168 168]; pat([1 n], :) = -25; pat(:, [1 n]) = -25;
                case "sea_lantern", base = [175 205 195]; pat([1 n], :) = 30; pat(:, [1 n]) = 30; pat(6:11, 6:11) = 40;
                case "stone", base = [125 125 125];
                case "gold_block", base = [245 205 55]; pat([1 n], :) = 25; pat(:, [1 n]) = 25;
                case "glowstone", base = [215 175 105];
                case "oak_planks", base = [162 131 79]; pat([4 8 12 16], :) = -30;
                case "grass_block", base = [95 159 53];
                case "dirt", base = [134 96 67];
                case "glass", base = [200 225 235]; pat([1 n], :) = 30; pat(:, [1 n]) = 30;
                case "light_blue_stained_glass", base = [110 170 220]; pat([1 n], :) = 30; pat(:, [1 n]) = 30;   % 光の柱
                case "polished_andesite", base = [132 135 134]; pat([1 n], :) = -15; pat(:, [1 n]) = -15;
                case "iron_block", base = [220 220 220]; pat([1 n], :) = -20; pat(:, [1 n]) = -20;
                case "beacon", base = [120 220 215]; pat([1 n], :) = 40; pat(:, [1 n]) = 40;
                case "white_concrete", base = [207 213 214];
                case "quartz_block", base = [235 229 222];
                case "bookshelf", base = [117 94 59]; pat(2:7, :) = -20; pat(10:15, :) = -20;
                case "redstone_lamp", base = [180 110 60];
                case "gray_concrete", base = [70 73 78];
                case "light_gray_concrete", base = [150 150 142]; pat([1 n], :) = -15; pat(:, [1 n]) = -15;
                case "grass_path", base = [148 121 65];
                case "water", base = [55 95 200];
                case "oak_fence", base = [162 131 79]; pat(:, [1:5 12:16]) = 60;
                case "sand", base = [219 207 163];
                % 部屋の雰囲気 (crs.themes) のブロック
                case "spruce_planks", base = [114 84 48]; pat([4 8 12 16], :) = -25;
                case "birch_planks", base = [196 179 123]; pat([4 8 12 16], :) = -20;
                case "dark_oak_planks", base = [66 43 20]; pat([4 8 12 16], :) = -15;
                case "smooth_quartz", base = [236 230 223];
                case "prismarine", base = [99 156 151]; pat(rand(n) > 0.8) = 25;
                case "dark_prismarine", base = [51 91 75]; pat([1 8 16], :) = -15; pat(:, [1 8 16]) = -15;
                case "sandstone", base = [216 203 155]; pat([4 12], :) = -15;
                case "smooth_sandstone", base = [223 214 170];
                case {"deepslate_bricks", "polished_blackstone_bricks", "mossy_stone_bricks", "end_bricks", "nether_brick", "red_nether_brick", "brick_block"}
                    base = dictionary(["deepslate_bricks", "polished_blackstone_bricks", "mossy_stone_bricks", "end_bricks", ...
                        "nether_brick", "red_nether_brick", "brick_block"], {[70 70 72], [48 43 52], [115 121 105], [218 224 162], ...
                        [44 22 26], [69 7 9], [150 97 83]}); base = base{name};
                    pat([4 8 12 16], :) = -30; pat([1:3 9:11], 8) = -30; pat([5:7 13:15], 16) = -30;
                    if name == "mossy_stone_bricks", pat(rand(n) > 0.75) = 25; end
                case "polished_deepslate", base = [72 72 73]; pat([1 n], :) = -15; pat(:, [1 n]) = -15;
                case "polished_blackstone", base = [53 48 56]; pat([1 n], :) = -10; pat(:, [1 n]) = -10;
                case "moss_block", base = [89 109 45]; pat(rand(n) > 0.7) = 20;
                case "purpur_block", base = [169 125 169]; pat([1 n], :) = -20; pat(:, [1 n]) = -20;
                case "copper_block", base = [192 107 79]; pat(rand(n) > 0.85) = 30;
                case "cut_copper", base = [191 106 80]; pat([1 8 9 16], :) = -25; pat(:, [1 8 9 16]) = -25;
                case "amethyst_block", base = [133 97 191]; pat(rand(n) > 0.8) = 35;
                case "calcite", base = [223 224 220];
                case "shroomlight", base = [240 146 70]; pat(rand(n) > 0.8) = 25;
                case "ochre_froglight", base = [251 245 207]; pat([1 n], :) = -40; pat(:, [1 n]) = -40;
                case "verdant_froglight", base = [229 244 228]; pat([1 n], :) = -40; pat(:, [1 n]) = -40;
                case "pearlescent_froglight", base = [245 240 239]; pat([1 n], :) = -35; pat(:, [1 n]) = -35;
                case "yellow_wool", base = [248 197 39];
                otherwise, base = [190 120 190];        % 知らないブロック (薄い紫)
            end
            noise = randn(n) * 6;
            im = uint8(min(max(reshape(base, 1, 1, 3) + pat + noise, 0), 255));
            img = crs.World.resizeTo(im, T);
        end

        function img = questionTexture(T)
            % 統合版の「不明なブロック」(?) の代わり: 白地に黒の ?
            q = ["................"
                 "......####......"
                 ".....##..##....."
                 "..........##...."
                 "..........##...."
                 ".........##....."
                 "........##......"
                 ".......##......."
                 ".......##......."
                 "................"
                 ".......##......."
                 ".......##......."
                 "................"
                 "................"
                 "................"
                 "................"];
            m = char(q) == '#';
            im = repmat(uint8(235), 16, 16, 3);
            for k = 1:3, ch = im(:, :, k); ch(m) = 20; im(:, :, k) = ch; end
            im([1 16], :, :) = 120; im(:, [1 16], :) = 120;
            im(m) = 20;
            img = crs.World.resizeTo(im, T);
        end

        function img = missingTexture(T)
            % 絵が無いとき (赤紫と黒の市松)
            [x, y] = meshgrid(1:16);
            m = xor(x <= 8, y <= 8);
            im = zeros(16, 16, 3, "uint8"); im(:, :, 1) = 248 * m; im(:, :, 3) = 248 * m;
            img = crs.World.resizeTo(im, T);
        end

        function img = resizeTo(im, T)
            % 正方形の絵を T×T に (最近傍)
            [h, w, ~] = size(im);
            if h == T && w == T, img = im; return; end
            r = min(h, max(1, round(((1:T) - 0.5) * h / T + 0.5)));
            c = min(w, max(1, round(((1:T) - 0.5) * w / T + 0.5)));
            img = im(r, c, :);
        end

        function tf = verAtLeast(v, ref)
            p = str2double(split(string(v), "."))'; p(end+1:3) = 0;
            tf = false;
            for k = 1:3
                if p(k) ~= ref(k), tf = p(k) > ref(k); return; end
            end
            tf = true;
        end

        function tf = inRange(v, r)
            r = string(r);
            if contains(r, "..")
                p = split(r, ".."); lo = str2double(p(1)); hi = str2double(p(2));
                if isnan(lo), lo = -Inf; end
                if isnan(hi), hi = Inf; end
                tf = v >= lo && v <= hi;
            else
                tf = v == str2double(r);
            end
        end
    end
end

function T = routeTable(rows)
if isempty(rows)
    T = table(zeros(0, 1), strings(0, 1), strings(0, 1), strings(0, 1), zeros(0, 1), VariableNames=["Room", "Scene", "Button", "Action", "To"]);
else
    T = cell2table(rows, VariableNames=["Room", "Scene", "Button", "Action", "To"]);
    T.Scene = string(T.Scene); T.Button = string(T.Button); T.Action = string(T.Action);
end
end

function b = normBlock(b)
b = regexprep(string(b), "^minecraft:", "");
b = regexprep(b, "\[.*$", "");
end

function tf = covers(A, need)
tf = true;
for i = 1:size(need, 1)
    cx = need(i, 1); cz = need(i, 2);
    if ~any(floor(A(:, 1) / 16) <= cx & cx <= floor(A(:, 4) / 16) & floor(A(:, 3) / 16) <= cz & cz <= floor(A(:, 6) / 16))
        tf = false; return;
    end
end
end

function v = getf(s, name, def)
if isstruct(s) && isfield(s, name), v = s.(name); else, v = def; end
end

function t = rawText(v)
if isstruct(v) && isfield(v, "rawtext")
    r = v.rawtext; if ~iscell(r), r = num2cell(r); end
    t = "";
    for e = r(:)'
        if isfield(e{1}, "text"), t = t + string(e{1}.text);
        elseif isfield(e{1}, "translate"), t = t + "{" + string(e{1}.translate) + "}";
        end
    end
else
    t = string(v);
end
end

function s = strs(v)
if isempty(v), s = strings(0, 1); else, s = string(v); s = s(:); end
end
