-- WP2 civ ability and WP5 leader ability text (InGame + FrontEnd UpdateText: the start screen shows both trait names and descriptions).
-- The leader ability text lives here because this file is on the FE_TEXTS list; forest is "Woods"/"树林" and the Grove building is "古树林" as in the official text.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', '原初精灵的失落传承'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', 'Lost Legacy of the Primordial Elves'),

    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     '市中心不在树林或雨林上的城市人口增长-30%。[NEWLINE]树林和雨林+1 [ICON_Food] 食物、+1 [ICON_Culture] 文化值，无论是否改良。[NEWLINE]区域、奇观和新城建在树林与雨林上时，不会移除地貌；区域和奇观单元格上的树林与雨林同样获得以上产出。建在树林上的市中心、区域和奇观各为所在城市+1 [ICON_Amenities] 宜居度。[NEWLINE]研究“神秘主义”市政后即可使用建造者植树。[NEWLINE]游戏开始时获得随机的2项当前时代科技和市政、1项下一世代的科技和市政。'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     '-30% population growth in cities whose City Center is not on Woods or Rainforest.[NEWLINE]Woods and Rainforest tiles get +1 [ICON_Food] Food and +1 [ICON_Culture] Culture, improved or not.[NEWLINE]Districts, wonders and new cities built on Woods or Rainforest do not remove them, and district and wonder tiles on them receive the yields above. Each City Center, district and wonder built on Woods gives its city +1 [ICON_Amenities] Amenity.[NEWLINE]Builders can plant Woods once Mysticism is researched.[NEWLINE]The game starts with 2 random technologies and 2 random civics of the current era, and 1 random technology and 1 random civic of the next era.'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', '神圣盟约'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', 'Sacred Alliance'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '每个已宣布友谊的主要文明 +1 [ICON_Favor] 每回合外交支持。如果是盟友则额外 +2 [ICON_Favor] 每回合外交支持。[NEWLINE]完好的境外监视塔若与其他仍存活的主要文明的领土相邻，每个被观察的文明+1 [ICON_Favor] 外交支持/回合，同一文明只计一次。研究“外交部门”市政后，每个被观察的文明再为白银提供+1外交能见度；研究“保护地球”市政后，每个被观察的文明再使白银的全部 [ICON_Tourism] 旅游业绩+8%。[NEWLINE]不能发动偷袭战争、正式战争、领土扩张战争、殖民战争、联合战争和第三方宣战；保护战争、解放战争、收复战争和报复战争，以及被宣战、盟友防御和紧急事件中的战争不受限制。每参与一场这样的战争，获得+1外交胜利点。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '+1 [ICON_Favor] Diplomatic Favor per turn for each major civilization with which you have declared friendship. +2 [ICON_Favor] more for each ally.[NEWLINE]An intact Watchtower outside own borders that is adjacent to the territory of another living major civilization gives +1 [ICON_Favor] Favor per turn for each civilization observed, counted once per civilization. After Diplomatic Service, each observed civilization also gives +1 diplomatic visibility; after Conservation, each also raises all of your [ICON_Tourism] Tourism by 8%.[NEWLINE]Cannot declare Surprise, Formal, Territorial, Colonial, Joint or Third-Party wars; Protectorate, Liberation, Reconquest and Retribution wars, and wars declared on you, fought for an ally or brought by an emergency, are not limited. Each such war gives +1 Diplomatic Victory Point.'),

    -- Holy Site adjacency line ({1_num} is filled in by the game)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '每个相邻的树林单元格提供+{1_num} [ICON_Faith] 信仰值。'),
    ('en_US',      'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '+{1_num} [ICON_Faith] Faith from each adjacent Woods tile.');
