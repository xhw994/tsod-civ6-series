-- Sacred Festival text (#78): the follower belief, its three city projects (one name and description) and the hidden project gate building.
-- The numbers match Core/TsoDTL_Belief.sql and the parameters of Scripts/TsoDTL_Belief.lua (tests/belief_tests.lua checks them).

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    -- Belief
    ('zh_Hans_CN', 'LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_NAME',       '神圣祭典'),
    ('en_US',      'LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_NAME',       'Sacred Festival'),
    ('zh_Hans_CN', 'LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION',
     '信奉该宗教且处于“欣喜若狂”状态的城市，对外施加的宗教压力+100%。信奉该宗教的城市可在娱乐中心、水上乐园或圣地开展“神圣祭典”项目：完成时向6单元格内的其他城市施加一次200点宗教压力，同一城市每20回合最多一次（标准速度）。'),
    ('en_US',      'LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION',
     'Cities following this religion that are Ecstatic exert +100% religious pressure. Cities following this religion can run the Sacred Festival project in an Entertainment Complex, a Water Park or a Holy Site: on completion it applies 200 religious pressure to every other city within 6 tiles, at most once every 20 turns per city (Standard speed).'),

    -- The three city projects (Entertainment Complex, Water Park, Holy Site) share these
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_NAME',       '神圣祭典'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_NAME',       'Sacred Festival'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION',
     '城市项目。完成时，向6单元格内的其他城市施加一次200点本城主流宗教的压力。同一城市每20回合最多一次（标准速度），冷却期内不能开展。[NEWLINE][NEWLINE]需要本城主流宗教带有“神圣祭典”信条，并建有“娱乐中心”“水上乐园”或“圣地”区域。'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_DESCRIPTION',
     'City project. On completion, applies 200 religious pressure of this city''s majority religion to every other city within 6 tiles. At most once every 20 turns per city (Standard speed); it cannot be run during the cooldown.[NEWLINE][NEWLINE]Requires: a majority religion with the Sacred Festival belief and an Entertainment Complex, Water Park or Holy Site district.'),

    -- Gate building, listed in the City Panel overview while the festival can be held
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_READY_NAME',        '神圣祭典：可开展'),
    ('en_US',      'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_READY_NAME',        'Sacred Festival: Ready'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_READY_DESCRIPTION', '本城主流宗教带有“神圣祭典”信条，建有娱乐中心、水上乐园或圣地区域，且祭典不在冷却期。'),
    ('en_US',      'LOC_BUILDING_TSOD_TALRONDE_FESTIVAL_READY_DESCRIPTION', 'The majority religion of this city has the Sacred Festival belief, the city has an Entertainment Complex, Water Park or Holy Site district, and the festival is not cooling down.');
