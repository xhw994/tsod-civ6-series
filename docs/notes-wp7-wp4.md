# WP7 / WP4（同步动作、坠毁、古精灵战吼、监视塔）依据笔记

按源文件分节。证据级别沿用 impl-plan §0：A＝官方定义/源码，B＝本机已有 mod 同结构，P＝组合，需实机。
**本文所有“通过”都只指静态检查、数据库加载与 LuaJIT 桩测试通过；没有一项进过游戏。**
官方路径前缀 G＝`D:/Games/Steam/steamapps/common/Sid Meier's Civilization VI/`，W＝`D:/Games/Steam/steamapps/workshop/content/289070/`。

---

## 总览：P0 #3（自定义单位命令）与 P0 #2（境外建塔与身份）的路线

### #3 命令桥：官方 `UnitCommandTypes.EXECUTE_SCRIPT`，按钮走“轻量上下文”，不替换 UnitPanel

| 问题 | 结论 | 依据 |
|---|---|---|
| UI 怎么把请求送进 Gameplay | `UnitManager.RequestCommand(unit, UnitCommandTypes.EXECUTE_SCRIPT, {[PARAM_NAME]=事件名, [PARAM_X]=, [PARAM_Y]=})`；Gameplay 注册 `GameEvents.<事件名>.Add(function(ownerID, unitID, parameters))` | A：G/DLC/BlackDeathScenario/UI/Replacements/UnitPanel_BlackDeathScenario.lua:49–52；G/DLC/CivRoyaleScenario/Scripts/CivRoyaleScenario_UnitCommands.lua:188 起（处理函数三参数、读 `parameters[UnitCommandTypes.PARAM_X]`）；Pirates 同形 |
| `UNITCOMMAND_EXECUTE_SCRIPT` 在普通 GS 库里有没有 | 有。游戏缓存库 `UnitCommands` 表里就有这一行，不是场景专属 | A：DebugGameplay.sqlite（2026-11-04 查询） |
| 还有什么参数键可带 | 官方 UI 里出现过的只有 `PARAM_NAME/X/Y/UNIT_PLAYER/UNIT_ID/PROMOTION_TYPE`；自定义键（如 `CommandSubType`）是否原样送到 Gameplay 没有官方例子。所以本包只用 `PARAM_NAME/X/Y` | A：grep G/Base/Assets/UI、G/DLC 全部 Lua |
| 按钮放哪 | 自带 `AddUserInterfaces` 上下文，按钮 `ChangeParent` 进 `/InGame/UnitPanel/StandardActionsStack`；找不到这一行时留在上下文自带的备用 Stack（屏幕下方中央）。不写 `UnitPanel_TsoDSE.lua` | B/P：civ6-modding 的 `domains/ui/unit-panel-button.md`（verified-3rdparty）；官方 UnitPanel.xml:34–39 的 `ActionsStack > StandardActionsStack` |
| 与提丰/可莉/BuilderLagFix 同开 | 不需要接力：它们替换的是 UnitPanel 的**脚本**，本包不动 UnitPanel 脚本，只往它的控件树里挂两个按钮。三者无论谁赢得 `ReplaceUIScript`，行栈都在 | 推理（P）；提丰接力链实际为 `UnitPanel_Klee → UnitPanel_Expansion2/1/UnitPanel → BuilderLagFix → 提丰过滤`，见 G/…/TsoDTE_UnitPanel.lua（B） |
| 为什么没写接力文件 | 任务书允许“确认轻量扩展不够才写”。现在没有“不够”的证据，只有一个已知风险：按钮是在官方行布局之后才加入，行宽可能不足（见下“面板宽度”）。该风险已用代码补一次手动重排，未证实 | — |
| 接力文件的退路 | 若进游戏发现 ① 按钮不出现 ② 被官方每次刷新清掉 ③ 排版错乱：写 `UI/UnitPanel_TsoDSE.lua`（`gen_civ6proj.py` 约定名，LoadOrder 210000，ImportFiles 同序）。链：`pcall(include,"TsoDTE_UnitPanel")`（提丰的接力，已含可莉/基础/BuilderLagFix）→ 若 `Initialize==nil` 则自己按 `UnitPanel_Klee → UnitPanel_Expansion2 → UnitPanel_Expansion1 → UnitPanel → BuilderLagFix` 逐个 `pcall(include)` → 保存 `BASE_TSOD_SILVER_GetUnitActionsTable`，在其结果的 `SPECIFIC` 类目里追加两项（`AddActionToTable` 的 `EXECUTE_SCRIPT` 写法同黑死病）。UI 与 Gameplay 的接口（事件名、参数）不变，不需要改 Gameplay | P |

面板宽度：官方 `ResizeUnitPanelToFitActionButtons` 用 `ActionsStack` 宽度＋内边距 18 设 `UnitPanelBaseContainer` 宽度（UnitPanel.lua:2120–2135，G）。按钮在官方布局之后才显示出来时，面板背景可能比按钮行窄。`TsoDSE_Actions.lua` 在每次刷新后量一遍 `/InGame/UnitPanel/ActionsStack`，不够就把 `UnitPanelBaseContainer` 加宽到 `ActionsStack 宽 + 18`（只加宽不收窄）。**是否有效、是否被官方下一次刷新覆盖，需看实机。**

### #2 境外建塔：Gameplay 校验在先、扣次数在最后

| 问题 | 结论 | 依据 |
|---|---|---|
| 怎么放一座不属于任何 Builder 的改良 | `ImprovementBuilder.SetImprovementType(plot, improvementIndex, playerID)`；放前用 `ImprovementBuilder.CanHaveImprovement(plot, improvementIndex, team)` 查地形/地貌/冲突 | A：G/DLC/BlackDeathScenario/Scripts/BlackDeathScenario_Support.lua:201,231；CivRoyaleScenario_UnitCommands.lua:157,173（`team` 传 `pPlayer:GetTeam()` 或 `NO_TEAM=-1`；放置传玩家或队伍 id）。`NO_TEAM` 是各脚本自己的局部常量 `-1` |
| 外国地块算不算合法 | 数据行设 `CanBuildOutsideTerritory=1`、`OnlyOpenBorders=0`（官方飞地 Feitoria 是 `OnlyOpenBorders=1`，要塞类是 `CanBuildOutsideTerritory=1`）。**实机（11-10）：`OnlyOpenBorders=1` 时引擎的 `CanHaveImprovement` 对无主平原返回 false，改为 0 后无主地可建**；他国地块的引擎校验结果还没测。但**决定合法与否的是 Lua**：本国地块拒绝；他国地块只要未交战就合法（城邦、主要文明、盟友同样处理，不读开放边界，见下一行）；本国地块拒绝；中立地块允许。引擎的 `CanHaveImprovement` 只当地形/地貌/既有改良的校验，先传 `NO_TEAM`，不行再传建造者的队伍（不知道引擎对外国地块要不要队伍） | A（列和 Feitoria 行）：DebugGameplay.sqlite `Improvements`；P（组合） |
| 开放边界不读 | 不需要读，也读不到：`HasOpenBordersFrom` 只在 UI 里有，Gameplay 里没有（实机探针，Gameplay 的外交对象只有 `HasAllied, HasEmbassyAt, HasDelegationAt, HasMet, HasDeclaredFriendship, IsAtWarWith`）。官方说明：未开放边界时单位进不了他国领土（宗教单位除外）；同盟自动互开边界；对方未研究“早期帝国”前，其边界对所有人开放（`Civilopedia_Concepts_Text.xml` 的“Open Borders”，`DiplomacyDeals_Text.xml` 的同盟说明，`DiplomaticActions.xml` 里开放边界要求 `CIVIC_EARLY_EMPIRE`）。所以侦察系单位站在他国地块上，本身就说明它被允许在那里：要么有开放边界或同盟，要么对方边界还没关。Gameplay 只检查“对方是否存活”与“是否交战”，UI 的提示同样只挡交战 | A（官方说明文本与数据行）；L（实机：对方未研究早期帝国时，Spec Ops 直接进了雅典境内并建塔，日志无任何许可检查） |
| 放置失败怎么办 | 放完立即 `GetImprovementType()==塔` 核对；没放成不写代次、不扣次数、不结束行动。这也是“外国地块上引擎是否接受”的兜底：接受不了会得到 `PLACE_FAILED` 而不是吞次数 | P |
| 身份 | 玩家登记：`TSOD_SILVER_WATCHTOWER_REGISTRY`（条数）＋`_<i>`（`plotIndex*1000+代次`，全是数字；官方没有字符串型 `SetProperty` 的用例，所以不用字符串）；地块：`TSOD_SILVER_TOWER_FOUNDER`（建造者）、`TSOD_SILVER_TOWER_GENERATION`（同格每建一次加 1，塔拆了也不清，所以重建是新代次）。“完好”＝改良仍是塔＋建造者与代次对得上＋没被掠夺。地块换主不改建造者 | P |
| 升级不补次数 | 引擎升级后单位是否保留 ID 与属性没有官方文档。提丰的 `Events.UnitUpgraded(playerID, unitID, upgradeUnitType)` 处理两种都防（B：TsoDTE_LeaderTrait.lua:131）。本包：属性在就原样；属性丢了用 Lua 缓存补回并写日志；若引擎换了新单位（新 ID），按“同回合、同格、旧类型能升到新类型”把旧单位的剩余次数交给新单位 | P |
| 侦察兵私有次数 | `Events.UnitAddedToMap` 给白银的陆上 `PROMOTION_CLASS_RECON` 单位写 `TSOD_SILVER_TOWER_CHARGES=1`（读档重复触发时已有值就不动）。属性为空的白银侦察兵，UI 与 Gameplay 都按 1 处理，所以开局单位没收到事件也不会丢。不改 `Units.BuildCharges` | A（事件在 Gameplay 可用：提丰 TsoDTE_LeaderTrait.lua:440–442 同事件，用户实测）；P |

---

## src/Core/TsoDSE_Watchtower.sql

| 内容 | 说明 | 证据 |
|---|---|---|
| `IMPROVEMENT_TSOD_SILVER_WATCHTOWER` | `Buildable=1`、`Workable=0`、`CanBuildOutsideTerritory=1`、`OnlyOpenBorders=0`、`PlunderType=NO_PLUNDER`、`TraitType` 指向改良特质。**没有** `Improvement_ValidBuildUnits` 行：没有 Builder/侦察兵能用官方“建造改良”菜单建它，也就不会出现第二个建塔入口；AI 的 Builder 也不会去评估它 | A：Improvements 列表见 DebugGameplay.sqlite；Maori 特质行形状 |
| 可建地形/地貌 | 地形：所有非水非山（10 种）。地貌：非自然奇观、非沿海地貌、非冰/礁、非火山与地热裂缝（12 种：泛滥平原×3、雨林、树林、绿洲、沼泽、火山灰土、四种烧毁/烧焦林）。森林和雨林上可以建，不移除地貌 | B：W/1897241626/Core/Defines.sql 的同形筛选（SailorCat）；A：Features/Terrains 表 |
| `TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_WATCHTOWER` | `Traits` 行（Description 用官方 `LOC_LOADING_UNIQUE_IMPROVEMENT`）＋`CivilizationTraits` 连到白银。该特质只携带下面的瞭望能力，不给任何收益 | A：`TRAIT_CIVILIZATION_IMPROVEMENT_MAORI_PA` 行 |
| 驻守视野 | 能力 `ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT`（Inactive=1，标签 `CLASS_ALL_UNITS`）由特质上的 `MODIFIER_PLAYER_UNITS_GRANT_ABILITY` 发给白银全部单位；能力里两条修正（视野+2：`MODIFIER_PLAYER_UNIT_ADJUST_SIGHT`，看穿地貌：`MODIFIER_PLAYER_UNIT_ADJUST_SEE_THROUGH_FEATURES` `CanSee=1`）的 `SubjectRequirementSetId` 是“所在地块改良是监视塔”。用官方现成的动态类型，不另建私有壳（SailorCat 自建了壳，官方其实已有） | A：官方 `ABILITY_PORTA_DO_CERCO_EXTRA_SIGHT`＋`TRAIT_JOAO_EXTRA_SIGHT`（授予形状），两个 DynamicModifiers 行；B：SailorCat 的 `SAILOR_WATCHTOWER_PLOT_REQUIREMENT`（地块条件挂在单位修正上） |
| 古精灵战吼能力 | `ABILITY_TSOD_SILVER_ELDER_WARCRY`：Inactive=1、标签 `CLASS_ALL_COMBAT_UNITS`、一条 `MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH` Amount=5，**没有**要求集（对近战/远程/防御一律 +5）。由脚本 `ChangeAbilityCount` 挂撤，没有任何修正自动发放 | A：官方 `ABILITY_COMMANDANTE_UNIT_STRENGTH_BUFF`（同标签、同修正、无要求集、Amount=7）；B：提丰 `ChangeAbilityCount` 做法（TsoDTE_BattleMage.lua:97–105）和“远程要用普通战斗力修正才生效”的 I1 结论（Unit_BattleMage.sql:147–150） |

**验证范围**：`db_load_test --prefix TSOD_SILVER` 对 DebugGameplay.sqlite（风云变幻表，10-29）：本文件 16 条语句 0 错误，新增外键违例 0。不证明游戏里改良能放、能力能发、战斗力能显示。

---

## src/Scripts/TsoDSE_Watchtower.lua

模块职责与对外接口：

| 项 | 说明 |
|---|---|
| `ExposedMembers.TsoDSE_Watchtower.GetTowers(playerID)` | 返回列表，元素 `{plotIndex, founderID, generation, intact}`。只含该玩家登记的塔；`intact` 现算（塔还在、不是掠夺状态、建造者与代次对得上），布尔值。**含已被掠夺的塔**（`intact=false`），账本按 `intact` 过滤 |
| `…TryBuild(playerID, unitID, params)` | 校验＋建造＋登记＋扣次数；返回 `true` 或 `false, 原因键`。`params` 可带 `X`、`Y`（UI 看到的格），与单位真实格不符就拒绝 |
| `…Refresh(playerID)` | 清掉已不存在的登记项并同步视野，然后 `MarkDirty`。每个白银玩家回合开始（`GameEvents.PlayerTurnStarted` 与 `Events.PlayerTurnActivated` 两个入口）、塔所在格的改良变化/移除、建造者战败时调用 |
| `…AutoBuild(playerID)` | 电脑控制的白银侦察系单位，站在六邻格里有他国主要文明领土的格子上就建塔。这只是机会式的最小版本，真正的 AI 找位置/移动属于 WP9 |
| `…GetCharges(unit)` | 属性空时返回 1 |
| 通知账本 | 登记变化后调 `ExposedMembers.TsoDSE_Accounting.MarkDirty(founderID)`（存在才调，`pcall`） |

关键判断：
- 拒绝原因键（也是 `LOC_TSOD_SILVER_TOWER_FAIL_<键>`）：`NOT_SILVER NO_UNIT NOT_RECON NO_CHARGES NO_MOVES STALE_PLOT BLOCKED DUPLICATE OCCUPIED INVALID_PLOT OWN_LAND AT_WAR PLACE_FAILED`。人类玩家用 `Game.AddWorldViewText` 飘字提示，电脑只写日志。
- 建成后 `UnitManager.FinishMoves`：与官方 Builder 建造改良一致，用尽本回合行动力（master 只说“建造不消耗单位”，没写行动力；这是实现里的取舍，见“与 master 出入”）。
- 防重复命令：EXECUTE_SCRIPT 只带 `PARAM_NAME/X/Y`，带不了序列号。重复命令的兜底是：次数已扣、行动力已用尽、格上已有塔，三者任一都会拒绝。没有额外的“格代次锁”，因为整个建造在同一个 Lua 调用里完成。
- **空塔持续视野（P 项）**：塔完好、建造者存活时，对建造者的 `PlayersVisibility[id]` 给塔周围半径 2（同单位基础视野；master 没给数）的 19 格各 `ChangeVisibilityCount(+1)`；掠夺、拆除、被替换、建造者战败时 `−1`；修复时再 `+1`。不重复叠加：会话内 `tVisionApplied` 记录；格上属性 `TSOD_SILVER_TOWER_VISION` 记录“有过引用”。**读档后引用还在不在是未知的**（AlexanderScenario 只在玩家 0 的第 1 回合调用一次，不能证明持久，E12）：读档后第一次同步时，若该塔格对建造者**可见**就当引用还在，若**不可见**就补加；之后第一个“更晚的回合”再查一次，塔格仍不可见就补加一次并写日志。`PlayersVisibility:IsVisible` 在 Gameplay 是否可用也未知，不可用时按“补加”处理（宁可多看见，不丢特性）。
- 升级衔接、侦察兵次数见上一节。

读档：登记全是玩家/地块属性，Lua 缓存读档后空，`GetTowers` 直接从属性读；视野缓存读档后空，靠上面的核对重建。

事件订阅都用 `pcall` 包住，任何一个事件在 Gameplay 不可用只写一行日志，不影响其余。

---

## src/Scripts/TsoDSE_Commands.lua

### 命令入口
`GameEvents.TSOD_SILVER_BUILD_WATCHTOWER` → `Watchtower.TryBuild`（只取 `PARAM_X/Y`）。
`GameEvents.TSOD_SILVER_CRASH_TEMPLE` → `Commands.Crash(playerID, unitID)`。UI 传来的东西只用来知道“哪个单位在请求”，要删谁由 Gameplay 现算。

### 坠毁事务（`Commands.Crash`）
1. 校验：玩家是白银；单位存在、属于该玩家、类型是 `UNIT_TSOD_SILVER_STAR_TEMPLE`；玩家上没有进行中的事务、单位上没有锁；`ExposedMembers.TsoDSE_StarTemple.IsAliveTemple` 若存在且明确返回 `false` 则拒绝。
2. 上锁：玩家属性 `TSOD_SILVER_CRASH_TXN`＝圣殿单位 ID（玩家级；**删除事件是在函数返回后才派发的，单位已不在了，所以要玩家级标记**）、单位属性 `TSOD_SILVER_CRASH_IN_PROGRESS`。
3. 快照：遍历 `0 .. MAX_PLAYERS-1` 每个玩家的全部单位（含城邦、蛮族），只收有效坐标、`Map.GetPlotDistance ≤ 1` 的 `{owner, id}`，圣殿自己单独放。
4. 逐个重取（`FindID`）再 `UnitManager.Kill`（官方：删除立即发生，之后不再用旧引用，G/DLC/AustraliaScenario/Scripts/AustraliaScenario.lua:807）。运输单位里的货物随船先死，重取为空就跳过。
5. 圣殿最后；删不掉（仍在）就解锁、放弃，不通知、不挂战吼。
6. 调 `ExposedMembers.TsoDSE_StarTemple.OnTempleTerminated(playerID, "CRASH")`（`pcall`）。该接口不可达时改发 `GameEvents.TSOD_SILVER_TEMPLE_TERMINATED.Call(playerID, "CRASH")`（圣殿会话可以 `.Add` 它）。
7. 启动古精灵战吼。
8. **玩家级标记不在返回时清**，而是在该玩家下一次回合开始、确认圣殿单位已不存在时清（`IsCrashing(playerID)` 在这段时间返回 `true`）。圣殿模块的普通死亡处理必须：状态已是 TERMINATED（因第 6 步）或 `IsCrashing` 为真时，忽略这次移除。

“普通战死/解散的区分”：本包只做“主动坠毁走自己的命令，其余移除不经过本模块”这一半。`Events.UnitRemovedFromMap` 没有原因（E19），所以区分靠命令回执（上面的玩家级标记＋状态转移），不靠推断。`UnitManager.Kill` 在本包是脚本调用，不经过战斗事件；桩测试里战斗死亡与解散不会触发任何范围清除或战吼。

脚本删除中立/盟友单位不走宣战流程（`UnitManager.Kill` 不是战斗），没有外交惩罚入口——这一点是引擎行为，**需要实机确认没有隐性外交后果**。

### 古精灵战吼
- 对象：白银玩家的 `FormationClass ∈ {LAND_COMBAT, NAVAL, AIR}` 且 `Combat/RangedCombat/Bombard` 任一 > 0 的单位。平民、支援类（冲车等）不挂。
- 时长：`10 × GameSpeeds[GameConfiguration.GetGameSpeedType()].CostMultiplier / 100`，四舍五入、至少 1。马拉松 30、史诗 15、标准 10、快速 7、联机 5。官方 `CostMultiplier` 取法：G/Base/Assets/UI/TutorialUIRoot.lua:2326–2327。
- 到期回合 `TSOD_SILVER_WARCRY_UNTIL＝坠毁当回合＋时长`，先写属性再挂能力；每个白银回合开始：到期（当前回合 ≥ 到期回合）就把**全体玩家**身上该能力撤掉（连同被俘到别人手里的）、清属性；未到期则对缺能力的白银军事单位补挂（读档重建、新单位补挂都靠这一遍；`UnitAddedToMap` 另外即时补挂）。能力用“计数保持 0 或 1”的做法，重复调用不叠加。
- 通知：`NotificationTypes.USER_DEFINED_6`（人类玩家，`pcall`）。不用自定义通知类型（用户实测不显示）。
- **未证实**：`CLASS_ALL_COMBAT_UNITS` 标签的能力能否被脚本 `ChangeAbilityCount` 挂到空军/海军单位；`MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH` 无要求集时是否对远程攻击也算 +5（提丰 I1 的结论是基础战斗力修正只管近战，所以这里特意用普通战斗力修正）；读档后能力计数是否仍在（在则“补挂”什么也不做）。

AI 的坠毁判断（评估己方/友好/敌方损失再决定）未做，属 WP9 的 AI 策略；本包给了可调用的 `ExposedMembers.TsoDSE_Commands.Crash(playerID, unitID)`。

---

## src/UI/TsoDSE_Actions.xml / .lua

- 结构：根 `<Context>`，内含备用 `Stack`（两个按钮，默认隐藏）和 `PopupDialog` 实例（官方 ActionPanel.xml:236–237 的写法）。Lua 在 `Events.LoadGameViewStateDone` 时初始化（与 `TsoDSE_Sources.lua` 同），把两个按钮挪进官方行栈。
- 刷新：用 `ContextPtr:SetUpdate` 逐帧检查脏标记，晚于官方面板的刷新再做，避免顺序问题；脏标记由选中、移动、行动力、移除、升级、改良变化、回合激活、本地玩家变化置位。
- 建塔按钮：选中的是本地玩家的白银侦察系单位且次数≥1才显示（次数 0 隐藏）。不可用时显示但置灰，提示里附红字原因（同 Gameplay 的原因键；UI 只做保守的前置判断，Gameplay 才是裁判）。点击发 `EXECUTE_SCRIPT`：`PARAM_NAME=TSOD_SILVER_BUILD_WATCHTOWER`、`PARAM_X/Y`＝单位格。
- 坠毁按钮：选中的是本地玩家的 `UNIT_TSOD_SILVER_STAR_TEMPLE` 才显示。点击先弹确认框：范围说明＋视野内己方/盟友/其他数量（`Units.GetUnitsInPlotLayerID`＋`PlayersVisibility:IsUnitVisible`，盟友 `HasAllied` 经 `pcall`），并说明视野外的也会被清除。确认才发 `PARAM_NAME=TSOD_SILVER_CRASH_TEMPLE`，不带任何目标清单。确认框是 `PopupDialog:ShowOkCancelDialog`（官方 PopupDialog.lua:107）。
- 图标：优先 `ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER`、`ICON_UNITOPERATION_TSOD_SILVER_CRASH`（WP10 将来注册）；`IconManager:FindIconAtlas` 找不到就退到官方 `ICON_IMPROVEMENT_FORT`、`ICON_UNITOPERATION_WMD_STRIKE`（都在官方 `ICON_ATLAS_UNIT_ACTIONS`，Icons_UnitActions.xml:23,80）。assets-needed A10/A12 的图出来后，在 WP10 里按这两个名字注册即可，不用改本文件。
- 引擎规则：用户界面里不改任何状态，只发请求。
- 联机提示：`lua_lint` 对 `Events.LocalPlayerChanged` 的提示是针对 Gameplay 环境，这里在 UI 环境，无关。

---

## src/Texts/TsoDSE_Text_Watchtower.sql（前端也载入）与 TsoDSE_Text_Actions.sql（仅对局）

- 前者：`LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME/_DESCRIPTION`（WP1 的 `Config.sql` 前端条目引用它们）、瞭望能力名称与说明。
- 后者：建塔按钮、14 个拒绝原因、坠毁按钮、确认框、战吼能力与通知。效果文本不用第二人称、不写原著介绍。战吼通知句照 dialogue-draft 第 93 行；“传讯节点已建立……”照第 88 行（飘字用）。
- 英文名是候选，待发布前校订：Watchtower、Twilight of the Stars、Ancient Elven War Cry、Watchtower Lookout。
- 同一 (Tag, Language) 只由一个文件插入，已用 `loc_audit` 核对（定义 102 个，无重复）。

---

## tests/wp7_wp4_tests.lua、tests/wp7_ui_tests.lua

`luajit tests/wp7_wp4_tests.lua`（104 项）、`luajit tests/wp7_ui_tests.lua`（28 项）；原有 `tests/run_tests.lua`（80 项）不受影响。桩按引擎行为写：未设置的属性不返回值、删除事件在调用返回后才派发、读档＝新脚本环境＋保留世界。

覆盖的 impl-plan 用例（仅桩逻辑，不是实机）：T06（本国/中立/主要文明/盟友/交战/城邦，失败不扣次数）、T07（升级保留、换单位 ID 的升级、读档、塔换主、同格重建、替换、掠夺）、T11（距离≤1 的各类单位、圣殿最后、地块上的建筑不涉及）、T12（普通死亡不触发清除、重复命令、失败放弃、锁）、T16（陆海空军事单位、平民/支援不挂、新单位补挂、读档不重挂、到期全撤、各速度时长、被俘单位也清）。T14 只能实机。

---

## 与 master / impl-plan 的出入

1. **建造塔用尽本回合行动力**（`FinishMoves`）：master/impl 未写。照官方 Builder 建改良的惯例，也防止侦察兵当回合建完塔又继续探索。要改成不耗行动力，删 `TryBuild` 里的 `UnitManager.FinishMoves` 和 `CheckBuild` 的行动力判断即可。
2. **“格代次锁／单位序列”没有做**：命令桥带不了序列号；改用次数、行动力、格上已有塔三重兜底。
3. **空塔视野半径 2、19 格**：master 未给数，取单位基础视野。
4. **“持续 N 回合”的口径**：到期回合＝坠毁回合＋N，在到期回合的玩家回合开始撤掉。即覆盖坠毁当回合的剩余部分和之后 N−1 个完整回合。要改成“之后完整 N 回合”把 `StartWarcry` 里的 `+ iTurns` 改成 `+ iTurns + 1`。
5. **没写 `UnitPanel_TsoDSE.lua`**：理由见 #3。
6. **AI 坠毁策略、AI 找位置建塔的移动没做**：属 WP9；本包只给“站在合适位置就建”的最小版本和可调用接口。
7. 通知占用 `USER_DEFINED_6`。提丰已用 1–5。

---

## 进游戏的测试步骤（需要用户）

前置：风云变幻规则集，加载白银（该分支的 Civilization/Leader 已在仓库）。圣殿单位属于 WP6 会话，没有它就测不了第 4、5 项，其余可先测。可同时挂提丰、塞西尔；T14 要挂上可莉与 BuilderLagFix。

读日志：`Lua.log` 搜 `[TsoDSE] Watchtower`、`[TsoDSE] Commands`、`[TsoDSE] Actions`，`Database.log` 搜 `TSOD_SILVER`，`Modding.log` 搜 `Loading InGame UI`。

1. **加载**：`Lua.log` 有 `Watchtower: module initialized`、`Commands: module initialized`，以及 `InGame: Loading InGame UI - …/TsoDSE_Actions`。没有最后一条：多半是 `gen_civ6proj.py` 没为 UI 的 xml/lua 生成 `ImportFiles`（官方 Babylon 同时登记了两者）；让统筹者补上再试。
2. **按钮出现（P0 #3 第一半）**：选白银开局侦察兵。单位面板行末出现“建造监视塔”，图标是官方堡垒占位。面板背景是否够宽？有没有被官方刷新吞掉？换选别的单位按钮消失？提丰（装着时）自己的按钮、可莉与 BuilderLagFix 的功能是否都还在（T14）。
3. **建塔（T06）**：
   - 本国领土上：按钮灰，提示红字“只能建在本国领土之外”。
   - 中立地：可点；点后塔出现，次数 0，单位行动力 0，飘字“传讯节点已建立”，`Lua.log` 有 `built a tower at plot N, generation 1`。
   - 他国地块：对方未研究“早期帝国”时边界对所有人开放，可直接走进去验证（实机已验证）；对方研究之后，没有开放边界或同盟就走不进去，不需要另测建塔被拒。
   - 交战国地块：灰、提示“不能在交战国的领土上建造”。
   - 城邦地块：能否建成。
   - 任何一次拒绝：次数不变、行动力不变。
   - **关键 P 项**：他国地块上 `SetImprovementType` 是否真的放成。放不成会是 `placement failed` 日志＋飘字“未能建成，没有消耗建造机会”，次数不变。
4. **塔的身份与变动（T07）**：存档→读档，塔还在、`FOUNDER/GENERATION` 在（FireTuner 的 Gameplay 环境可读：`Map.GetPlot(x,y):GetProperty('TSOD_SILVER_TOWER_FOUNDER')`）；侦察兵升级（金币升级）后建塔次数不变——尤其是已经用掉次数的单位升级后不能重新出现按钮；日志有无 `upgrade dropped the charges`；该格被他国夺走（换主）后塔仍在、建造者不变；拆塔后重建的代次是 2；塔被掠夺后 `GetTowers` 的 `intact` 变 false，修复后变回 true（FireTuner：`print(ExposedMembers.TsoDSE_Watchtower.GetTowers(0)[1].intact)`）。
5. **空塔视野（P 项）**：塔上没有单位时，周围两圈是否保持“当前可见”（不是迷雾）；掠夺后消失；修复后回来；存读档后是否仍可见（日志 `vision references … were not kept, added again` 表示引擎没保留引用，已重加）；读档后再被拆除，视野是否随之消失（不留永久视野）。若出现“拆了还看得见”，说明读档后引用被双加，把 `SyncVision` 的“可见则视为引用仍在”那一分支改成总是补加。
6. **坠毁（T11/T12）**：把圣殿开到中间，周围六格和本格放己方、盟友、中立（城邦）、敌方的陆海空和平民单位，再放一个距离 2 的作对照。点“群星的落幕”：确认框数字正确（视野内）；确认后范围内全部消失、距离 2 的在、圣殿最后消失；城市/区域/改良不受影响；`Lua.log` 有 `crashed the temple` 与 `removed N other units`。重复点击不会二次执行。取消不执行。用战斗打死圣殿、解散圣殿：周围无人被清，无战吼。
7. **战吼（T16）**：坠毁后白银各陆海空军事单位战斗力 +5（看战斗预览，近战与远程各打一次），平民与冲车类无；期间新造的军事单位也有；存读档后仍有且不是 +10；标准速度第 10 个白银回合开始时全部消失（`Lua.log`：`Elder War Cry of player N ended`）；换游戏速度对照 30/15/7/5。有战吼通知。
8. **日志里的“不可用”提示**：`StarTemple is not reachable` 表示圣殿会话的模块没起来或 `ExposedMembers` 在 Gameplay 脚本之间不通，此时已改发 `GameEvents.TSOD_SILVER_TEMPLE_TERMINATED`。

FireTuner（Gameplay 环境）可直接调用：`ExposedMembers.TsoDSE_Commands.Crash(playerID, unitID)`、`ExposedMembers.TsoDSE_Watchtower.TryBuild(playerID, unitID, nil)`、`ExposedMembers.TsoDSE_Watchtower.Refresh(playerID)`。

---

## 待证实清单与失败后的第一条退路

| # | 要证实的 | 失败表现 | 先试的退路 |
|---|---|---|---|
| 1 | EXECUTE_SCRIPT 单位命令在普通 GS 到达 Gameplay | 点击后 `Lua.log` 没有 `Commands: …`／`Watchtower: …` 行 | 改 `UI.RequestPlayerOperation(PlayerOperations.EXECUTE_SCRIPT, {OnStart=…})`（官方 BlackDeath 弹窗用法，A）；Gameplay 的事件名不变，参数从 `(owner, unit, params)` 变成 `(player, params)`，单位 ID 放进 params |
| 2 | 按钮挂进官方行栈 | 不显示／被清掉／行宽错乱 | 写 `UnitPanel_TsoDSE.lua` 接力（上文） |
| 3 | 他国地块 `SetImprovementType` 放得成 | `PLACE_FAILED` | 先换 `SetImprovementType` 的第三参数（玩家 id ↔ 队伍 id）；再试改数据行的 `CanBuildOutsideTerritory`／`OnlyOpenBorders` 组合；仍不行再换载体。不降级为“只能中立地” |
| 5 | 空塔视野引用在读档后的行为 | 读档后塔周围是迷雾，或拆塔后留永久视野 | 见测试步骤 5；仍不行换载体：给塔格放一个看不见的“哨位”单位／用只有视野的内部建筑 |
| 6 | 战吼标签与计数 | 空海单位没有 +5，或读档后 +10 | 把标签换成 `CLASS_ALL_UNITS`；读档问题靠“计数保持 0 或 1”已处理，若仍叠加改成每回合先撤再挂 |
| 7 | 删除单位的外交后果 | 杀盟友/中立单位后关系变坏 | 记录事实，保持“所有单位”规则，不擅自排除友好单位（impl-plan WP7）；先看是否来自引擎的“单位被击杀”推断，再决定是否补一条外交修正抵消 |
| 8 | 圣殿删除事件的时序 | 圣殿模块仍把这次移除当普通死亡 | 本包已有玩家级 `TSOD_SILVER_CRASH_TXN`＋状态先转移两层；仍不够则让圣殿模块只在 `IsAliveTemple` 为真时才处理移除 |

---

## 新增 ID / 状态键（ids.md 里没有的）

- 类型/能力：`ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT`。
- 修正：`TSOD_SILVER_WATCHTOWER_GRANT_SIGHT`、`TSOD_SILVER_WATCHTOWER_SIGHT`、`TSOD_SILVER_WATCHTOWER_SEE_THROUGH`、`TSOD_SILVER_ELDER_WARCRY_STRENGTH`。
- 需求：`REQ_TSOD_SILVER_PLOT_IS_WATCHTOWER`、`REQSET_TSOD_SILVER_ON_WATCHTOWER`。
- 事件：`TSOD_SILVER_TEMPLE_TERMINATED`（回退用 GameEvents）。
- 状态键：玩家 `TSOD_SILVER_CRASH_TXN`；地块 `TSOD_SILVER_TOWER_VISION`；玩家 `TSOD_SILVER_WATCHTOWER_REGISTRY` 现在是**条数**，条目是 `TSOD_SILVER_WATCHTOWER_REGISTRY_<i>`（数值＝plotIndex×1000＋代次）。
- 通知槽：`NotificationTypes.USER_DEFINED_6`＝古精灵战吼。
- 暴露：`ExposedMembers.TsoDSE_Watchtower`、`ExposedMembers.TsoDSE_Commands`。
- 文本：见 `TsoDSE_Text_Watchtower.sql`、`TsoDSE_Text_Actions.sql`（`LOC_TSOD_SILVER_TOWER_*`、`LOC_TSOD_SILVER_CRASH_*`、`LOC_TSOD_SILVER_WARCRY_*`、`LOC_ABILITY_TSOD_SILVER_*`）。
- 图标名预留：`ICON_UNITOPERATION_TSOD_SILVER_CRASH`（WP10 注册；建塔按钮复用 `ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER`）。
