# WP2 / WP3 / WP5（林地与账本部分）依据笔记

按源文件分节。证据级别沿用 impl-plan §0：A＝官方定义/源码，B＝本机已有 mod 同结构，P＝组合，需实机。
**本文所有“生效”都只指静态检查、数据库加载与 LuaJIT 桩测试通过；没有一项进过游戏。**

---

## 总览：P0 #1（固定旅游动态载体）的结论

**路线定为“二进制内部建筑载体”，挂在城市中心，用官方“水上乐园式”的城市区域旅游修正按区域类型筛选。**

| 问题 | 结论 | 依据 |
|---|---|---|
| 修正能不能给“指定类型的区域”加固定旅游 | 能。`MODIFIER_CITY_DISTRICTS_ADJUST_TOURISM_CHANGE`（`COLLECTION_CITY_DISTRICTS` + `EFFECT_ADJUST_DISTRICT_TOURISM_CHANGE`）由建筑挂载，主体条件集按区域筛选。官方水上运动中心 `AQUATICS_CENTER_WONDER_TOURISM` 就是这个形状（主体条件 `REQUIRES_DISTRICT_IS_WORLD_WONDER`） | A：Expansion1_Buildings.xml:419–422,907–913,1504–1510 |
| Amount 的含义 | 直接是旅游点数。城墙 1/2/3、摩天轮 2、伟人 10 | A：Civics.xml:405–419、Expansion1_Buildings.xml:329–335,651–653 |
| 内部建筑能不能在 Lua 里创建/删除 | `City:GetBuildQueue():CreateBuilding(index)`、`City:GetBuildings():RemoveBuilding(index)` 都是 Gameplay 方法。CityBits 的账本用同一形状：`Cost=1`、`PrereqDistrict=DISTRICT_CITY_CENTER`、`InternalOnly=1`，按二进制位建/删，并带 `BuildingModifiers` | B：Workshop 3822125087 的 Core.lua:82–101、Gameplay.sql:337 起 |
| 官方有没有 InternalOnly 建筑 | 有（`BUILDING_SMALL_ROCKET` 等），百科 SQL 以 `InternalOnly = 0` 过滤，不会进百科 | A：Buildings.xml:184–186、Civilopedia.xml:256 |
| 玩家级效果能不能由建筑挂（外交支持） | 能。`BUILDING_GOV_CITYSTATES` 挂 `MODIFIER_PLAYER_ADJUST_EXTRA_FAVOR_PER_TURN`（`COLLECTION_OWNER`），Amount=3 | A：Expansion2_Buildings.xml:547–548,622–625,728–732 |
| 固定位宽 | 林地 10 位（魅力和 ≤1023，旅游 ≤3069）；塔 8 位（≤255 座，每座 6）；支持 7 位（≤127）。越界按上限截断并写日志 | 自定 |
| 同一城市 2→3→0→72 | 桩测试通过（只改位差：72→3 为建 2、删 2；二次刷新不动；读档后重算不重复建）；**实机效果未测** | `tests/run_tests.lua` |

**未证实、必须进游戏看的三点**（任何一点失败都先换载体，不降级数值）：
1. `RemoveBuilding` 后，该建筑的 `BuildingModifiers` 是否真的从城市区域上撤掉（旅游回落）。
2. 城市中心上的内部建筑，其 `COLLECTION_CITY_DISTRICTS` 是否能收集到同城的先祖林地（水上运动中心是在区域内建筑上验证过的，这里在城市中心）。
3. 城市旅游是否对 2→3→0→72 的每一次切换按位差立刻变化，存读档后一致。

**失败后的备选（按顺序）**：①载体改放进先祖林地区域本身（`PrereqDistrict=DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE`，修正改 `MODIFIER_PLAYER_DISTRICT_ADJUST_TOURISM_CHANGE`/`COLLECTION_OWNER`，摩天轮形状，无需区域筛选）；②城市级“开关式”载体：建筑永不删除，修正的主体条件读 `REQUIREMENT_PLOT_PROPERTY_MATCHES`（CityBits 对地块产出用过），Lua 只写属性位；③`MODIFIER_PLAYER_ADJUST_TOURISM`（百分比）不能代替每格固定值，已排除。

**实机最小验证法**（不用等保护地球、不用真林地）：先祖林地建成后，在 FireTuner 的 Gameplay 环境依次调用
`ExposedMembers.TsoDSE_Accounting.DebugOverride(0, <城市ID>, 'GROVE', 2)`，再 `3`、`0`、`72`，每次后在 UI 环境读 `Players[0]:GetCities():FindID(<城市ID>):GetCulture():GetTourism()`（或看旅游透镜/城市面板）。预期城市旅游＝基础值＋3×传入值（2→+6，3→+9，0→+0，72→+216）。结束后对 `GROVE` 传 `nil` 释放。

---

## Core/TsoDSE_Accounting.sql（WP5 载体）

由脚本按家族和位生成，共 25 座内部建筑：

| 家族 | 位数 | 每位含义 | 挂载 | 位置 |
|---|---:|---|---|---|
| `GROVE` | 10 | 第 k 位 = 旅游 3×2^k（值＝该城先祖林地的“魅力和”） | `MODIFIER_CITY_DISTRICTS_ADJUST_TOURISM_CHANGE`，主体条件 `REQSET_TSOD_SILVER_DISTRICT_IS_GROVE` | 有先祖林地的城 |
| `TOWER` | 8 | 第 k 位 = 6×2^k 文化（`Building_YieldChanges`）＋6×2^k 旅游（城市中心区域） | 同上，主体条件为城市中心 | 首都 |
| `FAVOR` | 7 | 第 k 位 = 2^k 点外交支持/回合 | `MODIFIER_PLAYER_ADJUST_EXTRA_FAVOR_PER_TURN` | 首都 |

建筑行：`Cost=1`、`PrereqDistrict=DISTRICT_CITY_CENTER`、`InternalOnly=1`，名称按家族共用一个 LOC。不加 `MustPurchase`（CityBits 没加，`InternalOnly` 已被官方列表过滤）。
外交支持的“余额路线”（`ChangeFavor`）在 Lua 里是 `FAVOR_ROUTE='BALANCE'` 开关，与载体路线二选一，不会并发。

## Scripts/TsoDSE_Accounting.lua（WP5 账本）

- **目标状态差量**：每次 `Reconcile` 算出“现在应有的值”，只建/删与现状不同的位；位的实际状态以城市里的建筑为准，不累计。城市属性 `TSOD_SILVER_LEDGER_<家族>` 只做镜像。
- **输入**：
  - 林地：`ExposedMembers.TsoDSE_ForestRegistry.Scan(playerID)`。
  - 宣友/联盟：`PlayerDiplomacy:HasDeclaredFriendship`、`HasAllied`（Gameplay；官方 VikingScenario 用过 `HasAllied`），两个方向都读，只计存活的主要文明。F＝宣友∪盟友，A＝盟友，所以友谊与联盟同时存在只算一次。
  - 塔：`ExposedMembers.TsoDSE_Watchtower.GetTowers(playerID)`，也可由 `Accounting.SetTowerProvider(fn)` 替换。只取 `intact` 且 `founderID` 为本人的项。B＝完好塔六邻格所属的、其他存活主要文明的去重数；塔文化/旅游＝6×完好塔数，**要先有“保护地球”**，B 不受此限。
- **触发**：玩家回合开始（`GameEvents.PlayerTurnStarted` 与 `Events.PlayerTurnActivated`）立刻重算；地图/外交/城市事件只打脏标，在 `Events.GameCoreEventPublishComplete` 一次处理，避免一串事件重复刷新。城市易手后对所有玩家清一次，被占的白银城市上的载体会被剥掉。
- **白银识别**：文明特质或领袖特质（`CivilizationTraits`/`LeaderTraits` 里查）。外交支持只给有领袖特质的玩家，塔和林地只会出现在白银。
- **对外接口**：`ExposedMembers.TsoDSE_Accounting` 有 `Refresh(playerID)`、`MarkDirty(playerID)`（塔登记表变化时调用）、`SetTowerProvider(fn)`、`ReadCity(city, family)`、`DebugOverride(playerID, cityID, family, value)`（仅测试）。
- **写入的属性**（Player）：`TSOD_SILVER_LEDGER_GROVE_TOTAL`、`_TOWER_COUNT`、`_TOWER_YIELD`、`_FAVOR_F`、`_FAVOR_A`、`_FAVOR_B`、`_FAVOR_TOTAL`；（City）`TSOD_SILVER_LEDGER_GROVE`、`_TOWER`、`_FAVOR`；余额路线用 `TSOD_SILVER_FAVOR_LAST_TURN`。

**对 WP4/WP7 的约定**：塔会话落地后核对三点——`GetTowers(playerID)` 的 `intact` 是布尔；塔变化时调用 `ExposedMembers.TsoDSE_Accounting.MarkDirty(founderID)`（不调也会在该玩家下个回合开始被刷新）；返回的是“由该玩家建造”的塔（返回全部塔也行，这里按 `founderID` 过滤）。

## Scripts/TsoDSE_ForestRegistry.lua（WP3 登记）

无状态扫描，不存档。遍历玩家的区域，取已完工、未被掠夺的先祖林地；对每块的 6 个邻格：己方拥有、地貌为树林或雨林、无改良（被掠夺的改良仍是改良），且尚未被别的林地认领，才算；一格被多块林地相邻时，认领给地块序号最小的那块。每格取值 `max(魅力, 0)`，保护地球之前整体为 0。这样“重复覆盖只算一次”“跨城共享”“外国格不算”都在这里定死。

## Core/TsoDSE_CivTrait.sql（WP2 修正）

全部挂 `TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE`：

- 树林/雨林地块产出：`MODIFIER_PLAYER_ADJUST_PLOT_YIELD`，写法照毛利的树林修正（`TRAIT_MAORI_PRODUCTION_WOODS*`，A：Expansion2_Civilizations_Major.xml:492–521），玩家市政条件和地块条件放在同一个主体条件集里。分树林和雨林各一套：+1 食物、+1 文化；未改良 +2 生产力；未改良且有“保护地球”再 +3 文化、+2 信仰。条件用自建需求 `REQ_TSOD_SILVER_*`（不复用官方 ID，免得缺文件时找不到）。
- 人口增长 −20：`MODIFIER_PLAYER_CITIES_ADJUST_CITY_GROWTH`，Amount=−20（空中花园 `HANGING_GARDEN_ADDGROWTH` 为 +15，A）。**负数是否被引擎接受待测**。
- 早植树：`MODIFIER_PLAYER_ADJUST_FEATURE_UNLOCK`，`FeatureType=FEATURE_FOREST`、`CivicType=CIVIC_CODE_OF_LAWS`（越南 `TRAIT_PLANT_MEDIEVAL_WOODS` 的形状，A：KublaiKhan_Vietnam_Civilizations.xml:183–254）。法典由遗产固定授予，所以开局即可植树。
- 圣地森林总计 1 信仰：官方圣地 `Forest_Faith`＝每 2 片相邻树林 +1（A：Districts.xml:221）。用 `MODIFIER_PLAYER_CITIES_FEATURE_ADJACENCY` 先加一条 `Amount=-1, TilesRequired=2` 抵消，再加 `Amount=1, TilesRequired=1`。无论引擎是“各来源分别取整”还是“先累加再取整”，结果都是每林恰好 1。**负数与 TilesRequired 是否生效待测**；失败退路按 impl-plan：白银专属同名圣地数据壳（不新增玩法槽位）。

## Scripts/TsoDSE_Heritage.lua（WP2 遗产）

- 每个白银玩家在 `PlayerTurnStarted`（另有 `PlayerTurnActivated` 兜底）时处理一次。
- 包的枚举来自实时的 `Technologies`/`Civics`：远古科技两两成对×古典科技，基础成本和在 220–300；法典＋除法典外的远古市政＋古典市政（不含政治哲学），成本和在 180–250。排序后用 `Game.GetRandNum` 各抽一次。**组合数核对**：科技 260、市政 28，与 balance-analysis §8 的最小/最大/均值一致（220/300/256.77、180/245/205.71），桩测试里也检查日志里的这两个数。名字含 `TSOD` 的其他系列 mod 的条目不进抽取。
- **保存与收据**：`TSOD_SILVER_HERITAGE_PACKAGE`＝1 表示已抽；六个槽 `…_TECH_1..3`、`…_CIVIC_1..3` 存“Index＋1”；`TSOD_SILVER_HERITAGE_GRANTED` 是 6 位掩码（0–2 科技，3–5 市政）。先存整包，再逐槽授予、逐槽记收据。已拥有的条目直接记收到，所以授予与记收据之间中断也能自愈；读档不重抽、不重复授予。
- 授予：`PlayerTechs:SetTech(index,true)`、`PlayerCulture:SetCivic(index,true)`（官方 VikingScenario.lua:38–57 同法），**不补前置**。授予市政后对该市政解锁的政体调用 `PlayerCulture:UnlockGovernment`（官方场景用过此方法）。
- **未证实**：`SetCivic` 是否触发市政自带的一次性奖励（使者、头衔、政策槽等）；`SetTech` 是否与研究队列协调；这些在 T01 里看。若发现缺奖励，补救只能是补发该节点已核实的副奖励，不能改成别的遗产。

## Core/TsoDSE_District.sql（WP3 区域）

- 区域行逐项照官方保护区（A：KublaiKhan_Vietnam_Districts.xml:25）：`PrereqCivic=CIVIC_MYSTICISM`、占人口、住房 1、魅力 1、`NoAdjacentCity`、`ZOC` 等全部保留，只把 `Cost` 54→27（成本仍随游戏进度缩放）；`DistrictReplaces` 替代 `DISTRICT_PRESERVE`；文明特质 `TRAIT_CIVILIZATION_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE` 挂到白银；城邦 AI 列表同样排除。
- 完整搬接：`Adjacent_AppealYieldChanges` 10 行、`AppealHousingChanges` 5 行、起始建筑（文艺复兴起开局带古树林）、文化炸弹（`MODIFIER_ALL_PLAYERS_ADD_CULTURE_BOMB_TRIGGER`，`CaptureOwnedTerritory=False`，挂 `GameModifiers`，与官方同形）。建筑 `BUILDING_GROVE`/`BUILDING_SANCTUARY` 仍以 `PrereqDistrict=DISTRICT_PRESERVE` 存在，**依赖“替代区域可建被替代区域的建筑”这一引擎规则，需在 T04 里确认**；失败退路是加 `BuildingReplaces` 的白银专属建筑（会多出玩家可见的建筑，所以不是首选）。
- 生产力奖励：挂区域特质，玩家地块修正，每个奖励只定义一份（所以多块林地覆盖同一格不会叠加）：未改良树林/雨林、相邻己方先祖林地且该林地有古树林 +1；有“行会” +2（合计 +3）；相邻有避难所 +5。邻接用 `REQUIREMENT_PLOT_ADJACENT_DISTRICT_TYPE_MATCHES` 和 `REQUIREMENT_PLOT_ADJACENT_BUILDING_TYPE_MATCHES`（官方用例：圣地邻接 Beliefs.xml:2225、`REQUIRES_PLOT_HAS_COLOSSEUM_WITHIN_6` Expansion1_Buildings.xml:1265；此处不写范围参数，取官方默认的相邻）。
- 已知边角：邻格若同时挨着别国保护区里的古树林，该需求不区分归属；只要相邻区域是本国先祖林地才触发，所以仅在极端的“两个区域并排”下会多算。已写进 T03 的检查项。
- 算数核对（惊艳平草森林）：古树林 4 → 行会后 6 → 保护地球＋古树林＋避难所 13（1＋2＋官方避难所 2＋2＋避难所 +5，其中古树林与行会共 +3）。

## Scripts/TsoDSE_Accounting.lua 与 WP3 旅游：额外旅游的取值

保护区额外旅游＝每片合格林地 `3×max(魅力,0)`：登记表给出每座林地的“魅力和”S，载体按位记 S，每位的修正 Amount 已乘 3。魅力用 `Plot:GetAppeal()`，在回合开始和地图事件后重读。林地区域毁坏、被掠夺或易手时，该城的位随下一次对账清零。

## UI/TsoDSE_Sources.xml / .lua

只显示：右上一个“白银账本”按钮，点开一块文本面板，汇总神圣盟约（F/A/B/合计）、塔（座数、文化=旅游）、先祖林地额外旅游及各城魅力和。所有数字来自 Gameplay 写的属性；Silver 玩家以 `TSOD_SILVER_LEDGER_FAVOR_TOTAL` 属性是否存在判断。载体建筑不显示。布局用了官方 Heroes 弹窗里出现过的样式（`MainButton`、`DropShadow2`、`EventPopupTitle`、`EventPopupEffects`、`ScrollVerticalBar`），**未进游戏，位置与尺寸可能要调**。

## Texts

- `TsoDSE_Text_CivTrait.sql`：两个特质的名称/描述、圣地森林邻接描述。**领袖特质文本也放在这里**，因为 gen_civ6proj 的前端文本白名单只有 `CivTrait`、没有 `Accounting`；若统筹者把 `Accounting` 加进白名单，可把两条领袖特质文本挪过去。
- 用词按官方简体中文：树林/雨林、古树林（`BUILDING_GROVE`，master 写作“园林”）、避难所、保护地球、行会、法典、外交支持、魅力、旅游业绩。英文：Woods/Rainforest、Grove、Sanctuary、Conservation、Guilds、Code of Laws、Diplomatic Favor。
- 英文专名为候选，请统筹者登记到 ids.md §6：Lost Legacy of the Primal Elves（文明能力）、Sacred Covenant（领袖能力）、Ancestral Grove（先祖林地）。

---

## 静态检查与测试（2026-11-04）

| 项 | 结果 |
|---|---|
| `db_load_test.py`（风云变幻缓存底座，含越南包；在临时工程副本上，前缀 `TSOD_SILVER`） | 语句错误 0，新增外键违例 0 |
| `validate_mod.py`（临时构建输出，`build_mod.py --to` 指向临时目录，未碰真实 Mods） | 0 错误；一条参考：UI 的 .lua 随 .xml 同名加载，无单独 action |
| `loc_audit.py` | 我的 tag 全部定义；仅剩 4 个他包的 tag 缺文本（监视塔、群星圣殿的名称与描述，WP4/WP6） |
| `modifier_lint.py` | 0 错误 |
| `lua_lint.py` | 0 错误；提示两条：`ExposedMembers`（跨脚本接口，按 impl-plan 约定使用）、UI 里的 `LocalPlayerChanged`（UI 环境，不涉及规则） |
| `luajit tests/run_tests.lua` | 80 通过、0 失败 |
| 文本重复检查 | `src/Texts` 共 140 个 (语言, tag)，无重复 |

## 进游戏的测试步骤（对应 impl-plan §6.2）

准备：风云变幻规则集 + 越南包，白银 vs 任意 AI，开作弊/FireTuner。每步看 `Lua.log` 里的 `[TsoDSE]` 行和 `Database.log`。

1. **T01 遗产**：新开局第 1 回合，日志应有 `Heritage: player 0 drew from 260 tech and 28 civic combinations: …` 和六条 `received … slot`。科技树/市政树里看到 6 项已完成，其前置仍未完成；存档、读档，日志不应再出现 `drew`；镜像局（两个白银）各自一份。检查：法典带来的政体可选、研究队列正常、市政自带奖励是否到账。
2. **植树**：第 1 回合造建造者，应能“种植树林”，且仍扣建造次数。
3. **T02 圣地**：在 0/1/2/3 片相邻树林的圣地看信仰（含经典/职业道德类政策）：每片总计 1，奇数不是 1.5，不少 1。
4. **林地产出**：树林/雨林格在界面上 +1 食物 +1 文化；未改良 +2 生产力；研究保护地球后再 +3 文化 +2 信仰；盖伐木场后只保留食物/文化。
5. **T03/T04 林地**：建先祖林地（成本约为保护区一半），看魅力分档产出、住房、文化炸弹；建古树林后相邻未改良树林 +1 生产力，行会后 +2，建避难所后再 +5（上面 4/5/12）；0/1/2 座林地覆盖同一格、跨城共享林格，奖励不叠；既有与新造建筑都响应。
6. **T05**：植树/砍树/修路/改良/掠夺后，旅游与魅力和及时变；**未工作的林地也有旅游**。
7. **P0 #1 与 T09**：见本文开头的 `DebugOverride` 序列 2→3→0→72，存档读档，迁都/捕城各一次；城市旅游无累计漂移，被占城市上的载体被清掉。
8. **T08**：宣友 → 结盟 → 过期，对照面板里的 F/A/B 与每回合明细的外交支持（只有白银增加）；“单塔邻两国”等塔相关等 WP4 落地再测。
9. **人口增长 −20**：与空中花园、住房、宜居度同看增长率。

---

## 与 master / impl-plan 的出入

1. 塔的文化与旅游合并成一个 `TOWER` 载体家族（每位同时给文化和旅游，数值相同），而非两个家族。
2. 用词：master 的“园林”在效果文本里写成官方名“古树林”，“森林”写成官方名“树林”。
3. 领袖特质文本放在 `Text_CivTrait.sql`（见 Texts）。
4. 外交 B 只数塔的六个邻格，不含塔所在格；是否应含塔所在格（塔建在别国领土内时）待统筹者定。
5. 新增状态键见最终回报。
