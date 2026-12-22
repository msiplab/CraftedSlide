function [cfg, mcworld, info] = makeMsipQuest(opts)
% MAKEMSIPQUEST  特別な教材「MSIP Quest」: 画像処理特論の第 1〜13 回を 1 つのワールドにまとめる (日本語版)
%
%   [cfg, mcworld, info] = makeMsipQuest                 % samples/msipquest/msipquest_out/MSIP Quest.mcworld (と .html)
%   makeMsipQuest(Root="…/AtipSlides")                   % スライドの PDF の場所 (既定は ATIPSLIDES_ROOT か ../../Overleaf/AtipSlides)
%
%   道順 (五十嵐キャンパス、東西 480 × 南北 160 ブロック。東から西へ):
%     正門 (MSIP Quest の表紙) → 第 1〜13 回の建物 (中央図書館・農学部棟・生協・教育学部棟・理学部棟・産学連携共同研究棟・
%     総合研究棟 (生命・環境系)・災害研・第 1 体育館・第 2・第 3 体育館・自然科学研究棟・総合研究棟 (情報理工系)・悠久会館)
%     → 工学部 A棟 MSIPLab の前 (エンディング: MSIP Lab のロゴの入った金の博士の帽子 @trophy)
%   建物ごとに: 入口 (その回の表紙)、解説の広間 (要点 3 枚)、クイズの部屋 (1 問)。答えごとに行き先が違い、正解は次の建物、
%   不正解は外の地点 (答えごとに 1 つ) で解説を聞いて、もとの建物のクイズの部屋へ戻る。建物ごとに部屋の雰囲気 (@theme) を変える。
%   台本は msipquest-ja.md (94 枚)、特別なスライド (表紙・クイズ 13 問・エンディング) は makeMsipQuestSlides が台本から作る。
%   スライドは 14 の PDF をつなぐ: 各回のハンドアウト (24 ページずつ) と特別なスライド。ページの対応は下の keyPages。

arguments
    opts.Root (1, 1) string = ""
    opts.Dir (1, 1) string = ""
    opts.Speech (1, 1) logical = true
    opts.Cache (1, 1) string = ""
    opts.MapData = []
    opts.Html (1, 1) logical = true
end
here = string(fileparts(mfilename("fullpath")));
d = opts.Dir; if strlength(d) == 0, d = here; end
root = opts.Root;
if strlength(root) == 0
    root = string(getenv("ATIPSLIDES_ROOT"));
    if strlength(root) == 0, root = fullfile(here, "..", "..", "..", "..", "Overleaf", "AtipSlides"); end
end
hand = fullfile(root, compose("atip2027-%02d-handout.pdf", (1:13)'))';
miss = hand(~isfile(hand));
if ~isempty(miss), error("msipquest:pdf", "スライドの PDF がありません: %s (Root= か ATIPSLIDES_ROOT で指定)", miss(1)); end
special = fullfile(here, "msipquest-slides-ja.pdf");
if ~isfile(special), special = makeMsipQuestSlides(); end

% 各回の要点のページ (ハンドアウトの 5〜20 から 3 枚。台本の解説の広間の順)
keyPages = [5 9 20; 12 14 20; 7 11 13; 5 7 15; 5 8 17; 7 11 18; 7 10 13; 7 12 20; 5 12 18; 11 13 18; 8 16 18; 5 7 12; 7 9 11];
np = 24;                                                % ハンドアウトのページの数 (どの回も同じ)
for L = 1:13
    if pdfinfo(hand(L)).NumPages ~= np, error("msipquest:pages", "第 %d 回のハンドアウトが %d ページではありません", L, np); end
end
hp = @(L, p) (L - 1) * np + p;                          % 第 L 回の p ページ → つないだ PDF のページ
sp = @(p) 13 * np + p;                                  % 特別なスライドの p ページ (1 表紙、1 + L クイズ、15 エンディング)
pages = sp(1);                                          % 正門
for L = 1:13
    pages = [pages, hp(L, 1), hp(L, keyPages(L, :)), sp(1 + L), sp(1 + L), sp(1 + L)]; %#ok<AGROW> 入口・広間・クイズ・不正解の 2 地点
end
pages(end+1) = sp(15);                                  % ゴール (金の博士の帽子)

cfg = crs.defaultConfig();
cfg.scriptFile = fullfile(here, "msipquest-ja.md");
cfg.dictFile = fullfile(here, "msipquest_dict.csv");
cfg.language = "ja";
cfg.title = "MSIP Quest";
cfg.pdfFile = [hand, special];
cfg.pages = pages;
cfg.layout = "map";
cfg.mapCenter = [37.8673 138.9424]; cfg.mapSize = [480 160];
if strlength(opts.Cache) > 0, cfg.mapCache = opts.Cache; end
cfg.speech = opts.Speech;
if cfg.speech
    try
        if ispc, cfg.ttsEngine = "windows";
        else
            py = slc.findPyOpenJTalk(cfg);
            if strlength(string(py)) > 0, cfg.ttsEngine = "pyopenjtalk"; else, cfg.speech = false; end
        end
    catch
        cfg.speech = false;
    end
end
[mcworld, info] = crs.exportWorld(cfg, fullfile(d, "msipquest_out"), MapData=opts.MapData);
for m = info.msgs', fprintf("  注意: %s\n", m); end
fprintf("ワールド: %s (%d 地点)\n", mcworld, info.n);
if opts.Html
    html = crs.exportHtml(info.worldDir, replace(mcworld, ".mcworld", ".html"), Lang="ja");
    fprintf("ブラウザ版: %s\n", html);
end
end
