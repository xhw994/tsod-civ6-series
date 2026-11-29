# 白银帝国 v0.4 机制核验

2026-10-27。对应当前 master plan。已完成本机官方数据定向检索、三份并行研究与数学模型重算；未实现、部署或实机运行白银 mod。旧 mod 与技能库未改。游戏根目录为 `D:/Games/Steam/steamapps/common/Sid Meier's Civilization VI`。

## 1. 数值输入与比较口径

原版地形、森林、园林/避难所、伐木场成长等指定数据保存于 `balance-baseline.json`，来自只读缓存并与官方XML核对；缓存装有其他mod，不能把整个缓存当纯原版。本轮新增样本与出处见三份 `research-*-v0.4.md`。

`tools/balance_model.py` 是当前入口，调用 `balance_model_v0_4.py`；基础工具/遗产枚举复用版本化 `balance_model_v0_3.py`，不会调用旧版写报告的入口。旧版本可复查，但旧入口单独运行会覆盖当前报告，日常复算请用当前入口。

- 白银土地生产16/30/58；末期保留外围伐木场可回到61。58版选择外围自然林地，多文化与信仰。
- 俄罗斯完整核动力圣地为29/39/50；白银4林职业道德24/38/66，6林28/42/70。极光、经典政策、职业道德都计入，不拿裸拉夫拉冒充核动力。
- 文美按每个工作格都满足惊艳与两种邻接：+2文化、+2科技同格叠加。后期核心白银31/文美19＝1.63，7人口城市163/109≈1.50。六项合计只是预算，不是等价价值或胜率。
- 强化改良必须计科技成长、资源与文明效果。加拿大终局冻土矿/伐木场7生产；石圈石头采石场＋鲁尔6生产；煤矿可更高，不能宣称每种生产单项都被白银翻倍。

进一步用高卢平原丘陵煤矿＋匠神＋鲁尔：地块1食物/10生产/1文化/1信仰；单独乘鲁尔城市20%后比较预算15，白银31/15≈2.07。石头采石场＋石圈＋鲁尔，地块2食物/6生产/2金币/2信仰，单独城市20%后13.2，白银约2.35倍。这是对强叠加样本的综合预算，20%不是写进地块的固定值，也未再给白银附同类城市乘数。

匠神+1生产/+1信仰已查 `DLC/Expansion2/Data/Expansion2_Beliefs.xml`，相关参数在665–692行，挂载1108–1112行。鲁尔城市20%及地块+1来自 `Base/Assets/Gameplay/Data/Buildings.xml`；并非30%。

## 2. 文美、保护区与旅游来源

文美官方定义在 `DLC/TeddyRoosevelt/Data/TeddyRoosevelt_Leaders.xml`；文字在同包 `Text/en_US/TeddyRoosevelt_ConfigText.xml`。国家公园城市+1魅力按“城市存在公园”生效一次，不能一园+1无限堆叠。

`Base/Assets/Gameplay/Data/Buildings.xml`：`FILMSTUDIO_ENHANCEDLATETOURISM` 使用 `MODIFIER_SINGLE_CITY_ADJUST_TOURISM_LATE_ERAS`，Modifier=100、MinimumEra=ERA_MODERN。`Base/Assets/Gameplay/Data/Modifiers.xml` 将其映射到 `EFFECT_ADJUST_CITY_TOURISM_LATE_ERAS`、COLLECTION_OWNER。集合只解释效果挂在哪座城市；它不能证明原生Effect内部时代比较的是拥有者还是旅游目标。本模型按双方现代、电影厂已生效计算，具体时代边界仍需实机确认。

原版保护区/园林/避难所无固定旅游来源；它们的地块食物等仍需人口工作。国家公园按园内四格魅力总和旅游，不要求工作。海滨与滑雪场采用魅力旅游，滑雪场官方文本常见的4是普通山脉魅力，非永不变化的固定常数。长城/莫艾/城堡等主要在飞行后文化转旅游；露天博物馆直接旅游可至10。保护地球没有全体改良统一旅游标准。

白银自己的设定明确在保护地球兑现，不能以原版飞行为由拖到飞行。先祖林地新增旅游为邻接合格林地 `Σ 3×max(Appeal,0)`，国家公园等另算；森林文化不会自动转第二份旅游。

## 3. 动态魅力与额外旅游的实现路线

已查 `Plot:GetAppeal` 可在Gameplay/UI使用。登记先祖林地与相邻有效自有林地，使用确定性归属让同格只分配给一个保护区。区域有效地块最多6，但魅力总和并非0–6，不能照抄v0.3的“0–6个固定状态”覆盖全部旅游值。

先做 `EFFECT_ADJUST_DISTRICT_TOURISM_CHANGE` 固定旅游原型。官方有 `MODIFIER_CITY_DISTRICTS_ADJUST_TOURISM_CHANGE` / `MODIFIER_PLAYER_DISTRICTS_ADJUST_TOURISM_CHANGE` 组合。可按城市/区域汇总目标总额，以预定义内部数值载体或可撤销修正表示；每次更新必须移除旧状态，不能重复加到旧数值上。具体载体、上界和UI归属尚待原型，不能在这里宣布可用API直接写任意旅游余额。

至少在所属玩家回合对已登记六邻格重算魅力，以覆盖种树/砍树、保护地球、奇观、总督和周边区域变化；可靠事件再触发即时刷新。并不每回合全图扫描。比较模型把魅力设为4/6/8，未替代实际地图布局验证。

`EFFECT_ADJUST_PLAYER_TOURISM` 的原版用法是百分比，不能拿来发“固定72旅游”。本方案数字是额外固定来源，之后是否以及如何参与各类百分比修正，须与城市旅游面板、每个目标文明的旅游压力一起核实。

## 4. 神圣盟约与境外塔

名称仅“神圣盟约”。公式固定 `F_union + 2A + B`，不再有q=2档；唯一收款人是白银，签约对象/盟友额外领取0。原版联盟互惠规则照常。模型上限标准24、巨大32，指领袖新增支持，并非外交胜利点。

`Plot:GetOwner` 和六邻格枚举足以合并被观察主要文明集合，多塔同国去重。城邦不计。塔保存原建造者身份，不能用当前地块领主替代收款人。

表字段已查：`Improvements.Workable`、`CanBuildOutsideTerritory`、`Removable`、`Capturable`、`OnlyOpenBorders`。没有“OnlyOutside”反向字段，严格境外需建成前Gameplay验证。优先无主陆地；其他外国地块需同时遵守建造/通行许可，不能从单个flag推导任意外国土地可建。塔不认领土地，避免把驻外观察变成本国领土。

保护地球后塔改为每座6文化＋6旅游，均为建造者国家网络收益，不可工作。外交按不同国家去重，文化/旅游按完好塔数。掠夺暂停、修复恢复、拆除注销；后续纳入本国领土仍保留文化旅游，但失去境外外交资格。

首选原生境外改良归属原型；不可靠时在建造者首都用 `EFFECT_ADJUST_CITY_YIELD_CHANGE` 和区域固定旅游效果汇总，物理塔只管理地图存在与观察。滑雪场不可工作但有旅游、吸血鬼城堡有境外首都收益，并不证明本塔在外国领土必定正确收款。迁都、读档、边界转移和移除旧载体要单测。

`PlayerDiplomacy:ChangeFavor` 有Gameplay入口，但直接修改余额可能不会显示原生每回合来源。可以持久记录最后结算回合，配清楚的来源说明；或验证原生持续修正载体。两条不可同时发奖。

## 5. 群星圣殿与自定义动作

三个战力档50/60、70/85、**100/90**，始终移动1、射程2。原版最终核查：现代装甲95近战，导弹巡洋舰75近战/90远程，火箭炮70近战/100轰炸；末日机甲130/120退出标杆。前几者来自Base Units.xml，另遍查官方DLC覆盖及指定缓存最终行；不能把轰炸100写成普通远程100。

原版单位表无玩家唯一数量列。按机械后500基础锤项目、`Projects.MaxPlayerInstances=1` 加持久取得/终结状态控制，每位白银整局一次。

官方黑死病UI `DLC/BlackDeathScenario/UI/Replacements/UnitPanel_BlackDeathScenario.lua` 与Gameplay `Scripts/BlackDeathScenario_UnitCommands.lua` 有自定义命令先例；另 `UI/BlackDeathScenario_PopupHandler.lua` 使用 `UI.RequestPlayerOperation(...EXECUTE_SCRIPT...)`，源码明确说明同步所有客户端。真实按钮优先使用此路线，建塔也可先验证再扣次数；提丰已有UnitPanel扩展需共存原型。

主动坠毁六角距离≤1销毁所有归属/类别单位，包括自己人；不动城市、区域、改良，不加核污染。先锁事务，遍历全体玩家单位按有效坐标筛选，取owner/unitID快照，再重新取得后 `UnitManager.Kill`，圣殿最后移除；引用销毁后不可复用。宗教/贸易/空军/驻军/伟人特殊处理要实机确认。不要只删军事层。

正常战死只解锁花园，不自动范围清除；普通解散不作为主动坠毁或领奖捷径。脚本清除中立单位的战争/不满后果要实测，不能假设等于核打击。

## 6. 静谧花园：30锤全国一次项目

项目主方案替代自动找空地。圣殿终结只解锁；任一城市完成“安置静谧花园”后才永久给全国园林各+2文化/+2信仰。完成城显示特殊模块建筑，不额外占图格；地图3D形象另做，不能把项目说成一定有野外奇观。

项目字段已经 `schema_query.py Projects` 与官方schema核查：`MaxPlayerInstances`、`UnlocksFromEffect`、`CostProgressionModel`（默认NO_PROGRESSION_MODEL）、`VisualBuildingType`、`RequiredBuilding`、`PrereqDistrict`。本项目Cost=30、MaxPlayerInstances=1，不设进度增长，不要求保护区；保留速度缩放。项目表无TraitType，需要仅白银玩家在终结后获得可用性效果。

本轮找到直接先例：`EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY`（GS可用）参数ProjectType；`DLC/Expansion2/Data/Expansion2_Modifiers.xml:1282–1285` 用它实现紧急事件项目开放，`Expansion2_Emergencies.xml` 的AID_REQUEST_GRANT_PROJECT指定PROJECT_SEND_AID，项目数据把它设为UnlocksFromEffect=true。白银可研究将该效果收集到对应玩家，而不能直接复制紧急事件Collection冒充白银拥有者。完整触发/移除/UI刷新仍未测。

`Events.CityProjectCompleted` 已查，含playerID/cityID/projectID和bCancelled等参数。完成处理必须过滤项目ID、文明资格、终结已发生、未领奖和非取消；持久完成锁先写再给奖励。并行城市、同回合回调、存读档、占领/换主都不得多发。撤掉其他队列资格是交互要求，不能只依赖回调不发奖而让玩家白花锤。

国家永久园林收益沿用已查 `EFFECT_ADJUST_BUILDING_YIELD_CHANGE` 路线；它是每座园林固定奖励，不是每片森林+2。圣殿原+15%信仰终结时停止。项目完成后国家遗产独立于接收城存亡与显示建筑；占领者不复制，自己不因丢城重开项目。

真奇观备选有Buildings.TraitType/IsWonder/MaxWorldInstances/MaxPlayerInstances/RequiresPlacement字段；建议60锤，由玩家选格，动态终结门槛另做。世界唯一会使镜像白银互相争抢；尝试仅玩家唯一的奇观外观组合需要实机，不断言引擎必定允许或必定禁止。项目与奇观互斥，奖励一次。

## 7. 验证边界与下一步

已运行两份当前数学模型并检查数值、JSON和文档链接。强度不是实机胜率承诺。先原型林地/遗产/增长 → 境外建塔和收款归属 → 魅力动态旅游/外交来源 → 一次圣殿/战力 → 坠毁与花园项目。按skill做数据库/本地化/修正/Lua静态检查后再入局，重点测试三旧mod共存、多人同步、AI按钮使用与不同公园密度。
