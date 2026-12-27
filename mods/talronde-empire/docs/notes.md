# 塔尔隆德 · 实现依据笔记

按源文件分节，只记代码里看不出来的依据、引擎限制和取舍。实机读数见 [test-log.md](test-log.md)，ID 见 [ids.md](ids.md)。

## Scripts/TsoDTL_Heragor.lua：火箭发射技术预研（#76）

### 选型

| 路线 | 做法 | 科技胜利面板（test-log 第 9 轮） | 结论 |
|---|---|---|---|
| ① 代理项目 | 不建宇航中心，完成本 mod 的 `PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH` | 不计数：`advProbeLaunch=1`、`advSatellite=0`、`stage1=false` | 不采用 |
| ② 宇航中心 + 官方项目 | 在有宇航中心的城完成 `PROJECT_LAUNCH_EARTH_SATELLITE` | 计数：`advSatellite=1`、`stage1=true`，登月项目可造 | 采用 |

- 官方 `DLC/Expansion2/UI/Replacements/WorldRankings_Expansion2.lua` 的卫星阶段只数 `PROJECT_LAUNCH_EARTH_SATELLITE`（`GetNumProjectsAdvanced`），所以代理项目进不了面板。
- `LAUNCH_ROUTE` 是路线开关，取值 `SPACEPORT`（②）或 `PROXY`（①）。

### 宇航中心落地接口

- 新放一座：`CityBuildQueue:CreateIncompleteDistrict(区域序号, 地块序号, 100)`，放下即完工。第 9 轮 7 局放置全部成功。
- `CityBuildQueue:CreateDistrict` 使游戏进程崩溃（`EXCEPTION_ACCESS_VIOLATION`，`pcall` 接不住，第 9 轮两次）。脚本和探针都不调用它。
- 完工一座在建的宇航中心（**未实机确认**）：逐级尝试，每次检查只走一步，每步调用前后各打一行 `Spaceport step`。两步都不成时等该城自己造完。
  1. 它是当前生产时 `FinishProgress`（官方 `Base/Assets/Scenarios/Tutorial/Tutorial.lua` 的用法）。
  2. 在它所在地块 `CreateIncompleteDistrict(…, 100)`（官方 `Base/Assets/UI/Tuner/TunerCityPanel.lua` 的同一调用）。对已落位未完工的区域会怎样没有读数，崩溃没有排除：崩溃时 Lua.log 末行是这一步的调用前日志。地块由 `city:GetDistricts():GetDistrictLocation` 取（官方 `DLC/BlackDeathScenario/Scripts/BlackDeathScenario.lua` 的用法）。

### 发射链路

现行脚本的整链**未实机确认**：第 9 轮的整链读数来自打过补丁的部署副本。

1. 成年礼完成（`TSOD_TALRONDE_RITE_STATE`=2）后，回合开头、战斗击杀事件、读档和界面请求都进 `TsoDTL_Heragor.lua` 的 `Launch`，各步有玩家属性守卫。
2. 挂揭图修正（`MODIFIER_PLAYER_EXPLORE_ENTIRE_MAP`），缺火箭研究时用 `SetTech` 授予。两项第 9 轮已确认。
3. 选城：有完工宇航中心的城；否则有在建宇航中心的城（首都优先）并完工它；否则放一座（先首都、再其他己方城市；全境没有可建地块时每次发射检查重试）。放新区域的接口已确认，前两种情形**未实机确认**。
4. 城市能开工卫星项目时，Gameplay 把城市和项目写进玩家属性。Gameplay 不能往生产队列里塞项目。
5. 人类玩家由 `UI/TsoDTL_HeragorLaunch.lua` 把项目排到队首（其余项目顺序不变），再用 `EXECUTE_SCRIPT` 请 Gameplay 完成（**未实机确认**，只过桩测试）。AI 赫拉戈尔自己排入（第 9 轮一例）。
6. Gameplay 对队首项目 `FinishProgress`；下一次检查仍在队首时，按游戏速度下的造价 `AddProgress`。两个调用在第 9 轮各有使项目完成的读数，脚本里接连两步的这一分支**未实机确认**。
7. `CityProjectCompleted` 到达后记 `TSOD_TALRONDE_HERAGOR_LAUNCH`=2。官方卫星项目完成时自身也揭开全图（第 9 轮）。

### 未实机确认的其他项

登月之后火星、系外行星项目的接续；非标准游戏速度；发射进行中存读档。

## Core/TsoDTL_Belief.sql 与 Scripts/TsoDTL_Belief.lua：神圣祭典（#78）

### 引擎依据（官方游戏文件与套件知识库）

- 追随者类信条的官方写法：`MODIFIER_ALL_CITIES_ATTACH_MODIFIER` 加 `CITY_FOLLOWS_RELIGION_REQUIREMENTS`，内层挂城市级修正（`Base/Assets/Gameplay/Data/Beliefs.xml`）。
- 项目可用性只有玩家级效果 `EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY`；`Projects` 没有按城的条件列，只有 `PrereqDistrict`、`RequiredBuilding` 等。所以「信教城市可开展」靠脚本授予与撤销的两个隐藏建筑做 `RequiredBuilding`（官方虚空歌者「解锁加 `RequiredBuilding`」同形）。
- `InternalOnly = 1` 让建筑不进生产列表与百科；城市详情的区域建筑列表（`CityPanelOverview.lua`）不看这一列，两个门槛建筑会列在市中心下。计分项里没有建筑数。
- 压力增强用 `MODIFIER_SINGLE_CITY_RELIGION_PRESSURE`，只放大该城自己的对外输出（P5）；「欣喜若狂」读 #71 的地块属性需求组。
- 标记写入范围：只写非塔尔隆德玩家、主流宗教带本信条的城（回合开始、读档、建城、易主、宗教变化时）；停止信奉时写 0 与 0。塔尔隆德城由 `TsoDTL_Eggs.lua` 写。没有任何宗教带本信条时不建任何门槛建筑，只把 `ECSTATIC_BY` 非 0 的非塔尔隆德城清成 0 与 0。
- 脉冲对 `FESTIVAL_RANGE` 内每个存活玩家（主要文明、城邦、自由城市）的城各加一次，含祭典城自己；宗教是祭典城的主流宗教。`AddReligiousPressure` 的第一个参数 8 照官方高棉场景与探针 P5。
- 同城冷却记在城市属性上，只挡脉冲，不挡项目排产。

### 作用域结论（X13 / X14，读数见 test-log 第 16 轮，步骤见 `tests/belief_harness/RUN.txt`）

| 项 | 结论 | 状态 |
|---|---|---|
| `Game.GetReligion():GetReligions()` 在 Gameplay 带 `Beliefs` 列表（脚本认信教城靠它） | 带 | 实机确认 |
| 城市挂载的玩家级解锁修正：创教者与信奉该宗教的非创教外国玩家 | 都到达，含水上乐园项目；改信后建筑门当即撤掉、项目不可排产，转回即恢复 | 实机确认 |
| 欣喜若狂压力增强 | 对外国信奉者城生效；源城对外压力约翻倍（有圣地 2→4，无圣地 1→2） | 实机确认 |
| 脉冲 | 6 格以内（含本城）计入 `FESTIVAL_PULSE` 200，7 格及以外不计；冷却生效，读档后保持 | 实机确认 |
| `GetReligionsInCity`（界面）的压力值 | 缓存值，过回合或信徒变化才刷新 | 实机确认 |
| Gameplay 事件 `BeliefAdded`、`ReligionFounded`、`CityReligionChanged`、`CityReligionFollowersChanged`、`BuildingConstructed`、`CityBuilt`、`CityProjectCompleted` | 触发 | 实机确认 |
| `CityConquered`、`CityTransfered`（攻占与城市转让） | 回合开始的同步兜底 | 未测 |
| 塔尔隆德靠高宜居度与极限竞技场自然达到欣喜若狂 | 标记由 `TsoDTL_Eggs.lua` 写 | 未测 |
| 长局节奏（压力与冷却的强弱） | — | 未测 |
