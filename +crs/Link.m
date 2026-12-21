classdef Link < handle
    % LINK  Minecraft (Education・統合版) と MATLAB をつなぐ WebSocket のサーバー (MATLAB だけで書いた。tcpserver を使う)
    %
    %   L = crs.Link();                 % 待ち受けを始める。ゲームのチャットに表示される /connect の命令を打つ
    %   L = crs.Link(Port=19131, Address="0.0.0.0");
    %   L.waitConnected(60);            % つながるまで待つ (秒)
    %   L.subscribe("PlayerMessage");   % チャットの出来事を受け取る
    %   L.on("PlayerMessage", @(L, ev) disp(ev.body.message));
    %   r = L.cmd("time set noon");     % 命令を送り、返事 (body) を待つ
    %   L.run();                        % 出来事を待って処理し続ける (L.stop か Ctrl+C で終わる)
    %   L.cmd("say こんにちは", Wait=false);
    %   L.exec("/tp @s 0 100 0");       % crs.World.exec と同じ口 (先頭の / は取る)
    %   delete(L)
    %
    %   ゲームの側: ワールドでチートを有効にし、チャットで  /connect <この PC のアドレス>:<Port>
    %   (統合版では「設定 → 一般 → 暗号化された WebSocket を必須にする」をオフにする必要がある。
    %    Minecraft Education で /connect が使えるか・暗号化が要るかは、まだ確かめていない)
    %
    %   やり取りは JSON: 命令は header.messagePurpose = "commandRequest"、body.commandLine。
    %   出来事は "subscribe" で頼み、"event" (header.eventName) で届く。返事は "commandResponse" (header.requestId)。
    %   ゲームは返事を待つ命令を 100 個までしか受けないので、cmd は待っている数が MaxPending を超えたら返事を待つ。

    properties
        Port double = 19131
        Address string = "0.0.0.0"
        MaxPending double = 50          % 返事を待つ命令の数の上限 (ゲームは 100 まで)
        Log string = strings(0, 1)      % 届いた出来事・返事の JSON (新しい順に最後へ。LogMax まで)
        LogMax double = 500
        Verbose logical = false
        PollHook = []                   % 待つ間に呼ぶ関数 (テストで、同じ MATLAB の中のゲームの役を動かす)
    end
    properties (SetAccess = private)
        Connected logical = false       % WebSocket の握手が済んだ
        Server = []                     % tcpserver
        Handlers struct = struct("event", {}, "fcn", {})
        Responses = []                  % requestId → body (dictionary)
        Pending string = strings(0, 1)  % 返事を待っている requestId
        Queue cell = {}                 % 届いて、まだ処理していない出来事
        Running logical = false
    end
    properties (Access = private)
        Buf uint8 = uint8([])
        Shaken logical = false
        Frag uint8 = uint8([])
    end

    methods
        function obj = Link(opts)
            arguments
                opts.Port (1, 1) double = 19131
                opts.Address (1, 1) string = "0.0.0.0"
                opts.Verbose (1, 1) logical = false
            end
            obj.Port = opts.Port; obj.Address = opts.Address; obj.Verbose = opts.Verbose;
            obj.Responses = dictionary(string.empty, {});
            obj.Server = tcpserver(obj.Address, obj.Port, ConnectionChangedFcn=@(s, ~) obj.onConnection(s));
            % 受け取りはコールバックにしない: コールバックの中では新しいバイトが届かず、命令の返事を待てないため。
            % 読むのは poll (waitConnected・cmd・run の中)
            fprintf("crs.Link: 待ち受け中。ゲームのチャットで  /connect %s:%d\n", obj.hostName(), obj.Port);
        end

        function delete(obj)
            try
                if obj.Connected, obj.sendFrame(uint8([3 232]), 8); end    % 閉じる (1000)
            catch
            end
            obj.Server = [];
        end

        function ok = waitConnected(obj, timeout)
            % つながる (握手が済む) まで待つ
            if nargin < 2, timeout = 60; end
            t0 = tic;
            while ~obj.Connected && toc(t0) < timeout, obj.poll(); pause(0.05); end
            ok = obj.Connected;
        end

        function subscribe(obj, eventName)
            % 出来事 (PlayerMessage・BlockPlaced・BlockBroken・PlayerTravelled など) を受け取る
            for e = string(eventName)
                obj.send(struct(header=obj.header("subscribe"), body=struct(eventName=e)));
            end
        end

        function on(obj, eventName, fcn)
            % 出来事が届いたら fcn(L, ev) を呼ぶ (ev は jsondecode したもの)
            obj.Handlers(end+1) = struct(event=string(eventName), fcn=fcn);
        end

        function body = cmd(obj, commandLine, opts)
            % 命令を 1 つ送る。Wait=true なら返事 (body: statusCode・statusMessage など) を待って返す
            arguments
                obj
                commandLine (1, 1) string
                opts.Wait (1, 1) logical = true
                opts.Timeout (1, 1) double = 10
            end
            body = [];
            while numel(obj.Pending) >= obj.MaxPending, obj.waitAny(opts.Timeout); end
            h = obj.header("commandRequest");
            obj.Pending(end+1) = h.requestId;
            obj.send(struct(header=h, body=struct(version=1, commandLine=erase(commandLine, textBoundary("start") + "/"), ...
                origin=struct(type="player"))));
            if ~opts.Wait, return; end
            t0 = tic;
            while ~isKey(obj.Responses, h.requestId) && toc(t0) < opts.Timeout, obj.poll(); end
            if isKey(obj.Responses, h.requestId)
                body = obj.Responses{h.requestId}; obj.Responses = remove(obj.Responses, h.requestId);
            else
                warning("crs:link", "返事がありません: %s", commandLine);
            end
        end

        function ok = exec(obj, cmd, ~)
            % crs.World.exec と同じ口: 命令を送り、statusCode が 0 なら true
            b = obj.cmd(cmd);
            ok = ~isempty(b) && isfield(b, "statusCode") && b.statusCode == 0;
        end

        function run(obj, timeout)
            % 出来事を待って処理し続ける (on で登録した関数を呼ぶ)。stop・切れる・timeout 秒・Ctrl+C で終わる
            if nargin < 2, timeout = Inf; end
            obj.Running = true; t0 = tic;
            cleanup = onCleanup(@() obj.stopRunning());
            while obj.Running && obj.Connected && toc(t0) < timeout
                obj.poll(); obj.dispatch();
            end
            clear cleanup
        end

        function stop(obj)
            % run を終える (出来事の処理の中から呼べる)
            obj.Running = false;
        end

        function [p, yRot] = playerPos(obj, who)
            % 人の足もとの位置 [x y z] (ブロック) と向き (querytarget の返事から)
            if nargin < 2, who = "@s"; end
            p = [NaN NaN NaN]; yRot = NaN;
            b = obj.cmd("querytarget " + who);
            if isempty(b) || ~isfield(b, "details"), return; end
            d = jsondecode(b.details); if iscell(d), d = d{1}; end
            d = d(1);
            p = floor([d.position.x, d.position.y - 1.62, d.position.z]);   % 目の高さ → 足もと
            if isfield(d, "yRot"), yRot = d.yRot; end
        end

        function flush(obj, timeout)
            % 送った命令の返事を全部待つ
            if nargin < 2, timeout = 30; end
            t0 = tic;
            while ~isempty(obj.Pending) && toc(t0) < timeout, obj.poll(); end
        end

        function poll(obj)
            % 届いたバイトを読んで処理する。出来事の処理 (コールバックの中) から命令の返事を待つときも動くよう、
            % 待つ所では tcpserver のコールバックに頼らず、ここで読む (コールバックの中では次のコールバックが動かない)
            if ~isempty(obj.PollHook), obj.PollHook(); end
            s = obj.Server;
            if ~isempty(s) && s.NumBytesAvailable > 0, obj.onBytes(s); else, pause(0.002); end
        end

        function box = drawImage(obj, img, origin, opts)
            % 画像をコンクリートのブロックで壁に描く (北を向いた壁: x が右、y が上)。origin = 左下の [x y z]。
            % box = 描いた所 [x1 y1 z1 x2 y2 z2] (消すときに)
            arguments
                obj
                img
                origin (1, 3) double
                opts.Width (1, 1) double = 48       % ブロックの数 (横)
            end
            [names, rgb] = crs.Link.palette();
            img = im2double(img); if size(img, 3) == 1, img = repmat(img, 1, 1, 3); end
            h = max(1, round(opts.Width * size(img, 1) / size(img, 2)));
            img = imresize(img, [h opts.Width], "box");
            P = reshape(img, [], 3);
            [~, idx] = min(sum((permute(P, [1 3 2]) - permute(rgb, [3 1 2])) .^ 2, 3), [], 2);
            idx = reshape(idx, h, opts.Width);
            for r = 1:h                              % 同じ色が続く所は 1 つの fill に
                y = origin(2) + h - r; c = 1;
                while c <= opts.Width
                    c2 = c; while c2 < opts.Width && idx(r, c2 + 1) == idx(r, c), c2 = c2 + 1; end
                    obj.cmd(sprintf("fill %d %d %d %d %d %d %s", origin(1) + c - 1, y, origin(3), origin(1) + c2 - 1, y, origin(3), names(idx(r, c))), Wait=false);
                    c = c2 + 1;
                end
            end
            obj.flush();
            box = [origin, origin + [opts.Width - 1, h - 1, 0]];
        end
    end

    methods (Static)
        function [names, rgb] = palette()
            % コンクリート 16 色 (統合版の名前) とおよその色
            names = ["white_concrete", "light_gray_concrete", "gray_concrete", "black_concrete", "brown_concrete", "red_concrete", ...
                "orange_concrete", "yellow_concrete", "lime_concrete", "green_concrete", "cyan_concrete", "light_blue_concrete", ...
                "blue_concrete", "purple_concrete", "magenta_concrete", "pink_concrete"];
            rgb = [207 213 214; 125 125 115; 54 57 61; 8 10 15; 96 59 31; 142 32 32; 224 97 0; 240 175 21; 94 168 24; ...
                73 91 36; 21 119 136; 35 137 198; 44 46 143; 100 31 156; 169 48 159; 213 101 142] / 255;
        end

        function d = sha1(msg)
            % SHA-1 (WebSocket の握手に使う)。msg: uint8 → 20 バイトの uint8
            msg = uint8(msg(:))';
            L = numel(msg) * 8;
            msg = [msg, uint8(128), zeros(1, mod(55 - numel(msg), 64), "uint8")];
            msg = [msg, typecast(swapbytes(uint64(L)), "uint8")];
            h = uint32([0x67452301 0xEFCDAB89 0x98BADCFE 0x10325476 0xC3D2E1F0]);
            rotl = @(x, n) bitor(bitshift(x, n), bitshift(x, n - 32));
            add = @(varargin) uint32(mod(sum(double([varargin{:}])), 2 ^ 32));
            for b = 1:64:numel(msg)
                w = zeros(1, 80, "uint32");
                w(1:16) = swapbytes(typecast(msg(b:b + 63), "uint32"));
                for t = 17:80, w(t) = rotl(bitxor(bitxor(w(t - 3), w(t - 8)), bitxor(w(t - 14), w(t - 16))), 1); end
                a = h(1); bb = h(2); c = h(3); d = h(4); e = h(5);
                for t = 1:80
                    if t <= 20, f = bitor(bitand(bb, c), bitand(bitcmp(bb), d)); k = uint32(0x5A827999);
                    elseif t <= 40, f = bitxor(bitxor(bb, c), d); k = uint32(0x6ED9EBA1);
                    elseif t <= 60, f = bitor(bitor(bitand(bb, c), bitand(bb, d)), bitand(c, d)); k = uint32(0x8F1BBCDC);
                    else, f = bitxor(bitxor(bb, c), d); k = uint32(0xCA62C1D6);
                    end
                    tmp = add(rotl(a, 5), f, e, k, w(t));
                    e = d; d = c; c = rotl(bb, 30); bb = a; a = tmp;
                end
                h = [add(h(1), a), add(h(2), bb), add(h(3), c), add(h(4), d), add(h(5), e)];
            end
            d = typecast(swapbytes(h), "uint8");
        end

        function key = acceptKey(clientKey)
            % Sec-WebSocket-Accept = base64(sha1(key + GUID))
            key = string(matlab.net.base64encode(crs.Link.sha1(uint8(char(clientKey + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11")))));
        end

        function f = frame(payload, opcode, mask)
            % WebSocket のフレームを作る (mask = true でクライアントの形: 4 バイトの鍵でかき混ぜる)
            if nargin < 3, mask = false; end
            payload = uint8(payload(:))'; n = numel(payload);
            if n < 126, len = uint8(n);
            elseif n < 65536, len = [uint8(126), typecast(swapbytes(uint16(n)), "uint8")];
            else, len = [uint8(127), typecast(swapbytes(uint64(n)), "uint8")];
            end
            if mask
                key = uint8(randi([0 255], 1, 4)); len(1) = bitor(len(1), 128);
                payload = bitxor(payload, key(mod(0:n - 1, 4) + 1));
                f = [uint8(128 + opcode), len, key, payload];
            else
                f = [uint8(128 + opcode), len, payload];
            end
        end

        function [frames, rest] = parseFrames(buf)
            % バイト列からフレームを取り出す: frames(i) = struct(fin, opcode, payload)。足りない分は rest に
            frames = struct("fin", {}, "opcode", {}, "payload", {}); rest = buf; p = 1; n = numel(buf);
            while n - p + 1 >= 2
                b1 = buf(p); b2 = buf(p + 1); len = double(bitand(b2, 127)); q = p + 2;
                if len == 126
                    if n - q + 1 < 2, break; end
                    len = double(swapbytes(typecast(buf(q:q + 1), "uint16"))); q = q + 2;
                elseif len == 127
                    if n - q + 1 < 8, break; end
                    len = double(swapbytes(typecast(buf(q:q + 7), "uint64"))); q = q + 8;
                end
                masked = bitand(b2, 128) > 0;
                if masked
                    if n - q + 1 < 4, break; end
                    key = buf(q:q + 3); q = q + 4;
                end
                if n - q + 1 < len, break; end
                pl = buf(q:q + len - 1);
                if masked, pl = bitxor(pl, key(mod(0:len - 1, 4) + 1)); end
                frames(end+1) = struct(fin=bitand(b1, 128) > 0, opcode=double(bitand(b1, 15)), payload=pl); %#ok<AGROW>
                p = q + len;
            end
            rest = buf(p:end);
        end
    end

    methods (Access = private)
        function stopRunning(obj), obj.Running = false; end

        function onConnection(obj, s)
            if s.Connected
                obj.Buf = uint8([]); obj.Shaken = false; obj.Frag = uint8([]);
                obj.note("つながりました: " + s.ClientAddress);
            else
                obj.Connected = false; obj.Shaken = false; obj.Pending = strings(0, 1);
                obj.note("切れました");
            end
        end

        function onBytes(obj, s)
            if isempty(s) || s.NumBytesAvailable == 0, return; end
            obj.Buf = [obj.Buf, read(s, s.NumBytesAvailable, "uint8")];
            if ~obj.Shaken
                txt = char(obj.Buf);
                e = strfind(txt, sprintf('\r\n\r\n'));
                if isempty(e), return; end
                req = string(txt(1:e(1) - 1)); obj.Buf = obj.Buf(e(1) + 4:end);
                key = regexp(req, "(?im)^Sec-WebSocket-Key:\s*(\S+)", "tokens", "once");
                if isempty(key), obj.note("WebSocket の握手ではありません"); return; end
                resp = "HTTP/1.1 101 Switching Protocols" + char([13 10]) + "Upgrade: websocket" + char([13 10]) + ...
                    "Connection: Upgrade" + char([13 10]) + "Sec-WebSocket-Accept: " + crs.Link.acceptKey(key(1)) + char([13 10 13 10]);
                write(s, uint8(char(resp)));
                obj.Shaken = true; obj.Connected = true;
                obj.note("WebSocket の握手が済みました");
            end
            [frames, obj.Buf] = crs.Link.parseFrames(obj.Buf);
            for f = frames
                switch f.opcode
                    case {0, 1}
                        obj.Frag = [obj.Frag, f.payload];
                        if f.fin, obj.onMessage(native2unicode(obj.Frag, "UTF-8")); obj.Frag = uint8([]); end
                    case 8, obj.Connected = false; obj.note("ゲームが閉じました");
                    case 9, obj.sendFrame(f.payload, 10);         % ping → pong
                end
            end
        end

        function onMessage(obj, txt)
            obj.Log(end+1) = string(txt);
            if numel(obj.Log) > obj.LogMax, obj.Log = obj.Log(end - obj.LogMax + 1:end); end
            try
                m = jsondecode(txt);
            catch
                obj.note("JSON でない: " + txt); return
            end
            if ~isfield(m, "header"), return; end
            h = m.header; body = struct(); if isfield(m, "body"), body = m.body; end
            purpose = ""; if isfield(h, "messagePurpose"), purpose = string(h.messagePurpose); end
            if purpose == "commandResponse" || purpose == "error"
                id = string(h.requestId);
                obj.Pending(obj.Pending == id) = [];
                obj.Responses{id} = body;
            elseif purpose == "event"
                ev = ""; if isfield(h, "eventName"), ev = string(h.eventName); elseif isfield(body, "eventName"), ev = string(body.eventName); end
                m.eventName = ev;
                obj.Queue{end+1} = m;                  % 処理は run の中で (受け取りの途中で命令を待たないよう)
            end
        end

        function dispatch(obj)
            while ~isempty(obj.Queue)
                m = obj.Queue{1}; obj.Queue(1) = [];
                evs = string({obj.Handlers.event});
                for hd = obj.Handlers(evs == m.eventName | evs == "*")
                    try
                        hd.fcn(obj, m);
                    catch e
                        warning("crs:link", "出来事 %s の処理でエラー: %s", m.eventName, e.message);
                    end
                end
            end
        end

        function waitAny(obj, timeout)
            n0 = numel(obj.Pending); t0 = tic;
            while numel(obj.Pending) >= n0 && toc(t0) < timeout, obj.poll(); end
            if numel(obj.Pending) >= n0, obj.Pending(1) = []; warning("crs:link", "返事が来ません (待つのをやめます)"); end
        end

        function send(obj, s)
            if ~obj.Connected, error("crs:link", "ゲームとつながっていません (/connect を打ってください)"); end
            obj.sendFrame(unicode2native(jsonencode(s), "UTF-8"), 1);
        end

        function sendFrame(obj, payload, opcode)
            write(obj.Server, crs.Link.frame(payload, opcode));
        end

        function h = header(~, purpose)
            u = lower(dec2hex(randi([0 15], 1, 32)))';
            id = string([u(1:8) '-' u(9:12) '-4' u(14:16) '-a' u(18:20) '-' u(21:32)]);
            h = struct(version=1, requestId=id, messagePurpose=purpose, messageType="commandRequest");
        end

        function note(obj, msg)
            if obj.Verbose, fprintf("crs.Link: %s\n", msg); end
        end

        function h = hostName(obj)
            h = obj.Address;
            if h == "0.0.0.0"
                h = "localhost";
                try
                    a = resolvehost(getenv("COMPUTERNAME") + getenv("HOSTNAME"), "address");
                    if strlength(string(a)) > 0, h = string(a); end
                catch
                end
            end
        end
    end
end
