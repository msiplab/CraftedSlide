function s = ui(key, lang, varargin)
% UI  ワールドの中に出す言葉 (ボタン・title・ヒント) を、言葉 (cfg.language) に合わせて返す
%
%   s = crs.ui("next", "en")                 % "Next"
%   s = crs.ui("hint", "ja", 名前, 方角, …)  % sprintf の書式に引数を入れる
%
%   lang: "ja" (日本語、既定) / "en" (英語)。知らない言葉は日本語。

arguments
    key (1, 1) string
    lang (1, 1) string = "ja"
end
arguments (Repeating)
    varargin
end
persistent T
if isempty(T)
    T = dictionary();
    add = @(k, ja, en) [k, ja, en];
    rows = [
        add("toQuiz", "問題へ", "To the quiz")
        add("next", "次へ", "Next")
        add("goal", "ゴール！", "Goal!")
        add("restart", "最初から", "Start over")
        add("again", "もう一度聞く", "Listen again")
        add("correct", "正解！", "Correct!")
        add("wrong", "ざんねん", "Not quite")
        add("clear", "クリア！", "Cleared!")
        add("toFirst", "最初の地点へ", "Back to the start")
        add("quizAgain", "もう一度問題へ", "Try the quiz again")
        add("firstTalk", "最初の話", "First talk")
        add("thinkAgain", "もう一度考えよう", "Think again")
        add("nextPlace", "次は「%s」へ", "Next: %s")
        add("hint", "次は「%s」へ。ここから%sへ 約 %d ブロック (約 %d m)。広場は x %d、z %d (画面の左上の座標)。", ...
            "Next: %s. Go %s about %d blocks (about %d m). The plaza is at x %d, z %d (coordinates at the top left).")
        add("hintRoom", "建物の入口の人に話しかけると、%s に入れます。", " Talk to the person at the entrance to enter %s.")
        add("dirs", "東|南東|南|南西|西|北西|北|北東", "east|southeast|south|southwest|west|northwest|north|northeast")
        add("entrance", "%s 入口", "%s entrance")
        add("doorText", "「%s」の入口です。%s に入りますか？", "This is the entrance of %s. Enter %s?")
        add("enter", "%s に入る", "Enter %s")
        add("placeRoom", "%s の %s", "%s, %s")
        add("sep", "、", ", ")
        add("space", "", " ")
        add("npc", "ミッピー", "Mippy")
        add("guide", "ガイド", "Guide")
        add("credits", "地図の出典", "Map credits")
        add("website", "ホームページへ", "Visit the website")
        add("chose", "「%s」を選んだ", "You chose: %s")
        add("walkRight", "→ 右のスライドへ歩こう", "→ Walk to the next slide on the right")
        add("walkLeft", "← 左のスライドへ歩こう", "← Walk to the slide on the left")
        add("walkRoom", "→ 右の入口から「%s」へ", "→ Go through the door on the right to %s")
        add("walkRoomLeft", "← 左の入口から「%s」へ", "← Go through the door on the left to %s")
        add("controls", "（操作: W・A・S・D で歩く、スペースで跳ぶ、人に向かって右クリック (タッチは長押し) で話す）", ...
            "(Controls: W/A/S/D to walk, Space to jump, right-click a person to talk (long-press on touch).)")
        ];
    for i = 1:size(rows, 1)
        T(rows(i, 1)) = {rows(i, 2:3)};
    end
end
if ~isKey(T, key), error("crs:ui", "知らない言葉の鍵: %s", key); end
v = T{key};
s = v(1); if lang == "en", s = v(2); end
if ~isempty(varargin), s = string(sprintf(s, varargin{:})); end
end
