function M = readMap(file, opts)
% READMAP  手で塗った地図の絵 (PNG) と名前の表 (CSV) から地図を作る
%
%   M = crs.geo.readMap("campus.png")              % 隣に campus.csv があれば名前と階の数も読む
%   M = crs.geo.readMap("campus.png", Scale=2)
%
%   絵: 1 画素 = 1 ブロック。右が東、下が南。横の画素の数 = 東西のブロックの数、縦 = 南北。
%   色は crs.geo.mapPalette の 6 色 (草・車道・歩道・建物・水・駐車場と広場)。いちばん近い色の種類にする。
%   建物の色でつながった所 (上下左右) を 1 つの建物にする。地面は平ら (BaseY)。
%   表 (絵と同じ名前の .csv、無くてよい): 列は name,x,z と、あれば kind,floors。
%     x・z はブロックの座標 (絵の左上の画素が 0,0。Minecraft の座標と同じ)。
%     建物の中の点なら、その建物の名前になる (floors は階の数、既定 2。1 階 = 3.5 m)。
%     kind は gate・bus_stop など (建物の外の点の種類。既定 point)。
%   名前の無い建物は「建物 1」「建物 2」… (北から南、西から東の順)。
%   M の形は crs.geo.makeMap と同じ。緯度・経度は無い (proj は空)。下書きは crs.geo.writeMapImage で作れる。

arguments
    file (1, 1) string
    opts.Scale (1, 1) double = 2               % 1 ブロックの m (建物の高さとヒントの距離に使う)
    opts.BaseY (1, 1) double = 64              % 地面の y
    opts.Csv (1, 1) string = ""                % 名前の表 (空なら絵と同じ名前の .csv)
end
if ~isfile(file), error("crs:map", "地図の絵がありません: %s", file); end
[im, cmap] = imread(file);
if ~isempty(cmap), im = uint8(round(ind2rgb(im, cmap) * 255)); end
if size(im, 3) == 1, im = repmat(im, 1, 1, 3); end
im = double(im(:, :, 1:3));
if max(im(:)) > 255, im = im / 257; end
nz = size(im, 1); nx = size(im, 2);
if nx < 20 || nz < 20, error("crs:map", "地図の絵が小さすぎます (%d×%d 画素。20×20 以上に)", nx, nz); end
P = crs.geo.mapPalette();
rgb = reshape(im, [], 3);
d = zeros(size(rgb, 1), size(P, 1));
for k = 1:size(P, 1), d(:, k) = sum((rgb - P(k, :)) .^ 2, 2); end
[~, code] = min(d, [], 2);
surf = reshape(code, nz, nx)';                           % (x, z)
s = opts.Scale;
ground = opts.BaseY * ones(nx, nz);

% --- 建物: 建物の色でつながった所 ---
bid = labelRegions(surf == 4);
nb = max(bid(:));
floors = 2 * ones(1, nb);
names = strings(0, 1); kinds = strings(0, 1); px = zeros(0, 1); pz = zeros(0, 1); pb = zeros(0, 1);
named = false(1, nb);
csv = opts.Csv;
if strlength(csv) == 0
    [p, f] = fileparts(file); csv = fullfile(p, f + ".csv");
    if ~isfile(csv), csv = ""; end
end
if strlength(csv) > 0
    T = readtable(csv, TextType="string", Delimiter=",", VariableNamingRule="preserve");
    need = ["name", "x", "z"];
    if ~all(ismember(need, string(T.Properties.VariableNames)))
        error("crs:map", "地図の名前の表 (%s) には name・x・z の列が要ります", csv);
    end
    for i = 1:height(T)
        nm = strtrim(string(T.name(i))); x = round(double(T.x(i))) + 1; z = round(double(T.z(i))) + 1;
        if strlength(nm) == 0 || isnan(x) || isnan(z), continue; end
        if x < 1 || x > nx || z < 1 || z > nz
            warning("crs:map", "地図の名前の表: 「%s」(%d, %d) は絵の外です", nm, x - 1, z - 1); continue
        end
        b = bid(x, z); kd = "point";
        if ismember("kind", string(T.Properties.VariableNames)) && strlength(string(T.kind(i))) > 0 && ~ismissing(T.kind(i)), kd = string(T.kind(i)); end
        if b > 0
            kd = "building"; named(b) = true;
            if ismember("floors", string(T.Properties.VariableNames)) && ~isnan(double(T.floors(i))), floors(b) = max(1, double(T.floors(i))); end
        elseif surf(x, z) == 5 && kd == "point", kd = "water";
        elseif surf(x, z) == 6 && kd == "point", kd = "area";
        end
        names(end+1) = nm; kinds(end+1) = kd; px(end+1) = x; pz(end+1) = z; pb(end+1) = b; %#ok<AGROW>
    end
end
bTop = opts.BaseY + max(2, round(3.5 * floors / s));
% 名前の無い建物
if any(~named)
    c = zeros(nb, 2);
    for b = 1:nb, [bx, bz] = find(bid == b); c(b, :) = [mean(bx), mean(bz)]; end
    [~, ord] = sortrows([round(c(:, 2) / 20), c(:, 1)]);
    k = 0;
    for b = ord'
        k = k + 1;
        if named(b), continue; end
        names(end+1) = sprintf("建物 %d", k); kinds(end+1) = "building"; %#ok<AGROW>
        px(end+1) = round(c(b, 1)); pz(end+1) = round(c(b, 2)); pb(end+1) = b; %#ok<AGROW>
    end
end
[~, f, e] = fileparts(file);
M = struct(ground=ground, surf=surf, bid=bid, bTop=bTop, ...
    places=table(names(:), kinds(:), px(:), pz(:), pb(:), VariableNames=["name", "kind", "x", "z", "bid"]), ...
    attribution="地図: " + f + e, ...
    center=[NaN NaN], scale=s, vscale=s, proj=[], baseY=opts.BaseY, size=[nx nz]);
end

function L = labelRegions(mask)
% つながった所 (上下左右) に 1, 2, … の番号 (Image Processing Toolbox を使わない)
[nx, nz] = size(mask);
L = zeros(nx, nz); n = 0;
stack = zeros(numel(mask), 1);
for s0 = find(mask)'
    if L(s0) > 0, continue; end
    n = n + 1; L(s0) = n; top = 1; stack(1) = s0;
    while top > 0
        p = stack(top); top = top - 1;
        [i, j] = ind2sub([nx nz], p);
        nb = [i - 1 j; i + 1 j; i j - 1; i j + 1];
        nb = nb(nb(:, 1) >= 1 & nb(:, 1) <= nx & nb(:, 2) >= 1 & nb(:, 2) <= nz, :);
        q = sub2ind([nx nz], nb(:, 1), nb(:, 2));
        q = q(mask(q) & L(q) == 0);
        L(q) = n; stack(top + 1:top + numel(q)) = q; top = top + numel(q);
    end
end
end
