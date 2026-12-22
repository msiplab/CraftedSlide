function pdf = makeMsipQuestSlides(opts)
% MAKEMSIPQUESTSLIDES  MSIP Quest の特別なスライド (表紙・13 問のクイズ・エンディング) を台本から作る
%
%   pdf = makeMsipQuestSlides                 % samples/msipquest/msipquest-slides-ja.pdf
%
%   ページ: 1 表紙、1 + N 第 N 回のクイズ (N = 1〜13。台本の @quiz の順)、15 エンディング (金の博士の帽子と、研究室のホームページの QR コード)。
%   クイズは台本 (msipquest-ja.md) の @quiz 行から取る (台本が 1 つの元)。回の名前は入口の @hint の「第 N 回「…」」から。
%   .tex から PDF は lualatex (luatexja・beamer・tikz)。lualatex が無い所では、置いてある PDF を使う。

arguments
    opts.Language (1, 1) string {mustBeMember(opts.Language, ["ja"])} = "ja"
    opts.Compile (1, 1) logical = true
end
here = string(fileparts(mfilename("fullpath")));
md = fullfile(here, "msipquest-" + opts.Language + ".md");
Q = struct("n", {}, "title", {}, "q", {}, "choices", {});
titles = strings(1, 13);
for ln = readlines(md, Encoding="UTF-8")'
    d = crs.parseDirective(ln);
    if isempty(d), continue; end
    if d.kind == "hint"
        h = strjoin([d.pos(:); string(getf(d.args, "text", ""))]', " ");
        m = regexp(h, "第 (\d+) 回「([^」]+)」", "tokens", "once");
        if ~isempty(m), titles(str2double(m(1))) = m(2); end
    elseif d.kind == "quiz"
        Q(end+1) = struct(n=numel(Q) + 1, title="", q=string(d.args.q), choices=split(string(d.args.choices), "|")'); %#ok<AGROW>
    end
end
if numel(Q) ~= 13, error("msipquest:quiz", "台本のクイズが 13 問ではありません (%d 問)", numel(Q)); end

root = replace(fullfile(here, "..", ".."), "\", "/");
mippy = root + "/resources/mippy/mippy.png"; logo = root + "/resources/logomsiplab.png";
qr = root + "/resources/qr/msiplab.png";                % 研究室のホームページの QR コード (台本の @qr msiplab と同じ絵。tools/makeQr で作る)
t = [
    "% このファイルは samples/msipquest/makeMsipQuestSlides.m が台本から作る (手で直さない)"
    "\documentclass[10pt]{beamer}"
    "\usepackage{luatexja}"
    "\renewcommand{\kanjifamilydefault}{\gtdefault}"
    "\usepackage{graphicx}"
    "\usepackage{tikz}"
    "\definecolor{questgold}{HTML}{E8B923}"
    "\definecolor{questdeep}{HTML}{1F2A37}"
    "\definecolor{msipblue}{HTML}{2E75B6}"
    "\definecolor{atipgreen}{HTML}{007B4A}"
    "\setbeamertemplate{navigation symbols}{}"
    "\setbeamercolor{normal text}{fg=questdeep}"
    "\setbeamercolor{frametitle}{bg=questdeep,fg=questgold}"
    "\setbeamertemplate{frametitle}{\begin{beamercolorbox}[wd=\paperwidth,ht=9mm,dp=3mm,leftskip=4mm]{frametitle}\usebeamerfont{frametitle}\insertframetitle\end{beamercolorbox}}"
    "\setbeamertemplate{footline}{\begin{beamercolorbox}[wd=\paperwidth,ht=4mm,dp=1.5mm,leftskip=4mm,rightskip=4mm]{frametitle}\scriptsize MSIP Quest\hfill\insertframenumber\,/\,\inserttotalframenumber\end{beamercolorbox}}"
    "\setbeamercolor{choice}{bg=questgold!18,fg=questdeep}"
    "\newcommand{\choice}[2]{\begin{beamercolorbox}[wd=0.78\textwidth,sep=2.2mm,rounded=true]{choice}\large\textbf{\textcolor{msipblue}{#1.}}\quad #2\end{beamercolorbox}\vspace{1.6mm}}"
    "% 金の博士の帽子 (ワールドの @trophy と同じ形: 胴にロゴ、上に板、房)"
    "\newcommand{\goldcap}[1]{\begin{tikzpicture}[scale=#1]"
    "  \fill[questgold!80!black] (-1.3,0) rectangle (1.3,1.2);"
    "  \node at (0,0.6) {\includegraphics[width=#1\dimexpr 2.1cm\relax]{" + logo + "}};"
    "  \fill[questgold] (0,2.0) -- (2.6,1.35) -- (0,0.7) -- (-2.6,1.35) -- cycle;"
    "  \draw[questgold!60!black, line width=0.6pt] (0,2.0) -- (2.6,1.35) -- (0,0.7) -- (-2.6,1.35) -- cycle;"
    "  \fill[questgold!60!black] (0,1.35) circle (0.12);"
    "  \draw[questgold!70!black, line width=1.6pt] (0,1.35) -- (1.9,1.1) -- (1.9,0.1);"
    "  \fill[questgold!70!black] (1.75,-0.25) rectangle (2.05,0.15);"
    "\end{tikzpicture}}"
    "\begin{document}"
    "\begin{frame}[plain]"
    "\begin{tikzpicture}[remember picture, overlay]\fill[questdeep] (current page.south west) rectangle (current page.north east);\end{tikzpicture}"
    "\vspace*{4mm}\begin{center}"
    "{\fontsize{34}{38}\selectfont\textbf{\textcolor{questgold}{MSIP Quest}}}\par\vspace{2mm}"
    "{\large\textcolor{white}{画像処理特論 13 回をめぐる冒険}}\par\vspace{4mm}"
    "\goldcap{0.75}\hspace{8mm}\raisebox{2mm}{\includegraphics[height=24mm]{" + mippy + "}}\par\vspace{3mm}"
    "{\small\textcolor{white}{正門 → 13 の建物 → 工学部 A棟 MSIPLab　｜　新潟大学 MSIP Lab}}"
    "\end{center}"
    "\end{frame}"
    ];
for i = 1:numel(Q)
    q = Q(i);
    t = [t
        "\begin{frame}[t]{第 " + q.n + " 回「" + esc(titles(q.n)) + "」\quad クイズ}"
        "\vspace{3mm}{\Large\textbf{" + esc(q.q) + "}}\par\vspace{5mm}"]; %#ok<AGROW>
    for c = 1:numel(q.choices)
        t(end+1, 1) = sprintf("\\choice{%d}{%s}", c, esc(q.choices(c))); %#ok<AGROW>
    end
    t = [t
        "\vfill\begin{flushright}{\small ミッピーに話しかけて答えを選び、その行き先へ行ってみよう}\quad\raisebox{-3mm}{\includegraphics[height=12mm]{" + mippy + "}}\end{flushright}"
        "\end{frame}"]; %#ok<AGROW>
end
t = [t
    "\begin{frame}[plain]"
    "\begin{tikzpicture}[remember picture, overlay]\fill[questdeep] (current page.south west) rectangle (current page.north east);\end{tikzpicture}"
    "\vspace*{3mm}\begin{center}"
    "{\fontsize{28}{32}\selectfont\textbf{\textcolor{questgold}{MSIP Quest クリア！}}}\par\vspace{4mm}"
    "\goldcap{1.0}\hspace{10mm}\raisebox{6mm}{\includegraphics[height=26mm]{" + qr + "}}\par\vspace{4mm}"
    "{\textcolor{white}{13 回分の画像処理を学びきったあなたへ、金の博士の帽子を}}\par\vspace{2mm}"
    "{\small\textcolor{white}{研究室のホームページは QR コードから　｜　お疲れさまでした}}"
    "\end{center}"
    "\end{frame}"
    "\end{document}"];
tex = fullfile(here, "msipquest-slides-" + opts.Language + ".tex");
writelines(t, tex, Encoding="UTF-8");
pdf = fullfile(here, "msipquest-slides-" + opts.Language + ".pdf");
if ~opts.Compile, return; end
old = cd(here); c = onCleanup(@() cd(old));
for k = 1:2                                             % 2 回 (総ページ数)
    [st, out] = system("lualatex -interaction=nonstopmode -halt-on-error msipquest-slides-" + opts.Language + ".tex");
    if st ~= 0, error("msipquest:tex", "lualatex が失敗しました:\n%s", extractAfter(string(out), max(0, strlength(string(out)) - 1500))); end
end
for e = [".aux", ".log", ".nav", ".out", ".snm", ".toc"]
    f = fullfile(here, "msipquest-slides-" + opts.Language + e); if isfile(f), delete(f); end
end
fprintf("MSIP Quest のスライド: %s (%d ページ)\n", pdf, numel(Q) + 2);
end

function s = esc(s)
% LaTeX の特別な文字を、そのまま出るように
s = string(s);
s = replace(s, ["\", "{", "}", "&", "%", "$", "#", "_", "^", "~"], ...
    ["\textbackslash{}", "\{", "\}", "\&", "\%", "\$", "\#", "\_", "\^{}", "\~{}"]);
s = replace(s, "\textbackslash\{\}", "\textbackslash{}");
s = replace(s, ["−", "ℓ", "×"], ["\ensuremath{-}", "\ensuremath{\ell}", "\ensuremath{\times}"]);
end

function v = getf(s, name, def)
if isstruct(s) && isfield(s, name), v = s.(name); else, v = def; end
end
