function f = previewWindow(W, opts)
% PREVIEWWINDOW  crs.World (中で動かしたワールド) の中を歩いて、NPC と話し、ボタンで部屋を移る窓
%
%   f = crs.previewWindow(crs.World(worldDir))
%   crs.preview(worldDir, Show=true)           % 同じ
%
%   キー: W・S 前・後ろ、A・D 左・右 (Shift を押しながらだと 4 倍。地図は 1 ブロック、部屋は 0.5 ブロックずつ)、
%         ← → 向きを変える、↑ ↓ 見上げる・見下ろす、
%         T 近くの NPC と話す、1〜9 その部屋へ飛ぶ、Esc 会話を閉じる
%   会話のボタンを押すと、ボタンの命令 (/tp・/dialogue open・/title・/playsound) を crs.World が動かす。
%   声 (.ogg) は鳴らせるときに鳴らす。
%   窓の様子は f.UserData (pos・room・scene・events) と、ベースのワークスペースの crsPreview に残る
%   (MATLAB から読める。events は「話した」「押した」などの記録)。

arguments
    W crs.World
    opts.T (1, 1) double = 64                 % ブロック 1 面の絵の画素 (スライドの字が読める大きさ)
    opts.Fov (1, 1) double = 60
end
font = crs.Render.Font;
f = figure(Name="CraftedSlide プレビュー: " + W.Name, NumberTitle="off", Color=[0.55 0.75 0.95], MenuBar="none", ...
    ToolBar="none", Units="pixels", Position=[80 60 1280 820]);
ax = axes(f, Units="normalized", Position=[0 0.27 1 0.73]);
st = uicontrol(f, Style="text", Units="normalized", Position=[0 0.965 1 0.035], FontName=font, FontSize=10, ...
    HorizontalAlignment="left", BackgroundColor=[0.1 0.1 0.1], ForegroundColor=[0.9 0.9 0.9], String="描いています…");
ttl = uicontrol(f, Style="text", Units="normalized", Position=[0.25 0.275 0.5 0.075], FontName=font, FontSize=18, ...
    FontWeight="bold", BackgroundColor=[0.2 0.2 0.2], ForegroundColor=[1 1 0.6], Visible="off", String="");   % 景色の下の端 (スライドを隠さない)
pnl = uipanel(f, Units="normalized", Position=[0 0 1 0.27], BackgroundColor=[0.15 0.15 0.15], BorderType="none");
txt = uicontrol(pnl, Style="text", Units="normalized", Position=[0.015 0.05 0.55 0.9], BackgroundColor=[0.15 0.15 0.15], ...
    ForegroundColor="w", FontSize=13, HorizontalAlignment="left", FontName=font, String="");
btn = gobjects(1, 6);
for i = 1:6
    btn(i) = uicontrol(pnl, Style="pushbutton", Units="normalized", Position=[0.6 0.98 - 0.16 * i 0.38 0.14], ...
        FontName=font, FontSize=12, Visible="off", Callback=@(~, ~) press(i), KeyPressFcn=@onKey);
end
f.KeyPressFcn = @onKey;
drawnow;
if W.Layout == "map", crs.Render.scene(ax, W, [], opts.T, 8); else, crs.Render.scene(ax, W, [], opts.T); end
[fh, fidx] = crs.Render.fences(ax, W);
crs.Render.npcs(ax, W);
S = struct(pos=W.Player.pos, yaw=0, pitch=0, room=0, scene="", events=strings(0, 1), hintFrom=numel(W.Chat));   % hintFrom: これより後のチャットをヒントに出す
setLook(W.Player.look);
crs.Render.camera(ax, S.pos, lookPoint(), opts.Fov);
closeDialog();
update();
assignin("base", "crsPreview", struct(figure=f, world=W));

    function setLook(look)
        if any(isnan(look)), return; end
        d = look - (S.pos + [0 crs.World.EyeHeight 0]);
        S.yaw = atan2(d(3), d(1)); S.pitch = atan2(d(2), hypot(d(1), d(3)));
    end

    function p = lookPoint()
        p = S.pos + [0 crs.World.EyeHeight 0] + 5 * [cos(S.pitch) * cos(S.yaw), sin(S.pitch), cos(S.pitch) * sin(S.yaw)];
    end

    function update()
        L = lookPoint();
        W.setPlayer(S.pos, L);
        campos(ax, crs.Render.toM(S.pos + [0 crs.World.EyeHeight 0])); camtarget(ax, crs.Render.toM(L));
        S.room = W.roomAt(S.pos);
        word = "部屋"; if W.Layout == "map", word = "地点"; end
        r = word + "の外"; if S.room > 0, r = sprintf("%s %d", word, S.room); end
        st.String = sprintf(" %s   (%.1f, %.1f, %.1f)    W・S・A・D 歩く (Shift で速く)   ← → ↑ ↓ 向き   T 話す   1〜9 部屋へ   Esc 会話を閉じる", ...
            r, S.pos);
        f.UserData = S;
    end

    function note(msg)
        S.events(end+1, 1) = string(datetime("now", Format="HH:mm:ss")) + " " + msg;
        f.UserData = S;
    end

    function onKey(~, e)
        ttl.Visible = "off";
        step = 0.5; if W.Layout == "map", step = 1; end
        if any(e.Modifier == "shift"), step = 4 * step; end
        turn = deg2rad(10);
        fw = [cos(S.yaw), 0, sin(S.yaw)]; rt = [-sin(S.yaw), 0, cos(S.yaw)];
        switch e.Key
            case "w", walk(fw, step);
            case "s", walk(-fw, step);
            case "a", walk(-rt, step);
            case "d", walk(rt, step);
            case "rightarrow", S.yaw = S.yaw + turn;
            case "leftarrow", S.yaw = S.yaw - turn;
            case "uparrow", S.pitch = min(S.pitch + turn, deg2rad(85));
            case "downarrow", S.pitch = max(S.pitch - turn, deg2rad(-85));
            case "t", talk();
            case "escape", closeDialog();
            otherwise
                k = str2double(e.Character);
                if ~isnan(k) && k >= 1 && k <= numel(W.Rooms) && ~isempty(W.Rooms(k).arrive)
                    S.pos = W.Rooms(k).arrive.pos; setLook(W.Rooms(k).arrive.look); S.hintFrom = numel(W.Chat); closeDialog();
                    word = "部屋"; if W.Layout == "map", word = "地点"; end
                    note(sprintf("%s %d へ飛んだ", word, k));
                end
        end
        update();
    end

    function walk(d, step)
        % 0.5 ブロックずつ進む (速く歩いても壁を抜けない)
        for i = 1:round(step / 0.5), move(d * 0.5); end
    end

    function move(d)
        % 歩く: 足と頭が空いていれば進む。1 段なら登る。足もとが空なら落ちる (地図の坂)
        p = S.pos + d;
        if W.isSolid(p) || W.isSolid(p + [0 1 0])
            q = [p(1), floor(p(2)) + 1, p(3)];
            if W.isSolid(q) || W.isSolid(q + [0 1 0]) || W.isSolid(S.pos + [0 2 0]), return; end
            p = q;
        end
        p(2) = floor(p(2));
        while ~W.isSolid(p - [0 1 0]) && p(2) > W.Origin(2), p(2) = p(2) - 1; end
        S.pos = p;
    end

    function talk()
        best = 0; bd = Inf;                         % 同じ部屋の一番近い NPC (本物は近づいて右クリック)
        for i = 1:numel(W.Npcs)
            n = W.Npcs(i);
            if W.roomAt(n.pos) ~= W.roomAt(S.pos), continue; end
            dd = norm(n.pos - S.pos);
            if dd < bd, best = i; bd = dd; end
        end
        if best == 0, txt.String = "この部屋に NPC がいません"; return; end
        note(sprintf("NPC %d と話した", best));
        openScene(W.Npcs(best).scene);
    end

    function openScene(tag)
        s = W.scene(tag);
        if isempty(s), txt.String = "場面 " + tag + " がありません"; return; end
        S.scene = tag;
        for c = s.open(:)', runCmd(c); end
        txt.String = [s.npc; ""; crs.Render.wrap(s.text, 34)];
        for i = 1:6
            if i <= numel(s.buttons), btn(i).String = s.buttons(i).name; btn(i).Visible = "on";
            else, btn(i).Visible = "off";
            end
        end
        f.UserData = S;
    end

    function closeDialog()
        S.scene = "";
        msg = "T で近くの NPC と話す";
        if numel(W.Chat) > S.hintFrom, msg = ["ヒント: " + W.Chat(end); ""; msg]; end   % 飛んだ後は前のヒントを出さない
        txt.String = msg;
        set(btn, Visible="off");
        f.UserData = S;
    end

    function press(i)
        s = W.scene(S.scene);
        if isempty(s) || i > numel(s.buttons), return; end
        b = s.buttons(i);
        note("［" + b.name + "］を押した (場面 " + S.scene + ")");
        p0 = W.Player.pos; nT = numel(W.Titles); g0 = W.Grid;
        W.takeScene();
        for c = b.cmds(:)', runCmd(c); end
        next = W.takeScene();
        gone = ismember(fidx, find(W.Grid ~= g0 & W.Grid == 1));       % 開いた柵を消す
        if any(gone), delete(fh(gone)); fh(gone) = []; fidx(gone) = []; note(sprintf("柵が %d 本開いた", nnz(gone))); end
        if ~isequal(W.Player.pos, p0)
            S.pos = W.Player.pos; setLook(W.Player.look);
        end
        if numel(W.Titles) > nT
            t = W.Titles(nT + 1:end);
            main = t(startsWith(t, "title: ")); sub = t(startsWith(t, "subtitle: "));
            str = strings(0, 1);
            if ~isempty(main), str(end+1) = extractAfter(main(end), ": "); end
            if ~isempty(sub), str(end+1) = extractAfter(sub(end), ": "); end
            ttl.String = str; ttl.Visible = "on";
            note(strjoin(t, " / "));
        end
        if strlength(next) > 0, openScene(next); else, closeDialog(); end
        update();
        figure(f);
    end

    function runCmd(c)
        nP = numel(W.Played);
        W.exec(c, "プレビューの窓");
        if numel(W.Played) > nP, play(W.Played(end)); end
    end

    function play(id)
        i = find(string({W.Sounds.id}) == id, 1);
        if isempty(i) || ~W.Sounds(i).exists, return; end
        try
            [y, fs] = audioread(W.Sounds(i).file);
            sound(y, fs);
        catch
        end
    end
end
