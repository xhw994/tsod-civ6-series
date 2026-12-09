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
| 英雄单位 | `UNIT_TSOD_SILVER_HERO_SOLDRIN` | 形态 1，唯一真英雄（认领、寿命、遗物）；形态 2/3 是普通单位类型 `UNIT_TSOD_SILVER_SOLDRINA` / `UNIT_TSOD_SILVER_DELIN`（§6） |
| 英雄类别 | `HEROCLASS_TSOD_SILVER_SOLDRIN` | 接入官方发现/召唤/召回/遗物界面；只有白银帝国与塞西尔帝国能召唤（§7） |
| 召唤项目 | `PROJECT_CREATE_HERO_TSOD_SILVER_SOLDRIN` | `RequiredBuilding='BUILDING_MONUMENT'`（塞西尔的魔能方尖碑替代纪念碑，同样算）, `PrereqResource='RESOURCE_TSOD_SILVER_SOLDRIN_PATRON'`, `Cost=20`, `COST_PROGRESSION_PREVIOUS_GROUP_COPIES=120`, `UnlocksFromEffect=1`, `MaxPlayerInstances=1` |
| 英雄象征物 | `GREATWORK_HERO_SYMBOL_TSOD_SILVER_SOLDRIN` | 《精制金发假发》/ Fine Golden Wig（`GREATWORKOBJECT_HERO`, `Tourism=6`, `+2` 文化 `+2` 信仰） |
| 英雄史诗 | `GREATWORK_HERO_EPIC_TSOD_SILVER_SOLDRIN` | 《高文·塞西尔绝笔》/ Gawain Cecil's Final Note（`GREATWORKOBJECT_HERO`, `Tourism=6`, `+2` 文化 `+2` 信仰） |
| 单位标签 | `CLASS_HERO_TSOD_SILVER_SOLDRIN` | 挂在 `UNIT_TSOD_SILVER_HERO_SOLDRIN` |
| 形态能力（互斥） | `ABILITY_TSOD_SOLDRIN_FORM_SOLDRIN` / `_SOLDRINA` / `_DELIN` | `Inactive=1`，由 Lua `ChangeAbilityCount` 保证三者任意时刻恰好 1 个生效 |
| 辅助能力 | `ABILITY_TSOD_SOLDRIN_WIND_AURA` / `ABILITY_TSOD_SOLDRIN_DELIN_OVERLOAD` / `ABILITY_TSOD_SOLDRIN_DAZED` | 光环、秃头 <40% 血爆发、受震慑敌军 1 回合减力 |
| 召唤资格资源 | `RESOURCE_TSOD_SILVER_SOLDRIN_PATRON`「霜叶之契」/ Frostleaf Pact | 隐藏资源（artifact 类），地图不刷；脚本发给白银、塞西尔，认领后全部收回（§7） |
| 同步命令名 | `TSOD_SILVER_SOLDRIN_SWITCH_TO_1..3` / `TSOD_SILVER_SOLDRIN_CAST_SKILL` | 走 `UnitCommandTypes.EXECUTE_SCRIPT` |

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
- 单位面板两枚「换成：<形态>」按钮，分别直达另外两种形态（下一形态、再下一形态），不消耗英雄充能。
- **何时可切、可施放（#52）**：切换形态和三个特技都要求剩余移动力 > 0，做完移动力清零（新身体也是 0）；切换另要求本回合没攻击过、没施放过特技。按钮变灰写明原因，脚本同样拒绝。寿命最后一回合脚本自己的换回不受限，保留剩余移动力。
- **寿命最后一回合**（英雄 `LIFESPAN` ≤ 1）：脚本在回合开始和回合结束时自动换回形态 1、回到身体所在格，飘字「时间快到了，先把假发戴回去体面退场吧！」；这一回合只允许形态 1。
- **世界浮字彩蛋**（切换成功时经 `Game.AddWorldViewText` 在单位脚下飘字）：
  - 切入形态 1：`“假发戴稳了。”` / `"Wig secured."`
  - 切入形态 2：`“战裙和长筒皮靴都是战术套装。”` / `"Skirt and tall boots are tactical gear."`
  - 切入形态 3：`“冬天的风，真凉啊……”` / `"Winter wind sure is chilly..."`

### 4.2 持久化键（存档幂等）
| 拥有者 | Property 键 | 含义 |
|---|---|---|
| Player | `TSOD_SOLDRIN_HERO` / `BODY` | 英雄单位 ID / 当前身体单位 ID（形态 1 时相同） |
| Player | `TSOD_SOLDRIN_FORM` | `1` / `2` / `3` |
| Player | `TSOD_SOLDRIN_CHARGES` | 剩余充能（权威值；三个身体的角标与它同步） |
| Player | `TSOD_SOLDRIN_DAMAGE` / `MOVES` | 切换时抄给新身体的伤害、剩余移动力 |
| Player | `TSOD_SOLDRIN_LIFESPAN` | 英雄剩余寿命（每回合开始从英雄镜像，界面提示用） |
| Player | `TSOD_SOLDRIN_BX` / `BY` | 身体最后所在格（移动、回合开始、建身体时更新；阵亡时英雄移到这里再死） |
| Player | `TSOD_SOLDRIN_CAST_TURN` | 本回合是否已施放特技 |
| Player | `TSOD_SOLDRIN_SPOT_X` / `Y` | 上一次切换发生的格子（界面点到时出俏皮话） |
| Player | `TSOD_SOLDRIN_SELECT` | 让界面选中的新身体 ID |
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

## 6. 三形态各用一个单位类型（已实现并实测）

**需求（Dylan）**：三形态视觉上随形态切换，各用一个游戏自带模型；初始只有形态 1（可召唤认领）；遗物只在英雄自然死亡（寿命到期）或被敌方击杀时掉落，切换不能掉遗物；英雄列表只显示 1 个条目；形态 2/3 的召唤项目不可被造。

### 6.1 为什么必须换单位类型
- `Units.artdef` 的美术按单位类型绑定，可变维度只有 Culture 和 Era，没有按 Property、能力切换的条件；Gameplay 没有换单位类型的接口。同一个单位换不了模型，只能「脚本杀掉旧单位、在原格建新类型的单位」。
- 官方英雄的寿命、认领、召回、遗物都挂在英雄类别上；脚本 `UnitManager.Kill` 已认领的英雄会**立即掉遗物**（test-log 第三十六轮实测）。非英雄单位类型不是英雄（无寿命、无充能）。

### 6.2 方案（盒子实测，见 test-log 第三十七、三十八轮）
- **只有形态 1 是真英雄**：`UNIT_TSOD_SILVER_HERO_SOLDRIN`（一个英雄类别、一个召唤项目、遗物、寿命、认领）。形态 2、3 是**普通单位类型** `UNIT_TSOD_SILVER_SOLDRINA`、`UNIT_TSOD_SILVER_DELIN`：无英雄类别、无项目、`CanTrain=0`、不能买，英雄列表只有 1 个条目。三个类型在 `Units_MODE` 里都有 6 次充能，所以身体的面板和旗帜都显示剩余次数。
- **英雄本体不死、藏在身体下面（#53）**：切到形态 2/3 时，英雄先让到相邻格，新普通单位建在原格，英雄再叠回同一格（脚本的 `PlaceUnit` / `InitUnit` 能让两个陆军单位同格；同格里先到的单位挨打，所以身体先到）。之后身体走到哪，脚本把英雄带到哪（`UnitMoved`、回合开始、回合结束、读档、英雄自己被挪动时），所以它不占任何城市或格子。挂 `ABILITY_TSOD_SOLDRIN_PARKED`（移动 -10、视野 -10、隐身、不施加控制区），无形态能力和光环，技能打不到它。界面：旗帜由 `UI/UnitFlagManager_TsoDSE.lua` 隐藏；模型用 `SimUnitSystem.SetVisMemberPitchRoll` 翻到地面以下（每帧补，移动会复位），切回形态 1 时翻回；选中它时改选身体。上一次切换的格子记为 `SPOT`，身体不在那格时点它飘一句俏皮话（`LOC_TSOD_SOLDRIN_SPOT_1..3`）。切换从不杀英雄，所以不会掉遗物。
- **数值抄写**：见 §4.2 的 Player 记录。切换时把伤害、充能写到新身体，移动力写 0；寿命由停放的英雄自己倒计时。攻击次数、经验没有设置接口，不抄（经验恒为 0）；攻击过就不能切换，所以换身体不会多出一次攻击。
- **遗物和考古遗址只在英雄真死时出现，且在战场上**：普通身体在战斗中（或被解散）移出地图 → 脚本把英雄移到身体最后所在格（被敌军占了就移到相邻陆地格）再杀掉它；英雄寿命最后一回合自动回到形态 1 站在战场上，到期由官方机制结束。英雄被击杀或到期 → 脚本杀掉普通身体并清记录。切换期间的脚本杀（`bBusy`）被忽略。
- **界面**：两枚定向切换按钮和特技按钮的提示里带「剩余寿命：X 回合」；不能切时按钮变灰并写原因（已攻击、已施放特技、寿命最后一回合）。切换后新身体由界面每帧检查记录里的 `SELECT` 自动选中。
- **普通身体的时代数值**：英雄本体按 `HeroClassProgressions` 成长；普通身体用 8 个 `ABILITY_TSOD_SOLDRIN_ERA_n`（按游戏时代由脚本授予，累计，每步近战/远程各一个修正）补同样的数值，与英雄的 28/38/48/60/72/84/90/94（近战）和 40/50/62/74/88/102/108/112（远程）一致。
- **试过、不用的路**：`UnitUpgrades` 升级换型（第三十八轮实测：升级能执行，但新单位不是英雄、无寿命无充能，升级当下就掉 Epic 遗物）；把英雄停到无主冰原、山脉或地图外（`PlaceUnit` 不接受，单位原地不动）；停在己方城市（挡住金币购兵）；把本体单独留在变身格（成为挡路的隐形单位，敌军走进去还会打到它）；用模型伤害值藏模型（单成员单位藏掉后回不来）。

### 6.3 已知限制
- 身体还没有登船能力时到不了水上，本体随身体，不受影响；多成员合并（军团、军队）对本体和身体的组合没测。
- 敌方视角：紧邻时 `IsUnitVisible` 对本体为 false（盒子实测）；联机多客户端没测。
- 英雄阵亡后会出现一处考古遗址，但遗址不一定在阵亡格（第三十八轮两次观察：离阵亡格 2 格、6 格）；遗址里是否就是《精制金发假发》要等考古学家挖开才知道，还没测。
- 三个单位类型的模型、图标、肖像仍是占位，属 #46。

### 6.4 可选模型（官方 Babylon 内置，尚未在游戏里逐个看过外观）
- 英雄模型：`XP3_Hero_Hunahpu`、`XP3_Hero_Anansi`、`XP3_Hero_Arthur`、`XP3_Hero_Beowulf`、`XP3_Hero_Hercules`、`XP3_Hero_Himiko`、`XP3_Hero_Hippolyta`、`XP3_Hero_Maui`、`XP3_Hero_Mulan`、`XP3_Hero_SunWukong`、`XP3_Hero_Sinbad`、`XP3_Hero_Oya`。按定位初选：形态 1 → Hunahpu 或 Anansi；形态 2 → Mulan 或 Himiko；形态 3 → SunWukong 或 Maui。备选：官方弓箭手、斥候、武僧。
- 三个单位的 ArtDef 条目必须放进**单独的 ArtDef 文件和只在 `TsoDSE_HeroesMode` 下加载的 `UpdateArt`**（`XP3_Hero_*` 成员在巴比伦包的 `Units.artdef` 里，由 `BabylonArt` 在条件 `Babylon` 下加载，即只要有巴比伦包、任何规则集都在；但这三个单位类型只在英雄模式存在，条目跟着它们走）。

## 7. 召唤资格：白银帝国与塞西尔帝国专属（#47，已实现并实测）

- **判定**：`Soldrin.IsPatronCiv` 比对 `PlayerConfigurations[i]:GetCivilizationTypeName()` 是否为 `CIVILIZATION_TSOD_SILVER_EMPIRE` 或 `CIVILIZATION_TSOD_CECIL_EMPIRE`。只比字符串，不建跨 mod 外键，不依赖塞西尔 mod。
- **门禁**：召唤项目 `PrereqResource='RESOURCE_TSOD_SILVER_SOLDRIN_PATRON'`。资源是 `RESOURCECLASS_ARTIFACT`、`Frequency=0` 的隐藏资源（战略类会进交易列表，见 #58），库存大于 0 才能开工（第四十一轮实测：两家对调库存，能否开工跟着对调）。资源没有 `Resource_Consumption` 行，顶栏和报告页都不显示它。
- **发放**（`Soldrin.GrantPatron`，幂等补到 1，并 `SetHeroDiscovered(iPlayer, iClass, true)`）：`Events.LoadScreenClose`（新局第一回合在脚本加载前就开始了）、`Events.CityAddedToMap`、每个 `GameEvents.PlayerTurnStarted`。任何玩家认领后 Game 属性 `TSOD_SOLDRIN_CLAIMED` 记下认领者，不再发放。
- **收回**（`Soldrin.RevokePatrons`）：第一次登记到新英雄（召唤完成）时，所有白银、塞西尔玩家的库存清零，另一家的项目随之关闭。下时代的信仰召回只在原召唤城可买，由官方规则锁定。
- **备选（未启用）**：若 `PrereqResource` 拦不住，改用只发给白银、塞西尔纪念碑城的内部建筑作 `RequiredBuilding`。实测主路线可用，备选没做。

