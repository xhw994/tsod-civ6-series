-- WP2 civ ability and WP5 leader ability text (InGame + FrontEnd UpdateText: the start screen shows both trait names and descriptions).
-- The leader ability text lives here because this file is on the FE_TEXTS list; forest is "Woods"/"树林" and the Grove building is "古树林" as in the official text.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', '原初精灵的失落传承'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', 'Lost Legacy of the Primordial Elves'),

    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     '市中心不在树林或雨林上的城市人口增长-30%。[NEWLINE]树林和雨林+1 [ICON_Food] 食物。迷人或更高魅力的树林和雨林再+1 [ICON_Culture] 文化值，惊艳的再+3 [ICON_Faith] 信仰值。雨林不降低相邻单元格的魅力。[NEWLINE]区域、奇观和新城建在树林与雨林上时，不会移除地貌；区域和奇观单元格上的树林与雨林同样获得以上产出。建在树林上的市中心、区域和奇观各为所在城市+1 [ICON_Amenities] 宜居度。[NEWLINE]研究“神秘主义”市政后即可使用建造者植树。树林为圣地提供大量相邻加成。[NEWLINE]游戏开始时获得随机的2项当前时代科技和市政、1项下一世代的科技和市政。'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     '-30% population growth in cities whose City Center is not on Woods or Rainforest.[NEWLINE]Woods and Rainforest tiles get +1 [ICON_Food] Food. Those with Charming or better Appeal get a further +1 [ICON_Culture] Culture, and those with Breathtaking Appeal a further +3 [ICON_Faith] Faith. Rainforest does not lower the Appeal of adjacent tiles.[NEWLINE]Districts, wonders and new cities built on Woods or Rainforest do not remove them, and district and wonder tiles on them receive the yields above. Each City Center, district and wonder built on Woods gives its city +1 [ICON_Amenities] Amenity.[NEWLINE]Builders can plant Woods once Mysticism is researched. Woods give Holy Sites a large adjacency bonus.[NEWLINE]The game starts with 2 random technologies and 2 random civics of the current era, and 1 random technology and 1 random civic of the next era.'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', '神圣盟约'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', 'Sacred Alliance'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '每个已宣布友谊的主要文明 +1 [ICON_Favor] 每回合外交支持。如果是盟友则额外 +2 [ICON_Favor] 每回合外交支持。[NEWLINE]完好的境外监视塔若与其他仍存活的主要文明的领土相邻，每个被观察的文明+1 [ICON_Favor] 外交支持/回合，同一文明只计一次。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '+1 [ICON_Favor] Diplomatic Favor per turn for each major civilization with which you have declared friendship. +2 [ICON_Favor] more for each ally.[NEWLINE]An intact Watchtower outside own borders that is adjacent to the territory of another living major civilization gives +1 [ICON_Favor] Favor per turn for each civilization observed, counted once per civilization.'),

    -- Holy Site adjacency line ({1_num} is filled in by the game)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '每个相邻的树林单元格提供+{1_num} [ICON_Faith] 信仰值。'),
    ('en_US',      'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '+{1_num} [ICON_Faith] Faith from each adjacent Woods tile.');
