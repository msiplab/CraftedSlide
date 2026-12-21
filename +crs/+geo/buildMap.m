function G = buildMap(M, R, cols, rows)
% BUILDMAP  地図 (crs.geo.makeMap) とスライドの行き先 (crs.routes) から、地図のワールドを作る命令を組み立てる
%
%   G = crs.geo.buildMap(M, R, cols, rows)    % cols・rows: スライドの板のブロックの数
%
%   スライド k ごとに地点 (広場) を置く: @at place= (地図の名前) か lat=・lon=、無ければ自動で散らす。
%   広場は 13×13 ブロックの平らな床。北の端にスライドの板 (南を向く)、NPC、まわりに柵 (門)。
%   柵は、その地点へ行くボタン (正解・間違い・次へ) を押すと消える (crs/open_k)。最初の地点には柵が無い。
%   広場のまわりの地面は、歩いて出入りできるよう 1 ブロックずつの坂にする。
%
%   G.nodes(k): name・c (中心の [x z])・g (床の y)・spawn・look・npc・fenced・ring ([x y z] の列)
%   G.terrain : 地形の命令 (string の列)、G.plaza : 広場・板・NPC の命令、G.open{k} : 柵を消す命令
%   G.areas   : ticking area ([x1 y1 z1 x2 y2 z2] の行。1 つ 100 チャンクまで)
%   G.top     : いちばん高いブロックの y

n = numel(R);
nx = M.size(1); nz = M.size(2);
ground = M.ground; surf = M.surf; bid = M.bid;
half = 6; margin = 10;
% --- 地点の場所 ---
free = bid == 0;
[I, J] = ndgrid(1:nx, 1:nz);
nodes = struct("name", {}, "c", {}, "g", {}, "spawn", {}, "look", {}, "npc", {}, "fenced", {}, "ring", {}, "board", {});
taken = zeros(0, 2);
for k = 1:n
    want = []; name = "";
    a = R(k).at;
    if ~isempty(a) && strlength(a.place) > 0
        hit = find(M.places.name == a.place, 1);
        if isempty(hit), hit = find(contains(M.places.name, a.place), 1); end
        if isempty(hit), error("crs:map", "スライド %d: 地図に「%s」がありません", k, a.place); end
        want = [M.places.x(hit), M.places.z(hit)]; name = M.places.name(hit);
    elseif ~isempty(a) && ~isnan(a.lat)
        [e, nn] = projfwd(M.proj, a.lat, a.lon); [e0, n0] = projfwd(M.proj, M.center(1), M.center(2));
        want = [(e - e0) / M.scale + (nx + 1) / 2, -(nn - n0) / M.scale + (nz + 1) / 2]; name = sprintf("地点 %d", k);
    else
        t = 2 * pi * (k - 1) / max(n, 1);                  % 自動: 真ん中のまわりに散らす
        want = [nx / 2 + 0.3 * nx * cos(t), nz / 2 + 0.3 * nz * sin(t)]; name = sprintf("地点 %d", k);
    end
    c = nearestFree(free, want, half + 1, margin, taken, nx, nz);
    if isempty(c), error("crs:map", "スライド %d: 「%s」の近くに広場を置ける場所がありません", k, name); end
    taken(end+1, :) = c; %#ok<AGROW>
    sq = abs(I - c(1)) <= half & abs(J - c(2)) <= half;
    g = round(median(ground(sq)));
    nodes(k).name = name; nodes(k).c = c; nodes(k).g = g;
    % 広場を平らに、まわり 1〜5 ブロックは坂 (高さの差を距離まで)
    d = max(abs(I - c(1)) - half, abs(J - c(2)) - half);
    ground(d <= 0) = g; surf(d <= 0) = 6;
    ring = d >= 1 & d <= 5 & bid == 0;
    ground(ring) = min(max(ground(ring), g - d(ring)), g + d(ring));
end
% --- 地点ごとの広場・板・NPC・柵 ---
plaza = strings(0, 1); open = cell(1, n);
target = false(1, n);
for k = 1:n
    t = [R(k).next, R(k).correct, R(k).wrong]; t = t(t > 0 & t ~= k);
    if isempty(R(k).quiz), t = R(k).next; t = t(t > 0 & t ~= k); end
    target(t) = true;
end
for k = 1:n
    c = nodes(k).c; g = nodes(k).g; x = c(1) - 1; z = c(2) - 1;      % 格子の番号 → ワールドの座標 (0 から)
    bz = z - half + 1;                                               % 板の z (北の端の 1 つ内側)
    bx1 = x - floor(cols / 2); bx2 = bx1 + cols - 1;
    plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d air", x - half, g + 1, z - half, x + half, g + rows + 4, z + half); %#ok<AGROW>
    plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d stone_bricks", bx1 - 1, g + 1, bz, bx2 + 1, g + rows + 2, bz); %#ok<AGROW>
    nodes(k).board = [bx1, g + 2, bz, bx2, g + rows + 1, bz];
    nodes(k).npc = [x - 3, g + 1, z];
    nodes(k).spawn = [x, g + 1, z + 3];
    nodes(k).look = [x, g + 2 + floor(rows / 2), bz];
    nodes(k).fenced = k ~= 1 && target(k);
    [rx, rz] = find(max(abs(I - c(1)), abs(J - c(2))) == half);
    nodes(k).ring = [rx - 1, repmat(g + 1, numel(rx), 1), rz - 1];
    if nodes(k).fenced
        plaza = [plaza; compose("setblock %d %d %d oak_fence", nodes(k).ring)]; %#ok<AGROW>
        open{k} = compose("setblock %d %d %d air", nodes(k).ring);
    else
        open{k} = strings(0, 1);
    end
end
% --- 地形 ---
blk = ["grass_block", "gray_concrete", "grass_path", "stone", "water", "smooth_stone"];   % 統合版の名前 (dirt_path は Java 版の名前で、統合版 1.26.30 には無い)
lo = min(ground(:)) - 3;
T = strings(0, 1);
T = [T; boxes(0, lo, 0, nx - 1, min(ground(:)) - 1, nz - 1, "dirt")];
for y = min(ground(:)):max(ground(:)) - 1
    T = [T; rects(ground > y, y, y, "dirt")]; %#ok<AGROW>
end
for code = 1:numel(blk)
    for y = unique(ground(surf == code))'
        T = [T; rects(surf == code & ground == y, y, y, blk(code))]; %#ok<AGROW>
    end
end
top = max(ground(:));
for b = 1:numel(M.bTop)
    m = M.bid == b & surf ~= 6;                          % 広場に重なった所は建てない
    if ~any(m(:)), continue; end
    base = max(ground(m)); h = M.bTop(b) - M.ground(find(M.bid == b, 1)) + base;
    T = [T; rects(m, base + 1, h - 1, "white_concrete"); rects(m, h, h, "light_gray_concrete")]; %#ok<AGROW>
    top = max(top, h);
end
top = max([top, [nodes.g] + rows + 4]);
% 地図の端: 見えない壁 (barrier)
T = [T; boxes(-1, lo, -1, -1, top + 4, nz, "barrier"); boxes(nx, lo, -1, nx, top + 4, nz, "barrier"); ...
    boxes(0, lo, -1, nx - 1, top + 4, -1, "barrier"); boxes(0, lo, nz, nx - 1, top + 4, nz, "barrier")];
% ticking area: z の帯に分けて 1 つ 100 チャンクまで
cx = floor(nx / 16) - floor(-1 / 16) + 1; per = max(1, floor(100 / cx));   % x のチャンクの数 (-1〜nx)
areas = zeros(0, 6);
for z0 = -16:per * 16:nz                                % チャンクの境目にそろえる
    areas(end+1, :) = [-1, lo, max(z0, -1), nx, top + 4, min(nz, z0 + per * 16 - 1)]; %#ok<AGROW>
end
if size(areas, 1) > 9, error("crs:map", "地図が広すぎます (ticking area が %d 個。10 個まで)", size(areas, 1)); end
G = struct(nodes=nodes, terrain=T, plaza=plaza, open={open}, areas=areas, top=top, ground=ground, surf=surf);
end

function c = nearestFree(free, want, r, margin, taken, nx, nz)
% want に近い所で、まわり r ブロックに建物が無く、地図の端・ほかの地点から離れた所
c = [];
okc = conv2(double(~free), ones(2 * r + 1), "same") == 0;
okc([1:margin, end - margin + 1:end], :) = false; okc(:, [1:margin, end - margin + 1:end]) = false;
[I, J] = ndgrid(1:nx, 1:nz);
for t = 1:size(taken, 1)
    okc(max(abs(I - taken(t, 1)), abs(J - taken(t, 2))) < 2 * r + 4) = false;
end
if ~any(okc(:)), return; end
d = (I - want(1)) .^ 2 + (J - want(2)) .^ 2; d(~okc) = Inf;
[~, i] = min(d(:)); [a, b] = ind2sub([nx nz], i); c = [a b];
end

function L = rects(mask, y1, y2, block)
% mask (格子) を長方形に分けて fill の命令に (格子の番号 → ワールドの座標は -1)
L = strings(0, 1);
if y2 < y1, return; end
mask = logical(mask);
while any(mask(:))
    [i, j] = find(mask, 1);
    i2 = i; while i2 < size(mask, 1) && mask(i2 + 1, j), i2 = i2 + 1; end
    j2 = j; while j2 < size(mask, 2) && all(mask(i:i2, j2 + 1)), j2 = j2 + 1; end
    mask(i:i2, j:j2) = false;
    L = [L; boxes(i - 1, y1, j - 1, i2 - 1, y2, j2 - 1, block)]; %#ok<AGROW>
end
end

function L = boxes(x1, y1, z1, x2, y2, z2, block)
% fill は 32768 ブロックまでなので、大きい箱は分ける
L = strings(0, 1);
if y2 < y1, return; end
v = (x2 - x1 + 1) * (y2 - y1 + 1) * (z2 - z1 + 1);
if v <= 32768
    L = sprintf("fill %d %d %d %d %d %d %s", x1, y1, z1, x2, y2, z2, block); return
end
s = [x2 - x1, y2 - y1, z2 - z1];
[~, a] = max(s);
switch a
    case 1, m = floor((x1 + x2) / 2); L = [boxes(x1, y1, z1, m, y2, z2, block); boxes(m + 1, y1, z1, x2, y2, z2, block)];
    case 2, m = floor((y1 + y2) / 2); L = [boxes(x1, y1, z1, x2, m, z2, block); boxes(x1, m + 1, z1, x2, y2, z2, block)];
    case 3, m = floor((z1 + z2) / 2); L = [boxes(x1, y1, z1, x2, y2, m, block); boxes(x1, y1, m + 1, x2, y2, z2, block)];
end
end
