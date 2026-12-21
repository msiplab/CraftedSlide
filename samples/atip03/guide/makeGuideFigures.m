function makeGuideFigures(opts)
% MAKEGUIDEFIGURES  受講者用の手引き (atip03-guide-ja.tex) の図を作る
%
%   makeGuideFigures                 % samples/atip03/guide/figures/ に書く
%
%   日本語版のワールドを声なしで作り (makeAtip03)、プレビュー (crs.preview) で次の絵を描く:
%     map.png    … 道順の地図 (正門・4 つの建物・A棟に番号。答えの行き先は描かない)
%     hall.png   … 中央図書館の「解説の広間」
%     quiz.png   … 中央図書館の「クイズの部屋」(クイズのスライドとミッピー)
%     talk.png   … 最初の話の会話の画面、question.png … 問題の会話の画面
%   実際のゲームの写真 (gate.png) は Windows で撮ったもの (craftedslide-review/screenshots/) を手で写す。

arguments
    opts.Cache (1, 1) string = fullfile(tempdir, "crsmap")
end
here = string(fileparts(mfilename("fullpath")));
fig = fullfile(here, "figures"); if ~isfolder(fig), mkdir(fig); end
addpath(fullfile(here, ".."));
out = fullfile(tempdir, "atip03guide"); if isfolder(out), rmdir(out, "s"); end
[~, ~, info] = makeAtip03(Language="ja", Speech=false, Dir=out, Cache=opts.Cache);
P = crs.preview(info.worldDir, fullfile(out, "pv")); W = P.world; G = info.map; nd = G.nodes;

% --- 道順の地図 ---
stops = [1 2 9 16 23 31];
names = ["正門", "中央図書館", "生協", "理学部棟", "自然科学研究棟", "工学部 A棟 (MSIPLab)"];
col = [0.42 0.62 0.30; 0.35 0.35 0.38; 0.62 0.55 0.40; 0.55 0.55 0.55; 0.30 0.50 0.85; 0.75 0.75 0.75];
img = zeros([size(G.surf), 3]);
for c = 1:6, m = G.surf == c; for j = 1:3, t = img(:, :, j); t(m) = col(c, j); img(:, :, j) = t; end, end
f = figure(Visible="off", Color="w", Position=[0 0 1500 560]); cl = onCleanup(@() close(f));
ax = axes(f, Position=[0.02 0.04 0.96 0.92]);
image(ax, permute(img, [2 1 3])); axis(ax, "image"); ax.XTick = []; ax.YTick = []; hold(ax, "on");
P0 = vertcat(nd(stops).c);
plot(ax, P0(:, 1), P0(:, 2), "--", Color=[0.77 0.35 0.07], LineWidth=2);
for i = 1:numel(stops)
    c = nd(stops(i)).c;
    plot(ax, c(1), c(2), "o", MarkerSize=26, MarkerFaceColor=[0.18 0.46 0.71], MarkerEdgeColor="w", LineWidth=2);
    text(ax, c(1), c(2), string(i), Color="w", FontWeight="bold", FontSize=16, HorizontalAlignment="center");
    text(ax, c(1), c(2) + 9, names(i), FontSize=15, FontWeight="bold", HorizontalAlignment="center", ...
        BackgroundColor=[1 1 1 0.8], Margin=1);
end
text(ax, 8, 8, "↑ 北", FontSize=15, FontWeight="bold", BackgroundColor="w");
exportgraphics(ax, fullfile(fig, "map.png"), Resolution=150);

% --- 広間・クイズの部屋 ---
b2 = nd(2).board; b5 = nd(5).board;
pose = struct(pos=[b2(1) + 4, b2(2) - 1, b2(3) + 11.5], look=[b5(4) - 2, b2(2) + 1.5, b2(3)]);
imwrite(crs.Render.snapshot(W, 3, Size=[1200 600], Fov=75, Pose=pose), fullfile(fig, "hall.png"));
b6 = nd(6).board; pose = struct(pos=[b6(1) + 4, b6(2) - 1, b6(3) + 10], look=[b6(1) + 2, b6(2) + 2, b6(3)]);
imwrite(crs.Render.snapshot(W, 6, Size=[1200 600], Fov=70, Pose=pose), fullfile(fig, "quiz.png"));
% --- 会話の画面 ---
copyfile(fullfile(out, "pv", "dialog_crs_s1.png"), fullfile(fig, "talk.png"));
copyfile(fullfile(out, "pv", "dialog_crs_q6.png"), fullfile(fig, "question.png"));
fprintf("手引きの図: %s\n", fig);
end
