function [R, msgs, map] = remapPlaces(R, M)
% REMAPPLACES  台本の @at place= のうち地図に無い名前を、地図の場所に割り当てる (生成・手で決める地図で、本物の名前の台本を使う)
%
%   [R, msgs, map] = crs.geo.remapPlaces(R, M)     % R: crs.routes の結果、M: crs.geo.loadMap の地図
%
%   地図にある名前 (同じか一部が同じ) はそのまま。無い名前だけを割り当てる (同じ名前は同じ場所に):
%     最初の地点 (表紙)      … 門 (kind が gate。生成の地図の「正門」)
%     最後の地点 (ゴール)    … 広場 (kind が area。生成の地図の「中央広場」)。建物の入口 (room=) なら建物
%     建物の入口 (room= あり) … 建物。地図の真ん中のまわりを、最初の地点 (門) の側から一回りする順に、間をあけて選ぶ
%     ほかの外の地点          … 直前の建物の近く (近すぎない) の、まだ使っていない建物
%   地点の名前 (name=) が無ければ元の名前を付ける (看板・ヒント・ボタンには元の名前が出る)。
%   msgs: 割り当てのお知らせ (「…」は地図に無いので「…」に)。map: 元の名前 → 地図の名前 (dictionary)

msgs = strings(0, 1); map = dictionary(string.empty, string.empty);
n = numel(R);
has = false(1, n); place = strings(1, n); isB = false(1, n);
for k = 1:n
    a = R(k).at;
    if isstruct(a) && strlength(a.place) > 0
        has(k) = true; place(k) = a.place; isB(k) = strlength(a.room) > 0;
    end
end
P = M.places;
found = @(p) any(P.name == p) || any(contains(P.name, p));
miss = has & ~arrayfun(found, place);
if ~any(miss), return; end

taken = false(height(P), 1);                            % 台本がそのまま使う場所
for k = find(has & ~miss)
    i = find(P.name == place(k), 1); if isempty(i), i = find(contains(P.name, place(k)), 1); end
    taken(i) = true;
end
isBld = P.kind == "building" & P.bid > 0;
c = M.size / 2;
first = find(has, 1); last = find(has, 1, "last");

    function i = pick(mask, near)
        % mask の中で、まだ使っていない場所 (near があれば、その近く 25 ブロックより遠い中でいちばん近い所)
        cc_ = find(mask & ~taken);                      % (入れ子の関数なので、親と名前が重ならないように)
        if isempty(cc_), i = []; return; end
        if nargin < 2, i = cc_(1); return; end
        dd_ = hypot(P.x(cc_) - near(1), P.z(cc_) - near(2)); dd_(dd_ < 25) = dd_(dd_ < 25) + 1e4;
        [~, jj_] = min(dd_); i = cc_(jj_);
    end

    function put(p, i)
        if isempty(i), error("crs:map", "台本の「%s」を割り当てる場所が地図に足りません (地図を大きくするか、建物を増やしてください)", p); end
        map(p) = P.name(i); taken(i) = true;
        msgs(end+1) = sprintf("「%s」は地図に無いので「%s」に割り当てました", p, P.name(i));
    end

% 最初の地点と最後の地点
if miss(first) && ~isKey(map, place(first))
    put(place(first), pick(P.kind == "gate", c));
    if ~isKey(map, place(first)), put(place(first), pick(true(height(P), 1), [c(1), M.size(2)])); end
end
start = [c(1), M.size(2)];
if has(first), i = find(P.name == lookup(place(first)), 1); if ~isempty(i), start = [P.x(i), P.z(i)]; end, end
if miss(last) && ~isKey(map, place(last))
    if isB(last), i = pick(isBld, c); else, i = pick(P.kind == "area", c); if isempty(i), i = pick(isBld, c); end, end
    put(place(last), i);
end
% 建物の入口: 真ん中のまわりを、最初の地点の側から一回り
stops = unique(place(miss & isB), "stable");
stops = stops(~arrayfun(@(p) isKey(map, p), stops));
if ~isempty(stops)
    r = hypot((P.x - c(1)) / c(1), (P.z - c(2)) / c(2));
    cand = find(isBld & ~taken & r > 0.35 & r < 0.85);
    if numel(cand) < numel(stops), cand = find(isBld & ~taken); end
    if numel(cand) < numel(stops), put(stops(1), []); end
    a0 = atan2(start(2) - c(2), start(1) - c(1));
    ang = mod(atan2(P.z(cand) - c(2), P.x(cand) - c(1)) - a0, 2 * pi);
    [~, o] = sort(ang); cand = cand(o);
    sel = cand(round(linspace(1, numel(cand), numel(stops) + 1))); sel = sel(1:numel(stops));
    for j = 1:numel(stops), put(stops(j), sel(j)); end
end
% ほかの外の地点: 直前の建物の近く
for k = find(miss)
    if isKey(map, place(k)), continue; end
    b = find(has(1:k) & isB(1:k), 1, "last"); near = c;
    if ~isempty(b), i = find(P.name == lookup(place(b)), 1); if ~isempty(i), near = [P.x(i), P.z(i)]; end, end
    i = pick(isBld, near); if isempty(i), i = pick(true(height(P), 1), near); end
    put(place(k), i);
end
for k = find(miss)
    if strlength(R(k).at.name) == 0, R(k).at.name = place(k); end
    R(k).at.place = map(place(k));
end
msgs = msgs(:);

    function p = lookup(p)
        if isKey(map, p), p = map(p); end
    end
end
