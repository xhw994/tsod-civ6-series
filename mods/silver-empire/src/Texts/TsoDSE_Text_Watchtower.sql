-- WP4 Watchtower text (InGame + FrontEnd UpdateText: the start screen shows the improvement name and description).
-- The button, the refusals and the War Cry are in Text_Actions; "Woods"/"树林" follows the official text.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME', '监视塔'),
    ('en_US',      'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME', 'Watchtower'),

    ('zh_Hans_CN', 'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_DESCRIPTION',
     '白银帝国特色改良。可由林海游侠在本国领土之外建造，提供视野。不可工作。[NEWLINE]白银单位驻守时+2视野，并能看穿树林和雨林。外国领土如果相邻监视塔即视为“神圣盟约”观察对象。'),
    ('en_US',      'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_DESCRIPTION',
     'Unique improvement of the Silver Empire. Built by Forest Rangers outside Silver territory, and provides vision. Cannot be worked.[NEWLINE]A Silver unit stationed on it gets +2 Sight and can see through Woods and Rainforest. A foreign civilization whose territory is next to the Watchtower counts as observed for Sacred Alliance.');
