-- WP3 Ancestral Grove text (InGame + FrontEnd UpdateText: the start screen shows the district name and description).
-- Wording follows the official Preserve description (Vietnam pack) and the unique-district format of the other series mods.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', '先祖林地'),
    ('en_US',      'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', 'Ancestral Forest'),

    ('zh_Hans_CN', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     '白银帝国特色区域。替代“圣地”，且建造花费更低。从树林和雨林中获得标准相邻加成。本城可用 [ICON_Faith] 信仰购买平民单位。“保护地球”后从相邻的树林和雨林中获得+4 [ICON_Tourism] 旅游业绩。'),
    ('en_US',      'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     'A district unique to the Silver Empire. Replaces the Holy Site and is cheaper to build. Gets a standard adjacency bonus from Woods and Rainforest. This city can purchase civilian units with [ICON_Faith] Faith. After Conservation, gets +4 [ICON_Tourism] Tourism from each adjacent Woods and Rainforest tile.'),

    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GROVE_WOODS_FAITH',      '+{1_Num} [ICON_Faith] 信仰值，来自相邻的树林'),
    ('en_US',      'LOC_TSOD_SILVER_GROVE_WOODS_FAITH',      '+{1_Num} [ICON_Faith] Faith from adjacent Woods'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GROVE_RAINFOREST_FAITH', '+{1_Num} [ICON_Faith] 信仰值，来自相邻的雨林'),
    ('en_US',      'LOC_TSOD_SILVER_GROVE_RAINFOREST_FAITH', '+{1_Num} [ICON_Faith] Faith from adjacent Rainforest');
