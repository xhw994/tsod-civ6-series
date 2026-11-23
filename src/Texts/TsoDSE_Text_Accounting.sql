-- WP5 ledger text (InGame UpdateText): the names of the internal carrier buildings and the strings of the ledger panel (UI/TsoDSE_Sources).
-- The leader ability text is in Text_CivTrait because that file is the one loaded in the front end.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    -- Carrier buildings (one name per family; the bits are internal and never listed)
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_LEDGER_GROVE_NAME', '先祖林地旅游账本'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_LEDGER_GROVE_NAME', 'Ancestral Forest Tourism Ledger'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_LEDGER_TOWER_NAME', '监视塔账本'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_LEDGER_TOWER_NAME', 'Watchtower Ledger'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_LEDGER_FAVOR_NAME', '神圣盟约账本'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_LEDGER_FAVOR_NAME', 'Sacred Alliance Ledger'),

    -- Ledger panel
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SOURCES_BUTTON', '白银账本'),
    ('en_US',      'LOC_TSOD_SILVER_SOURCES_BUTTON', 'Silver Ledger'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SOURCES_TITLE', '白银账本'),
    ('en_US',      'LOC_TSOD_SILVER_SOURCES_TITLE', 'Silver Ledger'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SOURCES_FAVOR_HEADER', '神圣盟约：{1_num} [ICON_Favor] 外交支持/回合'),
    ('en_US',      'LOC_TSOD_SILVER_SOURCES_FAVOR_HEADER', 'Sacred Alliance: {1_num} [ICON_Favor] Favor per turn'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SOURCES_FAVOR_FRIENDS', '宣布友谊或结盟的文明：{1_num} 个'),
    ('en_US',      'LOC_TSOD_SILVER_SOURCES_FAVOR_FRIENDS', 'Civilizations with friendship or alliance: {1_num}'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SOURCES_FAVOR_ALLIES', '其中的盟友：{1_num} 个（每个再+2）'),
    ('en_US',      'LOC_TSOD_SILVER_SOURCES_FAVOR_ALLIES', 'Of which allies: {1_num} (+2 more each)'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SOURCES_FAVOR_TOWERS', '被境外监视塔观察的文明：{1_num} 个'),
    ('en_US',      'LOC_TSOD_SILVER_SOURCES_FAVOR_TOWERS', 'Civilizations observed by Watchtowers: {1_num}'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SOURCES_TOWER_HEADER', '监视塔：{1_num} 座完好，+{2_num} [ICON_Culture] 文化值、+{2_num} [ICON_Tourism] 旅游业绩'),
    ('en_US',      'LOC_TSOD_SILVER_SOURCES_TOWER_HEADER', 'Watchtowers: {1_num} intact, +{2_num} [ICON_Culture] Culture and +{2_num} [ICON_Tourism] Tourism'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SOURCES_GROVE_HEADER', '先祖林地额外旅游：+{1_num} [ICON_Tourism] 旅游业绩'),
    ('en_US',      'LOC_TSOD_SILVER_SOURCES_GROVE_HEADER', 'Ancestral Forest extra tourism: +{1_num} [ICON_Tourism] Tourism'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SOURCES_GROVE_CITY', '{1_CityName}：魅力合计 {2_num}，+{3_num} [ICON_Tourism] 旅游业绩'),
    ('en_US',      'LOC_TSOD_SILVER_SOURCES_GROVE_CITY', '{1_CityName}: total Appeal {2_num}, +{3_num} [ICON_Tourism] Tourism'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SOURCES_LOCKED', '保护地球后开始计算。'),
    ('en_US',      'LOC_TSOD_SILVER_SOURCES_LOCKED', 'Counted after Conservation.');
