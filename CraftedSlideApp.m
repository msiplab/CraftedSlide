classdef CraftedSlideApp < handle
    % CRAFTEDSLIDEAPP  CraftedSlide のアプリ (窓): PDF と台本から Minecraft のワールドとブラウザ版を書き出す
    %
    %   CraftedSlideApp                       % 前に使った設定で開く
    %   CraftedSlideApp("project.json")       % 設定のファイルを開く
    %   app = CraftedSlideApp(cfg)            % 設定 (crs.defaultConfig の形) を渡して開く
    %
    %   設定はすべてこの窓から変える (項目の一覧は Spec。新しい設定はここと crs.defaultConfig と
    %   resources/i18n_en.csv とマニュアルに同時に足す)。最後に使った設定は prefdir の CraftedSlide/last.json に残る。
    %   単独アプリ (tools/buildApp) の入口は tools/crsAppMain。

    properties
        Fig matlab.ui.Figure
        Fields struct = struct()      % 設定の名前 → 部品
        LogArea
        Last struct = struct(mcworld="", html="", outDir="")   % 最後に書き出したもの
        ProjectFile string = ""
        LangDrop
        Remember logical = true       % 最後に使った設定を残す (テストは false)
    end

    properties (Constant)
        % 設定の項目: 名前・タブ・見出し・種類・種類の引数・説明 (見出しと説明は日本語。crs.tr で訳す)
        Spec = {
            "pdfFile",     "make",  "スライドの PDF",            "pdfs",  {},  "いくつでも。上から順につなぎ、ページの番号は通し番号になる"
            "scriptFile",  "make",  "台本 (.md)",                "file",  {"*.md", "台本 (*.md)"},  "# slide N の下にセリフ。@quiz・@branch・@goto・@at など"
            "dictFile",    "make",  "読みの辞書 (.csv)",         "file",  {"*.csv", "辞書 (*.csv)"},  "列は from,to,lang。声の読みだけを直す (無くてよい)"
            "title",       "make",  "ワールドの名前",            "text",  {},  "空なら台本の名前"
            "outDir",      "make",  "書き出す先のフォルダ",      "dir",   {},  "空なら台本の隣の <台本の名前>_out"
            "html",        "make",  "ブラウザ版 (HTML) も書く",  "check", {},  "Minecraft なしで遊べる 1 つの HTML。.mcworld の隣に書く"
            "language",    "world", "ワールドの中の言葉",        "drop",  {["日本語", "English"], ["ja", "en"]},  "ボタン・title・ヒントの言葉"
            "layout",      "world", "ワールドの形",              "drop",  {["部屋 (ボタンで移る)", "地図 (本物の場所を歩く)"], ["rooms", "map"]},  "地図は［地図］のタブの設定と、Mapping Toolbox・インターネットが要る"
            "pages",       "world", "使う PDF のページ",         "vec",   {},  "空なら全部。例: 1 3 5 5 (台本のスライド k に、k 番目のページ。同じページを何度でも)"
            "slideCols",   "world", "スライドの横のブロック数",  "int",   {[2 64]},  "縦は PDF の縦横比から"
            "tilePixels",  "world", "ブロック 1 つの絵の画素",   "drop",  {["64", "128", "256"], [64 128 256]},  "大きいほどスライドの字がきれい。ワールドも大きくなる"
            "npcModel",    "world", "話すキャラクターの姿",      "drop",  {["ミッピー", "標準の NPC"], ["mippy", "npc"]},  "ミッピーは最初・問題・最後のスライドに立ち、ほかはガイド (標準の NPC)"
            "npcName",     "world", "キャラクターの名前",        "text",  {},  "英語のワールドで「ミッピー」のままなら Mippy"
            "artDir",      "world", "飾りの絵 (@art) のフォルダ", "dir",  {},  "空なら同梱の MSIP Lab のアイキャッチ (40 枚)"
            "roomGap",     "world", "部屋の間隔 (ブロック)",     "int",   {[4 200]},  "部屋の形のとき"
            "roomsPerRow", "world", "1 列に並べる部屋の数",      "int",   {[1 50]},  "部屋の形のとき"
            "baseY",       "world", "部屋の床の高さ",            "int",   {[-50 300]},  "部屋の形のとき"
            "mapCenter",   "map",   "地図の真ん中 (緯度・経度)", "pair",  {"緯度", "経度"},  "既定は新潟大学 五十嵐キャンパス"
            "mapSize",     "map",   "地図の大きさ (東西・南北)", "pair",  {"東西", "南北"},  "ブロックの数"
            "mapScale",    "map",   "1 ブロックの長さ (m)",      "num",   {[0.25 20]},  "2 なら 480 ブロックで 960 m"
            "mapCache",    "map",   "地図のデータを取っておく所", "dir",  {},  "OpenStreetMap と国土地理院の標高を、2 回目からはここから読む"
            "speech",      "voice", "セリフの声を作る",          "check", {},  "音声合成が使えるとき。切ると字幕だけ"
            "ttsEngine",   "voice", "音声合成",                  "drop",  {["Windows の標準の声", "Windows の新しい声 (WinRT)", "Open JTalk (日本語)", "Kokoro (英語)", "外部コマンド"], ["windows", "winrt", "pyopenjtalk", "kokoro", "command"]},  "日本語は Open JTalk か Windows の声、英語は Kokoro がよい"
            "voice",       "voice", "Windows の声の名前",        "text",  {},  "Windows の声のとき。空なら既定の声"
            "ojtVoice",    "voice", "Open JTalk の声",           "drop",  {["mei (女性)", "m001 (男性)"], ["mei", "m001"]},  "Open JTalk のとき"
            "kokoroVoice", "voice", "Kokoro の声",               "text",  {},  "Kokoro のとき。例: af_heart"
            "ttsCommand",  "voice", "外部コマンド",              "text",  {},  "外部コマンドのとき。{in} (UTF-8 の文) と {out} (WAV) を含める"
            "ffmpeg",      "voice", "ffmpeg",                    "text",  {},  "声を .ogg にする。PATH にあれば ffmpeg のまま"
            "converter",   "voice", "PDF を画像にする方法",      "drop",  {["Poppler (pdftoppm)", "Adobe Photoshop (Windows)"], ["pdftoppm", "photoshop"]},  "Photoshop で変換できないときは、自動で pdftoppm を使う"
            "pdftoppm",    "voice", "pdftoppm",                  "text",  {},  "Poppler のとき。PATH にあれば pdftoppm のまま"
            }
        Tabs = ["make", "world", "map", "voice"; "作る", "ワールド", "地図", "声とツール"]
    end

    methods
        function app = CraftedSlideApp(arg)
            if isempty(which("crs.version")), run(fullfile(fileparts(mfilename("fullpath")), "crsSetup.m")); end
            slc.uiLang(getpref("VoicedSlide", "uiLang", "ja"));     % 画面の言語 (AnimatedSlide・VoicedSlide と共通の設定)
            app.Fig = uifigure(Name="CraftedSlide " + crs.version(), Position=[80 60 1040 720], ...
                Icon=fullfile(crs.root(), "resources", "logomsiplab.png"), CloseRequestFcn=@(~, ~) app.onClose());
            cover = slc.startCover(app.Fig, App="CraftedSlide", Logo=fullfile(crs.root(), "resources", "logomsiplab.png"));
            app.build();
            cfg = app.lastConfig();
            if nargin >= 1
                if isstruct(arg), cfg = arg;
                elseif strlength(string(arg)) > 0, cfg = CraftedSlideApp.readConfig(string(arg)); app.ProjectFile = string(arg);
                end
            end
            app.setConfig(cfg);
            slc.endCover(cover);
        end

        function cfg = getConfig(app)
            % 画面の値から設定を作る
            cfg = app.lastConfigBase();
            for i = 1:size(app.Spec, 1)
                [name, kind, arg] = app.Spec{i, [1 4 5]};
                h = app.Fields.(name);
                switch kind
                    case "pdfs", v = string(h.Items); if isempty(h.Items), v = strings(1, 0); end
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
                [name, kind, arg] = app.Spec{i, [1 4 5]};
                h = app.Fields.(name); v = cfg.(name);
                switch kind
                    case "pdfs", h.Items = cellstr(v(strlength(v) > 0));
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
        end

        function out = make(app)
            % ［書き出す］: ワールド (とブラウザ版) を書き出す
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
            app.Last = struct(mcworld=out.mcworld, html=out.html, outDir=out.outDir);
            app.log(sprintf(crs.tr("書き出しました (%d 秒): %s"), round(toc(t0)), out.mcworld));
            if strlength(out.html) > 0, app.log(crs.tr("ブラウザ版: ") + out.html); end
            for m = reshape(string(out.info.msgs), 1, []), app.log("  " + crs.tr("注意: ") + m); end
        end

        function P = preview(app, show)
            % ［下見］: 書き出したワールドを MATLAB の中で動かして確かめ、歩ける窓を開く
            if nargin < 2, show = true; end
            P = [];
            if strlength(app.Last.mcworld) == 0 || ~isfile(app.Last.mcworld)
                uialert(app.Fig, crs.tr("先に［書き出す］を押してください。"), crs.tr("下見")); return
            end
            dlg = uiprogressdlg(app.Fig, Title=crs.tr("下見"), Message=crs.tr("ワールドを動かして確かめています…"), Indeterminate="on");
            c = onCleanup(@() close(dlg));
            P = crs.preview(app.Last.mcworld);
            I = P.issues;
            app.log(sprintf(crs.tr("下見: エラー %d・注意 %d"), nnz(I.Level == "エラー"), nnz(I.Level == "注意")));
            for k = find(I.Level ~= "情報")', app.log("  " + I.Level(k) + " " + I.Where(k) + ": " + I.Message(k)); end
            if show, delete(c); crs.previewWindow(P.world); end
        end

        function openProject(app, file)
            if nargin < 2
                [f, p] = uigetfile({'*.json', char(crs.tr("設定 (*.json)"))}, char(crs.tr("設定を開く")));
                figure(app.Fig); if isequal(f, 0), return; end
                file = fullfile(p, f);
            end
            app.setConfig(CraftedSlideApp.readConfig(file)); app.ProjectFile = string(file);
            app.log(crs.tr("設定を開きました: ") + file);
        end

        function saveProject(app, file)
            if nargin < 2
                start = app.ProjectFile; if strlength(start) == 0, start = "project.json"; end
                [f, p] = uiputfile({'*.json', char(crs.tr("設定 (*.json)"))}, char(crs.tr("設定を保存")), char(start));
                figure(app.Fig); if isequal(f, 0), return; end
                file = fullfile(p, f);
            end
            slc.saveProject(file, app.getConfig()); app.ProjectFile = string(file);
            app.log(crs.tr("設定を保存しました: ") + file);
        end

        function log(app, msg)
            v = string(app.LogArea.Value); if isscalar(v) && v == "", v = strings(0, 1); end
            app.LogArea.Value = [v; string(msg)];
            scroll(app.LogArea, "bottom");
        end
    end

    methods (Access = private)
        function build(app)
            tr = @crs.tr;
            g = uigridlayout(app.Fig, [3 1], RowHeight={36, "1x", 130}, Padding=[8 8 8 8], RowSpacing=6);
            % 上の帯: 設定のファイル・書き出す・下見・開く・画面の言語
            top = uigridlayout(g, [1 8], ColumnWidth={"fit", "fit", 18, "fit", "fit", "fit", "1x", 130}, Padding=[0 0 0 0]);
            uibutton(top, Text=tr("設定を開く…"), ButtonPushedFcn=@(~, ~) app.openProject());
            uibutton(top, Text=tr("設定を保存…"), ButtonPushedFcn=@(~, ~) app.saveProject());
            uilabel(top, Text="");
            uibutton(top, Text="▶ " + tr("書き出す"), FontWeight="bold", ButtonPushedFcn=@(~, ~) app.make(), ...
                Tooltip=tr("ワールド (.mcworld) と、ブラウザ版 (.html) を書き出す"));
            uibutton(top, Text=tr("下見"), ButtonPushedFcn=@(~, ~) app.preview(), Tooltip=tr("書き出したワールドを MATLAB の中で動かして確かめ、中を歩ける窓を開く"));
            uibutton(top, Text=tr("書き出した先を開く"), ButtonPushedFcn=@(~, ~) app.openFolder());
            uilabel(top, Text="");
            app.LangDrop = uidropdown(top, Items=["🌐 日本語", "🌐 English"], ItemsData=["ja", "en"], Value=slc.uiLang(), ...
                ValueChangedFcn=@(s, ~) app.onUiLang(s.Value), Tooltip="画面の言語 / Language");
            tg = uitabgroup(g);
            grids = struct();
            for t = 1:size(app.Tabs, 2)
                tab = uitab(tg, Title=tr(app.Tabs(2, t)));
                rows = find(string(app.Spec(:, 2)) == app.Tabs(1, t));
                extra = double(app.Tabs(1, t) == "make") + 1;
                gg = uigridlayout(tab, [numel(rows) + extra, 3], ColumnWidth={210, "1x", 330}, RowHeight=repmat({"fit"}, 1, numel(rows) + extra), ...
                    Scrollable="on", RowSpacing=8);
                grids.(app.Tabs(1, t)) = gg;
                for r = 1:numel(rows), app.addRow(gg, r, rows(r)); end
            end
            % 「作る」のタブの下: 使い方の短い説明
            n = nnz(string(app.Spec(:, 2)) == "make");
            hint = uilabel(grids.make, WordWrap="on", FontColor=[0.35 0.35 0.35], Text=tr("PDF と台本を選んで［▶ 書き出す］。できた .mcworld をダブルクリックすると Minecraft Education (または統合版) に入ります。HTML はブラウザで開きます。"));
            hint.Layout.Row = n + 1; hint.Layout.Column = [1 3];
            % 地図のタブ: 出典
            m = nnz(string(app.Spec(:, 2)) == "map");
            note = uilabel(grids.map, WordWrap="on", FontColor=[0.35 0.35 0.35], Text=tr("地図のデータ: © OpenStreetMap contributors (ODbL)・国土地理院の標高タイル。配るときは出典を示してください (ワールドの中にも出ます)。"));
            note.Layout.Row = m + 1; note.Layout.Column = [1 3];
            % 声とツール: 版
            v = nnz(string(app.Spec(:, 2)) == "voice");
            ver = uilabel(grids.voice, FontColor=[0.35 0.35 0.35], Text="CraftedSlide " + crs.version() + " / SlideCore " + slc.version());
            ver.Layout.Row = v + 1; ver.Layout.Column = [1 3];
            app.LogArea = uitextarea(g, Editable="off", FontName="monospace", Value="");
        end

        function addRow(app, gg, r, i)
            tr = @crs.tr;
            [name, ~, label, kind, arg, help] = app.Spec{i, :};
            lb = uilabel(gg, Text=tr(label), WordWrap="on"); lb.Layout.Row = r; lb.Layout.Column = 1;
            hp = uilabel(gg, Text=tr(help), WordWrap="on", FontColor=[0.4 0.4 0.4], FontSize=11); hp.Layout.Row = r; hp.Layout.Column = 3;
            switch kind
                case "pdfs"
                    p = uigridlayout(gg, [3 2], ColumnWidth={"1x", 90}, RowHeight={28, 28, 28}, Padding=[0 0 0 0], RowSpacing=4);
                    h = uilistbox(p, Items={}, Multiselect="on"); h.Layout.Row = [1 3]; h.Layout.Column = 1;
                    b = [uibutton(p, Text=tr("足す…"), ButtonPushedFcn=@(~, ~) app.addPdf())
                        uibutton(p, Text=tr("外す"), ButtonPushedFcn=@(~, ~) app.removePdf())
                        uibutton(p, Text=tr("上へ"), ButtonPushedFcn=@(~, ~) app.movePdf())];
                    for k = 1:3, b(k).Layout.Row = k; b(k).Layout.Column = 2; end
                    ctl = p;
                case {"file", "dir"}
                    p = uigridlayout(gg, [1 2], ColumnWidth={"1x", 90}, Padding=[0 0 0 0]);
                    h = uieditfield(p);
                    uibutton(p, Text=tr("選ぶ…"), ButtonPushedFcn=@(~, ~) app.browse(name, kind, arg));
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
            app.Fields.(name) = h;
        end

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

        function addPdf(app)
            [f, p] = uigetfile({'*.pdf', 'PDF (*.pdf)'}, char(crs.tr("PDF を選ぶ")), MultiSelect="on");
            figure(app.Fig); if isequal(f, 0), return; end
            h = app.Fields.pdfFile;
            h.Items = [h.Items, cellstr(fullfile(p, string(f)))];
        end

        function removePdf(app)
            h = app.Fields.pdfFile;
            if isempty(h.Value), return; end
            h.Items = setdiff(h.Items, h.Value, "stable");
        end

        function movePdf(app)
            h = app.Fields.pdfFile;
            if isempty(h.Value), return; end
            it = string(h.Items); k = find(it == string(h.Value(1)), 1);
            if k > 1, it([k - 1 k]) = it([k k - 1]); h.Items = cellstr(it); h.Value = cellstr(it(k - 1)); end
        end

        function openFolder(app)
            d = app.Last.outDir;
            if strlength(d) == 0, d = string(app.Fields.outDir.Value); end
            if strlength(d) == 0 || ~isfolder(d), uialert(app.Fig, crs.tr("まだ書き出していません。"), crs.tr("書き出した先")); return; end
            if ispc, winopen(d); elseif ismac, system("open """ + d + """"); else, system("xdg-open """ + d + """ >/dev/null 2>&1 &"); end
        end

        function onUiLang(app, v)
            setpref("VoicedSlide", "uiLang", v);
            if v == slc.uiLang(), return; end
            slc.uiLang(v);
            cfg = app.getConfig(); pos = app.Fig.Position; last = app.Last; pf = app.ProjectFile;
            app.saveLast(cfg); delete(app.Fig);
            clear crs.tr                                      % 訳の表を読み直す
            a = CraftedSlideApp(cfg); a.Fig.Position = pos; a.Last = last; a.ProjectFile = pf;
        end

        function onClose(app)
            try, app.saveLast(app.getConfig()); catch, end
            delete(app.Fig);
        end

        function cfg = lastConfigBase(~)
            cfg = crs.defaultConfig();
        end

        function cfg = lastConfig(app)
            cfg = crs.defaultConfig();
            f = CraftedSlideApp.lastFile();
            if isfile(f)
                try, cfg = CraftedSlideApp.readConfig(f); catch, end
            end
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

        function f = lastFile()
            f = fullfile(prefdir, "CraftedSlide", "last.json");
        end
    end
end
