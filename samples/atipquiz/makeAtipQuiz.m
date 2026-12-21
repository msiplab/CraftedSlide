function [pdf, idx] = makeAtipQuiz(opts)
% MAKEATIPQUIZ  画像処理特論 (AtipSlides) の全部の回のクイズだけを集めたスライド (クイズ集) を作る
%
%   [pdf, idx] = makeAtipQuiz                      % 日本語: samples/atipquiz/atip-quiz-ja.pdf
%   makeAtipQuiz(Language="en")                    % 英語: atip-quiz-en.pdf
%
%   クイズは各回の台本 (samples/atipNN/atipNN-<言葉>.md) の @quiz 行から取る (台本が 1 つの元。クイズ集に書き写さない)。
%   1 ページ目は表紙、クイズ 1 問 = 1 ページ (問題と 3 つの選択肢。答えはワールドでミッピーに話しかけて選ぶ)、最後に答えの一覧。
%   idx: 回 (lecture)・問題の id・ページ (page) の表。atip-quiz-<言葉>.csv にも書く (各回のワールドの cfg.pages に使う)。
%   .tex から PDF は lualatex (luatexja・beamer)。lualatex が無い所 (Windows など) では、置いてある PDF と CSV を使う。

arguments
    opts.Language (1, 1) string {mustBeMember(opts.Language, ["ja", "en"])} = "ja"
    opts.Compile (1, 1) logical = true
end
lang = opts.Language;
here = string(fileparts(mfilename("fullpath")));
sdir = fullfile(here, "..");
Q = struct("lecture", {}, "id", {}, "q", {}, "choices", {}, "answer", {});
for L = 0:13
    f = fullfile(sdir, sprintf("atip%02d", L), sprintf("atip%02d-%s.md", L, lang));
    if ~isfile(f), continue; end
    for ln = readlines(f, Encoding="UTF-8")'
        d = crs.parseDirective(ln);
        if isempty(d) || d.kind ~= "quiz", continue; end
        a = d.args;
        Q(end+1) = struct(lecture=L, id=string(a.id), q=string(a.q), choices=split(string(a.choices), "|")', ...
            answer=str2double(a.answer)); %#ok<AGROW>
    end
end
if isempty(Q), error("atipquiz:none", "クイズのある台本がありません (samples/atipNN/atipNN-%s.md)", lang); end

% --- 言葉 ---
if lang == "ja"
    W = struct(title="画像処理特論 クイズ集", sub="CraftedSlide の各回のクイズ", lec="第 %d 回", quiz="問題 %d", ...
        foot="ミッピーに話しかけて答えを選び、その行き先へ行ってみよう", ans="答え", ansRow="第 %d 回 問題 %d: %d. %s");
else
    W = struct(title="Advanced Topics in Image Processing: Quizzes", sub="The quizzes of each CraftedSlide lecture", ...
        lec="Lecture %d", quiz="Quiz %d", foot="Talk to Mippy, choose an answer, and go to its place", ans="Answers", ...
        ansRow="Lecture %d, Quiz %d: %d. %s");
end

% --- .tex ---
mippy = replace(fullfile(here, "..", "..", "resources", "mippy", "mippy.png"), "\", "/");
t = [
    "% このファイルは samples/atipquiz/makeAtipQuiz.m が台本から作る (手で直さない)"
    "\documentclass[10pt]{beamer}"
    "\usepackage{luatexja}"
    "\renewcommand{\kanjifamilydefault}{\gtdefault}"
    "\usepackage{graphicx}"
    "\definecolor{atipgreen}{HTML}{007B4A}"
    "\definecolor{msipblue}{HTML}{2E75B6}"
    "\definecolor{msipink}{HTML}{1F2A37}"
    "\setbeamertemplate{navigation symbols}{}"
    "\setbeamercolor{normal text}{fg=msipink}"
    "\setbeamercolor{frametitle}{bg=atipgreen,fg=white}"
    "\setbeamertemplate{frametitle}{\begin{beamercolorbox}[wd=\paperwidth,ht=9mm,dp=3mm,leftskip=4mm]{frametitle}\usebeamerfont{frametitle}\insertframetitle\end{beamercolorbox}}"
    "\setbeamertemplate{footline}{\begin{beamercolorbox}[wd=\paperwidth,ht=4mm,dp=1.5mm,leftskip=4mm,rightskip=4mm]{frametitle}\scriptsize " + esc(W.title) + "\hfill\insertframenumber\,/\,\inserttotalframenumber\end{beamercolorbox}}"
    "\newcommand{\choice}[2]{\begin{beamercolorbox}[wd=0.78\textwidth,sep=2.2mm,rounded=true]{choice}\large\textbf{\textcolor{msipblue}{#1.}}\quad #2\end{beamercolorbox}\vspace{1.6mm}}"
    "\setbeamercolor{choice}{bg=msipblue!10,fg=msipink}"
    "\begin{document}"
    "\begin{frame}[plain]"
    "\vspace*{10mm}\begin{center}"
    "\begin{beamercolorbox}[wd=0.9\textwidth,sep=4mm,center,rounded=true]{frametitle}\Large\textbf{" + esc(W.title) + "}\end{beamercolorbox}"
    "\vspace{4mm}{\large " + esc(W.sub) + "}\par\vspace{4mm}"
    "\includegraphics[height=28mm]{" + mippy + "}\par\vspace{2mm}"
    "{\small 新潟大学 MSIPLab}"
    "\end{center}"
    "\end{frame}"
    ];
page = 1; idx = table('Size', [0 3], 'VariableTypes', ["double", "string", "double"], 'VariableNames', ["lecture", "id", "page"]);
for i = 1:numel(Q)
    q = Q(i); num = nnz([Q(1:i).lecture] == q.lecture);
    page = page + 1; idx(end+1, :) = {q.lecture, q.id, page}; %#ok<AGROW>
    t = [t
        "\begin{frame}[t]{" + esc(sprintf(W.lec, q.lecture)) + "\quad " + esc(sprintf(W.quiz, num)) + "}"
        "\vspace{3mm}{\Large\textbf{" + esc(q.q) + "}}\par\vspace{5mm}"]; %#ok<AGROW>
    for c = 1:numel(q.choices)
        t(end+1, 1) = sprintf("\\choice{%d}{%s}", c, esc(q.choices(c))); %#ok<AGROW>
    end
    t = [t
        "\vfill\begin{flushright}{\small " + esc(W.foot) + "}\quad\raisebox{-3mm}{\includegraphics[height=12mm]{" + mippy + "}}\end{flushright}"
        "\end{frame}"]; %#ok<AGROW>
end
t = [t; "\begin{frame}[t]{" + esc(W.ans) + "}"; "\vspace{3mm}"];
for i = 1:numel(Q)
    q = Q(i); num = nnz([Q(1:i).lecture] == q.lecture);
    t(end+1, 1) = esc(sprintf(W.ansRow, q.lecture, num, q.answer, q.choices(q.answer))) + "\par"; %#ok<AGROW>
end
t = [t; "\end{frame}"; "\end{document}"];
tex = fullfile(here, "atip-quiz-" + lang + ".tex");
writelines(t, tex, Encoding="UTF-8");
writetable(idx, fullfile(here, "atip-quiz-" + lang + ".csv"), Encoding="UTF-8");
pdf = fullfile(here, "atip-quiz-" + lang + ".pdf");
if ~opts.Compile, return; end
old = cd(here); c = onCleanup(@() cd(old));
for k = 1:2                                             % 2 回 (総ページ数)
    [st, out] = system("lualatex -interaction=nonstopmode -halt-on-error atip-quiz-" + lang + ".tex");
    if st ~= 0, error("atipquiz:tex", "lualatex が失敗しました:\n%s", extractAfter(string(out), strlength(string(out)) - 1500)); end
end
for e = [".aux", ".log", ".nav", ".out", ".snm", ".toc"]
    f = fullfile(here, "atip-quiz-" + lang + e); if isfile(f), delete(f); end
end
fprintf("クイズ集: %s (%d 問、%d ページ)\n", pdf, numel(Q), page + 1);
end

function s = esc(s)
% LaTeX の特別な文字を、そのまま出るように
s = string(s);
s = replace(s, ["\", "{", "}", "&", "%", "$", "#", "_", "^", "~"], ...
    ["\textbackslash{}", "\{", "\}", "\&", "\%", "\$", "\#", "\_", "\^{}", "\~{}"]);
s = replace(s, "\textbackslash\{\}", "\textbackslash{}");
s = replace(s, ["−", "ℓ"], ["\ensuremath{-}", "\ensuremath{\ell}"]);   % 和文の文字として空きが入らないよう、数式の記号に
end
