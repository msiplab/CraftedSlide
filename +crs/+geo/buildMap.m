function G = buildMap(M, R, cols, rows)
% BUILDMAP  地図 (crs.geo.loadMap: 地理データ・生成・手で決める) とスライドの行き先 (crs.routes) から、地図のワールドを作る命令を組み立てる
%
%   G = crs.geo.buildMap(M, R, cols, rows)    % cols・rows: スライドの板のブロックの数
%
%   スライド k ごとに地点 (広場) を置く: @at place= (地図の名前) か lat=・lon= (地理データの地図) か x=・z= (ブロックの座標)、無ければ自動で散らす。
%   広場は 13×13 ブロックの平らな床。北の端にスライドの板 (南を向く)、NPC、まわりに柵 (門)。
%   柵は、その地点へ行くボタン (正解・間違い・次へ) を押すと消える (crs/open_k)。最初の地点には柵が無い。
%   広場のまわりの地面は、歩いて出入りできるよう 1 ブロックずつの坂にする。
%
%   @at に room= があるスライドは、地点を建物 (place) の入口 (side の向き、既定 east) に置き、広場の真ん中に入口の NPC を置く。
%   入口の NPC と話すと、建物の中 (地図の下に作る、閉じた部屋) へ入る。
%   @at に room= だけ (place・lat・lon が無い) のスライドは、前の建物の続き (同じ建物の中)。
%   建物の中では、同じ room= のスライドを 1 つの部屋 (広間) の北の壁に左から順に並べ、それぞれの板の左前に人を置く。
%   部屋は room= の出てくる順に東へ並べ、隣の部屋とは東の壁の入口でつなぐ (歩いて移る。ボタンで飛ばない)。
%   ほかの建物の部屋の並びと重なるときは、下の段に作る。
%   G.nodes(k): name・c (中心の [x z])・g (床の y)・spawn・look・npc・board・fenced・ring ([x y z] の列)・
%               room (部屋の名前、"" = 外の地点)・door (入口の npc・spawn・look。外の地点・続きの部屋は [])・
%               base (建物の最初のスライドの番号。建物の続きのスライドはその番号、ほかは自分)
%               (建物の中のスライドの spawn・look・npc・board は、部屋の中のもの)
%   G.terrain : 地形の命令 (string の列)、G.plaza : 広場・板・NPC の命令、G.open{k} : 柵を消す命令
%   G.areas   : ticking area ([x1 y1 z1 x2 y2 z2] の行。1 つ 100 チャンクまで)
%   G.top     : いちばん高いブロックの y

n = numel(R);
nx = M.size(1); nz = M.size(2);
ground = M.ground; surf = M.surf; bid = M.bid;
half = 6; margin = 10;
Dr = 11; Hr = rows + 4;                                 % 建物の中の部屋の奥行き・高さ (部屋のワールドと同じ)
% --- 地点の場所 ---
free = bid == 0;
[I, J] = ndgrid(1:nx, 1:nz);
nodes = struct("name", {}, "c", {}, "g", {}, "spawn", {}, "look", {}, "npc", {}, "fenced", {}, "ring", {}, "board", {}, "room", {}, "door", {}, "base", {}, "art", {}, "trophy", {}, "slot", {}, "plate", {}, "beam", {});
taken = zeros(0, 2);
isBldg = false(1, n);                                   % 建物の中の部屋 (最初の部屋と続きの部屋)
for k = 1:n
    want = []; name = ""; bmask = [];
    a = R(k).at;
    if isInner(a)                                       % 続きの部屋: 前の建物の中
        b = find(isBldg(1:k-1), 1, "last");
        if isempty(b), error("crs:map", "スライド %d: @at room= だけの部屋の前に、建物の入口 (@at place=… room=…) がありません", k); end
        b = nodes(b).base;
        nodes(k).name = nodes(b).name; nodes(k).c = nodes(b).c; nodes(k).g = nodes(b).g;
        nodes(k).room = string(a.room); nodes(k).door = []; nodes(k).base = b; isBldg(k) = true;
        continue
    end
    if ~isempty(a) && strlength(a.place) > 0
        hit = find(M.places.name == a.place, 1);
        if isempty(hit), hit = find(contains(M.places.name, a.place), 1); end
        if isempty(hit), error("crs:map", "スライド %d: 地図に「%s」がありません", k, a.place); end
        want = [M.places.x(hit), M.places.z(hit)]; name = M.places.name(hit);
        if strlength(getf(a, "room", "")) > 0 && ismember("bid", string(M.places.Properties.VariableNames)) && M.places.bid(hit) > 0
            bmask = M.bid == M.places.bid(hit);
        end
    elseif ~isempty(a) && ~isnan(getf(a, "x", NaN))
        want = [getf(a, "x", NaN), getf(a, "z", NaN)] + 1; name = sprintf("地点 %d", k);   % ブロックの座標 (0 から) → 格子の番号
        if isnan(want(2)), error("crs:map", "スライド %d: @at の x= と z= は組で書きます", k); end
    elseif ~isempty(a) && ~isnan(a.lat)
        if ~isfield(M, "proj") || isempty(M.proj), error("crs:map", "スライド %d: @at の lat・lon は地理データの地図だけで使えます (place= か x=・z= に)", k); end
        [e, nn] = projfwd(M.proj, a.lat, a.lon); [e0, n0] = projfwd(M.proj, M.center(1), M.center(2));
        want = [(e - e0) / M.scale + (nx + 1) / 2, -(nn - n0) / M.scale + (nz + 1) / 2]; name = sprintf("地点 %d", k);
    else
        t = 2 * pi * (k - 1) / max(n, 1);                  % 自動: 真ん中のまわりに散らす
        want = [nx / 2 + 0.3 * nx * cos(t), nz / 2 + 0.3 * nz * sin(t)]; name = sprintf("地点 %d", k);
    end
    if strlength(getf(a, "name", "")) > 0, name = a.name; end
    if ~isempty(bmask)                                    % 建物の入口: 建物のその向きの面の外
        [bx, bz] = find(bmask); off = half + 3;
        switch getf(a, "side", "east")
            case "west", want = [min(bx) - off, round(median(bz(bx <= min(bx) + 2)))];
            case "south", want = [round(median(bx(bz >= max(bz) - 2))), max(bz) + off];
            case "north", want = [round(median(bx(bz <= min(bz) + 2))), min(bz) - off];
            otherwise, want = [max(bx) + off, round(median(bz(bx >= max(bx) - 2)))];
        end
    end
    c = nearestFree(free, want, half + 1, margin, taken, nx, nz);
    if isempty(c), error("crs:map", "スライド %d: 「%s」の近くに広場を置ける場所がありません", k, name); end
    taken(end+1, :) = c; %#ok<AGROW>
    sq = abs(I - c(1)) <= half & abs(J - c(2)) <= half;
    g = round(median(ground(sq)));
    nodes(k).name = name; nodes(k).c = c; nodes(k).g = g;
    nodes(k).room = string(getf(a, "room", "")); nodes(k).door = []; nodes(k).base = k;
    isBldg(k) = strlength(nodes(k).room) > 0;
    if ~isempty(bmask)
        [bx, bz] = find(bmask); [~, i] = min((bx - c(1)) .^ 2 + (bz - c(2)) .^ 2);
        nodes(k).door = struct(toward=[bx(i), bz(i)]);  % 建物のいちばん近いブロック (後で入口の向きに)
    end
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
    t = [R(k).next, R(k).correct, R(k).wrong, R(k).dest]; t = t(t > 0 & t ~= k);
    if isempty(R(k).quiz), t = R(k).next; t = t(t > 0 & t ~= k); end
    t = t([nodes(t).base] ~= nodes(k).base);            % 同じ建物の中の行き先は柵が要らない
    target([nodes(t).base]) = true;
end
lo = min(ground(:)) - 3;                               % 地形のいちばん下
roomY = lo - Hr - 6;                                    % 建物の中の部屋は地図の下に (見えない所)
step = Hr + 8;                                          % 建物の部屋の並びが重なるときは下へずらす
yMin = roomY;
for k = 1:n
    c = nodes(k).c; g = nodes(k).g; x = c(1) - 1; z = c(2) - 1;      % 格子の番号 → ワールドの座標 (0 から)
    if nodes(k).base ~= k                                % 建物の続きのスライド: 部屋は建物ごとにまとめて作る (下)
        nodes(k).fenced = false; nodes(k).ring = zeros(0, 3); open{k} = strings(0, 1);
        continue
    end
    plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d air", x - half, g + 1, z - half, x + half, g + rows + 4, z + half); %#ok<AGROW>
    if strlength(nodes(k).room) == 0
        bz = z - half + 1;                                           % 板の z (北の端の 1 つ内側)
        bx1 = x - floor(cols / 2); bx2 = bx1 + cols - 1;
        plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d stone_bricks", bx1 - 1, g + 1, bz, bx2 + 1, g + rows + 2, bz); %#ok<AGROW>
        nodes(k).board = [bx1, g + 2, bz, bx2, g + rows + 1, bz];
        nodes(k).npc = [x - 4, g + 1, z - 2];                      % 板の左前 (人の正面を塞がない)。広場の柵は ±6 なので、腕を広げたミッピーが柵に入らないよう 2 つ内側
        % 飾りの絵・QR コード: 板の上。横はスライドの板と同じ (左右の真ん中をそろえる)。壁を上へのばして枠にする
        nodes(k).art = artAt(R(k).art, [bx1, g + rows + 6, bz], [1 0], cols);
        nodes(k).slot = struct(topLeft=[bx1, g + rows + 6, bz], right=[1 0], width=cols);
        if isempty(R(k).trophy) && (strlength(R(k).art) > 0 || ~isempty(R(k).qr))
            plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d stone_bricks", bx1 - 1, g + rows + 3, bz, bx2 + 1, g + rows + 7, bz); %#ok<AGROW>
        end
        nodes(k).plate = struct(topLeft=[bx1 - 1, g + rows + 2, bz], right=[1 0], width=cols + 2);   % 名前の板: 板の枠の上の段
        if ~isempty(R(k).trophy)                                     % エンディングの金の博士の帽子: 板の上に浮かべる
            [cmds, nodes(k).trophy] = trophyAt(R(k).trophy, x, g + rows + 4, bz + 2);
            plaza = [plaza; cmds]; nodes(k).art = []; nodes(k).slot = [];   %#ok<AGROW> 飾りの絵と同じ場所なので、帽子だけ
        end
        nodes(k).spawn = [x, g + 1, z + 3];
        nodes(k).look = [x, g + 2 + floor(rows / 2), bz];
    else
        % 入口: 広場の真ん中に入口の NPC、建物の側に門柱 2 本。人は建物と反対の側から NPC を向いて立つ
        if isempty(nodes(k).door), v = [0 -1]; else, v = nodes(k).door.toward - c; end
        if abs(v(1)) >= abs(v(2)), v = [sign(v(1)) 0]; else, v = [0 sign(v(2))]; end
        p1 = [x z] + v * (half - 1) + fliplr(v) * 2; p2 = [x z] + v * (half - 1) - fliplr(v) * 2;
        plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d stone_bricks", p1(1), g + 1, p1(2), p1(1), g + 4, p1(2)); %#ok<AGROW>
        plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d stone_bricks", p2(1), g + 1, p2(2), p2(1), g + 4, p2(2)); %#ok<AGROW>
        plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d sea_lantern", min(p1(1), p2(1)), g + 5, min(p1(2), p2(2)), max(p1(1), p2(1)), g + 5, max(p1(2), p2(2))); %#ok<AGROW>
        nodes(k).door = struct(npc=[x + v(1), g + 1, z + v(2)], spawn=[x - 3 * v(1), g + 1, z - 3 * v(2)], look=[x + v(1), g + 2, z + v(2)]);
        rt = [-v(2), v(1)]; gc = [x z] + v * (half - 1);             % 飾りの絵: 門の上 (建物へ向かう人の正面)
        nodes(k).art = artAt(R(k).art, [gc(1) - 4 * rt(1), g + 9, gc(2) - 4 * rt(2)], rt);
        nodes(k).slot = struct(topLeft=[gc(1) - 4 * rt(1), g + 9, gc(2) - 4 * rt(2)], right=rt);
        nodes(k).plate = struct(topLeft=[gc(1) - 2 * rt(1), g + 5, gc(2) - 2 * rt(2)], right=rt, width=5);   % 名前の板: 門の上の横木
    end
    nodes(k).fenced = k ~= 1 && target(k);
    [rx, rz] = find(max(abs(I - c(1)), abs(J - c(2))) == half);
    nodes(k).ring = [rx - 1, repmat(g + 1, numel(rx), 1), rz - 1];
    if nodes(k).fenced
        % 光の柱: 広場の真ん中の床の下にビーコン。床を色ガラスにすると光り、石に戻すと消える (crs/beam_k)
        nodes(k).beam = [x, g, z];
        plaza = [plaza; sprintf("fill %d %d %d %d %d %d iron_block", x - 1, g - 2, z - 1, x + 1, g - 2, z + 1); ...
            sprintf("setblock %d %d %d beacon", x, g - 1, z); sprintf("setblock %d %d %d polished_andesite", x, g, z)]; %#ok<AGROW>
        plaza = [plaza; compose("setblock %d %d %d oak_fence", nodes(k).ring)]; %#ok<AGROW>
        open{k} = compose("setblock %d %d %d air", nodes(k).ring);
    else
        open{k} = strings(0, 1);
    end
end
% --- 建物の中: 同じ名前の部屋のスライドは 1 つの部屋 (広間) の北の壁に並べ、部屋は東へ並べて入口でつなぐ (歩いて移る) ---
placed = zeros(0, 5);                                   % [x1 z1 x2 z2 段] 作った部屋の並び
for b = find([nodes.base] == 1:n & strlength([nodes.room]) > 0)
    ks = find([nodes.base] == b);
    names = unique([nodes(ks).room], "stable");
    m = arrayfun(@(r) nnz([nodes(ks).room] == r), names);
    Ws = m * (cols + 4) + 2;                            % 部屋ごとの内側の幅 (西の壁とミッピーの間に 1 ブロック)
    tro = arrayfun(@(nm) any(arrayfun(@(q) ~isempty(R(q).trophy), ks([nodes(ks).room] == nm))), names);
    Ws = Ws + 12 * tro;                                 % 金の博士の帽子 (@trophy) を置く部屋は、東へ 12 広げる (帽子は部屋に入るまで見えない)
    Wt = sum(Ws + 1) + 1;                               % 並び全体の外側の幅 (壁は隣と共有)
    x = nodes(b).c(1) - 1; z = nodes(b).c(2) - 1;
    x0 = min(max(x - floor(Wt / 2), 1), nx - 2 - Wt); z0 = min(max(z - floor((Dr + 2) / 2), 1), nz - 3 - Dr);
    if x0 < 1, error("crs:map", "建物「%s」の部屋の並び (幅 %d) が地図に入りません", nodes(b).name, Wt); end
    j = 0;                                              % 段: ほかの建物の並びと重なるなら下へ
    while any(placed(:, 5) == j & placed(:, 1) <= x0 + Wt + 1 & placed(:, 3) >= x0 - 1 & placed(:, 2) <= z0 + Dr + 2 & placed(:, 4) >= z0 - 1)
        j = j + 1;
    end
    placed(end+1, :) = [x0, z0, x0 + Wt, z0 + Dr + 1, j]; %#ok<AGROW>
    y0 = roomY - step * j; yMin = min(yMin, y0);
    if y0 < -60, error("crs:map", "建物の部屋を置く深さが足りません (y %d)。建物を減らすか、地図を小さくしてください", y0); end
    xa = x0; doors = strings(0, 1);
    th = [R(ks).theme]; th = th(strlength(th) > 0);       % 部屋の雰囲気 (@theme): 建物のどれかのスライドに書いたもの
    if isempty(th), th = crs.themes("stone"); else, th = crs.themes(th(1)); end
    for r = 1:numel(names)
        W = Ws(r);
        plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d %s hollow", xa, y0, z0, xa + W + 1, y0 + Hr + 1, z0 + Dr + 1, th.wall); %#ok<AGROW>
        plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d %s", xa + 1, y0, z0 + 1, xa + W, y0, z0 + Dr, th.floor); %#ok<AGROW>
        plaza(end+1, 1) = sprintf("fill %d %d %d %d %d %d %s", xa + 2, y0 + Hr + 1, z0 + 2, xa + W - 1, y0 + Hr + 1, z0 + 2, th.light); %#ok<AGROW>
        kr = ks([nodes(ks).room] == names(r));
        for i = 1:numel(kr)
            bx1 = xa + 4 + (i - 1) * (cols + 4); k = kr(i);
            nodes(k).board = [bx1, y0 + 2, z0, bx1 + cols - 1, y0 + rows + 1, z0];
            nodes(k).npc = [bx1 - 2, y0 + 1, z0 + 3];          % 板の左前。西の壁から 2 つ内側 (腕を広げたミッピーが壁に入らない)
            nodes(k).spawn = [bx1 + floor(cols / 2), y0 + 1, z0 + Dr - 1];
            nodes(k).look = [bx1 + floor(cols / 2), y0 + 2 + floor(rows / 2), z0];
            if k ~= b                                   % 飾りの絵: 南の壁 (この板の向かい。建物の最初のスライドの絵は門の上)
                nodes(k).art = artAt(R(k).art, [bx1 + floor(cols / 2) + 4, y0 + 6, z0 + Dr + 1], [-1 0]);
            end
            nodes(k).slot = struct(topLeft=[bx1 + floor(cols / 2) + 4, y0 + 6, z0 + Dr + 1], right=[-1 0]);   % QR コードは建物の最初のスライドも部屋の南の壁
            if ~isempty(R(k).trophy)                    % 金の博士の帽子: 部屋の東の端に浮かべる (ロゴは南の面。板の前に立つ人の右)
                [cmds, nodes(k).trophy] = trophyAt(R(k).trophy, xa + W - 5, y0 + max(1, min(3, Hr - 5)), z0 + 5);
                plaza = [plaza; cmds]; %#ok<AGROW>
            end
        end
        if r < numel(names)                             % 次の部屋への入口 (東の壁の南寄り、幅 2・高さ 3)
            doors(end+1, 1) = sprintf("fill %d %d %d %d %d %d air", xa + W + 1, y0 + 1, z0 + Dr - 2, xa + W + 1, y0 + 3, z0 + Dr - 1); %#ok<AGROW>
        end
        xa = xa + W + 1;
    end
    plaza = [plaza; doors]; %#ok<AGROW>
end
% --- 地形 ---
blk = ["grass_block", "gray_concrete", "grass_path", "stone", "water", "smooth_stone"];   % 統合版の名前 (dirt_path は Java 版の名前で、統合版 1.26.30 には無い)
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
for k = find(~arrayfun(@(nd) isempty(nd.trophy), nodes) & strlength([nodes.room]) == 0), top = max(top, nodes(k).g + rows + 10); end   % 外の金の帽子の上まで
% 地図の端: 見えない壁 (barrier)
T = [T; boxes(-1, lo, -1, -1, top + 4, nz, "barrier"); boxes(nx, lo, -1, nx, top + 4, nz, "barrier"); ...
    boxes(0, lo, -1, nx - 1, top + 4, -1, "barrier"); boxes(0, lo, nz, nx - 1, top + 4, nz, "barrier")];
% ticking area: z の帯に分けて 1 つ 100 チャンクまで
cx = floor(nx / 16) - floor(-1 / 16) + 1; per = max(1, floor(100 / cx));   % x のチャンクの数 (-1〜nx)
areas = zeros(0, 6);
for z0 = -16:per * 16:nz                                % チャンクの境目にそろえる
    areas(end+1, :) = [-1, min(lo, yMin), max(z0, -1), nx, top + 4, min(nz, z0 + per * 16 - 1)]; %#ok<AGROW>
end
if size(areas, 1) > 9, error("crs:map", "地図が広すぎます (ticking area が %d 個。10 個まで)", size(areas, 1)); end
G = struct(nodes=nodes, terrain=T, plaza=plaza, open={open}, areas=areas, top=top, ground=ground, surf=surf);
end

function [c, t] = trophyAt(tr, x, yb, zc)
% エンディングの金の博士の帽子 (@trophy): 帽子の胴 (5×5、高さ 3) の上に 9×9 の板、てっぺんにボタン、房 (黄色の羊毛) は東へ垂らす。
% 胴の南の面 (5×3) にロゴの絵 (exportWorld がタイルにして置く)。yb = 胴の下の y、zc = 帽子の真ん中の z
c = [sprintf("fill %d %d %d %d %d %d air", x - 5, yb, zc - 4, x + 5, yb + 5, zc + 4)
    sprintf("fill %d %d %d %d %d %d gold_block", x - 2, yb, zc - 2, x + 2, yb + 2, zc + 2)
    sprintf("fill %d %d %d %d %d %d gold_block", x - 4, yb + 3, zc - 4, x + 4, yb + 3, zc + 4)
    sprintf("setblock %d %d %d glowstone", x, yb + 4, zc)
    sprintf("fill %d %d %d %d %d %d yellow_wool", x + 1, yb + 4, zc, x + 5, yb + 4, zc)
    sprintf("fill %d %d %d %d %d %d yellow_wool", x + 5, yb + 1, zc, x + 5, yb + 3, zc)
    sprintf("setblock %d %d %d gold_block", x + 5, yb, zc)];
t = struct(logo=tr.logo, topLeft=[x - 2, yb + 2, zc + 2], right=[1 0], w=5, h=3);
end

function a = artAt(name, topLeft, right, width)
% 飾りの絵 (横 width (既定 9)・縦 4 ブロック) の置き場所: 左上のブロック [x y z] と、見る人の右の向き [dx dz]
if nargin < 4, width = 9; end
a = [];
if strlength(name) > 0, a = struct(name=name, topLeft=topLeft, right=right, width=width); end
end

function tf = isInner(a)
% @at に room= だけ (場所の指定が無い) = 前の建物の続きの部屋
tf = isstruct(a) && strlength(getf(a, "room", "")) > 0 && strlength(getf(a, "place", "")) == 0 && isnan(getf(a, "lat", NaN)) && isnan(getf(a, "x", NaN));
end

function v = getf(s, name, def)
if isstruct(s) && isfield(s, name), v = s.(name); else, v = def; end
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
