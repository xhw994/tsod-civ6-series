# 戈尔贡平台重做 · 实现计划（#81，#82 衔接）

仓库 R 为系列仓库根，M 为 `mods/cecil-empire`。规矩与做法照 `mods/talronde-empire/docs/impl-plan.md` §0.4（盒子上测新增文件的做法甲、乙）、§4.5（贴评论格式）、§7（派发模板），把前缀换成 `TSOD_CE_` / `TsoDCE_`。

## 1 已核实的事实

- 戈尔贡现状在 `M/src/Core/TsoDCE_Units.sql`：陆地、造价 420、维护 3、移速 2、视野 5、`PrereqTech TECH_COMPUTERS`，标签 `CLASS_TSOD_GORGON_PLATFORM`、`CLASS_OBSERVATION`、`CLASS_SUPPORT`，`UnitReplaces UNIT_DRONE`；#81 之前 +5 由 `ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS`（挂 `CLASS_SIEGE`，需求要求与平台相邻）提供；没有任何治疗，说明文字却写了「能治疗邻近单位」，英文写 "Atomic era"。
- 已发布但不带 `TSOD_CE_` 前缀的戈尔贡 ID 共 7 个（`CLASS_TSOD_GORGON_PLATFORM`、`ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS`、`TSOD_GORGON_PLATFORM_SIEGE_BONUS(_REQS)`、`ADJACENT_TSOD_GORGON_PLATFORM_REQ`、`TRAIT_UNIT_TSOD_GORGON_PLATFORM`、`MOMENT_UNIT_TSOD_GORGON_PLATFORM`）原样保留，其中 `TSOD_GORGON_PLATFORM_SIEGE_BONUS_REQS` 与 `ADJACENT_TSOD_GORGON_PLATFORM_REQ` 在 2 格范围改动（#92）里随相邻需求一起删除；新 ID 才加 `TSOD_CE_`。
- `TsoDCE_AI.sql:69`、`TsoDCE_Config.sql`、`Icons/TsoDCE_UnitIcons.xml` 引用戈尔贡，不改。
- `M/src/TSODCecilEmpire.civ6proj` 手工维护，`ModVersion 4`，没有 `Scripts/` 目录；版本 4 固定在 `7d0b452`，Windows 构建、尚未上传。#81 进版本 5。
- 盒子 `Mods/TSODCecilEmpire` 与 `mods-cooked/TSODCecilEmpire` 是版本 3（带做失败的琥珀模型），不能当上传包；测试不动它。
- 数据（盒子缓存库 1.0.12.74）：`TECH_FLIGHT` 1250、`TECH_COMPUTERS` 1660；观测气球 `TECH_FLIGHT` 造价 240 升级为无人机；无人机 `TECH_COMPUTERS` 造价 420。`Units.AirSlots > 0` 官方只有航母（海）。奢侈品（`Frequency>0 OR SeaFrequency>0`）共 28 种。`MODIFIER_PLAYER_ADJUST_FREE_RESOURCE_IMPORT` 官方只用在战略资源上，奢侈品没有官方先例（盒子探针已通过，见 §2）。`MODIFIER_PLAYER_UNIT_GRANT_AIR_SLOTS` 存在（航母晋升在用）。
- 引擎按标签写死：`CLASS_DRONE` 的 +5，没有修正行；`ABILITY_UNOBSTRUCTED_VIEW` 戈尔贡现在就有。攻城 +1 射程是数据：能力 `ABILITY_RECEIVE_RANGE_BONUS`（挂 `CLASS_FORWARD_OBSERVER`，即各攻城单位）的修正 `RECEIVE_RANGE_BONUS`（`MODIFIER_UNIT_ADJUST_ATTACK_RANGE`，+1），需求是相邻有己方 `CLASS_OBSERVATION` 单位；戈尔贡带该标签，所以相邻的 +1 三个模块都有。实测（#92）：观测单位被删除后这个 +1 仍保留到该攻城单位移动（过回合不消），观测单位移动离开时不保留。`ABILITY_OBSERVATION_STRENGTH_BONUS` 只有说明文字、没有修正。医疗回血是 `CLASS_MEDIC` 上的 `MEDIC_INCREASE_HEAL_RATE`（+20，相邻），戈尔贡不加 `CLASS_MEDIC`。
- 同一 UpdateDatabase 动作内按文件名序加载，外键在全部动作之后才校验，所以账本 SQL 放单独动作（LoadOrder 110）。
- 区域格的 `Plot:GetYield` 为 0，市中心格保留地块产出（套件卡，已实机）。UI 发出的 EXECUTE_SCRIPT 只在本地玩家自己的回合有效。Gameplay 侧没有 `BuildQueue:CanProduce`，UI 侧可用（P2 实测）。新加的 TraitModifiers 只在新局挂上，验收一律新开局。
- 官方英译本有 "Gorgon Platform(s)"、"Project 115"、"Dawn of the Mortal World"；第 1324、1334、1375 章没有官方英文。
- 通知槽：白银 `USER_DEFINED_6/7`，塔尔隆德 `8/9`，塞西尔不占；能用飘字就不用通知。

## 2 假设与结论

Step 0 已在盒子实机测完（证据与原始日志见 `M/docs/test-log.md`「戈尔贡 Step 0 探针（issue #81）」）。

| # | 结论 | 含义与落点 |
|---|---|---|
| H1 | 通过（变体甲）：陆地单位填 `AirSlots=1` 能当转场目标；双翼机换防目标含戈尔贡格，落格后随戈尔贡移动（31,15→30,13），下回合能空袭（敌方战士伤害 93）并仍在戈尔贡格；槽满后第二架 `CanStartOperation` 为 false；存读档后仍在；戈尔贡被消灭时飞机一并消失。变体乙（`Inactive=1` 能力 + `ChangeAbilityCount`）槽位 1→2→1 通过 | 底座 `AirSlots=1`，不走「龙骑兵蜂群空袭」兜底，不用 `PlaceUnit`。变体乙是 #82 加载机位的做法。平台被消灭时机上飞机一并损失，文本照此写 |
| H2 | 通过：授予飞行后戈尔贡可造、观测气球不可造，气球升级目标是戈尔贡；授予计算机后无人机对塞西尔仍不可造；换成 AI 读，戈尔贡不可造、无人机可造；百科页「取代」项显示「无人机」（`UnitReplaces`），说明文字是旧的 | 不加替身单位，不改 TechTree。说明文字由 D 包改。科技树「飞行」「计算机」卡片没看成，R2 补截图 |
| H3 | 通过：市中心区域、市中心地块、城市级三种加食物，Gameplay 余粮当回合都变，粮库按新余粮增长，置 0 恢复 | 代耕的产出走市中心区域产出（`MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE`） |
| H4 | 不通过：在岗地块挂「生产力 +2」置 1 后，城市级产出当回合 +2，UI 一侧 `Plot:GetYield` 当回合也变，Gameplay 一侧 `Plot:GetYield` 在同一段代码、下一次调用、过回合（属性一直为 1）都读旧值，置 0 同样不动 | 防滚雪球公式不依赖 Gameplay `Plot:GetYield` 读已生效的位，改用 Gameplay 自己的账本，城市级产出只用来对账（§4 契约） |
| H5 | 部分通过：丝绸、葡萄酒置 1 后首都宜居度 2→3，当回合生效、过回合不变、置 0 回落；对照组官方咖啡挂在 AI 上同样 +1。铁「提取」开两回合储量 0→2→4，关掉后停住、储量保留。Gameplay `GetResourceAmount` 读 0，UI 读 1。奢侈品进口副本不在交易列表，铁的储量在交易列表。`ChangeResourceAmount` 发的版本可交易 | 奢侈品进口、战略提取都用属性位开关；进口副本不可交易，正合只供自用，不设防转卖规则（采用）；变体丁不用。种植园那项没测，归 R1 |
| H6 | 不通过：Gameplay 的 `PlayerDiplomacy` 没有开放边界方法，UI 有 `HasOpenBordersFrom` | A3：UI 回传本地玩家状态，AI 要求站在对方领土内（§4 契约） |
| H8 | 通过：Gameplay 的 `Unit:ChangeMovesRemaining`（-1 后 +1 还原）、`Plot:GetWorkerCount`、`Cities.GetPlotPurchaseCity`（己方格返回城市、无主格返回 nil）可用 | B 包直接用 |
| H9 | 通过：Gameplay 写单位属性，UI 读回同值 | 模态窗读单位属性做预览 |
| A1 | `ChangeAbilityCount` 去掉 `ABILITY_OBSERVATION_STRENGTH_BONUS` 后相邻攻城单位仍 +1（nearRange 3）；该能力只有说明文字，射程来自 §1 的 `RECEIVE_RANGE_BONUS` | 相邻的 +1 三个模块都有；塞西尔单位由脚本给（§4） |

引擎事实（已实测，B、C、tester 要用）：

- Gameplay 一侧，`pCity:GetYield`、`GetGrowth():GetFoodSurplus()` 当回合反映新写的位；UI 一侧的余粮、城市食物滞后一回合，UI 的 `Plot:GetYield` 当回合就变。
- Gameplay `SetTech` 之后，UI 的本地玩家 `HasTech` 到下一回合才更新；`CanProduce(hash, true)` 当回合已更新。需要科技判断时用 `CanProduce` 或放在 Gameplay 侧。
- 宜居度读数与 UI `GetResourceAmount` 当回合就变。
- 单位出现的事件是 `Events.UnitAddedToMap` 与 `Events.UnitUpgraded`；`GameEvents.UnitAddedToMap` 订阅不报错，实测不触发（#92）。脚本生成（`InitUnit`）的第一座平台当回合生效，已实机；购买、生产走同一事件，待实机复验。
- 需求的主体是单位时（单位能力的修正），`REQUIREMENT_PLAYER_HAS_CIVILIZATION_OR_LEADER_TRAIT` 恒为假，取反后恒真，特性持有者也一样；`REQUIREMENT_PLAYER_TYPE_MATCHES`（`CivilizationType`）和 `REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES` 按单位的拥有者判断，有效（#92 实测）。
- 偶发：新开局回合 1 卡在 `kRecieveMessage_AIProcessing` 十分钟以上，反复切本地玩家后积压的命令才一起执行；重开一局无此现象，原因没查清。盒子上遇到就重开。

实现包内测（Step 0 没测，归实现包）：

| 项 | 内容 | 归属 |
|---|---|---|
| H7 | 光环的战斗力修正读格属性：R1b 实测战斗里 PLOT_PROPERTY 读守方格，攻方自己站在光环里不触发（守方 +5 通过）。模块 1 陆军与空军 +5 改为接收能力 Inactive、无需求，由 Gameplay 对光环内己方单位 `ChangeAbilityCount` 开关（单位属性 `TSOD_CE_GORGON_M1_BUFF`）；模块 1 空军回血 +10 由脚本在玩家回合开始对光环内受伤飞机 `ChangeDamage(-10)`（原版飞机在测试条件下不回血，数据修正无效）；模块 2 友军防御读守方格，保持格属性需求；攻城 +5 同样是 Inactive 接收能力，由脚本开关 | R1c 复测 |
| H10 | 按钮 `ChangeParent` 进单位面板后，同一 Context 做模态窗不影响按钮 | C 包桩测试；R1 开局冒烟，R2 全测 |
| H11 | AI 塞西尔不会因戈尔贡有 `AirSlots` 行为异常 | R2 挂机 20 回合 |
| 种植园 | 已建种植园的丝绸格，`GetResourceAmount` 是否把进口那份也算；在交易界面用真鼠标确认丝绸进口副本选不出来 | R1 |
| 科技树卡片 | 「飞行」「计算机」卡片与戈尔贡百科页的显示，其他文明照原样 | R2 |

## 3 Step 0：引擎探针（S0，已完成）

结果、原始日志与采用路径见 `M/docs/test-log.md`「戈尔贡 Step 0 探针（issue #81）」，结论汇总在 §2，已贴 #81。探针 mod 在 `M/tests/gorgon_harness/`（手写 modinfo，永不发布，ID 一律 `TSOD_CE_GORGON_PROBE_*`），脚本在 `M/tests/probes/gorgon_*.lua`，复跑照 `gorgon_harness/RUN.txt`；两者不进任何发布包，归档不动。证据在盒子 `~/Workspace/acceptance-cecil-81/step0/`（不入库）。

套件知识卡（铁律 14）由统筹者补：陆地 `AirSlots` 载机、进口开关（副本不可交易，Gameplay 读 0、UI 读 1）、属性位对 Gameplay `Plot:GetYield` 不可见、UI `HasTech` 滞后一回合。

## 4 实现拆包

**契约（已冻结）**：下列名称、键、命令、公式与登记表在 #81 内不改；确需改动由统筹者改本节并通知各包。

- 底座数值：`PrereqTech TECH_FLIGHT`、造价 280、维护 2、`BaseMoves` 3、视野 5、`AirSlots=1`、`AntiAirCombat` 75；`UnitReplaces UNIT_DRONE` 保留，不加替身单位，不改 TechTree。
- 范围：模块 1、模块 2 的光环 2 格（含 115 号工程之后）；后勤增产 1 格，115 号工程后 2 格；信号基站 2 格。
- +1 射程：塞西尔单位只有一个来源。原版 `RANGE_BONUS_REQUIREMENTS` 加需求 `REQ_TSOD_CE_GORGON_NOT_CECIL`（`REQUIREMENT_PLAYER_TYPE_MATCHES` 取反，`CIVILIZATION_TSOD_CECIL_EMPIRE`；脚本的 `CECIL_CIV` 是同一个文明，要一起改），塞西尔退出原版观测加成；脚本对距己方 `CLASS_OBSERVATION` 单位 1 格内、或处在模块 1、2 光环里的己方攻城单位开 `ABILITY_TSOD_CE_GORGON_AURA_RANGE`（`Inactive`，挂 `CLASS_FORWARD_OBSERVER`），场上没有平台时也维护。原因是原版加成在观测单位被删除后还留着，脚本另给 +1 会叠成 +2。其他文明保持原版；他们若拿到戈尔贡平台，脚本不给射程。伟人、晋升给的射程另算。
- 载机：#81 只用底座 `AirSlots=1`（变体甲）。#82 加载机位用变体乙：`MODIFIER_PLAYER_UNIT_GRANT_AIR_SLOTS` 挂在 `Inactive=1` 的能力上（`ABILITY_TSOD_CE_GORGON_DAWN_LINKED` 或 #82 自建），Gorgon.lua 用 `ChangeAbilityCount` 开关。
- 数据库 ID：`ABILITY_TSOD_CE_GORGON_MOD_COMBAT / _SUPPORT / _FARM / ABILITY_TSOD_CE_GORGON_DAWN_LINKED`（全部 `Inactive=1`，挂 `CLASS_TSOD_GORGON_PLATFORM`）；光环接收能力 `ABILITY_TSOD_CE_GORGON_AURA_*`；修正与需求 `TSOD_CE_GORGON_*`、`REQ_TSOD_CE_GORGON_*`、`REQSET_TSOD_CE_GORGON_*`。
- 地块属性：光环 `TSOD_CE_GORGON_AURA_M1`、`_M2`（值 1，对应模块 1、模块 2 的光环；Gameplay 按格去重写入）；账本位族与位宽（值 = 各位 2^bit 之和，超出上限截断并写日志）：

| 位族 | 记在 | 位宽 | 上限 |
|---|---|---|---|
| `TSOD_CE_GORGON_PY_<YIELD>_<bit>`（在岗 +50%） | 在岗地块 | 4 | 15 |
| `TSOD_CE_GORGON_CC_<YIELD>_<bit>`（代耕） | 目标城市市中心 | 7 | 127 |
| `TSOD_CE_GORGON_STRAT_<RES>_<bit>`（战略提取，每回合量） | 首都市中心 | 4 | 15 |
| `TSOD_CE_GORGON_LUX_<RES>`（奢侈品进口开关） | 首都市中心 | 1 | 1 |
| `TSOD_CE_GORGON_GOLD_<bit>`（折价金币与基站金币） | 所属城市市中心 | 8 | 255 |
| `TSOD_CE_GORGON_FAVOR_<bit>`（基站外交支持） | 首都市中心 | 7 | 127 |

  `<YIELD>` 为 FOOD、PRODUCTION、GOLD、SCIENCE、CULTURE、FAITH。另有 Gameplay 账本的基础快照 `TSOD_CE_GORGON_BASE_<YIELD>`（在岗地块，只由脚本读写，没有修正读它）。
- 单位属性：`TSOD_CE_GORGON_MOD`、`_COOLDOWN_UNTIL`、`_ENG_CHARGES`、`_PREVIEW`；受益单位上的 `_M1_BUFF`（模块 1 战斗力）、`_RANGE_BUFF`（脚本给的射程）。玩家属性：`_MARKS`、`_DAWN`、`_ACTIVE_COUNT`、`_OB_<对方玩家 ID>`（UI 回传的开放边界，值为回传时的回合数）。
- 命令：`TsoDCE_GorgonSwitch`（UnitID、Module）、`TsoDCE_GorgonEngineer`（UnitID、X、Y、Kind）、`TsoDCE_GorgonBorders`（OtherID、Open）；`ExposedMembers.TsoDCE_Gorgon`；`LuaEvents` 带 `TsoDCE_` 前缀。
- 常量集中一处：光环半径 2、后勤增产半径 1/2、代耕率 75/100、境外冷却 3、工程次数 2。
- 防滚雪球公式：在岗增量 = `round(基础快照 × 50%)`，基础快照存 `TSOD_CE_GORGON_BASE_<YIELD>`。快照只在该格当前没有本包写入位时由 Gameplay `Plot:GetYield` 读取一次，公式从不用「含位的读数」反推基础；改良建成或被掠夺、城市易手、科技变化让基础可能变动时，先把该格的位清零，下一次刷新再重取快照。城市级核对：写入前后 `pCity:GetYield` 的差等于账本里归该城的位值之和，B 包桩测试与 R1 都用它抓滚雪球。桩里让 `GetYield` 分别模拟「含位」与「不含位」，结果必须相同。
- 资源：奢侈品进口 = 自建 DynamicModifiers 类型（`COLLECTION_PLAYER_CITIES` + `EFFECT_ADJUST_PLAYER_FREE_RESOURCE_IMPORT`，每种一条，数量 1，需求读首都市中心的 `_LUX_<RES>`）；战略提取 = `EFFECT_ADJUST_PLAYER_FREE_RESOURCE_IMPORT_EXTRACTION` 同样的做法，读首都市中心的位。写法范本是 `M/tests/gorgon_harness/TsoDCE_GorgonProbe.sql`。进口副本不可交易，不设防转卖规则；Gameplay `GetResourceAmount` 读不到副本，「已拥有该奢侈品」的判断读到的不含戈尔贡自己的副本；变体丁（`ChangeResourceAmount`）不用。
- 产出写入：代耕的全部产出（含食物）写进目标城市市中心的 `CC` 位，走 `MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE`；在岗 +50% 的 `PY` 位走 `MODIFIER_PLAYER_ADJUST_PLOT_YIELD`。
- 开放边界：UI 在本地玩家回合开始与外交状态变化时，对每个已见面的玩家读 `HasOpenBordersFrom`，用 `TsoDCE_GorgonBorders` 回传；Gameplay 以发令玩家为准写 `_OB_<对方玩家 ID>`，采信最近一次回传。AI 塞西尔没有回传，基站要求戈尔贡停在对方领土内（格所有者 = 对方）。
- 科技判断：UI 不用 `HasTech`（滞后一回合）；模态窗要显示的战略资源清单等由 Gameplay 算好写进 `_PREVIEW`，需要判断单位可造时用 `CanProduce(hash, true)`。预览一律读 `_PREVIEW`，不读 UI 一侧的余粮与城市食物（滞后一回合）。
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
| S0 | 已完成 | `M/tests/gorgon_harness/*`、`M/tests/probes/gorgon_*.lua`（归档，不动） |
| A 数据 | coder | `Core/TsoDCE_Units.sql`（只改戈尔贡相关行，琥珀行逐字节不动）、`Core/TsoDCE_GorgonAccounting.sql` |
| B 玩法 | coder | `Scripts/TsoDCE_Gorgon.lua`、`tests/gorgon_tests.lua` |
| C 界面 | coder | `UI/TsoDCE_GorgonModal.xml` / `.lua`、`tests/gorgon_ui_tests.lua` |
| D 文本 | coder | `Texts/TsoDCE_GorgonTexts.sql`；`Texts/TsoDCE_UnitTexts.sql` 只改戈尔贡的说明与攻城加成说明（中英） |
| R1、R2 | tester | 只写证据目录与回报 |
| 统筹者 | 主会话 | `docs/*`、`~/Workspace/acceptance-cecil-81/deploy.sh`、issue 与看板、知识卡；README 等版本 4 上传后再改 |

所有包都不碰 `.civ6proj`、`*.Art.xml`、`Icons/`、`ArtDefs/`、`XLPs/`、`Core/TsoDCE_CivilizationTraits.*`、`TsoDCE_Config.sql`、`TsoDCE_AI.sql`（A 包确需时由统筹者另授权）、`docs/`、`tools/`、`tests/run_tests.lua`、`obelisk_ui_tests.lua`、`dawn_speech_tests.lua`、`vendor/`。

顺序：S0（已完成）→ A ‖ B ‖ C ‖ D（契约已冻结，四包并行写代码与桩测试；D 不等任何实测）→ A 提交推送后，R1 先行段单测 H7，不等 B、C → 合并门 → R1（A+B，调试端口；开局先对 C 的按钮做 H10 冒烟）→ D 定稿 → R2（全部：界面、兼容、数值观察）→ 关 #81、在 #83 交接。合并门：提交已推送；自己的文件静态检查全绿；桩测试通过；统筹者核对 diff 只含独占文件且新增行没有补丁式叙述。H7 不通过时退回 A 改光环接收写法，B 的光环写入只动地块属性、不受影响；替代写法若要脚本授予能力，则改 B 的光环部分。H10 不通过退回 C。

**A 数据**：底座数值（契约第一条，`AirSlots=1`）；4 个 `Inactive` 能力及静态修正（模块 1 防空 +15；模块 2 防空 +25、视野 +2、反隐、每回合回血 35 与行动后回血的接收能力）；光环接收能力（拥有者需求读所在格 `AURA_M1`、`AURA_M2`，只给塞西尔单位）；+5 攻城加成改为脚本开关的 Inactive 能力；账本位修正（`PY`、`CC`、`STRAT`、`LUX`、`GOLD`、`FAVOR`，位宽按契约表）与挂到 `TRAIT_UNIT_TSOD_GORGON_PLATFORM` 的 TraitModifiers；28 种奢侈品的进口修正与各战略资源的提取修正（按资源表 `INSERT…SELECT`，LoadOrder 110 的账本动作里）。

**B 玩法**：切换模块（要有移动力，切完耗尽；本国领土免冷却，境外冷却 3 回合）；工程次数记单位属性且切模块不重置，铁路、堡垒、跑道由脚本建造；光环标记按格去重；后勤增产（在岗 +50% 用契约的基础快照公式；无人地块与外环 75% 代耕；战略与奢侈品空运；已拥有的奢侈品折 +6 金币，「已拥有」读 Gameplay 的 `HasResource` / `GetResourceAmount`）；信号基站，开放边界按契约（读 `_OB_` 属性，AI 要求站在对方领土内）；`MarkDirty` + `GameCoreEventPublishComplete` 节流与 `MARKS` 清理；AI 自动切换；维护 `ACTIVE_COUNT`；写预览属性（含战略资源清单，不让 UI 读科技）；`DAWN=1` 时后勤增产 2 格、100% 的分支写好但默认不触发。

**C 界面**：「模块整备」按钮挂进 `StandardActionsStack`（`LookUpControl` 判空，补算面板宽度，参照白银 `RelayoutUnitPanel`，不用 ReplaceUIScript）；居中模态窗三张模块卡片、含不可切换的原因，预览读 `_PREVIEW`，不读 UI 的余粮与 `HasTech`；顶部「115 号工程 · 空天链路」状态栏控件做好但默认隐藏，`DAWN==1` 才显示；外交、奇观等全屏画面打开时模态窗自己关闭；本地玩家回合开始与外交状态变化时按契约回传开放边界（`TsoDCE_GorgonBorders`）；图标暂用官方图标，每处借用列进回报。

**D 文本**：中英效果文本、模态窗字符串、能力说明；改掉 "Atomic era" 与「能治疗邻近单位」，百科说明文字改成新设计；+1 射程写明模块 1、2 为 2 格、后勤增产为相邻；平台被消灭时机上飞机一并损失如实写；英文专名先查译名对照与英译本，查不到的列待 Dylan 定。

**DoD 对应**：S0 → 记录与评论已完成，知识卡由统筹者补；A → `db_load_test --prefix TSOD` 0 语句错误 0 外键违例、`modifier_lint` 0 错、新 ID 全带 `TSOD_CE_`、已发布 ID 与琥珀行 diff 为 0；B → `lua_lint` 与 `gorgon_tests.lua`，覆盖 issue 列的 7 项（基础快照公式不滚雪球、在岗 vs 无人外环识别、多台重叠去重、冷却与移动力扣除、工程次数防刷、战略与奢侈品合法性及离开后清零、AI 自动切换），另加 `GetYield` 含位 / 不含位两种模拟结果相同、开放边界采信与 AI 站在领土内、`DAWN=1` 分支、未使用玩家槽 `GetUnits()==nil` 不崩、城市失陷时 `MARKS` 清理、位截断；C → `lua_lint`、`validate_mod`、界面桩测试（含边界回传）；D → `loc_audit`、`term_check.py`；R1 + R2 → 飞行解锁造出、载机、三模块切换、UI 实时预览、粮仓 / 产能 / 战略每回合提取 / 奢侈宜居度实时增减，另加 §2 实现包内测五项（H7、H10、H11、种植园、科技树卡片）、城市级对账、与 SilverTest 全组同开（含提丰 UnitPanel 替换）、退回主菜单读档、旧版本存档能读 0 报错、AI 塞西尔挂机 20 回合 0 运行时错误、数值观察（神难度、标准速度、盘古，`balance_run.py`，只记数据不阻塞）。

盒子上的静态检查：`M/src` 拷进临时目录，在副本 `.civ6proj` 里按登记表补动作与 Content，`tools/scratch_modinfo.py <副本 civ6proj> --out <目录>`，对输出跑 `validate_mod` / `loc_audit` / `modifier_lint` / `lua_lint`，`db_load_test.py <副本 civ6proj> --prefix TSOD`，`luajit tests/<文件>.lua`。实机：统筹者写 `~/Workspace/acceptance-cecil-81/deploy.sh`（照 `~/Workspace/acceptance-cecil-57/one-obelisk/deploy.sh`：游戏关着时 `cp -a mods-cooked/TSODCecilEmpire` 到 `Mods/`，rsync 源码里的 lua、sql、xml 排除 ArtDefs、XLPs、`*.Art.xml`，备份后给 `.modinfo` 补登记 #57 的动作与戈尔贡登记表；#67 语音不登记），测完用 `mods-cooked` 还原，只写这一个目录。

## 5 兼容风险

1. UnitPanel：不用 ReplaceUIScript（提丰已替换，白银与琥珀靠 `ChangeParent` 挂同一个栈）；按钮多会挤宽面板，C 包补算宽度，R2 在 SilverTest 全组下截图验收。
2. 前缀：新 ID、属性键、`OnStart`、`LuaEvents`、`ExposedMembers` 一律带 `TSOD_CE_` / `TsoDCE_`；不动已发布 ID；通知避开 `USER_DEFINED_6` 到 `9`。
3. 地块属性全局共享：光环与账本写在地块上，接收能力只给塞西尔玩家的单位；两个塞西尔玩家同局会串，已知限制，写进 notes。
4. 加载顺序：账本 SQL 单独动作 LoadOrder 110；按奢侈品 `INSERT…SELECT` 生成行时，更高 LoadOrder 的 mod 后加的资源没有对应修正行，Lua 要跳过。
5. 版本 4 固定在 `7d0b452`：#81 期间不改 README 与工坊文案，等版本 4 上传后再改。
6. 旧存档：特性修正只在新局挂上，验收一律新开局，发布说明照版本 4 写「要开新档」。
7. 联机：Gameplay 不用 `math.random`、不读本地玩家（UI 回传的开放边界按发令玩家记账），UI 只显示与请求；其他真人玩家的开放边界 UI 读不到；盒子测不了联机。
8. 子模块指针：工作区里那条没提交的指针改动不是本任务的，不得暂存 `vendor/`。
9. 观测射程：别的 mod 若把 `RECEIVE_RANGE_BONUS` 换到另一个需求集，塞西尔又会同时吃到原版与脚本两个 +1。别的 mod 若把戈尔贡平台给了其他文明，那个文明保持原版加成，2 格光环不给射程。

## 6 盒子与 Windows 的边界

盒子做 #81 的全部源文件、探针 mod、桩测试、静态检查、实机 R1 与 R2（官方图标占位），只靠盒子就能满足 #81 的全部 DoD，满足后关 #81。必须交 Windows 的，#81 关闭时在 #83 留言：

1. 要拉取的提交号清单与 §4 登记表（动作 id、种类、criteria、LoadOrder、Content）。
2. Windows 提交 `.civ6proj` 后，盒子跑 `scratch_modinfo.py <新 civ6proj> --out <目录> --compare <盒子验收用 modinfo>`，确认差别只有烘焙美术与时间戳。
3. `ModVersion` 4 → 5，前提是版本 4 已从 `7d0b452` 上传或 Dylan 另有安排。
4. 图标：「模块整备」按钮与三个模块；规格由统筹者写进 `icon-prompts.md`，最终图由 Dylan 出；附盒子占位借用的官方图标清单。
5. 科技树「飞行」卡片的图标与顺序：Step 0 没看成，用 R2 的截图作对照。
6. 从干净检出构建（`git archive <提交>:mods/cecil-empire` 然后 `build_mod.py --clean`，不带琥珀模型），四条静态检查全过，`TB_ERROR` 为 0；包只拷进盒子 `mods-cooked/TSODCecilEmpire` 与 `Mods/TSODCecilEmpire`，由盒子 tester 用这个包新开局复测。
7. 版本 5 的 README 与更新说明在版本 4 上传后写，上传工坊要 Dylan 明说。
8. 盒子没测联机。
9. #82 若先于 #83 动手完成，要不要并进同一次构建由 Dylan 定。

## 7 #82 衔接

开工条件：#81 的 DoD 全部满足、提交已推送、#81 已关闭，本文件标注的挂点名保持不变。

#81 预留的挂点：`ABILITY_TSOD_CE_GORGON_DAWN_LINKED`（`Inactive=1`，#81 不挂修正；`TSOD_CE_GORGON_DAWN==1` 时 Gorgon.lua 给全部现役与新造的戈尔贡打开）；玩家属性 `TSOD_CE_GORGON_DAWN`（#81 读它切换后勤增产半径 1/2 与代耕率 75/100，桩测试覆盖）；玩家属性 `TSOD_CE_GORGON_ACTIVE_COUNT`（#81 维护，`DAWN==1` 时把编队数 0–12 写进首都市中心的 `TSOD_CE_GORGON_FLEET_<bit>` 位族，加成由 #82 的修正行读这些位）；模态窗顶部状态栏（控件已做好、默认隐藏，`DAWN==1` 显示 `N / 12`）。

#82 自己的新文件：`Core/TsoDCE_Dawn115.sql`（项目用 `UnlocksFromEffect=1` 加特性修正，时代分，`DAWN_LINKED` 的修正，载机位用变体乙，读 `FLEET` 位的编队加成）、`Scripts/TsoDCE_Dawn115.lua`（项目完成写 `DAWN=1`）、`Texts/TsoDCE_Dawn115Texts.sql`、`tests/dawn115_tests.lua`；只有 `TsoDCE_GorgonModal.lua` 补状态栏文字，按先后顺序改。#82 的 Step 0：项目完成的历史时刻与时代分（套件 `moment-from-script.md`）、后勤增产型全部升到 2 格后的性能、编队加成读数。英文名用英译本的 "Project 115""Dawn of the Mortal World"。#82 新增文件并进 #83 还是另开 [Win] issue，由 Dylan 定。

## 8 待 Dylan 定

- 命名（可直接问）：三个模块与「模块整备」的英文名；子效果名（圣光医疗教堂、防空偏转伞、高空鹰眼、跨国信号基站、云底货运）是否进效果文本，建议每个模块只有一个名字、子概念进百科；先查译本与译名对照出草案。
- 发布范围与时间：版本 4 何时上传（要他明说）；版本 5 只含 #81，还是等 #82 一起发。
- 实测之后才可能需要问的（没测之前不贴）：R2 数值观察明显偏离（如模块 2 现代就有 100 防空）时贴数据请他看。
- 不用问、只贴 #81 告知：相邻的 +1 射程三个模块都有；进口副本不可交易；开放边界的实现方式（UI 回传 + AI 站在对方领土内）；状态栏在 #82 之前默认隐藏。

## 9 派活要点

每份简报附塔尔隆德 impl-plan §7 的「本系列规矩」，前缀换成 `TSOD_CE_` / `TsoDCE_`，加盒子限制、文件只写当前事实、只 `git add` 独占文件；提交信息 `feat(cecil): … (#81)`，末尾带署名行，提交后直接推送，推送前 `git pull --rebase`。coder 必读 issue #81、本文件（§2 的结论与 §4 的契约）、`M/docs/test-log.md` 的决定表与 Step 0 条目；范本：白银 `src/Core/TsoDSE_Accounting.sql`、`Scripts/TsoDSE_Accounting.lua`（位账本、`MarkDirty`、`MARKS`、`ClampValue`），白银 `Compat/TsoDSE_Compat_Heroes.lua` 的 `SetAbility` 与 `UI/TsoDSE_Actions.lua` 的重新排版，塞西尔 `UI/TsoDCE_AmberRetire.lua` 与 `Core/TsoDCE_CivilizationTraits.lua` 的 `OnAmberRetireRequest`；标识符先用 `vendor/civ6-modding-suite/scripts/query/query_game_data.py` 核实；规则只写 Gameplay，UI 只显示与请求。tester 必读本文件 §2、§4 的 R1、R2 与 `R/docs/devbox.md` §4；开游戏前先确认没有游戏在跑，证据放 `~/Workspace/acceptance-cecil-81/<轮次>/`，回报已测选项、实测结果、推荐，每条结论标明证据级别，不替 Dylan 做取舍；Gameplay 一侧 `SetTech` 后读 UI 的 `HasTech` 要等下一回合（用 `CanProduce` 当回合可读）。
