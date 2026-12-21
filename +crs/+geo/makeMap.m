function M = makeMap(center, opts)
% MAKEMAP  本物の場所の地図 (標高・道・建物・水) をブロックの格子にする (Mapping Toolbox)
%
%   M = crs.geo.makeMap([37.8676 138.9408])                 % 中心の緯度・経度
%   M = crs.geo.makeMap(center, Size=[200 200], Scale=2)     % 200×200 ブロック、1 ブロック = 2 m
%
%   データ: OpenStreetMap (道・建物・水・名前。api.openstreetmap.org の map) と、国土地理院の標高タイル
%   (DEM5A、無い所は DEM10B)。取ったものは Cache のフォルダに置き、次からはそれを使う。
%   座標: 平面直角座標系 第 VIII 系 (JGD2011、EPSG:6676。新潟県) に projfwd で直し、中心を格子の真ん中に。
%   格子の (i, j) = (x, z): x は東、z は南 (Minecraft と同じ)。
%
%   M のフィールド:
%     ground (nx×nz)  … 地面の一番上のブロックの高さ (y)
%     surf (nx×nz)    … 地面の種類: 1 草・2 車道・3 歩道・4 建物の下・5 水・6 駐車場・広場
%     bid (nx×nz)     … 建物の番号 (0 = 無し)、bTop (1×nb) … 建物の屋上の高さ (y)
%     places          … 名前のある所 (table: name・kind・x・z・bid。x・z はブロック、bid は建物の番号 (建物でなければ 0))。
%                       建物・水・広場などの面と、門・バス停などの点 (kind は gate・bus_stop など)
%     attribution     … 出典 (地図に必ず添える)
%     center・scale・proj・baseY

arguments
    center (1, 2) double
    opts.Size (1, 2) double = [200 200]        % [東西 南北] のブロックの数
    opts.Scale (1, 1) double = 2               % 1 ブロックの m
    opts.VScale (1, 1) double = NaN            % 高さの 1 ブロックの m (既定 = Scale)
    opts.BaseY (1, 1) double = 64              % いちばん低い地面の y
    opts.Cache (1, 1) string = crs.geo.cacheDir()
end
vs = opts.VScale; if isnan(vs), vs = opts.Scale; end
nx = opts.Size(1); nz = opts.Size(2); s = opts.Scale;
proj = projcrs(6676);
[E0, N0] = projfwd(proj, center(1), center(2));
% ブロックの真ん中の平面座標と緯度・経度
[I, J] = ndgrid(1:nx, 1:nz);
E = E0 + (I - (nx + 1) / 2) * s; N = N0 - (J - (nz + 1) / 2) * s;
[lat, lon] = projinv(proj, E, N);
latlim = [min(lat(:)), max(lat(:))] + [-1 1] * 2e-4; lonlim = [min(lon(:)), max(lon(:))] + [-1 1] * 2e-4;
if ~isfolder(opts.Cache), mkdir(opts.Cache); end

% --- 標高 ---
h = demAt(lat, lon, opts.Cache, "dem5a_png", 15);
miss = isnan(h);
if any(miss(:)), h2 = demAt(lat, lon, opts.Cache, "dem10b_png", 14); h(miss) = h2(miss); end
if all(isnan(h(:))), h(:) = 0; end
h(isnan(h)) = min(h(:), [], "omitnan");
ground = opts.BaseY + round((h - min(h(:))) / vs);

% --- OpenStreetMap ---
osm = fullfile(opts.Cache, sprintf("osm_%.5f_%.5f_%.5f_%.5f.osm", latlim(1), lonlim(1), latlim(2), lonlim(2)));
if ~isfile(osm)
    url = sprintf("https://api.openstreetmap.org/api/0.6/map?bbox=%.6f,%.6f,%.6f,%.6f", lonlim(1), latlim(1), lonlim(2), latlim(2));
    websave(osm, url, weboptions(Timeout=120, UserAgent="CraftedSlide (MATLAB)", HeaderFields=["Accept", "application/xml"]));
end
toXZ = @(la, lo) xzOf(proj, la, lo, E0, N0, nx, nz, s);
surf = ones(nx, nz);
bid = zeros(nx, nz); bTop = zeros(1, 0);
names = strings(0, 1); kinds = strings(0, 1); px = zeros(0, 1); pz = zeros(0, 1); pb = zeros(0, 1);

P = readgeotable(osm, Layer="multipolygons");
T = geotable2table(P, ["Lat", "Lon"]);
for i = 1:height(T)
    la = T.Lat{i}; lo = T.Lon{i};
    if isempty(la), continue; end
    [x, z] = toXZ(la, lo);
    if all(x < 1 | x > nx | z < 1 | z > nz), continue; end
    in = polyMask(x, z, nx, nz);
    if ~any(in(:)), continue; end
    kind = "";
    if strlength(T.building(i)) > 0
        kind = "building";
        b = numel(bTop) + 1;
        hm = heightOf(T.other_tags(i));
        g = min(ground(in));
        ground(in) = g;
        bid(in & bid == 0) = b; surf(in) = 4;
        bTop(b) = g + max(2, round(hm / vs));
    elseif T.natural(i) == "water" || any(T.landuse(i) == ["reservoir", "basin"])
        kind = "water"; surf(in & surf ~= 4) = 5;
    elseif T.amenity(i) == "parking" || any(T.landuse(i) == ["retail", "commercial"]) || any(T.leisure(i) == ["pitch", "track"])
        kind = "area"; surf(in & surf == 1) = 6;
    end
    if strlength(T.name(i)) > 0 && kind ~= ""
        names(end+1) = T.name(i); kinds(end+1) = kind; %#ok<AGROW>
        [cx, cz] = find(in); px(end+1) = round(mean(cx)); pz(end+1) = round(mean(cz)); %#ok<AGROW>
        pb(end+1) = (kind == "building") * numel(bTop); %#ok<AGROW>
    end
end
% 名前のある点 (門・バス停など)
try
    PT = geotable2table(readgeotable(osm, Layer="points"), ["Lat", "Lon"]);
catch
    PT = table();
end
for i = 1:height(PT)
    if strlength(PT.name(i)) == 0, continue; end
    [x, z] = toXZ(PT.Lat(i), PT.Lon(i)); x = round(x); z = round(z);
    if x < 1 || x > nx || z < 1 || z > nz, continue; end
    kind = "point";
    if strlength(PT.barrier(i)) > 0, kind = PT.barrier(i); elseif strlength(PT.highway(i)) > 0, kind = PT.highway(i); end
    names(end+1) = PT.name(i); kinds(end+1) = kind; px(end+1) = x; pz(end+1) = z; pb(end+1) = 0; %#ok<AGROW>
end
L = readgeotable(osm, Layer="lines");
LT = geotable2table(L, ["Lat", "Lon"]);
for i = 1:height(LT)
    hw = LT.highway(i); ww = LT.waterway(i);
    if strlength(hw) == 0 && strlength(ww) == 0, continue; end
    if strlength(ww) > 0, w = 3; code = 5;
    elseif any(hw == ["primary", "trunk", "secondary", "tertiary"]), w = 8; code = 2;
    elseif any(hw == ["residential", "service", "unclassified", "living_street"]), w = 5; code = 2;
    elseif any(hw == ["footway", "path", "cycleway", "steps", "track", "pedestrian"]), w = 2; code = 3;
    else, continue
    end
    [x, z] = toXZ(LT.Lat{i}, LT.Lon{i});
    m = lineMask(x, z, nx, nz, max(0.5, w / 2 / s));
    surf(m & surf ~= 4) = code;
end
M = struct(ground=ground, surf=surf, bid=bid, bTop=bTop, ...
    places=table(names(:), kinds(:), px(:), pz(:), pb(:), VariableNames=["name", "kind", "x", "z", "bid"]), ...
    attribution=["地図データ © OpenStreetMap contributors (ODbL)", "標高: 国土地理院 標高タイル (DEM5A・DEM10B)"], ...
    center=center, scale=s, vscale=vs, proj=proj, baseY=opts.BaseY, size=[nx nz]);
end

function [x, z] = xzOf(proj, la, lo, E0, N0, nx, nz, s)
ok = ~isnan(la) & ~isnan(lo);
x = NaN(size(la)); z = x;
[e, n] = projfwd(proj, la(ok), lo(ok));
x(ok) = (e - E0) / s + (nx + 1) / 2; z(ok) = -(n - N0) / s + (nz + 1) / 2;
end

function in = polyMask(x, z, nx, nz)
% 多角形 (NaN で区切った輪の集まり、穴あり) の中のブロック
[I, J] = ndgrid(1:nx, 1:nz);
lo = max(1, floor(min(x)) - 1); hi = min(nx, ceil(max(x)) + 1);
lz = max(1, floor(min(z)) - 1); hz = min(nz, ceil(max(z)) + 1);
in = false(nx, nz);
if lo > hi || lz > hz, return; end
sub = inpolygon(I(lo:hi, lz:hz), J(lo:hi, lz:hz), x, z);
in(lo:hi, lz:hz) = sub;
end

function m = lineMask(x, z, nx, nz, r)
% 折れ線から r ブロック以内のブロック
m = false(nx, nz);
[oi, oj] = ndgrid(-ceil(r):ceil(r));
keep = oi .^ 2 + oj .^ 2 <= r ^ 2 + 0.25; oi = oi(keep); oj = oj(keep);
for k = 1:numel(x) - 1
    if any(isnan([x(k) x(k+1)])), continue; end
    L = hypot(x(k+1) - x(k), z(k+1) - z(k));
    t = linspace(0, 1, max(2, ceil(L * 3)));
    cx = round(x(k) + t * (x(k+1) - x(k))); cz = round(z(k) + t * (z(k+1) - z(k)));
    for q = 1:numel(oi)
        a = cx + oi(q); b = cz + oj(q);
        ok = a >= 1 & a <= nx & b >= 1 & b <= nz;
        m(sub2ind([nx nz], a(ok), b(ok))) = true;
    end
end
end

function hm = heightOf(tags)
% 建物の高さ (m): height、無ければ building:levels × 3.5、無ければ 7
hm = 7;
t = regexp(tags, '"height"=>"([\d.]+)', "tokens", "once");
if ~isempty(t), hm = str2double(t(1)); return; end
t = regexp(tags, '"building:levels"=>"([\d.]+)', "tokens", "once");
if ~isempty(t), hm = 3.5 * str2double(t(1)); end
end

function h = demAt(lat, lon, cache, kind, z)
% 地理院の標高タイル (PNG) の値を、緯度・経度の点で (最近傍)。無い所は NaN
n = 2 ^ z;
gx = (lon + 180) / 360 * n * 256;
gy = (1 - asinh(tand(lat)) / pi) / 2 * n * 256;
tx = floor(gx / 256); ty = floor(gy / 256);
h = NaN(size(lat));
for t = unique([tx(:) ty(:)], "rows")'
    f = fullfile(cache, sprintf("%s_%d_%d_%d.png", kind, z, t(1), t(2)));
    if ~isfile(f) && ~isfile(f + ".none")
        try
            websave(f, sprintf("https://cyberjapandata.gsi.go.jp/xyz/%s/%d/%d/%d.png", kind, z, t(1), t(2)), weboptions(Timeout=60));
        catch
            fclose(fopen(f + ".none", "w"));          % 海などでタイルが無い
        end
    end
    if ~isfile(f), continue; end
    im = double(imread(f));
    v = im(:, :, 1) * 65536 + im(:, :, 2) * 256 + im(:, :, 3);
    d = v * 0.01; d(v >= 2 ^ 23) = (v(v >= 2 ^ 23) - 2 ^ 24) * 0.01; d(v == 2 ^ 23) = NaN;
    sel = tx == t(1) & ty == t(2);
    c = min(256, floor(gx(sel) - t(1) * 256) + 1); r = min(256, floor(gy(sel) - t(2) * 256) + 1);
    h(sel) = d(sub2ind([256 256], r, c));
end
end
