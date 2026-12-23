function [cfg, mcworld, info] = makeLabTour(opts)
% MAKELABTOUR  研究室紹介「MSIP Lab ツアー」: 研究室を選ぶ学部生に、MSIP Lab を紹介するワールド (日本語版)
%
%   [cfg, mcworld, info] = makeLabTour                 % samples/labtour/labtour_out/MSIP Lab ツアー.mcworld (と .html)
%
%   道順 (五十嵐キャンパス。MSIP Quest と同じ地図):
%     正門 (表紙) → 中央図書館 (どんな研究室？) → 農学部棟 (研究室で育てる力) → 理学部棟 (信号変換) →
%     産学連携共同研究棟 (伝統工芸) → 総合研究棟 (生命・環境系) (生命科学) → 災害・復興科学研究所 (防災技術) →
%     自然科学研究棟 (運転支援) → 総合研究棟 (情報理工系) (高速判別) → 悠久会館 (ソフトウェアと教材) →
%     工学部 A棟 (ゴール: 研究室への行き方と、ホームページの QR コード)
%   建物ごとに: 入口 (「ここの見どころ」とホームページのアイキャッチ)、解説の広間 (要点 2 枚)、クイズの部屋 (軽い 1 問)。
%   答えごとに行き先が違い、正解は次の建物 (入口の人が「正解です！」)、不正解は外の広場で解説を聞いて戻る。
%   内容は研究室のホームページ (https://www.eng.niigata-u.ac.jp/~msiplab/、2026-12-23 に読んだもの) から。
%   スライドは makeLabTourSlides (stops/sNN.tex)、台本は labtour-ja.md、読み方は labtour_dict.csv。

arguments
    opts.Dir (1, 1) string = ""
    opts.Speech (1, 1) logical = true
    opts.Cache (1, 1) string = ""
    opts.MapData = []
    opts.Html (1, 1) logical = true
end
here = string(fileparts(mfilename("fullpath")));
d = opts.Dir; if strlength(d) == 0, d = here; end
pdf = fullfile(here, "labtour-slides-ja.pdf");            % 56 ページ。ページ k = 台本のスライド k
if ~isfile(pdf), pdf = makeLabTourSlides(); end

cfg = crs.defaultConfig();
cfg.scriptFile = fullfile(here, "labtour-ja.md");
cfg.dictFile = fullfile(here, "labtour_dict.csv");
cfg.language = "ja";
cfg.title = "MSIP Lab ツアー";
cfg.pdfFile = pdf;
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
[mcworld, info] = crs.exportWorld(cfg, fullfile(d, "labtour_out"), MapData=opts.MapData);
for m = info.msgs', fprintf("  注意: %s\n", m); end
fprintf("ワールド: %s (%d 地点)\n", mcworld, info.n);
if opts.Html
    html = crs.exportHtml(info.worldDir, replace(mcworld, ".mcworld", ".html"), Lang="ja");
    fprintf("ブラウザ版: %s\n", html);
end
end
