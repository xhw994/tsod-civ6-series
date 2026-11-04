-- WP2 civ ability and WP5 leader ability text (InGame + FrontEnd UpdateText: the start screen shows both trait names and descriptions).
-- The leader ability text lives here and not in Text_Accounting because only this file is on the FE_TEXTS list; forest is "Woods"/"树林" and the Grove building is "古树林" as in the official text.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', '原初精灵的失落传承'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME', 'Lost Legacy of the Primal Elves'),

    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     '树林和雨林+1 [ICON_Food] 食物、+1 [ICON_Culture] 文化值，未改良时额外+2 [ICON_Production] 生产力。研究“保护地球”市政后，未改良的树林和雨林再+3 [ICON_Culture] 文化值、+2 [ICON_Faith] 信仰值。[NEWLINE]游戏开始时即可使用建造者植树，仍消耗建造者的建造次数。圣地每相邻一片树林，总计提供+1 [ICON_Faith] 信仰值。[NEWLINE]游戏开始时获得随机的2项远古科技、2项远古市政（含“法典”）、1项古典科技和1项古典市政（不含“政治哲学”），不补齐前置。[NEWLINE]城市人口增长-20%。'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     'Woods and Rainforest tiles get +1 [ICON_Food] Food and +1 [ICON_Culture] Culture, and +2 [ICON_Production] Production while unimproved. After researching Conservation, unimproved Woods and Rainforest tiles get a further +3 [ICON_Culture] Culture and +2 [ICON_Faith] Faith.[NEWLINE]Builders can plant Woods from the start of the game, still using a build charge. Holy Sites provide a total of +1 [ICON_Faith] Faith per adjacent Woods tile.[NEWLINE]The game starts with 2 random Ancient technologies, 2 random Ancient civics (including Code of Laws), 1 random Classical technology and 1 random Classical civic (never Political Philosophy), without their prerequisites.[NEWLINE]-20% city population growth.'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', '神圣盟约'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME', 'Sacred Covenant'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '每个已宣布友谊或结为同盟的主要文明，+1 [ICON_Favor] 外交支持/回合；其中的盟友再+2。[NEWLINE]完好的境外监视塔若与其他仍存活的主要文明的领土相邻，每个被观察的文明+1 [ICON_Favor] 外交支持/回合，同一文明只计一次。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     '+1 [ICON_Favor] Diplomatic Favor per turn for each major civilization with which friendship is declared or an alliance is formed; +2 more for each ally.[NEWLINE]An intact Watchtower outside own borders that is adjacent to the territory of another living major civilization gives +1 [ICON_Favor] Favor per turn for each civilization observed, counted once per civilization.'),

    -- Holy Site adjacency lines ({1_num} is filled in by the game; the cancel line replaces the base 1 per 2 Woods)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '每个相邻的树林单元格提供+{1_num} [ICON_Faith] 信仰值。'),
    ('en_US',      'LOC_TSOD_SILVER_HOLY_SITE_FOREST_FAITH', '+{1_num} [ICON_Faith] Faith from each adjacent Woods tile.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_HOLY_SITE_FOREST_BASE_CANCEL', '{1_num} [ICON_Faith] 信仰值：原版“每2个相邻树林+1”由“每个相邻树林+1”取代。'),
    ('en_US',      'LOC_TSOD_SILVER_HOLY_SITE_FOREST_BASE_CANCEL', '{1_num} [ICON_Faith] Faith: the base bonus of 1 per 2 adjacent Woods tiles is replaced by +1 per Woods tile.');
