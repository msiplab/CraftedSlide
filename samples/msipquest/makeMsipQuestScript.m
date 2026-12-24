function md = makeMsipQuestScript(opts)
% MAKEMSIPQUESTSCRIPT  MSIP Quest の台本 (msipquest-ja.md) に、各回のセリフ・クイズ・行き先を差し込む
%
%   md = makeMsipQuestScript                  % samples/msipquest/msipquest-ja.md を書き直す
%   md = makeMsipQuestScript(Language="en")   % 英語版 msipquest-en.md を lectures/lNN-script-en.md から書き直す
%
%   各回 N (1〜13) の 7 枚 (スライド b = 2 + 7 (N - 1) から): 入口・要点 3 枚・クイズ・不正解の行き先 2 つ。
%   場所の行 (@at・@hint・@theme・@art・@goto) は台本のまま。セリフ・@quiz・@branch・@correct は
%   lectures/lNN-script.md (## entrance・k1・k2・k3・quiz・wrongX・wrongY・correct) から作る。
%   正解の知らせ (## correct) は次の回の入口の @correct に (入口の人が言う)。第 13 回の分はゴール (93) のセリフの頭に。
%   スライド (PDF) のページとスライドの番号は同じ (makeMsipQuestSlides が同じ順に並べる)。
%   ゴール (93) のセリフは、第 13 回の正解の知らせ + 台本のゴールの話 (日本語は「これで、」、英語は「You have now」から)。

arguments
    opts.Language (1, 1) string {mustBeMember(opts.Language, ["ja", "en"])} = "ja"
end
here = string(fileparts(mfilename("fullpath")));
md = fullfile(here, "msipquest-" + opts.Language + ".md");
sfx = ""; anchor = "これで、";                          % 各回のファイル (lNN-script.md / lNN-script-en.md) とゴールの話の始まり
if opts.Language == "en", sfx = "-en"; anchor = "You have now"; end
L = readlines(md, Encoding="UTF-8");
% スライドごとに分ける: S{k} = [セリフの行; 指示の行]
st = find(startsWith(L, "# slide ")); n = numel(st); S = cell(n, 1);
for k = 1:n
    e = numel(L); if k < n, e = st(k + 1) - 1; end
    S{k} = L(st(k) + 1:e);
end
if n ~= 93, error("msipquest:script", "台本のスライドが 93 枚ではありません (%d 枚)", n); end
prevCorrect = "";
for N = 1:13
    P = readParts(fullfile(here, "lectures", sprintf("l%02d-script%s.md", N, sfx)));
    b = 2 + 7 * (N - 1);
    fn = string(fieldnames(P))'; w = sort(str2double(extractAfter(fn(startsWith(fn, "wrong")), "wrong")));
    if numel(w) ~= 2, error("msipquest:script", "第 %d 回: ## wrongX が 2 つではありません", N); end
    q = P.quiz; qi = find(startsWith(q, "@quiz"));
    if numel(qi) ~= 1, error("msipquest:script", "第 %d 回: ## quiz に @quiz の行が 1 つではありません", N); end
    quiz = replace(q(qi), "@quiz ", sprintf("@quiz id=q%d ", N)); q(qi) = [];
    ans_ = str2double(regexp(quiz, "answer=(\d)", "tokens", "once"));
    dest = zeros(1, 3); dest(ans_) = b + 7; if N == 13, dest(ans_) = 93; end
    dest(w(1)) = b + 5; dest(w(2)) = b + 6;
    if any(dest == 0), error("msipquest:script", "第 %d 回: 答え (%d) と不正解 (%d・%d) が 3 つの選択肢に合いません", N, ans_, w); end
    S{b} = setText(S{b}, P.entrance, "@correct", prevCorrect);
    S{b + 1} = setText(S{b + 1}, P.k1); S{b + 2} = setText(S{b + 2}, P.k2); S{b + 3} = setText(S{b + 3}, P.k3);
    branch = sprintf("@branch on=q%d c1=slide:%d c2=slide:%d c3=slide:%d", N, dest);
    S{b + 4} = setText(S{b + 4}, strjoin(q, " "), ["@quiz", "@branch"], [quiz; branch]);
    S{b + 5} = setText(S{b + 5}, P.("wrong" + w(1))); S{b + 6} = setText(S{b + 6}, P.("wrong" + w(2)));
    prevCorrect = "@correct """ + P.correct + """";
end
% ゴール: 第 13 回の正解の知らせ + ゴールの話 (「これで、」から)
g = S{93}; t = g(1); P13 = extractBetween(prevCorrect, "@correct """, """");
ia = strfind(t, anchor);
if isempty(ia), error("msipquest:script", "ゴール (93) のセリフに「%s」がありません", anchor); end
S{93} = [P13 + " " + extractAfter(t, ia(1) - 1); g(2:end)];
out = strings(0, 1);
for k = 1:n, out = [out; "# slide " + k; S{k}]; end %#ok<AGROW>
writelines(out, md, Encoding="UTF-8");
fprintf("MSIP Quest の台本: %s\n", md);
end

function P = readParts(f)
% ## 見出しごとの文 (空行は除き、行は 1 つにつなぐ。@ の行は別の行のまま)
L = strtrim(readlines(f, Encoding="UTF-8")); P = struct(); key = "";
for ln = L'
    if startsWith(ln, "## "), key = strtrim(extractAfter(ln, 3)); P.(key) = strings(0, 1); continue; end
    if strlength(key) == 0 || strlength(ln) == 0, continue; end
    P.(key)(end+1, 1) = ln;
end
for f_ = string(fieldnames(P))'
    v = P.(f_); if f_ == "quiz", continue; end
    P.(f_) = strjoin(v(~startsWith(v, "@")), " ");
end
end

function s = setText(s, text, kinds, lines)
% 1 行目 (セリフ) を text に。kinds の指示の行を消して lines を足す
if nargin < 3, kinds = strings(0); lines = strings(0, 1); end
d = s(2:end); d = d(strlength(strtrim(d)) > 0);
if ~isempty(kinds), d = d(~startsWith(d, kinds + " ") & ~startsWith(d, "@correct ")); end
lines = lines(strlength(lines) > 0);
s = [text; d; lines(:); ""];
end
