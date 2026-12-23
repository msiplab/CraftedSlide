function [png, csv] = writeMapImage(M, file)
% WRITEMAPIMAGE  地図を、手で直せる絵 (PNG) と名前の表 (CSV) に書き出す (crs.geo.readMap で読める)
%
%   crs.geo.writeMapImage(M, "campus.png")     % campus.png と campus.csv を書く
%
%   地理データ (crs.geo.makeMap) や生成 (crs.geo.genMap) の地図を下書きにして、ペイントなどで塗り直すときに使う。
%   色は crs.geo.mapPalette。表の列は name,x,z,kind,floors (x・z はブロックの座標、floors は建物の階の数)。
%   高さ (丘・坂) は書き出さない (読み直すと地面は平ら)。

arguments
    M (1, 1) struct
    file (1, 1) string
end
[p, f] = fileparts(file);
if strlength(p) > 0 && ~isfolder(p), mkdir(p); end
png = fullfile(p, f + ".png"); csv = fullfile(p, f + ".csv");
P = uint8(crs.geo.mapPalette());
code = M.surf';                                         % (z, x) = (行, 列)
im = reshape(P(code(:), :), [size(code), 3]);
imwrite(im, png);
pl = M.places;
fl = NaN(height(pl), 1);
vs = M.scale; if isfield(M, "vscale"), vs = M.vscale; end
for i = 1:height(pl)
    b = pl.bid(i);
    if b > 0 && b <= numel(M.bTop)
        fl(i) = max(1, round((M.bTop(b) - min(M.ground(M.bid == b))) * vs / 3.5));
    end
end
T = table(pl.name, pl.x - 1, pl.z - 1, pl.kind, fl, VariableNames=["name", "x", "z", "kind", "floors"]);
writetable(T, csv, Encoding="UTF-8");
end
