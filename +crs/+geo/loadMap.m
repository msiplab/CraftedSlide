function M = loadMap(cfg)
% LOADMAP  設定の作り方 (cfg.mapSource) で地図を作る。どの作り方でも M の形は同じ (crs.geo.buildMap に渡す)
%
%   M = crs.geo.loadMap(cfg)
%
%   cfg.mapSource:
%     "geo"       … 地理データ: cfg.mapCenter のまわりの OpenStreetMap と国土地理院の標高 (crs.geo.makeMap。
%                   Mapping Toolbox とインターネットが要る。取ったデータは cfg.mapCache に置く)
%     "generated" … 生成: 架空のキャンパス (crs.geo.genMap。cfg.mapSeed が同じなら同じ地図)
%     "file"      … 手で決める: cfg.mapFile の絵 (PNG) と隣の名前の表 (CSV) (crs.geo.readMap。大きさは絵の画素の数)
%   大きさ cfg.mapSize は地理データと生成、1 ブロックの長さ cfg.mapScale は 3 つとも。

cfg = crs.normConfig(cfg);
sz = [1 1] .* cfg.mapSize(:)';
switch cfg.mapSource
    case "geo"
        M = crs.geo.makeMap(cfg.mapCenter, Size=sz, Scale=cfg.mapScale, Cache=cfg.mapCache);
    case "generated"
        M = crs.geo.genMap(Size=sz, Scale=cfg.mapScale, Seed=cfg.mapSeed);
    case "file"
        if strlength(cfg.mapFile) == 0, error("crs:map", "地図の絵 (cfg.mapFile) を選んでください"); end
        M = crs.geo.readMap(cfg.mapFile, Scale=cfg.mapScale);
    otherwise
        error("crs:map", "地図の作り方 (cfg.mapSource) は geo・generated・file のどれかです: %s", cfg.mapSource);
end
end
