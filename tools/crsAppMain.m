function crsAppMain(varargin)
% CRSAPPMAIN  単独アプリ (tools/buildApp) の入口。CraftedSlideApp を開き、窓がすべて閉じるまで待つ
%
%   CraftedSlide                          % 前に使った設定で開く
%   CraftedSlide project.json             % 設定のファイルを開く
%   CraftedSlide --make project.json      % 窓を開かずに書き出して終わる (確かめ・一括の書き出し用)。
%                                         % 進み具合は project.make.log にも書く。終わりのコードは 0 (できた)・1 (エラー)
%
%   画面の言語を変えるとアプリは窓を作り直すので、窓が 1 つも無くなるまで待つ。

args = string(varargin);
if numel(args) >= 2 && args(1) == "--make"
    % Windows の exe は窓のアプリなので、コンソールに字が出ない。同じ中身を設定のファイルの隣の <名前>.make.log にも書く
    [pd, pn] = fileparts(args(2)); logf = fullfile(pd, pn + ".make.log");
    fid = fopen(logf, "w", "n", "UTF-8"); c = onCleanup(@() closeLog(fid));
    say = @(fd, m) sayBoth(fd, fid, m);
    code = 0;
    try
        cfg = CraftedSlideApp.readConfig(args(2));
        out = crs.make(cfg, Progress=@(m) say(1, m));
        say(1, "mcworld: " + out.mcworld); say(1, "html: " + out.html);
    catch e
        say(2, "エラー: " + e.message); code = 1;
    end
    clear c
    if isdeployed, exit(code); end
    return
end
app = CraftedSlideApp(varargin{:}); %#ok<NASGU>
if ~isdeployed, return; end
while true
    f = findall(groot, "Type", "figure");
    if isempty(f), break; end
    waitfor(f(1));
end
end

function sayBoth(fd, fid, m)
fprintf(fd, "%s\n", m);
if fid > 0, fprintf(fid, "%s  %s\n", string(datetime("now", Format="HH:mm:ss")), m); end
end

function closeLog(fid)
if fid > 0, fclose(fid); end
end
