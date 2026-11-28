-- WP3 Ancestral Grove text (InGame + FrontEnd UpdateText: the start screen shows the district name and description).
-- Wording follows the official Preserve description (Vietnam pack) and the unique-district format of the other series mods.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', '先祖林地'),
    ('en_US',      'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', 'Ancestral Forest'),

    ('zh_Hans_CN', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     '白银帝国特色区域。替代“保护区”，且建造花费更低。只能建造在树林或雨林上，不会移除地貌，且可以紧邻市中心。可基于魅力最高提供3点 [ICON_Housing] 住房。对相邻的中立单元格施放文化炸弹，并使其魅力增加1级。[NEWLINE]“古树林”为相邻的未改良树林和雨林+3 [ICON_Production] 生产力，研究“行会”市政后额外+2；“避难所”再额外+5 [ICON_Production] 生产力。[NEWLINE]研究“保护地球”市政后，每片相邻且己方拥有的未改良树林和雨林为此区域提供相当于该单元格魅力3倍的 [ICON_Tourism] 旅游业绩。'),
    ('en_US',      'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     'A district unique to the Silver Empire. Replaces the Preserve and is cheaper to build. Can only be built on Woods or Rainforest, which stay on the tile, and may be adjacent to the City Center. Grants up to 3 [ICON_Housing] Housing based on Appeal. Culture bombs adjacent neutral tiles, and increases their Appeal by 1.[NEWLINE]The Grove gives adjacent unimproved Woods and Rainforest tiles +3 [ICON_Production] Production, a further +2 after Guilds; the Sanctuary adds a further +5 [ICON_Production] Production.[NEWLINE]After Conservation, each adjacent unimproved Woods or Rainforest tile owned by the player gives this district [ICON_Tourism] Tourism equal to 3 times its Appeal.');
