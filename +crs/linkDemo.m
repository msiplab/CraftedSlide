function L = linkDemo(L, opts)
% LINKDEMO  MATLAB との連携の見本: チャットに打った命令で、MATLAB が画像を処理して壁にブロックで描く
%
%   L = crs.linkDemo();             % crs.Link を作って待ち受け、つながったら見本の命令を登録して L.run() (!stop で終わる)
%   L = crs.linkDemo(L, Run=false); % 作った crs.Link に登録するだけ (後で L.run())
%
%   チャットの命令 (先頭は !):
%     !help                         … 命令の一覧
%     !image [peppers|cameraman|coins|moon]   … 画像を、人の北 (前) の壁に描く (横 Width ブロック)
%     !filter gauss|box|median|laplacian|unsharp   … 今の画像にフィルタをかけ、右に並べて描く
%     !noise <σ>                    … ガウス雑音を足して右に描き、PSNR をチャットに出す
%     !clear                        … 描いた壁を消す
%     !stop                         … MATLAB の待ち受け (L.run) を終える
%   画像処理は Image Processing Toolbox (imgaussfilt・medfilt2・imfilter) を使う。

arguments
    L = []
    opts.Width (1, 1) double = 40
    opts.Port (1, 1) double = 19131
    opts.Wait (1, 1) double = 120
    opts.Run (1, 1) logical = true
end
if isempty(L)
    L = crs.Link(Port=opts.Port);
    if ~L.waitConnected(opts.Wait), warning("crs:link", "つながりませんでした"); return; end
end
S = struct(img=[], origin=[NaN NaN NaN], width=opts.Width, n=0);
L.subscribe("PlayerMessage");
L.on("PlayerMessage", @onChat);
tell(L, "MATLAB とつながりました。!help で命令の一覧");
if opts.Run, L.run(); end

    function onChat(L, ev)
        msg = strtrim(string(ev.body.message));
        if ~startsWith(msg, "!"), return; end
        t = split(extractAfter(msg, 1))'; c = lower(t(1)); a = t(2:end);
        switch c
            case "help"
                tell(L, "!image [peppers|cameraman|coins|moon]、!filter gauss|box|median|laplacian|unsharp、!noise 0.1、!clear、!stop");
            case "stop"
                tell(L, "MATLAB の処理を終えます"); L.flush(5); L.stop();
            case "image"
                name = "peppers"; if ~isempty(a), name = a(1); end
                files = dictionary(["peppers", "cameraman", "coins", "moon"], ["peppers.png", "cameraman.tif", "coins.png", "moon.tif"]);
                if ~isKey(files, name), tell(L, "知らない画像: " + name); return; end
                S.img = im2double(imread(files(name)));
                p = L.playerPos();
                if any(isnan(p)), tell(L, "人の位置が分かりません"); return; end
                S.origin = [p(1) - floor(S.width / 2), p(2), p(3) - 8]; S.n = 0;   % 人の 8 ブロック北の壁
                draw(L, S.img, name);
            case "filter"
                if isempty(S.img), tell(L, "先に !image"); return; end
                k = "gauss"; if ~isempty(a), k = lower(a(1)); end
                g = S.img;
                switch k
                    case "gauss", y = imgaussfilt(g, 2);
                    case "box", y = imfilter(g, ones(5) / 25, "replicate");
                    case "median", y = g; for i = 1:size(g, 3), y(:, :, i) = medfilt2(g(:, :, i), [5 5], "symmetric"); end
                    case "laplacian", y = 0.5 + 4 * imfilter(g, [0 1 0; 1 -4 1; 0 1 0], "replicate");
                    case "unsharp", y = min(max(g - imfilter(g, [0 1 0; 1 -4 1; 0 1 0], "replicate"), 0), 1);
                    otherwise, tell(L, "知らないフィルタ: " + k); return
                end
                draw(L, min(max(y, 0), 1), k);
            case "noise"
                if isempty(S.img), tell(L, "先に !image"); return; end
                s = 0.1; if ~isempty(a), s = str2double(a(1)); end
                y = min(max(S.img + s * randn(size(S.img)), 0), 1);
                draw(L, y, sprintf("noise %.2f", s));
                tell(L, sprintf("σ = %.2f のガウス雑音: PSNR = %.1f dB", s, psnr(y, S.img)));
            case "clear"
                if any(isnan(S.origin)), return; end
                w = (S.n + 1) * (S.width + 2); h = ceil(S.width * 0.8) + 2;
                L.cmd(sprintf("fill %d %d %d %d %d %d air", S.origin(1), S.origin(2), S.origin(3), S.origin(1) + w, S.origin(2) + h, S.origin(3)));
                S.n = 0;
            otherwise
                tell(L, "知らない命令: !" + c + " (!help)");
        end
    end

    function draw(L, img, label)
        o = S.origin + [S.n * (S.width + 2), 0, 0];
        tell(L, "描いています: " + label);
        L.drawImage(img, o, Width=S.width);
        S.n = S.n + 1;
        tell(L, "描きました: " + label);
    end
end

function tell(L, msg)
L.cmd("tellraw @a " + jsonencode(struct(rawtext={{struct(text="[MATLAB] " + msg)}})), Wait=false);
end
