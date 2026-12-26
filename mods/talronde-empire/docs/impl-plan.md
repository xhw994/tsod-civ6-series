# 塔尔隆德 · 实现计划（impl plan）

> 配套：[Master Plan](master-plan.md)（玩法）、[ids.md](ids.md)（ID、文件归属、LoadOrder、属性键、命令）、[balance-analysis.md](balance-analysis.md)（49 个符号与测试点 T1–T16）、[test-log.md](test-log.md)（决定表与实测记录）。玩法与数字以 master 与 balance-analysis 为准；本文件记目标环境、工程骨架、共享约定、状态机、工作包与文件独占、验收矩阵、证据索引与派发模板。
> 用户边界：不擅自降级设计；做不到就继续想办法或给备选并上报。待决项先实测，出「已测选项 + 实测结果 + 推荐」后再请 Dylan 定；纯命名与文案类照常请他定（§4.5）。
> 只由统筹者改：`docs/*`、`tools/*`、`src/*.civ6proj`、`*.civ6sln`、`*.Art.xml`、`tests/stub_engine.lua`、`tests/run_tests.lua`、`tests/skeleton_tests.lua`。各包只改自己的独占文件（§4.3）。
> 包的叫法：以 issue 号为准（ids.md 的「包」列，#71 即「#71 包」）；`WP1`–`WP10` 只用于排期，对应关系见 §4.1。

---

## 0. 环境与分工

### 0.1 目标环境

| 项 | 取值 | 说明 |
|---|---|---|
| 规则集 | 风云变幻（`RULESET_EXPANSION_2`），依赖风云变幻与迭起兴衰 | criteria `TsoDTL_Expansion2`：数据、脚本、界面动作都挂它；文本、图标、颜色不挂（ids.md §1） |
| 游戏版本 | 1.0.12.74（Proton 版，全 DLC，盒子） | test-log 第 1 轮 |
| 英雄模式 | 只用于梅丽塔彩蛋（#79） | criteria `TsoDTL_HeroesMode` = `ModInUse` 巴比伦包 + `RULESET_EXPANSION_2` + `GAMEMODE_HEROES = 1`；未开英雄模式时这些文件都不加载 |
| 系列联动 | `Compat/TsoDTL_Compat_Leaders.sql` 总是加载，按 `Leaders` 表里有没有对方领袖决定写哪几组 | 没有按对方 mod 分的 criteria；联动只写在塔尔隆德自己的 `Compat/` 里，不改对方 mod |
| 存档 | 新开局为准 | 特性修正只在开局挂上，读旧存档看不到（series-map.md §4）；读档幂等由桩测试与实机一起覆盖 |
| 语言 | `zh_Hans_CN` + `en_US` | 英文专名照 ids.md §6；Mod 名三个 tag 在 `.civ6proj` 的 `LocalizedTextData`，不进 `Texts/` |
| 工程 | ModBuddy `src/TSODTalrondeEmpire.civ6proj`，由 `tools/gen_civ6proj.py` 按目录与文件名约定生成 | GUID、ProjectGuid、依赖见 ids.md §1；增删文件后重跑 gen，`--check` 只比对不写 |
| 前缀 | 文件 `TsoDTL_`；数据库标识符、LOC tag、属性键都含 `TALRONDE` | 每条数据库行至少一列含 `TALRONDE`，`db_load_test.py --prefix TALRONDE` 只清自己的行 |
| 平衡基准 | 神难度、标准速度、盘古大陆 | 5 个 AI 的 180 回合基线，balance-analysis.md §0 |

### 0.2 机器分工

| 工作 | Linux 盒子 | Windows 工作机 | Dylan |
|---|---|---|---|
| 脚本、SQL、XML、文本 | 写、改、提交 | 也可 | — |
| 静态检查、`db_load_test`、LuaJIT 桩测试 | 做 | 也可 | — |
| 实机测试与探针 | 做（只能一局游戏，§0.3） | 补盒子测不了的（联机、多人） | 反馈实测观感 |
| 新增或删除源文件、改工程清单 | 只把源文件写进仓库并提交，不碰 `.civ6proj`；清单在临时副本里生成来验证（§0.4 步骤 1–2） | 统筹者重生成并提交 `.civ6proj`，构建，打包 | — |
| 构建与打包 | 不做 | `build_mod.py` 构建，包拷到盒子 `mods-cooked/TSODTalrondeEmpire/` 与游戏 `Mods/` | — |
| 美术（#80） | 不做；缺图只借官方占位，每处借用记在 #80 评论 | 国徽、立绘、图标、历史时刻插图、纯血巨龙模型、烘焙、XLP/ArtDef 登记 | 生图；导入前目视把关 |
| 工坊上传 | 不做 | 不做 | 明说才做 |
| 提交与推送 | 直接推送，不用问 | 同左 | — |

美术的流程：最终图由 Dylan 生成，Claude 写规格（`docs/icon-prompts.md`）、抠图缩放、登记；Windows 上经 Dylan 目视把关后才导入 mod。盒子阶段所有图标、贴图、历史时刻插图一律借官方占位（`Icons/` 里的占位行由统筹者写，借用清单记在 #80）。国徽参考素材库里的「洛伦五常」，属 #80。

### 0.3 盒子的限制（devbox.md、test-log 第 1 轮「操作坑」）

- 同一时刻只开一局游戏。开游戏前先 `ps -eo comm | grep CivilizationVI`，有进程在跑就不开，转做离线工作。
- 联机与同步测不了：只有一个客户端，Steam 账号与 Windows 相同。热座对局不监听调试端口。
- Steam 保持离线模式，不登录别的账号。
- 游戏内读档会卡死：先退回主菜单，再读档。每回合自动存档在 `Saves/Single/auto/`。
- 调试端口 4318 同时只接受一个客户端：先停掉还挂着的 `tuner_client.py` 与后台过回合脚本。状态名 `MainMenu`、`InGame`、`GameCore_Tuner`；Gameplay 与 UI 两个环境能读的对象不同（§6 P0）。
- 弹窗会卡回合：外交初见、尤里卡、顾问；顾问弹窗开着时 `Network.SaveGame` 不报错也不写文件。开局前把 `UserOptions.txt` 的 `TutorialLevel` 设成 -1，测完改回 1。玩家城没有生产队列时回合被「选择生产项目」挡住。
- 世界时代推不动，只能挂机：标准速度约第 50 回合进古典，联机速度约第 32 回合。时代相关的测试（§2.7）可用联机速度，并在 test-log 里写明。
- `Lua.log` 只在游戏关着时才能清空；测完立刻摘原文行（下次启动游戏就被覆盖）。
- 只写 `Mods/TSODTalrondeEmpire/` 这一个目录；不整体替换 `Mods/`，不动别的 mod 和 `Saves/`。测完删掉自己开局产生的存档和临时 mod。
- 只有 `python3`（没有 `python`、没有 `sqlite3` 命令行；查库用 `python3` 的 `sqlite3` 模块只读 URI 打开）；`luajit` 可用。

### 0.4 盒子上新增文件的实机做法

仓库里新增的源文件，在盒子上用下面两种做法之一进游戏，不需要 Windows 构建。游戏只在启动时读 `.modinfo`，新文件与改过的 `.modinfo` 必须重启游戏才会进列表。

**做法甲：由 `.civ6proj` 生成临时 modinfo（主包的整体验收用）**

1. 在新建的临时目录 `$W` 里放 `tools/gen_civ6proj.py` 的副本（`$W/tools/`）与 `src/` 的副本（`$W/src/`），运行 `python3 $W/tools/gen_civ6proj.py`。`.civ6proj` 只在副本里生成，仓库里的那份不动。
2. `python3 tools/scratch_modinfo.py $W/src/TSODTalrondeEmpire.civ6proj --out $D`：`$D` 是新建的空目录，不在 `Mods/` 里，也不与工程目录重叠。输出 `$D/TSODTalrondeEmpire.modinfo`、全部内容文件和 `.dep` 占位（没有美术）。
3. 静态检查对 `$D` 跑（§5.1）。
4. 实机：游戏关着时把 `$D` 整个拷成 `$CIV6_USER_DIR/Mods/TSODTalrondeEmpire/`。先 `tools/devbox_start.sh` 到主菜单，再用 `tuner_client.py run MainMenu -e 'Events.UserConfirmedClose()'` 关游戏，让游戏扫描入库；然后 `python3 tools/devbox_modgroup.py "<Mods.sqlite>" --also b2076a79-a97c-4a10-9bf3-f3249ae961fd`（`SilverTest` 白名单里没有塔尔隆德，`--also` 一次只收一个 GUID）；最后 `tools/devbox_start.sh LEADER_TSOD_TALRONDE_ANDAR`（或 `_HERAGOR`、`_ENYA`）。
5. 改了文件再测：关游戏，重做 1–2，把 `$D` 里变化的文件拷进 `Mods/TSODTalrondeEmpire/`，新文件与 `.modinfo` 要重启游戏。
6. 测完：关游戏；删 `Mods/TSODTalrondeEmpire/`、自己产生的存档与自动存档、`$W`、`$D`；`devbox_modgroup.py` 不带 `--also` 重建分组；改过的 `TutorialLevel` 改回。

Windows 构建出的包到了盒子 `mods-cooked/TSODTalrondeEmpire/` 之后，做法变成：游戏关着时用 `rsync -rc --existing`（排除 `ArtDefs/`）把改过的脚本、SQL、文本盖进 `Mods/TSODTalrondeEmpire/`；新文件另行拷入并登记进该目录 `.modinfo` 的临时副本（先备份 `.modinfo`，照白银 #45 的做法）；测完用 `mods-cooked/` 还原。

**做法乙：手写测试 modinfo（机制探针用，不依赖主包）**

- 目录 `tests/<包键>_harness/`（包键：`eggs`、`mithril`、`dragon`、`rite`、`andar`、`heragor`、`belief`、`heroes`），范本 `tests/probe_harness/TSODTalrondeProbe.modinfo`：每个 harness 自己 `uuid4` 一个新 GUID（不与 ids.md §1 与 series-map.md §1 的任何 GUID 重复），`AffectsSavedGames = 1`，依赖风云变幻，数据挂 `TsoDTL_Expansion2` 同款 criteria，永不发布。
- harness 里的 ID 也含 `TALRONDE`（`TSOD_TALRONDE_<包键大写>_PROBE_*`），`db_load_test` 才清得干净。
- 探针脚本放 `tests/probes/` 或 harness 目录，经 `vendor/civ6-modding-suite/scripts/check/tuner_client.py run <状态> <lua 文件>` 在 `GameCore_Tuner` 或 `InGame` 里跑；探针里 `AttachModifierByID` 造局面，Lua.log 取证。
- 部署、`--also <harness GUID>`、清理与做法甲相同。一次运行只能 `--also` 一个 GUID：需要主包与 harness 同开时，把 harness 的文件与动作并进做法甲的 `$D/*.modinfo`（临时 modinfo 加动作，白银 #45 做法）。

探针和桩测试都不证明引擎行为：事件是否触发、修正是否生效，只有真实游戏的 `Lua.log` 能证明。

---

## 1. 工程骨架与加载顺序

### 1.1 骨架

```text
mods/talronde-empire/
├─ docs/                          统筹者独占
├─ tools/                         gen_civ6proj.py、balance_model.py 等
├─ src/
│  ├─ TSODTalrondeEmpire.civ6proj   [统筹者；gen 生成]
│  ├─ TSODTalrondeEmpire.Art.xml    [#80；第一个 ArtDef 或 XLP 出现时建，<id> 同 Mod GUID]
│  ├─ Core/      TsoDTL_*.sql
│  ├─ Compat/    TsoDTL_Compat_Leaders.sql；TsoDTL_Compat_Heroes.sql / .lua
│  ├─ Lib/       TsoDTL_Lib.lua、TsoDTL_UI.lua（脚本用 include 取用）
│  ├─ Texts/     TsoDTL_Text_*.sql
│  ├─ Icons/     TsoDTL_Icons_*.sql
│  ├─ Scripts/   TsoDTL_*.lua
│  ├─ UI/        TsoDTL_*.xml + .lua（AddUserInterfaces，不替换任何官方 UI 脚本）
│  └─ ArtDefs/ XLPs/                #80
└─ tests/        run_tests.lua、stub_engine.lua、skeleton_tests.lua、<包键>_tests.lua、
                 probe_harness/、probes/、<包键>_harness/
```

文件归属与每个文件的包见 ids.md §5；本文件 §4.3 按包列出。`.civ6sln`（路径 `mods/talronde-empire/TSODTalrondeEmpire.civ6sln`，模板与 GUID 取 ids.md §5.6）由统筹者在 Windows 构建前建。

### 1.2 动作与 LoadOrder（与 ids.md §5.5、`tools/gen_civ6proj.py` 一致）

gen 按目录与文件名登记：`Core/*.sql` 里 `Civilization`、`Leader_Andar`、`Leader_Heragor`、`Leader_Enya` 进 18000 类型壳，`*_Colors` 进 UpdateColors，`*_Config` 只进前端，`Belief*` 进 18200，`Dynamic` 与 `Text_Dynamic` 进 100000，其余进 18100；`Compat/*.sql` 进 18700，`*_Heroes.*` 另走英雄模式的 18700 动作；`Lib/*.lua` 进 18300 的 ImportFiles；`Texts/` 里 `CivLeader`、`CivTrait`、`LeaderTrait`、`MithrilVault`、`ExtremeArena`、`Dragon` 同时进前端 UpdateText；`UI/*.xml` 各一个 AddUserInterfaces（Context `InGame`），`.xml` 与 `.lua` 一起进 ImportFiles。没有文件的动作不写。同一动作内文件按文件名字母序加载。

| LoadOrder | 动作 | 种类 | criteria | 文件 |
|---|---|---|---|---|
| 18000 | `TsoDTL_IG_Types` | UpdateDatabase | `TsoDTL_Expansion2` | `Civilization`、`Leader_Andar`、`Leader_Enya`、`Leader_Heragor` |
| 18000 | `TsoDTL_FE_Config`（前端） | UpdateDatabase | 无 | `Config` |
| 18100 | `TsoDTL_IG_Core` | UpdateDatabase | `TsoDTL_Expansion2` | `Andar`、`Cities`、`CivTrait`、`Dragon`、`Enya`、`ExtremeArena`、`Greeting`、`Heragor`、`LeaderAgendas`、`MithrilVault`、`Pedia`、`Rite` |
| 18100 | `TsoDTL_IG_Colors`、`TsoDTL_FE_Colors` | UpdateColors | 无 | `Colors` |
| 18200 | `TsoDTL_IG_Belief` | UpdateDatabase | `TsoDTL_Expansion2` | `Belief` |
| 18300 | `TsoDTL_IG_Text` | UpdateText | 无 | `Texts/` 里除 `Heroes` 外的全部 |
| 18300 | `TsoDTL_FE_Text`（前端） | UpdateText | 无 | `CivLeader`、`CivTrait`、`Dragon`、`ExtremeArena`、`LeaderTrait`、`MithrilVault` |
| 18300 | `TsoDTL_IG_Icons`、`TsoDTL_FE_Icons` | UpdateIcons | 无 | `Icons_Civilization`、`Icons_Content` |
| 18310 | `TsoDTL_IG_Icons_Official` | UpdateIcons | 无 | `Icons_Aliases`、`Icons_Notifications`：指向官方图标和图集，主菜单里没有这些目标 |
| 18300 | `TsoDTL_IG_Art`、`TsoDTL_FE_Art` | UpdateArt | 无 | `(Mod Art Dependency File)`，第一个 ArtDef 或 XLP 出现后才写 |
| 18300 | `TsoDTL_IG_ImportLib` | ImportFiles | `TsoDTL_Expansion2` | `Lib/` 的 `.lua` |
| 18400 | `TsoDTL_IG_Scripts` | AddGameplayScripts | `TsoDTL_Expansion2` | `Scripts/` 的 8 个 `.lua`（`Eggs`、`Mithril`、`Dragon`、`Rite`、`Andar`、`Heragor`、`Enya`、`Belief`） |
| 18400 | `TsoDTL_IG_ImportUI` | ImportFiles | `TsoDTL_Expansion2` | 4 对 `UI/` 的 `.xml` 与 `.lua` |
| 18400 | `TsoDTL_IG_UI_EggActions`、`_BranchActions`、`_Ledger`、`_DragonActions` | AddUserInterfaces（Context `InGame`） | `TsoDTL_Expansion2` | 各自的 `.xml` |
| 18700 | `TsoDTL_IG_Compat` | UpdateDatabase | `TsoDTL_Expansion2` | `Compat/TsoDTL_Compat_Leaders.sql` |
| 18700 | `TsoDTL_IG_Compat_Heroes` | UpdateDatabase | `TsoDTL_HeroesMode` | `Compat/TsoDTL_Compat_Heroes.sql` |
| 18700 | `TsoDTL_IG_CompatScripts_Heroes` | AddGameplayScripts | `TsoDTL_HeroesMode` | `Compat/TsoDTL_Compat_Heroes.lua` |
| 18700 | `TsoDTL_IG_Text_Heroes` | UpdateText | `TsoDTL_HeroesMode` | `Text_Heroes` |
| 18700 | `TsoDTL_IG_Icons_Heroes` | UpdateIcons | `TsoDTL_HeroesMode` | `Icons_Heroes` |
| 100000 | `TsoDTL_IG_Dynamic`、`TsoDTL_IG_Text_Dynamic` | UpdateDatabase、UpdateText | `TsoDTL_Expansion2`、无 | `Core/TsoDTL_Dynamic.sql`、`Texts/TsoDTL_Text_Dynamic.sql` |

除两个 `Dynamic` 动作排在 100000 外，LoadOrder 全部在 18000–18700 之内。LoadOrder 是动作的执行先后，不是 Gameplay 事件的先后。

---

## 2. 共享约定

### 2.1 通则

1. **ID 与前缀**：所有数据库标识符含 `TALRONDE`；各包只用 ids.md §2 分给自己的修正、需求、自定 LOC 前缀族；跨包引用的 ID 必须已登记在 ids.md。
2. **不替换官方 UI 脚本**：任何 UI 文件都不用 `ReplaceUIScript`（白银已替换 `UnitPanel`、`HeroesPopup`、`UnitFlagManager`，同一上下文只有一个替换能加载）。入口一律 `AddUserInterfaces` + `ContextPtr:LookUpControl` + `ChangeParent`，每个 `LookUpControl` 判空，找不到就不挂。
3. **规则只写在 Gameplay**：UI 只显示和请求，规则在 Gameplay 里重新校验；不用本地选中单位或本地随机数直接授奖；规则随机用 `Game.GetRandNum`。
4. **脚本之间不跨文件调函数**（没有 `ExposedMembers` 接口）：别包的状态一律读 §2.2 的属性，写入只在自己的文件里。
5. **属性**：Gameplay 写、UI 只读；`GetProperty` 取不到返回 nil，一律按 0 处理；没用到的玩家槽（`Players[i]` 为 nil）读属性前判空；存读档以属性为准，读档只补尚未完成的事务，不重抽、不重刷、不重新授奖。
6. **可撤销的收益用目标状态差量同步**：不是每次刷新都 `AttachModifierByID` 同一修正累加；到期、注销时按状态撤掉。
7. **隐藏资源**（`RESOURCECLASS_ARTIFACT`，只在项目需要 `PrereqResource` 门禁时建行）不出现在交易、顶栏与报告页（套件 `domains/content/projects/resource-gate.md`）；库存、份额的真值在玩家属性，资源只作门禁。
8. **SQL**：文本一律 `INSERT OR REPLACE INTO LocalizedText`；同一个 (Tag, Language) 只由一个文件插入（ids.md §4）。外键在所有 action 加载完之后才校验，所以文件之间用类型字符串互相引用不受字母序影响；`INSERT … SELECT`、`UPDATE` 读已有行时才受 §1.2 字母序约束。一个坏外键会让整局起不来，每包交付前必须过 `db_load_test`。
9. **回合数随游戏速度缩放**：`K_EGG`、`K_CITY`、`FESTIVAL_COOLDOWN`、`STIM_COOLDOWN`、`STIM_TURNS`、`WAVE_INTERVAL` 按当前游戏速度的 `CostMultiplier` 线性换算并取整，换算表是 balance-analysis.md §2.6；脚本里不写死标准速度回合数。
10. **数值只来自 balance-analysis.md §6 的符号表**：每个符号在代码里集中在一处（SQL 文件开头或 Lua 顶部的参数表），回报时列出「符号 → 文件:位置」；公式、取值、区间不在本文件重复。
11. **代码注释英文**：说明最多 2 行，坑最多 3 行；更长的依据写进回报，由统筹者并入 `docs/notes.md` 对应源文件那一节。
12. **禁止项**（用户已否）：金币买龙卵、伟人购买、地底武器库、保管费乘积倍率、Boss 限时撤退、单龙机械植入体、建筑 3D 光罩。
13. **误收红线**：瓦伦迪安·金谷是白银首辅，不是龙族；龙骑兵-I 型是塞西尔飞行器，不是龙族造物。
14. 纯血巨龙指塔尔隆德本土的龙，龙裔指圣龙公国的放逐后代，两者不混用名称。

### 2.2 属性键（ids.md §3.11）

| 持有者 | 键（前缀 `TSOD_TALRONDE_`） | 含义 | 写 | 读 |
|---|---|---|---|---|
| Player | `EGGS` | 龙卵库存 | #71 | #71、#72（账本）、#74 |
| Player | `HATCH` | 孵化进度 | #71 | #71、#72（账本） |
| Player | `FREE_EGG_TURN` | 上次全国保底产卵回合 | #71 | #71 |
| Player | `AUTO_CLAIM` | 自动分配开关，0 或 1 | #71 | #71 |
| Player | `BRANCH_SHARES` | 剩余秘银分部份额 | #72 | #72 |
| Player | `STIM_UNTIL` / `STIM_READY` | 增效剂到期回合 / 冷却结束回合 | #73 | #73、#72（账本） |
| Player | `RITE_STATE` | 成年礼状态：0 未启动、1 熄灯中、2 已完成 | #74 | #71、#72、#74 |
| Player | `RITE_WAVE` / `RITE_BOSS` | 已刷波次 / Boss 单位编号 | #74 | #74 |
| Player | `RITE_SACRIFICE` | 献祭龙卵数 | #74 | #74、#76 |
| Player | `LEDGER_TURN` | 保管费统计表最近一次由界面同步的回合 | #72 | #72 |
| Player | `DEBTS`、`DEBTS_<i>` | 债务账本条数与条目 | #75 | #75、#72（账本） |
| Player | `HERAGOR_STACKS` | 人口积累阶数 | #76 | #76 |
| Player | `MELITA_*`、`ENYA_*` | 梅丽塔记录；恩雅分部旅游累进（键名由各包定） | #79、#77 | 同左 |
| City（外国城） | `BRANCH` | 开设该城分部的玩家编号；nil 表示没有 | #72 | #72、#75、#77 |
| City（外国城） | `LEDGER_GW`、`LEDGER_RELIC`、`LEDGER_ARTIFACT` | 巨作、遗物、文物件数（保管费统计表） | #72 | #72 |
| City | `FESTIVAL_*` | 神圣祭典同城冷却等（键名由 #78 定） | #78 | #78 |
| Unit | `FORM_*` | 形态切换随单位携带的数据（键名由 #73 定） | #73 | #73 |
| Plot（己方市中心） | `ECSTATIC` | 1 表示该城欣喜若狂，每回合重写 | #71 | #71、#78 |
| Plot（己方市中心） | `ARENA_COVER` | 极限竞技场覆盖标记，只有走属性标记方案时才写 | #72 | 对应修正 |

新键由各包在回报里提出，统筹者登记到 ids.md 后才算数；§2.9 列出本计划已知需要登记的接口键。

### 2.3 EXECUTE_SCRIPT 命令（ids.md §3.12）

界面只传单位或城市编号与目标坐标，规则在 Gameplay 里重新校验；Gameplay 里同名 `GameEvents` 处理器接命令。通道按按钮所在位置选：城市面板与帝国面板的玩家级动作用 `PlayerOperations.EXECUTE_SCRIPT`，单位按钮用 `UnitCommandTypes.EXECUTE_SCRIPT`，所属包在探针里确认并在回报里写明。

| 命令（前缀 `TSOD_TALRONDE_`） | 用途 | 传入 | 包 |
|---|---|---|---|
| `CLAIM_EGG` | 城市按钮「认领龙卵」 | 城市编号 | #71 |
| `SET_AUTO_CLAIM` | 自动分配开关 | 0 或 1 | #71 |
| `OPEN_BRANCH` | 开设秘银分部 | 单位编号（目标城由单位所在格判定） | #72 |
| `SYNC_LEDGER` | 界面回传保管费统计（`PlayerOperations.EXECUTE_SCRIPT`） | 城市编号与巨作、遗物、文物三个件数；或只带 `Stamp = 1` | #72 |
| `SWITCH_FORM` | 秘银龙使与纯血巨龙互换 | 单位编号 | #73 |
| `INJECT_STIMULANT` | 注入增效剂 | 无（玩家级） | #73 |
| `MELITA_SWITCH_ENVOY`、`MELITA_SWITCH_DRAGON`、`MELITA_CAST_SKILL` | 梅丽塔切换形态与放特技 | 单位编号（特技另带目标坐标） | #79 |

### 2.4 通知槽

官方 `NotificationTypes.USER_DEFINED_1..9`，不登记自定义通知类型（实机不显示）。提丰占 1–5，白银占 6–7，塞西尔与梦境之城不用槽位。塔尔隆德用 **8（成年礼启动）与 9（成年礼完成）**，两个槽位都归 #74；通知图标 `ICON_NOTIFICATION_USER_DEFINED_8`、`_9` 在 `Icons/TsoDTL_Icons_Notifications.sql`，借官方通知图集占位，借用记在 #80。#71、#72、#73 不使用通知槽：龙卵、库存、分部、增效剂的状态在城市按钮、单位按钮与账本窗口里显示。

### 2.5 `RITE_STATE`

0 未启动、1 熄灯中、2 已完成，只由 #74 写。读到 1 的脚本在自己的回合钩子里直接跳过暂停项，不跨文件调函数：

| 读者 | 暂停项（`RITE_STATE = 1`） |
|---|---|
| #71 | 龙卵的全部来源：全国保底、按城保底、溢出转化与孵化进度累计（§3.1） |
| #72 | 分部保管金结算；娱乐区溢出加成（极限竞技场的转化增强随溢出转化一并冻结） |
| #76 | 读到 2（且自己未发射过）时触发火箭发射，幂等（§3.4） |

### 2.6 账本同步（保管费统计）

Gameplay 读不到巨作、遗物、文物与旅游，只能在 UI 环境读（§6 P0）。流程：

1. `UI/TsoDTL_Ledger.lua` 监听全部相关变化：巨作的创建与移动、遗物与文物的获得与转移、城市易手与新建；读档与回合开头各做一次全量重算作兜底。哪些事件真实存在、覆盖是否完整由实证项 X4 核实，覆盖不到的类别由全量重算补上并如实报告。
2. 重算受影响的外国城的三个件数后，`UI.RequestPlayerOperation` → `PlayerOperations.EXECUTE_SCRIPT` 发 `TSOD_TALRONDE_SYNC_LEDGER`，只传城市编号与三个件数；没有可报的城市时发只带 `Stamp = 1` 的请求，只写 `LEDGER_TURN`。
3. Gameplay 处理器重新校验（城市存在、不属于本玩家、件数为非负整数），覆盖写城市属性 `LEDGER_GW`、`LEDGER_RELIC`、`LEDGER_ARTIFACT`，并写玩家属性 `LEDGER_TURN`。同值覆盖写，不累加，多个客户端重复上报无害。
4. 保管金结算只读这张表，不直接读界面；世界奇观与自然奇观的件数在 Gameplay 里直接数（城市建筑与地块特征），不进表。
5. AI 塔尔隆德同样走这张表。UI 能否读到他国城的槽位、本地玩家不是塔尔隆德时是否仍会上报，属 X4 的判定项；覆盖不到的情形按 §4.5 的规矩出已测选项再请 Dylan 定。

### 2.7 按时代锚定的战力

战力 = 同时代基准近战单位的官方 `Combat` + 战力差符号；数值取自官方库与 balance-analysis.md §6，代码里不抄数字。

| 对象 | 战力差符号 |
|---|---|
| 纯血巨龙 | `CS_DRAGON_DELTA`；增效剂期间再加 `STIM_CS` |
| 怪群（失控神卫、元素畸变体） | `MONSTER_CS_DELTA` |
| 错乱之龙化身（Boss） | `BOSS_CS_DELTA`，必须大于 `CS_DRAGON_DELTA + STIM_CS`（balance-analysis.md §5.1） |

时代与基准单位（balance-analysis.md §5.1 的七行）：ANCIENT → `UNIT_WARRIOR`，CLASSICAL → `UNIT_SWORDSMAN`，MEDIEVAL → `UNIT_MAN_AT_ARMS`，RENAISSANCE → `UNIT_MUSKETMAN`，INDUSTRIAL → `UNIT_LINE_INFANTRY`，MODERN → `UNIT_INFANTRY`，INFORMATION → `UNIT_MECHANIZED_INFANTRY`。

- 龙随时代换档的方式（时代能力、或随升级科技），#73 自选并写明；成长机制的先例是提丰战斗法师与白银林海游侠、索尔德林的八档时代能力（`impl-plan-soldrin-hero.md`）。
- 时代取玩家当前时代还是游戏当前时代：白银索尔德林曾因玩家时代（开局即为 1）与游戏时代不一致出过错（白银 test-log 第三十七轮）。#73 在 T10 的读数里读出两者的实际取值并回报，#73、#74 共用同一种取法；两个包各自在自己的文件里落地，不互相调用。
- 怪群与 Boss 在刷出时按当时的时代挂战力能力；增效剂的补挂与到期照 §3.3。

### 2.8 自动分配（AI 与玩家）

- **玩家**：开关 `AUTO_CLAIM`（0 或 1），命令 `SET_AUTO_CLAIM`；开关放在城市面板、帝国面板还是账本窗口，由 #71 在盒子上评估后回报（所属 UI 文件不变，ids.md §5.4）。开启后每个己方回合开始按权重分配库存龙卵；关闭时保持手动按钮 `CLAIM_EGG`。自动分配只在回合开始时执行，不抢手动认领；状态存属性，读档恢复。
- **AI**：AI 控制的塔尔隆德没有开关，恒用自动分配。
- **权重**：首都、低人口城、宜居度分较高的城优先（master §4.5）；逐枚 `City:ChangePopulation(1)`，与手动认领是同一个内部函数、同一套校验（库存 ≥ 1，不检查住房）。
- AI 的其余行为：龙使寻访开分部（#72）、增效剂注入（#73）、成年礼启动（#74，D14 默认）各归自己的包。

### 2.9 跨包接口

| 接口 | 提供 → 使用 | 约定 |
|---|---|---|
| 欣喜若狂标记 | #71 → #78 | 地块属性 `ECSTATIC` 与 `REQ_` / `REQSET_TSOD_TALRONDE_CITY_ECSTATIC`；#71 每回合重写塔尔隆德玩家的城；信条对其他文明信奉者城的标记由 #78 的 `Belief.lua` 用同一个键写，写入范围按玩家归属划分、互不重叠 |
| 极限竞技场覆盖 | #72 ↔ #71 | 供给增强由 #72 的数据修正承担；转化率增强（`A_ARENA`）由 #71 的溢出函数自行判定：己方城在 `R_ARENA` 格内有 `BUILDING_TSOD_TALRONDE_EXTREME_ARENA`（距离函数），建筑类型不存在时视为无覆盖；不读 #72 的标记，不依赖 #72 选哪条实现路线 |
| 保管金领袖加成 | #75 → #72 | #75 在安达尔玩家上写 `KEEP_ITEM_PLUS`（取 `ANDAR_ITEM_PLUS`）；`Mithril.lua` 的收入公式只有一份，读这个玩家属性，nil 按 0 |
| 分部汇总 | #72 → #75、#77 | 按外国玩家汇总的属性（建有分部的外国数量等），键名与编码由 #72 回报后登记（ids.md §7.4） |
| 债务条目 | #75 → #72 | 账本窗口显示债务；`DEBTS_<i>` 的字段与顺序由 #75 回报后登记 |
| 项目解锁修正类型 | #74 → #76、#78 | `MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT` 在 `Rite.sql` 建；`Heragor.sql`、`Belief.sql` 只引用类型字符串；成年礼的排除需求组 `REQSET_TSOD_TALRONDE_NOT_ENYA` 同在 `Rite.sql` |
| 龙形态标签 | #73 → #74 | `CLASS_TSOD_TALRONDE_DRAGON` 在 `Dragon.sql`（字母序早于 `Rite.sql`）；`Rite.lua` 数龙军兵力时按标签数 |
| 开分部的单位白名单 | #73 → #72 | `OPEN_BRANCH` 读一张单位类型白名单，只含 `UNIT_TSOD_TALRONDE_MITHRIL_ENVOY`；探针可在运行时追加官方商人类型 |
| 成年礼完成 → 火箭 | #74 → #76 | #76 读 `RITE_STATE = 2` 与 `RITE_SACRIFICE`；击杀事件与下一个回合开头两处检查，幂等，错过事件也不漏 |
| 增效剂与账本 | #73 → #72 | 账本读 `STIM_UNTIL`、`STIM_READY` |
| 联动问候的显示脚本 | #75–#77 | 六条问候文本的 tag 已登记（ids.md §3.13）；显示脚本是唯一的 `UI/TsoDTL_Greeting.xml` 与 `.lua`，一个包独占，派发 Phase 2 前由统筹者在 ids.md 登记归属（gen 的 UI 约定自动登记动作） |

---

## 3. 状态机

### 3.1 龙卵库存与「静滞车间」

「静滞车间」（英文 Suspension Workshop；原著术语「生命静滞车间」，Life Suspension Workshop，卷4，第0956章，10225行）是全国龙卵库存的名字，Dylan 12-14 定名。全国单一内部状态，权威存储是玩家属性，不用可交易资源。

```text
首都建成（一次）
  └→ 投放：首都人口 N_START；EGGS += N_START_EGGS
每个己方回合开始（RITE_STATE = 1 时 ①②③ 全部跳过）
  ① 全国保底：回合数 − FREE_EGG_TURN ≥ K_EGG → EGGS += 1；FREE_EGG_TURN = 当前回合
  ② 按城保底：每城每 K_CITY + 时代序号 × K_ERA_STEP 回合 → EGGS += 1
  ③ 溢出转化：Σ 各城溢出点 × R_OVERFLOW（竞技场覆盖的城再乘 A_ARENA 的增强）→ HATCH；
     HATCH ≥ H_HATCH → EGGS += 1，HATCH −= H_HATCH（可连得）
  ④ 自动分配（AUTO_CLAIM = 1 或 AI）：按权重逐枚认领
认领（CLAIM_EGG）：EGGS ≥ 1 → 同一个函数内 EGGS −= 1 且 ChangePopulation(1)；任何一步失败都不扣
献祭（成年礼启动，#74）：RITE_SACRIFICE = EGGS；EGGS = 0
```

- 溢出点 = 超出欣喜若狂门槛的宜居度（balance-analysis.md §3.2；需求量在 Gameplay 里不可读，用 ⌈人口/2⌉ 自算，P4 实测吻合，由 X2 与 T5 复核）；城龄门槛与时代换档回合取 §3.2 的口径，换档按玩家当前时代。
- 按城保底的计时键（城市级）由 #71 回报后登记。
- 自然增长停滞：数据层给所有塔尔隆德城挂增长修正 `−GROWTH_STOP_PCT`（先试方案 a，X1）；每人口食物补足 `FOOD_PER_POP`，已投放人口不因雪地无粮饿死，占领肥沃城时同样成立。方案 b（Lua 每回合把余粮钳到 0）仅在 a 仍有残余增长时启用。
- 账本窗口「秘银总账 / 静滞车间」只读显示库存、孵化进度；操作按钮不放在窗口里。

### 3.2 秘银分部

```text
份额 BRANCH_SHARES：秘银宝库建成 +1；开设 −1；注销返还 +1（权威计数在玩家属性）
外国城 BRANCH：nil（无）→ 玩家编号（已开设）→ nil（已注销）；每外国城限 1 家
开设（OPEN_BRANCH）：以下全部满足才执行，任一不满足则整条命令无损失（Gameplay 重新校验）
  单位类型 ∈ 白名单；单位在外国城的境内；与该国非交战；该城 BRANCH 为空；
  BRANCH_SHARES ≥ 1；金币 ≥ C_BRANCH_OPEN
  → BRANCH_SHARES −= 1；扣 C_BRANCH_OPEN；该城 BRANCH = 玩家编号；
    复制 1 份该国拥有的奢侈品副本（优先塔尔隆德尚未拥有的种类）
每回合结算（RITE_STATE ≠ 1，且分部所在国与塔尔隆德不在交战中）
  收入 = 分档合计（没有单分部上限）；分档：件按单件值从大到小排序，每 TIER_N 件一档，档位权重见 balance-analysis.md §4.1
  件数：世界奇观 G_WW、自然奇观 G_NW 在 Gameplay 里直接数；巨作 G_GW、遗物 G_RELIC、文物 G_ARTIFACT 读城市属性 LEDGER_*
  安达尔：单件值加 KEEP_ITEM_PLUS（§2.9）
状态处理（D12，Dylan 12-14：默认规则，实机后复核）
  与分部所在国交战 → 暂停（不收费），停战恢复
  分部所在城被摧毁 → 注销，返还份额
  分部所在城被塔尔隆德占领 → 注销，返还份额
  分部所在城被第三国占领（master §5.3 未单列）→ 按同一原则：分部随城保留（城市级属性），暂停与恢复按新所有者与塔尔隆德的交战状态判定；实机复核
  易主清算金币的彩蛋不做
```

- 分部状态是城市级属性，不占外国地块，不会被 AI 建造者铲除，兼容 1 格小岛城。
- 固定值、有上限；严禁乘积倍率。
- AI 塔尔隆德拥有份额与人形龙使时，脚本选高奇观、高巨作的和平外国城寻访开设；目标评分只用 Gameplay 可读的量。

### 3.3 形态切换与增效剂

```text
人形（UNIT_TSOD_TALRONDE_MITHRIL_ENVOY：平民态、低维护、可入和平外国）
        ⇄ SWITCH_FORM ⇄
龙形（UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON：近战/空突、高机动、高维护，带 CLASS_TSOD_TALRONDE_DRAGON）
校验（Gameplay 重新校验）：单位属于己方；剩余移动力 > 0；目标为龙形时所在格不是「非交战的外国领土」
效果：切换消耗移动力；继承血量、剩余移动力、经验、晋升、单位属性 FORM_*
实现：默认「换单位类型」，ids.md §3.4 已登记两个 ID；X8 比较单单位互斥能力（Inactive = 1，白银索尔德林先例）后定
```

```text
增效剂 INJECT_STIMULANT（全国一键）
  校验：金币 ≥ STIM_COST_PER_DRAGON × 当前龙形态单位数；回合数 ≥ STIM_READY
  效果：全国龙形态单位挂 ABILITY_TSOD_TALRONDE_STIMULANT：战力 +STIM_CS、移动力 +STIM_MOVE，持续 STIM_TURNS 回合
        STIM_UNTIL = 当前回合 + 持续回合；STIM_READY = 当前回合 + STIM_COOLDOWN
  持续期内新造或新切换出的龙形态单位补挂；到期按状态撤掉；读档以 STIM_UNTIL 恢复，不重挂
  战后疲惫（ABILITY_..._STIMULANT_FATIGUE）是否设置由 balance-analysis.md 的建模决定
```

### 3.4 成年礼（`RITE_STATE` 0 / 1 / 2）

```text
0 未启动 ──启动──▶ 1 熄灯中 ──击杀 Boss 终阶段──▶ 2 已完成（终态）
恩雅：数据层门禁（REQSET_TSOD_TALRONDE_NOT_ENYA）与脚本拒绝两道，永不进入 1

启动（项目完成事件，Gameplay 内按固定顺序一次完成）
  1 校验 RITE_STATE = 0 且玩家不是恩雅
  2 RITE_SACRIFICE = EGGS；EGGS = 0（D6 默认：只献祭库存龙卵）
  3 RITE_STATE = 1（先写状态，再做其余）
  4 时代得分 +4；发通知槽 8；弹出剧情弹窗「授权指令」
  5 RITE_WAVE = 0，开始计时
熄灯中（己方回合开始）
  每 WAVE_INTERVAL 回合在首都与核心领土周边刷一波，每波 WAVE_SIZE 个，共 WAVE_COUNT 波（RITE_WAVE 计数）
  最后一波清完后刷 Boss 阶段 1，RITE_BOSS = 单位编号；某阶段被击杀后刷下一阶段，共 BOSS_PHASES 个阶段（ids.md 登记 _1 至 _3）
  Boss 每回合回血 BOSS_HEAL；怪群与 Boss 不限时、不自行消失、无自动撤退，直到被击杀
  暂停项：龙卵来源、分部保管金、溢出转化（§2.5）
击杀终阶段
  RITE_STATE = 2；解除熄灯；时代得分 +4；下一回合开头发通知槽 9、弹出剧情弹窗「临别叮嘱」
  永久终局爆发（AWAKENING_ 修正族）：回报 = min(SACRIFICE_YIELD_PER_EGG × RITE_SACRIFICE, SACRIFICE_CAP)
  #76：读到 2 后触发火箭发射与太空项目乘数
读档：阶段、已刷波次、Boss 编号与存活标记、献祭数全部在属性里；只补未完成的波，不重刷已完成的波
```

- 怪群阵营：免疫使徒「异教徒转化」与反蛮族政策卡（纪律）；允许其他文明与城邦顺手攻击 Boss；阵营在自由城、蛮族加专属免疫、专属阵营三种里取能稳定对玩家保持敌对的那种（X9、X10）。
- 开始与结束各有一个剧情弹窗：官方 `EventPopup` 加 `EventPopupData` 行，Gameplay 用 `ReportingEvents.Send('EVENT_POPUP_REQUEST', …)` 触发，并用 `ChangePlayerEraScore` 各加 4 时代得分。原先的历史时刻载体建筑（套件 `domains/lua/runtime/moment-from-script.md`）会出现在载入画面和百科的特色列表里，12-26 撤掉；代价是不进时间轴。文案见 dialogue-draft.md §5、§6。
- 献祭只能用库存龙卵；AI 塔尔隆德的启动条件按 D14 默认（库存与龙军门槛同时满足；恩雅 AI 永不启动）。

---

## 4. 工作包与文件独占

### 4.1 包总表

| 排期号 | 包 | 名称 | 依赖 | 阶段 | 平台 |
|---|---|---|---|---|---|
| WP0 | #70 | 骨架、ID 契约、统筹与集成 | — | 0（骨架已入库） | 盒子 / Windows |
| WP1 | #71 | 文明底座①：生命静滞、静滞车间、认领与自动分配 | #70 | 1 | 盒子 |
| WP2 | #72 | 底座②：秘银宝库、极限竞技场、秘银分部、账本 | #71 | 1 | 盒子 |
| WP3 | #73 | 底座③：秘银龙使 / 纯血巨龙、形态切换、增效剂 | #72 | 1 | 盒子 |
| WP4 | #74 | 底座④：成年礼 | #73（及 #71、#72） | 1 | 盒子 |
| WP5 | #75 | 领袖①：安达尔 | Phase 1 | 2 | 盒子 |
| WP6 | #76 | 领袖②：赫拉戈尔 | Phase 1 | 2 | 盒子 |
| WP7 | #77 | 领袖③：龙神恩雅 | Phase 1 | 2 | 盒子 |
| WP8 | #78 | 神圣祭典信条 | #71、#74 | 3 | 盒子 |
| WP9 | #79 | 英雄模式彩蛋：梅丽塔 | #73（及 #72） | 3 | 盒子 |
| WP10 | #80 | 美术与构建 | 各包的 ID 与占位 | 全程并行 | Windows |

### 4.2 波次

```text
Phase 0   #70 骨架（已入库）
Phase 1   #71 → #72 → #73 → #74（串行）  ─▶ Phase 1 集成轮（§5.1 L4 ①）─▶ Windows 首次整包构建
Phase 2   #75 ‖ #76 ‖ #77（并行）          ─▶ Phase 2 集成轮 ─▶ Windows 构建
Phase 3   #78 ‖ #79（并行）                ─▶ 终局集成轮（与塞西尔、提丰、白银、英雄模式同开）─▶ Windows 构建
全程      #80（Windows 美术，与上面并行；导入经 Dylan 目视把关）
```

- **合并门**：一个包算「合并」，要同时满足：包的提交已推送；`luajit tests/run_tests.lua` 全过；该包的 L1、L2 检查全绿（§5.1，对 §0.4 做法甲的副本跑，清单在副本里生成）；统筹者对照 ids.md 核对 diff 只含独占文件。有依赖的包等前置包过合并门再派。`.civ6proj` 由统筹者在每个集成轮之后于 Windows 统一重生成、提交并 `--check`。
- **Phase 1 串行的原因**：#72 的账本读 #71 的属性并沿用 #71 验证过的 UI 挂载；#73 的单位按钮沿用 #72 的做法并提供 #72 开分部用的龙使；#74 读 #71、#72、#73 的状态并用 #73 的龙形态标签；加上盒子同一时刻只有一局游戏，实机探针本来就要排队。
- **Phase 2 并行的条件**：三个包的文件互不重叠（`Andar`、`Heragor`、`Enya` 各自的 Core、Texts、Scripts、Compat 文件，tests 与 harness 目录各自独立）；共享的 `Texts/LeaderTrait.sql` 与问候显示脚本由统筹者处理（§4.6）。#75、#77 读 #72 的分部汇总，#76 读 #74 的 `RITE_STATE`，都是属性，不跨文件。
- **Phase 3**：#78 与 #79 文件不重叠；#78 需要 #71 的欣喜若狂标记与 #74 的项目解锁修正类型，#79 需要 #73 的形态切换结论（及 #72 的开分部）。
- **实机排队**：并行包可以同时写文件与跑桩测试，但进游戏的时间不重叠。统筹者按顺序给每个包一个实机窗口；简报里写明「开游戏前 `ps -eo comm | grep CivilizationVI`，有进程在跑就不开，改做离线工作并在回报里写等待」。
- **Windows 构建点**：每个集成轮之后，Windows 上 `git pull`，重生成 `.civ6proj`，`build_mod.py` 构建，把包拷到盒子 `mods-cooked/` 与 `Mods/`；盒子在整包上补测（做法见 §0.4 末段）。

### 4.3 各包细则

通用：每个包都不碰 `.civ6proj`、`docs/*`、`tools/*`、`tests/stub_engine.lua`、`tests/run_tests.lua`、`tests/skeleton_tests.lua`、`vendor/civ6-modding-suite`，也不碰 `Core/TsoDTL_Leader_*.sql`、`Core/TsoDTL_Config.sql`、`Texts/TsoDTL_Text_LeaderTrait.sql`；桩需要扩展时在自己的测试文件里局部扩展，并在回报里写明建议并入 `stub_engine.lua` 的部分。「符号」列出该包在 balance-analysis.md §6 里负责的符号（共 49 个，不写数值）。DoD 的 T 编号对照见 §5.3。

#### WP1 · #71 文明底座①

- **依赖**：#70。
- **独占文件**：`Core/TsoDTL_Civilization.sql`（接手）、`Core/TsoDTL_Cities.sql`、`Core/TsoDTL_CivTrait.sql`；`Texts/TsoDTL_Text_CivLeader.sql`（接手）、`TsoDTL_Text_Cities.sql`、`TsoDTL_Text_CivTrait.sql`；`Scripts/TsoDTL_Eggs.lua`；`UI/TsoDTL_EggActions.xml` + `.lua`；`tests/eggs_tests.lua`、`tests/eggs_harness/`。
- **内容**：雪地与冻土起始偏向（`StartBiasTerrains`）；溢出转化里极限竞技场的转化率增强（`A_ARENA`、`R_ARENA` 的取值读 balance-analysis.md §6，距离判定见 §2.9）；市中心与秘银宝库相邻雪地冻土的基础生产力与金币（不给高食物）；自然增长停滞；`FOOD_PER_POP`；城名 002–020 与市民名 001–015；欣喜若狂的需求与需求组；备用龙卵资源；§3.1 全部；§2.8；认领按钮与自动分配开关。
- **符号**：`N_START`、`N_START_EGGS`、`K_EGG`、`K_CITY`、`K_ERA_STEP`、`H_HATCH`、`R_OVERFLOW`、`POP_OVER_HOUSING`（只属备选回落机制，balance-analysis.md §2.4）、`GROWTH_STOP_PCT`、`FOOD_PER_POP`。
- **先做的最小探针**（按顺序）：
  1. **X1 停长方式 a**：只挂一条 `−GROWTH_STOP_PCT` 的增长修正，按 balance-analysis.md §2.2 状态表逐行验证（欣喜若狂；欣喜若狂加空中花园与世界议会增长决议；最坏叠加）。Gameplay 没有增长修正的读取方法（P0），在 `InGame` 状态读总修正，连续 5 个回合为 0 即通过（T1）。
  2. **X2 欣喜若狂标记**：`GameCore_Tuner` 里读 `CityGrowth:GetHappiness()` 与欣喜若狂档对应；每回合把标记写到市中心地块；一个读标记的修正在 UI 里读到效果；需求量用 ⌈人口/2⌉ 自算并与 UI 的 `GetAmenitiesNeeded` 对照（T26）。
  3. **X3 城名池耗尽行为**：先写入 20 个城名，再用调试端口给同一玩家连续建 21 座以上的城，记录取名顺序（含 `RandomCityNameDepth` 的影响）与耗尽后的名字（T25）。
- **回报额外项**：按城保底的计时键、新属性键、新 LOC tag；开关的 UI 位置；各符号落在哪个文件。
- **DoD**：T20、T21、T22、T23、T24、T25、T26，及 T1。

#### WP2 · #72 底座②

- **依赖**：#71（账本显示 #71 的属性；沿用 #71 验证过的 UI 挂载；转化率的距离判定见 §2.9）。
- **独占文件**：`Core/TsoDTL_MithrilVault.sql`、`Core/TsoDTL_ExtremeArena.sql`；`Texts/TsoDTL_Text_MithrilVault.sql`、`TsoDTL_Text_ExtremeArena.sql`；`Scripts/TsoDTL_Mithril.lua`；`UI/TsoDTL_BranchActions.xml` + `.lua`、`UI/TsoDTL_Ledger.xml` + `.lua`；`tests/mithril_tests.lua`、`tests/ledger_ui_tests.lua`、`tests/mithril_harness/`。
- **内容**：秘银宝库（替代商业中心，半价、「货币」解锁、可建雪地冻土、相邻加成、每座 +1 份额）；极限竞技场（替代竞技场，辐射型）；备用份额资源；首建历史时刻行（`MomentIllustrations`）；§3.2 全部；账本窗口与顶部菜单入口；开设分部按钮；AI 寻访兜底；奢侈品副本复制。
- **符号**：`A_ARENA`、`R_ARENA`、`G_WW`、`G_NW`、`G_GW`、`G_RELIC`、`G_ARTIFACT`、`TIER_N`、`C_BRANCH_OPEN`。
- **先做的最小探针**（按顺序）：
  1. **X4 保管费统计的 UI 监听与持久表**：最小 UI Context 订阅 §2.6 列出的各类变化并打印；用调试端口造局面（给城放巨作、转移遗物与文物、易手城市），逐类看监听是否触发；触发后发 `SYNC_LEDGER` 写城市属性，存档读档后属性仍在，Gameplay 读到的件数与 UI 一致；另测 UI 能否读他国城的槽位、本地玩家不是塔尔隆德时是否仍上报（T7）。
  2. **X5 顶部菜单账本入口**：最小 Context 按 ids.md §5.4 的方案挂入 `LaunchBar` 的 `ButtonStack` 末端，补三个背景控件宽度并触发 `LuaEvents.LaunchBar_Resize`；与 `SilverTest` 分组同开；备选 `/InGame/HUD` 独立按钮。判定：按钮出现在宗教、巨作之后，面板可开，官方 `RealizeBacking` 之后不被挤掉，`Lua.log` 无 UI 错误（T8；位置画面用截图佐证）。
  3. **X6 `RegionalRange` 对宜居度**：harness 复制官方竞技场行，`RegionalRange = R_ARENA`，在 A 城建，读 `R_ARENA` 格内 B 城的 `GetAmenities` 是否上升（T6）。不生效则走地块属性标记 `ARENA_COVER`（master §5.2 的备选）。
  4. **X7 奢侈品副本与份额资源的可交易性**：建分部时复制的资源与份额资源，在 `InGame` 里读 `DealManager.GetPossibleDealItems` 是否列出（T28）。可交易则备选：不复制资源，按已复制的种类累加宜居度修正（master §10.2）。
- **回报额外项**：分部汇总键名与编码；`OPEN_BRANCH` 的通道；#73 并入前的开分部验证方式（用探针在运行时把官方商人类型追加进白名单，含真实龙使的验收排在 #73 之后的 Phase 1 集成轮，T30）。
- **DoD**：T20、T27、T28、T29、T30、T31，及 T5、T6、T7、T8、T9。

#### WP3 · #73 底座③

- **依赖**：#72（单位面板按钮的挂载、开分部的白名单与账本窗口）、#71。
- **独占文件**：`Core/TsoDTL_Dragon.sql`；`Texts/TsoDTL_Text_Dragon.sql`；`Scripts/TsoDTL_Dragon.lua`；`UI/TsoDTL_DragonActions.xml` + `.lua`；`tests/dragon_tests.lua`、`tests/dragon_harness/`。
- **内容**：两个特色单位（`UNIT_TSOD_TALRONDE_MITHRIL_ENVOY`、`UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON`）与单位特性；`CLASS_TSOD_TALRONDE_DRAGON` 标签；增效剂能力；首建历史时刻行；§3.3 全部；§2.7 的龙战力；AI 注入条件（龙形态单位数达到门槛且处于战争）。
- **符号**：`CS_DRAGON_DELTA`、`STIM_CS`、`STIM_MOVE`、`STIM_TURNS`、`STIM_COOLDOWN`、`STIM_COST_PER_DRAGON`。
- **先做的最小探针**（按顺序）：
  1. **X8 龙使形态切换继承**：harness 里先测默认的「换单位类型」：血量、剩余移动力、经验、晋升、单位属性 `FORM_*` 各自是否继承（白银 test-log 第三十六、三十七轮：攻击次数与经验在白银单位上没有设置接口，龙是否同样要实测）；再测单单位互斥能力（`Inactive = 1`）能否让一个单位在平民态与战斗态之间切换。全部继承则成立；经验或晋升无法继承时，出两条路线的已测对比与推荐，请 Dylan 定（T35）。
  2. 非交战外国领土禁切龙形、人形和平进入外国不被驱逐（T33）。
  3. 龙与增效剂战力按 §2.7 的口径用 `CombatManager.SimulateAttackVersus` 读数，与 balance-analysis.md F7 相差不超过 1 点（T10 的龙一侧；与 Boss 的比较在 #74 并入后补）。
- **回报额外项**：时代取法的两种读数（§2.7）；`SWITCH_FORM` 与 `INJECT_STIMULANT` 的通道；`FORM_*` 键名。
- **DoD**：T20、T32、T33、T34、T35，及 T10。

#### WP4 · #74 底座④：成年礼

- **依赖**：#73（龙形态标签、龙军与增效剂）、#72、#71。
- **独占文件**：`Core/TsoDTL_Rite.sql`；`Texts/TsoDTL_Text_Rite.sql`；`Scripts/TsoDTL_Rite.lua`；`Icons/TsoDTL_Icons_Notifications.sql`；`tests/rite_tests.lua`、`tests/rite_harness/`。
- **内容**：国家项目；自建修正类型 `MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT` 与解锁修正、`REQSET_TSOD_TALRONDE_NOT_ENYA`；怪群与 Boss 的单位、标签、能力；`AWAKENING_` 终局爆发；两个剧情弹窗与时代得分；通知槽 8、9；§3.4 全部；AI 启动条件（D14 默认）。
- **符号**：`WAVE_INTERVAL`、`WAVE_COUNT`、`WAVE_SIZE`、`MONSTER_CS_DELTA`、`BOSS_PHASES`、`BOSS_CS_DELTA`、`BOSS_HEAL`、`SACRIFICE_YIELD_PER_EGG`、`SACRIFICE_CAP`。
- **先做的最小探针**（按顺序）：
  1. **X9 怪群阵营**：自由城、蛮族加专属免疫能力、专属阵营各建一组测试单位，判定哪种能稳定对玩家（含塔尔隆德本人、其他文明与城邦）保持敌对、不被外交接触化解、可被任何文明攻击（T37）。
  2. **X10 P7**：对每个候选阵营，给人类玩家使徒（「异教徒转化」）与纪律政策卡，读转化与战力加成对该阵营是否生效（T37）。
  3. 取能保证对玩家敌对的阵营，再做免疫能力（`ABILITY_TSOD_TALRONDE_ORDEAL`，`CLASS_TSOD_TALRONDE_ORDEAL`）。
  4. T11 分波节奏与兵力（自动对局重复 20 次的胜率）、T12 献祭回报。
- **回报额外项**：阵营的实测结论；两个剧情弹窗的贴图名；D6、D14 沿用默认的实现位置。
- **DoD**：T20、T36、T37、T38、T39，及 T11、T12、T10（Boss 一侧）。

#### WP5 · #75 安达尔

- **依赖**：Phase 1（#72 的分部汇总与账本，#71–#74 全部并入）。
- **独占文件**：`Core/TsoDTL_Andar.sql`；`Texts/TsoDTL_Text_Andar.sql`、`TsoDTL_Text_Compat_Andar.sql`；`Scripts/TsoDTL_Andar.lua`；`tests/andar_tests.lua`、`tests/andar_harness/`。
- **内容**：领袖能力「信誉的力量」的修正、议程与 AI 清单、全额追讨能力、金币买区域、保管金加成属性写入（§2.9）、外交能见度、放贷监听与债务账本、联动态度与问候文本、外交台词（93 条与 6 组问候 Dylan 12-14 已通过）。明确不做：伟人购买、易主清算金币彩蛋。
- **符号**：`ANDAR_ITEM_PLUS`、`ANDAR_INTEREST`、`ANDAR_DEFAULT_CS`。
- **先做的最小探针**：
  1. **X11 放贷交易识别**：harness 订阅 `Events.DiplomacyDealEnacted`、`DiplomacyDealExpired`、`DiplomacyDeclareWar` 并打印全部参数；让安达尔与 AI 成交「一次性金币换对方每回合金币」的原生交易（外交界面要用真鼠标点）；事件参数不足时用回合开头对比 `DealManager.GetPlayerDeals` 的活跃协议清单。判定：能识别成交时双方交付的一次性金币、每回合金币、期限，以及到期与中止（T13、T42）。
  2. 金币买区域原型（`EFFECT_ADJUST_CITY_CAN_PURCHASE_DISTRICTS`，挂在建有秘银宝库的城市，T41）。
- **DoD**：T20、T40、T41、T42，及 T13。

#### WP6 · #76 赫拉戈尔

- **依赖**：Phase 1（#74 的 `RITE_STATE`、`RITE_SACRIFICE`，及 `MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT`）。
- **独占文件**：`Core/TsoDTL_Heragor.sql`；`Texts/TsoDTL_Text_Heragor.sql`、`TsoDTL_Text_Compat_Heragor.sql`；`Scripts/TsoDTL_Heragor.lua`；`tests/heragor_tests.lua`、`tests/heragor_harness/`。
- **内容**：领袖能力「最终极的忤逆」；人口积累阶梯科技增益；成年礼提前解锁（`HERAGOR_*` 族修正，引用 #74 的类型字符串）；成年礼完成即火箭发射（`PROJECT_LAUNCH_EARTH_SATELLITE`）；太空项目生产力乘数；议程、AI 清单、联动态度与问候。明确不做：地底武器库。
- **符号**：`HERAGOR_SCI_PER_POP_STEP`、`HERAGOR_SCI_CAP`、`HERAGOR_SPACE_PER_EGG`、`HERAGOR_SPACE_CAP`。
- **先做的最小探针**：
  1. **X12 火箭发射选型**：比较 ① 无宇航中心的专属代理项目（近零造价）与 ② 在首都旁自动免费落地宇航中心并秒完卫星项目；判定：世界排名的科技胜利面板第一阶段点亮、全图迷雾揭开、登月、火星、系外行星项目能承接。选引擎最稳、代码最简、计数 100% 正确的那条（T44）。
  2. 与 #74 的衔接：读 `RITE_STATE = 2`、幂等（击杀事件加下一个回合开头）。
- **回报额外项**：选型结论与证据（统筹者并入 `docs/notes.md`）；新增的项目、建筑 ID。
- **DoD**：T20、T43、T44，及 T14。

#### WP7 · #77 恩雅

- **依赖**：Phase 1（#74 的 `REQSET_TSOD_TALRONDE_NOT_ENYA`；#72 的分部汇总）。
- **独占文件**：`Core/TsoDTL_Enya.sql`；`Texts/TsoDTL_Text_Enya.sql`、`TsoDTL_Text_Compat_Enya.sql`；`Scripts/TsoDTL_Enya.lua`；`tests/enya_tests.lua`、`tests/enya_harness/`。
- **内容**：领袖能力「永恒摇篮」；屏蔽成年礼（需求组由 #74 建，本包不再建）；永恒大屏障（雪地冻土魅力、文化、生产力；本土领土内己方战力与回血）；圣所仰望（溢出宜居度与娱乐区建筑转文化与旅游）；分部单向旅游修正；议程、AI 清单、联动态度与问候。联动缺口（恩雅对贝尔塞提娅、恩雅对高文成年礼后版）留空。
- **符号**：`ENYA_TOURISM_PER_OVERFLOW`、`ENYA_BRANCH_TOURISM_PCT`。
- **先做的最小探针**：本包没有「测试中」项。先核旅游修正的作用对象：`EFFECT_ADJUST_PLAYER_TOURISM` 配合按建有分部的外国数量累进的位账本（白银 #41 做法）能否只作用于「单向」；旅游值 Gameplay 读不到，只挂修正，量级在 UI 态读 `PlayerStats.GetTourism` 与 balance-analysis.md §5.8 比较（T15、T46）。
- **DoD**：T20、T45、T46，及 T15。

#### WP8 · #78 神圣祭典信条

- **依赖**：#71（欣喜若狂标记）、#74（项目解锁修正类型）。
- **独占文件**：`Core/TsoDTL_Belief.sql`；`Texts/TsoDTL_Text_Belief.sql`；`Scripts/TsoDTL_Belief.lua`；`tests/belief_tests.lua`、`tests/belief_harness/`。
- **内容**：信条 `BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL`（追随者类，D9）；三个城市项目（娱乐中心、水上乐园、圣地，`UnlocksFromEffect = 1`）；词条 1：欣喜若狂城市的宗教压力强度增强（D4：只加强度，不加距离）；词条 2：项目完成时在 `FESTIVAL_RANGE` 内释放一次压力脉冲，同城冷却；对其他文明信奉者城的欣喜若狂标记（§2.9）。剔除商路传教、十一税、娱乐区固定 +6 信仰；不绑秘银分部。
- **符号**：`ECSTATIC_PRESSURE_PCT`、`FESTIVAL_PULSE`、`FESTIVAL_RANGE`、`FESTIVAL_COOLDOWN`。
- **先做的最小探针**：
  1. **X13 信条作用域与项目解锁**：用 #74 的 `MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT`（harness 里用同形自建类型）挂 `BeliefModifiers`，测：创教者城市是否出现 `UnlocksFromEffect = 1` 的项目；信奉该宗教的非创教外国城（`COLLECTION_ALL_CITIES` + `REQUIREMENT_CITY_FOLLOWS_RELIGION`）是否出现；追随者类信条的作用域；压力增强修正对外国信奉者城的作用范围（T48）。
  2. **X14 压力方案**：a（D4 已定）：城市级 `EFFECT_ADJUST_CITY_RELIGION_PRESSURE` 只放大源城自己的输出（P5），读压力：修正后邻城流入增量约 `F × p%`，脉冲前后差 = `FESTIVAL_PULSE`（T16）。a 不能按欣喜若狂限定时才测 b（Lua 模拟额外距离）与 c（玩家级距离加成，无法限定欣喜若狂）并出已测对比。
- **回报额外项**：作用域结论（统筹者并入 `docs/notes.md`）；非塔尔隆德城的标记写入范围。
- **DoD**：T20、T47、T48，及 T16。

#### WP9 · #79 梅丽塔（仅英雄与传奇模式）

- **依赖**：#73（形态切换的结论）、#72（协助开分部）。
- **独占文件**：`Compat/TsoDTL_Compat_Heroes.sql` + `.lua`；`Texts/TsoDTL_Text_Heroes.sql`；`Icons/TsoDTL_Icons_Heroes.sql`；`tests/heroes_tests.lua`、`tests/heroes_harness/`。
- **内容**：ids.md §3.10 的全部 ID；人形贵宾专员与蓝龙形态；双遗物；特技「翻窗拜访 / 秘银贵宾委托」与「硬着陆 / 辅助心脏过载」；召唤资格资源（`RESOURCECLASS_ARTIFACT`，防 #58 的交易泄漏）；移动力约束与停放不占城沿用白银 #52、#53。结构照白银索尔德林（`mods/silver-empire/docs/impl-plan-soldrin-hero.md`）：形态 1 是唯一真英雄，形态 2 是普通单位类型，英雄本体停放在身体之下。
- **符号**：无（数值参照索尔德林结构，不在 balance-analysis.md 里）。
- **先做的最小探针**：
  1. **X15 弹窗与旗帜**：本 mod 不替换 `HeroesPopup` 与 `UnitFlagManager`（白银已替换这两个）。分「同开白银」与「不同开白银」两种配置，实测：英雄类别没登记进官方肖像表时，发现、创建、阵亡弹窗是否报 `HeroesPopup.lua:287`（套件 `domains/ui/screens/hero-portrait-table.md`）；停放英雄在城里的旗帜表现（套件 `domains/ui/screens/hide-unit-flag.md`：隐藏旗帜只有替换 `UnitFlagManager` 一条路）。结论连同形态做法（单单位互斥能力，还是两个单位类型加停放）回报；只能靠替换时，与白银的替换冲突，出已测选项与推荐请 Dylan 定（T51）。
  2. 未开英雄模式零副作用（T49、T51）。
- **回报额外项**：两个遗物的英文名（命名类，自拟后列入待过目，§4.5）。
- **DoD**：T49、T50、T51。

#### WP10 · #80 美术与构建（Windows）

- **依赖**：各包的内容 ID 与占位图标；与全部阶段并行。
- **独占文件**：`Core/TsoDTL_Colors.sql`（取值）、`Icons/TsoDTL_Icons_Civilization.sql`、`Icons/TsoDTL_Icons_Content.sql`（盒子阶段由统筹者写借用官方图标的占位行，#80 换成自己的图集）、`src/ArtDefs/`、`src/XLPs/`、`src/TSODTalrondeEmpire.Art.xml`。出图规格书 `docs/icon-prompts.md` 由统筹者写，#80 按它执行。
- **内容**：国徽与配色（参考「洛伦五常」，避开塞西尔、提丰、白银，战略地图清晰可辨）；赫拉戈尔立绘、头像、载入前景；安达尔、恩雅的既有素材处理；区域、建筑、单位、项目、信条、UI 按钮（认领龙卵、注入增效剂、人龙切换、秘银分部）的全尺寸图标；成年礼开始与结束两张、秘银宝库、极限竞技场、纯血巨龙首建各一张 `456×332` 历史时刻插图；梅丽塔立绘抠图、特技图标、双遗物图标；纯血巨龙 3D 模型（含 Boss 缩放、变色变体）；秘银宝库与极限竞技场的 `Landmarks.artdef` 挂接。不做建筑 3D 光罩。
- **规则**：XLP 包名带 `TsoDTL`，图集名带 `TSOD_TALRONDE`；母图写入 `library/catalogue.csv` 的 `used_by`，`python tools/check_release_sources.py` 通过；盒子借用官方占位的每一项记在 #80 评论；最终图经 Dylan 目视把关后才导入。
- **DoD**：T52、T53。

### 4.4 实证项总表（「测试中」）

每一项都是对应包的第一步探针。「贴」指统筹者核对回报后把结果贴到哪张 issue（每题只挂一处）。

| 编号 | 项（来源） | 包 | 第一步探针 | 通过判定 | 不通过时的已测备选 | 贴 | 之后 |
|---|---|---|---|---|---|---|---|
| X1 | 停长方式 a（Dylan 12-14：数据层把增长修正总和压到不再增长，欣喜若狂也停长；balance-analysis.md T1） | #71 | `−GROWTH_STOP_PCT` 修正叠加 §2.2 各状态，UI 读总修正 | 连续 5 回合总修正为 0（T1） | 方案 b：Lua 每回合把余粮钳到 0；记残余增长 | #71 | a 通过则结案；a 不通过按 master §4.2 启用 b，贴实测与理由 |
| X2 | 欣喜若狂标记（#78：Dylan 12-14 认可标记方案；master §4.7、§10.3，探针 2） | #71 | `GetHappiness` → 市中心地块属性 → 修正读标记 | 标记与实际心情一致，修正在 UI 可见（T26） | 需求量改由 UI 回传 | #71 | 通过则结案 |
| X3 | 城名池耗尽行为（#68：Phase 1 加入城名池后实测；names.md） | #71 | 连建 21 座以上，记取名与耗尽后的名字 | 记录取名顺序与耗尽行为（T25） | — | #68 | 贴实测，名字池是否需要调整再请 Dylan 定 |
| X4 | 保管费统计：UI 监听 + 持久表（Dylan 12-14；master §5.3，探针 1；T7） | #72 | §2.6 流程的最小实现 | 各类变化触发监听，表存读档后仍在，Gameplay 读数与 UI 一致（T7） | 事件缺失的类别用回合开头全量重算兜底；UI 读不到他国城槽位时出已测选项 | #72 | 覆盖不全或 AI 塔尔隆德不成立时，出已测选项 + 推荐请 Dylan 定 |
| X5 | 顶部菜单 LaunchBar 挂账本（Dylan 12-14：先验证做完再看；master §5.4，探针 10；T8） | #72 | 最小 Context 挂入 `ButtonStack` | 按钮在宗教、巨作之后，面板可开，不被挤掉，与同开 mod 共存（T8） | `/InGame/HUD` 独立按钮 | #72 | 做完后贴截图与结果，请 Dylan 看效果 |
| X6 | `RegionalRange` 辐射是否作用于宜居度（master §5.2，探针 9；T6） | #72 | harness 竞技场行 `RegionalRange = R_ARENA` | 范围内相邻城宜居度上升（T6） | 地块属性标记 `ARENA_COVER` + 读标记的修正 | #72 | 结案；写进回报 |
| X7 | 奢侈品副本与份额资源的可交易性（master §10.2，探针 8） | #72 | 读 `DealManager.GetPossibleDealItems` | 双方都不列出（T28） | 不复制资源，按已复制种类累加宜居度修正 | #72 | 结案；复制改为累加会改变设计表述时请 Dylan 定 |
| X8 | 龙使形态切换继承（#73：默认换单位类型，测试中；master §6.3，探针 3） | #73 | §4.3 WP3 探针 1 | 血量、移动力、经验、晋升、属性全部继承（T35） | 单单位互斥能力；两条路线对比 | #73 | 全部继承则结案；否则出已测对比 + 推荐请 Dylan 定 |
| X9 | 怪物阵营：哪个保证对玩家敌对（Dylan 12-14：都可以试，哪个能保证就用哪个；master §7.3，探针 4） | #74 | 三种阵营各建测试组 | 对所有文明与城邦保持敌对、可被攻击（T37） | 取通过的那种 | #74 | 取通过者，贴结果结案 |
| X10 | 成年礼 P7：纪律政策与「异教徒转化」对候选阵营（test-log 第 1 轮「没测到」） | #74 | WP4 探针 2 | 转化无效、纪律无加成（T37） | 蛮族阵营加专属免疫能力；专属阵营 | #74 | 同 X9 |
| X11 | 放贷交易识别（Dylan 12-14：核实后再说；master §8.1，探针 5） | #75 | WP5 探针 1 | 能识别成交的金币与期限、到期与中止（T42） | 活跃协议清单对比；仍无法识别的信息列明 | #75 | 贴已测选项 + 实测结果 + 推荐，请 Dylan 定是否做、怎么做 |
| X12 | 火箭发射选型（master §8.2；Dylan 按推荐判断，探针 6） | #76 | WP6 探针 1 | 科技胜利面板、迷雾、后续项目全部正确（T44） | 另一条路线 | #76 | 选定后写回报，统筹者并入 notes.md，不另请 Dylan 定 |
| X13 | 信条作用域与项目解锁（D9 作用域待探针核验；master §9.1，探针 7） | #78 | WP8 探针 1 | 创教者与非创教信奉者的可用范围已测清（T48） | 其他信条类别 | #78 | 追随者类不能覆盖外国信奉者时，贴已测选项 + 推荐请 Dylan 定类别 |
| X14 | 压力方案 a / b / c（D4：Dylan 12-14 定 a） | #78 | WP8 探针 2 | a 能按欣喜若狂限定且量级符合 T16 | b、c 仅在 a 不通过时测 | #78 | a 通过则结案；否则贴 a/b/c 的已测对比 + 推荐 |
| X15 | 梅丽塔弹窗与旗帜（#79；白银已替换 `HeroesPopup`、`UnitFlagManager`） | #79 | WP9 探针 1 | 不替换时弹窗无错误、停放英雄旗帜表现可接受（T51） | 替换（与白银冲突）；形态做法的另一条 | #79 | 贴已测选项 + 推荐，请 Dylan 定 |

### 4.5 待决问题与挂载位置

规矩（Dylan）：待决项先实测，出「已测选项 + 实测结果 + 推荐」后再请他定；纯命名与文案类照常请他定；每题只挂归属 issue，附章节索引；未实测的项不当待决提出。贴 issue 评论的格式：

```text
**<项名>（X<n>，已测 / 部分已测）**
实测：<做法一句> —— 结果：<数据或日志行>（test-log 第 N 轮）
已测选项：a) … b) …
推荐：<选项> —— <理由>
需要 Dylan 定：<是 / 否；问什么>
索引：impl-plan §4.4 X<n>；master-plan §…；balance-analysis §…
```

| 问题 | 归属 | 性质 | 做法 | 索引 |
|---|---|---|---|---|
| D11 三位领袖公开议程名与联动态度取值 | #75 | 命名类，照常请 Dylan 定 | 草案已拟，等他点头；议程 ID 按领袖取，不随显示名变化 | dialogue-draft.md §3.4、§4.3；master §14 |
| 《带炫酷灯环的第三颗辅助心脏》《恶龙与骑士》的英文名 | #79 | 命名类 | 自拟后列入待过目 | ids.md §7.2 |
| 安达尔保管金加成幅度 | #75 | 数据待定：Dylan 要看最终数据再定，加成可以压低 | 统筹者把 balance-analysis.md §4.6 的最终数据与推荐贴 #75 请他定；实现先按 §6 取值，两个符号各在一处，便于改 | balance-analysis.md §4.6、§6.2；master §8.1 |
| D6 成年礼是否另扣核心人口 | #74 | 未答复，沿用默认（只献祭库存龙卵） | 开工按默认；他回复后再改 | master §14；#74 |
| D14 AI 何时启动成年礼 | #74 | 未答复，沿用默认（库存与龙军门槛同时满足；恩雅永不启动） | 同上 | master §14；#74 |
| X1–X15 | 各归属包 | 测试中 | 实测后按上面的格式贴；只有「之后」一列写明需要他定的才请他定 | §4.4 |
| 守护者之盾不能点名发放 | #84 | 官方文件已核实，不是玩法待决 | 不用 `EFFECT_GRANT_RELIC` 指定 `GreatWorkType`；也不建非数字后缀的 `GREATWORKOBJECT_RELIC` | §6.2 S11；master §10.1 |

### 4.6 统筹者的派发前置与集成事项

1. **派发前登记到 ids.md**：§2.9 的保管金领袖加成键 `KEEP_ITEM_PLUS`（§3.11，写 #75、读 #72）；`ECSTATIC` 键对非塔尔隆德玩家城的写入者 #78（§3.11 的「写」列）；联动问候显示脚本的归属与文件名（§5.4、§5.5）。
2. **每个包过合并门之后**：`luajit tests/run_tests.lua`；对整个工程（副本里生成的清单）跑 `db_load_test`；把回报里的新 ID、LOC tag、属性键、英文专名抄进 ids.md；把「依据」并入 `docs/notes.md` 对应源文件那一节；实机后立刻读 `Lua.log`，写 test-log 一轮；有新结论先查套件知识卡，没有就当轮补卡（铁律 14）。
3. 每个集成轮之后在 Windows 重生成 `.civ6proj`、`--check` 通过、提交，再构建（§4.2）。
4. #72、#73 交付后写 `Core/TsoDTL_Config.sql` 的 12 行 `PlayerItems`（ids.md §5.6）。
5. 三个领袖包交付后写 `Texts/TsoDTL_Text_LeaderTrait.sql`（三位领袖能力的最终名称与说明）。
6. 盒子阶段写 `Icons/TsoDTL_Icons_Civilization.sql`、`Icons/TsoDTL_Icons_Content.sql` 里借用官方图标的占位行，借用清单贴 #80。
7. 百科 `Core/TsoDTL_Pedia.sql`、`Texts/TsoDTL_Text_Pedia.sql`：尚无包，Phase 3 之后由统筹者另派。
8. issue 与看板由统筹者推进：DoD 满足且实机验证过的 issue，留言写结果与证据后关掉；只剩 Windows 美术的，留言写清要做什么并移交（铁律 15）。

---

## 5. 四层检查与验收矩阵

### 5.1 四层

| 层 | 内容 | 命令 / 做法 | 在哪做 |
|---|---|---|---|
| L1 静态 | `validate_mod`、`loc_audit`、`modifier_lint`、`lua_lint`；`python3 tools/term_check.py`；集成轮之后对仓库里的 `.civ6proj` 跑 `python3 tools/gen_civ6proj.py --check` | 对做法甲生成的 `$D` 与部署出来的目录各跑一次（ModBuddy 的 `.modinfo` 是构建时生成的）：`python3 vendor/civ6-modding-suite/scripts/check/validate_mod.py $D`，`loc_audit.py $D`，`modifier_lint.py $D`，`lua_lint.py $D` | 盒子 |
| L2 数据库副本与桩 | `db_load_test`（外键、唯一约束、语句错误）；LuaJIT 桩测试 | `python3 vendor/civ6-modding-suite/scripts/check/db_load_test.py <.civ6proj 或 $D> --prefix TALRONDE`，联动与英雄动作在缓存库没有对方 mod 内容时用 `--skip <action id>` 跳过，并在装了对方 mod 的缓存上另跑一遍；`luajit tests/run_tests.lua`（含 `skeleton_tests.lua`） | 盒子 |
| L3 小场景实机 | 探针与单项验收：新开局、`GameCore_Tuner` 与 `InGame` 读数、调试端口造局面；记录游戏版本、mod 组合、存档、`Lua.log` 行与截图 | 做法甲或乙（§0.4）；UI 位置、弹窗用截图，其余以日志为准 | 盒子 |
| L4 完整经营 | ① Phase 1 集成：神难度、标准速度、盘古、小地图，塔尔隆德与 AI 对照，用套件 `balance_run.py`（标准开局：神难度、标准速度、泛大陆）或手动 180 回合，读人口曲线（T23）、宜居度供给（T5）、分部数与保管金占比（T9）、成年礼战斗（T11）。② Phase 2 集成：三位领袖各一局。③ 终局集成：与塞西尔、提丰、白银（`SilverTest` 分组）、英雄模式同开，联动态度与问候；多人联机盒子测不了（T54） | 同上 | 盒子；联机在 Windows |

没有实机日志就标「未测」，不得把桩测试或数学脚本通过当作实机通过。除标明例外（时代测试，§0.3）外，平衡实机一律神难度、标准速度、盘古。

### 5.2 T 编号

T1–T16 是 balance-analysis.md §7 的测试点，编号不变；T17 起是本计划的验收项。层：S = L1 静态，D = L2 数据库与桩，R = L3 实机，B = L4 完整经营。

| 编号 | 场景 | 通过标准 | 包 | 层 |
|---|---|---|---|---|
| T1 | 停长叠加后的总修正（X1） | 挂 `−GROWTH_STOP_PCT` 后，欣喜若狂加最坏叠加的城每个状态总修正为 0，连续 5 回合；否则启用方案 b | #71 | R |
| T2 | 首次掉人口的回合（备选机制，balance-analysis.md §2.4） | 多组（存粮、缺口）误差不超过 1 回合；只在启用备选回落时测 | #71 | R |
| T3 | 超出 cap 撤补粮（备选机制） | 人口 cap + 3 的城按 §2.4 序列回落并稳定；只在启用备选时测 | #71 | R |
| T4 | 负食物与忠诚度 | 同一城余粮正负切换，读每回合忠诚度差 | #71 | R |
| T5 | 宜居度供给的实际取值 | 参考打法每城宜居度接近 balance-analysis.md §3.2 的表；偏差大时按 §3.6 重标 | #72 | B |
| T6 | `RegionalRange` 对宜居度类效果（X6） | 范围内相邻城的宜居度来源出现该建筑效果 | #72 | R |
| T7 | 巨作账本（X4） | 卖出、移动一件巨作后账本件数变化；表存读档后仍在 | #72 | R |
| T8 | LaunchBar 账本入口（X5） | 按钮出现在宗教、巨作之后，面板可开，不覆盖官方文件，与其它 mod 的顶栏改动共存 | #72 | R |
| T9 | 分部份额上限 | 第 120 回合已建分部数不超过 balance-analysis.md §4.4 的上限 | #72 | B |
| T10 | 增效剂与 Boss 战力 | Boss 与增效剂龙的战力差为正；伤害读 `SimulateAttackVersus`，与 F7 相差不超过 1 点 | #73、#74 | R |
| T11 | 分波节奏与兵力 | `D_min` 条龙胜率不低于 90%（自动对局重复 20 次） | #74 | B |
| T12 | 献祭回报 | 献祭 N 枚后读终局生产力与科研加成，与 `SACRIFICE_*` 一致 | #74 | R |
| T13 | 放贷与违约 | 正常到期核销；违约后外交态度与战斗力加成生效 | #75 | R |
| T14 | 赫拉戈尔人口科研 | 科研产出随人口台阶变化，封顶 `HERAGOR_SCI_CAP` | #76 | R |
| T15 | 恩雅旅游 | UI 态读旅游，与 balance-analysis.md §5.8 比较量级；Gameplay 只挂修正 | #77 | R |
| T16 | 祭典脉冲与压力修正（X14） | 脉冲前后压力差 = `FESTIVAL_PULSE`；修正后邻城流入增量约 `F × p%` | #78 | R |
| T17 | 文档与登记 | `ids.md`、`impl-plan.md` 存在；series-map.md §1 有塔尔隆德列；`gen_civ6proj.py --check` 输出 up to date；ids.md 文件归属与工程里的文件一致 | #70 | S |
| T18 | ID 前缀 | `skeleton_tests.lua` 扫描 SQL 里每个含 `TSOD` 的标识符都含 `TALRONDE`；XLP 与图集名含 `TsoDTL` / `TSOD_TALRONDE` | #70 | D |
| T19 | 骨架冒烟 | `validate_mod` 0 错；`db_load_test --prefix TALRONDE` 零语句错误、零外键与唯一约束违例 | #70 | S、D |
| T20 | 静态五件套 | `validate_mod` 0 错、`loc_audit` 通过（中英 tag 数一致）、`modifier_lint` 0 错、`lua_lint` 0 错、`db_load_test` 零语句错误零外键违例；`term_check.py` 无冲突；每包交付与每个集成轮各跑一次 | 全部 | S、D |
| T21 | 龙卵底座桩测试 `eggs_tests.lua` | 保底产卵速度缩放；溢出累积满 `H_HATCH` 得卵；认领扣库存并加人口，失败不扣；读档幂等；AI 自动分配与玩家开关；`RITE_STATE = 1` 时全部来源暂停 | #71 | D |
| T22 | 雪地不饿死 | 纯雪地 0 粮城认领多枚龙卵后连续多回合人口不降；占领的肥沃城人口不降；余粮不小于市中心食物 | #71 | R |
| T23 | AI 塔尔隆德人口曲线 | 人口随回合成长，第 41、81、120、180 回合对 AI 中位数的比落在 balance-analysis.md §6.1 的目标带 | #71 | B |
| T24 | 认领按钮与自动分配开关 | 库存 ≥ 1 才可点；点后库存 −1、人口 +1；开关、库存、进度存读档后一致（回主菜单读档） | #71 | R |
| T25 | 城名池（X3） | 城名按 ids.md §7.1 的顺序取用；耗尽后的行为已记录 | #71 | R |
| T26 | 欣喜若狂标记（X2） | 标记与 `GetHappiness` 一致；读标记的修正在 UI 可见 | #71 | R |
| T27 | 分部底座桩测试 `mithril_tests.lua`、`ledger_ui_tests.lua` | 份额增减；同城限 1 家；固定保管费（分档、无上限、无乘积倍率）；建分部优先复制塔尔隆德未拥有的奢侈品；宣战暂停、停战恢复、城毁与被占领注销返还；读档持久化；`RITE_STATE = 1` 暂停；`SYNC_LEDGER` 处理器的校验 | #72 | D |
| T28 | 隐藏资源不泄漏（X7） | 外交交易界面双方看不到份额资源与（按 X7 结论）复制的奢侈品；AI 不索要 | #72 | R |
| T29 | 宝库与竞技场替换 | 秘银宝库半价、「货币」解锁、可建雪地冻土、每座 +1 份额；极限竞技场替换竞技场；与娱乐中心的相邻加成 | #72 | R |
| T30 | 开设分部 | 龙使在外国奇观或巨作大城开分部：收金等于公式、复制 1 份奢侈品、每城限 1、份额 −1、扣 `C_BRANCH_OPEN`（#73 并入后用真实龙使） | #72 | R |
| T31 | 账本窗口 | 窗口可开，显示分部清单、保管金、份额、龙卵库存与孵化进度、增效剂冷却；只对塔尔隆德玩家显示 | #72 | R |
| T32 | 龙使与增效剂桩测试 `dragon_tests.lua` | 双形态切换；移动力扣除；非交战外国领土禁切龙形；经验与血量保留；增效剂扣金、时长、冷却、新单位补挂、读档恢复 | #73 | D |
| T33 | 人形入外国 | 人形和平进入外国开分部，不被当军团驱逐 | #73 | R |
| T34 | 龙形参战与增效剂 | 切龙形后正常参战；注入后全国龙形态单位面板与战斗预览加成生效，战力 = 基准 + `CS_DRAGON_DELTA` + `STIM_CS`；到期撤掉 | #73 | R |
| T35 | 形态切换继承（X8） | 血量、剩余移动力、经验、晋升、`FORM_*` 的继承结果已记录 | #73 | R |
| T36 | 成年礼桩测试 `rite_tests.lua` | 献祭结算；熄灯冻结与解冻；分波计数；Boss 永不自行消失；击杀终阶段触发终局爆发与历史时刻；读档不重复刷怪；恩雅被拒 | #74 | D |
| T37 | 怪群阵营与免疫（X9、X10） | 怪群与 Boss 免疫使徒招降与反蛮族政策卡；无自由城忠诚度异常；对全部文明敌对，可被其他文明与城邦攻击 | #74 | R |
| T38 | 历史时刻与通知 | 启动弹出「授权指令」剧情弹窗与槽 8 通知；击杀 Boss 后的下一回合开头弹出「临别叮嘱」剧情弹窗与槽 9 通知；各 +4 时代得分；载入画面与百科的特色列表里没有这两项；文案与插图槽位正确（盒子阶段插图是占位） | #74 | R |
| T39 | 熄灯与读档 | `RITE_STATE = 1` 期间龙卵来源、分部收益、溢出转化暂停；击杀后恢复；Boss 跨多回合不消失；读档不重复刷怪 | #74 | R |
| T40 | 安达尔桩测试 `andar_tests.lua` | 放贷交易识别；信用利差发放；宣战违约触发全额追讨与掠夺返金；正常到期核销；读档账本恢复 | #75 | D |
| T41 | 安达尔的区域购买与能见度 | 数据里没有任何伟人购买相关修正；金币买区域在秘银宝库城生效；分部外交能见度 +1 生效 | #75 | S、R |
| T42 | 放贷与追讨（X11） | 向 AI 放贷后宣战违约，追讨战力与违约金正确 | #75 | R |
| T43 | 赫拉戈尔桩测试 `heragor_tests.lua` | 人口积累层数计算；成年礼完成瞬间触发火箭发射且幂等；太空生产力乘数同步与读档恢复 | #76 | D |
| T44 | 火箭与太空乘数（X12） | 成年礼完成瞬间全图迷雾揭开；科技胜利面板地球卫星阶段点亮；后续太空项目吃满乘数并可达成科技胜利 | #76 | R |
| T45 | 恩雅桩测试 `enya_tests.lua` | 恩雅无法开启成年礼；大屏障领土回血与战力；溢出宜居度与分部旅游结算 | #77 | D |
| T46 | 恩雅实机 | 项目栏不出现成年礼；雪地冻土产出与魅力生效；不签开放边界、不连商路，仅凭极北建设与海外分部旅游即可推进 | #77 | R |
| T47 | 信条桩测试 `belief_tests.lua` | 项目完成释放范围压力脉冲；欣喜若狂判定；非信教城不触发 | #78 | D |
| T48 | 信条实机（X13、X14） | 任意文明创教可选；选后符合条件的城市项目栏出现「神圣祭典」；完成后周边城市压力上涨；塔尔隆德配合高宜居与极限竞技场可跑通无使徒宗教打法 | #78 | R |
| T49 | 英雄模式双配置 | 未开英雄模式与开启英雄模式两种配置下 `db_load_test` 与静态检查全绿 | #79 | S、D |
| T50 | 梅丽塔桩测试 `heroes_tests.lua` | 形态切换；特技扣充能；寿命到期双遗物掉落；下时代信仰召回 | #79 | D |
| T51 | 梅丽塔实机（X15） | 英雄模式中发现、召唤、切换、放特技、遗物掉落正常；弹窗与旗帜结论已记录；未开英雄模式零副作用（`Lua.log`、`Database.log` 无本 mod 错误） | #79 | R |
| T52 | 美术实机渲染 | 三领袖立绘与头像居中无脏边；国徽配色在战略地图清晰可辨；纯血巨龙模型与 `456×332` 历史时刻插图无红感叹号与空白图 | #80 | R（Windows） |
| T53 | 构建与发售源 | `build_mod.py` 构建、`validate_mod`、`check_release_sources.py` 全绿；`docs/icon-prompts.md` 存在 | #80 | S（Windows） |
| T54 | 多人同步与热座 | 盒子测不了；以 `lua_lint` 的联机提示与代码审查（无本地随机、规则在 Gameplay）代替，联机补测留给 Windows 与 Dylan；标「未测，盒子不可测」 | 全部 | — |

### 5.3 DoD 对照

| issue | DoD 条目 | T 编号 |
|---|---|---|
| #70 | `ids.md` 与 `impl-plan.md` 完整建档 | T17 |
| #70 | 所有自建 ID、Requirement、RequirementSet、XLP / Atlas 带前缀 | T18 |
| #70 | 骨架包通过 `validate_mod` / `db_load_test` 冒烟 | T19 |
| #70 | `docs/series-map.md` 已同步登记新 mod 行 | T17 |
| #71 | 五件静态检查全绿 | T20 |
| #71 | 桩测试覆盖保底产卵速度缩放、溢出累积、认领扣库存、读档幂等、AI 自动分配 | T21 |
| #71 | 实机：纯雪地 0 粮城认领多枚后稳定不饿死 | T22 |
| #71 | 实机：肥沃城不异常自然爆人 | T1 |
| #71 | 实机：AI 塔尔隆德人口随回合成长 | T23 |
| #71 | 认领按钮、自动分配开关、存读档一致（issue 正文的按钮与自动分配要求） | T24 |
| #71 | 城名池耗尽行为（#68 的测试中项，Phase 1 实测）；欣喜若狂标记（#78 的前置） | T25、T26 |
| #72 | 五件静态检查全绿 | T20 |
| #72 | 交易界面看不到份额等隐藏资源，AI 不索要 | T28 |
| #72 | 桩测试覆盖份额增减、同城限 1 家、固定保管费、优先复制未拥有奢侈品、宣战与城毁处理、读档持久化 | T27 |
| #72 | 实机：宝库半价与竞技场替换正常 | T29 |
| #72 | 实机：外国奇观或巨作大城开分部收金并复制奢侈品 | T30 |
| #72 | 实机：账本正常打开（顶部菜单入口） | T31、T8 |
| #72 | 保管费统计与辐射的实证 | T7、T6；T5、T9 在集成轮 |
| #73 | 五件静态检查全绿 | T20 |
| #73 | 桩测试覆盖双形态切换、移动力扣除、外国领土禁切、经验与血量保留、增效剂扣金、时长、冷却与读档恢复 | T32 |
| #73 | 实机：人形可和平进入外国开分部且不被驱逐 | T33 |
| #73 | 实机：切龙形后参战；注入增效剂后面板与战斗预览加成生效 | T34 |
| #73 | 形态切换继承（测试中项） | T35；T10 |
| #74 | 五件静态检查全绿 | T20 |
| #74 | 桩测试覆盖献祭结算、熄灯冻结解冻、分波计数、Boss 永不自行消失、击杀触发终局 Buff 与历史时刻、读档不重复刷怪 | T36 |
| #74 | 实机：Boss 免疫使徒招降与反蛮族卡；无自由城忠诚度异常 | T37 |
| #74 | 实机：击杀后弹出成年礼历史时刻并解除熄灯 | T38、T39 |
| #74 | 分波与兵力、献祭回报的模型复测 | T11、T12、T10 |
| #75 | 五件静态检查全绿 | T20 |
| #75 | 桩测试覆盖放贷识别、利差发放、违约追讨与掠夺返金、正常到期核销、读档账本恢复 | T40 |
| #75 | 实机：无伟人购买加成；金币买区域；分部外交能见度 | T41 |
| #75 | 实机：向 AI 放贷后宣战违约正确触发追讨 | T42、T13 |
| #76 | 技术预研结论写入 `docs/notes.md`（回报给出，统筹者并入） | T44 |
| #76 | 五件静态检查全绿 | T20 |
| #76 | 桩测试覆盖人口积累层数、成年礼完成触发火箭发射、乘数同步与读档恢复 | T43 |
| #76 | 实机：迷雾揭开、卫星阶段点亮、后续太空项目吃满乘数 | T44、T14 |
| #77 | 五件静态检查全绿 | T20 |
| #77 | 桩测试覆盖恩雅无法开启成年礼、大屏障回血与防卫、溢出宜居度与分部文化输出结算 | T45 |
| #77 | 实机：项目栏无成年礼；雪地产出与魅力；不开边仅凭分部推进文化 | T46、T15 |
| #78 | 作用域结论写入 `docs/notes.md`（回报给出，统筹者并入） | T48 |
| #78 | 五件静态检查全绿 | T20 |
| #78 | 桩测试覆盖脉冲释放、欣喜若狂判定、非信教城不触发 | T47 |
| #78 | 实机：任意文明创教可选；项目栏出现；完成后压力上涨；塔尔隆德无使徒打法 | T48、T16 |
| #79 | 两种配置下 `db_load_test` 与静态检查全绿 | T49 |
| #79 | 桩测试覆盖形态切换、特技扣充能、寿命到期双遗物掉落与下时代召回 | T50 |
| #79 | 实机：发现、召唤、切换、放技能、遗物掉落；未开英雄模式零副作用 | T51 |
| #80 | `docs/icon-prompts.md` 出图规格书 | T53 |
| #80 | 立绘与头像居中无脏边；国徽配色清晰可辨 | T52 |
| #80 | 纯血巨龙模型与历史时刻插图正确渲染 | T52 |
| #80 | `build_mod.py` 构建与 `validate_mod`、`check_release_sources.py` 全绿 | T53 |

---

## 6. 证据索引

### 6.1 本 mod 的实机证据（test-log 第 1 轮，`research/probe-results.json` 的 `conclusions` 键）

环境：风云变幻、标准速度、版本 1.0.12.74、Linux Proton 盒子、探针 mod `TSODTalrondeProbe`（`tests/probe_harness/`）。原始日志在 `docs/evidence/`（不入库）。

| 编号 | 结论 | 支持什么 | 不能证明 |
|---|---|---|---|
| P0 | Gameplay（`GameCore_Tuner`）有 `GetAmenities`、`GetHappiness`、`GetFoodSurplus`、`ChangePopulation`、`AttachModifierByID`、`AddReligiousPressure`、`SimulateAttackVersus`、`InitUnit`、`Game` 属性等；没有 `GetAmenitiesNeeded`、`GetGrowthThreshold`、`GetFood`、增长修正读取方法、巨作槽位读取、旅游读取；UI（`InGame`）都有 | §2.6 账本走 UI；欣喜若狂用 Gameplay 的 `GetHappiness`；X1 在 UI 读增长修正 | 未列出的方法的存在性 |
| P1_growth_threshold | 增长门槛 `floor(15 + 8(n−1) + (n−1)^1.5)`，每人口耗 2 粮 | balance-analysis.md E1、E2、F1、F2 | 其他游戏速度的门槛 |
| P1_starvation | 粮库为 0 或耗尽且余粮为负，下一回合人口 −1，粮库重置为新人口门槛加余粮 | F3、E3；只因负食物掉人口 | 忠诚度的负食物效应（与 P3 一对读数不一致，T4 复测） |
| P2_stacking | 增长修正逐层相加，挂载后下一回合生效；总修正 = 住房档 × (1 + 各修正之和) | F4、E5；X1 的叠加口径 | 官方各增长来源在塔尔隆德城上的真实叠加 |
| P2_ecstatic_with_stop | 欣喜若狂的增长修正加停长修正，总修正不是 0 而是小的正值 | `GROWTH_STOP_PCT` 须按各叠加状态取值（balance-analysis.md §2.2） | 取定值后的各叠加状态（X1） |
| P2_housing_and_happiness_modifiers | 住房档与心情增长修正取值；显示的余粮是毛值 | F5、E4 | — |
| P3_food_per_pop | 每人口 +2 粮的玩家级修正生效，存读档后保持 | `FOOD_PER_POP` 可行；E8 | 作为文明特性挂载后的表现（T22） |
| P3_over_housing_negative_food | 超住房与宜居度缺口本身不掉人口；只有负余粮掉人口 | 认领不检查住房；备选回落机制（§2.4） | 备选机制的实机序列（T2、T3） |
| P4_amenities | 宜居度需求 = ⌈人口/2⌉；缺口 0 为 CONTENT，1–2 DISPLEASED，3–4 UNHAPPY，5 起 UNREST | F6、E6；溢出点公式的需求自算 | 有其他需求来源时的偏差（X2、T5） |
| P5_pressure | `AddReligiousPressure` 的量直接加到该城该宗教压力，与自然压力同量纲；压力修正只放大源城自己的输出 | F8；D4 只加强度 | 10 格内外与跨国的差别（test-log 第 1 轮「没测到」） |
| P6_damage | `SimulateAttackVersus` 无随机，约 `30·exp(ΔCS/24.4)` | F7、E7；T10 | 随机项（模型里保留作保守情形） |
| not_tested（P7） | 纪律政策与「异教徒转化」对自由城的作用未测 | X10 的起点 | — |
| baseline-180 | 神难度、标准速度、盘古、小地图 180 回合，5 个 AI 的逐玩家读数（第 1/23/41/60/81/100/120/140/160/180 回合）与第 81/120/180 回合存档快照 | balance-analysis.md §3 的人口曲线基线、§4 的收入基线 | 塔尔隆德自己的数据（T5、T23） |
| 操作坑 | 游戏内读档卡死；外交初见与尤里卡弹窗卡回合；玩家城没有生产队列时回合被挡 | §0.3 | — |

### 6.2 系列与官方先例（不等于本 mod 已生效）

| 编号 | 出处 | 内容 | 用在 |
|---|---|---|---|
| S1 | 白银 test-log 第三十六至三十八轮 | 单位类型互换继承数值、杀旧建新、攻击次数与经验没有设置接口、停放英雄 | X8、X15、§3.3 |
| S2 | 套件 `domains/ui/screens/reports-list-entry.md` | 报告列表入口的 `LookUpControl` + `ChangeParent` 做法已实机验证；LaunchBar 版没有验证 | X5（ids.md §5.4 的评估） |
| S3 | 套件 `domains/ui/unit-panel-button.md`；`mods/silver-empire/src/UI/TsoDSE_Actions.lua` | 不覆盖官方文件的单位按钮 | WP1、WP2、WP3 的 UI |
| S4 | 套件 `domains/content/projects/resource-gate.md` | `RESOURCECLASS_ARTIFACT` 不出现在交易、顶栏与报告页（实机验证） | §2.1 第 7 条、X7 |
| S5 | 官方 `Base/Assets/UI/Popups/EventPopup.lua` | `EventPopupData` 行加 `EVENT_POPUP_REQUEST`；场景 mod 的 Gameplay 脚本同样调用 | §3.4 |
| S6 | 套件 `domains/build/triage/update-database-error-scope.md` | 外键在所有 action 加载完后校验，坏外键让整局起不来；同一 action 内文件按文件名序 | §2.1 第 8 条、§1.2 |
| S7 | 套件 `domains/ui/screens/hero-portrait-table.md`、`hide-unit-flag.md`；`domains/text/diplomacy/pair-greeting.md` | 英雄肖像表局部表、旗帜隐藏、联动问候的显示做法 | X15、§2.9 |
| S8 | balance-analysis.md §3.5 | 官方 Colosseum：`Entertainment` 2、`RegionalRange` 6；官方竞技场 `RegionalRange = 0` | X6、`R_ARENA` |
| S9 | 白银 #41、#45、#52、#53、#58 的踩坑记录（见 master §8、§9.2） | 能见度 `SetVisibilityOn`、旅游位账本、英雄彩蛋、移动力约束、隐藏资源防交易泄漏 | WP5、WP7、WP9 |
| S10 | balance-analysis.md E1–E9、F1–F8 | 模型对实机读数的核对（E5 误差来自 1/64 取整，E7 全部差 1 点） | §2.7、T10 |
| S11 | 套件 `domains/modifier/cases/relic-grant-pool.md`、`domains/ui/screens/relic-icon-index.md`（`2c176bc`） | 遗物发放不能点名；非数字遗物类型在巨作总览与展示弹窗里报错。加性通配只能拦住总览的图标函数，拦不住展示弹窗里的遗物分支 | #84 |

---

## 7. 派发模板

子代理看不到对话历史，所以每份简报都自带下面的固定附录。角色按铁律 16：写文件与桩测试的包派 `coder`（sonnet，xhigh）；实机探针与验收派 `tester`（sonnet，medium）；方案类（如 X8 的路线选择、X12 的选型）先派 `planner`（opus，xhigh）。一两步的小事由统筹者自己做。

### 7.1 写文件的包（coder）

```text
任务：负责《黎明之剑》塔尔隆德 mod 的工作包 <WPn · #nn：名称>。
仓库：<仓库路径>（Linux 盒子上是 $TSOD_WORKSPACE/tsod-civ6-series）；mod 根 mods/talronde-empire，下称 M。
必读（只读这些）：M/docs/impl-plan.md 的 §0–§3、§4.3 的 <WPn> 一节与 §5.3 里本 issue 的行；M/docs/master-plan.md 的 <章节>；
  M/docs/ids.md；M/docs/balance-analysis.md 的 <章节> 与 §6 里本包的符号；issue #nn
  （gh issue view <nn> --repo xhw994/tsod-civ6-series --json title,body,comments -q '.title,.body,(.comments[].body)'；不带 --json 会报错）。
独占文件：<清单，逐项照 impl-plan §4.3>。不要创建或修改清单以外的任何文件，尤其不要碰 .civ6proj、docs/*、tools/*、
  tests/stub_engine.lua、tests/run_tests.lua、tests/skeleton_tests.lua、Core/TsoDTL_Leader_*.sql、Core/TsoDTL_Config.sql、
  Texts/TsoDTL_Text_LeaderTrait.sql、vendor/civ6-modding-suite。
前置已并入：<前置包与提交号>。
做法：用 civ6-modding 技能（及子技能 <…>）；标识符写之前先用查询脚本核实，照官方先例抄；数值只取 balance-analysis.md §6 的符号，
  每个符号集中在一处，回报时列「符号 → 文件:位置」；第一步先做 impl-plan §4.3 本包的最小探针（X<n>），再写正式文件。
完成：对自己的文件跑 L1、L2（validate_mod / loc_audit / modifier_lint / lua_lint / db_load_test --prefix TALRONDE、luajit tests/run_tests.lua），
  对应 impl-plan §5.3 里本 issue 的每个 T 编号；提交（见下）。
回报（不贴代码全文）：1 文件清单与各自的工程动作；2 用到的 ID，标出 ids.md 没有的（新 ID、LOC tag、属性键、英文专名）；
  3 静态检查与桩测试结果；4 需实证项与进游戏的测试步骤；5 与 master plan、impl-plan 的出入及原因；6 需要 Dylan 定的取舍；7 提交号。

本系列规矩（每份简报照抄）
- 铁律摘要：1 提交后直接推送，只提交自己改的文件，上传工坊要用户明说；2 文字文档入库，截图、日志、数据库、会话记录不进；
  3 实测记录由统筹者写进 test-log，不问用户「以前生效过没有」，先查记录与 git；4 不擅自降级设计，难做就继续想办法，要降级先问；
  5 不复活被否掉的名字与方案，动笔前查 test-log 决定表与 master-plan §14；6 一个领袖能力只有一个名字，子概念进百科；
  7 效果文本不用第二人称、不写介绍；8 台词与百科是依据原著的原创改写，出处标到章，原句须逐字核对；
  9 中文用官方译法，英文专名照 ids.md §6；10 代码注释英文，说明最多 2 行、坑最多 3 行，长依据写进回报；
  11 最终美术由用户生图；12 发布文案照塞西尔三份 README 版式；13 新内容在本仓库，图片与小说不进 Git；
  14 实机验证过的结论要有知识卡（统筹者补）；15 issue 与看板由统筹者推进；16 分工走 planner / coder / tester，同一时间只开一局游戏。
- 盒子限制：同一时刻只有一局游戏（开游戏前 ps -eo comm | grep CivilizationVI，有进程就不开）；联机测不了；Steam 保持离线；
  游戏内读档会卡死，要回主菜单再读；只写 Mods/TSODTalrondeEmpire/ 这一个目录，测完清理；只有 python3，没有 python 与 sqlite3 命令行；
  新文件进游戏的做法见 impl-plan §0.4。
- 不用 ReplaceUIScript；UI 入口一律 AddUserInterfaces + ContextPtr:LookUpControl + ChangeParent，LookUpControl 判空。
- 所有自建数据库标识符都含 TALRONDE（类型、特性、修正、需求、需求组、颜色、城名、LOC tag、属性键、harness 里的 ID 也一样）。
- 脚本之间不跨文件调函数，别包状态读属性；规则只写在 Gameplay，UI 只显示与请求。
- 禁止项：金币买龙卵、伟人购买、地底武器库、保管费乘积倍率、Boss 限时撤退、单龙机械植入体、建筑 3D 光罩；
  误收红线：瓦伦迪安·金谷不是龙族，龙骑兵-I 型不是龙族造物。
- 提交：英文提交信息，前缀 feat(talronde): / docs(talronde): / chore(talronde):，带 issue 号，末尾一行
  Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>；只 git add 独占清单里的文件，禁止 git add -A 与 git add .，
  禁止暂存 vendor/civ6-modding-suite；push 前 git pull --rebase，冲突落在别人文件上就停下报告。
- 结果与 issue：实测结果写进回报（已测选项、实测结果、推荐、章节索引），由统筹者核对后贴到归属 issue；每题只挂一处；
  未实测的项不当待决问题提出；命名与文案类才直接列为请 Dylan 定。
- 不碰美术、不上传工坊、不覆盖官方文件、不往 Mods 目录写东西（除非简报明说）。
```

### 7.2 实机探针与验收（tester）

```text
任务：对塔尔隆德 mod 的 <WPn · #nn> 做实机探针 / 验收：<X 编号与 T 编号清单>。
必读：M/docs/impl-plan.md 的 §0.3、§0.4、§4.4 里本项的行、§5.2 里对应的 T 编号；M/docs/test-log.md 的决定表；M/tests/probes/ 里的范例。
被测内容：<提交号；做法甲或乙；harness 目录>。
做法：先 ps 确认没有游戏在跑；按 §0.4 部署；新开局（神难度、标准速度、盘古，除非本项另有说明）；用调试端口造局面；
  每个判定点先加 debug 日志再读 Lua.log，测完删掉日志代码；UI 位置与弹窗才用截图。
结果：立刻摘 Lua.log 原文行（下次启动就被覆盖），写进回报：做了什么、没测到什么、结果、日志行、操作坑；
  已测选项 + 实测结果 + 推荐 + 章节索引，不替 Dylan 做取舍；回报里的每个结论标明证据级别（实机 / 桩 / 先例）。
清理：关游戏；删自己产生的存档、自动存档、Mods/TSODTalrondeEmpire/（或 harness 目录）、临时目录；devbox_modgroup.py 不带 --also 重建分组；改过的 TutorialLevel 改回。
规矩：同上「本系列规矩」全部适用；测试不改包里的源文件，需要改的写进回报交给统筹者。
```
