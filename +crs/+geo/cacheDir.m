function d = cacheDir()
% CACHEDIR  地図のデータ (OpenStreetMap・標高タイル) を取っておく所
%
%   d = crs.geo.cacheDir()    % Linux・Mac: ~/.cache/craftedslide/geo、Windows: %LOCALAPPDATA%\craftedslide\geo

if ispc
    base = string(getenv("LOCALAPPDATA"));
    if strlength(base) == 0, base = string(getenv("USERPROFILE")); end
    d = fullfile(base, "craftedslide", "geo");
else
    d = fullfile(string(getenv("HOME")), ".cache", "craftedslide", "geo");
end
end
