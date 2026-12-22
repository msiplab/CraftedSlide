function r = root()
% ROOT  CraftedSlide のフォルダ (+crs・resources のある所)
%
%   r = crs.root()
%
%   MATLAB では +crs の 1 つ上。単独アプリ (tools/buildApp) ではデータの置き場所が違うので
%   slc.deployedRoot で探す (resources/html/player.html のあるフォルダ)。

persistent cache
if isempty(cache)
    cache = slc.deployedRoot(fullfile("resources", "html", "player.html"), string(fileparts(fileparts(mfilename("fullpath")))));
end
r = cache;
end
