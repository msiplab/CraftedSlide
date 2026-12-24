function R = routes(T, n)
% ROUTES  部屋 (スライド) ごとの行き先を決める
%
%   R = crs.routes(T, n)      % T = crs.readScript の @ 行、n = スライドの数
%
%   R(k).next    : 「次へ」の行き先 (スライドの番号。0 = 終わり = ゴール)
%   R(k).quiz    : クイズ (struct: id・q・choices (string)・answer) か []
%   R(k).correct : 正解のときの行き先、R(k).wrong : 間違えたときの行き先 (クイズのときだけ)
%   R(k).dest    : 選択肢ごとの行き先 (1×選択肢の数。既定は正解 = correct、ほか = wrong)。@branch c1=… c2=… で選択肢ごとに書ける
%   R(k).says    : キャラクターがセリフの後に言う一言 (string の列)
%   R(k).msgs    : 台本の注意 (string の列)
%   R(k).at      : 地図の地点 (struct: place・lat・lon・x・z・name・room・side。無ければ [])。room があれば、地点は建物の入口で、
%                  入口の NPC と話すと建物の中の部屋 (room の名前) へ入る。side は入口の向き (east・west・south・north)、R(k).hint : この地点へのヒント ("" = 無し)
%   R(k).art     : 飾りの絵の名前 (@art home など。"" = 無し)。外の地点は板の上、建物の入口は門の上、建物の中・部屋は南の壁
%   R(k).correctText : 正解の知らせ (@correct "正解です！…")。地図のワールドでは建物の入口の人が言う (声も)。部屋のワールドではセリフの前に付ける
%   R(k).theme   : 部屋の雰囲気 (@theme ocean など。crs.themes の名前。"" = 既定の石)。地図のワールドでは建物ごと (どのスライドに書いてもよい)
%   R(k).trophy  : 金の博士の帽子 (@trophy。エンディング): struct (logo = 絵のファイル。"" = MSIP Lab のロゴ) か []。外の地点は板の上に、建物の部屋 (room=) は部屋の東の端に浮かぶ (部屋なら入るまで見えない)
%   R(k).qr      : QR コード (@qr msiplab url="https://…" label="…"): struct (name・url・label) か []。絵 (resources/qr/<name>.png。
%                  tools/makeQr で作る) を飾りの絵の場所に 4×4 ブロックで貼り、会話に url を開くボタン (統合版はチャットに url、ブラウザ版は新しいタブ)
%   行き先の書き方: next (次) / slide:N / end (終わり) / stay (この部屋に留まる)。
%   規則: @goto (when なし) があればそこ、無ければ次のスライド (最後のスライドの次は終わり)。
%   クイズの正解は @branch correct= か「次へ」の行き先、間違いは @branch wrong= → @goto when=<id>.wrong → stay (もう一度)。
%   @branch on=<id> c1=slide:N c2=slide:M … は選択肢ごとの行き先 (書かない選択肢は正解・間違いの行き先)。
%   答えたときは正解・不正解を出さず、選んだ答えと行き先だけを出す (行き先のセリフで分かる)。
%   ただし行き先がその場 (stay) なら「ざんねん」、終わり (end) なら「正解」を出す (exportWorld)。

R = repmat(struct(next=0, quiz=[], correct=0, wrong=0, dest=zeros(1, 0), art="", says=strings(0, 1), msgs=strings(0, 1), at=[], hint="", theme="", trophy=[], qr=[], correctText=""), n, 1);
for k = 1:n
    rows = T(T.slide == k, :);
    nx = k + 1; if nx > n, nx = 0; end
    for i = 1:height(rows)
        a = rows.args{i}; p = rows.pos{i};
        switch rows.kind(i)
            case "goto"
                if ~isfield(a, "when") && ~isempty(p)
                    [nx, ok] = target(p(1), k, nx, n);
                    if ~ok, R(k).msgs(end+1) = sprintf("スライド %d: @goto の行き先 %s が分かりません", k, p(1)); end
                end
            case "say"
                if isfield(a, "text") && strlength(a.text) > 0, R(k).says(end+1) = a.text; end
            case "at"
                R(k).at = struct(place=string(getf(a, "place", "")), lat=str2double(string(getf(a, "lat", "NaN"))), ...
                    lon=str2double(string(getf(a, "lon", "NaN"))), x=str2double(string(getf(a, "x", "NaN"))), z=str2double(string(getf(a, "z", "NaN"))), name=string(getf(a, "name", "")), ...
                    room=string(getf(a, "room", "")), side=lower(string(getf(a, "side", "east"))));
                if ~ismember(R(k).at.side, ["east", "west", "south", "north"])
                    R(k).msgs(end+1) = sprintf("スライド %d: @at の side は east・west・south・north のどれかです", k); R(k).at.side = "east";
                end
            case "art"
                if ~isempty(p), R(k).art = string(p(1)); else, R(k).art = string(getf(a, "name", "")); end
            case "correct"
                if ~isempty(p), R(k).correctText = strjoin(string(p), " "); else, R(k).correctText = string(getf(a, "text", "")); end
            case "theme"
                if ~isempty(p), v = string(p(1)); else, v = string(getf(a, "name", "")); end
                if ~ismember(lower(v), crs.themes().name)
                    R(k).msgs(end+1) = sprintf("スライド %d: @theme の「%s」はありません (%s)", k, v, strjoin(crs.themes().name, "・"));
                else
                    R(k).theme = lower(v);
                end
            case "qr"
                nm = string(getf(a, "name", "")); if ~isempty(p), nm = string(p(1)); end
                R(k).qr = struct(name=nm, url=string(getf(a, "url", "")), label=string(getf(a, "label", "")));
                if strlength(nm) == 0, R(k).msgs(end+1) = sprintf("スライド %d: @qr に絵の名前がありません (@qr msiplab url=…)", k); R(k).qr = []; end
            case "trophy"
                R(k).trophy = struct(logo=string(getf(a, "logo", "")));
            case "hint"
                R(k).hint = strjoin([p(:); string(getf(a, "text", ""))]', " "); R(k).hint = strtrim(R(k).hint);
        end
    end
    R(k).next = nx;
    q = rows(rows.kind == "quiz", :);
    if isempty(q), continue; end
    a = q.args{1};
    ch = strtrim(split(string(getf(a, "choices", "")), "|"));
    ch = ch(strlength(ch) > 0)';
    right = str2double(string(getf(a, "answer", "0")));
    if numel(ch) < 2 || numel(ch) > 6 || isnan(right) || right < 1 || right > numel(ch)
        R(k).msgs(end+1) = sprintf("スライド %d: クイズは choices を 2〜6 個 (| で区切る)、answer を正解の番号にしてください", k);
        continue
    end
    for c = ch                                          % 統合版の会話のボタンは、長い選択肢がはみ出す
        [w, lim] = choiceWidth(c);
        if w > lim, R(k).msgs(end+1) = sprintf("スライド %d: 選択肢「%s」が長く、統合版のボタンからはみ出すおそれがあります (幅 %d。全角なら 8 文字、英数字なら 20 文字まで)", k, c, w); end
    end
    id = string(getf(a, "id", "q" + k));
    R(k).quiz = struct(id=id, q=string(getf(a, "q", "")), choices=ch, answer=right);
    R(k).correct = nx; R(k).wrong = k;
    b = rows(rows.kind == "branch", :);
    for i = 1:height(b)
        ba = b.args{i};
        if isfield(ba, "on") && string(ba.on) ~= id, continue; end
        if isfield(ba, "correct"), R(k).correct = target(ba.correct, k, nx, n); end
        if isfield(ba, "wrong"), R(k).wrong = target(ba.wrong, k, nx, n); end
    end
    R(k).dest = repmat(R(k).wrong, 1, numel(ch)); R(k).dest(right) = R(k).correct;
    for i = 1:height(b)                              % 選択肢ごとの行き先 c1=… c6=…
        ba = b.args{i};
        if isfield(ba, "on") && string(ba.on) ~= id, continue; end
        for c = 1:numel(ch)
            f = sprintf("c%d", c);
            if isfield(ba, f), R(k).dest(c) = target(ba.(f), k, nx, n); end
        end
    end
    R(k).correct = R(k).dest(right);
    if ~any(b.kind == "branch")                      % @goto slide:N when=<id>.wrong
        g = rows(rows.kind == "goto", :);
        for i = 1:height(g)
            ga = g.args{i};
            if isfield(ga, "when") && string(ga.when) == id + ".wrong" && ~isempty(g.pos{i})
                R(k).wrong = target(g.pos{i}(1), k, nx, n);
            end
        end
        R(k).dest = repmat(R(k).wrong, 1, numel(ch)); R(k).dest(right) = R(k).correct;
    end
end
end

function [w, lim] = choiceWidth(c)
% 選択肢の幅: 全角 (かな・漢字・全角の記号) は 2、ほかは 1。全角を含むなら 16 まで、英数字だけなら 20 まで
u = double(char(c));
wide = (u >= 0x1100 & u <= 0x115F) | (u >= 0x2E80 & u <= 0xA4CF) | (u >= 0xAC00 & u <= 0xD7A3) | (u >= 0xF900 & u <= 0xFAFF) | (u >= 0xFE30 & u <= 0xFE4F) | (u >= 0xFF00 & u <= 0xFF60) | (u >= 0xFFE0 & u <= 0xFFE6);
w = numel(u) + nnz(wide);
if any(wide), lim = 16; else, lim = 20; end
end

function [t, ok] = target(s, k, nx, n)
s = lower(strtrim(string(s))); ok = true;
switch s
    case "next", t = nx;
    case "end", t = 0;
    case "stay", t = k;
    otherwise
        m = regexp(s, '^slide:(\d+)$', 'tokens', 'once');
        if isempty(m) || str2double(m(1)) < 1 || str2double(m(1)) > n, t = nx; ok = false;
        else, t = str2double(m(1));
        end
end
end

function v = getf(s, name, def)
if isfield(s, name), v = s.(name); else, v = def; end
end
