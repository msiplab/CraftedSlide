function [P, names] = mapPalette()
% MAPPALETTE  地図の絵 (crs.geo.readMap・crs.geo.writeMapImage) の色: 地面の種類 1〜6 の RGB (0〜255)
%
%   [P, names] = crs.geo.mapPalette()    % P(k, :) が地面の種類 k の色
%
%   1 草 (緑)・2 車道 (濃い灰)・3 歩道 (薄い灰)・4 建物 (赤茶)・5 水 (青)・6 駐車場・広場 (黄土)。
%   絵を読むときは、いちばん近い色の種類にする (少し違う色で塗ってもよい)。

P = [ 96 160  64
      64  64  64
     176 176 176
     190  80  60
      50 110 220
     230 200 110];
names = ["草", "車道", "歩道", "建物", "水", "駐車場・広場"];
end
