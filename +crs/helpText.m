function md = helpText(texFile)
% HELPTEXT  マニュアル (LaTeX) を、ヘルプ・アシスト (slc.helpIndex) が読める Markdown の文にする
%
%   md = crs.helpText()                                   % docs/manual/craftedslide-manual.tex
%   md = crs.helpText("craftedslide-manual.tex")          % string の列 (1 行ずつ)
%
%   \section → ##、\subsection → ###、\paragraph → 太字。\code・\ui・\textbf などは中身だけ (\ui は［］で囲む)。
%   \ref は節の見出しに。表は「 | 」で区切った行 (見出しの行の下に |---|)、Verbatim は ``` の中、絵 (includegraphics・tikzpicture) は抜く。
%   できた文は resources/help-ja.md (tools/makeHelpText で書く。単独アプリにも入る)。

arguments
    texFile (1, 1) string = fullfile(crs.root(), "docs", "manual", "craftedslide-manual.tex")
end
L = readlines(texFile, Encoding="UTF-8");
b = find(contains(L, "\begin{document}"), 1); e = find(contains(L, "\end{document}"), 1, "last");
if isempty(b), b = 0; end
if isempty(e), e = numel(L) + 1; end
L = L(b + 1:e - 1);
% \label → 見出し (\ref を置き換えるため)
lab = dictionary(string.empty, string.empty);
for i = 1:numel(L)
    t = regexp(L(i), '\\(?:sub)*section\*?\{(.*?)\}\s*\\label\{([^}]*)\}', "tokens", "once");
    if ~isempty(t), lab(t(2)) = clean(t(1), lab); end
end
md = strings(0, 1); inVerb = false; skip = 0;
for i = 1:numel(L)
    s = L(i);
    if skip > 0                                          % tikzpicture などの中
        if contains(s, "\end{tikzpicture}"), skip = 0; end
        continue
    end
    if contains(s, "\begin{tikzpicture}"), skip = 1; continue; end
    if inVerb
        if contains(s, "\end{Verbatim}") || contains(s, "\end{verbatim}"), md(end+1) = "```"; inVerb = false; %#ok<AGROW>
        else, md(end+1) = s; %#ok<AGROW>
        end
        continue
    end
    if contains(s, "\begin{Verbatim}") || contains(s, "\begin{verbatim}"), md(end+1) = "```"; inVerb = true; continue; end %#ok<AGROW>
    s = regexprep(s, '(?<!\\)%.*$', '');                 % コメント
    if strlength(strtrim(s)) == 0, md(end+1) = ""; continue; end %#ok<AGROW>
    t = regexp(s, '^\s*\\section\*?\{(.*?)\}', "tokens", "once");
    if ~isempty(t), md(end+1) = "## " + clean(t(1), lab); continue; end %#ok<AGROW>
    t = regexp(s, '^\s*\\subsection\*?\{(.*?)\}', "tokens", "once");
    if ~isempty(t), md(end+1) = "### " + clean(t(1), lab); continue; end %#ok<AGROW>
    if regexp(s, '^\s*\\(includegraphics|toprule|midrule|bottomrule|clearpage|tableofcontents|maketitle|thispagestyle|centering)', "once"), continue; end
    t = regexp(s, '^\s*\\begin\{(warn|tip|note)\}\{(.*?)\}', "tokens", "once");
    if ~isempty(t), md(end+1) = "**" + clean(t(2), lab) + "**"; continue; end %#ok<AGROW>
    if regexp(s, '^\s*\\begin\{(tabularx|tabular|longtable)\}', "once"), continue; end   % 表の列の決め (入れ子の括弧)
    if regexp(s, '^\s*\\(begin|end)\{', "once")
        s = regexprep(s, '\\(begin|end)\{[^}]*\}(\{[^}]*\})*(\[[^\]]*\])?', '');
        if strlength(strtrim(s)) == 0, continue; end
    end
    s = regexprep(s, '^\s*\\paragraph\{(.*?)\}', '**$1** ');
    s = regexprep(s, '^\s*\\item\[(.*?)\]', '- $1: ');
    s = regexprep(s, '^\s*\\item\s*', '- ');
    isRow = contains(s, " & ") && endsWith(strtrim(s), "\\");
    s = clean(s, lab);
    if isRow, s = "| " + strjoin(strtrim(split(s, " & ")), " | ") + " |"; end
    md(end+1) = strtrim(s); %#ok<AGROW>
    % 見出しの行 (次が \midrule) の下に区切りの行。これで見出しの行だと分かる (検索だけのヘルプで各行に見出しを付ける)
    if isRow && i < numel(L) && contains(L(i + 1), "\midrule")
        md(end+1) = "|" + join(repmat("---", 1, numel(split(s, " | "))), "|") + "|"; %#ok<AGROW>
    end
end
% 空行を 1 つに
keep = true(size(md));
for i = 2:numel(md), keep(i) = ~(md(i) == "" && md(i - 1) == ""); end
md = md(keep); md = md(:);
end

function s = clean(s, lab)
% 行の中の命令をはずす
s = string(s);
for k = 1:3
    s = regexprep(s, '\\ui\{([^{}]*)\}', '［$1］');
    s = regexprep(s, '\\(code|textbf|texttt|emph|textit|url|small|large|mbox|textsf)\{([^{}]*)\}', '$2');
    s = regexprep(s, '\\textcolor\{[^}]*\}\{([^{}]*)\}', '$1');
    s = regexprep(s, '\\multicolumn\{\d+\}\{[^}]*\}\{([^{}]*)\}', '$1');
end
refs = regexp(s, '\\ref\{([^}]*)\}', "tokens");
for r = 1:numel(refs)
    nm = refs{r}(1); v = "";
    if isKey(lab, nm), v = "「" + lab(nm) + "」"; end
    s = replace(s, "\ref{" + nm + "}", v);
end
s = regexprep(s, '\\label\{[^}]*\}', '');
s = regexprep(s, '\\\\(\[[^\]]*\])?', '');                   % 改行 (\\[3mm] も)
s = replace(s, ["\textbackslash ", "\textbackslash"], char(57344));   % 後で \ に戻す (残りの命令と間違えないよう)
s = regexprep(s, '~(?!/)', ' ');
s = replace(s, ["\_", "\%", "\&", "\#", "\$", "\{", "\}", "\quad", "\newline", "\,"], ["_", "%", "&", "#", "$", "{", "}", " ", " ", " "]);
s = regexprep(s, '\\(raggedright|arraybackslash|noindent|centering|small|footnotesize|large|hfill|par)\b', '');
s = regexprep(s, '\\[a-zA-Z]+\*?(\[[^\]]*\])?', '');   % 残りの命令
s = replace(s, ["{", "}"], ["", ""]);
s = regexprep(s, '\s+', ' ');
s = replace(s, char(57344), "\");
end
