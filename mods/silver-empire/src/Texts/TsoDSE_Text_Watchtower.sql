-- WP4 Watchtower text (InGame + FrontEnd UpdateText: the start screen shows the improvement name and description).
-- The button, the refusals and the War Cry are in Text_Actions; "Woods"/"树林" follows the official text.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME', '监视塔'),
    ('en_US',      'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME', 'Watchtower'),

    ('zh_Hans_CN', 'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_DESCRIPTION',
     '白银特色境外改良，由林海游侠建造（每名1座），不可工作。空塔持续提供视野，白银单位驻守视野+2并穿透林地；相邻外国领土即计为“神圣盟约”观察对象。'),
    ('en_US',      'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_DESCRIPTION',
     'Unique foreign improvement built by Forest Rangers (1 each); unworkable. Grants persistent vision while empty and +2 Sight through Woods/Rainforest when garrisoned; marks adjacent foreign civilizations as observed for Sacred Alliance.');
