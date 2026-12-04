-- WP3 Ancestral Grove text (InGame + FrontEnd UpdateText: the start screen shows the district name and description).
-- Wording follows the official Preserve description (Vietnam pack) and the unique-district format of the other series mods.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', '先祖林地'),
    ('en_US',      'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', 'Ancestral Forest'),

    ('zh_Hans_CN', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     '替代“圣地”且半价，建于树林/雨林不移地貌；每相邻林格+1 [ICON_Faith] 信仰值。本城可用 [ICON_Faith] 信仰原价买建造者、开拓者与商人。“保护地球”后每相邻己方林格+4 [ICON_Tourism] 旅游业绩（多座可叠加）。'),
    ('en_US',      'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     'Cheaper Holy Site replacement keeping Woods/Rainforest; +1 [ICON_Faith] Faith per adjacent Woods/Rainforest. City may buy Builders, Settlers, and Traders with [ICON_Faith] Faith. After Conservation, +4 [ICON_Tourism] Tourism per adjacent owned Woods/Rainforest (stacks across multiple districts).'),

    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GROVE_WOODS_FAITH',      '+{1_Num} [ICON_Faith] 信仰值，来自相邻的树林'),
    ('en_US',      'LOC_TSOD_SILVER_GROVE_WOODS_FAITH',      '+{1_Num} [ICON_Faith] Faith from adjacent Woods'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GROVE_RAINFOREST_FAITH', '+{1_Num} [ICON_Faith] 信仰值，来自相邻的雨林'),
    ('en_US',      'LOC_TSOD_SILVER_GROVE_RAINFOREST_FAITH', '+{1_Num} [ICON_Faith] Faith from adjacent Rainforest');
