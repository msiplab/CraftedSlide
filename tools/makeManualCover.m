function png = makeManualCover(opts)
% MAKEMANUALCOVER  マニュアルの表紙の絵 (docs/manual/figures/cover-view.png) を作る
%
%   png = makeManualCover          % 表紙用のスライドを 1 枚作り、五十嵐キャンパスの正門の地点に置いたワールドを書き出して、
%                                  % プレビューで地点に着いたときの景色を描く
%
%   スライドはマニュアルのために作る (講義のスライドは使わない)。地図のデータは cfg.mapCache のものを使う。

arguments
    opts.Out (1, 1) string = fullfile(crs.root(), "docs", "manual", "figures", "cover-view.png")
    opts.Dir (1, 1) string = fullfile(tempdir, "crs_cover")
end
d = opts.Dir; if ~isfolder(d), mkdir(d); end
pdf = fullfile(d, "cover.pdf"); md = fullfile(d, "cover.md");
makeSlide(pdf);
writelines(["# slide 1", "CraftedSlide へようこそ。PDF のスライドと台本から、歩いて学ぶ Minecraft の教材ワールドを作ります。", ...
    "@at place=""新大中門"" name=""正門"""], md, Encoding="UTF-8");
cfg = crs.defaultConfig();
cfg.pdfFile = pdf; cfg.scriptFile = md; cfg.title = "CraftedSlide表紙";
cfg.layout = "map"; cfg.mapCenter = [37.8673 138.9424]; cfg.mapSize = [480 160];
cfg.speech = false;
[~, info] = crs.exportWorld(cfg, fullfile(d, "out"));
W = crs.World(info.worldDir);
a = W.Rooms(1).arrive;
pose = struct(pos=a.pos + [-2.5 0 1], look=a.look + [-1.5 -1 0]);   % 着いた所から少し左後ろ: スライドとミッピーの両方が入る
imwrite(crs.Render.snapshot(W, 1, Size=[1280 720], Pose=pose), opts.Out);
png = opts.Out;
fprintf("表紙の絵: %s\n", png);
end

function makeSlide(pdf)
% 表紙用のスライド (4:3): 緑の帯に題、できることを 4 つ、下に作者
f = figure(Visible="off", Units="pixels", Position=[100 100 800 600], Color="w");
c = onCleanup(@() close(f));
ax = axes(f, Position=[0 0 1 1], Visible="off"); xlim(ax, [0 1]); ylim(ax, [0 1]);
green = [0.0 0.45 0.30];
rectangle(ax, Position=[0 0.76 1 0.24], FaceColor=green, EdgeColor="none");
text(ax, 0.06, 0.905, "CraftedSlide", FontSize=40, FontWeight="bold", Color="w");
text(ax, 0.06, 0.81, "PDF のスライドと台本から、歩いて学ぶ教材ワールドを", FontSize=19, Color="w");
items = ["本物のキャンパスの地図を歩く", "建物の中の部屋でスライドを見る", "クイズの答えで行き先が変わる", "キャラクターが声と字幕で話す"];
icons = [0.85 0.55 0.10; 0.13 0.44 0.69; 0.75 0.20 0.20; 0.40 0.30 0.60];
for i = 1:numel(items)
    y = 0.64 - 0.12 * (i - 1);
    rectangle(ax, Position=[0.08 y - 0.035 0.05 0.07], FaceColor=icons(i, :), EdgeColor="none");
    text(ax, 0.17, y, items(i), FontSize=22);
end
rectangle(ax, Position=[0 0 1 0.09], FaceColor=[0.92 0.95 0.93], EdgeColor="none");
text(ax, 0.06, 0.045, "Minecraft Education 向け  /  MATLAB で書き出す", FontSize=14, Color=[0.25 0.25 0.25]);
text(ax, 0.94, 0.045, "新潟大学 MSIPLab", FontSize=14, Color=[0.25 0.25 0.25], HorizontalAlignment="right");
exportgraphics(f, pdf, ContentType="vector");
end
