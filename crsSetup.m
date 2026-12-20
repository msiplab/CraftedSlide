function crsSetup()
% CRSSETUP  CraftedSlide と、共通の部品 SlideCore (+slc) をパスに加える
%
%   crsSetup
%
%   SlideCore を探す順: このフォルダの SlideCore/ (配る写しに同梱) → 隣の ../SlideCore → 環境変数 SLIDECORE_ROOT。
%   見つけた SlideCore をパスの先頭に置く (AnimatedSlide の aslSetup と同じ考え)。

root = fileparts(mfilename("fullpath"));
if isdeployed, return; end
addpath(root);
cands = [fullfile(root, "SlideCore"), fullfile(fileparts(root), "SlideCore"), string(getenv("SLIDECORE_ROOT"))];
core = "";
for c = cands
    if strlength(c) > 0 && isfolder(fullfile(c, "+slc")), core = c; break; end
end
if core == ""
    error("crs:noSlideCore", "SlideCore が見つかりません。CraftedSlide の隣に SlideCore を clone するか、環境変数 SLIDECORE_ROOT を設定してください。");
end
addpath(core, "-begin");
fprintf("CraftedSlide %s / SlideCore %s (%s)\n", crs.version(), slc.version(), core);
end
