function M = genMap(opts)
% GENMAP  架空のキャンパスの地図を作る (Mapping Toolbox もインターネットも要らない)
%
%   M = crs.geo.genMap()                                   % 200×200 ブロック、1 ブロック = 2 m、種 1
%   M = crs.geo.genMap(Size=[480 160], Scale=2, Seed=7)    % 同じ種なら毎回同じ地図
%
%   碁盤の目の道 (車道と歩道) で区切った区画に、建物・池・広場を置き、地面はゆるい丘にする。
%   名前 (@at place= に書く): 正門 (南の端の門)・中央広場・図書館 (広場にいちばん近い建物)・池・
%   1号館・2号館… (図書館のほかの建物。北から南、西から東の順)。
%   M の形は crs.geo.makeMap と同じ (crs.geo.buildMap にそのまま渡せる)。緯度・経度は無い (proj は空)。

arguments
    opts.Size (1, 2) double = [200 200]        % [東西 南北] のブロックの数
    opts.Scale (1, 1) double = 2               % 1 ブロックの m
    opts.Seed (1, 1) double = 1                % 乱数の種
    opts.BaseY (1, 1) double = 64              % いちばん低い地面の y
end
nx = round(opts.Size(1)); nz = round(opts.Size(2)); s = opts.Scale;
rs = RandStream("mt19937ar", Seed=opts.Seed);
[I, J] = ndgrid(1:nx, 1:nz);

% --- 地面: 粗い格子の乱数をなめらかにつないだ丘 (高さの差は 4 m ほど) ---
step = max(8, round(60 / s));
cx = 1:step:nx + step; cz = 1:step:nz + step;
H = rand(rs, numel(cx), numel(cz));
h = interpn(cx', cz, H, I, J, "spline");
h = (h - min(h(:))) / max(eps, max(h(:)) - min(h(:))) * 4;
ground = opts.BaseY + round(h / s);

% --- 道: 碁盤の目 ---
w = max(3, round(8 / s)); sw = max(1, round(2 / s)); cellN = max(24, round(80 / s));
xr = lines(nx, cellN); zr = lines(nz, cellN);
dRoad = inf(nx, nz);
for x = xr, dRoad = min(dRoad, abs(I - x)); end
for z = zr, dRoad = min(dRoad, abs(J - z)); end
hw = (w - 1) / 2;
surf = ones(nx, nz);
surf(dRoad <= hw + sw) = 3;
surf(dRoad <= hw) = 2;

% --- 区画 ---
ex = [0, xr, nx + 1]; ez = [0, zr, nz + 1];
cells = zeros(0, 4);                                    % [x1 z1 x2 z2] (道と歩道の内側)
pad = ceil(hw + sw) + 1;
for b = 1:numel(ez) - 1
    for a = 1:numel(ex) - 1
        r = [ex(a) + pad, ez(b) + pad, ex(a + 1) - pad, ez(b + 1) - pad];
        r = [max(r(1), 2), max(r(2), 2), min(r(3), nx - 1), min(r(4), nz - 1)];
        if r(3) - r(1) >= 7 && r(4) - r(2) >= 7, cells(end+1, :) = r; end %#ok<AGROW>
    end
end
if isempty(cells), cells = [2 2 nx - 1 nz - 1]; end
mid = [(cells(:, 1) + cells(:, 3)) / 2, (cells(:, 2) + cells(:, 4)) / 2];
[~, iPlaza] = min(hypot(mid(:, 1) - nx / 2, mid(:, 2) - nz / 2));
kind = repmat("building", size(cells, 1), 1);
kind(iPlaza) = "plaza";
rest = setdiff(1:size(cells, 1), iPlaza);
if numel(rest) >= 3
    iPond = rest(randi(rs, numel(rest))); kind(iPond) = "pond";
    rest = setdiff(rest, iPond);
end
for c = rest
    if rand(rs) < 0.12, kind(c) = "garden"; end
end

bid = zeros(nx, nz); bTop = zeros(1, 0);
names = strings(0, 1); kinds = strings(0, 1); px = zeros(0, 1); pz = zeros(0, 1); pb = zeros(0, 1);
m = max(2, round(4 / s));
bc = zeros(0, 2);                                        % 建物の真ん中
for c = 1:size(cells, 1)
    r = cells(c, :); in = I >= r(1) & I <= r(3) & J >= r(2) & J <= r(4);
    switch kind(c)
        case "plaza"
            g = round(median(ground(in))); ground(in) = g; surf(in) = 6;
            names(end+1) = "中央広場"; kinds(end+1) = "area"; %#ok<AGROW>
            px(end+1) = round(mid(c, 1)); pz(end+1) = round(mid(c, 2)); pb(end+1) = 0; %#ok<AGROW>
        case "pond"
            e = ((I - mid(c, 1)) / max(2, (r(3) - r(1)) / 2 - m)) .^ 2 + ((J - mid(c, 2)) / max(2, (r(4) - r(2)) / 2 - m)) .^ 2 <= 1;
            ground(in) = min(ground(in)); surf(e) = 5;
            names(end+1) = "池"; kinds(end+1) = "water"; %#ok<AGROW>
            px(end+1) = round(mid(c, 1)); pz(end+1) = round(mid(c, 2)); pb(end+1) = 0; %#ok<AGROW>
        case "building"
            sub = [r(1) + m, r(2) + m, r(3) - m, r(4) - m];   % 建物を置ける所 (区画の内側)
            if sub(3) - sub(1) >= 2 * cellN / 3 && rand(rs) < 0.5           % 横に 2 つ (間に歩道)
                xm = round((sub(1) + sub(3)) / 2);
                sub = [sub(1), sub(2), xm - m, sub(4); xm + m, sub(2), sub(3), sub(4)];
                surf(abs(I - xm) <= sw - 1 & J >= r(2) & J <= r(4)) = 3;
            end
            for q = 1:size(sub, 1)
                u = sub(q, :); iw = u(3) - u(1) + 1; id = u(4) - u(2) + 1;
                if iw < 5 || id < 5, continue; end
                bw = max(5, round(iw * (0.55 + 0.4 * rand(rs)))); bd = max(5, round(id * (0.55 + 0.4 * rand(rs))));
                x1 = u(1) + randi(rs, [0, iw - bw]); z1 = u(2) + randi(rs, [0, id - bd]);
                bm = I >= x1 & I < x1 + bw & J >= z1 & J < z1 + bd;
                b = numel(bTop) + 1; g = min(ground(bm));
                ground(bm) = g; bid(bm) = b; surf(bm) = 4;
                floors = randi(rs, [2 5]);
                bTop(b) = g + max(2, round(3.5 * floors / s));
                bc(b, :) = [x1 + (bw - 1) / 2, z1 + (bd - 1) / 2];
            end
    end
end
% 建物の名前: 広場にいちばん近いのが図書館、ほかは北から南・西から東の順に 1号館・2号館…
if ~isempty(bTop)
    [~, lib] = min(hypot(bc(:, 1) - mid(iPlaza, 1), bc(:, 2) - mid(iPlaza, 2)));
    [~, ord] = sortrows([round(bc(:, 2) / cellN), bc(:, 1)]);
    k = 0;
    for b = ord'
        if b == lib, nm = "図書館"; else, k = k + 1; nm = sprintf("%d号館", k); end
        names(end+1) = nm; kinds(end+1) = "building"; %#ok<AGROW>
        px(end+1) = round(bc(b, 1)); pz(end+1) = round(bc(b, 2)); pb(end+1) = b; %#ok<AGROW>
    end
end
% 正門: 南の端、真ん中にいちばん近い南北の道の上
if isempty(xr), gx = round(nx / 2); else, [~, i] = min(abs(xr - nx / 2)); gx = xr(i); end
surf(abs(I - gx) <= hw & J >= nz - 6) = 2;
names(end+1) = "正門"; kinds(end+1) = "gate"; px(end+1) = gx; pz(end+1) = nz - 2; pb(end+1) = 0;

M = struct(ground=ground, surf=surf, bid=bid, bTop=bTop, ...
    places=table(names(:), kinds(:), px(:), pz(:), pb(:), VariableNames=["name", "kind", "x", "z", "bid"]), ...
    attribution=sprintf("地図: CraftedSlide が作った架空のキャンパス (種 %d)", opts.Seed), ...
    center=[NaN NaN], scale=s, vscale=s, proj=[], baseY=opts.BaseY, size=[nx nz]);
end

function v = lines(n, cellN)
% 道の真ん中の位置 (端から端まで k 個の同じ大きさの区画に分ける)
k = max(1, round(n / cellN));
v = round((1:k - 1) * n / k);
end
