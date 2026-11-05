-- WP4 Watchtower text (InGame + FrontEnd UpdateText: the start screen shows the improvement name and description).
-- The button, the refusals and the War Cry are in Text_Actions; "Woods"/"树林" follows the official text.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME', '监视塔'),
    ('en_US',      'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME', 'Watchtower'),

    ('zh_Hans_CN', 'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_DESCRIPTION',
     '白银帝国特色改良。由白银的侦察系单位在本国领土之外建造，每个单位一次，升级后保留剩余次数。不可工作。[NEWLINE]白银单位驻守时视野+2，并能看穿树林和雨林；无单位驻守时仍持续提供视野。研究“保护地球”市政后，每座完好的监视塔为建造者提供+6 [ICON_Culture] 文化值和+6 [ICON_Tourism] 旅游业绩。'),
    ('en_US',      'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_DESCRIPTION',
     'Unique Silver Empire improvement. Built by a Silver Recon-class unit outside own borders, once per unit; the remaining build is kept when the unit upgrades. Cannot be worked.[NEWLINE]A Silver unit stationed on it gets +2 Sight and sees through Woods and Rainforest; the tower keeps providing vision while empty. After researching Conservation, each intact Watchtower gives its builder +6 [ICON_Culture] Culture and +6 [ICON_Tourism] Tourism.'),

    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT_NAME', '监视塔瞭望'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT_NAME', 'Watchtower Lookout'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT_DESCRIPTION', '位于监视塔上时，视野+2，并能看穿树林和雨林。'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT_DESCRIPTION', '+2 Sight and sees through Woods and Rainforest while on a Watchtower.');
