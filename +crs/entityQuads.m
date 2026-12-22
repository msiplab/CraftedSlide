function Q = entityQuads(geo, alpha)
% ENTITYQUADS  統合版のエンティティの形 (.geo.json の 1 つの geometry) を、絵を貼った四角の並びにする
%
%   Q = crs.entityQuads(geo)             % geo = jsondecode した minecraft:geometry の 1 つ
%   Q = crs.entityQuads(geo, alpha)      % 絵の透明度 (texture_height × texture_width)。透明な面は省く
%
%   Q(i).P    : 4×3 の角 [左上; 右上; 左下; 右下] (外から見て)。単位はブロック、足もとの真ん中が原点。
%               向きは「南 (+z) を向いて立つ」(summon の yRot 0 と同じ)
%   Q(i).uv   : [u0 v0 u1 v1] (0〜1)。u0・v0 が左上の角、u1・v1 が右下の角 (逆向きなら裏返し)
%   Q(i).bone : その四角が付いている骨の名前 (動かすとき用)
%
%   統合版の形は x が逆向き (左手系)。Blockbench と同じく、右手系に直してから回す:
%   点の x → -x、回転 [x y z] → [-x -y z]、回転の順は x → y → z。右手系の前 (顔) は北 (-z) で、
%   ゲームの中では南を向いて立つので、最後に y のまわりに 180° 回す。

if nargin < 2, alpha = []; end
d = geo.description;
TW = double(d.texture_width); TH = double(d.texture_height);
bones = asCell(geo.bones);
names = string(cellfun(@(b) b.name, bones, UniformOutput=false));
Q = struct(P={}, uv={}, bone={});
for b = 1:numel(bones)
    B = bones{b};
    if ~isfield(B, "cubes"), continue; end
    for c = asCell(B.cubes)'
        C = c{1};
        go = double(C.origin(:)'); s = double(C.size(:)');
        o = [-(go(1) + s(1)), go(2), go(3)];
        x0 = o(1); x1 = o(1) + s(1); y0 = o(2); y1 = o(2) + s(2); z0 = o(3); z1 = o(3) + s(3);
        F = struct( ...
            north={[x1 y1 z0; x0 y1 z0; x1 y0 z0; x0 y0 z0]}, south={[x0 y1 z1; x1 y1 z1; x0 y0 z1; x1 y0 z1]}, ...
            east={[x1 y1 z1; x1 y1 z0; x1 y0 z1; x1 y0 z0]},  west={[x0 y1 z0; x0 y1 z1; x0 y0 z0; x0 y0 z1]}, ...
            up={[x1 y1 z1; x0 y1 z1; x1 y1 z0; x0 y1 z0]},    down={[x1 y0 z0; x0 y0 z0; x1 y0 z1; x0 y0 z1]});
        if ~isfield(C, "uv") || ~isstruct(C.uv), continue; end      % 箱の展開図 (box UV) はまだ扱わない
        for f = string(fieldnames(C.uv))'
            if ~isfield(F, f), continue; end
            ax = struct(north=[1 2], south=[1 2], east=[3 2], west=[3 2], up=[1 3], down=[1 3]).(f);
            if any(s(ax) == 0), continue; end                       % 厚さ 0 の板の横の面
            u = C.uv.(f); uv0 = double(u.uv(:)'); sz = double(u.uv_size(:)');
            if ismember(f, ["up" "down"]), uv0 = uv0 + sz; sz = -sz; end   % 上下の面は統合版では裏返っている
            r = [uv0, uv0 + sz];                                    % 左上 → 右下 (画素)
            if ~isempty(alpha)
                cs = sort(round(r([1 3]))); rs = sort(round(r([2 4])));
                blk = alpha(max(rs(1) + 1, 1):min(rs(2), size(alpha, 1)), max(cs(1) + 1, 1):min(cs(2), size(alpha, 2)));
                if isempty(blk) || ~any(blk(:)), continue; end      % 透明な面
            end
            P = F.(f);
            if isfield(C, "rotation"), P = turn(P, fx(C.pivot), C.rotation); end
            k = b;                                                  % 骨の回転 (親へたどる)
            while k > 0
                Bk = bones{k};
                if isfield(Bk, "rotation"), P = turn(P, fx(Bk.pivot), Bk.rotation); end
                k = 0; if isfield(Bk, "parent"), k = find(names == string(Bk.parent), 1); if isempty(k), k = 0; end, end
            end
            P = [-P(:, 1), P(:, 2), -P(:, 3)] / 16;                 % 南を向けて (y に 180°)、ブロックの単位に
            Q(end + 1) = struct(P=P, uv=r ./ [TW TH TW TH], bone=string(B.name)); %#ok<AGROW>
        end
    end
end
end

function p = fx(p), p = double(p(:)'); p(1) = -p(1); end

function P = turn(P, pv, r)
r = double(r(:)'); a = deg2rad([-r(1), -r(2), r(3)]);
Rx = [1 0 0; 0 cos(a(1)) -sin(a(1)); 0 sin(a(1)) cos(a(1))];
Ry = [cos(a(2)) 0 sin(a(2)); 0 1 0; -sin(a(2)) 0 cos(a(2))];
Rz = [cos(a(3)) -sin(a(3)) 0; sin(a(3)) cos(a(3)) 0; 0 0 1];
P = (P - pv) * (Rz * Ry * Rx)' + pv;
end

function c = asCell(v)
if iscell(v), c = v(:); else, c = num2cell(v(:)); end
end
