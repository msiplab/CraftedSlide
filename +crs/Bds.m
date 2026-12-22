classdef Bds < handle
    % BDS  統合版の公式サーバー (Bedrock Dedicated Server) を動かして、書き出したワールドを確かめる (開発・テスト用)
    %
    %   s = crs.Bds();                          % 既定の場所 (crs.Bds.defaultDir) のサーバー
    %   s.start(worldDir)                       % ワールドを写して起動し、"Server started" を待つ
    %   out = s.cmd("testforblock 0 100 0 stone_bricks")   % コマンドを送り、返ってきた行 (string の列)
    %   tf = s.found(out)                       % 「見つかった」「置いた」などの成功の返事か
    %   s.stop()
    %
    %   サーバーは RCON を持たないので、標準入力を名前つきパイプ (in.fifo) にしてコマンドを書き、run.log から返事を読む。
    %   待ち受けをこの PC に絞れないので、server.properties の allow-list=true (空の一覧 = 誰も入れない) を前提にする。
    %   場所は環境変数 CRS_BDS_DIR で変えられる。Linux だけ (Windows の bedrock_server.exe には未対応)。

    properties (SetAccess = private)
        Dir string
        World string = "crs-test"
        Pid double = NaN
        LogFile string
    end

    methods (Static)
        function d = defaultDir()
            d = string(getenv("CRS_BDS_DIR"));
            if strlength(d) == 0
                d = fullfile(string(getenv("HOME")), ".local", "share", "craftedslide", "bds", "1.26.30.5");
            end
        end

        function tf = available()
            d = crs.Bds.defaultDir();
            tf = isunix && ~ismac && isfile(fullfile(d, "bedrock_server"));
        end
    end

    methods
        function obj = Bds(dir)
            if nargin < 1, dir = crs.Bds.defaultDir(); end
            obj.Dir = string(dir);
            obj.LogFile = fullfile(obj.Dir, "run.log");
            if ~isfile(fullfile(obj.Dir, "bedrock_server")), error("crs:bds", "サーバーがありません: %s", obj.Dir); end
        end

        function start(obj, worldDir, timeout)
            if nargin < 3, timeout = 60; end
            obj.stop();
            w = fullfile(obj.Dir, "worlds", obj.World);
            if isfolder(w), rmdir(w, "s"); end
            copyfile(worldDir, w);
            props = fullfile(obj.Dir, "server.properties");
            t = readlines(props);
            t = regexprep(t, "^level-name=.*", "level-name=" + obj.World);
            t = regexprep(t, "^allow-list=.*", "allow-list=true");
            t = regexprep(t, "^content-log-console-output-enabled=.*", "content-log-console-output-enabled=true");
            writelines(t, props);
            fifo = fullfile(obj.Dir, "in.fifo");
            cmd = sprintf(['cd "%s" && rm -f in.fifo && mkfifo in.fifo && ' ...
                '(nohup sh -c ''exec 3<>in.fifo; LD_LIBRARY_PATH=. exec ./bedrock_server <&3'' > run.log 2>&1 & echo $!)'], obj.Dir);
            [st, out] = system(cmd);
            if st ~= 0, error("crs:bds", "サーバーを起動できません: %s", out); end
            obj.Pid = str2double(strtrim(out));
            t0 = tic;
            while toc(t0) < timeout
                if contains(obj.log(), "Server started"), return; end
                pause(0.5);
            end
            error("crs:bds", "サーバーが %d 秒で起動しません (%s)", timeout, fifo);
        end

        function out = cmd(obj, c, wait)
            % コマンドを送り、返事の行を返す (wait 秒待つ。既定 1)
            if nargin < 3, wait = 1; end
            % サーバーがもう無いと、名前つきパイプを書き込みで開く所で読む人を待って止まる (2026-12-22、MATLAB が 30 分止まった)
            if isnan(obj.Pid) || system(sprintf("kill -0 %d 2>/dev/null", obj.Pid)) ~= 0
                error("crs:bds", "サーバーが動いていません");
            end
            n0 = numel(splitlines(obj.log()));
            fid = fopen(fullfile(obj.Dir, "in.fifo"), "w"); fprintf(fid, "%s\n", c); fclose(fid);
            pause(wait);
            L = splitlines(obj.log());
            out = L(n0:end); out = out(strlength(strtrim(out)) > 0);
        end

        function t = log(obj)
            if isfile(obj.LogFile), t = string(fileread(obj.LogFile)); else, t = ""; end
        end

        function stop(obj)
            if isnan(obj.Pid), return; end
            try, obj.cmd("stop", 0.2); catch, end
            t0 = tic;
            while toc(t0) < 10
                [st, ~] = system(sprintf("kill -0 %d 2>/dev/null", obj.Pid));
                if st ~= 0, break; end
                pause(0.3);
            end
            system(sprintf("kill %d 2>/dev/null", obj.Pid));
            obj.Pid = NaN;
        end

        function delete(obj)
            obj.stop();
        end
    end

    methods (Static)
        function tf = found(out)
            % 「Successfully found」「Block placed」「Found …」など、成功の返事が入っているか
            tf = any(contains(out, ["Successfully found", "Found ", "Block placed", "blocks filled", "successfully"], IgnoreCase=true)) ...
                && ~any(contains(out, "ERROR"));
        end
    end
end
