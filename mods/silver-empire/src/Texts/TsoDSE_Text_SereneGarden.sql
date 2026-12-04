-- WP8 Serene Garden text (InGame UpdateText). The wonder opens after the Star Temple ends (see Text_StarTemple for that notification).
-- The quotation is a verbatim line from Chapter 1310, spoken as the Tranquil Garden detaches from the Sacred Stars Temple. English names are working candidates.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_NAME', '静谧花园'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_NAME', 'Tranquil Garden'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_DESCRIPTION',
     '白银帝国专属奇观。群星圣殿主动坠毁或阵亡后开放，白银的任一城市都可以在城市范围内选择一块平地或丘陵建造，树林和雨林上也可以，每个玩家只能建成一座。[NEWLINE]所有先祖林地永久+2 [ICON_Culture] 文化值和+2 [ICON_Faith] 信仰值，包括以后建成的先祖林地。'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_DESCRIPTION',
     'A wonder unique to the Silver Empire. Opens after the Sacred Stars Temple has been crashed or killed in battle. Any Silver city can build it on a flat or hill tile within its borders, Woods and Rainforest included; each player can complete only one.[NEWLINE]Every Ancestral Forest gets +2 [ICON_Culture] Culture and +2 [ICON_Faith] Faith permanently, including Ancestral Forests built later.'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_QUOTE', '“森林从来不会朽败，森林只会在一次次焚烧与雷击之后再次崛起，更新迭代。”[NEWLINE]——贝尔塞提娅·晨星'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_QUOTE', '"The forest never really decays, it only rises again, renewed after each burning and lightning strike."[NEWLINE]- Belsetia Morningstar'),

    -- Names of the internal carrier (never shown in the city list)
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_GARDEN_CARRIER_NAME', '静谧花园记录'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_GARDEN_CARRIER_NAME', 'Tranquil Garden Record'),

    -- Notification (slot USER_DEFINED_7)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GARDEN_SETTLED_MESSAGE', '静谧花园已经落成。先祖的记忆与幸存者的故事，将由新的林地继续保存。所有先祖林地永久+2文化值、+2信仰值。'),
    ('en_US',      'LOC_TSOD_SILVER_GARDEN_SETTLED_MESSAGE', 'The Tranquil Garden is built. The memory of the ancestors and the stories of the survivors will be kept by the new Ancestral Forests. Every Ancestral Forest gets +2 Culture and +2 Faith permanently.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GARDEN_SETTLED_SUMMARY', '静谧花园已落成'),
    ('en_US',      'LOC_TSOD_SILVER_GARDEN_SETTLED_SUMMARY', 'Tranquil Garden Built');
