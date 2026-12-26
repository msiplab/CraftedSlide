function [found, msg] = fontCheck(str)
% FONTCHECK  統合版の文字 (会話・ボタン・字幕・チャット) で前の字に重なる字を探す
%
%   [found, msg] = crs.fontCheck(str)   % str: 文字列 (配列でもよい)
%
%   found : 見つかった字 (string の行。無ければ空)
%   msg   : 注意の文の続き (「…は、統合版の文字で…」。無ければ "")
%
%   統合版のなめらかなフォントの置き換えの表 (font/smooth/remapping.dat) で、次の字は「前の字に重ねる記号」
%   (Unicode の結合文字 U+302A〜U+302F・U+3099・U+309A) の番号に置き換わる。そのため前の字の上に重なって描かれる。
%   件・術・衛・務・渡 は、統合版 (Windows) の会話の画面で重なることを確かめた (2026-12-26。件・術・務は前の漢字に、
%   衛・渡はすぐ前の「、」に重なった。ボタン・字幕・チャット・Minecraft Education は確かめていない)。
%   决・卻・眾 (日本語ではふつう使わない字) は表からの予想で、確かめていない。
%   「娘」は表では全角の空白 (U+3000) に置き換わるが、会話の画面では正しく出たので、注意に含めない。
%   スライドの絵・名前の板の絵・声には影響しない。確かめ用のワールドは samples/fonttest の makeFontTest。
seen = ["件", "術", "衛", "務", "渡"];            % 会話の画面で確かめた字
guess = ["决", "卻", "眾"];                        % 表からの予想
s = strjoin(string(str(:))', " ");
f1 = seen(arrayfun(@(c) contains(s, c), seen)); f2 = guess(arrayfun(@(c) contains(s, c), guess));
found = [f1, f2]; msg = "";
if isempty(found), return; end
p = strings(1, 0);
if ~isempty(f1), p(end+1) = "「" + strjoin(f1, "・") + "」は前の字に重なって表示されます"; end
if ~isempty(f2), p(end+1) = "「" + strjoin(f2, "・") + "」は前の字に重なって表示されるおそれがあります"; end
msg = strjoin(p, "、") + " (統合版の会話・ボタン・字幕の文字。言い換えるか、ひらがなに。スライドの絵と声には影響しません)";
end
