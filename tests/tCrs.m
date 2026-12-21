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
            tc.verifyEqual(numel(dir(fullfile(rp, "textures", "blocks", "*.png"))), info.n * info.rows * info.cols);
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
            tc.verifyEqual(nnz(startsWith(build, "summon npc")), info.n);
            tc.verifyTrue(any(startsWith(build, "setworldspawn")));
            L = crs.nbt.readLevelDat(fullfile(w, "level.dat"));
            tc.verifyEqual(crs.nbt.get(L, "LevelName"), "CraftedSlide見本");
            tc.verifyEqual(double(crs.nbt.get(L, "GameType")), 2, "アドベンチャー (ブロックを壊せない)");
            tc.verifyEqual(double(crs.nbt.get(L, "SpawnX")), info.rooms(1).spawn(1));
            z = unzip(mcworld, fullfile(tc.Dir, "unz"));
            tc.verifyTrue(any(endsWith(string(z), filesep + "level.dat")) && isfile(fullfile(tc.Dir, "unz", "level.dat")), ".mcworld の一番上に level.dat");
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
            while toc(t0) < 20 && ~crs.Bds.found(s.cmd("testfor @e[type=npc,tag=crs_npc1]", 0.5)), end
            for k = 1:info.n
                r = info.rooms(k);
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testforblock %d %d %d stone_bricks", r.x0, r.y0, r.z0))), sprintf("部屋 %d の壁", k));
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testforblock %d %d %d crs:s%d_1_1", r.x0 + 3, r.y0 + info.rows + 1, r.z0, k))), sprintf("部屋 %d のスライドの左上", k));
                tc.verifyTrue(crs.Bds.found(s.cmd(sprintf("testfor @e[type=npc,tag=crs_npc%d]", k))), sprintf("部屋 %d の NPC", k));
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
        end
    end
end

function b = readBytes(f)
fid = fopen(f, "r"); b = fread(fid, inf, "*uint8"); fclose(fid);
end

function tf = hasTool(name)
[st, ~] = system("which " + name); tf = st == 0;
end
