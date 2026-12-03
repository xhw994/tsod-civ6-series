-- WP6 Star Temple text (InGame + FrontEnd UpdateText: the start screen lists the unit). The crash button and War Cry are in Text_Actions, the garden in Text_SereneGarden.
-- English names are working candidates, to be proofread before release.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_NAME', '群星圣殿'),
    ('en_US',      'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_NAME', 'Sacred Stars Temple'),

    ('zh_Hans_CN', 'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_DESCRIPTION',
     '白银帝国特色战斗单位。研究“机械”后，可通过国家项目“改造深层动力舱”取得，每个白银玩家整局一次。[NEWLINE]存续期间，拥有已完工先祖林地的城市 [ICON_Faith] 信仰+5%，研究“弹道学”后+10%，研究“高级弹道学”后+15%；并且每隔20（弹道学后15，高级弹道学后10）回合（标准速度，其他速度按比例）随机获得一项尚未触发的科技尤里卡。圣殿主动坠毁或阵亡后，解锁奇观“静谧花园”。'),
    ('en_US',      'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_DESCRIPTION',
     'Unique Silver Empire combat unit. After researching Machinery, it can be obtained once per Silver player through the national project Retrofit Deep Power Chamber.[NEWLINE]While it exists, cities with a finished Ancestral Forest get +5% [ICON_Faith] Faith, +10% after Ballistics and +15% after Advanced Ballistics. Every 20 turns (15 after Ballistics, 10 after Advanced Ballistics; standard speed, scaled by game speed) it also grants a random technology eureka not yet triggered. After the Temple is crashed or killed in battle, the wonder Tranquil Garden is unlocked.'),

    -- Growth steps: Ballistics 70/85, Advanced Ballistics 100/90 (melee/ranged). The preview line is shown in the ranged combat preview only.
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_NAME', '第一次修复'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_NAME', 'First Repair'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_DESCRIPTION', '研究弹道学后：近战战斗力+20，远程战斗力+25。响应率高于80%。'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_DESCRIPTION', 'After Ballistics: +20 melee Combat Strength and +25 ranged Combat Strength. Response rate above 80%.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_PREVIEW', '+{1_Amount} 第一次修复'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_PREVIEW', '+{1_Amount} First Repair'),

    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_NAME', '换装反重力阵列'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_NAME', 'Retrofit Anti-gravity Array'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_DESCRIPTION', '研究高级弹道学后：近战战斗力再+30，远程战斗力再+5。响应率高于90%。'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_DESCRIPTION', 'After Advanced Ballistics: a further +30 melee Combat Strength and +5 ranged Combat Strength. Response rate above 90%.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_PREVIEW', '+{1_Amount} 换装反重力阵列'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_PREVIEW', '+{1_Amount} Retrofit Anti-gravity Array'),

    -- Refit project
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_NAME', '改造深层动力舱'),
    ('en_US',      'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_NAME', 'Retrofit Deep Power Chamber'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_SHORT_NAME', '改造深层动力舱'),
    ('en_US',      'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_SHORT_NAME', 'Retrofit Deep Power Chamber'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_DESCRIPTION',
     '借助新技术修复衰退中的群星圣殿，完成后获得群星圣殿。城市周围没有空位时，圣殿保留到有空位的下回合再降落。'),
    ('en_US',      'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_DESCRIPTION',
     'Repairs the declining Sacred Stars Temple with new technology and grants the Sacred Stars Temple on completion. If no tile around the city is free, the Temple waits and lands on a later turn.'),

    -- Names of the internal carrier (never shown in the city list)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_EUREKA_MESSAGE', '群星圣殿破译了一份古代档案，获得了一项科技尤里卡。'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_EUREKA_MESSAGE', 'The Sacred Stars Temple deciphered an ancient archive and triggered a technology eureka.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_EUREKA_SUMMARY', '圣殿的尤里卡'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_EUREKA_SUMMARY', 'Temple eureka'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_TEMPLE_ALIVE_NAME', '群星圣殿存续'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_TEMPLE_ALIVE_NAME', 'Sacred Stars Temple Active'),

    -- Notifications (slot USER_DEFINED_7)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_READY_MESSAGE', '群星圣殿的修复已完成，圣殿已降落就位。'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_READY_MESSAGE', 'The Sacred Stars Temple has been repaired and has landed.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_READY_SUMMARY', '群星圣殿就位'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_READY_SUMMARY', 'Sacred Stars Temple Ready'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_WAITING_MESSAGE', '修复已完成，但城市周围没有可供群星圣殿降落的空位。腾出空位后，圣殿会在下一回合降落。'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_WAITING_MESSAGE', 'The refit is done, but no tile around the city is free for the Sacred Stars Temple. It will land on the next turn after a tile is cleared.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_WAITING_SUMMARY', '圣殿等待降落'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_WAITING_SUMMARY', 'Sacred Stars Temple Waiting'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_FALLEN_MESSAGE', '群星圣殿在战斗中陨落。奇观“静谧花园”已开放，任一城市都可以建造。'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_FALLEN_MESSAGE', 'The Sacred Stars Temple has fallen in battle. The wonder Tranquil Garden is now open; any city can build it.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_FALLEN_SUMMARY', '群星圣殿陨落'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_FALLEN_SUMMARY', 'Sacred Stars Temple Fallen'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_CRASHED_MESSAGE', '奇观“静谧花园”已开放，任一城市都可以建造。'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_CRASHED_MESSAGE', 'The wonder Tranquil Garden is now open; any city can build it.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_CRASHED_SUMMARY', '静谧花园可安置'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_CRASHED_SUMMARY', 'Tranquil Garden Available');
