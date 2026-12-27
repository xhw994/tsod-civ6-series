-- Sacred Festival text (#78): the follower belief, its three city projects and the two hidden project gate buildings.
-- The numbers match Core/TsoDTL_Belief.sql and the parameters of Scripts/TsoDTL_Belief.lua (tests/belief_tests.lua checks them).

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    -- Belief
    ('zh_Hans_CN', 'LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_NAME',       '神圣祭典'),
    ('en_US',      'LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_NAME',       'Sacred Festival'),
    ('zh_Hans_CN', 'LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION',
     '信奉该宗教且处于“欣喜若狂”状态的城市，对外施加的宗教压力+100%。信奉该宗教的城市可在娱乐中心、水上乐园或建有建筑的圣地开展“神圣祭典”项目：完成时向6单元格内的城市施加一次200点宗教压力，同一城市每20回合最多一次（标准速度）。'),
    ('en_US',      'LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION',
     'Cities following this religion that are Ecstatic exert +100% religious pressure. Cities following this religion can run the Sacred Festival project in an Entertainment Complex, a Water Park or a Holy Site with a building: on completion it applies 200 religious pressure to cities within 6 tiles, at most once every 20 turns per city (Standard speed).'),

    -- Entertainment Complex project
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_NAME',       '神圣祭典'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_NAME',       'Sacred Festival'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_SHORT_NAME', '神圣祭典'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_SHORT_NAME', 'Sacred Festival'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION',
     '城市项目。完成时，向本城及6单元格内的城市施加一次200点本城主流宗教的压力。同一城市每20回合最多施加一次（标准速度），冷却期内完成不施加压力。[NEWLINE][NEWLINE]需要本城主流宗教带有“神圣祭典”信条，并建有“娱乐中心”区域。'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION',
     'City project. On completion, applies 200 religious pressure of this city''s majority religion to this city and every city within 6 tiles. At most once every 20 turns per city (Standard speed); completing it during the cooldown applies no pressure.[NEWLINE][NEWLINE]Requires: an Entertainment Complex district and a majority religion with the Sacred Festival belief.'),

    -- Water Park project
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_WATER_NAME',       '神圣祭典（海滨）'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_WATER_NAME',       'Sacred Festival (Coastal)'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_WATER_SHORT_NAME', '神圣祭典（海滨）'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_WATER_SHORT_NAME', 'Sacred Festival (Coastal)'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_WATER_DESCRIPTION',
     '城市项目。完成时，向本城及6单元格内的城市施加一次200点本城主流宗教的压力。同一城市每20回合最多施加一次（标准速度），冷却期内完成不施加压力。[NEWLINE][NEWLINE]需要本城主流宗教带有“神圣祭典”信条，并建有“水上乐园”区域。'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_WATER_DESCRIPTION',
     'City project. On completion, applies 200 religious pressure of this city''s majority religion to this city and every city within 6 tiles. At most once every 20 turns per city (Standard speed); completing it during the cooldown applies no pressure.[NEWLINE][NEWLINE]Requires: a Water Park district and a majority religion with the Sacred Festival belief.'),

    -- Holy Site project
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_HOLY_SITE_NAME',       '神圣祭典（圣地）'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_HOLY_SITE_NAME',       'Sacred Festival (Holy Site)'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_HOLY_SITE_SHORT_NAME', '神圣祭典（圣地）'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_HOLY_SITE_SHORT_NAME', 'Sacred Festival (Holy Site)'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_HOLY_SITE_DESCRIPTION',
     '城市项目。完成时，向本城及6单元格内的城市施加一次200点本城主流宗教的压力。同一城市每20回合最多施加一次（标准速度），冷却期内完成不施加压力。[NEWLINE][NEWLINE]需要本城主流宗教带有“神圣祭典”信条，并建有带建筑的“圣地”区域。'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_HOLY_SITE_DESCRIPTION',
     'City project. On completion, applies 200 religious pressure of this city''s majority religion to this city and every city within 6 tiles. At most once every 20 turns per city (Standard speed); completing it during the cooldown applies no pressure.[NEWLINE][NEWLINE]Requires: a Holy Site district with a building and a majority religion with the Sacred Festival belief.'),

    -- Gate buildings, listed in the City Panel overview and as the projects' requirement
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_FOLLOWER_NAME',        '信奉神圣祭典'),
    ('en_US',      'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_FOLLOWER_NAME',        'Follows the Sacred Festival'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_FOLLOWER_DESCRIPTION', '本城主流宗教带有“神圣祭典”信条。'),
    ('en_US',      'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_FOLLOWER_DESCRIPTION', 'The majority religion of this city has the Sacred Festival belief.'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_SHRINE_NAME',          '神圣祭典：圣地建筑'),
    ('en_US',      'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_SHRINE_NAME',          'Sacred Festival: Holy Site Building'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_SHRINE_DESCRIPTION',   '本城主流宗教带有“神圣祭典”信条，且圣地中建有建筑。'),
    ('en_US',      'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_SHRINE_DESCRIPTION',   'The majority religion of this city has the Sacred Festival belief and its Holy Site has a building.');
