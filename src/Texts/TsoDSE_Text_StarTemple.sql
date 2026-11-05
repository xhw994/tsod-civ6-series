-- WP6 Star Temple text (InGame + FrontEnd UpdateText: the start screen lists the unit). The crash button and War Cry are in Text_Actions, the garden in Text_QuietGarden.
-- English names are working candidates, to be proofread before release.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_NAME', '群星圣殿'),
    ('en_US',      'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_NAME', 'Star Temple'),

    ('zh_Hans_CN', 'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_DESCRIPTION',
     '白银帝国特色单位。只能通过国家项目“改造深层动力舱”取得，每个白银玩家整局一次；不能训练、购买或合编。移动力1，射程2，每回合维护费6 [ICON_Gold] 金币。响应率70%。[NEWLINE]存续期间，拥有已完工先祖林地的城市 [ICON_Faith] 信仰+15%。圣殿主动坠毁或阵亡后，开放项目“安置静谧花园”；解散不会开放。'),
    ('en_US',      'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_DESCRIPTION',
     'Unique Silver Empire unit. Obtained only through the national project Deep Power Chamber Refit, once per Silver player; cannot be trained, purchased or formed into a corps. 1 Movement, Range 2, upkeep 6 [ICON_Gold] Gold per turn. Response rate 70%.[NEWLINE]While it exists, cities with a finished Ancestral Grove get +15% [ICON_Faith] Faith. After the Temple is crashed or killed, the project Settle the Quiet Garden opens; disbanding it does not open it.'),

    -- Growth steps: Ballistics 70/85, Advanced Ballistics 100/90 (melee/ranged). The preview line is shown in the ranged combat preview only.
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_NAME', '第一次修复'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_NAME', 'First Repair'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_DESCRIPTION', '研究弹道学后：近战战斗力+20，远程战斗力+25。响应率提升到80%。'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_DESCRIPTION', 'After Ballistics: +20 melee Combat Strength and +25 ranged Combat Strength. Response rate rises to 80%.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_PREVIEW', '+{1_Amount} 第一次修复'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_PREVIEW', '+{1_Amount} First Repair'),

    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_NAME', '换装反重力阵列'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_NAME', 'Anti-gravity Array Refit'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_DESCRIPTION', '研究高级弹道学后：近战战斗力再+30，远程战斗力再+5。响应率提升到90%。'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_DESCRIPTION', 'After Advanced Ballistics: a further +30 melee Combat Strength and +5 ranged Combat Strength. Response rate rises to 90%.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_PREVIEW', '+{1_Amount} 换装反重力阵列'),
    ('en_US',      'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_PREVIEW', '+{1_Amount} Anti-gravity Array Refit'),

    -- Refit project
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_NAME', '改造深层动力舱'),
    ('en_US',      'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_NAME', 'Deep Power Chamber Refit'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_SHORT_NAME', '改造深层动力舱'),
    ('en_US',      'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_SHORT_NAME', 'Power Chamber Refit'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_DESCRIPTION',
     '借助新技术修复衰退中的群星圣殿。需要已研究机械。完成后获得群星圣殿，每个白银玩家整局一次；城市周围没有空位时，圣殿保留到有空位的下回合再降落。'),
    ('en_US',      'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_DESCRIPTION',
     'Repairs the declining Star Temple with new technology. Requires Machinery. Grants the Star Temple, once per Silver player; if no tile around the city is free, the Temple waits and lands on a later turn.'),

    -- Names of the internal carrier (never shown in the city list)
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_TEMPLE_ALIVE_NAME', '群星圣殿存续'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_TEMPLE_ALIVE_NAME', 'Star Temple Active'),

    -- Notifications (slot USER_DEFINED_7)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_READY_MESSAGE', '群星圣殿的修复已完成，圣殿已降落就位。'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_READY_MESSAGE', 'The Star Temple has been repaired and has landed.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_READY_SUMMARY', '群星圣殿就位'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_READY_SUMMARY', 'Star Temple Ready'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_WAITING_MESSAGE', '修复已完成，但城市周围没有可供群星圣殿降落的空位。腾出空位后，圣殿会在下一回合降落。'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_WAITING_MESSAGE', 'The refit is done, but no tile around the city is free for the Star Temple. It will land on the next turn after a tile is cleared.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_WAITING_SUMMARY', '圣殿等待降落'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_WAITING_SUMMARY', 'Star Temple Waiting'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_FALLEN_MESSAGE', '群星圣殿在战斗中陨落。项目“安置静谧花园”已开放。'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_FALLEN_MESSAGE', 'The Star Temple has fallen in battle. The project Settle the Quiet Garden is now open.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_FALLEN_SUMMARY', '群星圣殿陨落'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_FALLEN_SUMMARY', 'Star Temple Fallen'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_CRASHED_MESSAGE', '项目“安置静谧花园”已开放。'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_CRASHED_MESSAGE', 'The project Settle the Quiet Garden is now open.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_TEMPLE_CRASHED_SUMMARY', '静谧花园可安置'),
    ('en_US',      'LOC_TSOD_SILVER_TEMPLE_CRASHED_SUMMARY', 'Quiet Garden Available');
