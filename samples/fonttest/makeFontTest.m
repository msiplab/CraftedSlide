function [cfg, mcworld, info] = makeFontTest(opts)
% MAKEFONTTEST  確かめ用: 統合版の文字で重なる字 (件・術・衛・務・渡) を、会話・ボタン・字幕・チャットに出す小さいワールド
%
%   [cfg, mcworld, info] = makeFontTest          % samples/fonttest/fonttest_out/FontTest.mcworld
%   makeFontTest(Dir=tempdir)                    % 別の場所に作る
%
%   見る所 (統合版・Minecraft Education で):
%     1 正門     … 会話の文 (条件・技術・衛星・業務・渡す と、比べる言葉 決まる・技法・条約・娘)
%     2 技術の広場 … 行き先の字幕 (title) とチャットのヒント (tellraw)、クイズの問いとボタン (条件・技術・衛星)
%     3 業務の広場 … クイズのボタン (業務・渡す・娘・決まる。娘と決まるは比べる言葉)
%     4 衛星の広場 … 会話の文をもう一度 (1 字ずつ、前に「あ」を置いて)
%   スライドの絵 (板) の字は絵なので、正しい形の見本になる。声は付けない。
%   統合版 (Windows) の会話の画面で確かめた結果 (2026-12-26): 件・術・務は前の字に重なり、衛・渡はすぐ前の「、」に重なる。
%   「娘」は正しく出た (空白になると見込んだが、ならなかった)。ボタン・字幕・チャット・Minecraft Education は確かめていない。
%   書き出すときに出る「…前の字に重なって表示されます」の注意は、この見本ではわざと出している (crs.fontCheck)。
%   地図は生成の地図 (架空のキャンパス。インターネットも Mapping Toolbox も要らない)。

arguments
    opts.Dir (1, 1) string = ""
end
here = string(fileparts(mfilename("fullpath")));
d = opts.Dir; if strlength(d) == 0, d = here; end
if ~isfolder(d), mkdir(d); end
pdf = fullfile(d, "fonttest.pdf"); md = fullfile(d, "fonttest.md");
words = ["条件", "技術", "衛星", "業務", "渡す", "娘"];
makePdf(pdf, words);
writelines([
    "# slide 1"
    "文字の確かめです。条件、技術、衛星、業務、渡す、娘。比べる言葉は、決まる、技法、条約。板の字と同じに見えますか。"
    "@at place=""正門"" name=""正門"""
    ""
    "# slide 2"
    "ここは技術の広場です。問いとボタンの字を見てください。"
    "@at place=""1号館"" name=""技術の広場"""
    "@hint ""ヒントの字: 条件・技術・衛星・業務・渡す・娘"""
    "@quiz id=q1 q=""条件・技術・衛星のうち、読めないものは？"" choices=""条件|技術|衛星"" answer=1"
    "@branch on=q1 c1=slide:3 c2=slide:3 c3=slide:3"
    ""
    "# slide 3"
    "ここは業務の広場です。ボタンの字を見てください。"
    "@at place=""2号館"" name=""業務の広場"""
    "@hint ""ヒントの字: 業務を渡す娘"""
    "@quiz id=q2 q=""業務・渡す・娘・決まるのうち、読めないものは？"" choices=""業務|渡す|娘|決まる"" answer=1"
    "@branch on=q2 c1=slide:4 c2=slide:4 c3=slide:4 c4=slide:4"
    ""
    "# slide 4"
    "ここは衛星の広場です。1 字ずつ、前に「あ」を置きます。あ件、あ術、あ衛、あ務、あ渡、あ娘、あ決。おしまいです。"
    "@at place=""3号館"" name=""衛星の広場"""
    "@hint ""ヒントの字: あ件 あ術 あ衛 あ務 あ渡 あ娘 あ決"""], md, Encoding="UTF-8");
cfg = crs.defaultConfig();
cfg.pdfFile = pdf; cfg.scriptFile = md; cfg.title = "FontTest"; cfg.language = "ja";
cfg.layout = "map"; cfg.mapSource = "generated"; cfg.mapSeed = 1; cfg.mapSize = [200 120];
cfg.speech = false;
[mcworld, info] = crs.exportWorld(cfg, fullfile(d, "fonttest_out"));
for m = info.msgs', fprintf("  注意: %s\n", m); end
fprintf("ワールド: %s (%d 地点)\n", mcworld, info.n);
end

function makePdf(pdf, words)
% 板の絵: 正しい形の見本 (絵なので統合版のフォントを通らない)
titles = ["1 正門: 会話の文", "2 技術の広場: 字幕・ヒント・ボタン", "3 業務の広場: ボタン", "4 衛星の広場: 1 字ずつ"];
bodies = {[strjoin(words, "・"), "比べる言葉: 決まる・技法・条約"], ["条件・技術・衛星", "ボタンとチャットのヒントを見る"], ...
    ["業務・渡す・娘・決まる", "ボタンとチャットのヒントを見る"], ["あ件 あ術 あ衛 あ務 あ渡 あ娘 あ決", "会話の文と比べる"]};
if isfile(pdf), delete(pdf); end
for k = 1:numel(titles)
    f = figure(Visible="off", Units="pixels", Position=[100 100 800 600], Color="w");
    ax = axes(f, Position=[0 0 1 1], Visible="off"); xlim(ax, [0 1]); ylim(ax, [0 1]);
    rectangle(ax, Position=[0 0 1 1], FaceColor="w", EdgeColor="none");   % ページいっぱいの白 (無いと exportgraphics が字の下の端でページを切り、板で下の行が切れて見えた)
    rectangle(ax, Position=[0 0.82 1 0.18], FaceColor=[0 0.53 0.33], EdgeColor="none");
    text(ax, 0.05, 0.91, titles(k), FontSize=24, FontWeight="bold", Color="w", Interpreter="none");
    for i = 1:numel(bodies{k})
        text(ax, 0.06, 0.60 - 0.2 * (i - 1), bodies{k}(i), FontSize=26, Interpreter="none");
    end
    exportgraphics(f, pdf, ContentType="vector", Append=k > 1);
    close(f);
end
end
