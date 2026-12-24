classdef Render
    % RENDER  crs.World (中で動かしたワールド) を描く: 3D・スライドの壁の正面・上から見た図・会話の画面
    %
    %   crs.Render.scene(ax, W, box)          % box = [x1 y1 z1 x2 y2 z2] (空なら全部) のブロックの面を描く
    %   crs.Render.npcs(ax, W)                % NPC (既定の姿の代わりの箱と名前)
    %   crs.Render.camera(ax, pos, look)      % 人の目の高さから look を見る
    %   img = crs.Render.front(W, k)          % 部屋 k に着いたとき向く壁を正面から (ブロックの絵を並べる)
    %   f = crs.Render.plan(W)                % 部屋を上から見た図と行き先の矢印 (figure)
    %   f = crs.Render.dialog(W, tag)         % 会話の画面の近い絵 (figure)
    %
    %   座標: Minecraft の (x 東, y 上, z 南) を MATLAB の (X, Y, Z) = (x, -z, y) に置く (右手系のまま)。
    %   面の絵の向き: 外から面を見て、絵の上が上 (天井・床は北が上)、左右はそのまま。南の面 (z+) は統合版で
    %   確かめた (2026-12-21)。ほかの面の左右は確かめていない。

    properties (Constant)
        Dirs = [1 0 0; -1 0 0; 0 1 0; 0 -1 0; 0 0 1; 0 0 -1]
        % 面の右・上 (外から見て)
        Right = [0 0 -1; 0 0 1; 1 0 0; 1 0 0; 1 0 0; -1 0 0]
        Up = [0 1 0; 0 1 0; 0 0 -1; 0 0 1; 0 1 0; 0 1 0]
        Shade = [0.62 0.62 1.0 0.5 0.8 0.8]      % 面の向きの明るさ (Minecraft に似せる)
        Font = "Noto Sans CJK JP"
    end

    methods (Static)
        function n = scene(ax, W, box, T, Tv)
            % ブロックの、空気に面した面を描く。行ごとにつながった面を 1 枚の絵にする。n = 面の枚数
            % T: 独自のブロック (スライド) の絵の画素、Tv: 標準のブロックの絵の画素 (既定 = T)
            if nargin < 3 || isempty(box), box = [W.Origin, W.Origin + size(W.Grid, 1:3) - 1]; end
            if nargin < 4, T = 32; end
            if nargin < 5, Tv = T; end
            isCust = contains(W.Palette, ":") & ~startsWith(W.Palette, "minecraft:");
            G = W.Grid; O = W.Origin; sz = size(G, 1:3);
            vis = arrayfun(@(b) W.visible(b), W.Palette);
            vis(contains(W.Palette, "fence")) = false;            % 柵は crs.Render.fences で (開くと消せるように)
            V = vis(G);
            i0 = max(box(1:3) - O + 1, 1); i1 = min(box(4:6) - O + 1, sz);
            inBox = false(sz); inBox(i0(1):i1(1), i0(2):i1(2), i0(3):i1(3)) = true;
            tex = cell(1, numel(W.Palette));
            bk = cell(1, numel(W.Palette)); fr = zeros(1, numel(W.Palette));   % 表の面だけに絵のあるブロックの、ほかの面の絵と表の面
            n = 0;
            hold(ax, "on");
            for d = 1:6
                D = crs.Render.Dirs(d, :); R = crs.Render.Right(d, :); U = crs.Render.Up(d, :);
                Nb = false(sz + 2); Nb(2:end-1, 2:end-1, 2:end-1) = V;
                Nb = Nb((2:sz(1) + 1) + D(1), (2:sz(2) + 1) + D(2), (2:sz(3) + 1) + D(3));
                E = V & ~Nb & inBox;
                [x, y, z] = ind2sub(sz, find(E));
                if isempty(x), continue; end
                P = [x y z] + O - 1;                              % ブロックの座標
                key = [P * D', P * U', P * R'];
                [key, ord] = sortrows(key); P = P(ord, :);
                cu = isCust(G(sub2ind(sz, P(:, 1) - O(1) + 1, P(:, 2) - O(2) + 1, P(:, 3) - O(3) + 1)))';
                cu = cu(:);
                brk = [true; any(key(2:end, 1:2) ~= key(1:end-1, 1:2), 2) | key(2:end, 3) ~= key(1:end-1, 3) + 1 | cu(2:end) ~= cu(1:end-1)];
                st = find(brk); en = [st(2:end) - 1; size(P, 1)];
                for r = 1:numel(st)
                    cells = P(st(r):en(r), :);
                    ts = Tv; if cu(st(r)), ts = T; end
                    img = zeros(ts, ts * size(cells, 1), 3, "uint8");
                    for c = 1:size(cells, 1)
                        b = G(cells(c, 1) - O(1) + 1, cells(c, 2) - O(2) + 1, cells(c, 3) - O(3) + 1);
                        if isempty(tex{b}), tex{b} = W.texture(W.Palette(b), ts); [fr(b), bk{b}] = W.faceInfo(W.Palette(b), ts); end
                        if fr(b) ~= 0 && fr(b) ~= d             % 絵が表の面だけのブロック (絵・QR・帽子のロゴ): ほかの面は裏の絵
                            img(:, (c - 1) * ts + (1:ts), :) = bk{b};
                        else
                            img(:, (c - 1) * ts + (1:ts), :) = tex{b};
                        end
                    end
                    img = uint8(double(img) * crs.Render.Shade(d));
                    c0 = cells(1, :) + 0.5 + 0.5 * D; c1 = cells(end, :) + 0.5 + 0.5 * D;
                    TL = c0 - 0.5 * R + 0.5 * U; TR = c1 + 0.5 * R + 0.5 * U;
                    BL = c0 - 0.5 * R - 0.5 * U; BR = c1 + 0.5 * R - 0.5 * U;
                    Q = crs.Render.toM([TL; TR; BL; BR]);
                    surface(ax, reshape(Q([1 3 2 4], 1), 2, 2), reshape(Q([1 3 2 4], 2), 2, 2), reshape(Q([1 3 2 4], 3), 2, 2), ...
                        img, FaceColor="texturemap", EdgeColor="none", CDataMapping="direct", Clipping="off");
                    n = n + 1;
                end
            end
        end

        function [h, idx] = fences(ax, W, box)
            % 柵 (名前に fence を含むブロック) を細い柱と横木で描く。h: 柱ごとの図形、idx: Grid の番号 (開いたら消す)
            if nargin < 3 || isempty(box), box = [W.Origin, W.Origin + size(W.Grid, 1:3) - 1]; end
            f = find(contains(W.Palette, "fence"));
            h = gobjects(0); idx = zeros(0, 1);
            if isempty(f), return; end
            sz = size(W.Grid, 1:3); O = W.Origin;
            i0 = max(box(1:3) - O + 1, 1); i1 = min(box(4:6) - O + 1, sz);
            sub = W.Grid(i0(1):i1(1), i0(2):i1(2), i0(3):i1(3));
            [x, y, z] = ind2sub(size(sub), find(ismember(sub, f)));
            col = [0.64 0.51 0.31];
            for i = 1:numel(x)
                g = [x(i) y(i) z(i)] + i0 - 1; p = g + O - 1;
                h(end+1) = hgtransform(ax); %#ok<AGROW>
                crs.Render.box(h(end), p + [0.375 0 0.375], p + [0.625 1.5 0.625], col);
                crs.Render.box(h(end), p + [0 0.75 0.44], p + [1 0.95 0.56], col);
                crs.Render.box(h(end), p + [0.44 0.75 0], p + [0.56 0.95 1], col);
                idx(end+1, 1) = sub2ind(sz, g(1), g(2), g(3)); %#ok<AGROW>
            end
        end

        function npcs(ax, W, box)
            % NPC を描く (統合版の既定の姿の代わり: 茶色の服の箱と、頭の上の名前)
            if nargin < 3, box = []; end
            for i = 1:numel(W.Npcs)
                p = W.Npcs(i).pos;
                if ~isempty(box) && any(p < box(1:3) | p > box(4:6) + 1), continue; end
                ty = W.Npcs(i).type;
                if isKey(W.NpcSkins, ty)                         % 独自の姿 (ミッピー): 形の四角に絵を貼る (南を向いて立つ)
                    sk = W.NpcSkins{ty}; al = double(sk.alpha) / double(intmax(class(sk.alpha)));
                    [th, tw, ~] = size(sk.img);
                    for q = sk.quads
                        c = round(q.uv([1 3]) * tw); r = round(q.uv([2 4]) * th);
                        im = sk.img(min(r) + 1:max(r), min(c) + 1:max(c), :); a = al(min(r) + 1:max(r), min(c) + 1:max(c));
                        if c(2) < c(1), im = flip(im, 2); a = flip(a, 2); end
                        if r(2) < r(1), im = flip(im, 1); a = flip(a, 1); end
                        C = crs.Render.toM(p + q.P);
                        surface(ax, reshape(C(:, 1), 2, 2)', reshape(C(:, 2), 2, 2)', reshape(C(:, 3), 2, 2)', im, FaceColor="texturemap", ...
                            EdgeColor="none", CDataMapping="direct", FaceAlpha="texturemap", AlphaData=a, AlphaDataMapping="none", Clipping="off");
                    end
                else
                    parts = [-0.25 0 -0.15 0.25 0.7 0.15 0.25 0.2 0.15
                        -0.3 0.7 -0.2 0.3 1.45 0.2 0.45 0.33 0.2
                        -0.25 1.45 -0.25 0.25 1.95 0.25 0.85 0.68 0.55];
                    for k = 1:3
                        crs.Render.box(ax, p + parts(k, 1:3), p + parts(k, 4:6), parts(k, 7:9));
                    end
                end
                name = "NPC";
                s = W.scene(W.Npcs(i).scene);
                if ~isempty(s), name = s.npc; end
                q = crs.Render.toM(p + [0 2.3 0]);
                text(ax, q(1), q(2), q(3), name, HorizontalAlignment="center", FontName=crs.Render.Font, FontSize=11, ...
                    Color="w", BackgroundColor=[0 0 0 0.45], Margin=1, Clipping="on");
            end
        end

        function box(ax, lo, hi, color)
            v = [lo; hi];
            [X, Y, Z] = ndgrid(1:2, 1:2, 1:2);
            C = [v(X(:), 1), v(Y(:), 2), v(Z(:), 3)];
            F = [1 3 7 5; 2 4 8 6; 1 2 6 5; 3 4 8 7; 1 2 4 3; 5 6 8 7];
            patch(ax, Vertices=crs.Render.toM(C), Faces=F, FaceColor=color, EdgeColor=color * 0.6, Clipping="off");
        end

        function camera(ax, pos, look, fov)
            % 人の目の高さ (1.62) から look を見る。fov: 縦の見える角度 (度)
            if nargin < 4, fov = 60; end
            eye = pos + [0 crs.World.EyeHeight 0];
            if any(isnan(look)), look = eye + [0 0 -1]; end
            axis(ax, "off"); axis(ax, "equal"); axis(ax, "vis3d");
            camproj(ax, "perspective");
            campos(ax, crs.Render.toM(eye)); camtarget(ax, crs.Render.toM(look));
            camup(ax, [0 0 1]); camva(ax, fov);
        end

        function [img, info] = front(W, k, T)
            % 部屋 k に着いて向く壁を、正面から見た絵 (ブロックの絵を並べる)。info: 壁の向き・範囲
            if nargin < 3, T = 64; end
            r = W.Rooms(k); img = []; info = struct();
            if isempty(r.arrive) || any(isnan(r.arrive.look)), return; end
            eye = r.arrive.pos + [0 crs.World.EyeHeight 0];
            f = r.arrive.look - eye; f(2) = 0;
            [~, a] = max(abs(f)); F = zeros(1, 3); F(a) = sign(f(a));         % 向き (東西南北)
            d = find(ismember(crs.Render.Dirs, -F, "rows"));                   % 見える面 = 人の方を向いた面
            R = crs.Render.Right(d, :); U = crs.Render.Up(d, :);
            % 壁: 目からまっすぐ進んで最初に見えるブロック
            p = eye; wall = NaN;
            for s = 0:0.25:64
                q = floor(p + F * s);
                if W.visible(W.blockAt(q)), wall = q(a); break; end
            end
            if isnan(wall), return; end
            bx = r.box; pad = 1;
            if W.Layout == "map" && ~any(isnan(r.board)), bx = r.board; pad = 2; end
            ua = find(R); ur = [bx(ua) - pad, bx(ua + 3) + pad]; if R(ua) < 0, ur = flip(ur); end
            vr = [bx(5) + pad, bx(2) - pad];
            us = ur(1):sign(R(ua)):ur(2); vs = vr(1):-1:vr(2);
            img = zeros(numel(vs) * T, numel(us) * T, 3, "uint8");
            for i = 1:numel(vs)
                for j = 1:numel(us)
                    q = zeros(1, 3); q(a) = wall; q(ua) = us(j); q(2) = vs(i);
                    b = W.blockAt(q);
                    if W.visible(b), t = W.texture(b, T); else, t = repmat(uint8(40), T, T, 3); end
                    img((i - 1) * T + (1:T), (j - 1) * T + (1:T), :) = t;
                end
            end
            names = ["東", "西", "上", "下", "南", "北"];
            info = struct(facing=names(find(ismember(crs.Render.Dirs, F, "rows"))), wall=wall, axis=a, ...
                verified=isequal(F, [0 0 -1]));
        end

        function f = plan(W, opts)
            % 上から見た図: 人の足の高さの切り口、NPC (番号)、最初に立つ所 (★)、ボタンの行き先 (矢印)
            arguments
                W
                opts.Visible (1, 1) string = "off"
                opts.Scale (1, 1) double = 14
            end
            y = floor(W.Player.pos(2));
            if ~isempty(W.Rooms) && ~isempty(W.Rooms(1).arrive), y = floor(W.Rooms(1).arrive.pos(2)); end
            sz = size(W.Grid, 1:3); O = W.Origin;
            pad = 10;                                                          % 弧のための余白
            img = repmat(reshape(uint8([200 225 245]), 1, 1, 3), sz(3), sz(1));   % 外 (空)
            yi = y - O(2) + 1;
            avg = zeros(numel(W.Palette), 3);
            vis = arrayfun(@(b) W.visible(b), W.Palette);
            for b = find(vis), avg(b, :) = squeeze(mean(double(W.texture(W.Palette(b), 8)), [1 2]))'; end
            if W.Layout == "map"                                % 地図: 上から見て一番上のブロック (高いほど明るく)
                V = vis(W.Grid);
                [has, top] = max(flip(V, 2), [], 2); top = sz(2) + 1 - squeeze(top); has = squeeze(has);
                [X, Z] = ndgrid(1:sz(1), 1:sz(3));
                b = W.Grid(sub2ind(sz, X, top, Z));
                lo = min(top(has)); hi = max(top(has)); sh = 0.75 + 0.45 * (top - lo) / max(1, hi - lo);
                for k = 1:3
                    sky = [200 225 245]; ch = reshape(avg(b, k), sz(1), sz(3)) .* sh; ch(~has) = sky(k);
                    img(:, :, k) = uint8(min(ch', 255));
                end
                y = NaN;
            else
                for x = 1:sz(1)
                    for z = 1:sz(3)
                        b = W.Grid(x, yi, z); shade = 1;
                        if ~vis(b), b = W.Grid(x, max(yi - 1, 1), z); shade = 1.15; end   % 空気なら床
                        if ~vis(b), continue; end
                        img(z, x, :) = uint8(min(avg(b, :) * shade, 255));
                    end
                end
            end
            s = opts.Scale; if W.Layout == "map", s = min(s, 5); pad = 2; end
            f = figure(Visible=opts.Visible, Color="w", Units="pixels", Position=[50 50 min(1800, sz(1) * s + 80), (sz(3) + 2 * pad) * s + 140]);
            ax = axes(f, Units="normalized", Position=[0.02 0.02 0.96 0.86]);
            image(ax, [O(1) O(1) + sz(1) - 1], [O(3) O(3) + sz(3) - 1], img);
            axis(ax, "image"); hold(ax, "on"); ax.YDir = "reverse";
            ylim(ax, [O(3) - pad, O(3) + sz(3) - 1 + pad]); ax.Color = [200 225 245] / 255;
            xlabel(ax, "x (東 →)"); ylabel(ax, "z (南 ↓)");
            if isnan(y), tt = sprintf("%s: 上から見た図 (高いほど明るい)", W.Name);
            else, tt = sprintf("%s: 上から見た図 (y = %d の高さ)", W.Name, y);
            end
            title(ax, tt, FontName=crs.Render.Font, Interpreter="none");
            ax.FontName = crs.Render.Font;
            % 行き先
            cen = NaN(numel(W.Rooms), 2);
            for k = 1:numel(W.Rooms)
                b = W.Rooms(k).box; if ~any(isnan(b)), cen(k, :) = [(b(1) + b(4)) / 2 + 0.5, (b(3) + b(6)) / 2 + 0.5]; end
                if W.Layout == "map", cen(k, :) = W.Npcs(W.Rooms(k).npc).pos([1 3]); end
                if W.Layout == "map" && W.Rooms(k).door > 0, cen(k, :) = W.Npcs(W.Rooms(k).door).pos([1 3]); end   % 建物の地点は入口に
            end
            R = W.Routes;
            pairs = unique([R.Room(R.To > 0), R.To(R.To > 0)], "rows");
            col = [0.8 0.3 0.1];
            for i = 1:size(pairs, 1)
                [a, b] = deal(pairs(i, 1), pairs(i, 2));
                if any(isnan(cen([a b], 1))), continue; end
                lab = strjoin("［" + unique(R.Button(R.Room == a & R.To == b), "stable") + "］", "");
                if W.Layout == "map"                              % 建物の中の部屋は建物 (最初の部屋) にまとめて描く
                    if a ~= b && W.Rooms(a).base == W.Rooms(b).base, continue; end
                    a = W.Rooms(a).base; b = W.Rooms(b).base;
                end
                if a == b
                    text(ax, cen(a, 1) + 2.5, cen(a, 2) - 2.5, "↺ " + lab, FontSize=12, Color=col, FontWeight="bold", FontName=crs.Render.Font, Interpreter="none");
                    continue
                end
                % 弧: 進む向きの右側にふくらませる (行きと帰りが重ならない)
                p0 = cen(a, :); p1 = cen(b, :); v = p1 - p0; L = norm(v);
                nrm = [-v(2), v(1)] / L;                          % 画面 (z が下) で進む向きの右
                h = 0.22 * L + 2;
                t = linspace(0, 1, 60)';
                C = (1 - t) .^ 2 .* p0 + 2 * (1 - t) .* t .* ((p0 + p1) / 2 + nrm * h * 2) + t .^ 2 .* p1;
                plot(ax, C(:, 1), C(:, 2), Color=col, LineWidth=2);
                e = C(end, :); dv = C(end, :) - C(end - 4, :); dv = dv / norm(dv); pv = [-dv(2) dv(1)];
                patch(ax, [e(1), e(1) - 1.6 * dv(1) + 0.8 * pv(1), e(1) - 1.6 * dv(1) - 0.8 * pv(1)], ...
                    [e(2), e(2) - 1.6 * dv(2) + 0.8 * pv(2), e(2) - 1.6 * dv(2) - 0.8 * pv(2)], col, EdgeColor="none");
                m = C(30, :);
                text(ax, m(1), m(2), lab, FontSize=11, Color=col, FontWeight="bold", FontName=crs.Render.Font, ...
                    HorizontalAlignment="center", BackgroundColor="w", Margin=1, Interpreter="none");
            end
            for i = 1:numel(W.Npcs)
                p = W.Npcs(i).pos;
                if W.Layout == "map" && any(startsWith(W.Npcs(i).tags, "crs_in")), continue; end   % 続きの部屋の NPC は建物の真下
                plot(ax, p(1), p(3), "o", MarkerSize=9, MarkerFaceColor=[0.13 0.44 0.69], MarkerEdgeColor="w");
                text(ax, p(1), p(3) - 1.3, string(i), FontSize=12, FontWeight="bold", HorizontalAlignment="center", Color=[0.13 0.44 0.69]);
            end
            p = W.Player.pos;
            plot(ax, p(1), p(3), "p", MarkerSize=16, MarkerFaceColor=[0.95 0.8 0.1], MarkerEdgeColor="k");
            for k = 1:numel(W.Rooms)
                if W.Layout == "map"
                    text(ax, cen(k, 1), cen(k, 2) + 3, sprintf("地点 %d", k), FontName=crs.Render.Font, ...
                        HorizontalAlignment="center", VerticalAlignment="top", FontSize=11, FontWeight="bold", BackgroundColor=[1 1 1 0.7]);
                elseif ~isnan(cen(k, 1)), text(ax, cen(k, 1), W.Rooms(k).box(3) - 0.2, sprintf("部屋 %d", k), FontName=crs.Render.Font, ...
                        HorizontalAlignment="center", VerticalAlignment="bottom", FontSize=11); end
            end
        end

        function f = dialog(W, tag, opts)
            % 会話の画面の近い絵 (統合版の NPC の会話: 左に名前とセリフ、右にボタン)
            arguments
                W
                tag (1, 1) string
                opts.Visible (1, 1) string = "off"
            end
            s = W.scene(tag);
            f = figure(Visible=opts.Visible, Color=[0.12 0.12 0.12], Units="pixels", Position=[60 60 960 420]);
            ax = axes(f, Position=[0 0 1 1], Visible="off"); xlim(ax, [0 960]); ylim(ax, [0 420]); hold(ax, "on");
            if isempty(s), text(ax, 20, 210, "場面 " + tag + " がありません", Color="w", FontName=crs.Render.Font); return; end
            rectangle(ax, Position=[20 20 560 380], FaceColor=[0.22 0.22 0.22], EdgeColor=[0.5 0.5 0.5]);
            text(ax, 40, 375, s.npc, Color=[1 0.9 0.5], FontSize=18, FontWeight="bold", FontName=crs.Render.Font, VerticalAlignment="top");
            body = crs.Render.wrap(s.text, 26);
            text(ax, 40, 335, body, Color="w", FontSize=14, FontName=crs.Render.Font, VerticalAlignment="top", Interpreter="none");
            nb = numel(s.buttons);
            for i = 1:nb
                y = 380 - i * 58;
                rectangle(ax, Position=[600 y 340 46], FaceColor=[0.36 0.36 0.36], EdgeColor=[0.7 0.7 0.7], LineWidth=1.5);
                text(ax, 770, y + 23, s.buttons(i).name, Color="w", FontSize=15, FontName=crs.Render.Font, ...
                    HorizontalAlignment="center", Interpreter="none");
            end
            text(ax, 940, 8, "場面 " + tag, Color=[0.6 0.6 0.6], FontSize=9, HorizontalAlignment="right", ...
                VerticalAlignment="bottom", Interpreter="none");
        end

        function t = wrap(s, n)
            % n 文字ごとに折り返す (日本語は単語の区切りが無いので文字数で)
            lines = splitlines(string(s)); t = strings(0, 1);
            for L = lines'
                c = char(L);
                if isempty(c), t(end+1, 1) = ""; end %#ok<AGROW>
                for k = 1:n:numel(c), t(end+1, 1) = string(c(k:min(k + n - 1, numel(c)))); end %#ok<AGROW>
            end
        end

        function img = snapshot(W, k, opts)
            % 部屋 k に着いたときの景色 (3D、人の目の高さ)
            arguments
                W
                k (1, 1) double
                opts.Size (1, 2) double = [1280 720]
                opts.Fov (1, 1) double = 60
                opts.T (1, 1) double = 32
                opts.Pose = []                    % 立つ所と見る所 (struct pos・look)。空なら着いたときの所
            end
            r = W.Rooms(k); img = [];
            if ~isempty(opts.Pose), r.arrive = opts.Pose; end
            if isempty(r.arrive) || any(isnan(r.box)), return; end
            f = figure(Visible="off", Color=[0.55 0.75 0.95], Units="pixels", Position=[0 0 opts.Size]);
            c = onCleanup(@() close(f));
            ax = axes(f, Position=[0 0 1 1]);
            if W.Layout == "map"
                crs.Render.scene(ax, W, r.box, 64, 16);
                crs.Render.fences(ax, W, r.box);
            else
                crs.Render.scene(ax, W, r.box + [-1 -1 -1 1 1 1], opts.T);
            end
            crs.Render.npcs(ax, W, r.box);
            crs.Render.camera(ax, r.arrive.pos, r.arrive.look, opts.Fov);
            drawnow;
            fr = getframe(f); img = fr.cdata;
        end

        function q = toM(p)
            q = [p(:, 1), -p(:, 3), p(:, 2)];
        end
    end
end
