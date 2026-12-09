-- Silver Ledger text (InGame UpdateText): the entry in the Reports list and the window it opens (UI/TsoDSE_Ledger.xml, .lua).
-- The numbers come from the player properties TsoDSE_Accounting.lua writes; the _VALUE_ keys only format them.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_BUTTON', '白银账本'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_BUTTON', 'Silver Ledger'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_TITLE', '白银账本'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_TITLE', 'Silver Ledger'),

    -- Ancestral Forest
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_GROVE_HEADER', '先祖林地'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_GROVE_HEADER', 'Ancestral Forest'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_GROVE_TOTAL', '额外旅游业绩（研究“保护地球”后）'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_GROVE_TOTAL', 'Extra Tourism (after Conservation)'),

    -- Watchtowers
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_TOWER_HEADER', '监视塔'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_TOWER_HEADER', 'Watchtowers'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_TOWER_COUNT', '完好的监视塔'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_TOWER_COUNT', 'Intact Watchtowers'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_TOWER_OBSERVED', '被观察到的主要文明'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_TOWER_OBSERVED', 'Major civilizations observed'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_TOWER_YIELD', '全国旅游业绩加成（研究“保护地球”后）'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_TOWER_YIELD', 'Empire-wide Tourism bonus (after Conservation)'),

    -- Sacred Alliance support: friends and allies + 2 per ally + observed = total
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_COVENANT_HEADER', '神圣盟约'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_COVENANT_HEADER', 'Sacred Alliance'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_FAVOR_FRIENDS', '宣布友谊或结盟的主要文明（每个+1）'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_FAVOR_FRIENDS', 'Friendship or alliance (+1 each)'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_FAVOR_ALLIES', '其中结盟的主要文明（再+2）'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_FAVOR_ALLIES', 'Of which allied (+2 more each)'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_FAVOR_OBSERVED', '被监视塔观察到的主要文明（每个+1）'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_FAVOR_OBSERVED', 'Observed by Watchtowers (+1 each)'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_FAVOR_TOTAL', '每回合外交支持'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_FAVOR_TOTAL', 'Diplomatic Favor per turn'),

    -- Value formats ({1_Num} is the number read from the property)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_VALUE_TOURISM', '+{1_Num} [ICON_Tourism]'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_VALUE_TOURISM', '+{1_Num} [ICON_Tourism]'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_VALUE_PERCENT', '+{1_Num}%'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_VALUE_PERCENT', '+{1_Num}%'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_LEDGER_VALUE_FAVOR', '+{1_Num} [ICON_Favor]'),
    ('en_US',      'LOC_TSOD_SILVER_LEDGER_VALUE_FAVOR', '+{1_Num} [ICON_Favor]');
