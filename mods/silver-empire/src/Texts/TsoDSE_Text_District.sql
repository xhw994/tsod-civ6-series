-- WP3 Ancestral Grove text (InGame + FrontEnd UpdateText: the start screen shows the district name and description).
-- Wording follows the official Preserve description (Vietnam pack) and the unique-district format of the other series mods.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', '先祖林地'),
    ('en_US',      'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', 'Ancestral Forest'),

    ('zh_Hans_CN', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     '白银帝国特色区域。替代“圣地”，且建造花费更低。可以建造在树林和雨林上，不会移除地貌。每片相邻的树林或雨林提供+1 [ICON_Faith] 信仰值。拥有此区域的城市可以用 [ICON_Faith] 信仰值按原价购买建造者、开拓者和商人。[NEWLINE]研究“保护地球”市政后，此区域相邻的每片己方树林和雨林提供4 [ICON_Tourism] 旅游业绩；多座先祖林地相邻同一片林地时，各自分别计算。'),
    ('en_US',      'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     'A district unique to the Silver Empire. Replaces the Holy Site and is cheaper to build. Can be built on Woods and Rainforest, which stay on the tile. +1 [ICON_Faith] Faith for each adjacent Woods or Rainforest tile. A city with this district can buy Builders, Settlers and Traders with [ICON_Faith] Faith at their normal price.[NEWLINE]After Conservation, each adjacent Woods or Rainforest tile owned by the player gives this district 4 [ICON_Tourism] Tourism; several Ancestral Forests next to the same tile each count it.'),

    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GROVE_WOODS_FAITH',      '+{1_Num} [ICON_Faith] 信仰值，来自相邻的树林'),
    ('en_US',      'LOC_TSOD_SILVER_GROVE_WOODS_FAITH',      '+{1_Num} [ICON_Faith] Faith from adjacent Woods'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GROVE_RAINFOREST_FAITH', '+{1_Num} [ICON_Faith] 信仰值，来自相邻的雨林'),
    ('en_US',      'LOC_TSOD_SILVER_GROVE_RAINFOREST_FAITH', '+{1_Num} [ICON_Faith] Faith from adjacent Rainforest');
