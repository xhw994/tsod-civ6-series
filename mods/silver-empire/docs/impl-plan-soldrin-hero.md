# 白银帝国 · 英雄模式内置联动实现计划：三形态英雄「索尔德林·霜叶」

> **定位**：`mods/silver-empire` 内置可选彩蛋联动，**仅在同时启用《巴比伦包》与「英雄与传奇」模式（`GAMEMODE_HEROES = 1`）且规则集为风云变幻时加载**。未开启英雄模式或未拥有巴比伦包时零加载、零报错、零副作用。
> **原著依据**：卷 1 第 250 / 268 章（L13081、L13996、L14015–14022、L14818–14876）、卷 4（L13981–14007）。
> **分工**：盒子负责 SQL / Gameplay Lua / UI 按钮 / 文本 / LuaJIT 桩测试与实机验证；Windows 负责新增文件进 `.civ6proj` 首次构建（或盒子先在测试 `.modinfo` 验逻辑）、`Units.artdef` 登记、专属美术出图烘焙与最终重构建拷盒。

---

## 1. 触发条件与工程接线（`tools/gen_civ6proj.py`）

- **巴比伦包 GUID**：`8424840C-92EF-4426-A9B4-B4E0CB818049`（实查 `DLC/Babylon/Babylon.modinfo`）。
- **Criteria 定义**（在 `tools/gen_civ6proj.py` 新增 `HEROES = f"{P}_HeroesMode"`）：
  ```xml
  <Criteria id="TsoDSE_HeroesMode">
    <RuleSetInUse>RULESET_EXPANSION_2</RuleSetInUse>
    <ModInUse>8424840C-92EF-4426-A9B4-B4E0CB818049</ModInUse>
    <ConfigurationValueMatches>
      <Group>Game</Group>
      <ConfigurationId>GAMEMODE_HEROES</ConfigurationId>
      <Value>1</Value>
    </ConfigurationValueMatches>
  </Criteria>
  ```
- **新增文件与加载顺序（`LoadOrder = 17100`，确保晚于官方 `Babylon_Heroes_MODE.xml` 与白银 `Core/*.sql`）**：
  - `src/Compat/TsoDSE_Compat_Heroes.sql` → `UpdateDatabase`（criteria: `TsoDSE_HeroesMode`）
  - `src/Compat/TsoDSE_Compat_Heroes.lua` → `AddGameplayScripts`（criteria: `TsoDSE_HeroesMode`）
  - `src/Icons/TsoDSE_Icons_Heroes.sql` → `UpdateIcons`（criteria: `TsoDSE_HeroesMode`；初版先用 `IconAliases` 借用 `ICON_UNIT_TSOD_SILVER_RANGER` / 官方图标占位，Windows 出图后换真图集）
  - `src/Texts/TsoDSE_Text_Heroes.sql` → `UpdateText`（无 criteria 或挂 `TsoDSE_HeroesMode`，双语 `zh_Hans_CN` + `en_US`）
  - `src/UI/HeroesPopup_TsoDSE.lua` → `ReplaceUIScript`（LuaContext `HeroesPopup`，criteria `TsoDSE_HeroesMode`）：官方英雄弹窗脚本的拷贝，仅多一行 `m_kHeroPortraits["HEROCLASS_TSOD_SILVER_SOLDRIN"]`（官方肖像表是局部表，缺行时创建/消逝/阵亡弹窗会报错）；占位肖像用官方 Anansi 的，真图属 #46。
  - `src/UI/TsoDSE_Actions.lua` → 复用现有 `ChangeParent` 挂载架构，当选中单位为 `UNIT_TSOD_SILVER_HERO_SOLDRIN` 时显示「切换伪装」与「形态特技」两枚按钮（未开英雄模式时 `GameInfo.Units['UNIT_TSOD_SILVER_HERO_SOLDRIN']` 为 `nil`，自动静默跳过）。

> **盒子先测说明**：由于本项新增了 4 个文件，盒子在 Windows 尚未重跑 `gen_civ6proj.py` + `build_mod.py` 前，可在盒子本地 `$CIV6_USER_DIR/Mods/TSODSilverEmpire/TSODSilverEmpire.modinfo` 手动临时登记上述 action 与文件做实机原型验收；功能测通后由 Windows 统一跑 `gen_civ6proj.py` + `build_mod.py` 打包。

---

## 2. 英雄实体与数据表契约（`Compat/TsoDSE_Compat_Heroes.sql`）

严格对齐官方 `DLC/Babylon/Data/Babylon_Heroes_MODE.xml`（阿南西 `UNIT_HERO_ANANSI` 范本）：

### 2.1 ID 契约
| 类别 | ID | 备注 |
|---|---|---|
| 英雄单位 | `UNIT_TSOD_SILVER_HERO_SOLDRIN` | 单单位实体，三形态通过 `Inactive=1` 能力切换，不换单位、不丢寿命 |
| 英雄类别 | `HEROCLASS_TSOD_SILVER_SOLDRIN` | 进英雄模式公共英雄池，完整接入官方发现/召唤/召回/遗物界面 |
| 召唤项目 | `PROJECT_CREATE_HERO_TSOD_SILVER_SOLDRIN` | `RequiredBuilding='BUILDING_MONUMENT'`, `Cost=20`, `COST_PROGRESSION_PREVIOUS_GROUP_COPIES=120`, `UnlocksFromEffect=1`, `MaxPlayerInstances=1` |
| 英雄象征物 | `GREATWORK_HERO_SYMBOL_TSOD_SILVER_SOLDRIN` | 《精制金发假发》/ Fine Golden Wig（`GREATWORKOBJECT_HERO`, `Tourism=6`, `+2` 文化 `+2` 信仰） |
| 英雄史诗 | `GREATWORK_HERO_EPIC_TSOD_SILVER_SOLDRIN` | 《高文·塞西尔绝笔》/ Gawain Cecil's Final Note（`GREATWORKOBJECT_HERO`, `Tourism=6`, `+2` 文化 `+2` 信仰） |
| 单位标签 | `CLASS_HERO_TSOD_SILVER_SOLDRIN` | 挂在 `UNIT_TSOD_SILVER_HERO_SOLDRIN` |
| 形态能力（互斥） | `ABILITY_TSOD_SOLDRIN_FORM_SOLDRIN` / `_SOLDRINA` / `_DELIN` | `Inactive=1`，由 Lua `ChangeAbilityCount` 保证三者任意时刻恰好 1 个生效 |
| 辅助能力 | `ABILITY_TSOD_SOLDRIN_WIND_AURA` / `ABILITY_TSOD_SOLDRIN_DELIN_OVERLOAD` / `ABILITY_TSOD_SOLDRIN_DAZED` | 光环、秃头 <40% 血爆发、受震慑敌军 1 回合减力 |
| 同步命令名 | `TSOD_SILVER_SOLDRIN_SWITCH_FORM` / `TSOD_SILVER_SOLDRIN_CAST_SKILL` | 走 `UnitCommandTypes.EXECUTE_SCRIPT` |

### 2.2 单位基础面板与时代成长
- **`Units`**：`Cost=200`, `Combat=20`, `RangedCombat=32`, `Range=2`, `BaseMoves=3`, `BaseSightRange=3`, `ZoneOfControl=1`, `Domain='DOMAIN_LAND'`, `CanEarnExperience=0`, `FormationClass='FORMATION_CLASS_LAND_COMBAT'`, `PromotionClass='PROMOTION_CLASS_RANGED'`, `MustPurchase=1`, `PurchaseYield='YIELD_FAITH'`, `CostProgressionModel='COST_PROGRESSION_PREVIOUS_COPIES'`, `CostProgressionParam1=300`。
- **`Units_MODE`**：`ActionCharges=6`。
- **`TypeProperties`**：`Type='UNIT_TSOD_SILVER_HERO_SOLDRIN'`, `Name='LIFESPAN'`, `Value='30'`。
- **`HeroClassProgressions`**（完整覆盖 `ERA_CLASSICAL`–`ERA_FUTURE`，参照阿南西并略调近远程）：
  - 古典 `28/40` → 中世纪 `38/50` → 文艺复兴 `48/62` → 工业 `60/74` → 现代 `72/88` → 原子能 `84/102` → 信息 `90/108` → 未来 `94/112`。
- **官方英雄模式兼容修正**：照 `Babylon_Heroes_MODE.xml` 补齐 `PROJECT_CREATE_HERO_*` 的 `MODIFIER_CITY_GRANT_HERO`、神庙/神谕 `-15%` 信仰召回折扣、`TRAIT_LEADER_GILGAMESH_HEROES` `+25%` 召唤加速。

---

## 3. 三形态切换设计与数值规格

> **引擎事实核验**：Civ6 Gameplay Lua **不存在 `Unit:SetName`**（仅 `City:SetName` / `Territory:SetName` 存在）。因此当前形态通过 **3 个互斥 `UnitAbilities` 的名称/描述（直接显示在单位面板与悬停提示）+ 动作按钮动态文案 + 切换时的世界浮字 `Game.AddWorldViewText`** 清晰呈现，且完整保留英雄寿命、充能与遗物归属，零换单位风险。

### 形态 1：「金发的索尔德林」（默认出生形态，戴假发的高阶游侠）
- **被动（`ABILITY_TSOD_SOLDRIN_FORM_SOLDRIN`）**：
  - 忽略树林与雨林移动消耗（复用官方 `ABILITY_HERO_IGNORE_FOREST_TERRAIN_COST` 同类修正）；
  - **「风之祝福」光环**：相邻（1 格）己方远程与攻城单位战斗力 `+5`。借官方 Himiko 的邻接需求集 `AOE_ANY_REQUIREMENTS`，由形态 1 能力 `ABILITY_TSOD_SOLDRIN_WIND_AURA` 把 `ABILITY_TSOD_SOLDRIN_WIND_BOON`（挂 `CLASS_RANGED` / `CLASS_SIEGE`）授予相邻单位；官方没有半径 2 的现成需求集；
  - 因戴假发压制在 70% 出力以下，**不享有受伤不减力与残血爆发**。
- **主动特技：「风之祝福」（消耗 1 英雄充能）**：
  - 对周围 1 格内所有己方远程与攻城单位恢复全部剩余移动力（`RestoreMovement` / `ChangeMovesRemaining`）并回复 `20` 点生命值；若 1 格内无符合条件的己方单位则按钮置灰提示、不扣充能。

### 形态 2：「索尔德琳女士」（女装精灵女猎手，潜行与情报）
- **被动（`ABILITY_TSOD_SOLDRIN_FORM_SOLDRINA`）**：
  - 移动力 `+2`（`MODIFIER_PLAYER_UNIT_ADJUST_MOVEMENT`）；
  - 隐身（`MODIFIER_PLAYER_UNIT_ADJUST_HIDDEN_VISIBILITY`, `Hidden=1`，仅相邻可见）；
  - 无视控制区（`MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_ZOC`）；
  - 无需开放边界即可进入外国领土（`MODIFIER_PLAYER_UNIT_ADJUST_ENTER_FOREIGN_LANDS`）；
  - 远程攻击力 `-15`（潜行伪装态不主打火力输出）。
- **主动特技：「酒馆套话」（消耗 1 英雄充能）**：
  - 需站在**非交战的外国主要文明城市**或**城邦**相邻地块（距离该城市中心 ≤2 或相邻其领土均可，推荐直接判距离目标市中心 ≤2 或相邻其边界且非己方）：
    - **目标为城邦**：立即获得该城邦 **`+1` 使者**（`pPlayer:GetInfluence():GiveFreeTokenToPlayer(iTarget)`）；
    - **目标为主要文明**：立即获得 **1 项该文明已拥有（或随机未触发）的科技尤里卡/市政鼓舞** + **`80 × (当前时代索引+1)` 金币** + **`+15` 外交支持**；
    - **防重复刷同一城**：在目标城市记录 `pCity:SetProperty("TSOD_SOLDRINA_GOSSIP_" .. iPlayer, 1)`，每座城每局最多套话一次（换城可继续套）。

### 形态 3：「武僧德林大师」（扯下假发的秃头真身，解除 70% 封印）
- **被动（`ABILITY_TSOD_SOLDRIN_FORM_DELIN`）**：
  - **近战战斗力 `+15`**（`MODIFIER_UNIT_ADJUST_BASE_COMBAT_STRENGTH` 或 `COMBAT_MELEE` 条件修正；远程攻击时 `-25` 战力，将定位锁死为近战破阵武僧）；
  - **解除 70% 限制**：受伤不降低战斗力（`SAMURAI_NO_REDUCTION_DAMAGE`）、击杀敌方单位回复 `25` 生命值（`MODIFIER_UNIT_ADJUST_POST_COMBAT_HEAL`）、无视控制区（“摘了假发连熟人都认不出”）；
  - **秃然超载（`ABILITY_TSOD_SOLDRIN_DELIN_OVERLOAD`）**：Lua 监听 `UnitDamageChanged` / 战斗事件，当生命值低于 `40%`（`GetDamage() >= 60`）时额外提供 **`+7` 近战战斗力**（完全沿用 `TsoDSE_Ranger.lua` 已验证的 `UnitDamageChanged` 模式！）。
- **主动特技：「冬日冷风 / 秃然震慑」（消耗 1 英雄充能）**：
  - 对周围 1 格内所有敌方军事单位造成 **`30` 点伤害**（若致死则 `UnitManager.Kill`）、清空其剩余移动力（`ChangeMovesRemaining(-pEnemy:GetMovesRemaining())`），并附加 1 回合 `-5` 战斗力的 `ABILITY_TSOD_SOLDRIN_DAZED`（下回合目标回合结束或我方下回合开始清除）；若 1 格内无敌军则拒绝释放、不扣充能。

---

## 4. 切换规则、状态持久化与 AI 兜底（`Compat/TsoDSE_Compat_Heroes.lua`）

### 4.1 切换规则
- 点击「切换伪装」按 `1（金发的索尔德林）→ 2（索尔德琳女士）→ 3（武僧德林大师）→ 1` 顺序轮切；
- **冷却**：每回合限切换 1 次（记录 `pUnit:SetProperty("TSOD_SOLDRIN_SWITCH_TURN", iTurn)`），不消耗英雄充能、不消耗移动力（防止误点后无法行动）；
- **世界浮字彩蛋**（切换成功时经 `Game.AddWorldViewText` 在单位脚下飘字）：
  - 切入形态 1：`“假发戴稳了。”` / `"Wig secured."`
  - 切入形态 2：`“战裙和长筒皮靴都是战术套装。”` / `"Skirt and tall boots are tactical gear."`
  - 切入形态 3：`“冬天的风，真凉啊……”` / `"Winter wind sure is chilly..."`

### 4.2 持久化键（存档幂等）
| 拥有者 | Property 键 | 含义 |
|---|---|---|
| Unit | `TSOD_SOLDRIN_FORM` | `1` / `2` / `3`（默认 `1`，出生与读档时强制对齐互斥能力计数 `0/1`） |
| Unit | `TSOD_SOLDRIN_SWITCH_TURN` | 上次切换形态的回合号（每回合限 1 次） |
| Unit | `TSOD_SOLDRIN_DAZED_UNTIL` | 敌方单位受「秃然震慑」减力的到期回合 |
| City | `TSOD_SOLDRINA_GOSSIP_<playerID>` | 该城是否已被该玩家的索尔德琳套话过（防同城连刷） |

### 4.3 AI 兜底策略
- `PlayerTurnActivated` 扫描 AI 拥有的索尔德林：
  - 若处于战争且 2 格内有敌军：视血量/距离自动切形态 3（近战贴脸）或形态 1（远程支援），并在 1 格内有 ≥2 名敌军且有充能时自动放「秃然震慑」；
  - 若处于和平且靠近未套话的城邦/外城且有充能：切形态 2 自动放「酒馆套话」。

---

## 5. 验收矩阵与完成定义（DoD）

### 静态与桩测试
1. `validate_mod.py`、`loc_audit.py`、`modifier_lint.py`、`lua_lint.py` 全绿；
2. `db_load_test.py` 测两套配置：
   - **未开英雄模式**（跳过 `TsoDSE_HeroesMode`）：0 报错、0 残留英雄数据；
   - **开启英雄模式**（加载 `Babylon_Heroes_MODE.xml` + `TsoDSE_Compat_Heroes.sql`）：0 SQL 报错、0 新增外键报错；
3. 新增 `tests/soldrin_hero_tests.lua`（LuaJIT 桩测试），覆盖：三形态互斥切换与单回合冷却、读档形态能力重建、三项主动技能合法性校验与充能扣减、同城防连刷套话、秃头 <40% 血超载与 1 回合震慑过期清理、AI 兜底。

### 盒子实机验证（开启「英雄与传奇」模式）
- **H01 未开模式零侵入**：关闭英雄模式开局，数据库与日志零报错，单位面板无多余按钮；
- **H02 英雄池与召唤**：开启英雄模式，索尔德林出现在英雄列表，纪念碑完成 `PROJECT_CREATE_HERO_TSOD_SILVER_SOLDRIN` 后正常召唤（寿命 30、充能 6、初始为形态 1「金发的索尔德林」）；
- **H03 三形态切换与读档**：点击「切换伪装」在 1→2→3→1 之间切换，面板能力名、移动力、隐身、近/远程战力预览实时正确变化，同回合二次点击受限；存档读档后形态与冷却保持一致，英雄寿命与充能不丢失；
- **H04 三项形态特技**：
  - 形态 1「风之祝福」恢复相邻远程/攻城单位移动力与血量并扣 1 充能；
  - 形态 2「酒馆套话」对城邦 +1 使者、对主要文明送尤里卡/鼓舞+金币+外交支持，同城不可连刷；
  - 形态 3「秃然震慑」对 1 格敌军扣 30 血+清移速+挂 1 回合 -5 战力（下回合正确清除），且血量 <40% 时战斗预览显示 +7 秃然超载；
- **H05 英雄消逝与双遗物**：寿命耗尽或战死后，纪念碑正确掉落《精制金发假发》与《高文·塞西尔绝笔》两件英雄遗物，后续时代可用信仰正常召回。

---

## 6. 三形态各用一个自带模型：可行性调研（只调研，实现未改）

**需求（Dylan）**：三形态视觉上随形态切换，各用一个游戏自带模型；首选英雄模式自带英雄模型，没有合适的就用武僧、斥候、弓箭手。

### 6.1 现状为什么换不了
- `Units.artdef` 的美术按单位类型绑定；官方 Babylon `UNIT_HERO_*` 条目里可变的只有 Culture（按文明）和 Era（按时代），没有按 Property、能力或充能切换的条件。**artdef 条件 / UnitMember 按 Property 切换这条路不存在。**
- 盒子上列过 Gameplay 单位对象的全部方法：没有 `SetType` / `ChangeType` / 升级换型，也没有 `SetName`；`UnitManager` 只有 `InitUnit`、`Kill`、`PlaceUnit` 等。同一个单位对象不会换型。
- 所以**只有「换一个别的单位类型的单位」这一条路**（方案 A）；其余办法只能让模型不变、别处示意（方案 B）。

### 6.2 方案 A：三个单位类型互换（盒子已实测的部分）
在英雄模式小局里实测（`UnitManager.InitUnit` 新单位 → 复制 → `UnitManager.Kill` 旧单位）：
- 新单位一出生就是英雄（`IsHero` 真、`GetHeroClassType` 正确），自带 `LIFESPAN`=30 和充能 6；`SetProperty("LIFESPAN", n)`、`SetActionCharges`、`SetDamage` 都存在，可以把旧单位的寿命、充能、伤害、全部 Property（形态、切换回合）抄过去。验证：旧单位寿命 20 / 充能 4 / 伤害 30 能读出，新单位默认值能被覆盖。
- 脚本 `UnitManager.Kill` 已认领的英雄会**立即掉出该类别的 Epic 遗物**并弹「产生了巨作」窗口（第三十六轮实测更正）；换型出来的未认领单位到期不掉遗物。所以按此做法换型会提前掉遗物、到期又没有，见 test-log 第三十六轮。
- 单位 ID 会变：界面选中状态丢失（需要换完后让界面重新选中新单位，界面脚本要做）；我们存在单位上的 Property 要抄；`ExposedMembers` 里没有按单位 ID 缓存的数据，不受影响。
- 必须补的：新单位的剩余移动力、攻击次数要设成旧单位的值（否则换形态等于回满），位置、方向、血量照抄；`CanEarnExperience=0`，没有经验和晋升要带。
- **未实测、也是最大的风险**：官方英雄的寿命倒计时、召唤认领（`HeroClasses` 一类一个单位类型）、召回、遗物都挂在英雄类别上。形态 2、3 的单位类型必须也各有自己的英雄类别，否则不是英雄（不倒计时、不掉遗物、不能召回）。这样就有三个英雄类别、三个召唤项目（后两个要做成永远不可建）、三套遗物，英雄列表界面会出现三个条目，神庙/神谕召回折扣也要各配一份。
- 工作量估计：SQL 约 +150 行（三个类别、单位、进阶、遗物、折扣的重复）；Lua 换型函数约 +80 行并重写切换 / 技能 / AI 对「当前单位」的查找；界面选中同步约 +30 行；桩测试要补换型保留项；实机要重跑 H02–H05，并专门验：换型后寿命继续倒计时、耗尽时掉哪一类遗物、召回只认一个类别、存读档后三个类型的状态。估计 1–2 天，有中等风险（英雄界面三个条目是否可接受要 Dylan 看一眼）。

### 6.3 方案 B：模型不换，别处示意（零风险，不满足本次要求）
形态已经由能力名、面板数值、世界浮字区分；可再加单位旗帜（UnitFlag）上的小图标按形态切换（界面脚本读 Property，不涉及美术）。模型始终是形态 1 的。

### 6.4 可选模型（官方 Babylon 内置，尚未在游戏里逐个看过外观）
- 英雄模型：`XP3_Hero_Hunahpu`、`XP3_Hero_Anansi`、`XP3_Hero_Arthur`、`XP3_Hero_Beowulf`、`XP3_Hero_Hercules`、`XP3_Hero_Himiko`、`XP3_Hero_Hippolyta`、`XP3_Hero_Maui`、`XP3_Hero_Mulan`、`XP3_Hero_SunWukong`、`XP3_Hero_Sinbad`、`XP3_Hero_Oya`。按定位初选：形态 1 弓手 → Hunahpu 或 Anansi（都是远程英雄）；形态 2 女装 → Mulan 或 Himiko；形态 3 武僧 → SunWukong 或 Maui。需要 Windows/Dylan 在游戏里看实物后定。
- 没有合适英雄模型时的备选：官方弓箭手 / 斥候 / 武僧（游侠已在用弓手模型）。
- 引用方式：我们的 ArtDef 单位条目引用官方成员名（如 `XP3_Hero_Mulan`），这些成员只在英雄模式的巴比伦 artdef 里存在。三个英雄单位的 ArtDef 条目必须放进**单独的 ArtDef 文件和只在 `TsoDSE_HeroesMode` 下加载的 `UpdateArt`**，否则不开英雄模式时引用落空。现在白银的 `Units.artdef` 是单文件、无条件加载，不能直接往里加。

### 6.5 推荐
1. **（已验证，结论见 test-log 第三十六轮：遗物时机错、英雄列表三条目、项目锁不牢，方案 A 现状不通过）** 原推荐方案 A，先做半天验证再全面实现：在盒子上建三个最小英雄类别和单位，验证三件事：新建的英雄单位在没有自己的召唤项目时仍倒计时寿命；换型后到期掉的遗物归属；英雄列表界面三个条目的观感。三项都过才继续；任一项过不了，退到方案 B 并向 Dylan 报告。
2. 模型先用官方英雄成员（形态 1 Hunahpu/Anansi、形态 2 Mulan、形态 3 SunWukong 为初选），Windows 在游戏里确认外观；确认不了就用弓箭手 / 斥候 / 武僧。
3. Windows（#46）要做：新建只在英雄模式加载的 ArtDef 文件和对应 `UpdateArt`（不进现有 `Units.artdef`）；三个单位类型的条目；图标按三形态分别给（或继续借）。盒子侧不动美术。
4. 本次没有改任何实现。
