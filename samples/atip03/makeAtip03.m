function [cfg, mcworld, info] = makeAtip03(opts)
% MAKEATIP03  画像処理特論 (AtipSlides) 第 3 回「Image Smoothing and Sharpening」の試作: 地図と建物の中の部屋を組み合わせる
%
%   [cfg, mcworld, info] = makeAtip03                    % 日本語版 samples/atip03/atip03_out/画像処理特論03.mcworld
%   makeAtip03(Language="en")                            % 英語版 (Atip03-en.mcworld)
%   makeAtip03(Pdf="…/atip2027-03-handout.pdf")          % スライドの PDF (既定は ATIPSLIDES_ROOT か ../../Overleaf/AtipSlides)
%
%   道順 (五十嵐キャンパス、東西 480 × 南北 160 ブロック):
%     正門 (表紙) → 中央図書館 (問題 1) → 生協 (問題 2) → 理学部棟 (問題 3) → 自然科学研究棟 (問題 4)
%     → 工学部 A棟 MSIPLab (サンプルコード・演習、ゴール)
%   建物の中は「解説の広間」(解説のスライドを壁に並べ、歩いて見て回る。横にガイド) と、右の入口の奥の
%   「クイズの部屋」(クイズのスライドとミッピー)。建物から建物へは歩く。答えごとに行き先が違い (@branch c1=…)、
%   答えたその場では正解・不正解を出さない。正解の行き先は次の建物 (着くと「正解です！」)、不正解の行き先は外の地点
%   (答えごとに 1 つ、全部で 8 か所) で、なぜ違うかを聞いてから、もとの建物のクイズの部屋へ戻ってもう一度答える。
%   主な場所に MSIP Lab のアイキャッチの絵 (@art): 正門・A棟・MSIPLab は home、建物の門・広間・クイズの部屋・
%   回り道の地点に研究やアプリの絵。
%   スライドは 2 つの PDF をつなぐ: 英語のハンドアウト (24 ページから 22 枚、回り道で 4 枚を使い直す) と、
%   クイズ集 (samples/atipquiz/atip-quiz-<言葉>.pdf。台本の @quiz から makeAtipQuiz が作る)。cfg.pages で選ぶ。
%   セリフ・ボタン・ヒントは Language の言葉。声は日本語が Open JTalk (Windows は標準の音声)、英語が Kokoro。
%   Html=true (既定) で、Minecraft なしでブラウザで遊べるブラウザ版 (.html、crs.exportHtml) も .mcworld の隣に書く。

arguments
    opts.Language (1, 1) string {mustBeMember(opts.Language, ["ja", "en"])} = "ja"
    opts.Pdf (1, 1) string = ""
    opts.Dir (1, 1) string = ""
    opts.Speech (1, 1) logical = true
    opts.Cache (1, 1) string = ""
    opts.MapData = []
    opts.Html (1, 1) logical = true
end
here = string(fileparts(mfilename("fullpath")));
d = opts.Dir; if strlength(d) == 0, d = here; end
pdf = opts.Pdf;
if strlength(pdf) == 0
    root = string(getenv("ATIPSLIDES_ROOT"));
    if strlength(root) == 0, root = fullfile(here, "..", "..", "..", "..", "Overleaf", "AtipSlides"); end
    pdf = fullfile(root, "atip2027-03-handout.pdf");
end
if ~isfile(pdf), error("atip03:pdf", "スライドの PDF がありません: %s (Pdf= か ATIPSLIDES_ROOT で指定)", pdf); end

cfg = crs.defaultConfig();
cfg.scriptFile = fullfile(here, "atip03-" + opts.Language + ".md");
cfg.dictFile = fullfile(here, "dict.csv");
cfg.language = opts.Language;
% 題 (ワールドの名前・ブラウザ版の始めの画面)。ファイルの名前は英語版も短い名前のまま (Atip03-en)
if opts.Language == "ja", cfg.title = "画像処理特論03"; fname = cfg.title;
else, cfg.title = "Advanced Topics in Image Processing 03"; fname = "Atip03-en"; end
% クイズ集 (無ければ作る。lualatex が要る)
qdir = fullfile(here, "..", "atipquiz");
qpdf = fullfile(qdir, "atip-quiz-" + opts.Language + ".pdf"); qcsv = fullfile(qdir, "atip-quiz-" + opts.Language + ".csv");
if ~isfile(qpdf) || ~isfile(qcsv), addpath(qdir); qpdf = makeAtipQuiz(Language=opts.Language); end
Q = readtable(qcsv, TextType="string"); Q = Q(Q.lecture == 3, :);
np = pdfinfo(pdf).NumPages;
qp = @(id) np + Q.page(Q.id == id);                     % クイズ集のページ (ハンドアウトの後ろにつなぐ)
cfg.pdfFile = [pdf, qpdf];
% ハンドアウトのページ: 1 表紙、2・4・21・23 目次、3 概要、5〜20 本文 16 枚、22 サンプルコード、24 演習
cfg.pages = [1, ...                                     % 正門
    3, 5, 6, 7, qp("q1"), 13, 7, ...                    % 中央図書館 (解説 4 枚・クイズ)、答え 2・3 の行き先 (農学部棟・第 1 学生食堂)
    8, 9, 10, 11, qp("q2"), 11, 11, ...                 % 生協、答え 2・3 の行き先 (教育学部棟・第 1 体育館)
    12, 13, 14, 15, qp("q3"), 14, 14, ...               % 理学部棟、答え 2・3 の行き先 (武道場・総合研究棟)
    16, 17, 18, 19, 20, qp("q4"), 19, 19, ...           % 自然科学研究棟 (解説 5 枚)、答え 1・3 の行き先 (悠久会館・学生会館)
    22, 24];                                            % 工学部 A棟 MSIPLab (サンプルコード・演習)
cfg.layout = "map";
cfg.mapCenter = [37.8673 138.9424]; cfg.mapSize = [480 160];
if strlength(opts.Cache) > 0, cfg.mapCache = opts.Cache; end
cfg.speech = opts.Speech;
if cfg.speech, cfg = pickVoice(cfg, opts.Language); end
[mcworld, info] = crs.exportWorld(cfg, fullfile(d, "atip03_out"), MapData=opts.MapData, Name=fname);
for m = info.msgs', fprintf("  注意: %s\n", m); end
fprintf("ワールド: %s (%d 地点)\n", mcworld, info.n);
if opts.Html
    html = crs.exportHtml(info.worldDir, replace(mcworld, ".mcworld", ".html"), Lang=opts.Language);
    fprintf("ブラウザ版: %s\n", html);
end
end

function cfg = pickVoice(cfg, lang)
% 使える音声合成を選ぶ (無ければ声なし)
try
    if lang == "ja"
        if ispc, cfg.ttsEngine = "windows"; return; end
        py = slc.findPyOpenJTalk(cfg);
        if strlength(string(py)) > 0, cfg.ttsEngine = "pyopenjtalk"; else, cfg.speech = false; end
    else
        root = slc.findKokoro(cfg);
        if strlength(string(root)) > 0, cfg.ttsEngine = "kokoro"; else, cfg.speech = false; end
    end
catch
    cfg.speech = false;
end
end
