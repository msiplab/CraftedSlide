function [S, T] = readScript(file, nSlides, workDir)
% READSCRIPT  台本 (.md) を読み、セリフ S と CraftedSlide の @ 行 T に分ける
%
%   [S, T] = crs.readScript("talk.md", nSlides, workDir)
%
%   S : slc.readScript の table (slide・text・textEn・rate・…)
%   T : table (slide, kind, pos, args)。kind は quiz / branch / goto / say / at / hint / art / theme / trophy / qr / correct
%   書き方は AnimatedSlide と同じ (# slide N の見出しの下にセリフ、@ 行は 1 行に 1 つ):
%     @quiz id=q1 q="1+1 は？" choices="1|2|3" answer=2
%     @branch on=q1 correct=next wrong=slide:4
%     @branch on=q1 c1=slide:5 c2=slide:6 c3=slide:7   … 選択肢ごとの行き先 (その場で正解・不正解を出さない)
%     @goto slide:2 [when=q1.wrong]          … 行き先: next / slide:N / end
%     @say …                                 … キャラクターがセリフの後に言う一言
%     @at place="中央図書館" | lat=37.86 lon=138.94 | x=120 z=40   … 地図のワールドで、このスライドの地点 (cfg.layout = "map")
%       (lat・lon は地理データの地図だけ。x・z はブロックの座標で、どの地図でも)
%       (name="正門" で地点の名前、room="MSIPLab" side=east で建物の東の入口から中の部屋へ入る地点に)
%     @hint "工学部の前の道を北へ"            … 地図のワールドで、この地点へ向かう人へのヒント
%     @art home                              … 飾りの絵 (cfg.artDir の home.png か home_featured.png)
%   @ 行を抜いた残りを workDir/script_filtered.md に書いて slc.readScript に渡す
%   (slc.readScript は知らない @ 行をセリフの本文に入れるため)。

arguments
    file (1, 1) string
    nSlides (1, 1) double
    workDir (1, 1) string = tempdir
end
kinds = ["quiz", "branch", "goto", "say", "at", "hint", "art", "theme", "trophy", "qr", "correct"];
lines = splitlines(slc.readText(file));
keep = true(size(lines));
k = 0;
rows = {};
for i = 1:numel(lines)
    ln = strtrim(lines(i));
    m = regexp(ln, '^#\s*slide\s+(\d+)', 'tokens', 'once', 'ignorecase');
    if ~isempty(m), k = str2double(m(1)); continue; end
    if startsWith(ln, "@")
        d = crs.parseDirective(ln);
        if ~isempty(d) && any(d.kind == kinds)
            keep(i) = false;
            if k >= 1, rows(end+1, :) = {k, d.kind, {d.pos}, {d.args}}; end %#ok<AGROW>
        end
    end
end
if isempty(rows)
    T = table(zeros(0, 1), strings(0, 1), cell(0, 1), cell(0, 1), VariableNames=["slide", "kind", "pos", "args"]);
else
    T = cell2table(rows, VariableNames=["slide", "kind", "pos", "args"]);
    T.kind = string(T.kind);
end
if ~isfolder(workDir), mkdir(workDir); end
filtered = fullfile(workDir, "script_filtered.md");
writelines(lines(keep), filtered, Encoding="UTF-8");
S = slc.readScript(filtered, nSlides);
end
