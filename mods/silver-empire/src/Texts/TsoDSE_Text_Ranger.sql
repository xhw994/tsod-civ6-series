-- WP16 Forest Ranger text (InGame + FrontEnd UpdateText: the start screen lists the unit). English names are working candidates, to be proofread before release.
-- The promotions reuse the official names and descriptions, so no promotion text is defined here.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_UNIT_TSOD_SILVER_RANGER_NAME', '林海游侠'),
    ('en_US',      'LOC_UNIT_TSOD_SILVER_RANGER_NAME', 'Forest Ranger'),

    ('zh_Hans_CN', 'LOC_UNIT_TSOD_SILVER_RANGER_DESCRIPTION',
     '白银特色远程侦察单位，研究“箭术”后解锁，可用 [ICON_Faith] 信仰购买，且拥有上限等于已完工先祖林地数。其远程战斗力随科技增长，在树林和雨林中移动不消耗额外移动力。[NEWLINE]可在境外建造一座监视塔。受伤不降低战斗力，生命值低于40%时+5 [ICON_Strength] 战斗力。'),
    ('en_US',      'LOC_UNIT_TSOD_SILVER_RANGER_DESCRIPTION',
     'Silver unique ranged recon unit, unlocked by Archery. Can be purchased with [ICON_Faith] Faith, and the number owned cannot exceed the number of finished Ancestral Forests. Its ranged strength grows with technology, and it pays no extra movement cost in Woods and Rainforest.[NEWLINE]Can build one Watchtower outside Silver territory. Wounds do not lower its combat strength, and it gets +5 [ICON_Strength] Combat Strength below 40% health.'),

    ('zh_Hans_CN', 'LOC_PROMOTION_CLASS_TSOD_SILVER_RANGER_NAME', '林海游侠'),
    ('en_US',      'LOC_PROMOTION_CLASS_TSOD_SILVER_RANGER_NAME', 'Forest Ranger'),

    ('zh_Hans_CN', 'LOC_RESOURCE_TSOD_SILVER_RANGER_SLOT_NAME', '先祖林地数量'),
    ('en_US',      'LOC_RESOURCE_TSOD_SILVER_RANGER_SLOT_NAME', 'Ancestral Forest Count'),

    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_SILVER_HAIR_NAME', '银发超载'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_SILVER_HAIR_NAME', 'Silver Hair Overload'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_SILVER_HAIR_DESCRIPTION', '受伤不降低战斗力；生命值低于40%时，战斗力+5。'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_SILVER_HAIR_DESCRIPTION', 'Wounds do not lower Combat Strength. Below 40% health, +5 Combat Strength.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_SILVER_HAIR_BONUS_NAME', '银发超载'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_SILVER_HAIR_BONUS_NAME', 'Silver Hair Overload'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_SILVER_HAIR_BONUS_DESCRIPTION', '生命值低于40%，战斗力+5。'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_SILVER_HAIR_BONUS_DESCRIPTION', 'Below 40% health: +5 Combat Strength.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_SILVER_HAIR_PREVIEW', '+{1_Amount} 银发超载'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_SILVER_HAIR_PREVIEW', '+{1_Amount} Silver Hair Overload'),

    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_RANGER_MACHINERY_NAME', '机械弓弩'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_RANGER_MACHINERY_NAME', 'Mechanical Bows'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_RANGER_MACHINERY_DESCRIPTION', '研究机械后：远程战斗力+15。'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_RANGER_MACHINERY_DESCRIPTION', 'After Machinery: +15 ranged Combat Strength.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_RANGER_MACHINERY_PREVIEW', '+{1_Amount} 机械弓弩'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_RANGER_MACHINERY_PREVIEW', '+{1_Amount} Mechanical Bows'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_RANGER_RIFLING_NAME', '线膛枪管'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_RANGER_RIFLING_NAME', 'Rifled Barrels'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_RANGER_RIFLING_DESCRIPTION', '研究线膛枪后：远程战斗力+20。'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_RANGER_RIFLING_DESCRIPTION', 'After Rifling: +20 ranged Combat Strength.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_RANGER_RIFLING_PREVIEW', '+{1_Amount} 线膛枪管'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_RANGER_RIFLING_PREVIEW', '+{1_Amount} Rifled Barrels'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_RANGER_BALLISTICS_NAME', '弹道校准'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_RANGER_BALLISTICS_NAME', 'Ballistic Calibration'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_RANGER_BALLISTICS_DESCRIPTION', '研究弹道学后：远程战斗力+15。'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_RANGER_BALLISTICS_DESCRIPTION', 'After Ballistics: +15 ranged Combat Strength.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_RANGER_BALLISTICS_PREVIEW', '+{1_Amount} 弹道校准'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_RANGER_BALLISTICS_PREVIEW', '+{1_Amount} Ballistic Calibration');
