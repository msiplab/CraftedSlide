function T = themes(name)
% THEMES  部屋の雰囲気 (@theme): 壁・床・天井の明かりのブロック
%
%   T = crs.themes()            % 全部 (table: name・wall・floor・light・ja)
%   t = crs.themes("ocean")     % 1 つ (table の 1 行)。知らない名前はエラー
%
%   台本の @theme <名前> で、その建物の部屋 (地図のワールド) か、その部屋 (部屋のワールド) の雰囲気を変える。
%   ブロックはどれも統合版の公式サーバー (1.26.30.5) で置けると確かめたもの (crs.World.KnownBlocks にもある)。

arguments
    name (1, 1) string = ""
end
rows = [ ...
    "stone",      "stone_bricks",               "smooth_stone",       "sea_lantern",           "石 (既定)"
    "library",    "bookshelf",                  "oak_planks",         "glowstone",             "図書室 (本棚の壁)"
    "oak",        "oak_planks",                 "spruce_planks",      "shroomlight",           "木の部屋"
    "birch",      "birch_planks",               "smooth_quartz",      "pearlescent_froglight", "白い木の部屋"
    "darkoak",    "dark_oak_planks",            "oak_planks",         "ochre_froglight",       "こげ茶の木の部屋"
    "quartz",     "quartz_block",               "smooth_quartz",      "sea_lantern",           "白い石の部屋"
    "ocean",      "prismarine",                 "dark_prismarine",    "sea_lantern",           "海の神殿"
    "desert",     "sandstone",                  "smooth_sandstone",   "glowstone",             "砂岩の部屋"
    "deepslate",  "deepslate_bricks",           "polished_deepslate", "verdant_froglight",     "深い岩の部屋"
    "blackstone", "polished_blackstone_bricks", "polished_blackstone", "ochre_froglight",      "黒い石の部屋"
    "moss",       "mossy_stone_bricks",         "moss_block",         "glowstone",             "苔の部屋"
    "brick",      "brick_block",                "oak_planks",         "glowstone",             "レンガの部屋"
    "end",        "end_bricks",                 "purpur_block",       "pearlescent_froglight", "果ての城"
    "copper",     "copper_block",               "cut_copper",         "sea_lantern",           "銅の部屋"
    "amethyst",   "amethyst_block",             "calcite",            "pearlescent_froglight", "アメジストの部屋"
    "nether",     "nether_brick",               "red_nether_brick",   "shroomlight",           "ネザーの砦"];
T = array2table(rows, VariableNames=["name", "wall", "floor", "light", "ja"]);
if strlength(name) == 0, return; end
i = find(T.name == lower(name), 1);
if isempty(i), error("crs:theme", "部屋の雰囲気「%s」はありません (%s)", name, strjoin(T.name, "・")); end
T = T(i, :);
end
