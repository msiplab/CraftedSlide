function pdf = makeMsipQuestSlides(opts)
% MAKEMSIPQUESTSLIDES  MSIP Quest のスライド (表紙・13 回分・エンディング) を作る
%
%   pdf = makeMsipQuestSlides                 % samples/msipquest/msipquest-slides-ja.pdf (93 ページ)
%   pdf = makeMsipQuestSlides(Language="en")  % 英語版 msipquest-slides-en.pdf (lectures/lNN-en.tex・lNN-wrong-en.tex、
%                                             % クイズは msipquest-en.md、決まった言葉は \usepackage[en]{questslides})
%
%   ページ: 1 表紙、第 N 回 (N = 1〜13) は 2 + 7 (N - 1) から 入口・要点 3 枚 (lectures/lNN.tex)・クイズ (台本の @quiz)・
%   不正解の解説 2 枚 (lectures/lNN-wrong.tex)、93 エンディング (金の博士の帽子と、研究室のホームページの QR コード)。
%   ページの番号は台本のスライドの番号と同じ。基調は緑 008855、図と強調はロゴの三色 (questslides.sty)。
%   クイズは台本 (msipquest-ja.md) の @quiz 行から取る (台本が 1 つの元)。回の名前は入口の @hint の「第 N 回「…」」(英語は「Lecture N, …:」) から。
%   .tex から PDF は lualatex (luatexja・beamer・tikz)。lualatex が無い所では、置いてある PDF を使う。

arguments
    opts.Language (1, 1) string {mustBeMember(opts.Language, ["ja", "en"])} = "ja"
    opts.Compile (1, 1) logical = true
end
here = string(fileparts(mfilename("fullpath")));
lang = opts.Language;
md = fullfile(here, "msipquest-" + lang + ".md");
sfx = ""; if lang == "en", sfx = "-en"; end              % 各回のファイル: lNN.tex / lNN-en.tex
% 決まった言葉 (表紙・クイズのページ・エンディング)。回の名前は入口の @hint から
if lang == "ja"
    W = struct(pkg="\usepackage{questslides}", sub="画像処理特論 13 回をめぐる冒険", ...
        route="正門 → 13 の建物 → 工学部 A棟 MSIPLab　｜　新潟大学 MSIP Lab", ...
        quiz="第 %d 回　クイズ", hintq="答えごとに行き先が変わる。行き先で正解かどうかが分かるよ", ...
        goal="ゴール", clear="MSIP Quest クリア！", cap="13 回分の画像処理を学びきったあなたへ、金の博士の帽子を", ...
        bye="研究室のホームページは QR コードから　｜　お疲れさまでした", hintre="第 (\d+) 回「([^」]+)」");
else
    W = struct(pkg="\usepackage[en]{questslides}", sub="An adventure through 13 lectures of image processing", ...
        route="Main Gate → 13 buildings → MSIPLab　|　MSIP Lab, Niigata University", ...
        quiz="Lecture %d: Quiz", hintq="Each answer leads to a different place. Go there to see if you were right", ...
        goal="Goal", clear="MSIP Quest Cleared!", cap="A golden doctoral cap for you, who learned all 13 lectures", ...
        bye="Visit our lab website from the QR code　|　Well done!", hintre="Lecture (\d+), ([^:]+):");
end
Q = struct("n", {}, "title", {}, "q", {}, "choices", {});
titles = strings(1, 13);
for ln = readlines(md, Encoding="UTF-8")'
    d = crs.parseDirective(ln);
    if isempty(d), continue; end
    if d.kind == "hint"
        h = strjoin([d.pos(:); string(getf(d.args, "text", ""))]', " ");
        m = regexp(h, W.hintre, "tokens", "once");
        if ~isempty(m), titles(str2double(m(1))) = m(2); end
    elseif d.kind == "quiz"
        Q(end+1) = struct(n=numel(Q) + 1, title="", q=string(d.args.q), choices=split(string(d.args.choices), "|")'); %#ok<AGROW>
    end
end
if numel(Q) ~= 13, error("msipquest:quiz", "台本のクイズが 13 問ではありません (%d 問)", numel(Q)); end

root = "../..";                                         % tex からの相対 (lualatex は here で動かす。tex に手元の絶対パスを残さない)
logo = root + "/resources/logomsiplab.png";
qr = root + "/resources/qr/msiplab.png";                % 研究室のホームページの QR コード (台本の @qr msiplab と同じ絵。tools/makeQr で作る)
t = [
    "% このファイルは samples/msipquest/makeMsipQuestSlides.m が作る (手で直さない)。各回の中身は lectures/lNN" + sfx + ".tex・lNN-wrong" + sfx + ".tex"
    "\documentclass[10pt]{beamer}"
    W.pkg
    "\begin{document}"
    "\begin{frame}[plain]"
    "\begin{tikzpicture}[remember picture, overlay]\fill[questbase] (current page.south west) rectangle (current page.north east);"
    "\fill[msipgreen] ([yshift=10mm]current page.south west) rectangle ([yshift=12mm]current page.south east);"
    "\fill[msiporange] ([yshift=8mm]current page.south west) rectangle ([yshift=10mm]current page.south east);\end{tikzpicture}"
    "\vspace*{2mm}\begin{center}"
    "{\fontsize{34}{38}\selectfont\textbf{\textcolor{white}{MSIP Quest}}}\par\vspace{2mm}"
    "{\large\textcolor{white}{" + W.sub + "}}\par\vspace{5mm}"
    "\colorbox{white}{\includegraphics[height=26mm]{" + logo + "}}\par\vspace{5mm}"   % 金の博士の帽子は最後 (ゴール) だけに見せる
    "{\small\textcolor{white}{" + W.route + "}}"
    "\end{center}"
    "\end{frame}"
    ];
for i = 1:numel(Q)
    q = Q(i);
    t = [t
        sprintf("\\input{lectures/l%02d%s.tex}", q.n, sfx)
        "\begin{frame}[t]{" + sprintf(W.quiz, q.n) + "}"
        "\vspace{1mm}{\Large\textbf{" + esc(q.q) + "}}\par\vspace{3mm}"]; %#ok<AGROW>
    for c = 1:numel(q.choices)
        t(end+1, 1) = sprintf("\\choice{%d}{%s}", c, esc(q.choices(c))); %#ok<AGROW>
    end
    t = [t
        "\vfill\begin{beamercolorbox}[wd=\textwidth,sep=1.6mm,rounded=true]{takeaway}" + W.hintq + "\end{beamercolorbox}\vspace{3mm}"   % 下の帯との間をあける
        "\end{frame}"
        sprintf("\\input{lectures/l%02d-wrong%s.tex}", q.n, sfx)]; %#ok<AGROW>
end
t = [t
    "\questlecture{13}{" + W.goal + "}"
    "\begin{frame}[plain]"
    "\begin{tikzpicture}[remember picture, overlay]\fill[questbase] (current page.south west) rectangle (current page.north east);"
    "\fill[msipgreen] ([yshift=10mm]current page.south west) rectangle ([yshift=12mm]current page.south east);"
    "\fill[msiporange] ([yshift=8mm]current page.south west) rectangle ([yshift=10mm]current page.south east);\end{tikzpicture}"
    "\vspace*{1mm}\begin{center}"
    "{\fontsize{28}{32}\selectfont\textbf{\textcolor{white}{" + W.clear + "}}}\par\vspace{4mm}"
    "\goldcap{0.95}{" + logo + "}\hspace{10mm}\raisebox{6mm}{\colorbox{white}{\includegraphics[height=24mm]{" + qr + "}}}\par\vspace{4mm}"
    "{\textcolor{white}{" + W.cap + "}}\par\vspace{2mm}"
    "{\small\textcolor{white}{" + W.bye + "}}"
    "\end{center}"
    "\end{frame}"
    "\end{document}"];
tex = fullfile(here, "msipquest-slides-" + lang + ".tex");
writelines(t, tex, Encoding="UTF-8");
pdf = fullfile(here, "msipquest-slides-" + lang + ".pdf");
if ~opts.Compile, return; end
old = cd(here); c = onCleanup(@() cd(old));
for k = 1:2                                             % 2 回 (総ページ数)
    [st, out] = system("lualatex -interaction=nonstopmode -halt-on-error msipquest-slides-" + opts.Language + ".tex");
    if st ~= 0, error("msipquest:tex", "lualatex が失敗しました:\n%s", extractAfter(string(out), max(0, strlength(string(out)) - 1500))); end
end
for e = [".aux", ".log", ".nav", ".out", ".snm", ".toc"]
    f = fullfile(here, "msipquest-slides-" + lang + e); if isfile(f), delete(f); end
end
fprintf("MSIP Quest のスライド: %s (%d ページ)\n", pdf, 7 * numel(Q) + 2);
T = crs.checkMargins(pdf);                              % 字や図が左右の余白に入ったページ
for i = 1:height(T), warning("msipquest:margin", "%d ページの%sの余白に字や図が入っています", T.page(i), T.side(i)); end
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
