-- WP2 civ ability and WP5 leader ability text (InGame + FrontEnd UpdateText: the start screen shows both trait names and descriptions).
-- The leader ability text lives here because this file is on the FE_TEXTS list; forest is "Woods"/"树林" and the Grove building is "古树林" as in the official text.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', '原初精灵的失落传承'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', 'Lost Legacy of the Primordial Elves'),

    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     '树林与雨林+1 [ICON_Food] 食物、+1 [ICON_Culture] 文化值。区域与奇观不移除林地地貌。建在树林上的区域和奇观+1 [ICON_Amenities] 宜居度。市中心不在树林或雨林上的城市增长-30%。[NEWLINE]研究“神秘主义”后建造者可植树。研究“砌砖”后建造者可在树林和雨林上建造特色改良设施“古代制造站”。游戏开始时随机获得当前时代2项与下一时代1项科技和市政。'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     '+1 [ICON_Food] Food and +1 [ICON_Culture] Culture on Woods and Rainforest. Districts and wonders do not remove Woods or Rainforest. Districts and wonders built on Woods give +1 [ICON_Amenities] Amenity. -30% growth in cities whose City Center is not on Woods or Rainforest.[NEWLINE]After Mysticism, Builders can plant Woods. After Masonry, Builders can build the unique Ancient Fabricator on Woods and Rainforest. Starts the game with 2 random technologies and 2 random civics of the current era, plus 1 of each from the next era.'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', '神圣盟约'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', 'Sacred Alliance'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '每个宣布友谊的主要文明每回合+1 [ICON_Favor] 外交支持，盟友额外+2。每个被境外监视塔观察的主要文明每回合+1 [ICON_Favor] 外交支持，研究“外交部门”市政后再+1外交能见度，研究“保护地球”市政后+8%全国 [ICON_Tourism] 旅游业绩。[NEWLINE]不可主动发动侵略性战争。每参与一场正义、防御或紧急事件战争+1外交胜利点。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '+1 [ICON_Favor] Diplomatic Favor per turn for each major civilization with a declared friendship, and +2 more for each ally. Each major civilization observed by a foreign Watchtower gives +1 [ICON_Favor] Diplomatic Favor per turn, +1 Diplomatic Visibility after the Diplomatic Service civic, and +8% [ICON_Tourism] Tourism across the empire after the Conservation civic.[NEWLINE]Cannot start wars of aggression. +1 Diplomatic Victory Point for each just, defensive or emergency war joined.'),

    -- Ancient Fabricator (#50)
    ('zh_Hans_CN', 'LOC_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_NAME', '古代制造站'),
    ('en_US',      'LOC_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_NAME', 'Ancient Fabricator'),
    ('zh_Hans_CN', 'LOC_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_DESCRIPTION',
     '解锁建造者建造白银帝国特色改良设施古代制造站的能力，取代伐木场。[NEWLINE][NEWLINE]+2 [ICON_Production] 生产力。只能建在树林或雨林上。每2座相邻的古代制造站为工业区+1 [ICON_Production] 生产力。'),
    ('en_US',      'LOC_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_DESCRIPTION',
     'Unlocks the Builder ability to construct an Ancient Fabricator, unique to the Silver Empire and replacing the Lumber Mill.[NEWLINE][NEWLINE]+2 [ICON_Production] Production. Can only be built on Woods or Rainforest. +1 [ICON_Production] Production to Industrial Zones for every 2 adjacent Ancient Fabricators.'),

    -- Holy Site adjacency line ({1_num} is filled in by the game)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '每个相邻的树林单元格提供+{1_num} [ICON_Faith] 信仰值。'),
    ('en_US',      'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '+{1_num} [ICON_Faith] Faith from each adjacent Woods tile.');
