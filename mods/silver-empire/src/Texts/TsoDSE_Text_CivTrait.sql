-- WP2 civ ability and WP5 leader ability text (InGame + FrontEnd UpdateText: the start screen shows both trait names and descriptions).
-- The leader ability text lives here because this file is on the FE_TEXTS list; forest is "Woods"/"树林" and the Grove building is "古树林" as in the official text.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', '原初精灵的失落传承'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', 'Lost Legacy of the Primordial Elves'),

    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     '树林与雨林+1 [ICON_Food] 食物、+1 [ICON_Culture] 文化值（含其上的区域与奇观），建城、区域与奇观不移除林地貌；建在树林上的市中心、区域和奇观+1 [ICON_Amenities] 宜居度。市中心不在树林或雨林上的城市增长-30%。[NEWLINE]研究“神秘主义”后建造者可植树；开局随机获得当前时代2项与下一时代1项科技和市政。'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     'Woods and Rainforest give +1 [ICON_Food] Food and +1 [ICON_Culture] Culture (including under districts and wonders) and are not removed when building on them; City Centers, districts, and wonders on Woods grant +1 [ICON_Amenities] Amenity. Cities not founded on Woods or Rainforest suffer -30% growth.[NEWLINE]Builders can plant Woods at Mysticism; starts with 2 current-era and 1 next-era random technologies and civics.'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', '神圣盟约'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', 'Sacred Alliance'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '每个宣友主要文明+1 [ICON_Favor] 外交支持/回合，盟友额外+2。境外监视塔每观察一个主要文明（不重复计）+1 [ICON_Favor] 外交支持/回合；研究“外交部门”后再+1外交能见度；研究“保护地球”后再+8%全境 [ICON_Tourism] 旅游业绩。[NEWLINE]不可发动侵略性主动战争（突袭、正式、领土、殖民、联合与第三方宣战）；每参与一场正义、防御或紧急事件战争+1外交胜利点。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '+1 [ICON_Favor] Diplomatic Favor per turn per declared friend, +2 more per ally. Each distinct major civilization observed by a Watchtower grants +1 [ICON_Favor] Favor/turn, +1 Diplomatic Visibility after Diplomatic Service, and +8% empire [ICON_Tourism] Tourism after Conservation.[NEWLINE]Cannot declare aggressive wars (Surprise, Formal, Territorial, Colonial, Joint, or Third-Party); +1 Diplomatic Victory Point for each just, defensive, or emergency war joined.'),

    -- Holy Site adjacency line ({1_num} is filled in by the game)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '每个相邻的树林单元格提供+{1_num} [ICON_Faith] 信仰值。'),
    ('en_US',      'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '+{1_num} [ICON_Faith] Faith from each adjacent Woods tile.');
