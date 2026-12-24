classdef CraftedSlideApp < handle
    % CRAFTEDSLIDEAPP  CraftedSlide のアプリ (窓): PDF と台本から Minecraft のワールドとブラウザ版を書き出す
    %
    %   CraftedSlideApp                       % 前に使った設定で開く
    %   CraftedSlideApp("project.json")       % 設定のファイル (プロジェクト) を開く
    %   app = CraftedSlideApp(cfg)            % 設定 (crs.defaultConfig の形) を渡して開く
    %
    %   見た目と並びは AnimatedSlide に合わせる: 上の帯 (ロゴ・題名・版・画面の言語・開き直す・プロジェクト・終了)、
    %   スライド・台本・出力先のカード、工程のボタン (①〜⑤ と「次は」)、左にスライドの一覧 (場所・行き先)、右にタブ
    %   (スライド・設定。設定は見出しごとの小さなタブ)、下に操作のボタンと記録。配色は slc.uiTheme。
    %   設定はすべてこの窓から変える (項目の一覧は Spec。新しい設定はここと crs.defaultConfig と
    %   resources/i18n_en.csv とマニュアルに同時に足す)。最後に使った設定は prefdir の CraftedSlide/last.json に残る。
    %   単独アプリ (tools/buildApp) の入口は tools/crsAppMain。

    properties
        Fig matlab.ui.Figure
        Fields struct = struct()      % 設定の名前 → 部品 (カードの項目は CardVal)
        CardVal struct = struct(pdfFile=strings(1, 0), scriptFile="", outDir="")
        Cards struct = struct()       % カードの値の表示 (pdfFile・scriptFile・outDir)
        LogArea
        Last struct = struct(mcworld="", html="", outDir="")   % 最後に書き出したもの
        Previewed logical = false
        ProjectFile string = ""
        LangDrop
        Steps
        NextHint
        Table
        TabGroup
        SlideText
        SlideInfo
        Btn struct = struct()
        Rows struct = struct("no", {}, "place", {}, "text", {}, "dest", {}, "lines", {})   % スライドの一覧
        Remember logical = true       % 最後に使った設定を残す (テストは false)
        MapNote                       % 地図の出典の文 (地理データのときだけ出す)
    end

    properties (Constant)
        % 設定の項目: 名前・置き場所・見出し・種類・種類の引数・説明 (見出しと説明は日本語。crs.tr で訳す)
        % 置き場所 card = 上のカード、ほかは［設定］の中の小さなタブ (Tabs の 1 行目)
        Spec = {
            "pdfFile",     "card",   "スライド (PDF)",            "pdfs",  {},  "いくつでも。上から順につなぎ、ページの番号は通し番号になる"
            "scriptFile",  "card",   "台本 (.md)",                "file",  {"*.md", "台本 (*.md)"},  "# slide N の下にセリフ。@quiz・@branch・@goto・@at など"
            "outDir",      "card",   "出力先",                    "dir",   {},  "空なら台本の隣の <台本の名前>_out"
            "title",       "out",    "ワールドの名前",            "text",  {},  "空なら台本の名前"
            "dictFile",    "out",    "読みの辞書 (.csv)",         "file",  {"*.csv", "辞書 (*.csv)"},  "列は from,to,lang。声の読みだけを直す (無くてよい)"
            "html",        "out",    "ブラウザ版 (HTML) も書く",  "check", {},  "Minecraft なしで遊べる 1 つの HTML。.mcworld の隣に書く"
            "language",    "world",  "ワールドの中の言葉",        "drop",  {["日本語", "English"], ["ja", "en"]},  "ボタン・title・ヒントの言葉"
            "layout",      "world",  "ワールドの形",              "drop",  {["部屋 (ボタンで移る)", "地図 (場所を歩く)"], ["rooms", "map"]},  "地図の作り方は［地図］のタブで選ぶ (地理データ・生成・手で決める)"
            "pages",       "world",  "使う PDF のページ",         "vec",   {},  "空なら全部。例: 1 3 5 5 (台本のスライド k に、k 番目のページ。同じページを何度でも)"
            "slideCols",   "world",  "スライドの横のブロック数",  "int",   {[2 64]},  "縦は PDF の縦横比から"
            "tilePixels",  "world",  "ブロック 1 つの絵の画素",   "drop",  {["64", "128", "256"], [64 128 256]},  "大きいほどスライドの字がきれい。ワールドも大きくなる"
            "npcModel",    "world",  "話すキャラクターの姿",      "drop",  {["ミッピー (ブロックの体)", "ミッピー (絵の板)", "標準の NPC"], ["mippy", "mippyFlat", "npc"]},  "ミッピーは最初・問題・最後のスライドに立ち、ほかはガイド (標準の NPC)。ブロックの体は相手を見て、話しかけると杖を振る"
            "npcName",     "world",  "キャラクターの名前",        "text",  {},  "英語のワールドで「ミッピー」のままなら Mippy"
            "artDir",      "world",  "飾りの絵 (@art) のフォルダ", "dir",  {},  "空なら同梱の MSIP Lab のアイキャッチ (40 枚)"
            "roomGap",     "world",  "部屋の間隔 (ブロック)",     "int",   {[4 200]},  "部屋の形のとき"
            "roomsPerRow", "world",  "1 列に並べる部屋の数",      "int",   {[1 50]},  "部屋の形のとき"
            "baseY",       "world",  "部屋の床の高さ",            "int",   {[-50 300]},  "部屋の形のとき"
            "mapSource",   "map",    "地図の作り方",              "drop",  {["地理データ (OpenStreetMap・国土地理院)", "生成 (架空のキャンパス)", "手で決める (塗った絵)"], ["geo", "generated", "file"]},  "地理データは Mapping Toolbox とインターネットが要る。生成と手で決めるは要らない"
            "mapFile",     "map",    "地図の絵 (PNG)",            "file",  {"*.png", "地図の絵 (*.png)"},  "手で決めるとき。1 画素 = 1 ブロック、色で地面の種類。隣に同じ名前の .csv (name,x,z,kind,floors) があれば名前と階の数"
            "mapSeed",     "map",    "生成の種",                  "int",   {[0 999999]},  "生成のとき。同じ種なら同じ地図、変えると別の地図"
            "mapRemap",    "map",    "地図に無い名前を割り当てる", "check", {},  "台本の @at place= の名前が地図に無いとき、門・広場・建物に割り当てる (生成・手で決める地図で、本物の名前の台本を使える)。看板には元の名前が出る"
            "mapCenter",   "map",    "地図の真ん中 (緯度・経度)", "pair",  {"緯度", "経度"},  "地理データのとき。既定は新潟大学 五十嵐キャンパス"
            "mapSize",     "map",    "地図の大きさ (東西・南北)", "pair",  {"東西", "南北"},  "ブロックの数 (地理データと生成のとき。手で決めるときは絵の大きさ)"
            "mapScale",    "map",    "1 ブロックの長さ (m)",      "num",   {[0.25 20]},  "2 なら 480 ブロックで 960 m"
            "mapCache",    "map",    "地図のデータを取っておく所", "dir",  {},  "地理データのとき。OpenStreetMap と国土地理院の標高を、2 回目からはここから読む"
            "speech",      "voice",  "セリフの声を作る",          "check", {},  "音声合成が使えるとき。切ると字幕だけ"
            "ttsEngine",   "voice",  "音声合成",                  "drop",  {["Windows の標準の声", "Windows の新しい声 (WinRT)", "Open JTalk (日本語)", "Kokoro (英語)", "外部コマンド"], ["windows", "winrt", "pyopenjtalk", "kokoro", "command"]},  "日本語は Open JTalk か Windows の声、英語は Kokoro がよい"
            "voice",       "voice",  "Windows の声の名前",        "text",  {},  "Windows の声のとき。空なら既定の声"
            "ojtVoice",    "voice",  "Open JTalk の声",           "drop",  {["mei (女性)", "m001 (男性)"], ["mei", "m001"]},  "Open JTalk のとき"
            "kokoroVoice", "voice",  "Kokoro の声",               "text",  {},  "Kokoro のとき。例: af_heart"
            "ttsCommand",  "voice",  "外部コマンド",              "text",  {},  "外部コマンドのとき。{in} (UTF-8 の文) と {out} (WAV) を含める"
            "ffmpeg",      "voice",  "ffmpeg",                    "text",  {},  "声を .ogg にする。PATH にあれば ffmpeg のまま"
            "converter",   "voice",  "PDF を画像にする方法",      "drop",  {["Poppler (pdftoppm)", "Adobe Photoshop (Windows)"], ["pdftoppm", "photoshop"]},  "Photoshop で変換できないときは、自動で pdftoppm を使う"
            "pdftoppm",    "voice",  "pdftoppm",                  "text",  {},  "Poppler のとき。PATH にあれば pdftoppm のまま"
            "localOnly",   "ai",     "PC の外に送らない",          "check", {},  "オンなら、ヘルプ (［？ 聞く］) で PC の外の AI (ChatGPT・Claude・Gemini) を選べない (PC の中の Ollama と検索だけ)"
            "ollamaUrl",   "ai",     "Ollama の URL",              "text",  {},  "PC の中の LLM (Ollama) の場所。既定は http://localhost:11434"
            "theme",       "screen", "画面の明るさ",              "drop",  {["OS・MATLAB に合わせる", "ライト", "ダーク"], ["auto", "light", "dark"]},  "AnimatedSlide と同じ配色"
            }
        Tabs = ["out", "world", "map", "voice", "ai", "screen"; "書き出し", "ワールド", "地図", "声とツール", "AI (ヘルプ)", "画面"]
    end

    methods
        function app = CraftedSlideApp(arg)
            if isempty(which("crs.version")), run(fullfile(fileparts(mfilename("fullpath")), "crsSetup.m")); end
            slc.uiLang(getpref("VoicedSlide", "uiLang", "ja"));     % 画面の言語 (AnimatedSlide・VoicedSlide と共通の設定)
            cfg = CraftedSlideApp.lastConfig();
            if nargin >= 1
                if isstruct(arg), cfg = arg;
                elseif strlength(string(arg)) > 0, cfg = CraftedSlideApp.readConfig(string(arg)); app.ProjectFile = string(arg);
                end
            end
            cfg = crs.normConfig(cfg);
            app.Fig = uifigure(Name="CraftedSlide " + crs.version(), Position=[80 60 1280 820], ...
                Icon=CraftedSlideApp.logoFile(), CloseRequestFcn=@(~, ~) app.onClose());
            app.setTheme(cfg.theme);
            app.Fig.ThemeChangedFcn = @(~, ~) app.applyTheme();
            cover = slc.startCover(app.Fig, App="CraftedSlide", Logo=CraftedSlideApp.logoFile());
            g = app.build();
            app.setConfig(cfg);
            g.Visible = "on";
            slc.endCover(cover);
            slc.guardButtons(app.Fig, ExcludeFcn="onClose");
            if isempty(app.CardVal.pdfFile), app.log(crs.tr("PDF と台本を選んでください。")); end
        end

        function cfg = getConfig(app)
            % 画面の値から設定を作る
            cfg = crs.defaultConfig();
            for i = 1:size(app.Spec, 1)
                [name, place, ~, kind, ~] = app.Spec{i, 1:5};
                if place == "card", cfg.(name) = app.CardVal.(name); continue; end
                h = app.Fields.(name);
                switch kind
                    case {"file", "dir", "text"}, v = string(h.Value);
                    case {"int", "num"}, v = h.Value;
                    case "check", v = logical(h.Value);
                    case "drop", v = h.Value;
                    case "vec", v = str2num(char(h.Value)); %#ok<ST2NM>
                        if isempty(v), v = []; end
                    case "pair", v = [h(1).Value, h(2).Value];
                end
                cfg.(name) = v;
            end
            cfg = crs.normConfig(cfg);
        end

        function setConfig(app, cfg)
            % 設定を画面に入れる
            cfg = crs.normConfig(cfg);
            for i = 1:size(app.Spec, 1)
                [name, place, ~, kind, arg] = app.Spec{i, 1:5};
                v = cfg.(name);
                if place == "card", app.CardVal.(name) = v; continue; end
                h = app.Fields.(name);
                switch kind
                    case {"file", "dir", "text"}, h.Value = char(v);
                    case {"int", "num"}, h.Value = double(v);
                    case "check", h.Value = logical(v);
                    case "drop"
                        if ~any(arg{2} == v), v = arg{2}(1); end
                        h.Value = v;
                    case "vec", h.Value = strtrim(num2str(v));
                    case "pair"
                        if isscalar(v), v = [v v]; end
                        h(1).Value = v(1); h(2).Value = v(2);
                end
            end
            if ~isempty(app.MapNote) && isvalid(app.MapNote), app.MapNote.Visible = cfg.mapSource == "geo"; end
            app.setTheme(cfg.theme);
            app.refreshCards(); app.loadSlides(); app.refreshSteps();
        end

        function out = make(app)
            % ［▶ ワールドを書き出す］: ワールド (とブラウザ版) を書き出す
            cfg = app.getConfig(); app.saveLast(cfg);
            out = [];
            dlg = uiprogressdlg(app.Fig, Title=crs.tr("書き出し"), Message=crs.tr("ワールドを書き出しています…"), Indeterminate="on");
            c = onCleanup(@() close(dlg));
            t0 = tic;
            try
                out = crs.make(cfg, Progress=@(m) set(dlg, "Message", m));
            catch e
                app.log(crs.tr("書き出せませんでした: ") + e.message);
                uialert(app.Fig, e.message, crs.tr("書き出せませんでした"));
                return
            end
            app.Last = struct(mcworld=out.mcworld, html=out.html, outDir=out.outDir); app.Previewed = false;
            app.log(sprintf(crs.tr("書き出しました (%d 秒): %s"), round(toc(t0)), out.mcworld));
            if strlength(out.html) > 0, app.log(crs.tr("ブラウザ版: ") + out.html); end
            for m = reshape(string(out.info.msgs), 1, []), app.log("  " + crs.tr("注意: ") + m); end
            app.refreshSteps();
        end

        function P = preview(app, show)
            % ［下見］: 書き出したワールドを MATLAB の中で動かして確かめ、歩ける窓を開く
            if nargin < 2, show = true; end
            P = [];
            if ~app.hasWorld(), uialert(app.Fig, crs.tr("先に［▶ ワールドを書き出す］を押してください。"), crs.tr("下見")); return; end
            dlg = uiprogressdlg(app.Fig, Title=crs.tr("下見"), Message=crs.tr("ワールドを動かして確かめています…"), Indeterminate="on");
            c = onCleanup(@() close(dlg));
            P = crs.preview(app.Last.mcworld);
            I = P.issues;
            app.log(sprintf(crs.tr("下見: エラー %d・注意 %d"), nnz(I.Level == "エラー"), nnz(I.Level == "注意")));
            for k = find(I.Level ~= "情報")', app.log("  " + I.Level(k) + " " + I.Where(k) + ": " + I.Message(k)); end
            app.Previewed = true; app.refreshSteps();
            if show, delete(c); crs.previewWindow(P.world); end
        end

        function openProject(app, file)
            if nargin < 2
                [f, p] = uigetfile({'*.json', char(crs.tr("プロジェクト (*.json)"))}, char(crs.tr("プロジェクトを開く")));
                figure(app.Fig); if isequal(f, 0), return; end
                file = fullfile(p, f);
            end
            app.setConfig(CraftedSlideApp.readConfig(file)); app.ProjectFile = string(file);
            app.log(crs.tr("プロジェクトを開きました: ") + file);
        end

        function saveProject(app, file)
            if nargin < 2
                start = app.ProjectFile;
                if strlength(start) == 0 && strlength(app.CardVal.scriptFile) > 0, start = fullfile(fileparts(app.CardVal.scriptFile), "project.json"); end
                if strlength(start) == 0, start = "project.json"; end
                [f, p] = uiputfile({'*.json', char(crs.tr("プロジェクト (*.json)"))}, char(crs.tr("プロジェクトを保存")), char(start));
                figure(app.Fig); if isequal(f, 0), return; end
                file = fullfile(p, f);
            end
            slc.saveProject(file, app.getConfig()); app.ProjectFile = string(file);
            app.log(crs.tr("プロジェクトを保存しました: ") + file);
        end

        function log(app, msg)
            v = string(app.LogArea.Value); if isscalar(v) && v == "", v = strings(0, 1); end
            app.LogArea.Value = [v; string(datetime("now", Format="HH:mm:ss")) + "  " + string(msg)];
            scroll(app.LogArea, "bottom");
        end
    end

    methods (Access = private)
        function g = build(app)
            tr = @crs.tr;
            g = uigridlayout(app.Fig, [4 1], RowHeight={"fit", 46, "1x", 174}, Padding=[12 10 12 10], RowSpacing=8, Visible="off");
            % --- 上の帯 (AnimatedSlide と同じ並び) ---
            hd = uigridlayout(g, [2 1], RowHeight={30, 58}, Padding=0, RowSpacing=8);
            top = uigridlayout(hd, [1 9], ColumnWidth={30, "fit", "1x", "fit", "fit", "fit", "fit", "fit", "fit"}, Padding=0, ColumnSpacing=8);
            uiimage(top, ImageSource=CraftedSlideApp.logoFile(), ScaleMethod="fit", Tooltip=tr("MSIP Lab (新潟大学)"), Tag="logo");
            uilabel(top, Text="CraftedSlide", FontSize=18, FontWeight="bold", Tag="primary");
            uilabel(top, Text=crs.version() + tr("  ・  スライドとクイズで進む Minecraft のワールドを作ります"), Tag="muted", FontSize=11);
            app.LangDrop = uidropdown(top, Items=["🌐 日本語", "🌐 English"], ItemsData=["ja", "en"], Value=slc.uiLang(), ...
                Tooltip=tr("画面の言語 (選んだら［↻ 開き直す］)"), ValueChangedFcn=@(~, e) app.onUiLang(e.Value));
            uibutton(top, Text=tr("↻ 開き直す"), Tooltip=tr("選んだ言語でアプリを開き直します (設定はそのまま)"), ButtonPushedFcn=@(~, ~) app.restartApp());
            uibutton(top, Text=tr("？ 聞く"), Tooltip=tr("使い方を質問する (マニュアルをもとに AI が答える。AI を使わない検索だけもできる)"), ButtonPushedFcn=@(~, ~) app.onAskHelp());
            uibutton(top, Text=tr("プロジェクトを開く…"), ButtonPushedFcn=@(~, ~) app.openProject());
            uibutton(top, Text=tr("プロジェクトを保存"), ButtonPushedFcn=@(~, ~) app.saveProject());
            uibutton(top, Text=tr("終了"), ButtonPushedFcn=@(~, ~) app.onClose(), Tooltip=tr("CraftedSlide を閉じます (設定は次に開いたときに使います)"));
            cards = uigridlayout(hd, [1 3], Padding=0, ColumnSpacing=10);
            app.Cards.pdfFile    = app.card(cards, tr("スライド (PDF)"), tr("選ぶ…"), @() app.onChoosePdf());
            app.Cards.scriptFile = app.card(cards, tr("台本 (.md)"), tr("開く…"), @() app.onChooseScript());
            app.Cards.outDir     = app.card(cards, tr("出力先"), tr("変更…"), @() app.onChooseOut());
            % --- 工程 ---
            names = tr(["① スライド", "② 台本", "③ ワールド", "④ 書き出し", "⑤ 下見"]);
            sg = uigridlayout(g, [1 numel(names) + 1], ColumnWidth=[repmat({"1x"}, 1, numel(names)), {"2x"}], Padding=0, ColumnSpacing=6);
            app.Steps = gobjects(1, numel(names));
            for i = 1:numel(names), app.Steps(i) = uibutton(sg, Text=names(i), Tag="step", ButtonPushedFcn=@(~, ~) app.gotoStep(i)); end
            app.NextHint = uilabel(sg, Text="", Tag="hint", FontSize=12);
            % --- 真ん中: スライドの一覧とタブ ---
            mid = uigridlayout(g, [1 2], ColumnWidth={420, "1x"}, Padding=0, ColumnSpacing=10);
            app.Table = uitable(mid, ColumnName={"No", tr("場所"), tr("行き先"), tr("セリフ")}, ColumnWidth={34, 110, 104, "1x"}, ...
                RowName={}, SelectionType="row", Multiselect="off", SelectionChangedFcn=@(~, e) app.onSelectSlide(e));
            app.TabGroup = uitabgroup(mid);
            app.buildSlideTab(uitab(app.TabGroup, Title=tr("スライド")));
            app.buildSettingsTab(uitab(app.TabGroup, Title=tr("設定")));
            % --- 下: 操作のボタンと記録 ---
            bot = uigridlayout(g, [1 2], ColumnWidth={210, "1x"}, Padding=0, ColumnSpacing=10);
            btns = uigridlayout(bot, [5 1], RowSpacing=5, Padding=0);
            app.Btn.make = uibutton(btns, Text="▶ " + tr("ワールドを書き出す"), FontWeight="bold", FontSize=13, Tag="primaryFill", ...
                Tooltip=tr("ワールド (.mcworld) と、ブラウザ版 (.html) を書き出す"), ButtonPushedFcn=@(~, ~) app.make());
            app.Btn.preview = uibutton(btns, Text=tr("🔍 下見 (中を歩く)"), ButtonPushedFcn=@(~, ~) app.preview(), ...
                Tooltip=tr("書き出したワールドを MATLAB の中で動かして確かめ、中を歩ける窓を開く"));
            app.Btn.minecraft = uibutton(btns, Text=tr("🧱 Minecraft で開く"), ButtonPushedFcn=@(~, ~) app.openFile(app.Last.mcworld), ...
                Tooltip=tr(".mcworld を開きます (Minecraft Education か統合版に取り込まれます)"));
            app.Btn.browser = uibutton(btns, Text=tr("🌐 ブラウザ版を開く"), ButtonPushedFcn=@(~, ~) app.openFile(app.Last.html), ...
                Tooltip=tr("書き出した HTML をブラウザで開きます"));
            app.Btn.folder = uibutton(btns, Text=tr("📁 出力先を開く"), ButtonPushedFcn=@(~, ~) app.openFolder());
            app.LogArea = uitextarea(bot, Editable="off", FontName="monospace", FontSize=11, Value="");
            app.applyTheme();
        end

        function lbl = card(~, parent, caption, btnText, fcn)
            p = uipanel(parent, BorderType="none", Tag="card");
            gg = uigridlayout(p, [2 2], RowHeight={"fit", "fit"}, ColumnWidth={"1x", "fit"}, Padding=[8 6 8 6], RowSpacing=4);
            uilabel(gg, Text=caption, FontSize=11, Tag="muted");
            uibutton(gg, Text=btnText, ButtonPushedFcn=@(~, ~) fcn());
            lbl = uilabel(gg, Text=crs.tr("(未選択)"), FontWeight="bold");
            lbl.Layout.Row = 2; lbl.Layout.Column = [1 2];
        end

        function buildSlideTab(app, tab)
            g = uigridlayout(tab, [5 1], RowHeight={20, "1x", 20, 110, 26}, Padding=8, RowSpacing=4);
            uilabel(g, Text=crs.tr("セリフ"), Tag="muted", FontSize=11);
            app.SlideText = uitextarea(g, Editable="off");
            uilabel(g, Text=crs.tr("このスライドの @ 行と行き先"), Tag="muted", FontSize=11);
            app.SlideInfo = uitextarea(g, Editable="off", FontName="monospace", FontSize=11);
            bb = uigridlayout(g, [1 3], Padding=0, ColumnSpacing=6);
            uibutton(bb, Text=crs.tr("台本を開く (エディタ)"), ButtonPushedFcn=@(~, ~) app.editScript(), ...
                Tooltip=crs.tr("台本 (.md) をエディタで開きます。直したら［台本を読み直す］"));
            uibutton(bb, Text=crs.tr("台本を読み直す"), ButtonPushedFcn=@(~, ~) app.loadSlides());
            uilabel(bb, Text="");
        end

        function buildSettingsTab(app, tab)
            % 設定: 見出しごとの小さなタブ (AnimatedSlide と同じ)。列: 名前・欄・説明
            g = uigridlayout(tab, [1 1], Padding=6);
            sub = uitabgroup(g);
            for t = 1:size(app.Tabs, 2)
                st = uitab(sub, Title=crs.tr(app.Tabs(2, t)));
                rows = find(string(app.Spec(:, 2)) == app.Tabs(1, t));
                extra = 1 + (app.Tabs(1, t) == "map");      % 地図のタブは［地図を絵に書き出す…］の行も
                gg = uigridlayout(st, [numel(rows) + extra, 3], ColumnWidth={220, "1x", 280}, RowHeight=[repmat({"fit"}, 1, numel(rows) + extra - 1), {"1x"}], ...
                    Scrollable="on", RowSpacing=8, Padding=[12 10 12 10]);
                for r = 1:numel(rows), app.addRow(gg, r, rows(r)); end
                if app.Tabs(1, t) == "map"
                    bt = uibutton(gg, Text=crs.tr("地図を絵に書き出す…"), ButtonPushedFcn=@(~, ~) app.onExportMapImage());
                    bt.Layout.Row = numel(rows) + 1; bt.Layout.Column = 1;
                    hp = uilabel(gg, WordWrap="on", Tag="muted", FontSize=11, Text=crs.tr("今の作り方の地図を PNG と CSV に書き出し、手で決める地図の下書きにする (書き出した後、作り方を「手で決める」に切り替える)"));
                    hp.Layout.Row = numel(rows) + 1; hp.Layout.Column = [2 3];
                    note = uilabel(gg, WordWrap="on", Tag="muted", FontSize=11, VerticalAlignment="top", Text=crs.tr("地図のデータ: © OpenStreetMap contributors (ODbL)・国土地理院の標高タイル。配るときは出典を示してください (ワールドの中にも出ます)。"));
                    note.Layout.Row = numel(rows) + 2; note.Layout.Column = [1 3];
                    app.MapNote = note;                       % 生成・手で決める地図は地理データを使わないので出さない (Windows の気づき 2026-12-24)
                    app.Fields.mapSource.ValueChangedFcn = @(src, ~) set(app.MapNote, Visible=src.Value == "geo");
                elseif app.Tabs(1, t) == "ai"
                    v = uilabel(gg, WordWrap="on", Tag="muted", FontSize=11, VerticalAlignment="top", Text=crs.tr("AI は使い方の質問に答えるときだけ使います (無くてもアプリは全部動きます)。送るのは質問とマニュアルの節だけで、スライド・台本・ファイルは送りません。答える AI・モデル・API キーは［？ 聞く］の窓で選びます。"));
                    v.Layout.Row = numel(rows) + 1; v.Layout.Column = [1 3];
                elseif app.Tabs(1, t) == "screen"
                    v = uilabel(gg, Tag="muted", FontSize=11, VerticalAlignment="top", Text="CraftedSlide " + crs.version() + " / SlideCore " + slc.version());
                    v.Layout.Row = numel(rows) + 1; v.Layout.Column = [1 3];
                end
            end
        end

        function onAskHelp(app)
            % ヘルプ・アシスト (SlideCore の slc.helpWindow。resources/help-ja.md = マニュアルから作った文をもとに答える)
            f = fullfile(crs.root(), "resources", "help-ja.md");
            if ~isfile(f), app.log(crs.tr("ヘルプの文が見つかりません: ") + f); return; end
            slc.helpWindow(f, App="CraftedSlide", Cfg=app.getConfig(), Lang=slc.uiLang());
        end

        function onExportMapImage(app)
            % 今の作り方の地図を絵 (PNG) と名前の表 (CSV) に書き出し、作り方を「手で決める」にする
            cfg = app.getConfig();
            start = "map.png";
            if strlength(app.CardVal.scriptFile) > 0, start = fullfile(fileparts(app.CardVal.scriptFile), "map.png"); end
            [f, p] = uiputfile({'*.png', char(crs.tr("地図の絵 (*.png)"))}, char(crs.tr("地図を絵に書き出す…")), char(start));
            figure(app.Fig); if isequal(f, 0), return; end
            app.log(crs.tr("地図を作っています…")); drawnow;
            try
                M = crs.geo.loadMap(cfg);
                [png, csv] = crs.geo.writeMapImage(M, fullfile(p, f));
            catch err
                app.log(crs.tr("書き出せませんでした: ") + err.message); return
            end
            app.Fields.mapSource.Value = "file"; app.Fields.mapFile.Value = char(png);
            app.Fields.mapSize(1).Value = M.size(1); app.Fields.mapSize(2).Value = M.size(2);
            app.log(crs.tr("地図を書き出しました: ") + png + " / " + csv);
        end

        function addRow(app, gg, r, i)
            tr = @crs.tr;
            [name, ~, label, kind, arg, help] = app.Spec{i, :};
            lb = uilabel(gg, Text=tr(label), WordWrap="on"); lb.Layout.Row = r; lb.Layout.Column = 1;
            hp = uilabel(gg, Text=tr(help), WordWrap="on", Tag="muted", FontSize=11); hp.Layout.Row = r; hp.Layout.Column = 3;
            switch kind
                case {"file", "dir"}
                    p = uigridlayout(gg, [1 2], ColumnWidth={"1x", 40}, Padding=[0 0 0 0]);
                    h = uieditfield(p);
                    uibutton(p, Text="…", Tooltip=tr("選ぶ…"), ButtonPushedFcn=@(~, ~) app.browse(name, kind, arg));
                    ctl = p;
                case "text", h = uieditfield(gg); ctl = h;
                case {"int", "num"}
                    h = uieditfield(gg, "numeric", Limits=arg{1}, RoundFractionalValues=kind == "int"); ctl = h;
                case "check", h = uicheckbox(gg, Text=""); ctl = h;
                case "drop", h = uidropdown(gg, Items=tr(arg{1}), ItemsData=arg{2}); ctl = h;
                case "vec", h = uieditfield(gg, Placeholder=tr("空 = 全部")); ctl = h;
                case "pair"
                    p = uigridlayout(gg, [1 4], ColumnWidth={"fit", "1x", "fit", "1x"}, Padding=[0 0 0 0]);
                    uilabel(p, Text=tr(arg{1})); h1 = uieditfield(p, "numeric", ValueDisplayFormat="%.6g");
                    uilabel(p, Text=tr(arg{2})); h2 = uieditfield(p, "numeric", ValueDisplayFormat="%.6g");
                    h = [h1 h2]; ctl = p;
            end
            ctl.Layout.Row = r; ctl.Layout.Column = 2;
            for x = h(:)', if isprop(x, "Tooltip"), x.Tooltip = tr(help); end, end
            if name == "theme", h.ValueChangedFcn = @(s, ~) app.setTheme(s.Value); end
            if name == "pages", h.ValueChangedFcn = @(~, ~) app.loadSlides(); end
            app.Fields.(name) = h;
        end

        % ------------------------------------------------------------ カード・工程
        function onChoosePdf(app)
            [f, p] = uigetfile({'*.pdf', 'PDF (*.pdf)'}, char(crs.tr("スライドの PDF を選ぶ (いくつでも)")), MultiSelect="on");
            figure(app.Fig); if isequal(f, 0), return; end
            app.CardVal.pdfFile = reshape(string(fullfile(p, string(f))), 1, []);
            app.refreshCards(); app.loadSlides(); app.refreshSteps();
        end

        function onChooseScript(app)
            start = app.CardVal.scriptFile;
            if strlength(start) == 0 && ~isempty(app.CardVal.pdfFile), start = fileparts(app.CardVal.pdfFile(1)); end
            [f, p] = uigetfile({'*.md', char(crs.tr("台本 (*.md)"))}, char(crs.tr("台本を開く")), char(start));
            figure(app.Fig); if isequal(f, 0), return; end
            app.CardVal.scriptFile = string(fullfile(p, f));
            app.refreshCards(); app.loadSlides(); app.refreshSteps();
        end

        function onChooseOut(app)
            start = app.CardVal.outDir; if strlength(start) == 0, start = fileparts(app.CardVal.scriptFile); end
            d = uigetdir(char(start), char(crs.tr("出力先のフォルダを選ぶ")));
            figure(app.Fig); if isequal(d, 0), return; end
            app.CardVal.outDir = string(d); app.refreshCards();
        end

        function refreshCards(app)
            v = app.CardVal;
            pdf = crs.tr("(未選択)");
            if ~isempty(v.pdfFile)
                [~, n, e] = fileparts(v.pdfFile(1)); pdf = n + e;
                if numel(v.pdfFile) > 1, pdf = sprintf(crs.tr("%s ほか %d 個"), pdf, numel(v.pdfFile) - 1); end
            end
            app.Cards.pdfFile.Text = pdf; app.Cards.pdfFile.Tooltip = strjoin(v.pdfFile, newline);
            s = crs.tr("(未選択)"); if strlength(v.scriptFile) > 0, [~, n, e] = fileparts(v.scriptFile); s = n + e; end
            app.Cards.scriptFile.Text = s; app.Cards.scriptFile.Tooltip = v.scriptFile;
            o = v.outDir;
            if strlength(o) == 0
                o = crs.tr("(台本の隣)");
                if strlength(v.scriptFile) > 0, [sd, n] = fileparts(v.scriptFile); o = fullfile(sd, n + "_out"); end
            end
            app.Cards.outDir.Tooltip = o; t = o;               % 長いパスは右が切れるので、末尾 (親と自分のフォルダ) だけ
            parts = split(strip(o, "right", filesep), filesep);
            if numel(parts) > 2, t = "…" + filesep + strjoin(parts(end - 1:end), filesep); end
            app.Cards.outDir.Text = t;
        end

        function gotoStep(app, k)
            switch k
                case 1, app.onChoosePdf();
                case 2, app.onChooseScript();
                case 3, app.TabGroup.SelectedTab = app.TabGroup.Children(2);
                case 4, app.make();
                case 5, app.preview();
            end
        end

        function refreshSteps(app)
            v = app.CardVal;
            done = [~isempty(v.pdfFile) && all(isfile(v.pdfFile)), strlength(v.scriptFile) > 0 && isfile(v.scriptFile), ...
                true, app.hasWorld(), app.Previewed];
            cur = find(~done, 1); if isempty(cur), cur = numel(done); end
            th = app.theme();
            for i = 1:numel(app.Steps)
                b = app.Steps(i);
                if done(i) && i ~= cur
                    b.BackgroundColor = th.okFill; b.FontColor = th.okText; b.FontWeight = "normal";
                elseif i == cur
                    b.BackgroundColor = th.fill; b.FontColor = th.onPrimary; b.FontWeight = "bold";
                else
                    b.BackgroundColor = app.cardColor(); b.FontColor = th.muted; b.FontWeight = "normal";
                end
            end
            if cur == 3, cur = 4; end                         % ③ は既定のままでもよいので、①② が済めば ④ を勧める
            hints = crs.tr(["PDF を選んでください", "台本 (.md) を開いてください", "［設定］でワールドの形や声を決めます (既定のままでも可)", ...
                "［▶ ワールドを書き出す］で .mcworld とブラウザ版を作ります", "［🔍 下見］で確かめ、［🧱 Minecraft で開く］で遊べます"]);
            app.NextHint.Text = crs.tr("次は: ") + hints(cur);
            w = app.hasWorld();
            app.Btn.preview.Enable = w; app.Btn.minecraft.Enable = w; app.Btn.folder.Enable = w;
            app.Btn.browser.Enable = strlength(app.Last.html) > 0 && isfile(app.Last.html);
        end

        function tf = hasWorld(app)
            tf = strlength(app.Last.mcworld) > 0 && isfile(app.Last.mcworld);
        end

        % ------------------------------------------------------------ スライドの一覧
        function loadSlides(app)
            % 台本を読んで、スライドごとの場所・行き先・セリフを一覧にする (PDF は読まない)
            app.Rows = app.Rows([]); app.Table.Data = {}; app.showSlide(0);
            md = app.CardVal.scriptFile;
            if strlength(md) == 0 || ~isfile(md), return; end
            try
                txt = string(fileread(md, Encoding="UTF-8"));
                pg = str2num(char(app.Fields.pages.Value)); %#ok<ST2NM>
                tok = regexp(txt, '(?m)^#\s*slide\s+(\d+)', "tokens");
                nums = cellfun(@(c) str2double(c{1}), tok);
                n = max([nums(:); 0]); if ~isempty(pg), n = numel(pg); end
                if n == 0, return; end
                tmp = tempname; mkdir(tmp); c = onCleanup(@() rmdir(tmp, "s"));
                [S, T] = crs.readScript(md, n, tmp);
                R = crs.routes(T, n);
                for k = 1:n
                    r = R(k);
                    place = "";
                    if ~isempty(r.at)
                        place = r.at.name; if strlength(place) == 0, place = r.at.place; end
                        if strlength(r.at.room) > 0
                            if strlength(place) > 0, place = place + " / " + r.at.room; else, place = r.at.room; end
                        end
                    end
                    if strlength(place) == 0 && app.Fields.layout.Value == "rooms"   % 部屋の形: 部屋の番号と種類
                        if isempty(r.quiz), place = crs.tr("部屋") + " " + k; else, place = crs.tr("クイズの部屋") + " " + k; end
                    end
                    text = ""; if any(S.slide == k), text = string(S.text(find(S.slide == k, 1))); end
                    idx = find(T.slide == k)';
                    lines = strings(0, 1);
                    for i = idx
                        a = T.args{i}; kv = "";
                        if isstruct(a) && ~isempty(fieldnames(a))
                            f = string(fieldnames(a))';
                            kv = strjoin(arrayfun(@(x) x + "=" + strjoin(string(a.(x)), ","), f), " ");
                        end
                        lines(end+1, 1) = strtrim("@" + T.kind(i) + " " + strjoin([reshape(string(T.pos{i}), 1, []), kv], " ")); %#ok<AGROW>
                    end
                    app.Rows(k) = struct(no=k, place=place, text=text, dest=app.destText(r), lines=lines);
                end
                short = arrayfun(@(r) extractBefore(r.text + " ", min(61, strlength(r.text) + 1)), app.Rows);
                app.Table.Data = [num2cell((1:n)'), cellstr([app.Rows.place]'), cellstr([app.Rows.dest]'), cellstr(short(:))];
                for m = unique(vertcat(R.msgs))', app.log(crs.tr("台本: ") + m); end
                app.Table.Selection = 1; app.showSlide(1);
            catch e
                app.Table.Data = {}; app.log(crs.tr("台本を読めませんでした: ") + e.message);
            end
        end

        function s = destText(~, r)
            lab = @(t) string(t);
            if ~isempty(r.quiz)
                d = strings(1, numel(r.dest));
                for i = 1:numel(r.dest), if r.dest(i) == 0, d(i) = crs.tr("ゴール"); else, d(i) = lab(r.dest(i)); end, end
                s = crs.tr("クイズ → ") + strjoin(d, "/");
            elseif r.next == 0
                s = crs.tr("ゴール");
            else
                s = "→ " + r.next;
            end
        end

        function onSelectSlide(app, e)
            if isempty(e.Selection), return; end
            app.showSlide(e.Selection(1));
        end

        function showSlide(app, k)
            if k < 1 || k > numel(app.Rows), app.SlideText.Value = ""; app.SlideInfo.Value = ""; return; end
            r = app.Rows(k);
            app.SlideText.Value = r.text;
            info = sprintf(crs.tr("スライド %d  行き先: %s"), k, r.dest);
            if strlength(r.place) > 0, info = info + "  " + crs.tr("場所: ") + r.place; end
            app.SlideInfo.Value = [info; r.lines(:)];
        end

        function editScript(app)
            f = app.CardVal.scriptFile;
            if strlength(f) == 0 || ~isfile(f), uialert(app.Fig, crs.tr("台本 (.md) を開いてください。"), crs.tr("台本")); return; end
            if isdeployed, app.openFile(f); else, feval("edit", f); end   % 単独アプリでは OS の既定のアプリで開く (edit は Runtime に無い。feval で組み立ての依存から外す)
        end

        % ------------------------------------------------------------ ファイル・フォルダ
        function browse(app, name, kind, arg)
            h = app.Fields.(name); start = string(h.Value);
            if kind == "dir"
                p = uigetdir(char(start), char(crs.tr("フォルダを選ぶ")));
                figure(app.Fig); if isequal(p, 0), return; end
                h.Value = p;
            else
                [f, p] = uigetfile({arg{1}, char(crs.tr(arg{2}))}, char(crs.tr("ファイルを選ぶ")), char(start));
                figure(app.Fig); if isequal(f, 0), return; end
                h.Value = fullfile(p, f);
            end
        end

        function openFolder(app)
            d = app.Last.outDir;
            if strlength(d) == 0 || ~isfolder(d), uialert(app.Fig, crs.tr("まだ書き出していません。"), crs.tr("出力先")); return; end
            app.openFile(d);
        end

        function openFile(app, f)
            f = string(f);
            if strlength(f) == 0 || ~(isfile(f) || isfolder(f)), uialert(app.Fig, crs.tr("まだ書き出していません。"), "CraftedSlide"); return; end
            if ispc, winopen(f); elseif ismac, system("open """ + f + """"); else, system("xdg-open """ + f + """ >/dev/null 2>&1 &"); end
        end

        % ------------------------------------------------------------ 画面
        function th = theme(app)
            mode = "light";
            try %#ok<TRYNC>
                if app.Fig.Theme.BaseColorStyle == "dark", mode = "dark"; end
            end
            th = slc.uiTheme(mode);
        end

        function setTheme(app, v)
            try %#ok<TRYNC>
                theme(app.Fig, v);
            end
            if ~isempty(app.Steps), app.applyTheme(); end
        end

        function c = cardColor(app)
            try, base = app.Fig.Color; catch, base = [1 1 1]; end
            if mean(base) < 0.5, c = min(1, base + 0.06); else, c = [1 1 1]; end
        end

        function applyTheme(app)
            th = app.theme();
            for h = findall(app.Fig, Tag="primary")', h.FontColor = th.primary; end
            for h = findall(app.Fig, Tag="muted")', h.FontColor = th.muted; end
            for h = findall(app.Fig, Tag="hint")', h.FontColor = th.muted; end
            for h = findall(app.Fig, Tag="primaryFill")', h.BackgroundColor = th.fill; h.FontColor = th.onPrimary; end
            dark = mean(app.Fig.Color) < 0.5;
            for h = findall(app.Fig, Tag="logo")'     % ダークでは、文字を白くしたロゴを下地なしで (白い四角が目立たないように)
                h.BackgroundColor = "none";
                if dark, h.ImageSource = CraftedSlideApp.logoFile(true); else, h.ImageSource = CraftedSlideApp.logoFile(); end
            end
            for h = findall(app.Fig, Tag="card")', h.BackgroundColor = app.cardColor(); end
            if isfield(app.Btn, "make"), app.refreshSteps(); end
        end

        function onUiLang(~, v)
            setpref("VoicedSlide", "uiLang", v);
        end

        function restartApp(app)
            v = app.LangDrop.Value; setpref("VoicedSlide", "uiLang", v); slc.uiLang(v);
            cfg = app.getConfig(); pos = app.Fig.Position; last = app.Last; pf = app.ProjectFile; rem = app.Remember;
            app.saveLast(cfg); delete(app.Fig);
            clear crs.tr                                      % 訳の表を読み直す
            a = CraftedSlideApp(cfg); a.Fig.Position = pos; a.Last = last; a.ProjectFile = pf; a.Remember = rem; a.refreshSteps();
        end

        function onClose(app)
            try, app.saveLast(app.getConfig()); catch, end
            delete(app.Fig);
        end

        function saveLast(app, cfg)
            if ~app.Remember, return; end
            f = CraftedSlideApp.lastFile();
            if ~isfolder(fileparts(f)), mkdir(fileparts(f)); end
            slc.saveProject(f, cfg);
        end
    end

    methods (Static)
        function cfg = readConfig(file)
            % 設定のファイル (project.json) を読む (窓を開かずに使える。tools/crsAppMain の --make)
            % slc.loadProject と同じ (…File・…Dir の相対パスは設定のファイルの所から)。PDF はいくつでもなので自分で読む
            c = jsondecode(slc.readText(file));
            base = string(fileparts(slc.toAbs(file)));
            cfg = crs.defaultConfig();
            for f = string(fieldnames(c))'
                if ~isfield(cfg, f), continue; end
                v = c.(f);
                if isstring(cfg.(f)) || iscell(v), v = string(v); end
                if endsWith(f, ["File", "Dir"]) && isstring(v)
                    rel = strlength(v) > 0 & cellfun(@isempty, regexp(cellstr(v), '^([A-Za-z]:[\\/]|[\\/])', "once"));
                    v(rel) = fullfile(base, v(rel));
                end
                cfg.(f) = v;
            end
            cfg = crs.normConfig(cfg);
        end

        function cfg = lastConfig()
            cfg = crs.defaultConfig();
            f = CraftedSlideApp.lastFile();
            if isfile(f)
                try, cfg = CraftedSlideApp.readConfig(f); catch, end
            end
        end

        function f = lastFile()
            f = fullfile(prefdir, "CraftedSlide", "last.json");
        end

        function f = logoFile(dark)
            % ロゴの絵。dark = true なら、黒い文字と白いふちの灰色だけ明るさを逆にした絵 (一時フォルダに作る。色の部分はそのまま)
            f = fullfile(crs.root(), "resources", "logomsiplab.png");
            if nargin < 1 || ~dark, return; end
            out = fullfile(tempdir, "craftedslide-logo-dark.png");
            if isfile(out), f = out; return; end
            try
                [im, ~, a] = imread(f); x = double(im) / 255;
                gray = max(x, [], 3) - min(x, [], 3) < 0.12;      % 色の少ない画素 (文字・ふち)
                y = x; v = 1 - mean(x, 3);
                for k = 1:3, ch = y(:, :, k); ch(gray) = 0.08 + 0.87 * v(gray); y(:, :, k) = ch; end
                imwrite(y, out, Alpha=a); f = out;
            catch
            end
        end
    end
end
