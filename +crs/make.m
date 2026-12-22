function out = make(cfg, opts)
% MAKE  設定 cfg からワールド (.mcworld) を書き出し、cfg.html ならブラウザ版 (.html) も書く (アプリの［書き出す］)
%
%   out = crs.make(cfg)
%   out = crs.make(cfg, Progress=@(msg) disp(msg))
%
%   書き出す先は cfg.outDir (空なら台本の隣の <台本の名前>_out)。
%   out: mcworld・html (書かなければ "")・info (crs.exportWorld の info)・outDir

arguments
    cfg (1, 1) struct
    opts.Progress = []
end
say = @(m) []; if ~isempty(opts.Progress), say = opts.Progress; end
cfg = crs.normConfig(cfg);
if strlength(cfg.scriptFile) == 0 || ~isfile(cfg.scriptFile), error("crs:make", crs.tr("台本 (.md) がありません: %s"), cfg.scriptFile); end
pdfs = cfg.pdfFile(strlength(cfg.pdfFile) > 0);
if isempty(pdfs), error("crs:make", crs.tr("PDF を選んでください。")); end
for p = pdfs, if ~isfile(p), error("crs:make", crs.tr("PDF がありません: %s"), p); end, end
d = cfg.outDir;
if strlength(d) == 0
    [sd, nm] = fileparts(cfg.scriptFile); d = fullfile(sd, nm + "_out");
end
say(crs.tr("ワールドを書き出しています…"));
[mcworld, info] = crs.exportWorld(cfg, d);
out = struct(mcworld=string(mcworld), html="", info=info, outDir=string(d));
if cfg.html
    say(crs.tr("ブラウザ版 (HTML) を書いています…"));
    out.html = crs.exportHtml(info.worldDir, replace(out.mcworld, ".mcworld", ".html"), Lang=cfg.language);
end
end
