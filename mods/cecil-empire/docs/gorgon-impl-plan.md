# 戈尔贡平台重做 · 实现计划（#81，#82 衔接）

仓库 R 为系列仓库根，M 为 `mods/cecil-empire`。规矩与做法照 `mods/talronde-empire/docs/impl-plan.md` §0.4（盒子上测新增文件的做法甲、乙）、§4.5（贴评论格式）、§7（派发模板），把前缀换成 `TSOD_CE_` / `TsoDCE_`。

## 1 已核实的事实

- 戈尔贡现状在 `M/src/Core/TsoDCE_Units.sql`：陆地、造价 420、维护 3、移速 2、视野 5、`PrereqTech TECH_COMPUTERS`，标签 `CLASS_TSOD_GORGON_PLATFORM`、`CLASS_OBSERVATION`、`CLASS_SUPPORT`，`UnitReplaces UNIT_DRONE`；+5 由 `ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS`（挂 `CLASS_SIEGE`，需求 `ADJACENT_TSOD_GORGON_PLATFORM_REQ`）提供；没有任何治疗，说明文字却写了「能治疗邻近单位」，英文写 "Atomic era"。
- 已发布但不带 `TSOD_CE_` 前缀的戈尔贡 ID 共 7 个（`CLASS_TSOD_GORGON_PLATFORM`、`ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS`、`TSOD_GORGON_PLATFORM_SIEGE_BONUS(_REQS)`、`ADJACENT_TSOD_GORGON_PLATFORM_REQ`、`TRAIT_UNIT_TSOD_GORGON_PLATFORM`、`MOMENT_UNIT_TSOD_GORGON_PLATFORM`）原样保留；新 ID 才加 `TSOD_CE_`。
- `TsoDCE_AI.sql:69`、`TsoDCE_Config.sql`、`Icons/TsoDCE_UnitIcons.xml` 引用戈尔贡，不改。
- `M/src/TSODCecilEmpire.civ6proj` 手工维护，`ModVersion 4`，没有 `Scripts/` 目录；版本 4 固定在 `7d0b452`，Windows 构建、尚未上传。#81 进版本 5。
- 盒子 `Mods/TSODCecilEmpire` 与 `mods-cooked/TSODCecilEmpire` 是版本 3（带做失败的琥珀模型），不能当上传包；测试不动它。
- 数据（盒子缓存库 1.0.12.74）：`TECH_FLIGHT` 1250、`TECH_COMPUTERS` 1660；观测气球 `TECH_FLIGHT` 造价 240 升级为无人机；无人机 `TECH_COMPUTERS` 造价 420。`Units.AirSlots > 0` 只有航母（海）；官方没有陆地载机。奢侈品（`Frequency>0 OR SeaFrequency>0`）共 28 种。`MODIFIER_PLAYER_ADJUST_FREE_RESOURCE_IMPORT` 官方只用在战略资源上，奢侈品没有先例。`MODIFIER_PLAYER_UNIT_GRANT_AIR_SLOTS` 存在（航母晋升在用）。
- 引擎按标签写死：`CLASS_OBSERVATION` 的「1 格攻城 +1 射程」、`CLASS_DRONE` 的 +5，没有修正行，不能按模块开关；`ABILITY_UNOBSTRUCTED_VIEW` 戈尔贡现在就有。医疗回血是 `CLASS_MEDIC` 上的 `MEDIC_INCREASE_HEAL_RATE`（+20，相邻），只能复制修正进模块 2 能力，不能给戈尔贡加 `CLASS_MEDIC`。
- 同一 UpdateDatabase 动作内按文件名序加载，外键在全部动作之后才校验，所以账本 SQL 放单独动作（LoadOrder 110）。
- 区域格的 `Plot:GetYield` 为 0，市中心格保留地块产出（套件卡，已实机）。UI 发出的 EXECUTE_SCRIPT 只在本地玩家自己的回合有效。Gameplay 没有 `HasOpenBordersFrom`；`BuildQueue:CanProduce` 没有实现。新加的 TraitModifiers 只在新局挂上，验收一律新开局。
- 官方英译本有 "Gorgon Platform(s)"、"Project 115"、"Dawn of the Mortal World"；第 1324、1334、1375 章没有官方英文。
- 通知槽：白银 `USER_DEFINED_6/7`，塔尔隆德 `8/9`，塞西尔不占；能用飘字就不用通知。

## 2 假设与验证

| # | 假设 | 验证 |
|---|---|---|
| H1 | 陆地单位填 `AirSlots=1` 能当转场目标，飞机随它移动 | P1 |
| H2 | 到飞行科技，观测气球因升级目标可造而退出生产列表 | P2 |
| H3 | 市中心区域食物计入余粮 | P3 |
| H4 | 写地块属性后 `GetYield` 同步反映（决定防滚雪球公式） | P3b |
| H5 | 城市集合 + 玩家进口效果 + 市中心属性位能实时开关奢侈品宜居度与战略资源；进口副本可否交易、是否计入 `GetResourceAmount` 未知 | P4 |
| H6 | Gameplay 有别的方法判断开放边界 | A2 |
| H7 | 光环写成「单位能力 + 拥有者需求读所在格属性」能生效且只给塞西尔单位 | A 包 R1 |
| H8 | Gameplay 里 `ChangeMovesRemaining`、`Plot:GetWorkerCount`、`Cities.GetPlotPurchaseCity` 可用 | A2 |
| H9 | UI 能读单位属性 | C 包 / R2 |
| H10 | 按钮 `ChangeParent` 进单位面板后，同一 Context 做模态窗不影响按钮 | C 包 / R2 |
| H11 | AI 不会因戈尔贡有 AirSlots 行为异常 | R2 挂机 |

## 3 Step 0：引擎探针（S0）

探针 mod 用做法乙：`M/tests/gorgon_harness/`（`TSODCecilGorgonProbe.modinfo` 新 uuid4 GUID，`TsoDCE_GorgonProbe.sql`，UpdateDatabase LoadOrder 300，`AffectsSavedGames 1`，依赖风云变幻，criteria `RULESET_EXPANSION_2`，永不发布，ID 一律 `TSOD_CE_GORGON_PROBE_*`）；脚本 `M/tests/probes/gorgon_*.lua`，输出 `[TsoDCE-P1]` 等前缀日志。不动 `Mods/TSODCecilEmpire`。部署：游戏关着时把探针目录拷成 `$CIV6_USER_DIR/Mods/TSODCecilGorgonProbe/`，启动到主菜单再关让游戏扫描入库，`devbox_modgroup.py "<Mods.sqlite>" --also <探针 GUID>`，`devbox_start.sh LEADER_TSOD_GAWAIN_CECIL`；探针局用决斗地图、神难度。证据放盒子 `~/Workspace/acceptance-cecil-81/step0/`（不入库），清理同塔尔隆德 §0.4。与塔尔隆德的实机窗口排队，Talronde 优先。

探针 SQL：`UPDATE Units SET PrereqTech='TECH_FLIGHT', Cost=280, Maintenance=2, BaseMoves=3, AirSlots=1, AntiAirCombat=75 WHERE UnitType='UNIT_TSOD_GORGON_PLATFORM'`；P1 变体乙的 `Inactive=1` 能力加 `MODIFIER_PLAYER_UNIT_GRANT_AIR_SLOTS`；P3 用的市中心区域食物、市中心地块食物、`COLLECTION_PLAYER_CITIES` + `EFFECT_ADJUST_CITY_YIELD_CHANGE` 食物、地块生产力 +2（只定义不挂载）；P4 用的 `COLLECTION_PLAYER_CITIES` + `EFFECT_ADJUST_PLAYER_FREE_RESOURCE_IMPORT`（丝绸、葡萄酒各 1）、`..._IMPORT_EXTRACTION`（铁 2），都用首都市中心格的属性开关，对照组官方咖啡进口直接挂。

**P1 陆地 `AirSlots=1` 载机**：飞行与高级飞行科技，首都外 3 格放戈尔贡，首都放双翼机，附近跑道放战斗机或轰炸机；`InGame` 依次读 ① `GetAirSlots()` ② `UnitManager.GetOperationTargets(plane, UnitOperationTypes.REBASE)` 是否含戈尔贡格 ③ `RequestOperation(REBASE)` 后飞机坐标 ④ 戈尔贡移动 2 格飞机是否跟随 ⑤ 下回合能否出击并回到戈尔贡格；只记录读档后飞机是否还在、戈尔贡被消灭时飞机下场。通过：变体甲全过，底座保持 `AirSlots=1`。不通过依次测：乙（`Inactive` 能力 + `ChangeAbilityCount`，同时验证 #82 加载机位的做法）、丙（Gameplay `UnitManager.PlaceUnit` 把飞机放到戈尔贡格）；全不通过按 issue §3.2 兜底，改用主动技能「龙骑兵蜂群空袭」，伤害随科技成长的公式先测一组数值再请 Dylan 定。

**P2 替换无人机 + 飞行解锁**：飞行前、后、计算机后各在 UI 读首都 `GetBuildQueue():CanProduce(hash, true)`（观测气球、无人机、戈尔贡）；造观测气球读升级目标与费用；截科技树「飞行」「计算机」卡片与戈尔贡百科页；切到一个 AI 重读。通过：塞西尔从飞行起能造戈尔贡，任何时候无人机不出现，戈尔贡可造后观测气球不再列出且可升级成戈尔贡，科技树戈尔贡只在飞行卡片，其他文明照原样。不通过：观测气球与戈尔贡同时可造时有两个已测选项——接受，或加一个只给塞西尔、`CanTrain=0` 的替身单位替换观测气球（再测一次）——带着两项请 Dylan 定。科技树显示异常不替换 TechTree，只记录。

**P3 市中心收食物**：首都 3 人口以上并有一块在岗改良；读基线（Gameplay `pCity:GetYield(FOOD)`、`GetGrowth():GetFoodSurplus()`；UI 粮库 `GetFood()`）；挂「市中心区域食物 +4」置属性 1，同一段代码里立刻读、下一次调用读、过一回合读，并比较粮库增量，置 0 再读；P3a 市中心地块产出、P3c 城市级产出同流程；P3b 在在岗地块挂「生产力 +2」，记录 `SetProperty` 后 `pPlot:GetYield(PRODUCTION)` 在同一段代码、下一次调用还是下一回合才变，置 0 同样记录。通过：余粮 +4、粮库同幅度增长、置 0 恢复。通过则代耕的食物走市中心区域产出，不通过依次改 P3a、P3c，全不通过贴已测选项另想办法，不降级设计。P3b 的结果写进 B 包契约（先读后写扣掉当前已写入的位，还是按已生效的位扣）。

**P4 动态开关奢侈品进口与转卖**：首都挂丝绸进口置属性 1，读 `GetResources():GetResourceAmount(丝绸)`、各城宜居度与奢侈品来源、宜居度面板截图，同回合与下一回合各读，置 0 再读；与已见面 AI 在 UI 读 `DealManager.GetPossibleDealItems(本地, AI, DealItemTypes.RESOURCES)` 里有无丝绸，列出则用真鼠标做一笔「卖丝绸换一次性金币」再置 0，观察协议是否自动取消、本方丝绸数是否变负、AI 宜居度；给已建种植园的丝绸格读 `GetResourceAmount` 是否把进口那份也算；铁「提取」进口连开 2 回合看每回合增量，关掉后增量停止、已有储量不变；对照组咖啡直接挂；变体丁用 Gameplay `GetResources():ChangeResourceAmount(±1)`。判据：宜居度与储量跟随开、关双向变化无残留；可交易性只记录。不通过：对照组也不给宜居度则改测「区域宜居度位」（白银 `MODIFIER_TSOD_SILVER_PLAYER_DISTRICTS_ADJUST_AMENITY` 同形，每种奢侈品最多 4 座城 +1），语义变化要请 Dylan 定；只是属性门控失败则改用变体丁；可交易则出已测选项（规则拦截 / 宜居度位 / 变体丁）加推荐请 Dylan 定。

**附带核对**：A1 `ChangeAbilityCount('ABILITY_OBSERVATION_STRENGTH_BONUS', -1)` 能否去掉相邻攻城单位的 +1 射程（去不掉就把 +1 射程写成底座常驻，贴 #81 告知）；A2 API 扫描（Gameplay `PlayerDiplomacy` 有无读开放边界的方法、`Unit:ChangeMovesRemaining`、`Plot:GetWorkerCount`、`Cities.GetPlotPurchaseCity`、`PlayerResources` 全部方法、UI `Unit:GetProperty`，写法照塔尔隆德 `tests/probes/p0_api_gp.lua`）；A3 开放边界读不到时的备选：a) 要求戈尔贡站在对方领土内，b) UI 回传本地玩家的开放边界状态给 Gameplay、AI 用 a。

记录格式：`M/docs/test-log.md` 最前面加一条「戈尔贡平台重做 Step 0：引擎探针 P1–P4（issue #81）」，表 `探针 | 做法 | 判据 | 结果 | Lua.log 原文`，加「采用路径」「附带核对」「没测」「静态」四行；贴 #81 的评论格式照塔尔隆德 impl-plan §4.5。P1–P4 实机确认的通用引擎结论各补一张套件知识卡（铁律 14）。

## 4 实现拆包

**契约冻结**（Step 0 之后、派包之前，由统筹者写进本文件的附录）：

- 数据库 ID：`ABILITY_TSOD_CE_GORGON_MOD_COMBAT / _SUPPORT / _FARM / ABILITY_TSOD_CE_GORGON_DAWN_LINKED`（全部 `Inactive=1`，挂 `CLASS_TSOD_GORGON_PLATFORM`）；光环接收能力 `ABILITY_TSOD_CE_GORGON_AURA_*`；修正与需求 `TSOD_CE_GORGON_*`、`REQ_TSOD_CE_GORGON_*`、`REQSET_TSOD_CE_GORGON_*`。
- 地块属性：光环 `TSOD_CE_GORGON_AURA_<种类>`；账本位族 `TSOD_CE_GORGON_PY_<YIELD>_<bit>`（在岗 +50%）、`_CC_<YIELD>_<bit>`（代耕，记在市中心）、`_STRAT_<RES>_<bit>`、`_LUX_<RES>`、`_GOLD_<bit>`、`_FAVOR_<bit>`，每族写明位宽，超出截断并写日志。
- 单位属性：`TSOD_CE_GORGON_MOD`、`_COOLDOWN_UNTIL`、`_ENG_CHARGES`、`_PREVIEW`。玩家属性：`_MARKS`、`_DAWN`、`_ACTIVE_COUNT`。
- 命令：`TsoDCE_GorgonSwitch`（UnitID、Module）、`TsoDCE_GorgonEngineer`（UnitID、X、Y、Kind）；`ExposedMembers.TsoDCE_Gorgon`；`LuaEvents` 带 `TsoDCE_` 前缀。
- 常量集中一处：半径 R 1/2、代耕率 75/100、境外冷却 3、工程次数 2。
- 登记表（盒子部署与 #83 共用）：

| 文件 | 动作 | 种类 / criteria / LoadOrder |
|---|---|---|
| `Core/TsoDCE_Units.sql` | 已有 `TsoDCE_IG_UpdateDatabase` | 不变 |
| `Core/TsoDCE_GorgonAccounting.sql`（新） | 新建 `TsoDCE_IG_GorgonData` | UpdateDatabase / `TsoDCE_Expansion2` / 110 |
| `Scripts/TsoDCE_Gorgon.lua`（新） | 追加到 `TsoDCE_IG_AddGameplayScripts` | `TsoDCE_Expansion2` / 100 |
| `UI/TsoDCE_GorgonModal.xml`（新） | 新建 `TsoDCE_IG_GorgonModalUI` | AddUserInterfaces，Context `InGame` / 100 |
| `UI/TsoDCE_GorgonModal.lua`（新） | 只进 Files / ItemGroup，同琥珀 | — |
| `Texts/TsoDCE_GorgonTexts.sql`（新） | 追加到 `TsoDCE_IG_UpdateText` | 100 |

**包与文件独占**：

| 包 | 角色 | 独占文件 |
|---|---|---|
| S0 | coder 写、tester 跑 | `M/tests/gorgon_harness/*`、`M/tests/probes/gorgon_*.lua` |
| A 数据 | coder | `Core/TsoDCE_Units.sql`（只改戈尔贡相关行，琥珀行逐字节不动）、`Core/TsoDCE_GorgonAccounting.sql` |
| B 玩法 | coder | `Scripts/TsoDCE_Gorgon.lua`、`tests/gorgon_tests.lua` |
| C 界面 | coder | `UI/TsoDCE_GorgonModal.xml` / `.lua`、`tests/gorgon_ui_tests.lua` |
| D 文本 | coder | `Texts/TsoDCE_GorgonTexts.sql`；`Texts/TsoDCE_UnitTexts.sql` 只改戈尔贡的说明与攻城加成说明（中英） |
| R1、R2 | tester | 只写证据目录与回报 |
| 统筹者 | 主会话 | `docs/*`、`~/Workspace/acceptance-cecil-81/deploy.sh`、issue 与看板、知识卡；README 等版本 4 上传后再改 |

所有包都不碰 `.civ6proj`、`*.Art.xml`、`Icons/`、`ArtDefs/`、`XLPs/`、`Core/TsoDCE_CivilizationTraits.*`、`TsoDCE_Config.sql`、`TsoDCE_AI.sql`（A 包确需时由统筹者另授权）、`docs/`、`tools/`、`tests/run_tests.lua`、`obelisk_ui_tests.lua`、`dawn_speech_tests.lua`、`vendor/`。

顺序：S0 → 契约冻结 → A ‖ B ‖ C（并行写代码与桩测试）→ 合并门 → R1（A+B，调试端口）；D 可与 A–C 并行，R1 后定稿 → R2（全部：界面、兼容、数值观察）→ 关 #81、在 #83 交接。合并门：提交已推送；自己的文件静态检查全绿；桩测试通过；统筹者核对 diff 只含独占文件且新增行没有补丁式叙述。

**A 数据**：底座数值（飞行、280、维护 2、移速 3、视野 5、`AntiAir 75`、载机按 P1 结果）；4 个 `Inactive` 能力及静态修正（模块 1 防空 +15；模块 2 防空 +25、复制医疗兵 +20 再加 +15、视野 +2、反隐、行动后回血光环）；光环接收能力（拥有者需求读所在格属性，只给塞西尔单位）；原 +5 攻城加成需求组追加模块 1 光环属性；账本位修正与挂到 `TRAIT_UNIT_TSOD_GORGON_PLATFORM` 的 TraitModifiers。

**B 玩法**：切换模块（要有移动力，切完耗尽；本国领土免冷却，境外冷却 3 回合）；工程次数记单位属性且切模块不重置，铁路、堡垒、跑道由脚本建造；光环标记按格去重；云底种田（在岗 +50% 防递归公式按 P3b；无人地块与外环 75% 代耕；战略与奢侈品空运；已拥有的奢侈品折 +6 金币）；信号基站；`MarkDirty` + `GameCoreEventPublishComplete` 节流与 `MARKS` 清理；AI 自动切换；维护 `ACTIVE_COUNT`；写预览属性；`DAWN=1` 时 R=2、100% 的分支写好但默认不触发。

**C 界面**：「模块整备」按钮挂进 `StandardActionsStack`（`LookUpControl` 判空，补算面板宽度，参照白银 `RelayoutUnitPanel`，不用 ReplaceUIScript）；居中模态窗三张模块卡片、含不可切换的原因，预览读单位属性；顶部「115 号工程 · 空天链路」状态栏控件做好但默认隐藏，`DAWN==1` 才显示；外交、奇观等全屏画面打开时模态窗自己关闭；图标暂用官方图标，每处借用列进回报。

**D 文本**：中英效果文本、模态窗字符串、能力说明；改掉 "Atomic era" 与「能治疗邻近单位」；按 A1 结果写 +1 射程是底座还是模块效果；英文专名先查译名对照与英译本，查不到的列待 Dylan 定。

**DoD 对应**：S0 → 记录与评论与知识卡；A → `db_load_test --prefix TSOD` 0 语句错误 0 外键违例、`modifier_lint` 0 错、新 ID 全带 `TSOD_CE_`、已发布 ID 与琥珀行 diff 为 0；B → `lua_lint` 与 `gorgon_tests.lua`，覆盖 issue 列的 7 项（净基础还原不滚雪球、在岗 vs 无人外环识别、多台重叠去重、冷却与移动力扣除、工程次数防刷、战略与奢侈品合法性及离开后清零、AI 自动切换），另加 `DAWN=1` 分支、未使用玩家槽 `GetUnits()==nil` 不崩、城市失陷时 `MARKS` 清理、位截断；C → `lua_lint`、`validate_mod`、界面桩测试；D → `loc_audit`、`term_check.py`；R1 + R2 → 飞行解锁造出、载机（或空袭兜底）、三模块切换、UI 实时预览、粮仓 / 产能 / 战略每回合提取 / 奢侈宜居度实时增减，另加与 SilverTest 全组同开（含提丰 UnitPanel 替换）、退回主菜单读档、旧版本存档能读 0 报错、AI 塞西尔挂机 20 回合 0 运行时错误、数值观察（神难度、标准速度、盘古，`balance_run.py`，只记数据不阻塞）。

盒子上的静态检查：`M/src` 拷进临时目录，在副本 `.civ6proj` 里按登记表补动作与 Content，`tools/scratch_modinfo.py <副本 civ6proj> --out <目录>`，对输出跑 `validate_mod` / `loc_audit` / `modifier_lint` / `lua_lint`，`db_load_test.py <副本 civ6proj> --prefix TSOD`，`luajit tests/<文件>.lua`。实机：统筹者写 `~/Workspace/acceptance-cecil-81/deploy.sh`（照 `~/Workspace/acceptance-cecil-57/one-obelisk/deploy.sh`：游戏关着时 `cp -a mods-cooked/TSODCecilEmpire` 到 `Mods/`，rsync 源码里的 lua、sql、xml 排除 ArtDefs、XLPs、`*.Art.xml`，备份后给 `.modinfo` 补登记 #57 的动作与戈尔贡登记表；#67 语音不登记），测完用 `mods-cooked` 还原，只写这一个目录。

## 5 兼容风险

1. UnitPanel：不用 ReplaceUIScript（提丰已替换，白银与琥珀靠 `ChangeParent` 挂同一个栈）；按钮多会挤宽面板，C 包补算宽度，R2 在 SilverTest 全组下截图验收。
2. 前缀：新 ID、属性键、`OnStart`、`LuaEvents`、`ExposedMembers` 一律带 `TSOD_CE_` / `TsoDCE_`；不动已发布 ID；通知避开 `USER_DEFINED_6` 到 `9`。
3. 地块属性全局共享：光环与账本写在地块上，接收能力只给塞西尔玩家的单位；两个塞西尔玩家同局会串，已知限制，写进 notes。
4. 加载顺序：账本 SQL 单独动作 LoadOrder 110；按奢侈品 `INSERT…SELECT` 生成行时，更高 LoadOrder 的 mod 后加的资源没有对应修正行，Lua 要跳过。
5. 版本 4 固定在 `7d0b452`：#81 期间不改 README 与工坊文案，等版本 4 上传后再改。
6. 旧存档：特性修正只在新局挂上，验收一律新开局，发布说明照版本 4 写「要开新档」。
7. 联机：Gameplay 不用 `math.random`、不读本地玩家，UI 只读不写；盒子测不了联机。
8. 子模块指针：工作区里那条没提交的指针改动不是本任务的，不得暂存 `vendor/`。

## 6 盒子与 Windows 的边界

盒子做 #81 的全部源文件、探针 mod、桩测试、静态检查、实机 R1 与 R2（官方图标占位），只靠盒子就能满足 #81 的全部 DoD，满足后关 #81。必须交 Windows 的，#81 关闭时在 #83 留言：

1. 要拉取的提交号清单与 §4 登记表（动作 id、种类、criteria、LoadOrder、Content）。
2. Windows 提交 `.civ6proj` 后，盒子跑 `scratch_modinfo.py <新 civ6proj> --out <目录> --compare <盒子验收用 modinfo>`，确认差别只有烘焙美术与时间戳。
3. `ModVersion` 4 → 5，前提是版本 4 已从 `7d0b452` 上传或 Dylan 另有安排。
4. 图标：「模块整备」按钮与三个模块（P1 走兜底则加「龙骑兵蜂群空袭」）；规格由统筹者写进 `icon-prompts.md`，最终图由 Dylan 出；附盒子占位借用的官方图标清单。
5. 科技树「飞行」卡片的图标与顺序，用 P2 截图作对照。
6. 从干净检出构建（`git archive <提交>:mods/cecil-empire` 然后 `build_mod.py --clean`，不带琥珀模型），四条静态检查全过，`TB_ERROR` 为 0；包只拷进盒子 `mods-cooked/TSODCecilEmpire` 与 `Mods/TSODCecilEmpire`，由盒子 tester 用这个包新开局复测。
7. 版本 5 的 README 与更新说明在版本 4 上传后写，上传工坊要 Dylan 明说。
8. 盒子没测联机。
9. #82 若先于 #83 动手完成，要不要并进同一次构建由 Dylan 定。

## 7 #82 衔接

开工条件：#81 的 DoD 全部满足、提交已推送、#81 已关闭，本文件标注的挂点不再改名。

#81 预留的挂点：`ABILITY_TSOD_CE_GORGON_DAWN_LINKED`（`Inactive=1`，#81 不挂修正；`TSOD_CE_GORGON_DAWN==1` 时 Gorgon.lua 给全部现役与新造的戈尔贡打开）；玩家属性 `TSOD_CE_GORGON_DAWN`（#81 读它切换 R 1/2 与代耕率 75/100，桩测试覆盖）；玩家属性 `TSOD_CE_GORGON_ACTIVE_COUNT`（#81 维护，`DAWN==1` 时把编队数 0–12 写进首都市中心的 `TSOD_CE_GORGON_FLEET_<bit>` 位族，加成由 #82 的修正行读这些位）；模态窗顶部状态栏（控件已做好、默认隐藏，`DAWN==1` 显示 `N / 12`）。

#82 自己的新文件：`Core/TsoDCE_Dawn115.sql`（项目用 `UnlocksFromEffect=1` 加特性修正，时代分，`DAWN_LINKED` 的修正，载机位用 P1 验证过的做法，读 `FLEET` 位的编队加成）、`Scripts/TsoDCE_Dawn115.lua`（项目完成写 `DAWN=1`）、`Texts/TsoDCE_Dawn115Texts.sql`、`tests/dawn115_tests.lua`；只有 `TsoDCE_GorgonModal.lua` 补状态栏文字，按先后顺序改。#82 的 Step 0：项目完成的历史时刻与时代分（套件 `moment-from-script.md`）、全图戈尔贡升到 R=2 后的性能、编队加成读数。英文名用英译本的 "Project 115""Dawn of the Mortal World"。#82 新增文件并进 #83 还是另开 [Win] issue，由 Dylan 定。

## 8 待 Dylan 定

- 命名（可直接问）：三个模块与「模块整备」的英文名；子效果名（圣光医疗教堂、防空偏转伞、高空鹰眼、跨国信号基站、云底货运）是否进效果文本，建议每个模块只有一个名字、子概念进百科；P1 走兜底时「龙骑兵蜂群空袭」的英文名，可从译本 "Dragon Rider" 派生；先查译本与译名对照出草案。
- 发布范围与时间：版本 4 何时上传（要他明说）；版本 5 只含 #81，还是等 #82 一起发。
- 实测之后才可能需要问的（没测之前不贴）：P4 显示进口副本可交易时转卖怎么处理；P1 全不通过时空袭伤害公式与数值；P2 观测气球与戈尔贡同时可造时选哪个办法；R2 数值观察明显偏离（如模块 2 现代就有 100 防空）时贴数据请他看。
- 不用问、只贴 #81 告知：A1 的 +1 射程是底座常驻；A3 开放边界的实现方式；状态栏在 #82 之前默认隐藏。

## 9 派活要点

每份简报附塔尔隆德 impl-plan §7 的「本系列规矩」，前缀换成 `TSOD_CE_` / `TsoDCE_`，加盒子限制、文件只写当前事实、只 `git add` 独占文件；提交信息 `feat(cecil): … (#81)`，末尾带署名行，提交后直接推送，推送前 `git pull --rebase`。coder 必读 issue #81、本文件、`M/docs/test-log.md` 的决定表与 Step 0 条目；范本：白银 `src/Core/TsoDSE_Accounting.sql`、`Scripts/TsoDSE_Accounting.lua`（位账本、`MarkDirty`、`MARKS`、`ClampValue`），白银 `Compat/TsoDSE_Compat_Heroes.lua` 的 `SetAbility` 与 `UI/TsoDSE_Actions.lua` 的重新排版，塞西尔 `UI/TsoDCE_AmberRetire.lua` 与 `Core/TsoDCE_CivilizationTraits.lua` 的 `OnAmberRetireRequest`；标识符先用 `vendor/civ6-modding-suite/scripts/query/query_game_data.py` 核实；规则只写 Gameplay，UI 只显示与请求。tester 必读本文件 §3 或 R1、R2 与 `R/docs/devbox.md` §4；开游戏前先确认没有游戏在跑，证据放 `~/Workspace/acceptance-cecil-81/<轮次>/`，回报已测选项、实测结果、推荐，每条结论标明证据级别，不替 Dylan 做取舍。
