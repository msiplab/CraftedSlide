function [found, msg] = fontCheck(str)
% FONTCHECK  統合版の文字 (会話・ボタン・字幕・チャット) で正しく出ないおそれのある字を探す
%
%   [found, msg] = crs.fontCheck(str)   % str: 文字列 (配列でもよい)
%
%   found : 見つかった字 (string の行。無ければ空)
%   msg   : 注意の文の続き (「…は、統合版の文字で…」。無ければ "")
%
%   統合版のなめらかなフォントの置き換えの表 (font/smooth/remapping.dat) で、次の字は「前の字に重ねる記号」
%   (Unicode の結合文字 U+302A〜U+302F・U+3099・U+309A) の番号に置き換わる。そのため前の字の上に重なって描かれる。
%   ゲームの中で確かめたのは「術」(技術 → 「技」の上に「術」) だけで、ほかは表からの予想 (2026-12-24、統合版 1.26.71)。
%   「娘」は全角の空白 (U+3000) に置き換わるので、空白になるおそれ。
%   スライドの絵・名前の板の絵・声には影響しない。確かめ用のワールドは samples/fonttest の makeFontTest。
over = ["件", "决", "術", "卻", "衛", "眾", "務", "渡"];
blank = "娘";
s = strjoin(string(str(:))', " ");
f1 = over(arrayfun(@(c) contains(s, c), over)); f2 = blank(contains(s, blank));
found = [f1, f2]; msg = "";
if isempty(found), return; end
p = strings(1, 0);
if ~isempty(f1), p(end+1) = "「" + strjoin(f1, "・") + "」は前の字に重なって"; end
if ~isempty(f2), p(end+1) = "「" + f2 + "」は空白になって"; end
msg = strjoin(p, "、") + "表示されるおそれがあります (統合版の会話・ボタン・字幕の文字。言い換えるか、ひらがなに。スライドの絵と声には影響しません)";
end
