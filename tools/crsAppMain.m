function crsAppMain(varargin)
% CRSAPPMAIN  単独アプリ (tools/buildApp) の入口。CraftedSlideApp を開き、窓がすべて閉じるまで待つ
%
%   CraftedSlide                          % 前に使った設定で開く
%   CraftedSlide project.json             % 設定のファイルを開く
%   CraftedSlide --make project.json      % 窓を開かずに書き出して終わる (確かめ・一括の書き出し用)
%
%   画面の言語を変えるとアプリは窓を作り直すので、窓が 1 つも無くなるまで待つ。

args = string(varargin);
if numel(args) >= 2 && args(1) == "--make"
    try
        cfg = CraftedSlideApp.readConfig(args(2));
        out = crs.make(cfg, Progress=@(m) fprintf("%s\n", m));
        fprintf("mcworld: %s\nhtml: %s\n", out.mcworld, out.html);
    catch e
        fprintf(2, "%s\n", e.message);
        if isdeployed, exit(1); end
    end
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
