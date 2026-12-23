-- Gorgon Platform rework text (#81): module abilities, aura combat previews, and the Module Refit button, window and preview lines.
-- Parameters: {n_Num} is a number, {n_Text} a list the caller has already localized, {1_Improvement} an improvement name.
INSERT
OR REPLACE INTO LocalizedText (Tag, LANGUAGE, Text)
VALUES
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_COMBAT_NAME', 'zh_Hans_CN', '作战火控型'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_COMBAT_DESCRIPTION',
        'zh_Hans_CN',
        '+15 [ICON_AntiAir_Large] 防空力量。[NEWLINE][ICON_Bullet]1个单元格内的己方陆地战斗单位+5 [ICON_Strength] 战斗力，攻城类单位则+5 [ICON_Bombard] 炮击攻击力。[NEWLINE][ICON_Bullet]1个单元格内停驻的己方空中单位+5 [ICON_Strength] 战斗力，回合结束时回复10生命值。[NEWLINE][ICON_Bullet]新造的戈尔贡平台默认装配此模块。'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_NAME', 'zh_Hans_CN', '防守基建型'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_DESCRIPTION',
        'zh_Hans_CN',
        '+25 [ICON_AntiAir_Large] 防空力量，+2视野，显示视野范围内的隐形单位。[NEWLINE][ICON_Bullet]1个单元格内的己方单位每回合回复35生命值，移动或攻击后也能回复；己方战斗单位防御时+5 [ICON_Strength] 战斗力。[NEWLINE][ICON_Bullet]可在所在单元格建造铁路、堡垒或飞机跑道，共2次，切换模块不恢复次数。[NEWLINE][ICON_Bullet]和平停驻在边界开放的他国或城邦领土内时，2个单元格内每有一座外国城市，每回合+2 [ICON_Favor] 外交支持、+8 [ICON_Gold] 金币。'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_NAME', 'zh_Hans_CN', '云底种田型'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DESCRIPTION',
        'zh_Hans_CN',
        '1个单元格内：[NEWLINE][ICON_Bullet]有市民工作且未被掠夺的己方改良地块，各项产出+50%（四舍五入）。[NEWLINE][ICON_Bullet]无人工作且未被掠夺的己方改良地块，其75%的产出计入所属城市的市中心。[NEWLINE][ICON_Bullet]无主地块、交战国领土或己方未改良地块上的资源：战略资源每回合空运提取，奢侈品资源空运进口且不可交易；已拥有的奢侈品改为每回合+6 [ICON_Gold] 金币。[NEWLINE][ICON_Bullet]超出范围、切换模块或平台被消灭后，相应效果随即消失。'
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
        '整备耗尽全部剩余移动力。本国领土内整备没有冷却；在境外整备后，{1_Num}回合内不能再次整备。'
    ),
    ('LOC_TSOD_CE_GORGON_MODULE_INDEX', 'zh_Hans_CN', '模块{1_Num}'),
    ('LOC_TSOD_CE_GORGON_MODULE_CURRENT', 'zh_Hans_CN', '当前装配'),
    ('LOC_TSOD_CE_GORGON_MODULE_SELECT', 'zh_Hans_CN', '整备为此模块'),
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
        '一次性帝国终局项目（需先研究“火箭技术”）。[NEWLINE]完成后获得+4时代分与+30 [ICON_Favor] 外交支持，并激活全帝国戈尔贡平台的空天链路：[NEWLINE][ICON_Bullet]所有现役与新造戈尔贡平台+1飞机容量（1→2）。[NEWLINE][ICON_Bullet]三模块光环与云底货运扫描半径扩展至2个单元格，无人改良地块代耕率提升至100%。[NEWLINE][ICON_Bullet]编队联动（上限12座）：每座在役戈尔贡平台使所有城市太空竞赛项目+5% [ICON_Production] 生产力（最高+60%），每2座使己方空中与攻城单位+1 [ICON_Strength] 战斗力（最高+6）。'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_DAWN_LINKED_NAME', 'zh_Hans_CN', '尘世黎明链路'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_DAWN_LINKED_DESCRIPTION',
        'zh_Hans_CN',
        '已接入115号工程空天链路：+1飞机容量，扫描半径扩展至2个单元格，无人改良地块代耕率提升至100%。'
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
        '115号工程 · 空天链路（{1_Num} / {2_Num}） | 半径 R=2 · 代耕 100% · 载机槽 2 | 太空项目 +{3_Num}% · 空军与攻城 +{4_Num} 战斗力'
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
        '+15 [ICON_AntiAir_Large] Anti-Air Strength.[NEWLINE][ICON_Bullet]Friendly land combat units within 1 tile get +5 [ICON_Strength] Combat Strength, and Siege class units +5 [ICON_Bombard] Bombard Strength instead.[NEWLINE][ICON_Bullet]Friendly air units based within 1 tile get +5 [ICON_Strength] Combat Strength and heal 10 HP at the end of the turn.[NEWLINE][ICON_Bullet]Fitted by default to newly built Gorgon Platforms.'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_NAME', 'Defense and Infrastructure'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_DESCRIPTION',
        '+25 [ICON_AntiAir_Large] Anti-Air Strength, +2 sight range, and reveals stealth units within sight range.[NEWLINE][ICON_Bullet]Friendly units within 1 tile get +35 HP healing per turn and can heal after moving or attacking; friendly combat units get +5 [ICON_Strength] Combat Strength when defending.[NEWLINE][ICON_Bullet]Can build a Railroad, Fort or Airstrip on its tile, 2 times in total; refitting does not restore the charges.[NEWLINE][ICON_Bullet]While at peace and standing in foreign or city-state territory with open borders, +2 [ICON_Favor] Diplomatic Favor and +8 [ICON_Gold] Gold per turn for each foreign city within 2 tiles.'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_NAME', 'Cloudbase Farming'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DESCRIPTION',
        'Within 1 tile:[NEWLINE][ICON_Bullet]Worked, unpillaged improved tiles of the player get +50% of each yield (rounded).[NEWLINE][ICON_Bullet]Unworked, unpillaged improved tiles of the player give 75% of their yields to the City Center of the city that owns them.[NEWLINE][ICON_Bullet]Resources on unowned tiles, on tiles of civilizations at war with the player, or on own tiles without an improvement: strategic resources are airlifted each turn, luxury resources are imported as non-tradable copies, and a luxury already owned gives +6 [ICON_Gold] Gold per turn instead.[NEWLINE][ICON_Bullet]Each effect ends when its tile is out of range, and all end when the platform is refitted or destroyed.'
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
        'Refitting uses all remaining movement. There is no cooldown inside own territory; after refitting outside it, the platform cannot be refitted again for {1_Num} {1_Num : plural 1?turn; other?turns;}.'
    ),
    ('LOC_TSOD_CE_GORGON_MODULE_INDEX', 'Module {1_Num}'),
    ('LOC_TSOD_CE_GORGON_MODULE_CURRENT', 'Fitted'),
    ('LOC_TSOD_CE_GORGON_MODULE_SELECT', 'Refit to This Module'),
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
        'One-time empire capstone project (requires Rocketry).[NEWLINE]On completion, grants +4 Era Score and +30 [ICON_Favor] Diplomatic Favor, and activates the Sky Link across all Gorgon Platforms:[NEWLINE][ICON_Bullet]All active and future Gorgon Platforms gain +1 air slot (1 to 2).[NEWLINE][ICON_Bullet]Module aura and Cloudbase Farming scan radius expands to 2 tiles; unworked tile farming rises to 100%.[NEWLINE][ICON_Bullet]Fleet link (up to 12 active): +5% [ICON_Production] Production toward Space Race projects in all cities per active Gorgon (up to +60%), and +1 [ICON_Strength] Combat Strength to Air and Siege units per 2 active Gorgons (up to +6).'
    ),
    ('LOC_ABILITY_TSOD_CE_GORGON_DAWN_LINKED_NAME', 'Dawn Sky Link'),
    (
        'LOC_ABILITY_TSOD_CE_GORGON_DAWN_LINKED_DESCRIPTION',
        'Linked to Project 115: +1 air slot, scan radius expanded to 2 tiles, and 100% yield credit from unworked improved tiles.'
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
        'Project 115: Sky Link ({1_Num} / {2_Num}) | Radius R=2, Farming 100%, Air Slots 2 | Space Race +{3_Num}%, Air & Siege +{4_Num} Strength'
    ),
    (
        'LOC_TSOD_CE_GORGON_DAWN_FLEET_LIST',
        'Active fleet: {1_Text}'
    );
