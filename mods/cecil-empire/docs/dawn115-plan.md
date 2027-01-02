# 115 号工程：尘世黎明号（#82）设计与验证清单

## 1. 实现范围（零新增 `.civ6proj` 文件）

全部内容直接并入既有戈尔贡文件，Windows `[Win] #83` 无需额外登记工程条目：

| 文件 | 内容 |
|---|---|
| `src/Core/TsoDCE_Units.sql` | 填充 `ABILITY_TSOD_CE_GORGON_DAWN_LINKED` 文案并挂 `MODIFIER_PLAYER_UNIT_GRANT_AIR_SLOTS`（`Amount=1`，变体乙）；新增 `ABILITY_TSOD_CE_GORGON_FLEET_STR_0..2`（`Inactive=1`，`CLASS_AIRCRAFT` / `CLASS_SIEGE`，+1/+2/+4 战斗力） |
| `src/Core/TsoDCE_GorgonAccounting.sql` | `PROJECT_TSOD_CE_DAWN_115`（一次性 `MaxPlayerInstances=1`，`PrereqTech=NULL`，`UnlocksFromEffect=1`，`PrereqDistrict=DISTRICT_CITY_CENTER`，造价 `1200`），由 `TRAIT_UNIT_TSOD_GORGON_PLATFORM` + `TECH_ROCKETRY` 解锁，完成奖 `+30` 外交支持；`TSOD_CE_GORGON_FLEET_0..3` 对**全部城市**提供 `MODIFIER_PLAYER_CITIES_ADJUST_SPACE_RACE_PROJECTS_PRODUCTION`（`5/10/20/40%`） |
| `src/Scripts/TsoDCE_Gorgon.lua` | 监听 `Events.CityProjectCompleted`，幂等写 `TSOD_CE_GORGON_DAWN=1`、发 `+4` 时代分（`Game.GetEras():ChangePlayerEraScore`）、人类玩家发 `USER_DEFINED_5` 通知、全城写 `FLEET_0..3`、维护 `TSOD_CE_GORGON_FLEET_LIST` 与空军/攻城 `SyncFleetBuffs` |
| `src/UI/TsoDCE_GorgonModal.xml` / `.lua` | 点亮 `DawnBar` 状态栏（`DawnBarText` 显示编队 `N / 12`、半径、代耕率、载机槽、太空项目 `%`、空军与攻城战斗力；`DawnFleetList` 显示在役编队模块与坐标） |
| `src/Texts/TsoDCE_GorgonTexts.sql` | 中英文文本（项目、能力、战斗预览、通知、状态栏） |
| `tests/dawn115_tests.lua` | 专项 LuaJIT 桩测试 |

## 2. 数值默认值（集中易调，均为占位初值）

- 项目造价：`1200`（原子能时代，介于曼哈顿计划 `1000` 与登月 `1500` 之间），前置科技 `TECH_ROCKETRY`（火箭技术），任意塞西尔城市可造。
- 完成一次性奖励：`+4` 时代分、`+30` 外交支持。
- 编队联动（上限 `12` 座在役戈尔贡）：
  - 每座 `+5%` 全城太空竞赛项目生产力（满编 `+60%`）。
  - 每 2 座 `+1` 己方空军与攻城单位战斗力（`floor(min(N, 12)/2)`，满编 `+6`）。
  - 全帝国现役与新造戈尔贡 `+1` 飞机容量（`1 → 2`）、后勤增产扫描半径 `R=1 → 2`（作战火控与防守基建的光环恒为 2 格，#92）、无人改良代耕率 `75% → 100%`。

## 3. 设计取舍说明

- **历史时刻未采用假 `TraitType` 建筑载体**：套用 `moment-from-script.md` 的建筑载体会在高文读取界面与百科里多出一行「特色建筑」，因此先用 `Game.GetEras():ChangePlayerEraScore(iPlayer, 4)` + `USER_DEFINED_5` 通知实现时代分与提示，界面保持干净。若 Dylan 需要上时间线插图，再单独决定是否加建筑载体。
- **空军与攻城战斗力采用脚本开关二进制能力位（`FLEET_STR_0..2`）**：复用 `#81` R1c 实机已验证攻守双生效的机制，避免静态地块属性只读守方格的坑。

## 4. 实机验证清单（等 `talronde` 在 `#81` 写「窗口已释放」后执行）

1. `PROJECT_TSOD_CE_DAWN_115` 在研究 `TECH_ROCKETRY` 前不可造、研究后塞西尔可造且不出现在他国科技树；完成后不可再造（`MaxPlayerInstances=1`）。
2. 完成项目后：`TSOD_CE_GORGON_DAWN=1`、时代分 `+4`、外交支持 `+30`、收到 `USER_DEFINED_5` 通知。
3. 现役与新造戈尔贡 `AirSlots` `1→2`（第二架飞机可真实 `REBASE` 停驻）。
4. 后勤增产半径 `R=2`：距离 2 格的无人改良地块按 `100%` 计入所属城市市中心；多台重叠不重复叠加。
5. 全城太空项目生产力加成随在役戈尔贡数量（0–12）正确变化，攻城与空军战斗力随 `floor(N/2)` 攻守生效，失去城市或戈尔贡后正确回落。
6. 模态窗 `DawnBar` 在完成后显示 `N / 12`、各项加成与编队列表，无溢出/裁切（`scrot` 截屏）。
7. 存读档后 `DAWN=1`、载机槽、半径、代耕率、编队加成与状态栏保持一致，重复触发不叠加。
