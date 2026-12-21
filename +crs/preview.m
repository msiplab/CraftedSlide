function P = preview(world, outDir, opts)
% PREVIEW  書き出したワールドを Minecraft の代わりに MATLAB の中で動かして、確かめと絵を作る
%
%   P = crs.preview(world)                    % 確かめだけ (P.issues・P.routes)
%   P = crs.preview(world, outDir)            % 絵と index.html も outDir に書く
%   crs.preview(world, Show=true)             % 中を歩ける窓を開く (crs.previewWindow)
%
%   world: crs.exportWorld が書き出したフォルダ (info.worldDir) か .mcworld。ワールドは読むだけで変えない。
%   outDir に書くもの:
%     index.html        … 問題の一覧・行き先の表・絵 (ブラウザで開く)
%     plan.png          … 上から見た図 (部屋・NPC・最初に立つ所・ボタンの行き先)
%     roomK_view.png    … 部屋 K に着いたときの景色 (人の目の高さ)
%     roomK_wall.png    … 部屋 K に着いて向く壁の正面 (ブロックの絵を並べたもの)
%     dialog_<場面>.png … 会話の画面の近い絵
%     issues.csv        … 問題の一覧
%   P: world (crs.World)・issues・routes・files・ok (エラーが無いか)
%
%   本物の Minecraft の描き方ではなく近い絵。分かっている統合版の決まり (geometry の要る・関数がまるごと
%   読まれない・ticking area の 1 tick 遅れなど) は crs.World が真似て、問題として出す。

arguments
    world (1, 1) string
    outDir (1, 1) string = ""
    opts.Show (1, 1) logical = false
    opts.Ticks (1, 1) double = 200
    opts.Size (1, 2) double = [1280 720]
end
W = crs.World(world, Ticks=opts.Ticks);
P = struct(world=W, issues=W.Issues, routes=W.Routes, files=strings(0, 1), ok=~any(W.Issues.Level == "エラー"));
if strlength(outDir) > 0
    if ~isfolder(outDir), mkdir(outDir); end
    P.files = writeAll(W, outDir, opts);
end
if opts.Show, crs.previewWindow(W); end
end

function files = writeAll(W, d, opts)
files = strings(0, 1);
f = crs.Render.plan(W); c = onCleanup(@() close(f));
files(end+1) = fullfile(d, "plan.png"); exportgraphics(f, files(end), Resolution=110);
rooms = strings(0, 1);
for k = 1:numel(W.Rooms)
    v = crs.Render.snapshot(W, k, Size=opts.Size);
    [w, info] = crs.Render.front(W, k, 48);
    word = "部屋"; if W.Layout == "map", word = "地点"; end
    html = sprintf("<h3>%s %d</h3>", word, k);
    if ~isempty(v)
        files(end+1) = fullfile(d, sprintf("room%d_view.png", k)); imwrite(v, files(end)); %#ok<AGROW>
        html = html + sprintf("<figure><img src=""room%d_view.png"" width=""640""><figcaption>着いたときの景色</figcaption></figure>", k);
    end
    if ~isempty(w)
        files(end+1) = fullfile(d, sprintf("room%d_wall.png", k)); imwrite(w, files(end)); %#ok<AGROW>
        note = "向く壁 (" + info.facing + ") の正面";
        if ~info.verified, note = note + "。この向きの面の左右は統合版で確かめていません"; end
        html = html + sprintf("<figure><img src=""room%d_wall.png"" width=""400""><figcaption>%s</figcaption></figure>", k, esc(note));
    end
    tags = unique([W.Rooms(k).scene; W.Routes.Scene(W.Routes.Room == k)], "stable");
    for t = tags(strlength(tags) > 0)'
        g = crs.Render.dialog(W, t);
        files(end+1) = fullfile(d, "dialog_" + t + ".png"); exportgraphics(g, files(end), Resolution=80); close(g); %#ok<AGROW>
        html = html + sprintf("<figure><img src=""dialog_%s.png"" width=""480""><figcaption>会話 %s</figcaption></figure>", t, t);
    end
    rooms(end+1) = "<section>" + html + "</section>"; %#ok<AGROW>
end
writetable(W.Issues, fullfile(d, "issues.csv"), Encoding="UTF-8");
files(end+1) = fullfile(d, "issues.csv");
% index.html
I = W.Issues; R = W.Routes;
order = ["エラー", "注意", "情報"];
[~, o] = sort(arrayfun(@(l) find(order == l), I.Level)); I = I(o, :);
cls = dictionary(["エラー", "注意", "情報"], ["err", "warn", "info"]);
ih = strjoin(compose("<tr class=""%s""><td>%s</td><td>%s</td><td>%s</td></tr>", cls(I.Level), I.Level, esc(I.Where), esc(I.Message)), "");
word = "部屋"; if W.Layout == "map", word = "地点"; end
rh = strjoin(compose("<tr><td>%d</td><td>%s</td><td>［%s］</td><td>%s</td></tr>", R.Room, esc(R.Scene), esc(R.Button), esc(R.Action)), "");
ne = nnz(I.Level == "エラー"); nw = nnz(I.Level == "注意");
summary = sprintf("エラー %d・注意 %d", ne, nw);
html = ["<!DOCTYPE html><html lang=""ja""><head><meta charset=""utf-8""><title>" + esc(W.Name) + " のプレビュー</title>"
    "<style>body{font-family:'Noto Sans CJK JP',sans-serif;margin:2em;max-width:1400px}table{border-collapse:collapse;margin:1em 0}"
    "td,th{border:1px solid #ccc;padding:4px 8px;text-align:left}tr.err td{background:#fde2e1}tr.warn td{background:#fff4d6}"
    "tr.info td{color:#666}figure{display:inline-block;margin:0 1em 1em 0;vertical-align:top}figcaption{font-size:90%;color:#555}"
    "section{border-top:1px solid #ddd;margin-top:1em}</style></head><body>"
    "<h1>" + esc(W.Name) + " のプレビュー</h1>"
    "<p>CraftedSlide " + esc(crs.version()) + " が、書き出したワールドを MATLAB の中で動かして描いたものです。" + ...
    "本物の Minecraft の描き方ではなく近い絵です (標準のブロックは色と簡単な模様だけ、NPC は既定の姿の代わりの箱)。</p>"
    "<h2>問題 (" + summary + ")</h2><table><tr><th>種類</th><th>場所</th><th>内容</th></tr>" + ih + "</table>"
    "<h2>上から見た図</h2><img src=""plan.png"" style=""max-width:100%"">"
    "<h2>会話のボタンの行き先</h2><table><tr><th>" + word + "</th><th>場面</th><th>ボタン</th><th>すること</th></tr>" + rh + "</table>"
    "<h2>" + word + "</h2>" + strjoin(rooms, "")
    "</body></html>"];
files(end+1) = fullfile(d, "index.html");
writelines(html, files(end), Encoding="UTF-8");
end

function s = esc(s)
s = replace(string(s), ["&", "<", ">", """"], ["&amp;", "&lt;", "&gt;", "&quot;"]);
end
