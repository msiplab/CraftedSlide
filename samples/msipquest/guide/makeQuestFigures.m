function makeQuestFigures(opts)
% MAKEQUESTFIGURES  MSIP Quest の案内のパンフレット (msipquest-pamphlet-ja.tex) の図を作る
%
%   makeQuestFigures                          % 声なしのワールドを作って描く (数分〜30 分)
%   makeQuestFigures(World=W, Map=info.map)   % もう読み込んだ crs.World と地図を使う
%   makeQuestFigures(Language="en")           % 英語版のワールドで描く (figures-en/ に書く。msipquest-pamphlet-en.tex が使う)
%
%   samples/msipquest/guide/figures/ (英語版は figures-en/) に書く:
%     gate.png  … 正門 (表紙のスライド・ミッピー・ロゴ)
%     map.png   … 道順の地図 (正門・13 の建物・MSIPLab に番号。答えの行き先は描かない)
%     door.png  … 生協の入口 (名前の板と光の柱。光の柱は絵の上に描き足した「イメージ」)
%     hall.png  … 中央図書館の解説の広間、quiz.png … クイズの部屋
%     goal.png  … ゴールの部屋 (クリアのスライドと、その右の金の博士の帽子)。日本語版はマニュアルの msipquest-goal.png にも写す。
%                 案内のパンフレットには載せない (帽子は部屋に入るまで見せない)
%   mippy-front.png は Windows の統合版で撮ったブロックのミッピー (手で置く)。

arguments
    opts.World = []
    opts.Map = []
    opts.Cache (1, 1) string = ""
    opts.Language (1, 1) string {mustBeMember(opts.Language, ["ja", "en"])} = "ja"
end
here = string(fileparts(mfilename("fullpath")));
en = opts.Language == "en";
fig = fullfile(here, "figures"); if en, fig = fullfile(here, "figures-en"); end
if ~isfolder(fig), mkdir(fig); end
W = opts.World; G = opts.Map;
if isempty(W)
    addpath(fullfile(here, ".."));
    out = fullfile(tempdir, "questguide"); if isfolder(out), rmdir(out, "s"); end
    [~, ~, info] = makeMsipQuest(Dir=out, Speech=false, Html=false, Cache=opts.Cache, Language=opts.Language);
    P = crs.preview(info.worldDir, fullfile(out, "pv")); W = P.world; G = info.map;
end
nd = G.nodes;

% --- 道順の地図 ---
stops = [1, 2 + 7 * (0:12), 93];
col = [0.42 0.62 0.30; 0.35 0.35 0.38; 0.62 0.55 0.40; 0.55 0.55 0.55; 0.30 0.50 0.85; 0.75 0.75 0.75];
img = zeros([size(G.surf), 3]);
for c = 1:6, m = G.surf == c; for j = 1:3, t = img(:, :, j); t(m) = col(c, j); img(:, :, j) = t; end, end
f = figure(Visible="off", Color="w", Position=[0 0 1800 640]); cl = onCleanup(@() close(f));
ax = axes(f, Position=[0.01 0.02 0.98 0.96]);
image(ax, permute(img, [2 1 3])); axis(ax, "image"); ax.XTick = []; ax.YTick = []; hold(ax, "on");
P0 = vertcat(nd(stops).c);
plot(ax, P0(:, 1), P0(:, 2), "--", Color=[0.77 0.35 0.07], LineWidth=2.5);
for i = 1:numel(stops)
    c = nd(stops(i)).c;
    if i == 1, s = "S"; fc = [0 0.53 0.33]; elseif i == numel(stops), s = "G"; fc = [0.85 0.65 0.05]; else, s = string(i - 1); fc = [0.18 0.46 0.71]; end
    plot(ax, c(1), c(2), "o", MarkerSize=24, MarkerFaceColor=fc, MarkerEdgeColor="w", LineWidth=2);
    text(ax, c(1), c(2), s, Color="w", FontWeight="bold", FontSize=14, HorizontalAlignment="center");
end
north = "↑ 北"; if en, north = "↑ N"; end
text(ax, 6, 8, north, FontSize=16, FontWeight="bold", BackgroundColor="w");
exportgraphics(ax, fullfile(fig, "map.png"), Resolution=150);

% --- 正門 (表紙) ---
b1 = nd(1).board;
pose = struct(pos=[b1(1) + 3, b1(2) + 1, b1(3) + 18], look=[b1(1) + 3.5, b1(2) + 4.5, b1(3)]);
imwrite(crs.Render.snapshot(W, 1, Size=[1200 600], Fov=60, Pose=pose), fullfile(fig, "gate.png"));
% --- 解説の広間・クイズの部屋 (中央図書館) ---
b3 = nd(3).board; b4 = nd(4).board; b6 = nd(6).board;
pose = struct(pos=[(b3(1) + b3(4)) / 2 - 4.5, b3(2) - 1.5, b3(3) + 10], look=[(b4(1) + b4(4)) / 2 - 2, (b3(2) + b3(5)) / 2, b3(3)]);
imwrite(crs.Render.snapshot(W, 3, Size=[1200 600], Fov=72, Pose=pose), fullfile(fig, "hall.png"));
pose = struct(pos=[b6(1) + 4, b6(2) - 1, b6(3) + 10], look=[b6(1) + 2, b6(2) + 2, b6(3)]);
imwrite(crs.Render.snapshot(W, 6, Size=[1200 600], Fov=70, Pose=pose), fullfile(fig, "quiz.png"));
% --- 生協の入口: 名前の板と光の柱 ---
n = nd(16);
W.exec("function crs/beam_16");
box = [n.beam(1) - 40, n.g - 3, n.beam(3) - 25, n.beam(1) + 28, n.g + 12, n.beam(3) + 25];
pos = [n.door.npc(1) + 11, n.g + 3, n.door.npc(3) + 13]; look = [n.door.npc(1) - 3, n.g + 5, n.door.npc(3) - 1];
imwrite(snapBeam(W, box, pos, look, 64, [1200 700], n.beam), fullfile(fig, "door.png"));
W.exec("function crs/beam_off");
% --- ゴール ---
k = numel(nd);
bk = nd(k).board; t = nd(k).trophy;                    % 部屋の南西の隅から、板と帽子 (ロゴは南の面) を見る
pose = struct(pos=[bk(1) + 1, bk(2) + 1, bk(3) + 11], look=[(bk(4) + t.topLeft(1) + 2) / 2, bk(2) + 2.5, bk(3) + 3]);
imwrite(crs.Render.snapshot(W, k, Size=[1200 600], Fov=80, Pose=pose), fullfile(fig, "goal.png"));
if ~en, copyfile(fullfile(fig, "goal.png"), fullfile(here, "..", "..", "..", "docs", "manual", "figures", "msipquest-goal.png")); end
fprintf("案内の図: %s\n", fig);
end

function img = snapBeam(W, box, pos, look, fov, sz, beam)
% 外の景色を描き、行き先の光の柱 (ビーコンの光。ここでは半透明の円柱で描き足す) を重ねる
f = figure(Visible="off", Color=[0.55 0.75 0.95], Units="pixels", Position=[0 0 sz]); c = onCleanup(@() close(f));
ax = axes(f, Position=[0 0 1 1]);
crs.Render.scene(ax, W, box, 64, 16); crs.Render.fences(ax, W, box); crs.Render.npcs(ax, W, box);
hold(ax, "on"); [X, Y, Z] = cylinder(0.35, 24);
surf(ax, X + beam(1) + 0.5, Y - beam(3) - 0.5, Z * 60 + beam(2) + 1, FaceColor=[0.75 0.9 1], EdgeColor="none", FaceAlpha=0.55);
crs.Render.camera(ax, pos, look, fov); drawnow;
fr = getframe(f); img = fr.cdata;
end
