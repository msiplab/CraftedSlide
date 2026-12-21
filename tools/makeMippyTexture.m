function png = makeMippyTexture(opts)
% MAKEMIPPYTEXTURE  AnimatedSlide のミッピーの部品を重ねて、Minecraft の姿の絵 (resources/mippy/mippy.png) を作る
%
%   png = makeMippyTexture                          % ../AnimatedSlide/characters/msip の「happy」の顔
%   makeMippyTexture(Expression="neutral")
%
%   絵は 256×256 の RGBA (まわりは透明)。ミッピーを縦いっぱいに置き、左右は真ん中に寄せる。
%   CraftedSlide は書き出しのときこの絵だけを使う (AnimatedSlide が無くても書き出せる)。

arguments
    opts.CharDir (1, 1) string = fullfile(crs.root(), "..", "AnimatedSlide", "characters", "msip")
    opts.Expression (1, 1) string = "happy"
    opts.Out (1, 1) string = fullfile(crs.root(), "resources", "mippy", "mippy.png")
    opts.Size (1, 1) double = 256
end
C = jsondecode(fileread(fullfile(opts.CharDir, "character.json")));
ex = C.expressions.(opts.Expression);
pick = struct(body="", mark="f00", armL="down", head="", brows=ex.brows, eyes=ex.eyes, nose="", mouth=ex.mouth, armR="down", extra=ex.extra);
rgb = zeros(C.canvas(2), C.canvas(1), 3); a = zeros(C.canvas(2), C.canvas(1));
for layer = string(C.layers)'
    p = C.parts.(layer);
    if isstruct(p)
        v = pick.(layer);
        if strlength(v) == 0 || v == "none" || ~isfield(p, v), continue; end
        p = p.(v);
    end
    [im, ~, al] = imread(fullfile(opts.CharDir, p));
    im = im2double(im); al = im2double(al);
    rgb = im .* al + rgb .* (1 - al); a = al + a .* (1 - al);      % 重ねる (上の部品が前)
end
[r, c] = find(a > 0.02);
rgb = rgb(min(r):max(r), min(c):max(c), :); a = a(min(r):max(r), min(c):max(c));
n = opts.Size; h = n; w = round(size(a, 2) * n / size(a, 1));
rgb = imresize(rgb, [h w], "lanczos3"); a = min(max(imresize(a, [h w], "lanczos3"), 0), 1);
x0 = floor((n - w) / 2);
out = zeros(n, n, 3); al = zeros(n, n);
out(:, x0 + (1:w), :) = min(max(rgb, 0), 1); al(:, x0 + (1:w)) = a;
d = fileparts(opts.Out); if ~isfolder(d), mkdir(d); end
imwrite(out, opts.Out, Alpha=al);
png = opts.Out;
fprintf("ミッピーの絵: %s (%d×%d、ミッピーは横 %d)\n", png, n, n, w);
end
