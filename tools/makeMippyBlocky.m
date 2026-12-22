function [files, M] = makeMippyBlocky(opts)
% MAKEMIPPYBLOCKY  ミッピーを Minecraft のキャラクターのような「ブロックの体」にする
%
%   files = makeMippyBlocky                          % resources/mippy/ に 絵・形・動き を書く
%   makeMippyBlocky(Preview="out.png")               % 組み上げた姿を画像でも見る
%
%   書くもの (書き出し (crs.exportWorld) は npcModel = "mippy" のとき、これをワールドに写す):
%     mippy_blocky.png             絵 (128×128 のドット絵。1 単位 = 2 画素)
%     mippy_blocky.geo.json        形 (統合版の geometry。identifier は geometry.crs_mippy)
%     mippy_blocky.animation.json  動き (相手を見る・待つあいだ揺れる・話しかけると杖を振る)
%   AnimatedSlide の顔の部品 (../AnimatedSlide/characters/msip) を使うので、作り直すときだけ AnimatedSlide が要る。
%
%   ミッピー (AnimatedSlide の tools/makeMsipCharacter.m、MANUAL 9 章) の特徴をブロックで:
%     からだ   = MSIP Lab のロゴのマーク (立方体の 3 面: 上が青・見て左が緑・見て右が橙)。
%                ロゴの「閉じた箱」のとおり、角を前に向け、少し前に傾けた立方体
%     顔       = M (まゆ)・横にした S (両目。中にひとみ)・I (鼻)・横にした P (口とベロ)。
%                AnimatedSlide の部品の絵を縮めてドット絵にする (I は描き直す)
%     頭       = 大きな白い頭 (首なし。縁は墨の線)。先が内側に曲がった小さな角
%     杖       = キャラクターの右手 (見て左)。先は人差し指を立てた白い手
%     しっぽ   = 反対側 (見て右)。先がハート
%     腕と脚   = 太く短い墨色
%
%   M : 形。箱ごとの struct (name・bone・origin・size・pivot・rotation・uv (面ごとの [u v w h]))
%       ここでの座標は右手系 (Blockbench の画面と同じ): 単位は画素 (1 ブロック = 16)、足もとが y = 0、
%       前 (顔) は北 (-z)、見て左が +x。統合版の .geo.json は x が逆向きなので、書くときに直す
%       (原点の x → -(x + 幅)、軸の x → -x、回転 [x y z] → [-x -y z]。Blockbench の書き出しと同じ)。

arguments
    opts.OutDir (1, 1) string = fullfile(crs.root(), "resources", "mippy")
    opts.Preview (1, 1) string = ""
    opts.CharDir (1, 1) string = fullfile(crs.root(), "..", "AnimatedSlide", "characters", "msip")
end
[tex, al, R] = drawTexture(opts.CharDir);
[M, B] = model(R);
if ~isfolder(opts.OutDir), mkdir(opts.OutDir); end
files = fullfile(opts.OutDir, ["mippy_blocky.png", "mippy_blocky.geo.json", "mippy_blocky.animation.json"]);
imwrite(tex, files(1), Alpha=al);
writeGeo(M, B, size(tex, 1), files(2));
writeAnim(files(3));
if strlength(opts.Preview) > 0, preview(M, tex, al, opts.Preview); end
end

%% 絵 (128×128。1 単位 = 2 画素)
function [tex, al, R] = drawTexture(charDir)
N = 128;
tex = zeros(N, N, 3); al = zeros(N, N);
hex = @(h) sscanf(h(2:end), "%2x")' / 255;
INK = [0.13 0.15 0.17]; INK2 = [0.19 0.21 0.23];         % 墨 (makeMsipCharacter の ink)・少し明るい墨
FACE = [0.97 0.975 0.97]; FACE2 = [0.90 0.91 0.90];      % 顔の下地・陰
TONGUE = [0.95 0.50 0.56];
BLUE = hex('#2070B0'); ORANGE = hex('#C05010'); GREEN = hex('#508030');   % ロゴの色
WHITE = [1 1 1];

R = struct();
    function put(u, v, img, a)     % (u, v) は左上 (0 から)
        [h, w, ~] = size(img);
        if nargin < 4, a = ones(h, w); end
        tex(v + (1:h), u + (1:w), :) = img; al(v + (1:h), u + (1:w)) = a;
    end
    function img = solid(h, w, col), img = repmat(reshape(col, 1, 1, 3), h, w); end
    function img = dots(img, mask, col)
        for k = 1:3, ch = img(:, :, k); ch(mask) = col(k); img(:, :, k) = ch; end
    end
    function m = edge(h, w), m = false(h, w); m([1 end], :) = true; m(:, [1 end]) = true; end

% 頭の前 (顔) 28×28: AnimatedSlide の顔の部品 (まゆ M・目 S・鼻 I・口 P) を重ねて縮める
f = solid(28, 28, FACE);
[ik, tg] = faceMasks(charDir, 26);
f(2:27, 2:27, :) = dots(dots(f(2:27, 2:27, :), tg, TONGUE), ik, INK);
f = dots(f, edge(28, 28), INK);                          % 頭の輪郭 (絵の丸い縁の代わり)
f(17:22, 11:18, :) = solid(6, 8, FACE);                   % 鼻 = I は縮めると崩れるので描き直す (上下の横棒と 2 画素の縦棒)
nose = false(28); nose([17 21], 13:16) = true; nose(18:20, 14:15) = true;
f = dots(f, nose, INK);
put(0, 0, f); R.headFront = [0 0 28 28];
% 頭の横・後ろ・上 (縁は墨)・下 (少し暗く)
put(28, 0, dots(solid(28, 28, FACE), edge(28, 28), INK)); R.headSide = [28 0 28 28];
put(56, 0, dots(solid(28, 28, FACE2), edge(28, 28), INK)); R.headDown = [56 0 28 28];
% 墨 (腕・脚・角・しっぽ・杖) 8×8
k = solid(8, 8, INK); k = dots(k, mod((1:8)' + (1:8), 4) == 0, INK2);
put(84, 0, k); R.ink = [84 0 8 8];
% からだ (ロゴの立方体) 16×16。面の境に白い線 (ロゴの閉じた箱の白い縁)
cubeFace = @(col) dots(solid(16, 16, col), edge(16, 16), WHITE);
put(0, 28, cubeFace(BLUE));    R.blue = [0 28 16 16];
put(16, 28, cubeFace(GREEN));  R.green = [16 28 16 16];
put(32, 28, cubeFace(ORANGE)); R.orange = [32 28 16 16];
put(48, 28, solid(16, 16, INK)); R.bottom = [48 28 16 16];
% 杖の先の手 (人差し指を立てた白い手) 9×12
hand = [ ...
    "...KK...."
    "..KWWK..."
    "..KWWK..."
    "..KWWK..."
    "..KWWK..."
    ".KKWWKKK."
    "KWKWWKWWK"
    "KWWWWWWWK"
    "KWWWWWWWK"
    ".KWWWWWK."
    "..KWWWK.."
    "...KKK..."];
[img, a] = pix(hand, struct(K=INK, W=WHITE));
put(64, 28, img, a); R.hand = [64 28 9 12];
% しっぽの先のハート 8×7
heart = [ ...
    ".KK..KK."
    "KKKKKKKK"
    "KKKKKKKK"
    "KKKKKKKK"
    ".KKKKKK."
    "..KKKK.."
    "...KK..."];
[img, a] = pix(heart, struct(K=INK));
put(74, 28, img, a); R.heart = [74 28 8 7];
end

function [ik, tg] = faceMasks(charDir, n)
% AnimatedSlide の顔の部品を重ね、墨の線とベロを n×n に縮めた面にする
parts = ["brows_neutral" "eyes_open" "nose" "mouth_closed"];
rgb = ones(800, 600, 3) .* reshape([0.97 0.975 0.97], 1, 1, 3);
for p = parts
    [im, ~, a] = imread(fullfile(charDir, "parts", p + ".png"));
    im = im2double(im); a = im2double(a);
    rgb = im .* a + rgb .* (1 - a);
end
hy = 293; hs = 104;                                      % 顔の中心 (makeMsipCharacter の hub) と切り出す半分の幅
r = round(hy - hs + 1):round(hy + hs); c = round(300 - hs + 1):round(300 + hs);
inkHi = mean(rgb, 3) < 0.5; tonHi = rgb(:, :, 1) > 0.8 & rgb(:, :, 2) < 0.7;
ikc = imresize(double(inkHi(r, c)), [n n], "box"); tgc = imresize(double(tonHi(r, c)), [n n], "box");
tg = tgc > 0.25;
ik = ikc > 0.22 & ~(tg & ikc < 0.6);
end

function [img, a] = pix(rows, pal)
rows = char(rows); [h, w] = size(rows);
img = ones(h, w, 3); a = zeros(h, w);
for key = string(fieldnames(pal))'
    m = rows == char(key);
    for k = 1:3, ch = img(:, :, k); ch(m) = pal.(key)(k); img(:, :, k) = ch; end
    a(m) = 1;
end
end

%% 形 (箱の並び)
function [M, B] = model(R)
% 骨 (動かす単位): 名前・親・軸。root の下に並べる
B = struct(name=["root" "body" "mark" "head" "armR" "armL" "tail"], ...
    parent=["" "root" "root" "root" "root" "root" "root"], ...
    pivot={{[0 0 0], [0 0 0], [0 8 0], [0 13 0], [6 12 0], [-6 12 0], [-3 2.5 2.5]}});
M = struct([]);
    function add(name, bone, origin, sz, uv, pivot, rot)
        if nargin < 6, pivot = origin; rot = [0 0 0]; end
        M(end + 1).name = name; M(end).bone = bone; M(end).origin = origin; M(end).size = sz;   %#ok<SETNU>
        M(end).pivot = pivot; M(end).rotation = rot; M(end).uv = uv;
    end
all6 = @(r) struct(north=r, south=r, east=r, west=r, up=r, down=r);
ink = all6(R.ink);
% 脚 (太く短い)
add("legL", "body", [0.5 0 -1.5], [3 4 3], ink);
add("legR", "body", [-3.5 0 -1.5], [3 4 3], ink);
% からだ = ロゴの立方体。角を前に (y に 45°)。上が青、見て左 (+x 寄り) が緑、見て右が橙
cb = struct(up=R.blue, down=R.bottom, east=R.green, south=R.green, north=R.orange, west=R.orange);
add("mark", "mark", [-5 3 -5], [10 10 10], cb, [0 8 0], tiltedCube(45, -25));   % 45° 回して、前に 25° 傾ける (ロゴの見え方)
% 頭 (13 の立方体。首なしでからだの上に乗る。顔は北。少し後ろに置き、からだの青い上の面の前の角を見せる)
hs = all6(R.headSide); hs.north = R.headFront; hs.down = R.headDown;
add("head", "head", [-6.5 13 -4.5], [13 13 13], hs);
% 角: 頭の上の肩から、外へ開いて立ち、先が軽く内側へ曲がる小さな角 (😈)
% 根もと・中・先の 3 つの箱を小さくしながら積む。中は外へ、先は中より内側へずらす (回さない)
for sx = [1 -1]
    c0 = 3.5 * sx;                                   % 根もとの真ん中の x
    add("horn" + (sx > 0) + "a", "head", [c0 - 1, 26, 1], [2 1.5 2], ink);
    add("horn" + (sx > 0) + "b", "head", [c0 - 0.75 + 0.6 * sx, 27.5, 1.25], [1.5 1 1.5], ink);
    add("horn" + (sx > 0) + "c", "head", [c0 - 0.5 + 0.25 * sx, 28.5, 1.5], [1 1 1], ink);   % 先は軽く内側へ曲げる
end
% 腕: キャラクターの右手 (見て左、+x) は杖を持って上げる。左手 (見て右) は下げる
add("armR", "armR", [5 10 -1.5], [3 6 3], ink, [6 12 0], [0 0 -40]);
add("staff", "armR", [9.5 4 -2.5], [1 22 1], ink, [10 15 -2], [0 0 0]);
add("hand", "armR", [7.75 25.5 -2], [4.5 6 0], struct(north=R.hand, south=R.hand), [10 25.5 -2], [0 0 0]);   % 手首 (絵の下の真ん中) を杖の先 (x = 10) に合わせる
add("armL", "armL", [-8 6 -1.5], [3 6 3], ink, [-6 12 0], [0 0 -25]);
% しっぽ: 見て右 (-x) の後ろへ伸び、上に曲がり、先にハート
add("tail1", "tail", [-11 2 2], [8 1 1], ink);
add("tail2", "tail", [-12 2 2], [1 7 1], ink);
add("heart", "tail", [-14 8.5 2.5], [4 3.5 0], struct(north=R.heart, south=R.heart));
end

%% 統合版の形 (.geo.json)
function writeGeo(M, B, texN, file)
fx = @(p) [-p(1), p(2), p(3)];
bones = cell(1, numel(B.name));
for b = 1:numel(B.name)
    bone = struct(name=B.name(b));
    if strlength(B.parent(b)) > 0, bone.parent = B.parent(b); end
    bone.pivot = fx(B.pivot{b});
    cubes = {};
    for c = M([M.bone] == B.name(b))
        cu = struct(origin=[-(c.origin(1) + c.size(1)), c.origin(2), c.origin(3)], size=c.size);
        if any(c.rotation ~= 0), cu.pivot = fx(c.pivot); cu.rotation = round([-c.rotation(1), -c.rotation(2), c.rotation(3)], 3); end
        uv = struct();
        for f = string(fieldnames(c.uv))'
            r = c.uv.(f);
            if ismember(f, ["up" "down"]), uv.(f) = struct(uv=r(1:2) + r(3:4), uv_size=-r(3:4));   % 上下の面は統合版では裏返る
            else, uv.(f) = struct(uv=r(1:2), uv_size=r(3:4));
            end
        end
        cu.uv = uv;
        cubes{end + 1} = cu; %#ok<AGROW>
    end
    if ~isempty(cubes), bone.cubes = cubes; end
    bones{b} = bone;
end
g = struct(format_version="1.12.0");
g.mc_geometry = {struct(description=struct(identifier="geometry.crs_mippy", texture_width=texN, texture_height=texN, ...
    visible_bounds_width=2.5, visible_bounds_height=2.5, visible_bounds_offset=[0 1.25 0]), bones={bones})};
writeText(file, jsonencode(g, PrettyPrint=true));
end

%% 動き (.animation.json)。角度は度、math.sin も度
function writeAnim(file)
a = containers.Map();   % アニメーションの名前 (点を含む) → 中身
% 相手を見る (頭だけ。体の向きは振る舞いの look_at_player が変える)
a("animation.crs_mippy.look_at_target") = struct(loop=true, bones=struct( ...
    head=struct(rotation={{"query.target_x_rotation", "query.target_y_rotation", 0}})));
% 待つあいだ: 体を少し上下に揺らし、しっぽを振り、杖の腕をゆっくり動かす
a("animation.crs_mippy.idle") = struct(loop=true, bones=struct( ...
    root=struct(position={{0, "math.abs(math.sin(query.life_time * 120)) * 0.4", 0}}), ...
    tail=struct(rotation={{0, "math.sin(query.life_time * 100) * 18", 0}}), ...
    armR=struct(rotation={{0, 0, "math.sin(query.life_time * 60) * 5"}}), ...
    armL=struct(rotation={{"math.sin(query.life_time * 60) * 8", 0, 0}})));
% 話しかけられたとき (会話を開く命令 playanimation で): 杖を 2 回振ってうなずく
k = @(v) containers.Map(["0.0" "0.25" "0.5" "0.75" "1.0"], {[0 0 0], v, [0 0 0], v, [0 0 0]});   % キー フレーム (時刻 → 角度)
a("animation.crs_mippy.wave") = struct(animation_length=1.0, bones=struct( ...
    armR=struct(rotation=k([0 0 25])), head=struct(rotation=k([8 0 0]))));
j = struct(format_version="1.8.0", animations=a);
writeText(file, jsonencode(j, PrettyPrint=true));
end

function writeText(file, txt)
txt = replace(txt, '"mc_geometry"', '"minecraft:geometry"');
fid = fopen(file, "w", "n", "UTF-8"); fprintf(fid, "%s", txt); fclose(fid);
end

function r = tiltedCube(yaw, pitch)
% y に yaw 回してから、前 (x 軸のまわり) に pitch 傾ける回転を、箱の回転 [x y z] (統合版と同じ順: x → y → z) で表す
c = cosd(yaw); s = sind(yaw); Ry = [c 0 s; 0 1 0; -s 0 c];
c = cosd(pitch); s = sind(pitch); Rx = [1 0 0; 0 c -s; 0 s c];
R = Rx * Ry;
r = [atan2d(R(3, 2), R(3, 3)), -asind(R(3, 1)), atan2d(R(2, 1), R(1, 1))];
end

%% 組み上げた姿を描く (MATLAB の中だけ。ゲームでの見え方は統合版で確かめる)
function preview(M, tex, al, file)
fig = figure(Visible="off", Color="w", Position=[0 0 1500 600]);
t = tiledlayout(fig, 1, 4, Padding="compact", TileSpacing="compact");
views = {[180 0], [180 30], [215 22], [40 18]};
names = ["正面", "正面 (上から。人の目の高さ)", "斜め前", "斜め後ろ"];
for v = 1:4
    ax = nexttile(t); hold(ax, "on"); axis(ax, "equal", "off");
    for i = 1:numel(M), drawCube(ax, M(i), tex, al); end
    [gx, gz] = meshgrid(-16:16:16, -16:16:16);
    surf(ax, gx, gz, zeros(size(gx)), FaceColor=[0.55 0.75 0.45], EdgeColor=[0.35 0.5 0.3], FaceAlpha=0.5);
    view(ax, views{v}(1), views{v}(2)); camproj(ax, "perspective");
    xlim(ax, [-16 16]); ylim(ax, [-16 16]); zlim(ax, [0 32]);
    title(ax, names(v), FontSize=14);
end
exportgraphics(fig, file, Resolution=110); close(fig);
big = imresize(tex, 4, "nearest"); a = imresize(al, 4, "nearest");
n = size(big, 1);
chk = 0.85 + 0.1 * xor(mod(floor((0:n - 1)' / 8), 2), mod(floor((0:n - 1) / 8), 2));
imwrite(big .* a + chk .* (1 - a), replace(file, ".png", "_texture.png"));
end

function drawCube(ax, c, tex, al)
o = c.origin; s = c.size; x0 = o(1); x1 = o(1) + s(1); y0 = o(2); y1 = o(2) + s(2); z0 = o(3); z1 = o(3) + s(3);
F = struct( ...   % 外から見て [左上 右上 左下 右下]
    north={{[x1 y1 z0], [x0 y1 z0], [x1 y0 z0], [x0 y0 z0]}}, ...
    south={{[x0 y1 z1], [x1 y1 z1], [x0 y0 z1], [x1 y0 z1]}}, ...
    east ={{[x1 y1 z1], [x1 y1 z0], [x1 y0 z1], [x1 y0 z0]}}, ...
    west ={{[x0 y1 z0], [x0 y1 z1], [x0 y0 z0], [x0 y0 z1]}}, ...
    up   ={{[x1 y1 z1], [x0 y1 z1], [x1 y1 z0], [x0 y1 z0]}}, ...
    down ={{[x1 y0 z0], [x0 y0 z0], [x1 y0 z1], [x0 y0 z1]}});
for fn = string(fieldnames(c.uv))'
    if s(1) == 0 && ismember(fn, ["north" "south" "up" "down"]) || ...
       s(3) == 0 && ismember(fn, ["east" "west" "up" "down"]), continue; end
    r = c.uv.(fn);
    img = tex(r(2) + (1:r(4)), r(1) + (1:r(3)), :); a = al(r(2) + (1:r(4)), r(1) + (1:r(3)));
    img = imresize(img, 8, "nearest"); a = imresize(a, 8, "nearest");
    P = cellfun(@(p) rot(p, c.pivot, c.rotation), F.(fn), UniformOutput=false);
    X = [P{1}(1) P{2}(1); P{3}(1) P{4}(1)];
    Y = [P{1}(2) P{2}(2); P{3}(2) P{4}(2)];
    Z = [P{1}(3) P{2}(3); P{3}(3) P{4}(3)];
    % 描く座標: (x, -z, y) で y を上に (向きを保つ回転。前 (-z) は +Y)
    surface(ax, X, -Z, Y, CData=img, FaceColor="texturemap", EdgeColor="none", ...
        AlphaData=a, FaceAlpha="texturemap", AlphaDataMapping="none");
end
end

function p = rot(p, pv, r)
q = p - pv;
a = deg2rad(r);
Rx = [1 0 0; 0 cos(a(1)) -sin(a(1)); 0 sin(a(1)) cos(a(1))];
Ry = [cos(a(2)) 0 sin(a(2)); 0 1 0; -sin(a(2)) 0 cos(a(2))];
Rz = [cos(a(3)) -sin(a(3)) 0; sin(a(3)) cos(a(3)) 0; 0 0 1];
p = (Rz * Ry * Rx * q(:))' + pv;
end
