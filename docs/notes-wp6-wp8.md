# WP6 / WP8（群星圣殿、取得项目、静谧花园）依据笔记

按源文件分节。证据级别沿用 impl-plan §0：A＝官方定义/源码，B＝本机已有 mod 同结构，P＝组合，需实机。
**本文所有“通过”都只指静态检查、数据库加载与 LuaJIT 桩测试通过；没有一项进过游戏。**
官方路径前缀 G＝`D:/Games/Steam/steamapps/common/Sid Meier's Civilization VI/`。

---

## 总览：P0 #4（全国一次项目）的路线

| 问题 | 结论 | 依据 |
|---|---|---|
| 项目怎么只对白银可见、可开放 | 私有 `MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_{TEMPLE,GARDEN}`（`COLLECTION_OWNER`＋`EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY`），挂在白银文明特质上；`Projects.UnlocksFromEffect=1`，不写 `PrereqTech/PrereqCivic/PrereqDistrict`（`Projects` 没有 `TraitType`，写了会出现在所有文明的科技/市政树上） | A：G/DLC/CatherineDeMedici/Data/CatherineDeMedici_Projects.xml:65–68、RulersOfChina_Modifiers.xml:14–16（同结构）；B：Typhon/src/Core/TsoDTE_Project.sql；A：civ6-modding `content/project-civic-unlock.md` |
| “机械”是哪一项科技 | `TECH_MACHINERY`。官方简中名 `LOC_TECH_MACHINERY_NAME`＝“机械”，弹道学／高级弹道学同样逐字对上 | A：DebugLocalization.sqlite（zh_Hans_CN）。用户写的“机械后”按此理解，进游戏确认时机即可 |
| “圣殿终结后才开放”怎么表达 | 没有“玩家属性＝某值”这种需求（查过 `PLAYER_*` 全部 ~70 个 RequirementType，只有 HAS_BUILDING/HAS_COMPLETED_PROJECT 等）。路线 A：状态→内部建筑 `BUILDING_TSOD_SILVER_GARDEN_RIGHT`（Lua 按保存的状态增删，唯一一份），开放修正的 `SubjectRequirementSet` 是 `REQUIREMENT_PLAYER_HAS_BUILDING`。路线 B：圣殿终结时 `Player:AttachModifierByID('TSOD_SILVER_GARDEN_PROJECT_ALLOW_ATTACHED')`（无条件的孪生修正）。**两条同时开**，任何一条生效项目就开放；`ATTACH_UNLOCK=false` 可单测 A | A：requirement 表；P：A 的“建筑增删后需求集会即时重估”和 B 的“附挂修正读档后还在”都未知，所以双路。项目有 `MaxPlayerInstances=1`，完成后两条路都关死，B 不能撤销也无妨 |
| 30 锤不随科研成长 | `CostProgressionModel='NO_PROGRESSION_MODEL'`、`Cost=30`（官方 MaxPlayerInstances=1 的项目都是这个模型）；随游戏速度缩放 | A：DebugGameplay.sqlite `Projects` |
| 双城并行同一回合只领一次 | `CityProjectCompleted` 里先 `SetProperty(CLAIMED)` 再做任何发放；第二次完成看到已领取就只写日志。另有状态兜底：状态不是 TERMINATED 也拒绝 | B：Typhon TsoDTE_Project.lua 的事件签名；P |

---

## src/Core/TsoDSE_SereneGarden.sql

| 内容 | 说明 |
|---|---|
| `PROJECT_TSOD_SILVER_SETTLE_GARDEN` | Cost=30、`MaxPlayerInstances=1`、`UnlocksFromEffect=1`、`ADVISOR_CULTURE`、无前置 |
| `BUILDING_TSOD_SILVER_SERENE_GARDEN` | 显示建筑。`PrereqDistrict=DISTRICT_CITY_CENTER`、`MustPurchase=1` 且无 `PurchaseYield`（不出现在生产与购买列表）、`Maintenance=0`、不挂任何修正。不开 `InternalOnly`，要在城市建筑列表里看得见。**“不可常规建造”靠 MustPurchase 空购买**，是 civ6-modding `content/hidden-marker-behavior.md` 的 verified-3rdparty 做法，生产列表/购买列表是否真的不出现要进游戏看 |
| `BUILDING_TSOD_SILVER_GARDEN_RIGHT` / `_LEGACY` | `InternalOnly=1` 的内部载体（形状同 WP5 账本载体：Cost 1、城市中心前置），登记 `CivilopediaPageExcludes`。RIGHT 开放项目；LEGACY 带两条永久修正 |
| 永久园林加成 | `MODIFIER_PLAYER_CITIES_ADJUST_BUILDING_YIELD_CHANGE`（`COLLECTION_PLAYER_CITIES`＋`EFFECT_ADJUST_BUILDING_YIELD_CHANGE`）`BuildingType=BUILDING_GROVE`，文化＋2、信仰＋2，经 `BuildingModifiers` 挂在 LEGACY 上。按“每座园林”而不是每片森林；以后建成的园林自动享受。原版保护区建筑为 `BUILDING_GROVE`（园林，150）和 `BUILDING_SANCTUARY`（避难所，440），先祖林地替换的是区域，建筑类型不变（WP3）。依据：官方 `GREATPERSON_WORKSHOP_CULTURE` 等同一类型、Permanent；空中花园用玩家级城市集合修正挂在建筑上（E01） |

**为什么 LEGACY 不直接是显示建筑**：master 要求“接收城被占领或显示条目丢失不移除国家遗产，也不让占领者复制奖励”。显示建筑随城走；LEGACY 由 Lua 按玩家的保存状态维持（丢了在剩余城市重建，未领取的白银玩家身上有就删），所以遗产跟玩家，不跟某一座城。

**加载顺序**：同一个 `UpdateDatabase` action 内按文件名顺序，SereneGarden 在 StarTemple 之前，所以本文件不依赖 StarTemple 的任何行（两个“开放项目”修正类型各自定义）。

**验证范围**：`db_load_test --prefix TSOD_SILVER --prefix TsoDSE`（DebugGameplay.sqlite，风云变幻表，10-29）：本文件 15 条语句、StarTemple 36 条，0 错误，新增外键违例 0。

---

## src/Core/TsoDSE_StarTemple.sql

| 内容 | 说明 | 证据 |
|---|---|---|
| `UNIT_TSOD_SILVER_STAR_TEMPLE` | `Combat=50`、`RangedCombat=60`、`Range=2`、`BaseMoves=1`、`Maintenance=6`、`BaseSightRange=3`、`CanTrain=0`、无 `PurchaseYield`、`DOMAIN_LAND`、`FORMATION_CLASS_LAND_COMBAT`、`PROMOTION_CLASS_RANGED`。`Cost=500` 无实际用处（不可训练）。`Units_XP2.CanFormMilitaryFormation=0`（不合军团/军队）。AI 类型照弓弩手三项 | A：Units 表、`Units_XP2` 中官方 GDR 等的同字段；B：Typhon Unit_BattleMage.sql 的结构 |
| 两档成长 | 能力 `ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS`/`_ADV_BALLISTICS`（Inactive=1，标签 `CLASS_TSOD_SILVER_STAR_TEMPLE`，只给本单位），由单位特质上的 `MODIFIER_PLAYER_UNITS_GRANT_ABILITY` 在拥有弹道学／高级弹道学时发放。近战：`MODIFIER_UNIT_ADJUST_BASE_COMBAT_STRENGTH` +20 / +30；远程：`MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH`（主语要求集＝攻击方＋`COMBAT_RANGED`）+25 / +5。合计 50/60 → 70/85 → 100/90 | B：Typhon `Unit_BattleMage.sql:147–210`，其注释“基础战斗力修正只管近战”是该 mod 实机结论（E14）；差值按 impl-plan §WP6 |
| 战斗预览 | 只给两条远程修正写 `Preview` 串（格式沿用提丰“+{1_Amount} 名称”）；近战基础值修正计入面板基础值，不写预览 | B：同上 |
| 取得项目 `PROJECT_TSOD_SILVER_REFIT_TEMPLE` | Cost=500、`NO_PROGRESSION_MODEL`、`MaxPlayerInstances=1`、`UnlocksFromEffect=1`；开放修正 `TSOD_SILVER_REFIT_TEMPLE_ALLOW` 的主语要求集是 `REQUIREMENT_PLAYER_HAS_TECHNOLOGY TECH_MACHINERY`（不在 `Projects.PrereqTech` 写科技，理由同总览） | A/B 同总览 |
| 存续期信仰 +15% | 内部建筑 `BUILDING_TSOD_SILVER_TEMPLE_ALIVE`（InternalOnly，唯一一份，Lua 按“状态＝ALIVE 且单位真实存在”增删）带 `MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_MODIFIER`，Amount=15、`YIELD_FAITH`，主语要求集＝“城市拥有已完工先祖林地”（`REQUIREMENT_CITY_HAS_DISTRICT`）。这是产率百分比，不是给余额加 15% | A：官方该修正类型（Leaders.xml 的 HIGH_DIFFICULTY_*_SCALING）；P：挂在建筑上的玩家级集合修正，空中花园先例（E01） |

**验证范围**：见上，仅数据库加载。不证明游戏里项目会出现、能力会发、面板显示 50/60→100/90、百分比修正落到城市。

---

## src/Scripts/TsoDSE_StarTemple.lua

### 状态与键
| 键 | 值 | 说明 |
|---|---|---|
| `TSOD_SILVER_TEMPLE_STATE` | 0 LOCKED、1 AVAILABLE、2 ALIVE、3 TERMINATED、4 GARDEN_SETTLED | **数字而不是字符串**：官方没有字符串型 `SetProperty` 的用例（WP4 同判断）。对外一律经 `GetState()` 得到名字。唯一写入口 `Advance`，只允许 +1 |
| `TSOD_SILVER_TEMPLE_UNIT_ID` / `_GENERATION` | 单位 id；降落次数 | 终结后清单位 id，代次保留 |
| `TSOD_SILVER_TEMPLE_PENDING` | 完成项目的城市 id | **待部署权利**：项目完成时先写它，再尝试降落。落点占满、`InitUnit` 没产出单位、中途读档，下一个玩家回合开始再试；降落成功才清除。完成≠实体已生成，两个收据分开 |
| `TSOD_SILVER_TEMPLE_REMOVED_TURN` | 回合数 | 一次没有收据的移除，等收据或下个回合开始再判 |
| `TSOD_SILVER_TEMPLE_COMBAT_TURN` | 回合数 | 圣殿最近一次参战的回合；移除发生在它之后 `COMBAT_WINDOW`（1）回合内就算战死 |
| `TSOD_SILVER_TEMPLE_END_REASON` | 1 坠毁、2 战死、3 未能辨认、4 解散 | 只记录，不驱动规则 |

### 降落
项目完成（`Events.CityProjectCompleted`，过滤项目 id、`bCancelled`、白银玩家、状态未到 ALIVE、没有待部署）→ 写待部署 → `TryLand`：先看玩家名下是否已有圣殿单位（有就收养，不重造——读档/中断修复），否则选落点：完成城的城格→一圈→二圈，要求陆地、非山、非不可通行、**没有任何单位**、归属为自己或无主（不落进别国领土）。`UnitManager.InitUnit(playerID, 单位类型名, x, y)`（官方 AustraliaScenario.lua:1387 的调用形状）后再扫描玩家单位确认真的出现，才写状态与代次。通知用 `USER_DEFINED_7`。

### 终结（接口约定）
| 路径 | 判定 | 结果 |
|---|---|---|
| 主动坠毁 | WP7 在单位删除之后、战吼之前调 `ExposedMembers.TsoDSE_StarTemple.OnTempleTerminated(playerID, "CRASH")`；`ExposedMembers` 不可达时它改发 `GameEvents.TSOD_SILVER_TEMPLE_TERMINATED.Call`，本模块已 `.Add` | ALIVE→TERMINATED，原因 1；幂等（第二次返回 false） |
| 战斗阵亡 | `GameEvents.OnCombatOccurred(攻方玩家, 攻方单位, 守方玩家, 守方单位)` 每场战斗都到 Gameplay（实机日志 `OnCombatOccurred reaches this script`）；圣殿是攻方或守方时把当前回合写进玩家属性 `TSOD_SILVER_TEMPLE_COMBAT_TURN`。`Events.UnitKilledInCombat(killedPlayer, killedUnit, …)` 也到 Gameplay，写“战斗收据”（本会话内存）。移除时有战斗收据、或圣殿在本回合或上一回合打过仗（敌方回合里被打死，要到本方下个回合开始才发现），就终结为战死（原因 2）。若移除先到、收据后到，等收据到再终结 | ALIVE→TERMINATED |
| 解散 | 引擎没有任何东西把删除告诉 Gameplay：Gameplay 里订阅 `UnitCommandStarted` 收不到删除，UI 里的 `UnitCommandStarted` 对删除也不触发（只对“取消”触发，实机）。所以没有坠毁、近期也没打过仗的移除就是解散：**不终结、不开放花园**，状态仍是 ALIVE，单位 id 清空、内部建筑撤掉（没有第六个状态，见“出入”），原因 4 | 状态不变 |
| 无法辨认的移除 | 移除先于任何收据到达时记 `REMOVED_TURN`，在该玩家下一个回合开始统一判：有战斗收据就是战死，否则默认当解散（`UNEXPLAINED_AS_DEATH=false`），改成 true 则当战死（原因 3） | 见“出入” |
| 主动坠毁窗口 | 读 WP7 写的玩家属性 `TSOD_SILVER_CRASH_TXN`（不经 ExposedMembers，属性是共享的游戏状态）；窗口里的移除事件一律忽略，交给坠毁路径 | — |

`UnitRemovedFromMap` 触发时单位已不在，所以先 `FindID` 确认确实不在才算移除；单位还在就忽略。

### 内部建筑与回合
每个白银玩家回合开始（`GameEvents.PlayerTurnStarted`＋`Events.PlayerTurnActivated` 两个入口，都幂等）：LOCKED 且已有 `TECH_MACHINERY`→AVAILABLE；ALIVE 但单位不见了（读档后）→按上面的判定；重试待部署；`SyncCarrier`（唯一一份存续建筑，在首都，首都没了就第一座城）；通知花园模块 `Sync`。

### 暴露接口
`ExposedMembers.TsoDSE_StarTemple = { GetState, IsAliveTemple, OnTempleTerminated, MarkGardenSettled, HasPendingLanding }`。`MarkGardenSettled` 是对约定的补充：状态机唯一拥有者是本模块，花园模块完成领奖时要让状态走到 GARDEN_SETTLED，只能请它走。

---

## src/Scripts/TsoDSE_SereneGarden.lua

- `Events.CityProjectCompleted`：过滤项目 id、`bCancelled`、白银玩家 → 已领取就只写日志 → 状态不是 TERMINATED 也拒绝 → **先写 `TSOD_SILVER_GARDEN_CLAIMED`/`_CITY_ID`（锁）**，再 `MarkGardenSettled`，再 `Sync`（撤 RIGHT、建 LEGACY、在完成城建显示建筑），最后通知。
- `Sync(playerID)`（回合开始＋读档第二入口＋圣殿终结时被调）：已领取→LEGACY；未领取且圣殿 TERMINATED→RIGHT（并按会话附挂一次孪生修正）；领取城仍在而显示建筑一座都没有→补建（处理“锁了但没建完”）。领取城丢了不补建，LEGACY 若随城丢失就在剩余城市重建；没领取的白银玩家身上若有 RIGHT/LEGACY（占领带来的）一律删除。
- 读状态：优先 `GetState()`，拿不到就直接读 `TSOD_SILVER_TEMPLE_STATE` 属性（同一套 0–4 编号）。回写 GARDEN_SETTLED 优先 `MarkGardenSettled`，拿不到发 `GameEvents.TSOD_SILVER_GARDEN_SETTLED`。
- 其他城市队列：RIGHT 撤掉、项目达到次数上限后，是否自动退出队列要实机看（T13）。没有调用 `CityBuildQueue:CheckActiveProduction`——不知道它的副作用。
- 暴露：`ExposedMembers.TsoDSE_SereneGarden = { Sync, IsClaimed, GetClaimCityID }`。

---

## 文本

- `Texts/TsoDSE_Text_StarTemple.sql`（前端也载入：`Config.sql` 的前端条目引用单位名和说明）：单位、两档成长（含战斗预览串）、取得项目、存续建筑名、通知（降落/等待/阵亡/坠毁）。
- `Texts/TsoDSE_Text_SereneGarden.sql`：项目、显示建筑、载体名、领取通知。项目完成句照 dialogue-draft §4 “花园安置完成”，永久奖励句改成规则文本不带“你”。
- 没有第二人称；响应率文字：单位说明写“响应率70%”，两档成长说明写“提升到80%/90%”，不对应任何数值修正。英文名是工程候选：Star Temple、Deep Power Chamber Refit、First Repair、Anti-gravity Array Refit、Settle the Serene Garden、Serene Garden。
- `loc_audit`（构建副本）：定义 130 个 tag，引用 137 个，无缺；en_US／zh_Hans_CN 各 130；同一 (Tag, Language) 全 `Texts/` 跨文件检查无重复。

---

## 与 master / impl-plan 的出入（及原因）

1. **视野 3**：master 未给，取 3（巨型平台；弓弩手为 2）。改一个数即可。
2. **解散的状态**：master 只说“解散不作为领奖捷径”，没说解散后状态。五个状态里没有“放弃”，所以实现成“状态仍是 ALIVE，单位 id 清空，没有存续建筑，花园不开放，也不能再造圣殿”。若想要第六个状态或在 UI 上拦住解散，由用户定。
3. **没有战斗记录的移除当解散**：删除在引擎里没有任何可用信号，战死则有 `OnCombatOccurred` 与 `UnitKilledInCombat`（实机两者都到 Gameplay）。因此把“近期打过仗”当战死的证据，其余移除当解散。代价：圣殿攻击后同一回合内被主人删掉会被当成战死；被非战斗手段（别的 mod 的 `UnitManager.Kill`）移除会被当成解散。取舍写在常量 `UNEXPLAINED_AS_DEATH` 与 `COMBAT_WINDOW` 上。
4. **状态用数字**：见上。
5. **花园开放双路**：master 只要求“终结后向白银开放”，没规定载体；见总览。
6. **圣殿 +15% 信仰靠内部建筑承载**：impl-plan 说“可用玩家持有存续显示/内部状态承载”，这里取内部建筑。
7. **落点规则**：master 只说“被占满保存待部署”；具体合法落点（陆地、非山、无任何单位、不进别国领土、范围 2）是实现取舍。
8. **项目顾问类型**：圣殿项目 `ADVISOR_CONQUEST`，花园 `ADVISOR_CULTURE`，只影响提示图标分类。
9. **没有 ArtDef**：本包文件清单里没有美术文件，也不碰 `Art.xml`。单位现在没有自己的模型条目；占位建议复制官方 `UNIT_GIANT_DEATH_ROBOT` 的 `Units.artdef` 条目并改名 `UNIT_TSOD_SILVER_STAR_TEMPLE`（它也是大体型陆地单位、同样禁合编），由统筹者／WP11 落地。图标名待 WP10：`ICON_UNIT_TSOD_SILVER_STAR_TEMPLE`、`ICON_BUILDING_TSOD_SILVER_SERENE_GARDEN`、项目图标。
10. **真奇观花园**：没做，主方案未走不通。

---

## 需实证项与进游戏的测试步骤

先看三个日志：`Database.log`（`TSOD_SILVER_` 相关外键/未知类型）、`Lua.log`（`[TsoDSE] StarTemple:` / `[TsoDSE] SereneGarden:` 开头的行）、`Modding.log`。开发者面板（FireTuner，Gameplay 环境）可以直接查状态：`ExposedMembers.TsoDSE_StarTemple.GetState(0)`。

| 编号 | 做法 | 看什么 | 失败时先换什么 |
|---|---|---|---|
| P0-4a | 白银＋另一个文明开局，白银城市生产列表 | 研究“机械”前白银没有“改造深层动力舱”，研究后出现、造价500（标准速度）；另一个文明始终看不到；科技树/市政树上没有这个项目的图标 | 若研究后不出现：核对 `TSOD_SILVER_REFIT_TEMPLE_ALLOW`（主语要求集）是否被评估；读旧存档要 `Players[0]:AttachModifierByID('TSOD_SILVER_REFIT_TEMPLE_ALLOW')` |
| P0-4b | 圣殿还活着/未造时看白银所有城市的生产列表 | 没有“安置静谧花园” | — |
| P0-4c | 把 Lua 里 `ATTACH_UNLOCK=false`，圣殿阵亡/坠毁后看列表 | 出现，造价30；换时代后造价仍30；改游戏速度造价按速度缩放。此步单测路线 A（RIGHT 建筑＋需求集） | A 不开放则只剩 B；`Lua.log` 里应有 `AttachModifierByID` 无报错 |
| P0-4d | 恢复 `ATTACH_UNLOCK=true`，读档再看 | 读档后项目仍开放（B 的持久性）；领取前后 `ATTACH_UNLOCK` 都不影响 | — |
| P0-4e | 两座城同一回合把花园做完（调试加产量） | 只有一座出现显示建筑，只一次全国+2/+2（城市信息的园林产出 tooltip 与 Lua.log 一致）；第二座日志 `completed the garden again … no second reward`；其他城市的在建项目正常退出（T13） | 若旧队列残留：再看是否要调 `CheckActiveProduction` |
| T10 | 圣殿状态面板与战斗预览 | 初始近战50/远程60（面板基础值＋远程攻击预览）；研究弹道学后70/85；高级弹道学后100/90；新生成、读档后同样 | 近战对、远程不对→看 `MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH` 的要求集（`REQUIREMENT_PLAYER_IS_ATTACKING`＋`COMBAT_RANGED`）；面板数与预览数分开记 |
| T10 旁路 | 在白银城市的生产列表、金币购买、信仰购买、大主教礼拜堂、军团/军队合编、大将军 | 圣殿都不出现、不可合编 | `CanTrain=0` 不够则加 `Units.MustPurchase`/PrereqTech 绝不可达；合编不行则查 `FormationClass` |
| 降落 | 完成项目时，先分别满足：城格空；城格被己方单位占；二圈内全占满 | 圣殿出现在城格／一圈；全占满时通知“圣殿等待”，腾出空位后下个回合开始降落，只降一座 | `InitUnit` 无单位产出→看 `Lua.log` 里 `InitUnit did not produce` |
| 存续 +15% | 有/无已完工先祖林地的城市信仰产出 | 有林地的城＋15%，没有的不变；圣殿阵亡/坠毁后消失 | 不生效→先看内部建筑是否在首都（城市建筑列表不显示 InternalOnly，用 FireTuner 查 `HasBuilding`）；再换成每城市载体 |
| T12 | ① 让敌军击杀圣殿 ② 点解散（删除） ③ WP7 的坠毁按钮 ④ FireTuner `UnitManager.Kill` | ①日志 `temple took part in a combat` 后 `temple ended: DEATH`，花园开放；②下个回合开始日志 `disbanded`，花园不开放（实机已验证）；③`CRASH`，花园开放，只通知一次；④无坠毁无战斗，当解散 | ①走成 `disbanded`＝圣殿的战斗没被记下（核对 `OnCombatOccurred` 参数顺序），可换 `Events.UnitDamageChanged` 判定 |
| T13 | 领取后丢失接收城；之后新建园林 | 全国+2文/+2信仰不变，新园林也有；占领者没有这个奖励；显示建筑随城易主 | LEGACY 建筑不在了→看每回合 `Sync` 是否重建 |
| T14 | 与提丰/可莉同开 | 提丰的玩家 WMD 过滤不影响圣殿；本包没改 UnitPanel | — |
| 持久化 | 在 ALIVE、AVAILABLE（待部署）、TERMINATED（花园开放未领）、GARDEN_SETTLED 各存一次档并读档 | 状态不变；不重复降落、不重复发奖；存续建筑数量始终 ≤1 | — |

多人、AI（AI 取得/使用圣殿与花园需要 WP9 在 `AiFavoredItems` 登记这两个项目）、跨山海移动（`DOMAIN_LAND` 的首版原型，浮空表现与跨山海能力留给 WP11）均未做。

---

## 新增 ID / 状态键（ids.md 里没有的）

| 类别 | ID |
|---|---|
| 修正类型 | `MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_TEMPLE`、`MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_GARDEN` |
| 建筑 | `BUILDING_TSOD_SILVER_TEMPLE_ALIVE`、`BUILDING_TSOD_SILVER_GARDEN_RIGHT`、`BUILDING_TSOD_SILVER_GARDEN_LEGACY` |
| 修正 | `TSOD_SILVER_TEMPLE_GRANT_BALLISTICS`、`…_GRANT_ADV_BALLISTICS`、`TSOD_SILVER_TEMPLE_BALLISTICS_MELEE`/`_RANGED`、`TSOD_SILVER_TEMPLE_ADV_BALLISTICS_MELEE`/`_RANGED`、`TSOD_SILVER_TEMPLE_FAITH`、`TSOD_SILVER_REFIT_TEMPLE_ALLOW`、`TSOD_SILVER_GARDEN_PROJECT_ALLOW`、`TSOD_SILVER_GARDEN_PROJECT_ALLOW_ATTACHED`、`TSOD_SILVER_GARDEN_LEGACY_CULTURE`/`_FAITH` |
| 需求／集 | `REQ_TSOD_SILVER_PLAYER_HAS_BALLISTICS`、`…_ADV_BALLISTICS`、`REQ_TSOD_SILVER_TEMPLE_IS_ATTACKING`、`REQ_TSOD_SILVER_TEMPLE_COMBAT_IS_RANGED`、`REQ_TSOD_SILVER_HAS_MACHINERY`、`REQ_TSOD_SILVER_CITY_HAS_GROVE`、`REQ_TSOD_SILVER_HAS_GARDEN_RIGHT`；`REQSET_TSOD_SILVER_PLAYER_HAS_BALLISTICS`、`…_ADV_BALLISTICS`、`REQSET_TSOD_SILVER_TEMPLE_RANGED_ATTACK`、`REQSET_TSOD_SILVER_HAS_MACHINERY`、`REQSET_TSOD_SILVER_CITY_HAS_GROVE`、`REQSET_TSOD_SILVER_HAS_GARDEN_RIGHT` |
| 玩家状态键 | `TSOD_SILVER_TEMPLE_PENDING`、`TSOD_SILVER_TEMPLE_REMOVED_TURN`、`TSOD_SILVER_TEMPLE_COMBAT_TURN`、`TSOD_SILVER_TEMPLE_END_REASON`；`TSOD_SILVER_TEMPLE_STATE` 的取值改成数字 0–4 |
| GameEvents | `TSOD_SILVER_TEMPLE_TERMINATED`（WP7 备用路径，本包已订阅）、`TSOD_SILVER_GARDEN_SETTLED`（本包内部备用路径） |
| 通知槽 | `USER_DEFINED_7`（WP7 用 6，提丰用 1–5） |
| LOC | 单位、成长、项目、通知、载体名等共 28 个 tag（中英各一行），在 `Text_StarTemple` 与 `Text_SereneGarden` 里，`loc_audit` 通过 |
| 读取别包的键 | `TSOD_SILVER_CRASH_TXN`（WP7） |

## 对其他会话的依赖

- **WP7**：坠毁流程最后调用 `OnTempleTerminated(playerID, "CRASH")`；或在 ExposedMembers 不可达时发 `GameEvents.TSOD_SILVER_TEMPLE_TERMINATED`。它读 `IsAliveTemple` 做拒绝判断；本包的实现需要它在删除单位前设好 `TSOD_SILVER_CRASH_TXN`（已是它的做法）。
- **WP9**：AI 偏好登记 `PROJECT_TSOD_SILVER_REFIT_TEMPLE`、`PROJECT_TSOD_SILVER_SETTLE_GARDEN`。
- **WP10/WP11**：图标名、单位 ArtDef 占位（见出入 9）。
- **统筹者**：重跑 `tools/gen_civ6proj.py`（新增 Core×2、Scripts×2、Texts×2；`Text_StarTemple` 已在前端白名单里）；登记上表的新 ID／键。
