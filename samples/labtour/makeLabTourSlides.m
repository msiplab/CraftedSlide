function pdf = makeLabTourSlides(opts)
% MAKELABTOURSLIDES  MSIP Lab ツアー (研究室紹介) のスライドを作る
%
%   pdf = makeLabTourSlides                 % samples/labtour/labtour-slides-ja.pdf (56 ページ)
%
%   ページ: 1 表紙、N 番目の建物 (N = 1〜9) は 2 + 6 (N - 1) から 入口・要点 2 枚 (stops/sNN.tex)・クイズ (台本の @quiz)・
%   不正解の解説 2 枚 (stops/sNN-wrong.tex)、56 ゴール (研究室への行き方と、ホームページの QR コード)。
%   ページの番号は台本 (labtour-ja.md) のスライドの番号と同じ。内容は研究室のホームページから (2026-12-23 に読んだもの。
%   2026-12-25 に最近の研究業績に合わせて 5〜7 つ目を組み替えた: 5 河川の水位を予測・6 データから方程式を見つける・7 共同研究のひろがり)。
%   体裁は tourslides.sty (MSIP Quest の questslides.sty をもとに。基調は緑 008855、図はロゴの三色)。
%   入口の絵はホームページのアイキャッチ (resources/msiplab-featured)。lualatex が無い所では、置いてある PDF を使う。

arguments
    opts.Language (1, 1) string {mustBeMember(opts.Language, ["ja"])} = "ja"
    opts.Compile (1, 1) logical = true
end
here = string(fileparts(mfilename("fullpath")));
md = fullfile(here, "labtour-" + opts.Language + ".md");
Q = struct("n", {}, "q", {}, "choices", {});
for ln = readlines(md, Encoding="UTF-8")'
    d = crs.parseDirective(ln);
    if ~isempty(d) && d.kind == "quiz"
        Q(end+1) = struct(n=numel(Q) + 1, q=string(d.args.q), choices=split(string(d.args.choices), "|")'); %#ok<AGROW>
    end
end
if numel(Q) ~= 9, error("labtour:quiz", "台本のクイズが 9 問ではありません (%d 問)", numel(Q)); end

root = "../..";                                         % tex からの相対 (lualatex は here で動かす。tex に手元の絶対パスを残さない)
logo = root + "/resources/logomsiplab.png";
qr = root + "/resources/qr/msiplab.png";
band = [
    "\begin{tikzpicture}[remember picture, overlay]\fill[questbase] (current page.south west) rectangle (current page.north east);"
    "\fill[msipgreen] ([yshift=10mm]current page.south west) rectangle ([yshift=12mm]current page.south east);"
    "\fill[msiporange] ([yshift=8mm]current page.south west) rectangle ([yshift=10mm]current page.south east);\end{tikzpicture}"];
t = [
    "% このファイルは samples/labtour/makeLabTourSlides.m が作る (手で直さない)。各所の中身は stops/sNN.tex・sNN-wrong.tex"
    "\documentclass[10pt]{beamer}"
    "\usepackage{tourslides}"
    "\graphicspath{{" + root + "/resources/msiplab-featured/}{figures/}}"
    "\begin{document}"
    "\begin{frame}[plain]"
    band
    "\vspace*{2mm}\begin{center}"
    "{\fontsize{34}{38}\selectfont\textbf{\textcolor{white}{MSIP Lab ツアー}}}\par\vspace{2mm}"
    "{\large\textcolor{white}{キャンパスを歩いて、研究室を知る}}\par\vspace{5mm}"
    "\colorbox{white}{\includegraphics[width=0.6\textwidth]{home_featured.png}}\par\vspace{5mm}"
    "{\small\textcolor{white}{正門 → 9 つの建物 → 工学部 A棟　｜　新潟大学 多次元信号・画像処理研究室}}"
    "\end{center}"
    "\end{frame}"
    ];
for i = 1:numel(Q)
    q = Q(i);
    t = [t
        sprintf("\\input{stops/s%02d.tex}", q.n)
        "\begin{frame}[t]{" + q.n + " つ目の建物　クイズ}"
        "\vspace{3mm}{\Large\textbf{" + esc(q.q) + "}}\par\vspace{3mm}"]; %#ok<AGROW>
    for c = 1:numel(q.choices)
        t(end+1, 1) = sprintf("\\choice{%d}{%s}", c, esc(q.choices(c))); %#ok<AGROW>
    end
    t = [t
        "\vfill\begin{beamercolorbox}[wd=\textwidth,sep=1.6mm,rounded=true]{takeaway}答えごとに行き先が変わる。行き先で正解かどうかが分かるよ\end{beamercolorbox}\vspace{3mm}"   % 下の帯との間をあける
        "\end{frame}"
        sprintf("\\input{stops/s%02d-wrong.tex}", q.n)]; %#ok<AGROW>
end
t = [t
    "\tourstop{9}{ゴール}"
    "\begin{frame}[plain]"
    band
    "\vspace*{1mm}\begin{center}"
    "{\fontsize{26}{30}\selectfont\textbf{\textcolor{white}{MSIP Lab へようこそ！}}}\par\vspace{4mm}"
    "\colorbox{white}{\includegraphics[height=24mm]{" + logo + "}}\hspace{8mm}\colorbox{white}{\includegraphics[height=24mm]{" + qr + "}}\par\vspace{4mm}"
    "{\textcolor{white}{工学部 A棟　｜　工学部 工学科 電子情報通信プログラム}}\par\vspace{2mm}"
    "{\textcolor{white}{JR 越後線「内野」駅、新潟交通バス「新大西門」が近く}}\par\vspace{2mm}"
    "{\small\textcolor{white}{研究室のホームページは QR コードから　｜　見学も歓迎}}"
    "\end{center}"
    "\end{frame}"
    "\end{document}"];
tex = fullfile(here, "labtour-slides-" + opts.Language + ".tex");
writelines(t, tex, Encoding="UTF-8");
pdf = fullfile(here, "labtour-slides-" + opts.Language + ".pdf");
if ~opts.Compile, return; end
old = cd(here); c = onCleanup(@() cd(old));
for k = 1:2                                             % 2 回 (総ページ数)
    [st, out] = system("lualatex -interaction=nonstopmode -halt-on-error labtour-slides-" + opts.Language + ".tex");
    if st ~= 0, error("labtour:tex", "lualatex が失敗しました:\n%s", extractAfter(string(out), max(0, strlength(string(out)) - 1500))); end
end
for e = [".aux", ".log", ".nav", ".out", ".snm", ".toc"]
    f = fullfile(here, "labtour-slides-" + opts.Language + e); if isfile(f), delete(f); end
end
fprintf("MSIP Lab ツアーのスライド: %s (%d ページ)\n", pdf, 6 * numel(Q) + 2);
T = crs.checkMargins(pdf);                              % 字や図が左右の余白に入ったページ
for i = 1:height(T), warning("labtour:margin", "%d ページの%sの余白に字や図が入っています", T.page(i), T.side(i)); end
end

function s = esc(s)
% LaTeX の特別な文字を、そのまま出るように
s = string(s);
s = replace(s, ["\", "{", "}", "&", "%", "$", "#", "_", "^", "~"], ...
    ["\textbackslash{}", "\{", "\}", "\&", "\%", "\$", "\#", "\_", "\^{}", "\~{}"]);
s = replace(s, "\textbackslash\{\}", "\textbackslash{}");
s = replace(s, ["−", "ℓ", "×"], ["\ensuremath{-}", "\ensuremath{\ell}", "\ensuremath{\times}"]);
end
