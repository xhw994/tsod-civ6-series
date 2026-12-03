# 实现依据笔记

按源文件分节，只记代码里看不出来的依据、引擎限制和取舍。规则与数值见 [master-plan.md](master-plan.md)，ID 与状态键见 [ids.md](ids.md)，实机证据见 [test-log.md](test-log.md)。
官方路径前缀 G＝`$CIV6_GAME_DIR/`。

## Core/TsoDSE_CivTrait.sql

- 树林、雨林地块产出照毛利的树林修正（`MODIFIER_PLAYER_ADJUST_PLOT_YIELD`）。每格 +1 食物；魅力 ≥2 再 +1 文化，≥4 再 +3 信仰（`REQUIREMENT_PLOT_IS_APPEAL_BETWEEN` 的 `MinimumAppeal`）。“树林或雨林”是一个 TEST_ANY 集，用 `REQUIREMENT_REQUIREMENTSET_IS_MET` 嵌进各 TEST_ALL 集（罗斯福 `REQUIREMENTS_PLOT_ADJACENT_FORESTS_OR_WONDERS_BREATHTAKING` 的写法），一条修正同时管两种地貌。
- 林上区域 +1 宜居：私有类型 `COLLECTION_PLAYER_DISTRICTS` ＋ `EFFECT_ADJUST_DISTRICT_AMENITY`（官方同效果的 `MODIFIER_PLAYER_DISTRICT_ADJUST_DISTRICT_AMENITY` 只管拥有者本身），区域主体上直接判地块地貌。市中心和奇观也是区域，一并算。
- 增长 −30：城市主体上判地块地貌没有官方先例，所以走城市挂载（`MODIFIER_PLAYER_CITIES_ATTACH_MODIFIER` → `MODIFIER_SINGLE_CITY_ADJUST_CITY_GROWTH`），条件是对 `COLLECTION_CITY_PLOT_YIELDS` 计数、取反：内层 `REQUIREMENT_PLOT_ADJACENT_TO_OWNER` 距离 0（拥有者城市的本格）且是树林或雨林（套件案例 housing-count-threshold）。空中花园用同一效果给 +15。
- 提前植树：`MODIFIER_PLAYER_ADJUST_FEATURE_UNLOCK`（越南同类型），市政是 `CIVIC_MYSTICISM`。种树按钮由引擎判定，解锁效果的参数必须是玩家拥有的市政，去掉参数就没有按钮。用户否决隐藏市政和多余的市政树节点，所以不做“开局即可植树”。
- 做不通的路：市政以自身为前置（点节点或 `GetCivicPath` 时游戏卡死）；把专用市政只发给白银（别人能研究）；用改良设施代替树林（砍掉有生产力，可刷）；自定义按钮（脚本扣不了劳动力）。
- AI 种树：`AiFavoredItems`、行为树、`Homeland` / `Tactics` 里没有指向种树操作的写法，按决定不写 Lua。
- 圣地：`ExcludedAdjacencies` 去掉原版 `Forest_Faith`（每两片树林 +1），再用 `MODIFIER_PLAYER_CITIES_FEATURE_ADJACENCY` 给每片 +1。用负数修正抵消的写法，悬停说明会多列一行而负数行不显示。

## Core/TsoDSE_District.sql

- 区域行照官方保护区（G/DLC/KublaiKhan_Vietnam/Data/KublaiKhan_Vietnam_Districts.xml），成本 27，`NoAdjacentCity=0`；`District_RequiredFeatures` 只留树林并保留地貌（刚果姆班扎的写法）。
- 相邻迷人格的信仰与生产：相邻加成表没有魅力条件，做不成引擎的相邻加成，改成区域产出。每座城挂 6 档（`MODIFIER_PLAYER_CITIES_ATTACH_MODIFIER`），第 k 档的拥有者条件是本城地块里“魅力 ≥2 且与先祖林地相邻”的格子至少 k 个（`REQUIREMENT_COLLECTION_COUNT_ATLEAST` 套地块条件集），主体是本城的先祖林地，每档 +2。生产那 6 档的主体条件再加城市有古树林（区域主体上判城市建筑，官方保护地球城墙旅游的写法）。只数本城拥有的地块；`REQUIREMENT_PLOT_ADJACENT_DISTRICT_TYPE_MATCHES` 不区分归属，别城的林地也相邻同一格时会算进来。政策卡的相邻加成翻倍不作用于这份产出。
- 避难所：大音乐家点数用 `MODIFIER_PLAYER_DISTRICTS_ADJUST_GREAT_PERSON_POINTS` 发到林地；3 个音乐槽用英国 `TRAIT_DOUBLE_ARCHAEOLOGY_SLOTS` 的类型加在避难所上，避难所本身没有槽位。
- 区域格、奇观格没有地块产出（`Plot:GetYield` 是专家产出），固有产出是 `District:GetYield`，所以树林加成用 `MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE` 发到区域上（原版先例：姆班扎的 +2 食物 +4 金币）。市中心走地块修正，排除在外。
- 奇观格的地块提示框跳过 `InternalOnly` 区域，看不到这份加成；城市产出明细里有。脚本改地貌或划地后地块产出不立即重算。

## Scripts/TsoDSE_FeatureKeep.lua

- 引擎在放置事件之前就移除地貌，埃及、须弥式的“有效地貌”修正阻止不了。做法是按回合记快照（白银城市的地块，加开拓者周围 4 格），放置事件里用 `TerrainBuilder.SetFeatureType` 补回。
- 地貌事件即时更新快照；已放了区域或城市的格子上的移除事件是放置本身，快照保留原值。
- 脚本载入时立刻建快照，否则读档当回合建区域会永久丢树。
- 同回合砍树后在原地建区域，树不补回；种树后建区域，树补回。

## Scripts/TsoDSE_ForestRegistry.lua

无状态扫描，不存档。取已完工、未被掠夺的先祖林地的六邻格：己方、树林或雨林、无改良（被掠夺的改良仍算改良）。一格归地块序号最小的林地。值为 `max(魅力, 0)`，“保护地球”之前为 0。

## Core/TsoDSE_Accounting.sql 与 Scripts/TsoDSE_Accounting.lua

- 旅游、塔文化、外交支持写成地块属性位（`REQUIREMENT_PLOT_PROPERTY_MATCHES`），由挂 `GameModifiers` 的私有修正读取。不用隐藏建筑：官方 `PlotToolTip.lua`、`CitySupport.lua` 不过滤 `InternalOnly`，会列给玩家看。
- 位宽：林地 10 位（每单位 3 旅游，在该林地格）、塔 8 位（每单位 6 文化 + 6 旅游，在首都市中心格）、支持 7 位（首都市中心格）。越界截断并写日志。
- 每次对账把属性位同步到应有值，不累加。城市被毁或易手后地块仍留着属性，所以玩家属性 `…_MARKS` 记下用过的格子以便清理。
- 外交 F＝宣友与盟友的并集，A＝盟友，B＝完好塔六邻格触及的其他存活主要文明（去重，不含塔所在格）。塔的文化与旅游需要“保护地球”，B 不需要。
- `FAVOR_ROUTE='CARRIER'` 与 `'BALANCE'`（`ChangeFavor`）二选一。`ExposedMembers.TsoDSE_Accounting.DebugOverride(playerID, cityID, family, value)` 是测试入口。
- 事件只打脏标，在 `GameCoreEventPublishComplete` 一次处理；玩家回合开始时全量重算。`Events.PlotAppealChanged` 在 Gameplay 里不可用，注册失败只写日志。全国旅游数在回合处理时才刷新。

## Scripts/TsoDSE_Heritage.lua

- 开局时代的 2 项科技、2 项市政，下一时代各 1 项，`Game.GetRandNum` 同步抽取；成本区间只用于远古开局，政治哲学和系列 mod 的条目不抽。
- 不抽正在研究的项目：引擎不给已拥有的市政累积进度，授予当前目标后 AI 永远换不了题。
- 整包先存档再逐项授予并记收据，读档不重抽。授予用 `SetTech` / `SetCivic`（官方 VikingScenario 同法），不补前置；市政对应的政体用 `UnlockGovernment` 手动解锁。

## Core/TsoDSE_Watchtower.sql 与 Scripts/TsoDSE_Watchtower.lua

- 不设建造单位和 `Units.BuildCharges`：侦察系单位的次数记在单位属性上。合法性在扣次数前由脚本校验：地形地貌问 `ImprovementBuilder.CanHaveImprovement`，本国领土和交战方拒绝。
- 单位升级时引擎先移除旧单位、再加入新 ID 的单位，移除时读不到旧位置，所以在移动、传送和回合开始时缓存位置，按位置继承次数。
- 登记表在建造者身上，条目为 `地块序号×1000+代次`。原建造者、现领主、收益人是三件事，收益始终归原建造者。
- 驻塔能力无名称无描述（单位面板不列出）：视野 +2、看穿树林。空塔视野用 `PlayersVisibility:ChangeVisibilityCount`（官方 AlexanderScenario 用例），读档后按可见性核对一次。

## UI/TsoDSE_Actions 与 Scripts/TsoDSE_Commands.lua

- 命令桥是 `UnitCommandTypes.EXECUTE_SCRIPT`（黑死病场景的做法），只用 `PARAM_NAME/X/Y`。按钮 `ChangeParent` 进 `/InGame/UnitPanel/StandardActionsStack`，不替换 UnitPanel 脚本，因此与可莉、BuilderLagFix 同开不需要接力；面板宽度由脚本补排。
- 规则全部在 Gameplay 重读，不信任界面传来的任何结论。
- 坠毁顺序：加锁 → 收集距离 ≤1 的单位 ID → 逐个重取并 `UnitManager.Kill` → 圣殿最后 → 通知圣殿模块 → 战吼。特效经 `ExposedMembers.TsoDSE_CrashFx` 让界面播放 `TSOD_SILVER_TEMPLE_CRASH`（`ArtDefs/VFX.artdef`）。
- 战吼用 `ChangeAbilityCount` 保证计数为 0 或 1；陆、海、空有战力的单位都挂，新单位在 `UnitAddedToMap` 补挂；时长按游戏速度的 `CostMultiplier` 缩放。
- AI 坠毁很保守：范围内没有己方和非交战单位，且敌方军事单位至少 3 个、战力合计至少 120。

## Core/TsoDSE_StarTemple.sql 与 Scripts/TsoDSE_StarTemple.lua

- 开放项目用私有修正类型（`EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY`）。不写 `PrereqTech`：`Projects` 没有 `TraitType`，会出现在所有文明的科技树上。
- 基础战斗力修正只管近战，远程成长要另挂“进攻且远程”条件的战斗力修正（提丰战斗法师的结论）。
- 移动力 1 的单位进不了消耗 2 以上的地块，所以挂官方直升机的两个能力（无视地形、过河消耗），用户决定保留。
- 状态机只前进，用数字存。项目完成先记“待部署”，落点依次为城格、一环、二环（陆地、非山、无单位、本国或无主），占满就下回合再试。
- 删除单位不给 Gameplay 任何信号。近两回合参过战的消失算战死（`OnCombatOccurred`、`UnitKilledInCombat`），否则算解散：状态停在 ALIVE，花园不开放（`UNEXPLAINED_AS_DEATH`、`COMBAT_WINDOW`）。代价：参战后同回合解散会算战死。
- +15% 信仰靠内部建筑 `BUILDING_TSOD_SILVER_TEMPLE_ALIVE`；非白银玩家在城市易手和自己回合开始时摘掉它。
- 地图模型的高度和攻击动作见 [3D 交接](handoff-star-temple-modeling.md)。

## Core/TsoDSE_SereneGarden.sql 与 Scripts/TsoDSE_SereneGarden.lua

- 先写领取标记再发任何东西，同回合两座城完工只认一座。
- 项目开放走两条路：内部建筑 `…_GARDEN_RIGHT` 作需求，以及 `AttachModifierByID` 挂无条件的孪生修正。
- 全国园林加成挂 `…_GARDEN_LEGACY`，跟玩家不跟城；占领者拿不到。
- 显示建筑带文明特性（才能触发“独特建筑首次建成”时刻），占领时被引擎删掉，脚本按坐标在原城补回。

## Core/TsoDSE_OathRing.sql

造价 920（照文艺复兴档奇观），落点照巨石阵（平地地形、不写 `Building_ValidFeatures`）。外交胜利点照 `MAHABODHI_DIPLOVP`，同盟点数照 `ARSENALOFDEMOCRACY_ALLIANCEPOINTS`。仅风云变幻有这两个修正类型。

## Core/TsoDSE_Agenda_AI.sql 与 Compat/

- 议程复制“恩奇都之友”的条件与权重。
- 塞西尔联动：贝尔塞提娅与高文互加一条 +6 态度修正，不带 `StatementKey`。
- 索林联动：往贝尔塞提娅的建筑偏好清单加索林巨树。

## UI/TsoDSE_Greeting

外交台词键没有“对方领袖”一维，所以在官方界面写完台词后覆盖那个文本控件。只对高文玩家生效：问候和首次见面（贝尔塞提娅先开口）、突袭战争、其他宣战。
