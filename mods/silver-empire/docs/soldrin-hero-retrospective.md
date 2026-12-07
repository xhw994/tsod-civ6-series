# 复盘：索尔德林·霜叶三形态英雄（#45 #46）

截至 2026-12-05。2.1–2.6 的行号对应 `30a09d0`，2.8 的行号对应 `c1f0962`。实测记录见 `test-log.md` 第三十五至三十八轮和第四十一轮（#47 召唤资格），设计见 `impl-plan-soldrin-hero.md` §4、§6。证据都在盒子 `~/Workspace/acceptance-1203-silver-v2/` 下（下文简写为 `acc/`）。

## 1. 目标

英雄模式（巴比伦包 + `GAMEMODE_HEROES`）下的白银英雄，三个形态可切换，并且要求：
- 模型随形态切换；
- 遗物只在自然到期或敌方击杀时掉落；
- 英雄列表只有 1 条；
- 形态 2、3 不可召唤。

## 2. 试过的方向

### 2.1 单单位 + Inactive 形态能力（`ae33355`，第三十五轮）
- 做法：一个英雄单位。三个形态能力在 SQL 里设成 `Inactive`，脚本只把当前形态那一个的计数设为 1，形态号存在单位 Property `TSOD_SOLDRIN_FORM` 里。
- 代码：`ae33355:src/Compat/TsoDSE_Compat_Heroes.lua:58` `Soldrin.Sync`、`:80` `Soldrin.Switch`。现行版沿用这套能力表：SQL `src/Compat/TsoDSE_Compat_Heroes.sql:174`，`Sync` 在 `TsoDSE_Compat_Heroes.lua:82`。
- 结论：功能都过了（H02–H05：切换、冷却、存读档、三个技能、到期掉 Epic 遗物）。**模型换不了**，被 Dylan 的「视觉随形态切换」要求否掉。

### 2.2 按 Property 或能力换模型的 artdef 调研（`8bc2e1e`，只调研）
- `Units.artdef` 按单位类型绑定美术；官方英雄条目能变的维度只有 Culture 和 Era，没有按 Property、能力切换的条件。
- Gameplay 的 Unit 没有 `SetType`/`ChangeType`/`SetName`；`UnitManager` 只有 `InitUnit`、`Kill`、`PlaceUnit` 等。
- 结论：**确定做不到**。要换模型，只能换成另一个单位类型的单位。

### 2.3 方案 A：三个英雄类别互换（分支 `wip/soldrin-swap-spike`，`951f470` 生成器，第三十六轮）
- 做法：形态 2、3 各建一个英雄类别、单位、项目和遗物（`951f470:mods/silver-empire/tools/spike_swap_gen.py`，合并前已删）。切换方式是 `InitUnit` 新单位、抄数值、`Kill` 旧单位。
- 结果：
  - 无项目的英雄类别照样倒计时寿命、到期消失（通过）；
  - **`Kill` 已认领的英雄会立即掉 Epic 遗物**，`InitUnit` 出来的新英雄未认领，到期什么都不掉（不通过）；
  - 三个类别被发现后列表出 3 条；类别被发现后，第二座城能建形态 2/3 的项目（不通过）。
- 证据：`acc/spike-swap/swap-out.txt`、`t1-log.txt`、`lua-run2.log`、`hero-list-3-entries.png`。

### 2.4 `HeroesManager:CreateHero`（第三十六轮）
- 想用它建一个「已认领」的新形态英雄。
- 三种参数写法都返回成功，但都没有建出单位。**确定不可用。**

### 2.5 方案 B：模型不变，单位旗帜上按形态换小图标（只提案，没实现）
- 写在 `8bc2e1e` 的 §6.3。零风险，但不满足「模型随形态切换」，Dylan 选了 A 系路线，所以没做。

### 2.6 现行：停放英雄 + 普通身体（`30a09d0`，第三十七轮）
- **类型**：只有形态 1 `UNIT_TSOD_SILVER_HERO_SOLDRIN` 是英雄。形态 2、3 是普通单位类型 `UNIT_TSOD_SILVER_SOLDRINA`/`_DELIN`（`sql:56-69`），`CanTrain=0`，没有英雄类别。
- **切换**（`lua:168` `Soldrin.Switch`）：
  - 1→2/3：英雄用 `PlaceUnit` 传回最近的己方城市停放（`:113` `ParkingTile`），移动力清零（`:152` `MakeInert`）；
  - 原格建新身体，原格不行就换相邻陆地格（`:128` `CreateBody`）；
  - 回到形态 1：英雄传回身体所在格，普通身体被杀；
  - 切换期间 `bBusy` 屏蔽移除事件（`:26`）。
- **记录**：存在 Player Property，前缀 `TSOD_SOLDRIN_`（`:41-42`），键为 `HERO`/`BODY`/`FORM`/`CHARGES`/`DAMAGE`/`MOVES`/`SWITCH_TURN`/`LIFESPAN`/`SELECT`。`:156` `ApplyRecord` 把伤害、移动力、充能写给新身体。
- **遗物**（这一版英雄死在停放城里，见 2.8 的修正）：
  - 身体移出地图 → 脚本杀英雄，遗物掉落（`:524` `OnUnitRemoved`）；
  - 英雄移出地图 → 移除身体（`:447` `EndHero`）；
  - 回合开始时发现身体丢失，同样杀英雄（`:458`）。
- **时代数值**：普通身体按游戏时代拿 8 档能力（`sql:230-232`、`lua:93`）。
- **界面**：`src/UI/TsoDSE_Actions.lua:234` `SelectNewHeroBody` 每帧从 `:386` `OnUpdate` 调用，读记录里的 `SELECT` 并选中新身体。
- **接线**：
  - 英雄弹窗肖像用 `src/UI/HeroesPopup_TsoDSE.lua:26`（官方脚本拷贝 + 一行，`ReplaceUIScript`）；
  - 加载条件在 `tools/gen_civ6proj.py:32,126,155`。
- 桩测试：`tests/soldrin_hero_tests.lua` 53/53。

### 2.7 `UnitUpgrades` 升级换形态（只在测试副本，第三十八轮阶段一）
- 做法：测试副本的 SQL 加一行 `UnitUpgrades`（英雄类型 → `UNIT_TSOD_SILVER_SOLDRINA`），对已认领英雄发 `UnitCommandTypes.UPGRADE`。
- 结果：引擎允许（15 金），升级后新单位 `IsHero=false`、无寿命、充能 0、自定义 Property 丢失；**升级当下纪念碑就掉 Epic 遗物**。**确定不可用**，路线中止。
- 证据：`acc/routeX/phase1/`（`up1.png`、`lua-upgrade.log`）。

### 2.8 路线 X：收口停放方案（`c1f0962`，第三十八轮阶段二）
在 2.6 上改了五处（`src/Compat/TsoDSE_Compat_Heroes.lua`，行号见下）：
- **战场退场**：记录加 `BX`/`BY`（身体最后所在格，`:118` `RememberBodyTile`，`:641` `OnUnitMoved`、回合开始、建身体时更新）。身体阵亡时 `:540` `HeroFallsWithBody` 先把英雄 `PlaceUnit` 到该格（被占就相邻格，`:180` `PlaceNear`）再杀。寿命剩 1 时 `:555` `ReturnForLastTurn` 在回合开始（`:571`）和回合结束（`:614`，`Events.PlayerTurnDeactivated`）自动换回形态 1。
- **停放隐形化**：`:169` `Park` 只停城（`:146` `CityTile` 优先 3 格内无敌军的城，敌军逼近时回合开始换城）。SQL `ABILITY_TSOD_SOLDRIN_PARKED`（移动 -10、视野 -10、隐身、不施加控制区），`:88` `Sync` 给停放英雄挂上并撤掉形态能力和光环。界面 `src/UI/UnitFlagManager_TsoDSE.lua` 包住 `ShouldHideFlag` 和 `UnitFlag.UpdateVisibility` 隐藏它的旗帜。
- **切换规则**：`:244` `Soldrin.SwitchBlock` / `:262` `Soldrin.Switch(iPlayer, iUnit, iTarget, bForce, sFloat)`：攻击过（`GetAttacksRemaining() <= 0`）、施放过特技（`CAST_TURN`，`:326` `SpendCharge` 记）、寿命最后一回合（只许形态 1）时拒绝；不再限每回合一次。命令改为 `TSOD_SILVER_SOLDRIN_SWITCH_TO_1/2/3`。
- **充能角标与寿命提示**：SQL `Units_MODE` 给两个普通类型 6 次充能，`:228` `ApplyRecord` 对所有身体 `SetActionCharges`。界面 `src/UI/TsoDSE_Actions.lua:215` `SwitchTargets`、`:220` `SwitchBlockText`、`:236` `LifespanLine`、`:244` `ShowSwitchButton`：两枚定向按钮，提示带「剩余寿命：X 回合」。
- **试过不行的**：`PlaceUnit` 不接受无主冰原和山脉格（陆军单位原地不动），远方停放的代码已删。
- 桩测试 `tests/soldrin_hero_tests.lua` 65/65。证据：`acc/routeX/`（`gameA/`、`gameB/`、`gameC/`、`lua-game*.log`）。

## 3. 踩过的坑

| 坑 | 正确做法或事实 |
|---|---|
| 「脚本击杀英雄不掉遗物」（`8bc2e1e` 写过） | **被推翻**：当时没读纪念碑槽。脚本 `Kill` 已认领英雄会立即掉 Epic 遗物（第三十六轮，`1d1b825` 改正） |
| 项目 `CanStartOperation` 为 false | 英雄类别还没被发现；先 `HeroesManager:SetHeroDiscovered` |
| 用玩家时代给普通身体加数值 | `Players[i]:GetEras():GetEra()` 开局就是 1；英雄进阶按游戏时代，要用 `Game.GetEras():GetCurrentEra()`（0 = 远古） |
| 新身体刚建好，界面选不中 | 在 `UnitAddedToMap` 时界面还看不到新单位或新 Property，改成每帧轮询 `SELECT` |
| 自动回合里停放的英雄乱走 | 停放时和每回合开头都清零移动力 |
| 官方 `HeroesPopup.lua:287` 报错 | 肖像表是局部表，自建英雄类别不在里面；用 `ReplaceUIScript` 换成拷贝并补一行 |
| loc_audit 报拼接出来的 LOC tag | 改为显式 tag 表（`FORM_FLOAT`、`SKILL_NAME`） |
| 敌方近战攻击用 `RequestOperation` 下令不执行 | 远程攻击可以执行：`PlayerManager.SetLocalPlayerAndObserver(敌方)` 后在 `InGame` 发 `RANGE_ATTACK`；相隔 2 格时 `CanStartOperation` 曾为 false，贴身就行 |
| 「升级可以换形态」 | **被推翻**：升级就是英雄死亡，当场掉遗物（2.7） |
| 「假发遗址刷在阵亡格」（Windows 读 DLL 的推断） | 实测遗址确实随英雄死亡出现，但两次分别离阵亡处 2 格、6 格，不一定在阵亡格 |
| 停放英雄仍给周围远程单位风之祝福 +5 | 停放时撤掉形态能力和光环（第三十八轮战斗预览发现） |
| 脚本 `PlaceUnit` 后身体坐标没更新 | `PlaceUnit` 不触发 `Events.UnitMoved`；只有正常移动会，测试要用 `MOVE_TO` |
| 挂机被外交初见对话卡住 | 那个对话框只认真鼠标点选项；顾问「确定」在 880,288，自然奇观 X 在 1694,143 |
| 调试端口 4318 连不上 | 游戏卡死时进程名是 `CivilizationVI_`，`pkill -x CivilizationVI` 杀不掉，要按 pid 杀；同时只能有一个客户端连接，被杀掉的脚本可能留下还连着的 `tuner_client.py`；`pkill -f` 会杀到自己的 shell |

## 4. 汇总

**确定可实现（实机确认）**
- 英雄模式下才加载，关模式时数据、脚本都不存在（H01）。
- 召唤项目、认领、寿命倒计时、到期掉 Epic 遗物（槽类型 7）。
- 普通单位类型：`IsHero` 为 false、没有寿命、充能 0、不进英雄列表；`CanTrain=0` 时生产和信仰购买都不可用。
- 英雄列表只列出已发现的类别：方案 A 发现 3 个类别后出 3 条；现行方案的数据库里只有 1 个英雄类别，列表只有 1 条（`final/hl2.png`）。
- 换单位后继承伤害、剩余移动力、充能（记录里）、寿命（英雄停放）、Property；存读档不丢。
- `PlaceUnit` 能把单位传到有效格，伤害和 Property 不变；脚本可以把单位叠放在同一格。
- 切换不掉遗物。英雄寿命到期时移除普通身体，掉 Epic 遗物（`final/u8.png`）。
- 敌方单位真实击杀普通身体 → 英雄移到该格阵亡 → 纪念碑 Epic 遗物（`routeX/gameA/a_kill1.png`）。
- 寿命最后一回合自动换回形态 1 回到身体格，到期在战场结束、掉 Epic 遗物；英雄死后出现一处考古遗址（不一定在阵亡格）。
- 停放英雄挂 `PARKED` 能力、旗帜隐藏；两枚定向切换按钮；攻击过、施放过、最后一回合不能切；形态 2/3 显示充能；提示带剩余寿命。
- 酒馆套话给城邦 +1 使者；形态 3 战斗预览显示 +7 超载；`HeroesPopup` 实际弹出无报错。
- 下个时代在原纪念碑城用信仰召回，新英雄自动登记，三形态切换、充能、伤害、寿命、停放、古典时代数值全部正常。
- 战斗中阵亡会同时触发 `Events.UnitRemovedFromMap` 和 `Events.UnitKilledInCombat`。
- 切换后界面自动选中新身体（`final/ui-selects-new-body.png`）。
- 风之祝福、酒馆套话（不含城邦使者）、冬日冷风；超载能力随伤害翻转。
- 只有白银、塞西尔能召唤（#47）：隐藏战略资源「霜叶之契」作项目的 `PrereqResource`，按库存放行；开局即自动发现；一方认领后另一方的项目关闭；其他文明发现了也开不了；顶栏不显示这个资源（上限 0）。塞西尔的魔力方尖碑可召唤、收遗物、召回（第四十一轮）。
- 三形态模型、肖像、旗帜图标、Epic 遗物图标、「已发现英雄」弹窗横幅（`ab8ed0e`，第四十一轮目测）。

**只有桩测试**
- 原格不接受新身体时换相邻格。
- 非古典时代的普通身体数值。
- AI 选形态、自动放技能。

**确定做不到**
- 同一个单位换模型：artdef 没有按 Property 或能力的条件，也没有换类型的接口。
- 抄攻击次数、经验：只有 Get，没有 Set。
- 用 `CreateHero` 建出已认领的英雄。
- 让 `InitUnit` 出来的英雄单位被认领：它到期不掉遗物。
- 有多个英雄类别时只显示 1 条：类别一旦被发现就会进列表。
- 用 `UnitUpgrades` 升级换形态而不结束英雄。
- 把英雄停到无主冰原或山脉格。
- 用脚本推进世界时代（`Game.GetEras()` 只有 `GetCurrentEra`、`ChangePlayerEraScore`）。

## 5. 仍未验证

- 考古遗址里是不是《精制金发假发》（要考古学家挖开）；遗址位置的规则。
- 隐身、视野 -10、不施加控制区对其他玩家的实际效果（只确认能力挂上）。
- 寿命最后一回合的退场飘字（只有日志）。
- 非古典时代的普通身体数值、AI 选形态（只有桩测试）。

## 6. 已知限制

- 自动回合时 AI 仍可能动停放的英雄（移动 -10 后应该动不了，没专门测）。
- 经验恒为 0；攻击次数不随切换保留（攻击过就不能切，所以不会白赚一次攻击）。
- 每次切换单位 ID 都会变；凡是按单位 ID 记的数据都要走 Player 记录。
- 另一个替换 `UnitFlagManager` 的 mod 会和 `UnitFlagManager_TsoDSE.lua` 冲突（只能加载一个）。
- 《精制金发假发》图标和退场弹窗横幅还没在游戏里看到。
- 测试日志里官方 `MinimapPanel.lua` 的 `pTable_Count` 和 `HistoricMoments.lua:215` 错误与本 mod 无关。

## 附：停放方式的更替（#53）

停城方案占住城市、挡住金币购兵，已废弃。现行做法见 `impl-plan-soldrin-hero.md` §6.2：本体叠在普通身体下面随行，模型翻到地下。
