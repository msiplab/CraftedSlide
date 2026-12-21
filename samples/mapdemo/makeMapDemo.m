function [cfg, mcworld, info] = makeMapDemo(opts)
% MAKEMAPDEMO  地図の見本: 新潟大学 五十嵐キャンパスの地図の上を歩いて、クイズの地点を回るワールドを作る
%
%   [cfg, mcworld, info] = makeMapDemo                 % samples/mapdemo/mapdemo_out/CraftedSlide地図見本.mcworld
%   makeMapDemo(Dir=tempdir, Speech=false)             % 別の場所に作る (テスト用)
%
%   地点: 1 工学部 A棟 (はじめ) → 2 学生会館 (問題 1) → 正解なら 3 理学部棟 (最終問題)、
%   間違えたら 4 総合研究棟 (情報理工系) (説明) → 2 へ戻る。地点の柵は、そこへ行くボタンを押すと開く。
%   地図のデータ (OpenStreetMap・国土地理院の標高) は初めてのときに取り、cfg.mapCache に置く。

arguments
    opts.Dir (1, 1) string = ""
    opts.Speech (1, 1) logical = true
    opts.Cache (1, 1) string = ""
    opts.MapData = []                   % 地図を直接渡す (テスト用の作り物の地図。crs.exportWorld の MapData)
end
here = string(fileparts(mfilename("fullpath")));
d = opts.Dir; if strlength(d) == 0, d = here; end
if ~isfolder(d), mkdir(d); end
pdf = fullfile(d, "mapdemo.pdf"); md = fullfile(d, "mapdemo.md");
if ~isfile(pdf), makePdf(pdf); end
writelines([
    "# slide 1"
    "ようこそ。ここは工学部の前です。ミッピーの問題に答えながら、キャンパスを歩いて最終問題の場所を目指しましょう。"
    "@at place=""工学部　A棟"""
    ""
    "# slide 2"
    "問題です。画像の画質を表す PSNR の単位は、何でしょう。"
    "@at place=""学生会館"""
    "@hint ""工学部の前の道を北へ。"""
    "@quiz id=q1 q=""PSNR の単位は？"" choices=""dB|%|秒"" answer=1"
    "@branch on=q1 correct=slide:3 wrong=slide:4"
    ""
    "# slide 3"
    "正解です。ここが最終問題の場所です。最後の問題に答えましょう。"
    "@at place=""理学部棟"""
    "@hint ""大きな道を東へ。理学部棟の前の広場です。"""
    "@quiz id=q2 q=""1 + 1 は？"" choices=""1|2|3"" answer=2"
    "@branch on=q2 correct=end wrong=stay"
    ""
    "# slide 4"
    "ざんねん。PSNR の単位はデシベル、つまり dB です。もう一度、学生会館の問題に戻りましょう。"
    "@at place=""総合研究棟（情報理工系）"""
    "@goto slide:2"], md, Encoding="UTF-8");
cfg = crs.defaultConfig();
cfg.pdfFile = pdf; cfg.scriptFile = md; cfg.title = "CraftedSlide地図見本";
cfg.layout = "map";
if strlength(opts.Cache) > 0, cfg.mapCache = opts.Cache; end
cfg.speech = opts.Speech;
if cfg.speech
    if ispc, cfg.ttsEngine = "windows";
    else
        try
            py = slc.findPyOpenJTalk(cfg);
            if strlength(string(py)) > 0, cfg.ttsEngine = "pyopenjtalk"; else, cfg.speech = false; end
        catch
            cfg.speech = false;
        end
    end
end
[mcworld, info] = crs.exportWorld(cfg, fullfile(d, "mapdemo_out"), MapData=opts.MapData);
for m = info.msgs', fprintf("  注意: %s\n", m); end
fprintf("ワールド: %s (%d 地点)\n", mcworld, info.n);
end

function makePdf(pdf)
titles = ["キャンパスへようこそ", "問題 1: PSNR の単位", "最終問題", "説明: PSNR とは"];
bodies = {["ミッピーの問題に答えて", "最終問題の場所を目指そう"], ["画像の画質を表す PSNR の単位は？", "1. dB   2. %   3. 秒"], ...
    ["1 + 1 は？", "1. 1   2. 2   3. 3"], ["PSNR = 10 log_{10}(MAX^2 / MSE)", "単位はデシベル (dB)"]};
colors = [0.13 0.44 0.69; 0.75 0.31 0.06; 0.31 0.50 0.19; 0.45 0.45 0.45];
for k = 1:numel(titles)
    f = figure(Visible="off", Units="pixels", Position=[100 100 800 600], Color="w");
    ax = axes(f, Position=[0 0 1 1], Visible="off"); xlim(ax, [0 1]); ylim(ax, [0 1]);
    rectangle(ax, Position=[0 0.82 1 0.18], FaceColor=colors(k, :), EdgeColor="none");
    text(ax, 0.05, 0.91, titles(k), FontSize=26, FontWeight="bold", Color="w");
    for i = 1:numel(bodies{k})
        text(ax, 0.08, 0.62 - 0.16 * (i - 1), bodies{k}(i), FontSize=22, Interpreter="tex");
    end
    text(ax, 0.92, 0.05, string(k), FontSize=14, Color=[0.5 0.5 0.5]);
    exportgraphics(f, pdf, ContentType="vector", Append=k > 1);
    close(f);
end
end
