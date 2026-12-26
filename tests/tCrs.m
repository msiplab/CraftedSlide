classdef tCrs < matlab.unittest.TestCase
    % TCRS  CraftedSlide のテスト (runtests("tests"))

    properties
        Dir string
    end

    methods (TestClassSetup)
        function setupPath(tc)
            root = fileparts(fileparts(mfilename("fullpath")));
            run(fullfile(root, "crsSetup.m"));
            addpath(fullfile(root, "samples", "demo"));
            addpath(fullfile(root, "samples", "mapdemo"));
        end
    end

    methods (TestMethodSetup)
        function makeDir(tc)
            tc.Dir = string(tempname); mkdir(tc.Dir);
            tc.addTeardown(@() rmdir(tc.Dir, "s"));
        end
    end

    methods (Test)
        function scriptAndRoutes(tc)
            % 台本の @ 行の抜き出しと、部屋の行き先 (正解・間違い・@goto・end・stay)
            md = fullfile(tc.Dir, "t.md");
            writelines(["# slide 1", "はじめに。", "# slide 2", "問題です。", ...
                "@quiz id=q1 q=""単位は？"" choices=""dB|%|秒"" answer=1", "@branch on=q1 correct=slide:3 wrong=slide:4", ...
                "# slide 3", "最終問題。", "@quiz id=q2 q=""1+1"" choices=""1|2"" answer=2", "@branch on=q2 correct=end wrong=stay", ...
                "@say よくできました", "# slide 4", "説明。", "@goto slide:2"], md, Encoding="UTF-8");
            [S, T] = crs.readScript(md, 4, tc.Dir);
            tc.verifyEqual(S.text(2), "問題です。", "@ 行はセリフに入らない");
            tc.verifyEqual(sort(unique(T.kind))', ["branch" "goto" "quiz" "say"]);
            R = crs.routes(T, 4);
            tc.verifyEqual([R.next], [2 3 4 2]);
            tc.verifyEqual([R(2).correct R(2).wrong], [3 4]);
            tc.verifyEqual([R(3).correct R(3).wrong], [0 3], "end = 0、stay = その部屋");
            tc.verifyEqual(R(2).quiz.choices, ["dB" "%" "秒"]);
            tc.verifyEqual(R(3).says, "よくできました");
            tc.verifyEmpty([R.msgs]);
        end

        function levelDatRoundTrip(tc)
            % level.dat (NBT) を読んで書くと、元と同じバイト列になる。名前を変えても読み直せる
            f = fullfile(crs.root(), "resources", "template", "level.dat");
            L = crs.nbt.readLevelDat(f);
            g = fullfile(tc.Dir, "level.dat");
            crs.nbt.writeLevelDat(g, L);
            tc.verifyEqual(readBytes(g), readBytes(f), "読んで書くと同じ");
            L = crs.nbt.set(L, "LevelName", 8, "テスト 世界");
            crs.nbt.writeLevelDat(g, L);
            L2 = crs.nbt.readLevelDat(g);
            tc.verifyEqual(crs.nbt.get(L2, "LevelName"), "テスト 世界");
            tc.verifyEqual(crs.nbt.get(L2, "GameType"), crs.nbt.get(L, "GameType"));
        end

        function exportFiles(tc)
            % 見本の書き出し: パック・タイル・会話・関数・level.dat・.mcworld
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            [~, mcworld, info] = makeDemo(Dir=tc.Dir, Speech=false);
            w = info.worldDir;
            bp = fullfile(w, "behavior_packs", "crs_bp"); rp = fullfile(w, "resource_packs", "crs_rp");
            tc.verifyTrue(isfile(mcworld));
            m = jsondecode(fileread(fullfile(bp, "manifest.json")));
            tc.verifyEqual(m.header.min_engine_version', [1 26 30]);
            tc.verifyEqual(numel(dir(fullfile(bp, "blocks", "*.json"))), info.n * info.rows * info.cols);
            tc.verifyEqual(numel(dir(fullfile(rp, "textures", "blocks", "*.png"))), info.n * info.rows * info.cols + 1, "スライドの絵と、絵のブロックの裏の絵 (crs_back)");
            b = jsondecode(fileread(fullfile(bp, "blocks", "s1_1_1.json")));
            tc.verifyTrue(isfield(b, "minecraft_block"), "jsondecode は minecraft:block を minecraft_block にする");
            tc.verifyEqual(string(b.minecraft_block.description.identifier), "crs:s1_1_1");
            tc.verifyEqual(string(b.minecraft_block.components.minecraft_geometry), "minecraft:geometry.full_block", ...
                "形 (geometry) が無いと、統合版のクライアントは独自のブロックを「?」にする");
            dlg = fileread(fullfile(bp, "dialogue", "crs.diag.json"));
            tc.verifyTrue(contains(dlg, """minecraft:npc_dialogue"""));
            d = jsondecode(dlg);
            tags = string({d.minecraft_npc_dialogue.scenes.scene_tag});
            tc.verifyEqual(tags, ["crs_s1" "crs_s2" "crs_q2" "crs_s3" "crs_q3" "crs_s4"], "クイズの部屋は問題の場面も");
            build = readlines(fullfile(bp, "functions", "crs", "build.mcfunction"));
            R = info.routes; main = false(1, info.n); main(1) = true;
            for k = 1:info.n, main(k) = main(k) || ~isempty(R(k).quiz) || R(k).next <= 0; end
            tc.verifyEqual(nnz(startsWith(build, "summon crs:mippy")), nnz(main), "ミッピー (独自のエンティティ) は最初・問題・最後");
            tc.verifyEqual(nnz(startsWith(build, "summon npc ")), info.n - nnz(main), "ほかは標準の NPC (ガイド)");
            e = jsondecode(fileread(fullfile(bp, "entities", "crs_mippy.json")));
            tc.verifyTrue(isfield(e.minecraft_entity.components, "minecraft_npc"), "ミッピーは minecraft:npc を持つ (話せる)");
            ce = jsondecode(fileread(fullfile(rp, "entity", "crs_mippy.entity.json")));
            tc.verifyEqual(string(ce.minecraft_client_entity.description.geometry.default), "geometry.crs_mippy");
            tc.verifyTrue(isfile(fullfile(rp, "textures", "entity", "crs_mippy.png")) && isfile(fullfile(rp, "models", "entity", "crs_mippy.geo.json")));
            % 既定はブロックの体: 骨 (頭・腕・しっぽ) と動き。会話が開くと杖を振る
            g = jsondecode(fileread(fullfile(rp, "models", "entity", "crs_mippy.geo.json")));
            tc.verifyTrue(all(ismember(["head" "armR" "tail" "mark"], string(cellfun(@(b) b.name, g.minecraft_geometry.bones, UniformOutput=false)))), "ブロックの体の骨");
            tc.verifyTrue(isfile(fullfile(rp, "animations", "crs_mippy.animation.json")));
            tc.verifyEqual(string(ce.minecraft_client_entity.description.animations.wave), "animation.crs_mippy.wave");
            tc.verifyTrue(isfield(e.minecraft_entity.components, "minecraft_behavior_look_at_player"), "近くの人を見る");
            s1 = d.minecraft_npc_dialogue.scenes(1);
            tc.verifyTrue(any(contains(string(s1.on_open_commands), "playanimation @e[tag=crs_npc1] animation.crs_mippy.wave")), "会話が開くと杖を振る");
            Q = crs.entityQuads(g.minecraft_geometry);
            tc.verifyGreaterThan(numel(Q), 50, "形を四角にできる (下見・ブラウザ版)");
            P = vertcat(Q.P);
            tc.verifyLessThan(abs(min(P(:, 2))), 1e-9, "足もとが 0"); tc.verifyLessThan(max(P(:, 2)), 2.1, "高さはおよそ 2 ブロックまで");
            tc.verifyTrue(any(startsWith(build, "setworldspawn")));
            L = crs.nbt.readLevelDat(fullfile(w, "level.dat"));
            tc.verifyEqual(crs.nbt.get(L, "LevelName"), "CraftedSlide見本");
            tc.verifyEqual(double(crs.nbt.get(L, "GameType")), 2, "アドベンチャー (ブロックを壊せない)");
            tc.verifyEqual(double(crs.nbt.get(L, "SpawnX")), info.rooms(1).spawn(1));
            z = unzip(mcworld, fullfile(tc.Dir, "unz"));
            tc.verifyTrue(any(endsWith(string(z), filesep + "level.dat")) && isfile(fullfile(tc.Dir, "unz", "level.dat")), ".mcworld の一番上に level.dat");
        end

        function mippyFlat(tc)
            % ミッピーの絵の板 (npcModel = "mippyFlat"): 板 1 枚の形で、動きは無い。下見の形も作れる
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            cfg = makeDemo(Dir=tc.Dir, Speech=false);
            cfg.npcModel = "mippyFlat";
            [~, info] = crs.exportWorld(cfg, fullfile(tc.Dir, "flat"));
            rp = fullfile(info.worldDir, "resource_packs", "crs_rp");
            g = jsondecode(fileread(fullfile(rp, "models", "entity", "crs_mippy.geo.json")));
            tc.verifyEqual(numel(g.minecraft_geometry.bones), 1, "板 1 枚");
            tc.verifyFalse(isfolder(fullfile(rp, "animations")), "絵の板は動かない");
            d = jsondecode(fileread(fullfile(info.worldDir, "behavior_packs", "crs_bp", "dialogue", "crs.diag.json")));
            tc.verifyFalse(any(contains(string(d.minecraft_npc_dialogue.scenes(1).on_open_commands), "playanimation")));
            W = crs.World(info.worldDir, Ticks=40);
            sk = W.NpcSkins{"crs:mippy"};
            tc.verifyEqual(numel(sk.quads), 2, "表と裏 (透明な横の面は省く)");
        end

        function worldOnServer(tc)
            % 統合版の公式サーバーで開くと、部屋・スライド・NPC ができ、会話のボタンの行き先は部屋の床の上
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            tc.assumeTrue(crs.Bds.available(), "統合版の公式サーバーがありません (crs.Bds.defaultDir)");
            [~, ~, info] = makeDemo(Dir=tc.Dir, Speech=false);
            s = crs.Bds();
            tc.addTeardown(@() s.stop());
            s.start(info.worldDir);
            t0 = tic;                                   % 部屋は開いてから 2 秒後 (40 tick) に作られる
            while toc(t0) < 20 && ~crs.Bds.found(s.cmd("testfor @e[tag=crs_npc1]", 0.5)), end
            tc.verifyTrue(crs.Bds.found(s.cmd("testfor @e[type=crs:mippy,tag=crs_npc1]")), "最初の部屋はミッピー (独自のエンティティが出る)");
            for k = 1:info.n
                r = info.rooms(k);
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testforblock %d %d %d stone_bricks", r.x0, r.y0, r.z0))), sprintf("部屋 %d の壁", k));
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testforblock %d %d %d crs:s%d_1_1", r.x0 + 3, r.y0 + info.rows + 1, r.z0, k))), sprintf("部屋 %d のスライドの左上", k));
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testfor @e[tag=crs_npc%d]", k))), sprintf("部屋 %d の NPC", k));
            end
            % 会話のボタンの /tp の行き先: 足もとが床、その上 2 マスが空
            d = jsondecode(fileread(fullfile(info.worldDir, "behavior_packs", "crs_bp", "dialogue", "crs.diag.json")));
            cmds = string.empty;
            for sc = d.minecraft_npc_dialogue.scenes'
                for b = sc.buttons(:)'
                    c = string(b.commands); cmds = [cmds; c(startsWith(c, "/tp "))]; %#ok<AGROW>
                end
            end
            tc.verifyNotEmpty(cmds);
            for c = unique(cmds)'
                p = str2double(regexp(c, '^/tp @initiator (-?\d+) (-?\d+) (-?\d+)', 'tokens', 'once'));
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testforblock %d %d %d smooth_stone", p(1), p(2) - 1, p(3)))), c + " の足もと");
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testforblock %d %d %d air", p(1), p(2) + 1, p(3)))), c + " の頭の上");
            end
            tc.verifyFalse(contains(s.log(), ["crs_bp", "crs_rp"]) && contains(s.log(), "[ERROR]"), "パックのエラー");
            tc.verifyFalse(contains(s.log(), "[Blocks]"), "ブロックの定義の警告・エラー");
        end

        function previewDemo(tc)
            % プレビュー: 見本を中で動かすと問題が無く、行き先が台本どおり、向く壁にスライドの絵がそのまま並ぶ
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            [~, mcworld, info] = makeDemo(Dir=tc.Dir, Speech=false);
            P = crs.preview(mcworld, fullfile(tc.Dir, "pv"));
            tc.verifyTrue(P.ok, strjoin(P.issues.Message(P.issues.Level == "エラー"), newline));
            tc.verifyEmpty(P.issues(P.issues.Level == "注意", :), "注意も無い");
            W = P.world;
            tc.verifyEqual(numel(W.Rooms), info.n);
            tc.verifyEqual(W.BuildTick, 40, "部屋は 40 tick 目に作られる");
            tc.verifyEqual(W.roomAt(W.Player.pos), 1, "開いたら部屋 1 に立つ");
            R = P.routes;
            to = @(k, b) R.To(R.Room == k & R.Button == b);
            tc.verifyEqual(to(1, "次へ"), 2);
            tc.verifyEqual([to(2, "dB"), to(2, "%"), to(2, "秒")], [3 4 4]);
            tc.verifyEqual([to(3, "1"), to(3, "3")], [3 3]);
            tc.verifyTrue(contains(R.Action(R.Room == 3 & R.Button == "2"), "クリア"));
            tc.verifyEqual(to(4, "次へ"), 2);
            for f = ["index.html", "plan.png", "room1_view.png", "room1_wall.png", "dialog_crs_q2.png"]
                tc.verifyTrue(isfile(fullfile(tc.Dir, "pv", f)), f);
            end
            % 向く壁の正面: スライドのタイルの所が、書き出す前のスライドの画像と同じ (向き・並びの確かめ)
            T = 128; [img, finfo] = crs.Render.front(W, 2, T);
            tc.verifyEqual(finfo.facing, "北");
            s = dir(fullfile(tc.Dir, "demo_out", "work", "slides", "*.png"));
            src = imread(fullfile(s(2).folder, s(2).name));
            tile = img(4 * T + (1:info.rows * T), 3 * T + (1:info.cols * T), :);
            tc.verifyEqual(tile, src(:, :, 1:3), "スライドの絵の向きと並び");
        end

        function previewFindsKnownMistakes(tc)
            % プレビューは、統合版で分かった間違いを見つける
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            [~, ~, info] = makeDemo(Dir=tc.Dir, Speech=false);
            bp = fullfile(info.worldDir, "behavior_packs", "crs_bp");
            % 1) geometry が無い (format 1.21.40): クライアントは「?」
            f = fullfile(bp, "blocks", "s1_1_1.json"); orig = fileread(f);
            writelines(regexprep(orig, '"minecraft:geometry":\s*"[^"]*",', ""), f);
            W = crs.World(info.worldDir);
            tc.verifyTrue(any(W.Issues.Level == "エラー" & contains(W.Issues.Message, "「?」")));
            tc.verifyEqual(W.texture("crs:s1_1_1", 16), crs.World.questionTexture(16));
            % 2) geometry が無く format 1.26.30: サーバーが捨て、build がまるごと動かない
            writelines(replace(regexprep(orig, '"minecraft:geometry":\s*"[^"]*",', ""), """1.21.40""", """1.26.30"""), f);
            W = crs.World(info.worldDir);
            tc.verifyTrue(any(contains(W.Issues.Message, "まるごと読み込まれません")));
            tc.verifyTrue(isnan(W.BuildTick), "部屋が作られない");
            writelines(orig, f);
            % 3) ticking area を足した tick に置く
            t = fullfile(bp, "functions", "crs", "tick.mcfunction"); tk = readlines(t);
            writelines(replace(tk, "matches 40..", "matches 0.."), t);
            init = fullfile(bp, "functions", "crs", "init.mcfunction"); writelines([readlines(init); "scoreboard players set wait crs 40"], init);
            writelines(["execute unless score init crs matches 1 run function crs/init", ...
                "execute if score init crs matches 1 unless score built crs matches 1 run function crs/build"], t);
            W = crs.World(info.worldDir);
            tc.verifyTrue(any(contains(W.Issues.Message, "同じ tick")));
            % 4) 統合版に無いブロック (Java 版の名前 dirt_path): その関数はまるごと動かない (2026-12-21 公式サーバーで判明)
            bf = fullfile(bp, "functions", "crs", "build.mcfunction"); writelines(replace(readlines(bf), "smooth_stone", "dirt_path"), bf);
            W = crs.World(info.worldDir);
            tc.verifyTrue(any(contains(W.Issues.Message, "統合版では grass_path")));
            writelines(replace(readlines(bf), "dirt_path", "smooth_stone"), bf);
            % 5) summon の出来事の前に向きが無い・deals_damage が真偽値 (2026-12-21 公式サーバーで判明)
            build0 = readlines(bf); ef = fullfile(bp, "entities", "crs_mippy.json"); e0 = fileread(ef);
            writelines(replace(build0, " 0 0 minecraft:entity_spawned", " minecraft:entity_spawned"), bf);
            writelines(replace(e0, """deals_damage"": ""no""", """deals_damage"": false"), ef);
            W = crs.World(info.worldDir);
            tc.verifyTrue(any(contains(W.Issues.Message, "向き (yRot xRot) が要ります")));
            tc.verifyTrue(any(contains(W.Issues.Message, "deals_damage は文字")));
            writelines(build0, bf); writelines(e0, ef);
            % 6) 定義の無い独自のエンティティを summon: その関数はまるごと動かない。見た目が無いと注意
            delete(fullfile(info.worldDir, "resource_packs", "crs_rp", "entity", "crs_mippy.entity.json"));
            W = crs.World(info.worldDir);
            tc.verifyTrue(any(W.Issues.Level == "注意" & contains(W.Issues.Message, "見た目")));
            delete(fullfile(bp, "entities", "crs_mippy.json"));
            W = crs.World(info.worldDir);
            tc.verifyTrue(any(contains(W.Issues.Message, "定義の無いエンティティ crs:mippy")));
        end

        function htmlExport(tc)
            % 簡易版の HTML: 1 つのファイルに、ブロック・絵・NPC・会話・関数・声が入り、読み戻すと元のワールドと同じ
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            [~, mcworld] = makeDemo(Dir=tc.Dir, Speech=false);
            P = crs.preview(mcworld); W = P.world;
            f = crs.exportHtml(W, fullfile(tc.Dir, "demo.html"), Lang="ja");
            html = string(fileread(f, Encoding="UTF-8"));
            tc.verifyFalse(contains(html, "{{"), "差し込み口が残っていない");
            tc.verifyFalse(contains(html, ["src=""http", "href=""http"]), "外のファイルを読まない");
            js = extractBetween(html, "id=""crs-data"">", "</script>");
            D = jsondecode(replace(js, "<\/", "</"));
            tc.verifyEqual(D.size', size(W.Grid, 1:3));
            tc.verifyEqual(string(D.names), W.Palette(:));
            gz = fullfile(tc.Dir, "g.gz");
            fid = fopen(gz, "w"); fwrite(fid, matlab.net.base64decode(extractAfter(D.grid, ",")), "uint8"); fclose(fid);
            g = gunzip(gz, tc.Dir); fid = fopen(g{1}, "r", "ieee-le"); v = fread(fid, Inf, "*uint16"); fclose(fid);
            tc.verifyEqual(reshape(v, size(W.Grid)), uint16(W.Grid) - 1, "ブロックが同じ");
            tc.verifyEqual(numel(D.npcs), numel(W.Npcs));
            tags = string(struct2cell(structfun(@(s) string(s.tag), D.scenes, UniformOutput=false)));
            tc.verifyEqual(sort(tags), sort(string({W.Scenes.tag})'));
            tc.verifyTrue(isfield(D.skins, "crs_mippy"), "ミッピーの姿");
            vis = find(D.kind > 0 & D.kind ~= 4);
            used = intersect(vis, double(unique(W.Grid(:)))');
            tc.verifyTrue(all(D.tile(used) >= 1), "見えるブロックに絵");
            tc.verifyGreaterThanOrEqual(numel(D.atlas.pages), 1);
            tc.verifyTrue(startsWith(string(D.atlas.pages{1}), "data:image/jpeg;base64,"));
        end

        function appSettings(tc)
            % アプリ: CraftedSlide の設定はすべて画面にある (設定はアプリから)。画面の文には英語の訳がある
            S = CraftedSlideApp.Spec;
            spec = string(S(:, [1 2 3 4 4 6]));                  % 名前・タブ・見出し・種類・(空き)・説明
            items = strings(0, 1);                                % 選択肢 (drop) と数の組 (pair) の見出し
            for i = find(spec(:, 4) == "drop" | spec(:, 4) == "pair")'
                a = S{i, 5}; if spec(i, 4) == "drop", a = a{1}; else, a = [a{:}]; end
                items = [items; reshape(string(a), [], 1)]; %#ok<AGROW>
            end
            items = items(~cellfun(@isempty, regexp(items, "[ぁ-んァ-ン一-龥]", "once")));
            own = setdiff(string(fieldnames(crs.defaultConfig())), string(fieldnames(slc.defaultConfig())));
            own = [own; "pdfFile"; "scriptFile"; "dictFile"; "outDir"; "ttsEngine"; "voice"; "ojtVoice"; "kokoroVoice"; "ttsCommand"; "converter"; "pdftoppm"];
            tc.verifyEmpty(setdiff(own, spec(:, 1)), "画面に無い設定");
            L = readlines(fullfile(crs.root(), "resources", "i18n_en.csv"), Encoding="UTF-8");
            L = L(strlength(L) > 0);
            ja = string(regexp(L(2:end), '^"((?:[^"]|"")*)",', "tokens", "once"));
            words = [spec(:, 3); spec(spec(:, 6) ~= "", 6); items; CraftedSlideApp.Tabs(2, :)'];
            words = words(~cellfun(@isempty, regexp(words, "[ぁ-んァ-ン一-龥]", "once")));   % 日本語の文だけ (ffmpeg などはそのまま)
            tc.verifyEmpty(setdiff(words, ja), "英語の訳が無い文");
        end

        function appMake(tc)
            % アプリの窓: 設定を入れて出すと同じ。［書き出す］で .mcworld と .html、設定のファイルに保存して読み戻せる
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            [cfg0] = makeDemo(Dir=tc.Dir, Speech=false);
            c = crs.defaultConfig();
            c.pdfFile = cfg0.pdfFile; c.scriptFile = cfg0.scriptFile; c.title = "アプリ見本"; c.outDir = fullfile(tc.Dir, "app_out");
            c.speech = false; c.pages = [1 2 3 4]; c.tilePixels = 64; c.layout = "rooms"; c.mapSize = [300 120];
            app = CraftedSlideApp(c); app.Remember = false; tc.addTeardown(@() delete(app.Fig));
            g = app.getConfig();
            for f = ["pdfFile", "scriptFile", "title", "outDir", "speech", "pages", "tilePixels", "layout", "mapSize"]
                tc.verifyEqual(g.(f), crs.normConfig(c).(f), f);
            end
            out = app.make();
            tc.verifyTrue(isfile(out.mcworld)); tc.verifyTrue(isfile(out.html));
            tc.verifyEqual(app.Last.mcworld, out.mcworld);
            f = fullfile(tc.Dir, "proj.json");
            app.saveProject(f);
            r = CraftedSlideApp.readConfig(f);
            tc.verifyEqual(r.pages, [1 2 3 4]); tc.verifyEqual(r.title, "アプリ見本"); tc.verifyEqual(r.pdfFile, string(cfg0.pdfFile));
        end

        function mapWorld(tc)
            % 地図のワールド (作り物の地図、東西に長い): 地点・柵・ヒント。ボタンを押すと柵が開き、歩いて次の地点へ行ける。
            % 最後の地点は建物の入口で、入口の NPC と話すと建物の中の部屋 (MSIPLab) に入る
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            [~, mcworld, info] = makeMapDemo(Dir=tc.Dir, Speech=false, MapData=synthMap(false));
            tc.verifyEqual(info.layout, "map");
            G = info.map;
            tc.verifyEqual([G.nodes.fenced], [false true true true true], "最初の地点だけ柵が無い");
            tc.verifyEqual(G.nodes(1).name, "正門", "@at name=");
            tc.verifyEqual([G.nodes.room], ["" "" "" "" "MSIPLab"]);
            tc.verifyGreaterThan(G.nodes(5).c(1), 22, "入口は建物の東");
            P = crs.preview(mcworld);
            W = P.world;
            tc.verifyEqual(W.Layout, "map");
            tc.verifyTrue(P.ok, strjoin(P.issues.Message(P.issues.Level == "エラー"), newline));
            tc.verifyEmpty(P.issues(P.issues.Level == "注意", :), strjoin(P.issues.Message(P.issues.Level == "注意"), newline));
            tc.verifyEqual(W.roomAt(W.Player.pos), 1, "開いたら地点 1 に立つ");
            tc.verifyEqual(numel(W.Rooms), 5);
            tc.verifyGreaterThan(W.Rooms(5).door, 0, "地点 5 に入口の NPC");
            tc.verifyGreaterThan(W.compAt(W.Npcs(W.Rooms(5).npc).pos), 0, "MSIPLab は閉じた部屋");
            R = P.routes;
            to = @(k, b) R.To(R.Room == k & R.Button == b);
            tc.verifyEqual(to(1, "次へ"), 2);
            tc.verifyEqual([to(2, "dB"), to(2, "%"), to(2, "秒")], [3 4 4]);
            tc.verifyEqual(to(4, "次へ"), 3);
            tc.verifyEqual(to(3, "DCT"), 5);
            tc.verifyEqual(to(5, "MSIPLab に入る"), 5);
            tc.verifyTrue(contains(R.Action(R.Room == 5 & R.Button == "MSIPLab に入る"), "建物の中の部屋へ入る"));
            tc.verifyEqual(to(5, "最初の地点へ"), 1);
            walkRows = R(R.To > 0 & R.To ~= R.Room & ~contains(R.Action, "へ移る"), :);   % 歩いて行く行き先 (［最初の地点へ］は移る)
            tc.verifyTrue(all(contains(walkRows.Action, "歩いて") & ~contains(walkRows.Action, "行けない")), "どの行き先にも歩いて行ける");
            tc.verifyTrue(all(contains(walkRows.Action, "柵を開ける")));
            d = jsondecode(fileread(fullfile(info.worldDir, "behavior_packs", "crs_bp", "dialogue", "crs.diag.json")));
            tags = string({d.minecraft_npc_dialogue.scenes.scene_tag});
            tc.verifyTrue(all(ismember(["crs_h1_2", "crs_h2_3", "crs_h2_4", "crs_h4_3", "crs_h3_5", "crs_d5"], tags)), "ヒントと入口の場面");
            tc.verifyTrue(contains(W.Chat(end), "OpenStreetMap"), "地図の出典をチャットに出す");
            src = W.scene("crs_src"); s1 = W.scene("crs_s1");
            tc.verifyTrue(contains(src.text, "OpenStreetMap") && ~contains(s1.text, "OpenStreetMap"), "地図の出典は最初の話と別の画面 (長いと枠で切れる)");
            tc.verifyTrue(any([s1.buttons.name] == "地図の出典"));
            % 入口の NPC の［MSIPLab に入る］で部屋に入る
            s5 = W.scene("crs_d5");
            for c = s5.buttons(1).cmds(:)', W.exec(c, "test"); end
            tc.verifyEqual(W.roomAt(W.Player.pos), 5);
            tc.verifyGreaterThan(W.compAt(W.Player.pos), 0, "部屋の中に立つ");
        end

        function mapInnerRooms(tc)
            % 建物の続き (@at room= だけ)・英語 (cfg.language="en")・ページを選ぶ (cfg.pages)。
            % 図書館の 1F → 2F (隣の部屋へ歩く、問題) → 正解は A棟、間違いは教育学部棟 (外) → A棟。A棟は Lab の広間に 2 枚 (ゴール)
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            makeMapDemo(Dir=tc.Dir, Speech=false, MapData=synthMap(false));      % 5 ページの PDF を作るため
            md = fullfile(tc.Dir, "inner.md");
            writelines(["# slide 1", "Welcome.", "@at place=""新大中門"" name=""Main Gate""", "@art home", "", ...
                "# slide 2", "Floor one.", "@at place=""中央図書館"" name=""Library"" room=""1F""", "", ...
                "# slide 3", "Floor two. A quiz.", "@at room=""2F""", ...
                "@quiz id=q1 q=""2+2?"" choices=""4|5"" answer=1", "@branch on=q1 c1=slide:5 c2=slide:4", "", ...
                "# slide 4", "Detour.", "@at place=""教育学部棟"" name=""Education""", "@goto slide:5", "", ...
                "# slide 5", "The lab.", "@at place=""工学部　A棟"" name=""Bldg A"" room=""Lab""", "", ...
                "# slide 6", "The end.", "@at room=""Lab""", "@art home"], md, Encoding="UTF-8");
            cfg = crs.defaultConfig();
            cfg.pdfFile = fullfile(tc.Dir, "mapdemo.pdf"); cfg.scriptFile = md; cfg.title = "inner";
            cfg.layout = "map"; cfg.mapSize = [200 80]; cfg.speech = false; cfg.language = "en";
            cfg.pages = [1 2 3 4 5 5];
            [mcworld, info] = crs.exportWorld(cfg, fullfile(tc.Dir, "inner_out"), MapData=synthMap(false));
            tc.verifyEqual(info.n, 6, "cfg.pages の数がスライドの数");
            G = info.map;
            tc.verifyEqual([G.nodes.base], [1 2 2 4 5 5]);
            tc.verifyEqual([G.nodes.fenced], [false true false true true false], "建物の続きは柵が要らない");
            tc.verifyEqual(G.nodes(3).npc([2 3]), G.nodes(2).npc([2 3]), "同じ建物の部屋は同じ高さに東へ並ぶ");
            tc.verifyEqual(G.nodes(3).board(1) - G.nodes(2).board(1), info.cols + 4 + 3, "隣の部屋 (壁 1 枚を挟む)");
            tc.verifyEqual(G.nodes(6).board(1) - G.nodes(5).board(1), info.cols + 4, "同じ部屋 (広間) の板は横に並ぶ");
            tc.verifyEqual(G.nodes(6).board([2 3]), G.nodes(5).board([2 3]));
            tc.verifyTrue(any(G.plaza == sprintf("fill %d %d %d %d %d %d air", G.nodes(2).board(1) + info.cols + 3, ...
                G.nodes(2).npc(2), G.nodes(2).board(3) + 9, G.nodes(2).board(1) + info.cols + 3, G.nodes(2).npc(2) + 2, G.nodes(2).board(3) + 10)), "1F と 2F の間の入口");
            P = crs.preview(mcworld); W = P.world;
            tc.verifyTrue(P.ok, strjoin(P.issues.Message(P.issues.Level == "エラー"), newline));
            tc.verifyEqual([W.Rooms.base], [1 2 2 4 5 5], "プレビューも建物を知る (tag crs_inK)");
            for i = find(string({W.Npcs.type}) == "crs:mippy")      % 腕を広げたミッピーが壁・柵に入らない (先生 2026-12-24)
                p = W.Npcs(i).pos;
                for d = [1 0 0; -1 0 0; 0 0 1; 0 0 -1; 1 1 0; -1 1 0; 0 1 1; 0 1 -1]'
                    tc.verifyFalse(W.isSolid(p + d'), sprintf("ミッピー %d の隣 (%d %d %d) が空いている", i, d));
                end
            end
            R = P.routes;
            to = @(k, b) R.To(R.Room == k & R.Button == b);
            tc.verifyEqual(to(2, "Next"), 3, "英語のボタン");
            tc.verifyTrue(contains(R.Action(R.Room == 2 & R.Button == "Next"), ["建物の中を歩いて地点 3 へ", "歩いて"]), "隣の部屋へは歩く (飛ばない)");
            tc.verifyTrue(contains(R.Action(R.Room == 5 & R.Button == "Next"), "建物の中を歩いて地点 6 へ"), "広間の右の板へ歩く");
            tc.verifyEqual([to(3, "4"), to(3, "5")], [5 4], "選択肢ごとの行き先 (@branch c1= c2=)");
            tc.verifyEqual(info.routes(3).dest, [5 4]);
            tc.verifyTrue(contains(R.Action(R.Room == 3 & R.Button == "4"), "You chose: 4") && ~any(contains(R.Action, "Correct!")), ...
                "答えたその場で正解・不正解を出さない (行き先で分かる)");
            build = readlines(fullfile(info.worldDir, "behavior_packs", "crs_bp", "functions", "crs", "build.mcfunction"));
            a = G.nodes(1).art; b1 = G.nodes(1).board; tc.verifyEqual(a.topLeft, [b1(1), b1(5) + 5, b1(3)], "外の地点の絵は板の上 (板と左右をそろえる)");
            tc.verifyEqual(nnz(startsWith(build, "setblock") & contains(build, "crs:a1_")), 4 * info.cols, "外の地点の飾りの絵は、横がスライドの板と同じ・縦 4 ブロック");
            tc.verifyTrue(any(build == sprintf("fill %d %d %d %d %d %d stone_bricks", b1(1) - 1, b1(5) + 2, b1(3), b1(4) + 1, b1(5) + 6, b1(3))), "絵の後ろと枠は壁 (壁を上へのばす)");
            bj = jsondecode(fileread(fullfile(info.worldDir, "behavior_packs", "crs_bp", "blocks", "a1_1_1.json")));
            mi = bj.minecraft_block.components.minecraft_material_instances;
            tc.verifyEqual(string(mi.south.texture), "crs_a1_1_1", "絵は表 (南) の面だけ");
            tc.verifyEqual(string(mi.x_.texture), "crs_back", "ほかの面は裏の絵 (裏から見て並びが逆に見えない)");
            tc.verifyTrue(any(build == sprintf("setblock %d %d %d crs:a1_1_1", a.topLeft)));
            a6 = G.nodes(6).art; tc.verifyEqual(a6.right, [-1 0], "部屋の絵は南の壁 (北を向いて読める)");
            tc.verifyTrue(isfile(fullfile(info.worldDir, "resource_packs", "crs_rp", "textures", "blocks", "crs_a6_4_9.png")));
            tc.verifyTrue(all(contains(R.Action(R.Room == 3 & ismember(R.Button, ["4" "5"])), ["建物の外へ出る", "歩いて"])), "外へ出て歩く");
            tc.verifyFalse(any(contains(R.Action, "行けない")));
            tc.verifyEqual(to(5, "Enter Lab"), 5);
            tc.verifyEqual(to(5, "Next"), 6);
            tc.verifyTrue(any(R.Room == 6 & R.Button == "Goal!"));
            d = jsondecode(fileread(fullfile(info.worldDir, "behavior_packs", "crs_bp", "dialogue", "crs.diag.json")));
            sc = d.minecraft_npc_dialogue.scenes; tags = string({sc.scene_tag});
            tc.verifyFalse(any(ismember(["crs_d3", "crs_d6", "crs_h2_3", "crs_h5_6"], tags)), "続きの部屋に入口・ヒントの場面は無い");
            tc.verifyEqual(string(sc(tags == "crs_s1").npc_name.rawtext.text), "Mippy");
            tc.verifyEqual(string(sc(tags == "crs_s2").npc_name.rawtext.text), "Guide", "解説はガイド (ミッピーは最初・問題・最後)");
            tc.verifyEqual(string(sc(tags == "crs_s3").npc_name.rawtext.text), "Mippy");
            h = string(sc(tags == "crs_h3_5").text.rawtext.text);
            tc.verifyTrue(startsWith(h, "Next: Bldg A, Lab. Go "), h);
        end

        function mapThemeTrophyQr(tc)
            % 部屋の雰囲気 (@theme)・金の博士の帽子 (@trophy)・QR コード (@qr)・長い選択肢の注意 (MSIP Quest で使うもの)
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            makeMapDemo(Dir=tc.Dir, Speech=false, MapData=synthMap(false));      % 5 ページの PDF を作るため
            md = fullfile(tc.Dir, "quest.md"); url = "https://www.eng.niigata-u.ac.jp/~msiplab/";
            writelines(["# slide 1", "ようこそ。", "@at place=""新大中門"" name=""正門""", "", ...
                "# slide 2", "図書館の技術。決まる。", "@at place=""中央図書館"" name=""図書館"" room=""広間""", "@theme ocean", ...
                "@quiz id=q1 q=""どれ？"" choices=""カーネルとの局所的な内積|いいえ"" answer=1", "", ...
                "# slide 3", "研究室。", "@at place=""工学部　A棟"" name=""A棟"" room=""Lab""", "@trophy", "@qr msiplab url=""" + url + """", "", ...
                "# slide 4", "金の帽子。", "@at place=""教育学部棟"" name=""ゴール""", "@trophy", "@qr msiplab url=""" + url + """ label=""ホームページ"""], ...
                md, Encoding="UTF-8");
            cfg = crs.defaultConfig();
            cfg.pdfFile = fullfile(tc.Dir, "mapdemo.pdf"); cfg.scriptFile = md; cfg.title = "quest";
            cfg.layout = "map"; cfg.mapSize = [200 80]; cfg.speech = false; cfg.pages = [1 2 3 4];
            [mcworld, info] = crs.exportWorld(cfg, fullfile(tc.Dir, "quest_out"), MapData=synthMap(false));
            tc.verifyTrue(any(contains(info.msgs, "選択肢「カーネルとの局所的な内積」が長く")), "長い選択肢に注意 (全角 8 文字まで)");
            tc.verifyFalse(any(contains(info.msgs, "「いいえ」")));
            fm = info.msgs(contains(info.msgs, "重なって"));       % 統合版の文字で重なる字 (crs.fontCheck)
            tc.verifyEqual(numel(fm), 1, "「術」のあるスライドだけに注意"); tc.verifyTrue(startsWith(fm, "スライド 2: 「術」"));
            [f, m] = crs.fontCheck(["条件と業務", "衛星を渡す娘"]);
            tc.verifyEqual(f, ["件", "衛", "務", "渡"], "「娘」は会話の画面で正しく出たので含めない"); tc.verifyTrue(contains(m, "重なって表示されます"));
            [f, m] = crs.fontCheck("决まる"); tc.verifyEqual(f, "决"); tc.verifyTrue(contains(m, "おそれ"), "確かめていない字は「おそれ」");
            tc.verifyEmpty(crs.fontCheck("決まる・定まる・技法"), "日本語の「決」は当てはまらない");
            G = info.map;
            tc.verifyTrue(any(contains(G.plaza, "prismarine hollow")) && any(endsWith(G.plaza, "dark_prismarine")), "建物の部屋の壁・床が @theme ocean");
            tc.verifyTrue(any(endsWith(G.plaza, "stone_bricks hollow")), "@theme の無い建物は既定の石");
            t = G.nodes(4).trophy; b4 = G.nodes(4).board;
            tc.verifyEqual(t.topLeft(2) - 2, b4(5) + 3, "帽子は板の上に浮かぶ (板の上に 1 段あける)");
            tc.verifyTrue(any(contains(G.plaza, "gold_block")) && any(contains(G.plaza, "yellow_wool")), "金の帽子と房");
            % 建物の部屋の帽子 (スライド 3): 地面の下の部屋の中 (入るまで見えない)。部屋は東へ 12 広く、板・ミッピーに重ならない
            t3 = G.nodes(3).trophy; b3_ = G.nodes(3).board;
            tc.verifyNotEmpty(t3, "部屋 (room=) のスライドにも帽子を置ける");
            tc.verifyLessThan(t3.topLeft(2) + 2, min(G.ground(:)), "部屋の帽子は地面の下 (外から見えない)");
            hollow = G.plaza(contains(G.plaza, "hollow")); bx = zeros(0, 6);
            for h = hollow', bx(end+1, :) = sscanf(h, "fill %d %d %d %d %d %d")'; end %#ok<AGROW>
            in = bx(:, 1) < t3.topLeft(1) - 3 & bx(:, 4) > t3.topLeft(1) + 7 & bx(:, 3) < t3.topLeft(3) - 6 & bx(:, 6) > t3.topLeft(3) & bx(:, 2) < t3.topLeft(2) - 2 & bx(:, 5) > t3.topLeft(2) + 2;
            tc.verifyEqual(nnz(in), 1, "帽子 (房まで) は 1 つの部屋の壁の内側");
            tc.verifyEqual(bx(in, 4) - bx(in, 1) - 1, info.cols + 4 + 2 + 12, "帽子の部屋の内側の幅は 12 広い");
            tc.verifyGreaterThan(t3.topLeft(1) - 3, b3_(4) + 1, "帽子は板の東 (板に重ならない)");
            tc.verifyFalse(any(contains(info.msgs, "@trophy")), "部屋の帽子に注意は出ない");
            build = readlines(fullfile(info.worldDir, "behavior_packs", "crs_bp", "functions", "crs", "build.mcfunction"));
            tc.verifyEqual(nnz(contains(build, "crs:t4_")), 15, "帽子の胴の南の面にロゴ (5×3)");
            tc.verifyEqual(nnz(contains(build, "crs:q3_")), 16, "研究室の壁に QR コード (4×4)");
            tc.verifyEqual(nnz(contains(build, "crs:t3_")), 15, "部屋の帽子の胴の南の面にもロゴ (5×3)");
            bj = fileread(fullfile(info.worldDir, "behavior_packs", "crs_bp", "blocks", "t3_2_1.json"));
            tc.verifyTrue(contains(bj, """south""") && contains(bj, "crs_gold") && contains(bj, "crs_t3_2_1"), "ロゴは南の面だけ、ほかの面は金の無地 (横の面にロゴの切れ端を出さない)");
            tc.verifyEqual(nnz(contains(build, "crs:q4_")), 0, "帽子の地点は QR コードを貼らない (ボタンだけ)");
            q = imread(fullfile(info.worldDir, "resource_packs", "crs_rp", "textures", "blocks", "crs_q3_1_1.png"));
            tc.verifyEqual(q(1, 1, :), uint8(cat(3, 255, 255, 255)), "QR コードの左上は白いふち (1 ビットの絵も白黒のまま)");
            tc.verifyEqual(q(62, 62, :), uint8(cat(3, 0, 0, 0)), "ふちの内側は黒 (位置合わせの印の外枠)");
            tc.verifyTrue(isfile(fullfile(info.worldDir, "resource_packs", "crs_rp", "textures", "blocks", "crs_t4_3_5.png")));
            d = jsondecode(fileread(fullfile(info.worldDir, "behavior_packs", "crs_bp", "dialogue", "crs.diag.json")));
            sc = d.minecraft_npc_dialogue.scenes; tags = string({sc.scene_tag});
            b = sc(tags == "crs_s4").buttons; nm = arrayfun(@(x) string(x.name.rawtext.text), b);
            tc.verifyTrue(any(nm == "ホームページ"), "QR コードのボタン (label)");
            c = string(b(nm == "ホームページ").commands);
            tc.verifyTrue(startsWith(c, "/tellraw @initiator") && contains(c, url), "統合版はチャットに url");
            b3 = sc(tags == "crs_s3").buttons; tc.verifyTrue(any(arrayfun(@(x) string(x.name.rawtext.text), b3) == "ホームページへ"), "既定の名前");
            P = crs.preview(mcworld);
            tc.verifyTrue(P.ok, strjoin(P.issues.Message(P.issues.Level == "エラー"), newline));
            tc.verifyTrue(all(isfinite(P.world.Rooms(4).board)), "帽子のロゴを板と間違えない");
            tc.verifyEqual(P.world.Rooms(4).board([3 6]), b4([3 6]));
            % 知らない雰囲気の名前は注意
            [~, T] = crs.readScript(md, 4); T.pos{T.kind == "theme"} = "nosuch"; R = crs.routes(T, 4);
            tc.verifyTrue(any(contains(R(2).msgs, "@theme の「nosuch」はありません")));
        end

        function mapBeamPlateCorrect(tc)
            % 行き先の光の柱・場所の名前の板・入口の人の正解の知らせ (@correct)・入口の外へ出るとき行き先を向く (2026-12-23)
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            makeMapDemo(Dir=tc.Dir, Speech=false, MapData=synthMap(false));      % 5 ページの PDF を作るため
            md = fullfile(tc.Dir, "beam.md");
            writelines(["# slide 1", "ようこそ。", "@at place=""新大中門"" name=""正門""", "", ...
                "# slide 2", "図書館。", "@at place=""中央図書館"" name=""図書館"" room=""広間""", ...
                "@quiz id=q1 q=""どれ？"" choices=""はい|いいえ"" answer=1", "@branch on=q1 c1=slide:3 c2=slide:4", "", ...
                "# slide 3", "研究室。", "@at place=""工学部　A棟"" name=""A棟"" room=""Lab""", "@correct ""正解です！ はいでした。""", "", ...
                "# slide 4", "ざんねん。", "@at place=""教育学部棟"" name=""回り道""", "@goto slide:2"], md, Encoding="UTF-8");
            cfg = crs.defaultConfig();
            cfg.pdfFile = fullfile(tc.Dir, "mapdemo.pdf"); cfg.scriptFile = md; cfg.title = "beam";
            cfg.layout = "map"; cfg.mapSize = [200 80]; cfg.speech = false; cfg.pages = [1 2 3 4];
            [mcworld, info] = crs.exportWorld(cfg, fullfile(tc.Dir, "beam_out"), MapData=synthMap(false));
            G = info.map; fd = fullfile(info.worldDir, "behavior_packs", "crs_bp", "functions", "crs");
            tc.verifyNotEmpty(G.nodes(3).beam, "行き先 (柵のある地点) に光の柱"); tc.verifyNotEmpty(G.nodes(4).beam);
            tc.verifyTrue(any(contains(G.plaza, "beacon")) && any(contains(G.plaza, "iron_block")), "床の下にビーコンと鉄の台");
            tc.verifyTrue(any(contains(readlines(fullfile(fd, "beam_3.mcfunction")), "light_blue_stained_glass")), "光らせる: 床をガラスに");
            tc.verifyEqual(nnz(contains(readlines(fullfile(fd, "beam_off.mcfunction")), "polished_andesite")), nnz(~cellfun(@isempty, {G.nodes.beam})), "消す: どの柱も床を石に戻す (戻り先の建物 2 も行き先)");
            build = readlines(fullfile(fd, "build.mcfunction"));
            tc.verifyEqual(nnz(contains(build, "crs:n3_")), 5, "建物の入口の門の上に名前の板 (横 5)");
            tc.verifyGreaterThan(nnz(contains(build, "crs:n4_")), 5, "外の地点は板の枠の上に名前の板");
            p = imread(fullfile(info.worldDir, "resource_packs", "crs_rp", "textures", "blocks", "crs_n4_1.png"));
            tc.verifyGreaterThan(double(p(5, 5, 3)), double(p(5, 5, 1)) + 60, "名前の板は MSIP Lab の青の地");
            d = jsondecode(fileread(fullfile(info.worldDir, "behavior_packs", "crs_bp", "dialogue", "crs.diag.json")));
            sc = d.minecraft_npc_dialogue.scenes; tags = string({sc.scene_tag});
            c1 = string(sc(tags == "crs_q2").buttons(1).commands);
            tc.verifyTrue(any(c1 == "/function crs/beam_3"), "答えると行き先に光の柱");
            tp = c1(startsWith(c1, "/tp @initiator")); f = str2double(split(extractAfter(tp, "facing "))); cc = G.nodes(3).c;
            tc.verifyEqual(f([1 3])', cc - 1, "入口の外へ出るとき、行き先の方を向く");
            d3 = sc(tags == "crs_d3");
            tc.verifyTrue(startsWith(string(d3.text.rawtext.text), "正解です！ はいでした。"), "正解の知らせは入口の人が");
            tc.verifyTrue(any(string(d3.on_open_commands) == "/function crs/beam_off"), "着いたら光の柱を消す");
            tc.verifyFalse(contains(string(sc(tags == "crs_s3").text.rawtext.text), "正解です"), "中のセリフには入れない");
            P = crs.preview(mcworld);
            tc.verifyTrue(P.ok, strjoin(P.issues.Message(P.issues.Level == "エラー"), newline));
        end

        function linkHandshake(tc)
            % MATLAB との連携 (crs.Link): SHA-1・WebSocket の握手の鍵 (RFC 6455 の例)・フレームの読み書き
            hex = @(d) lower(strjoin(string(dec2hex(d, 2))', ""));
            tc.verifyEqual(hex(crs.Link.sha1(uint8('abc'))), "a9993e364706816aba3e25717850c26c9cd0d89d");
            tc.verifyEqual(hex(crs.Link.sha1(uint8(repmat('a', 1, 1000)))), "291e9a6c66994949b57ba5e650361e98fc36b1ba");
            tc.verifyEqual(crs.Link.acceptKey("dGhlIHNhbXBsZSBub25jZQ=="), "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=");
            for n = [5 300 70000]
                f = crs.Link.frame(uint8(mod(1:n, 251)), 1, true);
                [fr, rest] = crs.Link.parseFrames([f f(1:3)]);
                tc.verifyEqual(numel(fr), 1); tc.verifyEqual(fr(1).payload, uint8(mod(1:n, 251))); tc.verifyEqual(numel(rest), 3);
            end
        end

        function linkWithMockGame(tc)
            % crs.Link をゲームの役 (MockGame) とつなぐ: 出来事の受け取り・命令と返事・人の位置・見本 (画像を描く・PSNR)
            port = 19200 + randi(500);
            L = crs.Link(Port=port); g = MockGame(port);
            tc.addTeardown(@() delete(g)); tc.addTeardown(@() delete(L));
            L.PollHook = @() g.pump();
            tc.verifyTrue(L.waitConnected(5));
            t0 = tic; while ~g.Shaken && toc(t0) < 5, g.pump(); pause(0.02); end
            tc.verifyTrue(g.Shaken && g.expectedAccept(), "握手");
            b = L.cmd("time set noon");
            tc.verifyEqual(b.statusCode, 0);
            tc.verifyEqual(L.playerPos(), [10 70 -5]);
            crs.linkDemo(L, Width=16, Run=false); L.flush(5);
            tc.verifyEqual(g.Subs, "PlayerMessage");
            g.say("!image coins"); g.say("!noise 0.1"); g.say("!stop");
            L.run(30);
            C = g.Commands;
            tc.verifyGreaterThan(sum(startsWith(C, "fill")), 20, "画像をブロックで描く");
            tc.verifyTrue(any(contains(C, "PSNR")), "PSNR をチャットに");
            tc.verifyTrue(any(contains(C, "処理を終えます")), "!stop で run が終わる");
            tc.verifyEmpty(L.Pending, "返事を待つ命令が残らない");
        end

        function mapSources(tc)
            % 地図の作り方: 生成 (cfg.mapSource="generated"。ネット・Mapping Toolbox なし) で書き出せる。
            % 書き出した絵と表 (crs.geo.writeMapImage) を手で決める地図 (mapSource="file") として読み直すと同じ地面と名前。
            % @at x=・z= はブロックの座標、lat・lon は地理データの地図だけ
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            M = crs.geo.genMap(Size=[240 120], Seed=3);
            tc.verifyEqual(crs.geo.genMap(Size=[240 120], Seed=3), M, "同じ種なら同じ地図");
            tc.verifyNotEqual(crs.geo.genMap(Size=[240 120], Seed=4).surf, M.surf, "種を変えると別の地図");
            tc.verifyTrue(all(ismember(["正門", "図書館", "中央広場", "1号館"], M.places.name)));
            makeMapDemo(Dir=tc.Dir, Speech=false, MapData=synthMap(false));      % 5 ページの PDF を作るため
            md = fullfile(tc.Dir, "gen.md");
            writelines(["# slide 1", "はじめ", "@at place=""正門""", "", "# slide 2", "図書館", "@at place=""図書館"" room=""L""", "", ...
                "# slide 3", "座標", "@at x=60 z=30", "", "# slide 4", "おわり", "@at place=""中央広場"""], md, Encoding="UTF-8");
            cfg = crs.defaultConfig();
            cfg.pdfFile = fullfile(tc.Dir, "mapdemo.pdf"); cfg.scriptFile = md; cfg.title = "gen"; cfg.speech = false;
            cfg.layout = "map"; cfg.mapSource = "generated"; cfg.mapSize = [240 120]; cfg.mapSeed = 3; cfg.pages = 1:4;
            [mcworld, info] = crs.exportWorld(cfg, fullfile(tc.Dir, "gen_out"));
            tc.verifyLessThanOrEqual(norm(info.map.nodes(3).c - [61 31]), 8, "@at x=60 z=30 → 格子の (61, 31) の近く (建物を避けてずれる)");
            P = crs.preview(mcworld);
            tc.verifyTrue(P.ok, strjoin(P.issues.Message(P.issues.Level == "エラー"), newline));
            [png, csv] = crs.geo.writeMapImage(M, fullfile(tc.Dir, "drawn", "campus.png"));
            tc.verifyTrue(isfile(png) && isfile(csv));
            c2 = cfg; c2.mapSource = "file"; c2.mapFile = png;
            M2 = crs.geo.loadMap(c2);
            tc.verifyEqual(M2.surf, M.surf, "絵の色から地面の種類");
            tc.verifyEqual(max(M2.bid(:)), max(M.bid(:)), "建物の数");
            tc.verifyEqual(sort(M2.places.name), sort(M.places.name), "表から名前");
            lib = M.places.bid(M.places.name == "図書館"); lib2 = M2.places.bid(M2.places.name == "図書館");
            tc.verifyEqual(M2.bTop(lib2) - M2.baseY, M.bTop(lib) - min(M.ground(M.bid == lib)), "表の階の数から建物の高さ");
            [~, i2] = crs.exportWorld(c2, fullfile(tc.Dir, "file_out"));
            tc.verifyEqual(i2.n, 4);
            writelines(["# slide 1", "x", "@at lat=37.86 lon=138.94"], md, Encoding="UTF-8");
            c3 = cfg; c3.pages = 1;
            tc.verifyError(@() crs.exportWorld(c3, fullfile(tc.Dir, "ll_out")), "crs:map", "生成の地図で lat・lon");
            % 地図に無い名前の割り当て (cfg.mapRemap): 最初は門、最後は広場、建物の入口は建物、看板は元の名前
            writelines(["# slide 1", "a", "@at place=""新大中門"" name=""正門""", "", "# slide 2", "b", "@at place=""理学部棟"" room=""L""", "", ...
                "# slide 3", "c", "@at place=""勝利の像""", "", "# slide 4", "d", "@at place=""工学部　A棟"" name=""ゴール"""], md, Encoding="UTF-8");
            c4 = cfg; c4.pages = 1:4;
            [~, i4] = crs.exportWorld(c4, fullfile(tc.Dir, "remap_out"));
            tc.verifyEqual(sum(contains(i4.msgs, "地図に無いので")), 4, "4 つの名前を割り当てたお知らせ");
            tc.verifyTrue(any(contains(i4.msgs, "「新大中門」は地図に無いので「正門」")) && any(contains(i4.msgs, "「工学部　A棟」は地図に無いので「中央広場」")));
            tc.verifyEqual(i4.map.nodes(2).name, "理学部棟", "名前 (name=) が無ければ元の名前が看板に");
            tc.verifyEqual(i4.map.nodes(4).name, "ゴール");
            tc.verifyTrue(~isempty(i4.map.nodes(2).door), "建物の入口は建物に割り当てる");
            c4.mapRemap = false;
            tc.verifyError(@() crs.exportWorld(c4, fullfile(tc.Dir, "noremap_out")), "crs:map", "割り当てを切ると、地図に無い名前はエラー");
        end

        function slideMargins(tc)
            % スライドの余白の点検 (crs.checkMargins): MSIP Quest・MSIP Lab ツアーのスライドは、字や図が左右の余白 (5%) に入らない。
            % 端まで塗った帯 (表紙・入口・下の帯) は見つけない。余白に入った図は見つける (先生の指摘 2026-12-24 の 4 ページ)
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            for f = ["samples/msipquest/msipquest-slides-ja.pdf", "samples/labtour/labtour-slides-ja.pdf"]
                T = crs.checkMargins(fullfile(crs.root(), f));
                tc.verifyEmpty(T, f + ": " + strjoin(string(T.page) + T.side, "・"));
            end
            tex = fullfile(tc.Dir, "wide.tex");
            writelines(["\documentclass{beamer}\usepackage{tikz}\begin{document}", "\begin{frame}{x}\begin{tikzpicture}\fill[blue] (0,0) rectangle (13,1);\end{tikzpicture}\end{frame}", "\end{document}"], tex);
            old = cd(tc.Dir); c = onCleanup(@() cd(old));
            [st, ~] = system("lualatex -interaction=nonstopmode wide.tex"); tc.assumeEqual(st, 0, "lualatex がありません");
            T = crs.checkMargins(fullfile(tc.Dir, "wide.pdf"));
            tc.verifyTrue(any(T.side == "右"), "右の余白に入った図を見つける");
        end

        function helpAssist(tc)
            % ヘルプ (［？ 聞く］): resources/help-ja.md はマニュアルから作り直したものと同じ (マニュアルを直したら tools/makeHelpText)。
            % 節に分かれ、質問に近い節が見つかる。AI に送るのは質問とマニュアルの節だけ。localOnly で外に送らない
            f = fullfile(crs.root(), "resources", "help-ja.md");
            a = readlines(f, Encoding="UTF-8"); a = a(1:find(a ~= "", 1, "last"));
            b = crs.helpText(); b = b(1:find(b ~= "", 1, "last"));
            tc.verifyEqual(a, b, "help-ja.md が古い (tools/makeHelpText で作り直す)");
            S = slc.helpIndex(f);
            tc.verifyGreaterThan(numel(S), 25);
            tc.verifyFalse(any(contains([S.text], ["\code", "\ui{", "\begin", "\ref"])), "LaTeX の命令が残らない");
            hit = slc.helpSearch("生成の地図を使うには？", S, 3);
            tc.verifyTrue(contains(S(hit(1)).title, "地図の作り方を選ぶ"));
            hit = slc.helpSearch("ミッピーの姿を変えたい", S, 3);
            tc.verifyTrue(any(contains(string({S(hit).title}), "ミッピー")));
            req = slc.helpAsk("生成の地図を使うには？", S(hit(1)), "anthropic", DryRun=true, App="CraftedSlide");
            tc.verifyTrue(contains(req.system, "CraftedSlide") && contains(req.user, "<question>"));
            tc.verifyError(@() slc.helpAsk("q", S(1), "openai", LocalOnly=true), "slc:localOnly");
            app = CraftedSlideApp(struct(localOnly=true, ollamaUrl="http://localhost:11500")); app.Remember = false;
            c = app.getConfig(); delete(app.Fig);
            tc.verifyTrue(c.localOnly); tc.verifyEqual(c.ollamaUrl, "http://localhost:11500", "AI の設定も画面に");
        end

        function mapWorldBlocked(tc)
            % 地図のワールド: 行き先が建物で囲まれて歩いて行けないと、プレビューがエラーにする
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            [~, mcworld] = makeMapDemo(Dir=tc.Dir, Speech=false, MapData=synthMap(true));
            P = crs.preview(mcworld);
            tc.verifyFalse(P.ok);
            tc.verifyTrue(any(contains(P.issues.Message, "地点 3 まで歩いて行けません")));
        end

        function mapWorldOnServer(tc)
            % 地図のワールドを統合版の公式サーバーで開く: 関数が全部読み込まれ、地形・板・NPC・柵ができ、柵が開く
            tc.assumeTrue(hasTool("pdftoppm"), "pdftoppm がありません");
            tc.assumeTrue(crs.Bds.available(), "統合版の公式サーバーがありません (crs.Bds.defaultDir)");
            [~, ~, info] = makeMapDemo(Dir=tc.Dir, Speech=false, MapData=synthMap(false));
            s = crs.Bds();
            tc.addTeardown(@() s.stop());
            s.start(info.worldDir);
            t0 = tic;
            while toc(t0) < 30 && ~crs.Bds.found(s.cmd("testfor @e[tag=crs_door5]", 0.5)), end
            G = info.map;
            tc.verifyTrue(crs.Bds.found(s.cmd("testfor @e[tag=crs_door5]")), "入口の NPC");
            for k = 1:5
                nd = G.nodes(k); b = nd.board;
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testforblock %d %d %d crs:s%d_1_1", b(1), b(5), b(3), k))), sprintf("地点 %d の板", k));
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testfor @e[tag=crs_npc%d]", k))), sprintf("地点 %d の NPC", k));
            end
            names = ["grass_block", "gray_concrete", "grass_path", "stone", "water", "smooth_stone"];
            for p = [5 5; 60 60; 30 70; 150 70; 195 75]'
                c = G.surf(p(1), p(2)); if c == 4, continue; end
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testforblock %d %d %d %s", p(1) - 1, G.ground(p(1), p(2)), p(2) - 1, names(c)))), "地面");
            end
            r = G.nodes(3).ring(1, :);
            tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testforblock %d %d %d oak_fence", r))), "柵");
            s.cmd("function crs/open_3"); pause(0.5);
            tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testforblock %d %d %d air", r))), "柵が開く");
            L = s.log();
            tc.verifyFalse(contains(L, "failed to load"), "読み込めない関数");
            tc.verifyFalse(contains(L, "[Blocks]"), "ブロックの定義の警告・エラー");
        end
    end
end

function M = synthMap(blocked)
% テスト用の作り物の地図 (東西 200 × 南北 80、ネットを使わない)。地点の名前は地図の見本と同じ。
% blocked: 理学部棟の地点のまわりを建物の輪で囲む (歩いて行けない)
nx = 200; nz = 80;
[I, J] = ndgrid(1:nx, 1:nz);
ground = 64 + floor(I / 30);                         % 東へゆるい坂 (30 ブロックで 1 段)
surf = ones(nx, nz); surf(:, 38:42) = 2; surf(100:102, :) = 3;   % 東西の車道・南北の歩道
bid = zeros(nx, nz); bTop = zeros(1, 0);
rects = [8 28 22 52; 140 8 156 24; 112 2 126 12];    % 建物 [x1 z1 x2 z2]: 工学部 A棟・中央図書館・教育学部棟
for b = 1:size(rects, 1)
    r = rects(b, :); m = I >= r(1) & I <= r(3) & J >= r(2) & J <= r(4);
    bid(m) = b; surf(m) = 4; ground(m) = min(ground(m)); bTop(b) = min(ground(m), [], "all") + 4;
end
if blocked
    d = max(abs(I - 70), abs(J - 62));
    m = d >= 14 & d <= 15; b = numel(bTop) + 1;
    bid(m) = b; surf(m) = 4; bTop(b) = max(ground(m)) + 5;
end
names = ["新大中門"; "新潟大学附属図書館中央図書館"; "理学部棟"; "教育学部棟"; "工学部　A棟"];
M = struct(ground=ground, surf=surf, bid=bid, bTop=bTop, ...
    places=table(names, ["gate"; "building"; "building"; "building"; "building"], [188; 148; 70; 119; 15], [40; 16; 62; 7; 40], [0; 2; 0; 3; 1], ...
    VariableNames=["name", "kind", "x", "z", "bid"]), ...
    attribution=["地図データ © OpenStreetMap contributors (ODbL)", "標高: 国土地理院 標高タイル (DEM5A・DEM10B)"], ...
    center=[37.8673 138.9424], scale=2, vscale=2, proj=projcrs(6676), baseY=64, size=[nx nz]);
end

function b = readBytes(f)
fid = fopen(f, "r"); b = fread(fid, inf, "*uint8"); fclose(fid);
end

function tf = hasTool(name)
[st, ~] = system("which " + name); tf = st == 0;
end
