classdef MockGame < handle
    % MOCKGAME  テスト用: Minecraft の /connect のふりをする WebSocket のクライアント (tcpclient)
    %
    %   g = MockGame(port);      % つなぎ、握手する
    %   g.say("!hello");         % チャットの出来事 (PlayerMessage) を送る (subscribe されていれば)
    %   g.Commands               % 届いた命令 (commandLine)
    %   命令にはすぐ statusCode 0 で返事をする。querytarget には Pos の位置を返す。

    properties
        C = []
        Commands string = strings(0, 1)
        Subs string = strings(0, 1)
        Shaken logical = false
        Accept string = ""
        Pos double = [10 70 -5]
    end
    properties (Access = private)
        Buf uint8 = uint8([])
        Key string = ""
    end

    methods
        function obj = MockGame(port)
            obj.C = tcpclient("127.0.0.1", port, Timeout=5);
            configureCallback(obj.C, "byte", 1, @(c, ~) obj.onBytes(c));
            obj.Key = string(matlab.net.base64encode(uint8(randi([0 255], 1, 16))));
            nl = char([13 10]);
            req = "GET / HTTP/1.1" + nl + "Host: 127.0.0.1:" + port + nl + "Upgrade: websocket" + nl + "Connection: Upgrade" + nl + ...
                "Sec-WebSocket-Key: " + obj.Key + nl + "Sec-WebSocket-Version: 13" + nl + nl;
            write(obj.C, uint8(char(req)));                % 握手の返事は crs.Link が poll したときに来る
        end

        function delete(obj)
            obj.C = [];
        end

        function say(obj, msg, sender)
            if nargin < 3, sender = "Steve"; end
            if ~any(obj.Subs == "PlayerMessage"), return; end
            obj.sendJson(struct(header=struct(version=1, requestId="00000000-0000-0000-0000-000000000000", ...
                messagePurpose="event", eventName="PlayerMessage"), body=struct(message=string(msg), sender=string(sender), type="chat")));
        end

        function pump(obj)
            % 届いたバイトを読む (crs.Link が待っている間に PollHook から呼ぶ。コールバックの中ではコールバックが動かないため)
            if ~isempty(obj.C) && obj.C.NumBytesAvailable > 0, obj.onBytes(obj.C); end
        end

        function ok = expectedAccept(obj)
            ok = obj.Accept == crs.Link.acceptKey(obj.Key);
        end
    end

    methods (Access = private)
        function onBytes(obj, c)
            if c.NumBytesAvailable == 0, return; end
            obj.Buf = [obj.Buf, read(c, c.NumBytesAvailable, "uint8")];
            if ~obj.Shaken
                txt = char(obj.Buf); e = strfind(txt, sprintf('\r\n\r\n'));
                if isempty(e), return; end
                head = string(txt(1:e(1) - 1)); obj.Buf = obj.Buf(e(1) + 4:end);
                a = regexp(head, "(?im)^Sec-WebSocket-Accept:\s*(\S+)", "tokens", "once");
                if ~isempty(a), obj.Accept = a(1); end
                obj.Shaken = startsWith(head, "HTTP/1.1 101");
            end
            [frames, obj.Buf] = crs.Link.parseFrames(obj.Buf);
            for f = frames
                if f.opcode ~= 1, continue; end
                m = jsondecode(native2unicode(f.payload, "UTF-8"));
                switch m.header.messagePurpose
                    case "subscribe", obj.Subs(end+1) = string(m.body.eventName);
                    case "commandRequest"
                        cl = string(m.body.commandLine); obj.Commands(end+1) = cl;
                        body = struct(statusCode=0, statusMessage="ok");
                        if startsWith(cl, "querytarget")
                            body.details = jsonencode({struct(position=struct(x=obj.Pos(1), y=obj.Pos(2) + 1.62, z=obj.Pos(3)), yRot=0, dimension=0, id=1, uniqueId="-1")});
                        end
                        obj.sendJson(struct(header=struct(version=1, requestId=string(m.header.requestId), ...
                            messagePurpose="commandResponse"), body=body));
                end
            end
        end

        function sendJson(obj, s)
            write(obj.C, crs.Link.frame(unicode2native(jsonencode(s), "UTF-8"), 1, true));
        end
    end
end
