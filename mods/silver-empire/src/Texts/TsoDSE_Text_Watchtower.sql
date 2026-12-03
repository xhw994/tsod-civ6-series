-- WP4 Watchtower text (InGame + FrontEnd UpdateText: the start screen shows the improvement name and description).
-- The button, the refusals and the War Cry are in Text_Actions; "Woods"/"树林" follows the official text.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME', '监视塔'),
    ('en_US',      'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME', 'Watchtower'),

    ('zh_Hans_CN', 'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_DESCRIPTION',
     '白银帝国特色改良。由林海游侠在本国领土之外建造，每名游侠一座。不可工作。[NEWLINE]白银单位驻守时视野+2，并能看穿树林和雨林；无单位驻守时仍持续提供视野。每个与之相邻领土的主要文明按“神圣盟约”计为被观察，同一文明只计一次。'),
    ('en_US',      'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_DESCRIPTION',
     'Unique Silver Empire improvement. Built by a Forest Ranger outside own borders, one per Ranger. Cannot be worked.[NEWLINE]A Silver unit stationed on it gets +2 Sight and sees through Woods and Rainforest; the tower keeps providing vision while empty. Each major civilization whose territory is adjacent counts as observed for the Sacred Alliance, once per civilization.');
