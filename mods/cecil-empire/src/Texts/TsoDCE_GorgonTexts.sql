-- Gorgon Platform rework text (#81): module abilities, aura combat previews, and the Module Refit button, window and preview lines.
-- Parameters: {n_Num} is a number, {n_Text} a list the caller has already localized, {1_Improvement} an improvement name.
INSERT
OR REPLACE INTO LocalizedText (Tag, LANGUAGE, Text)
VALUES
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_COMBAT_NAME', 'zh_Hans_CN', '作战火控型'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_COMBAT_DESCRIPTION',
        'zh_Hans_CN',
        '+15 [ICON_AntiAir_Large] 防空力量。[NEWLINE]2个单元格内的己方陆地战斗单位和停驻的空中单位+5 [ICON_Strength] 战斗力，攻城类单位+1 [ICON_Range] 射程。[NEWLINE]停驻的空中单位每回合回复10生命值。'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_NAME', 'zh_Hans_CN', '防守基建型'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_DESCRIPTION',
        'zh_Hans_CN',
        '+25 [ICON_AntiAir_Large] 防空力量，+2视野，可发现隐形单位。[NEWLINE]2个单元格内的己方单位每回合回复35生命值（移动或攻击后也可），战斗单位防御时+5 [ICON_Strength] 战斗力，攻城类单位+1 [ICON_Range] 射程。[NEWLINE]可建造铁路、堡垒或飞机跑道，共2次。[NEWLINE]和平停驻在开放边界的他国或城邦时，2个单元格内每座外国城市每回合+2 [ICON_Favor] 外交支持、+8 [ICON_Gold] 金币。'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_NAME', 'zh_Hans_CN', '后勤增产型'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DESCRIPTION',
        'zh_Hans_CN',
        '1个单元格内：[NEWLINE]有市民工作的己方改良地块产出+50%。[NEWLINE]无人工作的己方改良地块，75%产出计入所属城市。[NEWLINE]空运无主、敌方或己方未改良地块上的战略和奢侈品资源（奢侈品不可交易）；已拥有的奢侈品改为每回合+6 [ICON_Gold] 金币。'
    ),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DAWN_DESCRIPTION',
        'zh_Hans_CN',
        '2个单元格内：[NEWLINE]有市民工作的己方改良地块产出+50%。[NEWLINE]无人工作的己方改良地块，100%产出计入所属城市。[NEWLINE]空运无主、敌方或己方未改良地块上的战略和奢侈品资源（奢侈品不可交易）；已拥有的奢侈品改为每回合+6 [ICON_Gold] 金币。'
    ),
    (
        'LOC_TSOD_CE_GORGON_AURA_M1_MODIFIER',
        'zh_Hans_CN',
        '来自作战火控型戈尔贡平台的+{1_Amount} [ICON_Strength] 战斗力'
    ),
    (
        'LOC_TSOD_CE_GORGON_AURA_M1_AIR_MODIFIER',
        'zh_Hans_CN',
        '来自作战火控型戈尔贡平台的+{1_Amount} [ICON_Strength] 战斗力'
    ),
    (
        'LOC_TSOD_CE_GORGON_AURA_M2_DEFENSE_MODIFIER',
        'zh_Hans_CN',
        '来自防守基建型戈尔贡平台的+{1_Amount} [ICON_Strength] 防御战斗力'
    ),
    ('LOC_TSOD_CE_GORGON_REFIT_NAME', 'zh_Hans_CN', '模块整备'),
    (
        'LOC_TSOD_CE_GORGON_REFIT_DESCRIPTION',
        'zh_Hans_CN',
        '更换戈尔贡平台装配的模块。整备耗尽全部剩余移动力。'
    ),
    (
        'LOC_TSOD_CE_GORGON_MODAL_RULE',
        'zh_Hans_CN',
        '整备耗尽全部剩余移动力；在境外整备后，{1_Num}回合内不能再次整备。'
    ),
    ('LOC_TSOD_CE_GORGON_MODULE_CURRENT', 'zh_Hans_CN', '当前装配'),
    ('LOC_TSOD_CE_GORGON_MODULE_SELECT', 'zh_Hans_CN', '切换'),
    ('LOC_TSOD_CE_GORGON_REASON_CURRENT', 'zh_Hans_CN', '已装配此模块。'),
    ('LOC_TSOD_CE_GORGON_REASON_NO_MOVES', 'zh_Hans_CN', '没有剩余移动力。'),
    ('LOC_TSOD_CE_GORGON_REASON_COOLDOWN', 'zh_Hans_CN', '境外整备冷却中，还需{1_Num}回合。'),
    ('LOC_TSOD_CE_GORGON_REASON_NOT_TURN', 'zh_Hans_CN', '只能在自己的回合整备。'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_HEADER', 'zh_Hans_CN', '当前位置预览'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_NONE', 'zh_Hans_CN', '无'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_AURA_UNITS', 'zh_Hans_CN', '光环内的己方单位：{1_Num}个'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_HEAL_UNITS', 'zh_Hans_CN', '光环内的己方单位：{1_Num}个'),
    (
        'LOC_TSOD_CE_GORGON_PREVIEW_FOREIGN_CITIES',
        'zh_Hans_CN',
        '覆盖外国城市{1_Num}座：每回合+{2_Num} [ICON_Favor] 外交支持、+{3_Num} [ICON_Gold] 金币'
    ),
    ('LOC_TSOD_CE_GORGON_PREVIEW_NO_FOREIGN_CITY', 'zh_Hans_CN', '当前位置没有覆盖任何外国城市'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_CHARGES', 'zh_Hans_CN', '剩余建造次数：{1_Num} / {2_Num}'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_PLOTS_WORKED', 'zh_Hans_CN', '增产的在岗地块：{1_Num}块（+50%）'),
    (
        'LOC_TSOD_CE_GORGON_PREVIEW_PLOTS_IDLE',
        'zh_Hans_CN',
        '代耕的无人地块：{1_Num}块（{2_Num}%计入所属城市）'
    ),
    ('LOC_TSOD_CE_GORGON_PREVIEW_YIELD', 'zh_Hans_CN', '预计每回合增产：{1_Text}'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_STRATEGIC', 'zh_Hans_CN', '空运战略资源：{1_Text}'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_LUXURY', 'zh_Hans_CN', '空运奢侈品：{1_Text}'),
    (
        'LOC_TSOD_CE_GORGON_PREVIEW_LUXURY_GOLD',
        'zh_Hans_CN',
        '已拥有的奢侈品折算：每回合+{1_Num} [ICON_Gold] 金币'
    ),
    ('LOC_TSOD_CE_GORGON_BUILD_NAME', 'zh_Hans_CN', '在所在单元格建造{1_Improvement}（剩余{2_Num}次）'),
    ('LOC_TSOD_CE_GORGON_REASON_NO_CHARGES', 'zh_Hans_CN', '建造次数已用完。'),
    ('LOC_TSOD_CE_GORGON_REASON_NOT_SUPPORT', 'zh_Hans_CN', '需要先装配防守基建型。'),
    ('LOC_TSOD_CE_GORGON_REASON_BAD_PLOT', 'zh_Hans_CN', '此单元格无法建造。'),
    ('LOC_TSOD_CE_GORGON_FLEET_LABEL', 'zh_Hans_CN', '115号工程 · 空天链路'),
    ('LOC_PROJECT_TSOD_CE_DAWN_115_NAME', 'zh_Hans_CN', '115号工程：尘世黎明号'),
    ('LOC_PROJECT_TSOD_CE_DAWN_115_SHORT_NAME', 'zh_Hans_CN', '115号工程'),
    (
        'LOC_PROJECT_TSOD_CE_DAWN_115_DESCRIPTION',
        'zh_Hans_CN',
        '一次性帝国终局项目（需先研究“火箭技术”）。[NEWLINE]完成后获得+4时代分与+30 [ICON_Favor] 外交支持，并激活全帝国戈尔贡平台的空天链路：[NEWLINE][ICON_Bullet]所有现役与新造戈尔贡平台+1飞机容量（1→2）。[NEWLINE][ICON_Bullet]后勤增产型的作用范围扩展至2个单元格，无人改良地块代耕率提升至100%。[NEWLINE][ICON_Bullet]编队联动（上限12座）：每座在役戈尔贡平台使所有城市太空竞赛项目+5% [ICON_Production] 生产力（最高+60%），每2座使己方空中与攻城单位+1 [ICON_Strength] 战斗力（最高+6）。'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_DAWN_LINKED_NAME', 'zh_Hans_CN', '尘世黎明链路'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_DAWN_LINKED_DESCRIPTION',
        'zh_Hans_CN',
        '已接入115号工程空天链路：+1飞机容量，后勤增产型的作用范围扩展至2个单元格，无人改良地块代耕率提升至100%。'
    ),
    (
        'LOC_TSOD_CE_GORGON_FLEET_STR_MODIFIER',
        'zh_Hans_CN',
        '来自115号工程空天编队的+{1_Amount} [ICON_Strength] 战斗力'
    ),
    (
        'LOC_NOTIFICATION_TSOD_CE_DAWN_115_MESSAGE',
        'zh_Hans_CN',
        '115号工程完成'
    ),
    (
        'LOC_NOTIFICATION_TSOD_CE_DAWN_115_SUMMARY',
        'zh_Hans_CN',
        '“尘世黎明号”已升空，全帝国戈尔贡平台已接入空天链路（+4时代分，+30外交支持）。'
    ),
    (
        'LOC_TSOD_CE_GORGON_DAWN_STATUS',
        'zh_Hans_CN',
        '115号工程 · 空天链路（{1_Num} / {2_Num}） · 后勤增产范围2个单元格 · 代耕 100% · 载机槽 2 · 太空项目 +{3_Num}% · 空军与攻城 +{4_Num} 战斗力'
    ),
    (
        'LOC_TSOD_CE_GORGON_DAWN_FLEET_LIST',
        'zh_Hans_CN',
        '在役编队：{1_Text}'
    );

INSERT
OR REPLACE INTO BaseGameText (Tag, Text)
VALUES
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_COMBAT_NAME', 'Combat Fire Control'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_COMBAT_DESCRIPTION',
        '+15 [ICON_AntiAir_Large] Anti-Air Strength.[NEWLINE]Friendly land combat units and based air units within 2 tiles get +5 [ICON_Strength] Combat Strength; Siege class units also get +1 [ICON_Range] Range.[NEWLINE]Based air units heal 10 HP each turn.'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_NAME', 'Defense and Infrastructure'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_DESCRIPTION',
        '+25 [ICON_AntiAir_Large] Anti-Air Strength, +2 sight, and reveals stealth units.[NEWLINE]Friendly units within 2 tiles heal +35 HP per turn, even after moving or attacking; combat units get +5 [ICON_Strength] Combat Strength when defending; Siege class units get +1 [ICON_Range] Range.[NEWLINE]Can build a Railroad, Fort or Airstrip, 2 times in total.[NEWLINE]At peace in open-border foreign or city-state territory: +2 [ICON_Favor] Diplomatic Favor and +8 [ICON_Gold] Gold per turn for each foreign city within 2 tiles.'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_NAME', 'Logistics and Harvest'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DESCRIPTION',
        'Within 1 tile:[NEWLINE]Own worked improved tiles get +50% yields.[NEWLINE]Own unworked improved tiles give 75% of their yields to their city.[NEWLINE]Airlifts strategic and luxury resources (luxuries non-tradable) from unowned, enemy or own unimproved tiles; a luxury already owned gives +6 [ICON_Gold] Gold per turn instead.'
    ),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DAWN_DESCRIPTION',
        'Within 2 tiles:[NEWLINE]Own worked improved tiles get +50% yields.[NEWLINE]Own unworked improved tiles give 100% of their yields to their city.[NEWLINE]Airlifts strategic and luxury resources (luxuries non-tradable) from unowned, enemy or own unimproved tiles; a luxury already owned gives +6 [ICON_Gold] Gold per turn instead.'
    ),
    (
        'LOC_TSOD_CE_GORGON_AURA_M1_MODIFIER',
        '+{1_Amount} [ICON_Strength] Combat Strength from a Combat Fire Control Gorgon Platform'
    ),
    (
        'LOC_TSOD_CE_GORGON_AURA_M1_AIR_MODIFIER',
        '+{1_Amount} [ICON_Strength] Combat Strength from a Combat Fire Control Gorgon Platform'
    ),
    (
        'LOC_TSOD_CE_GORGON_AURA_M2_DEFENSE_MODIFIER',
        '+{1_Amount} [ICON_Strength] Combat Strength when defending, from a Defense and Infrastructure Gorgon Platform'
    ),
    ('LOC_TSOD_CE_GORGON_REFIT_NAME', 'Module Refit'),
    (
        'LOC_TSOD_CE_GORGON_REFIT_DESCRIPTION',
        'Change the module fitted to this Gorgon Platform. Refitting uses all remaining movement.'
    ),
    (
        'LOC_TSOD_CE_GORGON_MODAL_RULE',
        'Refitting uses all remaining movement. After refitting outside own territory, the platform cannot be refitted again for {1_Num} {1_Num : plural 1?turn; other?turns;}.'
    ),
    ('LOC_TSOD_CE_GORGON_MODULE_CURRENT', 'Fitted'),
    ('LOC_TSOD_CE_GORGON_MODULE_SELECT', 'Switch'),
    ('LOC_TSOD_CE_GORGON_REASON_CURRENT', 'This module is already fitted.'),
    ('LOC_TSOD_CE_GORGON_REASON_NO_MOVES', 'No movement left.'),
    (
        'LOC_TSOD_CE_GORGON_REASON_COOLDOWN',
        'Refit cooldown outside own territory: {1_Num} more {1_Num : plural 1?turn; other?turns;}.'
    ),
    ('LOC_TSOD_CE_GORGON_REASON_NOT_TURN', 'Can only be refitted during its owner''s turn.'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_HEADER', 'Preview at Current Position'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_NONE', 'None'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_AURA_UNITS', 'Friendly units in the aura: {1_Num}'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_HEAL_UNITS', 'Friendly units in the aura: {1_Num}'),
    (
        'LOC_TSOD_CE_GORGON_PREVIEW_FOREIGN_CITIES',
        'Foreign cities covered: {1_Num}, +{2_Num} [ICON_Favor] Diplomatic Favor and +{3_Num} [ICON_Gold] Gold per turn'
    ),
    ('LOC_TSOD_CE_GORGON_PREVIEW_NO_FOREIGN_CITY', 'No foreign city is covered at this position'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_CHARGES', 'Construction charges left: {1_Num} / {2_Num}'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_PLOTS_WORKED', 'Boosted worked tiles: {1_Num} (+50%)'),
    (
        'LOC_TSOD_CE_GORGON_PREVIEW_PLOTS_IDLE',
        'Unworked tiles farmed for their cities: {1_Num} ({2_Num}% credited to the owning city)'
    ),
    ('LOC_TSOD_CE_GORGON_PREVIEW_YIELD', 'Estimated gain per turn: {1_Text}'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_STRATEGIC', 'Airlifted strategic resources: {1_Text}'),
    ('LOC_TSOD_CE_GORGON_PREVIEW_LUXURY', 'Airlifted luxury resources: {1_Text}'),
    (
        'LOC_TSOD_CE_GORGON_PREVIEW_LUXURY_GOLD',
        'Luxuries already owned converted to +{1_Num} [ICON_Gold] Gold per turn'
    ),
    ('LOC_TSOD_CE_GORGON_BUILD_NAME', 'Build {1_Improvement} on this tile ({2_Num} left)'),
    ('LOC_TSOD_CE_GORGON_REASON_NO_CHARGES', 'No construction charges left.'),
    ('LOC_TSOD_CE_GORGON_REASON_NOT_SUPPORT', 'Requires the Defense and Infrastructure module.'),
    ('LOC_TSOD_CE_GORGON_REASON_BAD_PLOT', 'Cannot build on this tile.'),
    ('LOC_TSOD_CE_GORGON_FLEET_LABEL', 'Project 115: Sky Link'),
    ('LOC_PROJECT_TSOD_CE_DAWN_115_NAME', 'Project 115: Dawn of the Mortal World'),
    ('LOC_PROJECT_TSOD_CE_DAWN_115_SHORT_NAME', 'Project 115'),
    (
        'LOC_PROJECT_TSOD_CE_DAWN_115_DESCRIPTION',
        'One-time empire capstone project (requires Rocketry).[NEWLINE]On completion, grants +4 Era Score and +30 [ICON_Favor] Diplomatic Favor, and activates the Sky Link across all Gorgon Platforms:[NEWLINE][ICON_Bullet]All active and future Gorgon Platforms gain +1 air slot (1 to 2).[NEWLINE][ICON_Bullet]The Logistics and Harvest module''s range expands to 2 tiles; unworked tile farming rises to 100%.[NEWLINE][ICON_Bullet]Fleet link (up to 12 active): +5% [ICON_Production] Production toward Space Race projects in all cities per active Gorgon (up to +60%), and +1 [ICON_Strength] Combat Strength to Air and Siege units per 2 active Gorgons (up to +6).'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_DAWN_LINKED_NAME', 'Dawn Sky Link'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_DAWN_LINKED_DESCRIPTION',
        'Linked to Project 115: +1 air slot, the Logistics and Harvest module reaches 2 tiles, and 100% yield credit from unworked improved tiles.'
    ),
    (
        'LOC_TSOD_CE_GORGON_FLEET_STR_MODIFIER',
        '+{1_Amount} [ICON_Strength] Combat Strength from the Project 115 Sky Fleet'
    ),
    (
        'LOC_NOTIFICATION_TSOD_CE_DAWN_115_MESSAGE',
        'Project 115 Complete'
    ),
    (
        'LOC_NOTIFICATION_TSOD_CE_DAWN_115_SUMMARY',
        'Dawn of the Mortal World has launched. All Gorgon Platforms are now linked to the Sky Fleet (+4 Era Score, +30 Diplomatic Favor).'
    ),
    (
        'LOC_TSOD_CE_GORGON_DAWN_STATUS',
        'Project 115: Sky Link ({1_Num} / {2_Num}) - Logistics range 2, Farming 100%, Air Slots 2, Space Race +{3_Num}%, Air & Siege +{4_Num} Strength'
    ),
    (
        'LOC_TSOD_CE_GORGON_DAWN_FLEET_LIST',
        'Active fleet: {1_Text}'
    );
