-- Civ ability text, the Suspension Workshop and City Panel button text, and leader ability text (IG + FE UpdateText: the start screen shows trait names and descriptions).

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_NAME',        '生命静滞'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_NAME',        'Life Suspension'),
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_DESCRIPTION',
     '城市没有自然人口增长。每点人口额外提供 +2 [ICON_Food] 食物，已有人口不会因食物不足而减少。[NEWLINE]区域所在及相邻的雪地和冻土单元格 +1 [ICON_Production] 生产力、+2 [ICON_Gold] 金币。[NEWLINE]首都建成时获得 3 [ICON_Citizen] 人口与 1 枚龙卵：全国每座城市每隔数回合产出 1 枚。“欣喜若狂”城市的溢出 [ICON_Amenities] 宜居度转为额外龙卵孵化进度。[NEWLINE]城市认领或自动分配到龙卵后：该城 +1 [ICON_Citizen] 人口，不受住房限制。'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_DESCRIPTION',
     'Cities do not grow naturally. Each [ICON_Citizen] Citizen provides +2 [ICON_Food] Food, and existing population is never lost to a lack of Food.[NEWLINE]Snow and Tundra tiles with or adjacent to a district get +1 [ICON_Production] Production and +2 [ICON_Gold] Gold.[NEWLINE]The capital starts with 3 [ICON_Citizen] population and 1 Dragon Egg. Every city produces 1 Dragon Egg every few turns. [ICON_Amenities] Amenities beyond the Ecstatic threshold in a city turn into additional Dragon Egg hatching progress.[NEWLINE]When a city claims a Dragon Egg or is automatically assigned one: +1 [ICON_Citizen] population in that city, ignoring Housing.'),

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
    ('en_US',      'LOC_TSOD_TALRONDE_EGG_AUTO_OFF_DESCRIPTION',       'Off. Eggs are claimed by hand from the City Panel. Click to turn on automatic assignment.');
