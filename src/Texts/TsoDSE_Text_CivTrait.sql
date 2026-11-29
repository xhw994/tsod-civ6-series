-- WP2 civ ability and WP5 leader ability text (InGame + FrontEnd UpdateText: the start screen shows both trait names and descriptions).
-- The leader ability text lives here because this file is on the FE_TEXTS list; forest is "Woods"/"树林" and the Grove building is "古树林" as in the official text.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', '原初精灵的失落传承'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', 'Lost Legacy of the Primordial Elves'),

    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     '城市人口增长-20%。[NEWLINE]树林和雨林+1 [ICON_Food] 食物、+1 [ICON_Culture] 文化值。研究“历史记录”市政后，未改良的树林和雨林再+3 [ICON_Culture] 文化值、+2 [ICON_Faith] 信仰值。[NEWLINE]游戏开始时即可使用建造者植树。树林为圣地提供大量相邻加成。区域、奇观和新城建在树林与雨林上时，不会移除地貌；区域和奇观单元格上的树林与雨林同样获得以上加成，且算作未改良。[NEWLINE]游戏开始时获得随机的2项当前时代科技和市政、1项下一世代的科技和市政。'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     '-20% city population growth.[NEWLINE]Woods and Rainforest tiles get +1 [ICON_Food] Food and +1 [ICON_Culture] Culture. After researching Recorded History, unimproved Woods and Rainforest tiles get a further +3 [ICON_Culture] Culture and +2 [ICON_Faith] Faith.[NEWLINE]Builders can plant Woods from the start of the game. Woods give Holy Sites a large adjacency bonus. Districts, wonders and new cities built on Woods or Rainforest do not remove them, and district and wonder tiles on them receive the bonuses above and count as unimproved.[NEWLINE]The game starts with 2 random technologies and 2 random civics of the current era, and 1 random technology and 1 random civic of the next era.'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', '神圣盟约'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', 'Sacred Alliance'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '每个已宣布友谊的主要文明 +1 [ICON_Favor] 每回合外交支持。如果是盟友则额外 +2 [ICON_Favor] 每回合外交支持。[NEWLINE]完好的境外监视塔若与其他仍存活的主要文明的领土相邻，每个被观察的文明+1 [ICON_Favor] 外交支持/回合，同一文明只计一次。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '+1 [ICON_Favor] Diplomatic Favor per turn for each major civilization with which you have declared friendship. +2 [ICON_Favor] more for each ally.[NEWLINE]An intact Watchtower outside own borders that is adjacent to the territory of another living major civilization gives +1 [ICON_Favor] Favor per turn for each civilization observed, counted once per civilization.'),

    -- Civic that carries the planting unlock (every civilization owns it, so the text names who benefits)
    ('zh_Hans_CN', 'LOC_CIVIC_TSOD_SILVER_TREE_PLANTING_NAME', '植树'),
    ('en_US',      'LOC_CIVIC_TSOD_SILVER_TREE_PLANTING_NAME', 'Tree Planting'),
    ('zh_Hans_CN', 'LOC_CIVIC_TSOD_SILVER_TREE_PLANTING_DESCRIPTION', '白银帝国的建造者自游戏开始即可植树。'),
    ('en_US',      'LOC_CIVIC_TSOD_SILVER_TREE_PLANTING_DESCRIPTION', 'Silver Empire Builders can plant Woods from the start of the game.'),

    -- Holy Site adjacency line ({1_num} is filled in by the game)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '每个相邻的树林单元格提供+{1_num} [ICON_Faith] 信仰值。'),
    ('en_US',      'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '+{1_num} [ICON_Faith] Faith from each adjacent Woods tile.');
