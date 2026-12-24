function cfg = normConfig(cfg)
% NORMCONFIG  設定の形をそろえる (project.json から読んだもの・画面から作ったもの)
%
%   cfg = crs.normConfig(cfg)
%   足りない項目は既定値で埋め、文字は string、PDF は string の行 (いくつでも)、数の組は行ベクトルにする。

d = crs.defaultConfig();
for f = string(fieldnames(d))'
    if ~isfield(cfg, f), cfg.(f) = d.(f); end
end
cfg.pdfFile = reshape(string(cfg.pdfFile), 1, []);
if iscell(cfg.pdfFile), cfg.pdfFile = string(cfg.pdfFile); end
for f = ["scriptFile", "dictFile", "title", "outDir", "artDir", "mapCache", "ollamaUrl", "mapSource", "mapFile", "language", "layout", "npcName", "npcModel", "ffmpeg", "pdftoppm", "converter", "ttsEngine", "voice", "ojtVoice", "kokoroVoice", "ttsCommand"]
    if isfield(cfg, f)
        v = cfg.(f); if isempty(v), v = ""; end
        cfg.(f) = string(v);
    end
end
cfg.pages = reshape(double(cfg.pages), 1, []);
cfg.mapCenter = reshape(double(cfg.mapCenter), 1, []);
cfg.mapSize = reshape(double(cfg.mapSize), 1, []);
cfg.mapSeed = double(cfg.mapSeed); cfg.mapRemap = logical(cfg.mapRemap);
cfg.localOnly = logical(cfg.localOnly);
cfg.speech = logical(cfg.speech); cfg.html = logical(cfg.html);
end
