-- Civ ability text, the Suspension Workshop and City Panel button text, and leader ability text (IG + FE UpdateText: the start screen shows trait names and descriptions).

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_NAME',        '生命静滞'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_NAME',        'Life Suspension'),
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_DESCRIPTION',
     '起始位置偏向雪地与冻土。[NEWLINE]城市没有自然增长；每点人口额外提供 +2 [ICON_Food] 食物，已有人口不会因雪地缺粮而减少。[NEWLINE]与市中心或秘银宝库相邻的雪地和冻土地块 +1 [ICON_Production] 生产力、+1 [ICON_Gold] 金币。[NEWLINE]首都建成时获得 3 点人口与 1 枚龙卵。龙卵存放在静滞车间：全国与各城每隔数回合各产出 1 枚；城市超出欣喜若狂门槛的宜居度转为孵化进度，进度满得 1 枚。[NEWLINE]在城市面板认领 1 枚龙卵：该城 +1 人口，不受住房限制；也可开启自动分配。'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_DESCRIPTION',
     'Start position favors Snow and Tundra.[NEWLINE]Cities do not grow naturally; each [ICON_Citizen] Citizen provides +2 [ICON_Food] Food, so existing population does not starve on barren land.[NEWLINE]Snow and Tundra tiles adjacent to the City Center or a Mithril Vault get +1 [ICON_Production] Production and +1 [ICON_Gold] Gold.[NEWLINE]The capital starts with 3 population and 1 Dragon Egg. Eggs are kept in the Suspension Workshop: the empire and every city each produce 1 every few turns, and Amenities beyond the Ecstatic threshold turn into hatching progress that yields 1 egg when full.[NEWLINE]Claim 1 egg from the City Panel: +1 [ICON_Citizen] population in that city, ignoring Housing. Eggs can also be assigned automatically.'),

    -- Suspension Workshop (national egg stock) and the City Panel buttons
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_STASIS_NAME',                    '静滞车间'),
    ('en_US',      'LOC_TSOD_TALRONDE_STASIS_NAME',                    'Suspension Workshop'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_EGG_CLAIM_NAME',                 '认领龙卵'),
    ('en_US',      'LOC_TSOD_TALRONDE_EGG_CLAIM_NAME',                 'Claim Dragon Egg'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_EGG_CLAIM_DESCRIPTION',          '消耗静滞车间的 1 枚龙卵，本城 +1 人口，不受住房限制。'),
    ('en_US',      'LOC_TSOD_TALRONDE_EGG_CLAIM_DESCRIPTION',          'Spend 1 Dragon Egg from the Suspension Workshop: +1 population in this city, ignoring Housing.'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_EGG_STOCK',                      '静滞车间库存：{1_Num} 枚龙卵'),
    ('en_US',      'LOC_TSOD_TALRONDE_EGG_STOCK',                      'Suspension Workshop stock: {1_Num} Dragon Eggs'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_EGG_HATCH',                      '孵化进度：{1_Num} / {2_Num}'),
    ('en_US',      'LOC_TSOD_TALRONDE_EGG_HATCH',                      'Hatching progress: {1_Num} / {2_Num}'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_EGG_FAIL_EMPTY',                 '静滞车间里没有龙卵。'),
    ('en_US',      'LOC_TSOD_TALRONDE_EGG_FAIL_EMPTY',                 'The Suspension Workshop has no Dragon Egg.'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_EGG_PAUSED',                     '成年礼进行中：龙卵的产出与孵化暂停。'),
    ('en_US',      'LOC_TSOD_TALRONDE_EGG_PAUSED',                     'Coming-of-Age Ceremony in progress: egg production and hatching are paused.'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_EGG_AUTO_NAME',                  '自动分配龙卵'),
    ('en_US',      'LOC_TSOD_TALRONDE_EGG_AUTO_NAME',                  'Automatic Egg Assignment'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_EGG_AUTO_ON_DESCRIPTION',        '已开启。每个回合开始，库存龙卵按首都、低人口城、宜居度较高的城的权重逐枚认领。点击关闭。'),
    ('en_US',      'LOC_TSOD_TALRONDE_EGG_AUTO_ON_DESCRIPTION',        'On. At the start of each turn, stocked eggs are claimed one by one, favoring the capital, low-population cities, and cities with more Amenities. Click to turn off.'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_EGG_AUTO_OFF_DESCRIPTION',       '已关闭。龙卵只在城市面板手动认领。点击开启自动分配。'),
    ('en_US',      'LOC_TSOD_TALRONDE_EGG_AUTO_OFF_DESCRIPTION',       'Off. Eggs are claimed by hand from the City Panel. Click to turn on automatic assignment.'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_NAME',          '安达尔'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_NAME',          'Speaker Andar'),
    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_DESCRIPTION',   '安达尔的领袖能力。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_DESCRIPTION',   'Leader ability of Speaker Andar.'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_HERAGOR_NAME',        '赫拉戈尔'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_HERAGOR_NAME',        'Heragor'),
    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_HERAGOR_DESCRIPTION', '赫拉戈尔的领袖能力。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_HERAGOR_DESCRIPTION', 'Leader ability of Heragor.'),

    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_ENYA_NAME',           '恩雅'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_ENYA_NAME',           'Enya'),
    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_ENYA_DESCRIPTION',    '恩雅的领袖能力。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_ENYA_DESCRIPTION',    'Leader ability of Enya.');
