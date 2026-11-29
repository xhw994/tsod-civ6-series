# WP9-AI-001 执行回执（Gameplay AI 动作）

- 日期：2026-11-09
- 执行代理与实际模型：OMP 执行代理，实际运行模型 `google-antigravity/gemini-4-argon`（单会话直接完成，未派子代理）。
- 基线与工作目录：`main@d82ad94c069eb19ae8a31141ccc58bacece1a319`，`C:/Users/xegna/Documents/Workspace/TSODSilverEmpire`。Git index 未改动（staged 0），未启动游戏、未联网搜索、未触碰白名单外文件或部署目录。

---

## 1. 逐文件清单与 SHA-256

| 状态 | 仓库相对路径 | SHA-256 | 说明 |
|---|---|---|---|
| 修改 | `src/Scripts/TsoDSE_Commands.lua` | `23EDA676DE8854C023772A4F70AA1F9EB6657DA203A17A7DCE60C86438F2A832` | 新增 AI 主动坠毁确定性评估 `Commands.EvaluateCrash`、执行入口 `Commands.AutoCrash`、双回合钩子接入与同回合 `KEY_TXN` 保护 |
| 新增 | `tests/wp9_ai_tests.lua` | `52741FD0B1D047371D9D14957CA57DC9D5661AE8CE9B63A6BB22BD4106074006` | WP9 Gameplay AI 单元测试与 WP4/WP6/WP7/WP8 跨模块联动桩（68 项断言） |
| 新增 | `docs/dispatch/WP9-AI-001/evidence/verification-summary.txt` | `5AF37833F84CF5F76866907571749981685177495BCE7A475B29BEB61D2B6640` | LuaJIT 字节码检查、五套桩输出、`lua_lint.py` 结果与日志特征行汇总 |
| 审计未改 | `src/Scripts/TsoDSE_Watchtower.lua` | `F211782BC0E3EE7F69422C27C18FA043886EE1F39BB1C81823D713A2FAF01C63` | 审计确认与定稿一致，无须修改，保持基线原样 |

---

## 2. 既有 AI 建塔审计结论（`src/Scripts/TsoDSE_Watchtower.lua`）

对照 `docs/master-plan.md` §5、§6.3、§8.2，`docs/impl-plan.md` §5 WP4/WP9、§6 T06/T07/T15 及 `docs/ids.md` §8 逐项核查 `Watchtower.AutoBuild`（596–637 行）：

1. **控制对象边界**：`pPlayer == nil or pPlayer:IsHuman() or not IsSilverPlayer(iPlayer)` 仅作用于非人类控制的白银主要文明（`Player:IsHuman` 为 Gameplay/UI 双环境官方接口，见 `DLC/AlexanderScenario/Scripts/AlexanderScenario.lua:49`、`AustraliaScenario.lua:1198`），不触碰人类玩家或其他文明。
2. **合法性与原地条件**：先快照陆上侦察系单位 ID，再逐个调用与人类命令完全一致的 `CheckBuild(iPlayer, iUnit, nil)`（校验存活单位、剩余私有次数 `>= 1`、剩余移动力 `> 0`、非本国领土 `OWN_LAND`、无城市/区域/既有改良冲突、引擎 `ImprovementBuilder.CanHaveImprovement` 合法、外国领土未交战且具备同盟/开放边界或城邦资格）。
3. **观察价值过滤**：`WatchesForeignMajor(iPlayer, PlotOf(pUnit))` 检查六邻格至少一格归属存活的外国主要文明（与 `TsoDSE_Accounting.lua:181` 外交支持 `B` 项口径完全同构），避免在荒野、蛮族或纯城邦周边白费唯一一次建塔机会；同国第二座塔仍提供保护地球后的 +6 文化 / +6 旅游与边境视野，符合定稿 §6.3。
4. **双事件与存读档幂等**：`OnPlayerTurn` 订阅 `GameEvents.PlayerTurnStarted` 与 `Events.PlayerTurnActivated`。首次建塔后立即扣减 `TSOD_SILVER_TOWER_CHARGES` 至 `0`、`UnitManager.FinishMoves` 归零行动力并在格上落地改良；同回合第二次钩子或存读档重入时由次数、移动力、格上重复塔三重短路，不发飘字、不二次扣费；侦察兵升级散兵后保持 `0` 次数不补发。

**结论**：未发现与定稿不符的缺陷，按工作单“只在发现与定稿不符且能有证据复现时修”保留 `src/Scripts/TsoDSE_Watchtower.lua` 不改，并在 `tests/wp9_ai_tests.lua` 的 `TestWatchtowerAutoBuildAudit` 中固化回归验证。

---

## 3. AI 主动坠毁策略与决策场景（`src/Scripts/TsoDSE_Commands.lua`）

### 3.1 架构与安全不变量

- **回合入口**：沿用 `TsoDSE_Commands.lua` 已订阅的 `GameEvents.PlayerTurnStarted` 与 `Events.PlayerTurnActivated` -> `OnPlayerTurn(iPlayer)` -> `Commands.AutoCrash(iPlayer)`。不从 UI 模拟按钮点击，不读 `UI`、`Game.GetLocalPlayer()` 或 `math.random`，多人同步确定一致（T15）。
- **状态机与范围完全复用**：
  - `ConfirmAiAliveTemple` 通过 `pcall` 读取 `ExposedMembers.TsoDSE_StarTemple`（`GetState(iPlayer) == 'ALIVE'` 且 `IsAliveTemple(iPlayer, iUnit) == true`）；若跨脚本 `ExposedMembers` 不可达，回退校验 WP6 持久属性 `TSOD_SILVER_TEMPLE_STATE == 2` 且 `TSOD_SILVER_TEMPLE_UNIT_ID == iUnit`。两者均无法确认时按 `UNCERTAIN_STATE` 跳过。
  - `EvaluateCrash` 直接调用 `Commands.Crash` 使用的同一个 `CollectVictims(iX, iY, iPlayer, iUnit)`（严格 `CRASH_RANGE = 1`，排除地图外坐标与圣殿自身），评估集合与实际清除集合 100% 同一；批准后直接调用 `Commands.Crash(iPlayer, iUnit)`，**绝不扩大半径、绝不豁免或改变任何单位伤亡**。
  - **同回合双钩子锁保护**：新增会话表 `tCrashTurn[iPlayer]` 记录本会话坠毁发生回合，确保 `PlayerTurnStarted` 触发坠毁后、同回合紧随其后的 `PlayerTurnActivated` 不会在异步 `UnitRemovedFromMap` 派发完前提前清掉 `TSOD_SILVER_CRASH_TXN`，下一回合开始再按原契约清除。

### 3.2 四类单位归属确定性分类（`ClassifyOwner`）

对 `CollectVictims` 中每个单位的拥有者 `iOwner`：
1. **己方（`OWN`）**：`iOwner == iPlayer`，按初始化预计算的 `tMilitaryTypes` 拆分为己方军事单位（计数量与基础战斗力 `max(Combat, RangedCombat, Bombard)`）与己方非军事单位（平民、伟人、支援、宗教、间谍、商队）。
2. **交战方（`ENEMY`）**：`IsAtWarWith` 双向核实为真（且非同队矛盾态）。进一步通过 `Player:IsBarbarian()`（缺失时回退读 `PlayerConfigurations:GetCivilizationTypeName() == 'CIVILIZATION_BARBARIAN'`）区分**蛮族**与**正规交战国/交战城邦**，正规交战方再拆分军事与非军事。
3. **友方（`FRIENDLY`）**：非交战且满足任一：① 同队（`GetTeam` 非负相等）；② 主要文明双向核实 `HasAllied` 或 `HasDeclaredFriendship` 为真；③ 和平城邦的宗主国（`GetInfluence():GetSuzerain()`）是白银自身、白银同队或白银的盟友/宣友国。
4. **中立（`NEUTRAL`）**：非交战、非友方且全部外交查询确定返回布尔/数值的和平主要文明或无宗主/中立宗主城邦。
5. **不确定（`UNCERTAIN`）**：任一玩家/单位/单位类型行为空、拥有者已战败（`not IsAlive()`）、圣殿战损不可读（`GetDamage`/`GetMaxDamage` 缺失或 `maxDamage <= 0`）、外交/宗主接口缺失或 `pcall` 抛错、同队却交战等矛盾态——立即中止评估并返回 `UNCERTAIN_*` 跳过。

### 3.3 保守阈值与决策场景矩阵

群星圣殿整局仅一艘（基础 500 锤，存续期先祖林地城市 +15% 信仰，正常战死同样开放静谧花园但无范围清除与古精灵战吼）。AI 仅在**零友伤、零中立波及、零己方非军事损失**且**战术净收益显著**时才主动坠毁：

| 常量 | 取值 | 规则含义 |
|---|---:|---|
| `AI_MAX_FRIENDLY_UNITS` | `0` | 范围内存在任意友方/盟友/宣友/友方宗主城邦单位一律跳过（`FRIENDLY_IN_RANGE`） |
| `AI_MAX_NEUTRAL_UNITS` | `0` | 范围内存在任意和平中立国或中立城邦单位一律跳过（`NEUTRAL_IN_RANGE`，规避未知外交后果与无谓波及） |
| `AI_MAX_OWN_NON_MILITARY` | `0` | 范围内存在任意己方平民/伟人/建造者/开拓者/支援/商队一律跳过（`OWN_NON_MILITARY_IN_RANGE`） |
| `AI_MAX_OWN_MILITARY` | `1` | 范围内己方军事单位最多容忍 `1` 个；`>= 2` 一律跳过（`OWN_LOSS_TOO_HIGH`） |
| `AI_MIN_ENEMY_LEAD` | `2` | 要求 `enemyMilitary >= ownMilitary + 2`，保证击杀正规敌军数严格大于包含圣殿在内的白银总损失单位数（拒绝 2 换 2） |
| `AI_CRITICAL_DAMAGE_PCT` / `_MIN_ENEMIES` / `_MIN_NET_STRENGTH` | `65` / `2` / `70` | **危急自卫（`CRITICAL_DEFENSE`）**：圣殿战损 `>= 65%`（HP `<= 35%`，下回合极易被围杀白死），需 `>= 2` 个非蛮族敌方军事单位且净基础力差 `enemyStrength - ownStrength >= 70` |
| `AI_HEALTHY_MIN_ENEMIES` / `_MIN_NET_STRENGTH` | `3` / `120` | **重围歼敌（`SWARM_OVERWHELM`）**：圣殿战损 `< 65%`，需至少 `3` 个非蛮族敌方军事单位贴身围堵且净基础力差 `>= 120`（排除 3 侦察兵/勇士等低价值目标） |

| 决策场景 | 圣殿战损 | 距离 ≤ 1 单位构成 | 判定结果与原因码 |
|---|---:|---|---|
| 人类白银玩家圣殿重伤被 4 坦克包围 | 90% | 敌 4 坦克 | 跳过 `HUMAN_PLAYER`（从不代管人类） |
| 满血圣殿旁仅 2 敌方骑士（力 100） | 0% | 敌 2 骑士 | 跳过 `INSUFFICIENT_ENEMY_VALUE`（满血优先远程输出） |
| 满血圣殿旁 3 敌方远古勇士（力 60） | 0% | 敌 3 勇士 | 跳过 `INSUFFICIENT_ENEMY_VALUE`（净战力 60 < 120） |
| 满血圣殿被 3 敌方骑士贴脸围堵（力 150） | 0% | 敌 3 骑士 | **批准坠毁 `SWARM_OVERWHELM`** |
| 战损 64% 圣殿旁 2 敌方骑士 | 64% | 敌 2 骑士 | 跳过 `INSUFFICIENT_ENEMY_VALUE`（未达 65% 危急线） |
| 战损 65%+ 圣殿旁 2 敌方剑客/骑士（力 70/100） | 65%–90% | 敌 2 剑客/骑士 | **批准坠毁 `CRITICAL_DEFENSE`**（避免下回合白死无战吼） |
| 重伤圣殿被 4 蛮族精锐或 4 敌方建造者包围 | 85% | 4 蛮族骑士 / 4 敌建造者 | 跳过 `INSUFFICIENT_ENEMY_VALUE`（蛮族与非军事不计入触发收益） |
| 敌 3 坦克包围但同格叠有己方大将军或邻格有盟友/中立侦察兵 | 80% | 敌 3 坦克 + 1 大将军/盟友/中立 | 跳过 `OWN_NON_MILITARY_IN_RANGE` / `FRIENDLY_IN_RANGE` / `NEUTRAL_IN_RANGE` |
| 重伤圣殿旁 3 敌骑士 + 1 己方残余勇士 + 1 蛮族 | 75% | 敌 3 骑士 + 己 1 勇士 + 1 蛮族 | **批准坠毁 `CRITICAL_DEFENSE`**（3 敌军 > 圣殿+1 己军，净力 130 ≥ 70；执行时范围内 5 单位与圣殿全部按原规则销毁） |
| 和平主要文明缺失 `HasDeclaredFriendship` 或城邦缺失 `GetInfluence` | 任意 | 含对应单位 | 跳过 `UNCERTAIN_DIPLOMACY` |

### 3.4 待实机校准项

1. **危急血线 `AI_CRITICAL_DAMAGE_PCT = 65`**：当前按剩余 35% HP 设定；若实机 Autoplay 观察到 AI 圣殿常在 40%–50% HP 被高难度多单位集火一回合秒杀而未触发坠毁，可下调至 `55`–`60`。
2. **净基础战力阈值 `70` / `120` 与时代缩放**：当前读 `GameInfo.Units` 静态基础战斗力（中世纪双剑客 `35×2=70`、三骑士 `50×3=150` 恰好跨线，工业/现代自然更高）。若实机后期弹道学/高级弹道学阶段希望提高换子门槛，可按圣殿当前时代或科技档把 `120` 调至 `150`–`180`。
3. **AI 原生走位时机**：`OnPlayerTurn` 在 AI 回合初结算（优势是战吼 `+5` 立即覆盖同回合全体白银军队进攻）；原生远程 AI（`UNITTYPE_RANGED`）本就会保持距离，只有敌军突进贴脸时在下一回合初触发，符合保守自卫/反包围定位。

---

## 4. 离线自测结果

证据存档：`docs/dispatch/WP9-AI-001/evidence/verification-summary.txt`。

- **LuaJIT 静态字节码检查**（`LuaJIT 2.1.1720049189`）：`luajit -bl src/Scripts/TsoDSE_Commands.lua` 与 `src/Scripts/TsoDSE_Watchtower.lua` 均退出码 `0`。
- **既有桩回归（4 套）**：
  - `luajit tests/run_tests.lua`：`80 passed, 0 failed`
  - `luajit tests/wp6_wp8_tests.lua`：`74 passed, 0 failed`
  - `luajit tests/wp7_wp4_tests.lua`：`104 passed, 0 failed`
  - `luajit tests/wp7_ui_tests.lua`：`28 passed, 0 failed`
- **新增 WP9 AI 桩与跨包集成测试**：
  - `luajit tests/wp9_ai_tests.lua`：`68 passed, 0 failed`（覆盖人类/异族/死亡门控、满血与重伤阈值边界、四类归属与同队/宣友/宗主/蛮族细分、不确定态跳过、正序与逆序加载真模块 `Commands+QuietGarden+StarTemple+Watchtower`、同回合双事件 + 存读档重入、花园衔接与战吼到期、建塔审计与升级不补次数、日志去重）。
- **静态检查**：`python scripts/check/lua_lint.py src` -> `0 个错误，25 个提示`。

---

## 5. `civ6-modding` 的 `verified-3rdparty` 或宽泛声明记录

以下条目保留原等级，待同一构建候选在实机产出带时间戳的 `Lua.log` 后再核验升级：

1. **`domains/lua/hooks/turn-repeat.md`（`status: verified-3rdparty`）**：声明 `Events.PlayerTurnActivated` 在 Gameplay 可用且读档后可能同回合重入。
   - **直接官方证据对比**：官方 `DLC/*/Scripts/` 仅直接订阅 `GameEvents.PlayerTurnStarted`（如 `DLC/AlexanderScenario/Scripts/AlexanderScenario.lua:247`、`PolandScenario.lua:545`）或 `GameEvents.PlayerTurnStartComplete`（`AustraliaScenario.lua:1437`）；官方 `Events.PlayerTurnActivated` 均出现在 `UI/`。本系列提丰 `TsoDTE_BattleMage.lua:287`、`TsoDTE_LeaderTrait.lua:443` 已在 Gameplay 实测使用。本单同时保留双入口并保证同回合重入完全幂等。
2. **`domains/lua/bridge/exposed-members.md`（`status: verified-3rdparty`）及跨 Gameplay 脚本共享 `ExposedMembers`**：
   - **直接官方证据对比**：`Base/Assets/UI/MapTacks.lua` 仅在注释描述 UI 间共享表，官方无两个 `AddGameplayScripts` 脚本互读 `ExposedMembers.<Module>` 的用例。本单在 `ConfirmAiAliveTemple` 中增加了 `Player:GetProperty('TSOD_SILVER_TEMPLE_STATE' / 'TSOD_SILVER_TEMPLE_UNIT_ID')` 只读回退，终结通知保留 `GameEvents.TSOD_SILVER_TEMPLE_TERMINATED` 回退。
3. **Lua 词典环境宽泛标注（`HasDeclaredFriendship`、`GetInfluence`/`GetSuzerain`、`IsBarbarian`）**：
   - **直接官方证据对比**：词典标 `PlayerDiplomacy:HasDeclaredFriendship` 为 `Gameplay`、`Player:GetInfluence` / `GetSuzerain` / `IsBarbarian` 为 `Gameplay/UI`；但官方源码检索（`gamefiles_grep.py --scope all`）仅 `IsAtWarWith` 与 `HasAllied` 有 `DLC/VikingsScenario/Scripts/VikingScenario.lua:77` 等 Gameplay 直接调用，其余三项官方命中均在 `UI/`。本单全部通过 `pcall` + 返回类型校验调用，若实机 Gameplay 环境缺失任一方法会确定性返回 `UNCERTAIN_DIPLOMACY` 跳过并记录日志。
4. **`UnitManager.Kill` 对第三方单位的隐性外交后果（`docs/notes-wp7-wp4.md` #7）**：
   - 官方 `DLC/AustraliaScenario/Scripts/AustraliaScenario.lua:807` 证实 Gameplay 可调，但标准规则集下移除盟友/中立单位是否触发引擎隐性不满尚待实机验证。本单 AI 策略固定 `AI_MAX_FRIENDLY_UNITS = 0`、`AI_MAX_NEUTRAL_UNITS = 0`，AI 不会对含友方或中立单位的目标格发起坠毁。

---

## 6. 可从 `Lua.log` 验证的最小实机复现场景

本机日志路径：`C:/Users/xegna/AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Logs/Lua.log`（需在整合代理重新构建部署本修改后的 `TsoDSE_Commands.lua` 至 `Mods/TSODSilverEmpire` 后执行）。

1. **最小场景 1（AI 建塔正反验证）**：
   - 条件：风云变幻新局含 AI 贝尔塞提娅（玩家 `P`）与另一主要文明 `Q`。通过 FireTuner Gameplay 控制台将 AI 白银侦察兵移至：① 远离他国的中立空地过回合；② 紧邻 `Q` 领土边界的合法中立空地过回合。
   - 预期 `Lua.log`：① 无建塔行；② 出现且仅出现一次 `[TsoDSE] Watchtower: player <P> built a tower at plot <idx>, generation 1, charges left 0`，同回合存读档后不重复出现。
2. **最小场景 2（AI 坠毁保守跳过与单回合日志去重）**：
   - 条件：AI 白银完成 `PROJECT_TSOD_SILVER_REFIT_TEMPLE` 生成圣殿后，在其周围 1 格放置 3 支交战国 `Q` 的骑士及 1 支盟友/和平中立国侦察兵，推进到 AI 白银回合。
   - 预期 `Lua.log`：每回合仅输出一行 `[TsoDSE] Commands: AI crash skipped for player <P>: FRIENDLY_IN_RANGE ...`（或 `NEUTRAL_IN_RANGE`，且不应出现 `UNCERTAIN_DIPLOMACY`——若未出现 `UNCERTAIN_DIPLOMACY` 即同时实证 `HasDeclaredFriendship`/`GetSuzerain` 在 Gameplay 可调！），圣殿存活不坠毁。
3. **最小场景 3（AI 主动坠毁正例、状态机与战吼闭环）**：
   - 条件：移走上述友方/中立单位，保留 3 支交战国骑士紧邻满血圣殿（或将圣殿 `SetDamage(70)` 并保留 2 支交战国骑士），推进到 AI 白银回合；随后原地存档并立即读档。
   - 预期 `Lua.log`：依次出现：
     - `[TsoDSE] Commands: AI crash approved for player <P>: SWARM_OVERWHELM ...`（或 `CRITICAL_DEFENSE`）
     - `[TsoDSE] StarTemple: player <P> temple state -> TERMINATED`
     - `[TsoDSE] StarTemple: player <P> temple ended: CRASH`
     - `[TsoDSE] Commands: Elder War Cry for player <P>: 10 turns, <k> units`
     - `[TsoDSE] Commands: player <P> crashed the temple at (<x>,<y>), removed <N> other units`
     - 且无 `TsoDSE_StarTemple is not reachable`；读档后不再重复输出任何 crash 行，FireTuner 查 `ExposedMembers.TsoDSE_StarTemple.GetState(<P>)` 为 `'TERMINATED'`，距离 2 的单位与城市建筑完好。

---

## 7. 依赖与需登记点（交整合 / 总调度）

1. **`docs/ids.md` §8 接口表补充**：`ExposedMembers.TsoDSE_Commands` 新增 `EvaluateCrash(playerID)`（只读评估，供 AI 与 FireTuner 诊断）与 `AutoCrash(playerID)`（AI 回合入口调用）。本单**未新增**任何数据库 Type、Modifier、LOC 文本键或持久化 `SetProperty` 键（仅只读复用 WP6 已登记的 `TSOD_SILVER_TEMPLE_STATE`、`TSOD_SILVER_TEMPLE_UNIT_ID` 作回退核验）。
2. **工程构建与部署**：`src/Scripts/TsoDSE_Commands.lua` 已在 `src/TSODSilverEmpire.civ6proj` 登记，无需重跑 `gen_civ6proj.py` 即可纳入构建；但当前 `Documents/My Games/Sid Meier's Civilization VI/Mods/TSODSilverEmpire` 仍为 11-05 旧部署副本，须由整合代理统一重构建部署后再跑上述实机验证。
3. **与 `WP9-DATA-001` 的分工边界**：AI 生产队列选择建造 `PROJECT_TSOD_SILVER_REFIT_TEMPLE` 与终结后建造 `PROJECT_TSOD_SILVER_SETTLE_GARDEN` 依赖 `WP9-DATA-001` 的原生 SQL `AiFavoredItems` 偏好；本单已完成圣殿落地后的 Gameplay 主动坠毁策略与向 WP6/WP8 状态机的无损衔接。
