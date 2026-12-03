-- WP3 Ancestral Grove text (InGame + FrontEnd UpdateText: the start screen shows the district name and description).
-- Wording follows the official Preserve description (Vietnam pack) and the unique-district format of the other series mods.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', '先祖林地'),
    ('en_US',      'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', 'Ancestral Forest'),

    ('zh_Hans_CN', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     '白银帝国特色区域。替代“保护区”，且建造花费更低。只能建造在树林上，不会移除地貌。可基于魅力最高提供5点 [ICON_Housing] 住房。对相邻的中立单元格施放文化炸弹，并使其魅力增加1级。[NEWLINE]每个相邻的迷人或更高魅力的单元格为此区域+2 [ICON_Faith] 信仰值；建成“古树林”后，每个这样的单元格再为此区域+2 [ICON_Production] 生产力。[NEWLINE]建成“避难所”后，此区域每回合+4 [ICON_GreatMusician] 大音乐家点数，“避难所”获得3个 [ICON_GreatWork_Music] 音乐巨作槽位。[NEWLINE]研究“保护地球”市政后，每片相邻且己方拥有的未改良树林和雨林为此区域提供相当于该单元格魅力3倍的 [ICON_Tourism] 旅游业绩。'),
    ('en_US',      'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     'A district unique to the Silver Empire. Replaces the Preserve and is cheaper to build. Can only be built on Woods, which stay on the tile. Grants up to 5 [ICON_Housing] Housing based on Appeal. Culture bombs adjacent neutral tiles, and increases their Appeal by 1.[NEWLINE]+2 [ICON_Faith] Faith to this district for each adjacent tile with Charming or better Appeal. Once the Grove is built, each such tile also gives this district +2 [ICON_Production] Production.[NEWLINE]Once the Sanctuary is built, this district generates +4 [ICON_GreatMusician] Great Musician points per turn, and the Sanctuary gets 3 [ICON_GreatWork_Music] Great Work of Music slots.[NEWLINE]After Conservation, each adjacent unimproved Woods or Rainforest tile owned by the player gives this district [ICON_Tourism] Tourism equal to 3 times its Appeal.');
