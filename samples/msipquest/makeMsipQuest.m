function [cfg, mcworld, info] = makeMsipQuest(opts)
% MAKEMSIPQUEST  「MSIP Quest」: 画像処理の 13 回分を 1 つのワールドにまとめる (日本語版・英語版)。研究室のメンバーへのプレゼント (授業の教材ではない)
%
%   [cfg, mcworld, info] = makeMsipQuest                 % samples/msipquest/msipquest_out/MSIP Quest.mcworld (と .html)
%   makeMsipQuest(Language="en")                        % 英語版 msipquest_en_out/MSIP Quest (English).mcworld (と .html)
%     英語版: 台本 msipquest-en.md (makeMsipQuestScript(Language="en") が lectures/lNN-script-en.md から)、
%     スライド msipquest-slides-en.pdf (makeMsipQuestSlides(Language="en") が lectures/lNN-en.tex から)、
%     読みの辞書 msipquest_dict_en.csv。ボタン・ヒントは英語 (cfg.language = "en")、話す人は Mippy。声は Kokoro (無ければ声なし)。
%
%   道順 (五十嵐キャンパス、東西 480 × 南北 160 ブロック。東から西へ):
%     正門 (MSIP Quest の表紙) → 第 1〜13 回の建物 (中央図書館・農学部棟・生協・教育学部棟・理学部棟・産学連携共同研究棟・
%     総合研究棟 (生命・環境系)・災害研・第 1 体育館・第 2・第 3 体育館・自然科学研究棟・総合研究棟 (情報理工系)・悠久会館)
%     → 工学部 A棟のゴールの部屋 (エンディング: MSIP Lab のロゴの入った金の博士の帽子 @trophy。部屋に入るまで見えない)
%   建物ごとに: 入口 (「この建物で学ぶこと」)、解説の広間 (要点 3 枚)、クイズの部屋 (1 問)。答えごとに行き先が違い、正解は次の
%   建物 (入口の人が「正解です！」)、不正解は外の地点 (答えごとに 1 つ。その答えがなぜ違うかのスライド) で解説を聞いて、もとの
%   建物のクイズの部屋へ戻る。建物ごとに部屋の雰囲気 (@theme) を変える。行き先には光の柱、名前の板。
%   スライドは講義のハンドアウトを切り出さず、CraftedSlide 用に整理して作り直したもの (lectures/lNN.tex。MATLAB に依存した
%   内容は省く。図は描き直し)。makeMsipQuestSlides が 93 ページの PDF に、makeMsipQuestScript が
%   lectures/lNN-script.md から台本 msipquest-ja.md (93 枚) に、セリフ・クイズ・行き先を差し込む。

arguments
    opts.Language (1, 1) string {mustBeMember(opts.Language, ["ja", "en"])} = "ja"
    opts.Dir (1, 1) string = ""
    opts.Speech (1, 1) logical = true
    opts.Cache (1, 1) string = ""
    opts.MapData = []
    opts.Html (1, 1) logical = true
end
here = string(fileparts(mfilename("fullpath")));
d = opts.Dir; if strlength(d) == 0, d = here; end
lang = opts.Language;
pdf = fullfile(here, "msipquest-slides-" + lang + ".pdf");   % 93 ページ。ページ k = 台本のスライド k
if ~isfile(pdf), pdf = makeMsipQuestSlides(Language=lang); end

cfg = crs.defaultConfig();
cfg.scriptFile = fullfile(here, "msipquest-" + lang + ".md");
cfg.language = lang;
if lang == "ja"
    cfg.dictFile = fullfile(here, "msipquest_dict.csv");
    cfg.title = "MSIP Quest"; outName = "msipquest_out";
else
    cfg.dictFile = fullfile(here, "msipquest_dict_en.csv");
    cfg.title = "MSIP Quest (English)"; outName = "msipquest_en_out";
end
cfg.pdfFile = pdf;
cfg.layout = "map";
cfg.mapCenter = [37.8673 138.9424]; cfg.mapSize = [480 160];
if strlength(opts.Cache) > 0, cfg.mapCache = opts.Cache; end
cfg.speech = opts.Speech;
if cfg.speech
    try
        if lang == "en"                                 % 英語の声は Kokoro (samples/atip03 と同じ)
            root = slc.findKokoro(cfg);
            if strlength(string(root)) > 0, cfg.ttsEngine = "kokoro"; else, cfg.speech = false; end
        elseif ispc, cfg.ttsEngine = "windows";
        else
            py = slc.findPyOpenJTalk(cfg);
            if strlength(string(py)) > 0, cfg.ttsEngine = "pyopenjtalk"; else, cfg.speech = false; end
        end
    catch
        cfg.speech = false;
    end
end
[mcworld, info] = crs.exportWorld(cfg, fullfile(d, outName), MapData=opts.MapData);
for m = info.msgs', fprintf("  注意: %s\n", m); end
fprintf("ワールド: %s (%d 地点)\n", mcworld, info.n);
if opts.Html
    html = crs.exportHtml(info.worldDir, replace(mcworld, ".mcworld", ".html"), Lang=lang);
    fprintf("ブラウザ版: %s\n", html);
end
end
