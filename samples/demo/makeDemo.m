function [cfg, mcworld, info] = makeDemo(opts)
% MAKEDEMO  見本: 4 枚のスライド (4:3) とクイズ 2 問の台本から、Minecraft Education のワールドを作る
%
%   [cfg, mcworld, info] = makeDemo                  % samples/demo/demo_out/CraftedSlide見本.mcworld
%   makeDemo(Dir=tempdir)                             % 別の場所に作る (テスト用)
%
%   ルート: 1 はじめに → 2 問題 1 (PSNR の単位) → 正解なら 3 (最終問題)、間違えたら 4 (説明) → 2 へ戻る。
%   3 の最終問題に正解するとクリア、間違えたら 3 にもう一度。

arguments
    opts.Dir (1, 1) string = ""
    opts.Speech (1, 1) logical = true
end
here = string(fileparts(mfilename("fullpath")));
d = opts.Dir; if strlength(d) == 0, d = here; end
if ~isfolder(d), mkdir(d); end
pdf = fullfile(d, "demo.pdf"); md = fullfile(d, "demo.md");
if ~isfile(pdf), makePdf(pdf); end
writelines([
    "# slide 1"
    "CraftedSlide へようこそ。ミッピーの問題に答えて、最終問題の部屋を目指しましょう。"
    ""
    "# slide 2"
    "問題です。画像の画質を表す PSNR の単位は、何でしょう。"
    "@quiz id=q1 q=""PSNR の単位は？"" choices=""dB|%|秒"" answer=1"
    "@branch on=q1 correct=slide:3 wrong=slide:4"
    ""
    "# slide 3"
    "正解です。ここが最終問題の部屋です。最後の問題に答えましょう。"
    "@quiz id=q2 q=""1 + 1 は？"" choices=""1|2|3"" answer=2"
    "@branch on=q2 correct=end wrong=stay"
    ""
    "# slide 4"
    "ざんねん。PSNR の単位はデシベル、つまり dB です。もう一度、問題の部屋に戻りましょう。"
    "@goto slide:2"], md, Encoding="UTF-8");
cfg = crs.defaultConfig();
cfg.pdfFile = pdf; cfg.scriptFile = md; cfg.title = "CraftedSlide見本";
cfg.speech = opts.Speech;
[tool, cfg] = voiceOnThisPc(cfg);
if strlength(tool) == 0, cfg.speech = false; end
[mcworld, info] = crs.exportWorld(cfg, fullfile(d, "demo_out"));
for m = info.msgs', fprintf("  注意: %s\n", m); end
fprintf("ワールド: %s (%d 部屋)\n", mcworld, info.n);
end

function [tool, cfg] = voiceOnThisPc(cfg)
% この PC の音声合成: Windows は標準の声、ほかは pyopenjtalk (SlideCore の slc.findPyOpenJTalk)
tool = "";
if ispc, tool = "windows"; cfg.ttsEngine = "windows"; return; end
try
    py = slc.findPyOpenJTalk(cfg);
    if strlength(string(py)) > 0, tool = "pyopenjtalk"; cfg.ttsEngine = "pyopenjtalk"; end
catch
end
end

function makePdf(pdf)
titles = ["CraftedSlide へようこそ", "問題 1: PSNR の単位", "最終問題", "説明: PSNR とは"];
bodies = {["ミッピーの問題に答えて", "最終問題の部屋を目指そう"], ["画像の画質を表す PSNR の単位は？", "1. dB   2. %   3. 秒"], ...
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
