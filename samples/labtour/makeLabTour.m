function [cfg, mcworld, info] = makeLabTour(opts)
% MAKELABTOUR  研究室紹介「MSIP Lab ツアー」: 研究室を選ぶ学部生に、MSIP Lab を紹介するワールド (日本語版)
%
%   [cfg, mcworld, info] = makeLabTour                 % samples/labtour/labtour_out/MSIP Lab ツアー.mcworld (と .html)
%
%   道順 (五十嵐キャンパス。MSIP Quest と同じ地図):
%     正門 (表紙) → 中央図書館 (どんな研究室？) → 農学部棟 (研究室で育てる力) → 理学部棟 (信号変換) →
%     産学連携共同研究棟 (放射線源の分布推定) → 総合研究棟 (生命・環境系) (河川の水位を予測) →
%     災害・復興科学研究所 (データから方程式を見つける) → 自然科学研究棟 (共同研究のひろがり: OCT・車載ミリ波レーダ) →
%     総合研究棟 (情報理工系) (高速判別) → 悠久会館 (ソフトウェアと教材) →
%     工学部 A棟 (ゴール: 研究室への行き方と、ホームページの QR コード)
%   建物ごとに: 入口 (「ここの見どころ」とホームページのアイキャッチ)、解説の広間 (要点 2 枚)、クイズの部屋 (軽い 1 問)。
%   答えごとに行き先が違い、正解は次の建物 (入口の人が「正解です！」)、不正解は外の広場で解説を聞いて戻る。
%   内容は研究室のホームページ (https://www.eng.niigata-u.ac.jp/~msiplab/、2026-12-23 に読んだもの) から。
%   建物の重みは最近の研究業績 (2024〜2026。2026-12-25 に数えた。labtour-notes.md) に合わせた。
%   スライドは makeLabTourSlides (stops/sNN.tex)、台本は labtour-ja.md、読み方は labtour_dict.csv。
%
%   [cfg, mcworld, info] = makeLabTour(MapSource="generated", Seed=1)   % 生成の地図 (架空のキャンパス) で
%   生成の地図には五十嵐キャンパスの名前が無いので、台本の @at place= は地図の場所に割り当てる
%   (cfg.mapRemap、crs.geo.remapPlaces。アプリでも同じ)。地点の名前 (name=) はそのまま (看板とヒントは本物の名前)。
%   9 つの建物は地図の真ん中のまわりを正門から一回りする順、ゴール (MSIP Lab の前) は中央広場、
%   不正解の行き先は直前の建物の近くの残りの建物。出力は labtour_generated_out。

arguments
    opts.Dir (1, 1) string = ""
    opts.Speech (1, 1) logical = true
    opts.Cache (1, 1) string = ""
    opts.MapData = []
    opts.Html (1, 1) logical = true
    opts.MapSource (1, 1) string {mustBeMember(opts.MapSource, ["geo", "generated"])} = "geo"
    opts.Seed (1, 1) double = 1                 % 生成の地図の種
    opts.MapSize (1, 2) double = [400 240]      % 生成の地図の大きさ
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
out = fullfile(d, "labtour_out");
if opts.MapSource == "generated"
    cfg.mapSource = "generated"; cfg.mapSeed = opts.Seed; cfg.mapSize = opts.MapSize;
    cfg.title = "MSIP Lab ツアー";
    out = fullfile(d, "labtour_generated_out");
end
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
[mcworld, info] = crs.exportWorld(cfg, out, MapData=opts.MapData);
for m = info.msgs', fprintf("  注意: %s\n", m); end
fprintf("ワールド: %s (%d 地点)\n", mcworld, info.n);
if opts.Html
    html = crs.exportHtml(info.worldDir, replace(mcworld, ".mcworld", ".html"), Lang="ja");
    fprintf("ブラウザ版: %s\n", html);
end
end

