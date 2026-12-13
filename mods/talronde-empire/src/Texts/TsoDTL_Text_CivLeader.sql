-- Chinese and English text for the civilization, the three leaders and the capital (IG + FE UpdateText).
-- INSERT OR REPLACE because the file is loaded once by FrontEnd and once by InGame. Trait text is in TsoDTL_Text_CivTrait.sql.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    -- Civ and leaders
    ('zh_Hans_CN', 'LOC_CIVILIZATION_TSOD_TALRONDE_NAME',        '塔尔隆德'),
    ('en_US',      'LOC_CIVILIZATION_TSOD_TALRONDE_NAME',        'Talronde'),
    ('zh_Hans_CN', 'LOC_CIVILIZATION_TSOD_TALRONDE_DESCRIPTION', '塔尔隆德'),
    ('en_US',      'LOC_CIVILIZATION_TSOD_TALRONDE_DESCRIPTION', 'Talronde'),
    ('zh_Hans_CN', 'LOC_CIVILIZATION_TSOD_TALRONDE_ADJECTIVE',   '塔尔隆德的'),
    ('en_US',      'LOC_CIVILIZATION_TSOD_TALRONDE_ADJECTIVE',   'Talronde'),
    ('zh_Hans_CN', 'LOC_LEADER_TSOD_TALRONDE_ANDAR_NAME',        '安达尔'),
    ('en_US',      'LOC_LEADER_TSOD_TALRONDE_ANDAR_NAME',        'Speaker Andar'),
    ('zh_Hans_CN', 'LOC_LEADER_TSOD_TALRONDE_HERAGOR_NAME',      '赫拉戈尔'),
    ('en_US',      'LOC_LEADER_TSOD_TALRONDE_HERAGOR_NAME',      'Heragor'),
    ('zh_Hans_CN', 'LOC_LEADER_TSOD_TALRONDE_ENYA_NAME',         '恩雅'),
    ('en_US',      'LOC_LEADER_TSOD_TALRONDE_ENYA_NAME',         'Enya'),
    -- Capital (volume 4, chapter 879, line 5411)
    ('zh_Hans_CN', 'LOC_CITY_NAME_TSOD_TALRONDE_001',             '阿贡多尔'),
    ('en_US',      'LOC_CITY_NAME_TSOD_TALRONDE_001',             'Agondale');
