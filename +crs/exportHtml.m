function file = exportHtml(world, file, opts)
% EXPORTHTML  書き出したワールドを、Minecraft なしでブラウザで遊べる 1 つの HTML にする (ブラウザ版)
%
%   file = crs.exportHtml(world)                  % ワールドの隣に <ワールドの名前>.html
%   file = crs.exportHtml(world, "x.html", Lang="en")
%
%   world: crs.exportWorld が書き出したフォルダ (info.worldDir) か .mcworld、または読み込んだ crs.World
%   (crs.preview の P.world。もう一度読まずに済む)。
%   crs.World でワールドを動かし (建てる tick まで)、できたブロック・NPC・会話・声・関数を HTML に入れる。
%   HTML はブラウザの WebGL2 で 3D の中を歩く (W・A・S・D、マウス、タッチ)。人に話しかけると会話が開き、
%   ボタンの命令 (dialogue・playsound・title・tellraw・tp・setblock・fill・function) を HTML の中で動かす。
%   外のファイルやネットは使わない (1 ファイルで配れる)。
%
%   Lang: 画面の言葉 ("ja" / "en")。Tile: ブロックの絵の画素 (既定 64)。Quality: 絵の JPEG の質。

arguments
    world (1, 1)
    file (1, 1) string = ""
    opts.Lang (1, 1) string {mustBeMember(opts.Lang, ["ja", "en"])} = "ja"
    opts.Tile (1, 1) double {mustBeInteger, mustBePositive} = 64
    opts.Quality (1, 1) double = 85
    opts.Ticks (1, 1) double = 200
end
if isa(world, "crs.World"), W = world; else, W = crs.World(string(world), Ticks=opts.Ticks); end
if strlength(file) == 0
    p = W.Dir; if ~isa(world, "crs.World"), p = string(world); end
    p = fileparts(strip(p, "right", filesep));                % フォルダならその親、.mcworld なら同じ所
    file = fullfile(p, W.Name + ".html");
end
tmp = tempname; mkdir(tmp); c = onCleanup(@() rmdir(tmp, "s"));

% ブロックの種類: 0 見えない、1 箱、2 透ける箱 (水・ガラス)、3 柵、4 見えないが通れない (barrier)
pal = W.Palette; nP = numel(pal);
kind = ones(1, nP);
kind(~arrayfun(@(b) W.visible(b), pal)) = 0;
kind(pal == "barrier") = 4;
kind(contains(pal, ["water", "glass"])) = 2;
kind(contains(pal, "fence")) = 3;
used = unique(W.Grid(:))';
% 絵を並べた紙 (1 枚 28×28 枠。枠の周りに 4 画素の縁を付けて、縮めたときに隣が混ざらないように)
T = opts.Tile; B = 4; C = T + 2 * B; per = 28;
tiles = find(kind > 0 & ismember(1:nP, used));
tileOf = -ones(1, nP);
front = -ones(1, nP); backOf = -ones(1, nP);             % 絵が表の面だけのブロック: 表の面 (dirs の 0 起点の番号) と、ほかの面の枠
pages = {};
slot = 1;                                                % 枠 0 は白 (NPC の箱の色)
backs = {}; backSlot = [];
for b = tiles
    tileOf(b) = putTile(W.texture(pal(b), T));
    [f, bk] = W.faceInfo(pal(b), T);
    if f > 0
        j = find(cellfun(@(x) isequal(x, bk), backs), 1);
        if isempty(j), backs{end+1} = bk; backSlot(end+1) = putTile(bk); j = numel(backs); end %#ok<AGROW>
        front(b) = f - 1; backOf(b) = backSlot(j);
    end
end
pages{1}(1:C, 1:C, :) = 255;

    function sl = putTile(im)
        pg_ = floor(slot / per^2) + 1;
        if numel(pages) < pg_, pages{pg_} = zeros(per * C, per * C, 3, "uint8"); end
        if size(im, 3) == 1, im = repmat(im, 1, 1, 3); end
        im = padarray(im, [B B], "replicate");
        s_ = mod(slot, per^2); r_ = floor(s_ / per); q_ = mod(s_, per);   % (入れ子の関数なので、親と名前が重ならないように)
        pages{pg_}(r_ * C + (1:C), q_ * C + (1:C), :) = im;
        sl = slot; slot = slot + 1;
    end
pageData = cell(1, numel(pages));
for i = 1:numel(pages)
    f = fullfile(tmp, sprintf("p%d.jpg", i));
    imwrite(pages{i}, f, Quality=opts.Quality);
    pageData{i} = "data:image/jpeg;base64," + b64(f);
end

% ブロック (x が一番速く、次に y、z。0 = 空気。gzip)
f = fullfile(tmp, "grid.bin");
fid = fopen(f, "w", "ieee-le"); fwrite(fid, uint16(W.Grid) - 1, "uint16"); fclose(fid);
gz = string(gzip(f, tmp));

% NPC・会話・関数・声
npcs = struct("pos", {}, "tags", {}, "scene", {}, "type", {});
for i = 1:numel(W.Npcs)
    n = W.Npcs(i);
    npcs(end+1) = struct(pos=n.pos, tags={cellstr(n.tags)}, scene=n.scene, type=n.type); %#ok<AGROW>
end
scenes = struct();
for s = W.Scenes
    btn = struct("name", {}, "cmds", {});
    for k = 1:numel(s.buttons), btn(end+1) = struct(name=s.buttons(k).name, cmds={cellstr(s.buttons(k).cmds)}); end %#ok<AGROW>
    scenes.(matlab.lang.makeValidName(s.tag)) = struct(tag=s.tag, npc=s.npc, text=s.text, open={cellstr(s.open)}, buttons=btn);
end
fns = struct();
for fn = W.Functions
    if fn.broken || startsWith(fn.name, ["crs/t", "crs/build", "crs/init", "crs/tick"]) && ~startsWith(fn.name, "crs/open"), continue; end
    fns.(matlab.lang.makeValidName(fn.name)) = struct(name=fn.name, lines={cellstr(fn.lines)});
end
sounds = struct();
for s = W.Sounds
    if ~s.exists, continue; end
    [~, ~, ext] = fileparts(s.file);
    mime = "audio/ogg"; if ext == ".mp3", mime = "audio/mpeg"; elseif ext == ".wav", mime = "audio/wav"; end
    sounds.(matlab.lang.makeValidName(s.id)) = struct(id=s.id, src="data:" + mime + ";base64," + b64(s.file));
end
skins = struct();
for ty = keys(W.NpcSkins)'
    sk = W.NpcSkins{ty};                                 % 絵と、形の四角 (crs.entityQuads。南を向いて立つ向き)
    f = fullfile(tmp, "skin.png");
    imwrite(sk.img, f, Alpha=sk.alpha);
    q = arrayfun(@(x) struct(p=reshape(x.P', 1, []), uv=x.uv, bone=x.bone), sk.quads);
    skins.(matlab.lang.makeValidName(ty)) = struct(type=ty, src="data:image/png;base64," + b64(f), quads={num2cell(q)});
end
look = W.Player.look; if any(isnan(look)), look = W.Player.pos + [0 1.62 -1]; end
D = struct(title=W.Name, lang=opts.Lang, origin=W.Origin, size=size(W.Grid, 1:3), kind=kind, tile=tileOf, front=front, back=backOf, names={cellstr(pal)}, ...
    atlas=struct(cell=C, border=B, per=per, size=per * C, pages={pageData}), ...
    grid="data:application/gzip;base64," + b64(gz), ...
    player=struct(pos=W.Player.pos, look=look), npcs=npcs, scenes=scenes, functions=fns, sounds=sounds, skins=skins, ...
    shade=crs.Render.Shade, dirs=crs.Render.Dirs, right=crs.Render.Right, up=crs.Render.Up, version=crs.version);
js = jsonencode(D);
js = replace(js, "</", "<\/");
tpl = fileread(fullfile(crs.root, "resources", "html", "player.html"));
tpl = replace(tpl, "{{TITLE}}", esc(W.Name));
tpl = replace(tpl, "{{LANG}}", opts.Lang);
tpl = replace(tpl, "{{DATA}}", js);
fid = fopen(file, "w", "n", "UTF-8"); fwrite(fid, tpl, "char"); fclose(fid);
end

function s = b64(f)
fid = fopen(f, "r"); u = fread(fid, Inf, "*uint8"); fclose(fid);
s = string(matlab.net.base64encode(u));
end

function s = esc(s)
s = replace(replace(replace(string(s), "&", "&amp;"), "<", "&lt;"), ">", "&gt;");
end
