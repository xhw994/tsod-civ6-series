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

## Compat/TsoDTL_Compat_Heroes.lua：梅丽塔（#79）

实机读数见 [test-log.md](test-log.md) 第 17、20 轮。

- 两种形态是两个单位类型：模型绑在单位类型上。认领过的英雄用脚本杀掉会当场掉史诗遗物，所以切换时只停放、不杀。
- 停放英雄与龙身同为 `FORMATION_CLASS_LAND_COMBAT`，引擎视为非法叠放：同格时龙身不能远程攻击，近战要先挪到别的格。陆军单位设 `Stackable=1` 不改变这一点；带战斗力的辅助编队单位能与军事单位合法同格。
- 近战击杀推进和占城进城不发 `Events.UnitMoved`，带新格的是 `Events.UnitTeleported`（`CityConquered` 触发时攻方还在旧格）。脚本的 `PlaceUnit` 也发 `UnitTeleported`，在当前处理函数返回后才送达，`m_Busy` 挡不住，所以这个事件只认龙身。战死单位从 `OnCombatOccurred` 起坐标是 -9999。
- 龙身是远程晋升类，`Combat` 比 `RangedCombat` 高 5，AI 类型兼有近战与远程。官方 `Base/Assets/UI/Civ6Common.lua` 只在远程或轰炸战力高于近战时右键默认远程攻击，否则带 `ATTACK` 修饰移动（近战）。时代增长：近战改基础战力，单位面板可见；远程是攻击时的战斗力修正，面板只显示基础值。龙身的实机读数还没有（`tests/heroes_harness/RUN.txt` 11 节）。
- 人形成员是官方女性伟大商人中世纪款染紫（`TSOD_MelitaHuman_Member`），成员的战斗参数是 `NoCombat`，远程攻击有没有动作与弹道没有实机确认。
- 脚本 `SetHeroDiscovered` 授予不产生发现通知，塔尔隆德与塞西尔开局不弹梅丽塔的发现弹窗，英雄页里直接是“已发现”。
- 官方弹窗的肖像表和单位旗帜只能替换官方脚本来改。本 mod 没有接替换；`tests/heroes_harness/replace/` 的两份只给探针的 C、D 配置用。
