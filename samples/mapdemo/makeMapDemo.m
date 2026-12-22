function [cfg, mcworld, info] = makeMapDemo(opts)
% MAKEMAPDEMO  地図の見本: 新潟大学 五十嵐キャンパスの正門から、工学部 A棟の MSIPLab まで、クイズの地点を回りながら歩く
%
%   [cfg, mcworld, info] = makeMapDemo                 % samples/mapdemo/mapdemo_out/CraftedSlide地図見本.mcworld
%   makeMapDemo(Dir=tempdir, Speech=false)             % 別の場所に作る (テスト用)
%
%   地図: 東西 480 × 南北 160 ブロック (1 ブロック 2 m、約 960 m × 320 m)。
%   地点: 1 正門 (はじめ) → 2 中央図書館 (問題 1) → 正解なら 3 理学部棟 (問題 2)、間違えたら 4 教育学部棟 (説明、北への遠回り)
%   → 3 へ。3 に正解すると 5 工学部 A棟 の東の入口へ。入口の人と話すと MSIPLab (建物の中の部屋) に入り、ゴール。
%   地点の柵は、そこへ行くボタンを押すと開く。地図のデータ (OpenStreetMap・国土地理院の標高) は初めてのときに取り、cfg.mapCache に置く。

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
if isfile(pdf), delete(pdf); end
makePdf(pdf);                           % 毎回作り直す (古い枚数の PDF が残らないよう)
writelines([
    "# slide 1"
    "ようこそ、新潟大学 五十嵐キャンパスへ。ここは正門です。ミッピーの問題に答えながらキャンパスを歩いて、工学部の MSIPLab を目指しましょう。"
    "@at place=""新大中門"" name=""正門"""
    ""
    "# slide 2"
    "問題です。画像の画質を表す PSNR の単位は、何でしょう。"
    "@at place=""中央図書館"""
    "@hint ""正門から西へ。大きな図書館の前の広場です。"""
    "@quiz id=q1 q=""PSNR の単位は？"" choices=""dB|%|秒"" answer=1"
    "@branch on=q1 correct=slide:3 wrong=slide:4"
    ""
    "# slide 3"
    "正解の道に来ましたね。もう 1 問。JPEG で使われている変換は、何でしょう。"
    "@at place=""理学部棟"""
    "@hint ""さらに西へ。理学部棟のそばの広場です。"""
    "@quiz id=q2 q=""JPEG で使われる変換は？"" choices=""DCT|FFT|ウェーブレット"" answer=1"
    "@branch on=q2 correct=slide:5 wrong=stay"
    ""
    "# slide 4"
    "ざんねん。PSNR の単位はデシベル、つまり dB です。少し遠回りになりましたが、ここから理学部棟へ向かいましょう。"
    "@at place=""教育学部棟"""
    "@hint ""少し遠回り。北の教育学部棟のそばの広場です。"""
    "@goto slide:3"
    ""
    "# slide 5"
    "正解です！ JPEG で使われる変換は DCT でした。ゴールです。ここが MSIPLab です。研究室のホームページは、うしろの壁の QR コードから見られます。お疲れさまでした。"
    "@at place=""工学部　A棟"" room=""MSIPLab"" side=east"
    "@qr msiplab url=""https://www.eng.niigata-u.ac.jp/~msiplab/"" label=""研究室のホームページへ"""
    "@hint ""工学部 A棟の東の入口です。"""], md, Encoding="UTF-8");
cfg = crs.defaultConfig();
cfg.pdfFile = pdf; cfg.scriptFile = md; cfg.title = "CraftedSlide地図見本";
dict = fullfile(d, "mapdemo_dict.csv");                 % 読み方 (MSIPLab をエムシップラボと読む。先生の決定 2026-12-22)
writelines(["from,to,lang", "MSIPLab,エムシップラボ,ja"], dict, Encoding="UTF-8"); cfg.dictFile = dict;
cfg.layout = "map";
cfg.mapCenter = [37.8673 138.9424]; cfg.mapSize = [480 160];   % 正門と工学部 A棟が入るよう、東西に長く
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
titles = ["五十嵐キャンパスへようこそ", "問題 1: PSNR の単位", "問題 2: JPEG", "説明: PSNR とは", "ゴール: MSIPLab"];
bodies = {["正門から工学部の MSIPLab へ", "ミッピーの問題に答えて進もう"], ["画像の画質を表す PSNR の単位は？", "1. dB   2. %   3. 秒"], ...
    ["JPEG で使われる変換は？", "1. DCT   2. FFT   3. ウェーブレット"], ["PSNR = 10 log_{10}(MAX^2 / MSE)", "単位はデシベル (dB)"], ...
    ["MSIPLab に着きました", "お疲れさまでした"]};
colors = [0.13 0.44 0.69; 0.75 0.31 0.06; 0.31 0.50 0.19; 0.45 0.45 0.45; 0.55 0.20 0.45];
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
