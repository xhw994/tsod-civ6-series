# 白银帝国 · 实现计划（impl plan，初版）

> 配套：[Master Plan v1.0初版定稿](master-plan.md)。玩法及数字以master为准；本文件回答**怎么做、如何分包、证据在哪里、失败后先试什么**。
> 2026-10-27 起草。本文件保存分包与验证方案。当前源码、部署及实机状态见 [项目进度板](project-status.md)。官方游戏、已安装 Workshop 与系列 mod 是只读参考。
> 遵守用户边界：**不到90%以上确信不可能完成，不因困难删除功能**。改走另一条实现路线不等于削掉玩法；验证后删除必须写证据、复现和被排除的备选，本轮清单为空。
> **2026-10-28 对照补充**（master §13）：WP6改名与响应率文本；WP7加古精灵战吼；WP9议程照抄“恩奇都之友”并补三句原句；新增WP15誓约石环；城市名池扩到51。

---

## 0. 怎么用这份计划

统筹者读本文件和 [ids.md](ids.md)，按工作包读取master对应章节。原著材料由 [names.md](names.md)、[dialogue-draft.md](dialogue-draft.md)及三份research报告提供，不要求每个实现包重新读六卷。

- 统筹者为每批工程登记、ID 契约和合并指定唯一整合代理。执行与独立验收的派工流程见 [总调度 session prompt](session-orchestrator-prompt.txt)。
- 各包独占自己的SQL/Lua/文本；依赖包合并后再开展依赖工作。并行不是让两个代理同时改UnitPanel。
- **证据级别**：A＝已找到官方定义/实际源码；B＝本机现有mod有同结构；P＝多个已知部件组合，白银整条链尚需实机原型。A/B都不等于本mod已生效。
- API词典的`?`或缺项不是不存在；官方源码和已安装模组再查。UI可用不等于Gameplay可用。
- 先做P0小原型，尽早发现载体/环境问题；保持master数值，先替换实现方式。只有确认不可能时才进入§9删除程序。

---

## 1. 目标环境（已定与实现约定）

| 项 | 取值 | 说明 |
|---|---|---|
| 规则集 | 风云变幻＋其资料片基础 | 主玩法依赖外交支持、联盟/总督等 |
| 内容包 | 忽必烈与越南包 | 原版保护区/园林/避难所和早植树先例所在；实际依赖GUID用skill查，不手抄别的包 |
| 常规共存 | TSODCecilEmpire、TSODTyphonEmpire、TSODDreamCity | 同局测试，不先修改三个旧mod |
| 其他Workshop | 只作源码证据，非默认依赖 | SailorCat Watchtower、Foreign Resource Extraction等没有被自动整合 |
| 模式 | 基础对局先验；秘密结社等做兼容检查 | 不让模式关闭时缺失借用的ModifierType |
| 存档 | 首版新开局 | 读档必须幂等；不承诺中途加入旧局 |
| 工程 | 参照提丰的`src/*.civ6proj`＋SQL＋Gameplay/UI＋ArtDef/XLP | 新GUID；仅借结构，不整份复制提丰身份 |
| 路径 | `C:/Users/xegna/Documents/Workspace/TSODSilverEmpire` | docs位置已获用户确认，本轮沿用 |
| 语言 | 简中＋英文，英文发布前校订 | 原文名/对白先定中文，英文工程拼写是候选 |

`civ6-mod-creator`已读过：可生成文明/领袖壳，但其当前文档把自定义单位/区域/Modifier/Lua/UI/3D扩展列为尚未实现。故WP0可借其壳/命名流程，**白银自定义内容继续按提丰SQL工程方式实现**，不把快车道能力不足当成本mod不可能。

---

## 2. 工程骨架（WP0建立）

```text
TSODSilverEmpire/
├─ docs/                     master/impl/ids/balance-analysis/assets/names/dialogue
├─ tools/                    已有数学模型；后续只放本项目工具
├─ （无 images/）            用户原图、参考与作者来源放工作区 ../Civ6 modding/黎明之剑-素材/模组/白银帝国/（素材库目录见 ../Civ6 modding/黎明之剑-素材/README.md）
├─ src/
│  ├─ TSODSilverEmpire.civ6proj  [统筹者]
│  ├─ TSODSilverEmpire.Art.xml
│  ├─ Core/                  TsoDSE_*.sql
│  ├─ Scripts/               Gameplay模块
│  ├─ UI/                    同步动作/来源说明；必要时UnitPanel接力
│  ├─ Texts/                 每包独立文本
│  ├─ Icons/                 图集登记/临时IconAliases
│  ├─ ArtDefs/ XLPs/ Textures/ Materials/
│  └─ Compat/                Cecil/Typhon/DreamCity专门适配
└─ tests/                    静态用例、P0场景、实机记录（实施时建立）
```

### 2.1 动作与加载顺序

| 动作 | 类型 | 文件 | 计划LoadOrder / criteria |
|---|---|---|---|
| 类型与配置壳 | UpdateDatabase | Civilization/Leader/Colors/Config | 16000，GS＋所需内容包 |
| 核心内容/修正 | UpdateDatabase | CivTrait/District/Watchtower/Temple/Garden/Accounting | 16100，依赖类型壳 |
| 可选宗教 | UpdateDatabase | Religion_Amorn | 16200，GS＋开局选项 |
| 共存适配 | UpdateDatabase/Gameplay | Compat/* | 17100，相应ModInUse条件 |
| 文本与图标 | UpdateText/UpdateIcons | Texts/Icons | 16300；FrontEnd也要登记 |
| 美术 | UpdateArt/ImportFiles | Art.xml/ArtDefs/XLP/Textures | 包名全部带TsoDSE |
| 规则脚本 | AddGameplayScripts | Scripts/* | 数据之后；启动顺序仍用模块初始化契约控制 |
| 轻量UI | AddUserInterfaces | XML入口＋Lua | 优先不覆盖整份UnitPanel；必须给Context并加载XML |
| 必需的UnitPanel接力 | ReplaceUIScript＋同序ImportFiles | UI/UnitPanel_TsoDSE.lua | 原型候选210000，高于提丰200000；只在确认接力可用后采用 |

LoadOrder不是Gameplay事件先后顺序。未安装提丰时不能无保护include其文件；已安装提丰时也不能跳过可莉/BuilderLagFix接力。最终工程必须用实际文件名登记，旧提丰文档里的`TsoDTE_Project_Desanctification.sql`当前已经是`Core/TsoDTE_Project.sql`，不能照旧路径抄。

---

## 3. 共享约定

1. 新内容与状态键见 [ids.md](ids.md)。不创建全局通用名如`MODIFIER_PLAYER_ALLOW_PROJECT`，使用私有类型壳，避免模式/他mod碰撞。
2. SQL追加自己的行；需要改变原版时精确限定。额外森林产出只挂白银特质，不全局提高园林、侦察兵充能或旅游。
3. 所有玩法写在Gameplay；UI只显示和请求。使用官方同步`EXECUTE_SCRIPT`命令桥，不用本地选中单位/本地随机数直接授奖。
4. 规则随机用已查`Game.GetRandNum`，保存整包；单位/玩家/地块状态进Property，Lua局部缓存读档可重建但不能重新授奖。
5. 可撤销的收益用**目标状态差量同步**，不是每次刷新Attach同一修正累加。`AttachModifierByID`不代表已找到通用RemoveModifier API。
6. 特殊建筑载体零住房/宜居度/伟人点/维护，不能被普通建造、购买、卖出或当新特色展示。对外说明汇总来源，不把几十个bit建筑暴露在玩家百科里。
7. 文本包独立；LOC包含作用对象、额外/本体区别、一次性规则。不得把签约伙伴写成支持收款人。
8. 每个包回报：修改文件、ID、证据号、静态结果、未验证项、工程登记清单；不回传完整小说或大段源码。

### 3.1 关键状态机

```text
遗产：未抽取 → 已保存整包 → 分项收据 → 全包已发
圣殿：未解锁 → 项目可用 → 唯一实例存续 → 已终结 → 花园已安置
塔：未建 → 已登记(原建造者/代次) → 完好/被掠夺 → 已移除
```

并发动作先锁收据、再执行；异常中断需有“待完成事务”日志/修复路径，不能因只写`GRANTED=true`后半途失败就永远漏奖励。读档仅补尚未完成的分项，不重抽、不重造圣殿。

---

## 4. 工作包总览

```text
WP0 工程与契约
  └─ P0 四组可行性小原型（含在WP0/3/5/7/8中）
      ├─ 数据：WP1 文明领袖、WP2 文明能力、WP3 先祖林地
      ├─ 规则：WP4 塔、WP5 旅游与外交账本、WP6 圣殿、WP7 同步动作、WP8 花园
      ├─ 内容：WP9 宗教/议程/文案、WP15 誓约石环
      └─ 美术：WP10 图标、WP11 地图模型、WP12 领袖/背景
                ↓
I1：林地/遗产/区域/项目小场景；I2：完整塔网/圣殿/花园
                ↓
WP13 系列共存 → WP14 回归/平衡/发布文档
```

| 包 | 依赖 | 独占主要文件 | master章节 |
|---|---|---|---|
| WP0 工程与P0统筹 | — | civ6proj、Art.xml、docs/ids、测试框架登记 | 全部结构 |
| WP1 文明与领袖 | WP0 | Core/TsoDSE_Civilization.sql、Leader.sql、Colors.sql、Config.sql | §0/1/11 |
| WP2 文明能力 | WP1 | Core/TsoDSE_CivTrait.sql、Scripts/TsoDSE_Heritage.lua | §4 |
| WP3 先祖林地 | WP1 | Core/TsoDSE_District.sql、Scripts/TsoDSE_ForestRegistry.lua | §6.2 |
| 保留地貌 | WP1 | Scripts/TsoDSE_FeatureKeep.lua | 文明能力：区域、奇观、新城不移除森林/雨林 |
| WP4 监视塔 | WP1＋WP7命令契约 | Core/TsoDSE_Watchtower.sql、Scripts/TsoDSE_Watchtower.lua | §6.3 |
| WP5 旅游/外交账本 | WP2/3/4 | Core/TsoDSE_Accounting.sql、Scripts/TsoDSE_Accounting.lua、UI/TsoDSE_Sources.* | §5/6.2/6.3 |
| WP6 群星圣殿 | WP1/3 | Core/TsoDSE_StarTemple.sql、Scripts/TsoDSE_StarTemple.lua | §6.1 |
| WP7 同步动作与UI | WP0，和WP4/6约定接口 | UI/TsoDSE_Actions.*、Scripts/TsoDSE_Commands.lua、必要时UnitPanel_TsoDSE.lua | §6.1/6.3 |
| WP8 静谧花园 | WP6/7 | Core/TsoDSE_SereneGarden.sql、Scripts/TsoDSE_SereneGarden.lua | §6.4 |
| WP9 宗教/议程/文本 | WP1，文本依各包ID | Core/TsoDSE_Religion_Amorn.sql、Agenda_AI.sql、Texts/* | §2/7/8/11/12 |
| WP10 图标与时刻 | 图源＋内容ID | Icons/*、Textures/ICON_*、Core/TsoDSE_Moments.sql、对应XLP | §9 |
| WP11 地图模型 | WP3/4/6/8＋模型来源 | ArtDefs/Units/Landmarks/Improvements/Buildings等 | §9.3 |
| WP12 领袖与场景 | 领袖图源 | FallbackLeaders/Overlay/Civilizations、领袖XLP/背景 | §9.1/2/5 |
| WP13 系列适配 | I2 | Compat/* | §1/8.4 |
| WP14 验收与发布 | I2/13 | tests/*、test-log、README/发布说明 | 全部 |
| WP15 誓约石环 | WP1 | Core/TsoDSE_OathRing.sql、Texts/TsoDSE_Text_OathRing.sql | §6.5 |

Texts 按包分为 `TsoDSE_Text_<包名>.sql`。Art.xml 和图集总体登记由当批整合代理串行合并。

---

## 5. 各工作包说明与可行性验证

### WP0：P0优先验证，不先削功能

四个小场景先做，允许用官方占位图：

1. **固定旅游动态载体**：在同一城市/区域将旅游按2→3→0→72切换，读档后仍一致；测试增删内部建筑能否移除旧修正，按城市/区域正确显示。
2. **境外建塔与身份**：本国非法不扣次数，中立地成功、开放边界外国地合法性、同一格被替换/掠夺/换主、升级不补次数。
3. **自定义单位命令**：黑死病路线在普通GS里创建真实按钮、同步Gameplay，分别与提丰/可莉/BuilderLagFix同开；危险范围确认后执行。
4. **全国一次项目**：仅白银可见、仅圣殿终结后开放，双城并行到同一回合只领奖一次，30锤不随科研成长。

P0不改变正式数值。单一载体失败尝试备选；至少排除表结构、拥有者、环境、载体刷新、游戏内完整链等原因后才能讨论不可行。

### WP1：文明、领袖与配置

照提丰实际工程注册Types/Civilizations/Leaders/Traits/特质关联、FrontEnd PlayerItems和配色。不要复制GUID、地区偏好、国徽或原有字幕。森林起始偏好可研究官方起始偏好表后给森林合理权重，不承诺每局必出六林圣地。

验收：普通新局能选白银，特色列表正确，中英LOC不露tag；不装三个旧mod也能单独加载。可选宗教开关互不覆盖。

### WP2：原初精灵的失落传承

**林地产出**：用`EFFECT_ADJUST_PLOT_YIELD`组合森林/雨林与未改良需求；保护地球额外+3文化/+2信仰只针对未改良。不能将+2生产误给伐木场；改良移除、掠夺时“未改良”是否包含被掠夺设施要按原版条件实测并统一文案。

**增长**：空中花园`MODIFIER_PLAYER_CITIES_ADJUST_CITY_GROWTH`/`EFFECT_ADJUST_CITY_GROWTH`有Amount=15官方先例，本mod用−20，只挂白银。与住房、宜居度、其他增长修正叠加；模型的0.8仅是中性条件比较。

**植树**：越南`MODIFIER_PLAYER_ADJUST_FEATURE_UNLOCK`，FeatureType=森林、CivicType替换为开局法典的候选路线。法典由遗产固定授予；检查建造充能、合法地形、新生林/原始林与砍伐收益。不能把越南所有地区/战斗加成一起带入。

**圣地森林总计1**：`EFFECT_FEATURE_ADJACENCY`参数Amount/TilesRequired/DistrictType/FeatureType已查。先研究抵消原版每2林1点再增加每林1点；按0–6森林、其他小相邻、经典、职业道德分别核对取整。失败退路：仅白银的同名圣地数据壳＋DistrictReplaces，设正确森林相邻，保留其余原版规则与外观；不增加新的玩法槽位。

**随机完整知识**：官方VikingScenario脚本38–57行直接SetTech/SetCivic。按可用GS科技/市政数据枚举整包，使用已确定成本区间；Code of Laws占一个远古市政；排除政治哲学。Gameplay同步随机，先保存整包与逐项收据，再按依赖无关顺序授予。普通研究前置不自动补齐。

重点验收：直接完成古典节点但其前置仍未完成；市政使者/头衔/政体/政策槽位与普通研究队列有无遗漏；存读档不重抽，镜像玩家各自独立；高级时代开局已拥有项目不重复授予。若接口只设置完成位而不触发全部副奖励，应补**已核实**的副奖励处理，不先改成提升或删除遗产。

### WP3：先祖林地与相邻生产

用DistrictReplaces替代保护区，基础27、RequiresPopulation保留，完整搬接原版`Adjacent_AppealYieldChanges`、`AppealHousingChanges`、文化炸弹触发、建筑可建关系和适用StartingBuildings。不要因保留原BuildingType就假设所有引用自动追随新区域。

园林生产+1，行会后再额外+2（合计+3），避难所再+5。`REQUIREMENT_PLOT_ADJACENT_BUILDING_TYPE_MATCHES`和`REQUIREMENT_PLOT_ADJACENT_DISTRICT_TYPE_MATCHES`均已查到，参数有MinRange/MaxRange等。可从白银特质挂玩家地块修正并组合“相邻己方已完工先祖林地/对应建筑＋未改良林”条件，每个奖励只定义一份，避免每座建筑各挂一份造成重复。

必须验证：跨城市共享林格、相邻外国/未完工区域、0/1/2座覆盖、原版魅力分档边界。若所有者/建筑邻接语义不能正确区分，可登记六邻格并给Plot状态，参考已有模组`REQUIREMENT_PLOT_PROPERTY_MATCHES`动态地块条件路线；这个Requirement在本地词典缺失但Workshop实际SQL有用例。仍须白银实机验证响应，不当作已确认官方入口。

原表本身不能加FeatureType列；不能直接向`Adjacent_AppealYieldChanges`虚构森林条件字段。若需要枚举魅力档，不能为了只筛森林而把所有未改良地块一起加锤。

### WP4：境外监视塔

`Workable=false`；原建造者单独登记。侦察兵使用私有一次次数，不在Units表全局加BuildCharges。升级用已查`Events.UnitUpgraded(playerID,unitID)`检测继承；该事件没直接给旧/新双ID，先测引擎是否保留ID/Property，再按升级前后快照衔接，不能臆造参数。

建造由命令执行前校验：玩家/单位资格、剩余次数、真实当前格、非本国、地形/地貌合法、没有既存不可覆盖对象、所需通行许可。中立和外国开放边界分别研究。`CanBuildOutsideTerritory`不是“OnlyOutside”，也不证明敌方领土或任何外国地块均可建。

先创建并核对物理塔成功，再写代次/原建造者并扣一次次数；失败不消耗。防重复命令用单位序列和格代次锁。建造者、现领主、当前收益人是三种不同数据。

驻塔+2视野/穿树林参考SailorCat实际Modifiers。**空塔持续视野保留候选**：官方AlexanderScenario使用`PlayersVisibility[id]:ChangeVisibilityCount(plotIndex,1)`；研究为塔覆盖格增加可见引用，移除时只撤本塔贡献，不能每回合重复+1，也不能扣掉单位/别塔的视野。读档原计数是否持久、树线/地形遮挡要测。词典没列这个方法不是否定证据。

塔的文化旅游、观察外国集合交给WP5。掠夺/修复/拆除/疆界转移用事件更新＋玩家回合复核已登记塔；不每回合扫描世界所有格。

### WP5：额外旅游、塔文化、神圣盟约

**计算合同**：保护区额外旅游＝每片合格林地`3×max(Appeal,0)`之和；重复覆盖按稳定的区域plot index分配一次。塔旅游/文化＝完好塔数×6；外交B按境外塔六邻格触及的存活主要文明集合。森林与塔收益分别计算，不能拿塔数代替国家数。

**为什么动态账本可研究**：固定旅游已有城墙、摩天轮、伟人工业区旅游先例，`EFFECT_ADJUST_DISTRICT_TOURISM_CHANGE` Amount是固定值。原生`EFFECT_ADJUST_PLAYER_TOURISM`是百分比，不能代替每格18旅游。动态总数可用二进制内部建筑载体切换：例如72＝64＋8，仅保留对应两个状态，不是刷新一次再发72。

本机Workshop有CityBits实际代码：`GetBuildQueue():CreateBuilding`和`GetBuildings():RemoveBuilding`切换内部建筑，另有PlotProperty bit控制地块产出。原版摩天轮BuildingModifier以OWNER映射所在区域旅游，可研究把保护区旅游载体挂其区域；境外塔在建造者首都市中心汇总。**这只是组合路线，必须做P0**，尤其内部建筑的PrereqDistrict、拥有者转换和隐藏规则。

位宽按原版最大地图+魅力预算设足，并有越界日志；不能不声不响截断已确认收益。城市迁都/被占领/区域毁坏时清除旧载体、在正确对象重建；保存的是应有数值而非累计已加数值。

**外交读取**：已查Gameplay `PlayerDiplomacy:HasDeclaredFriendship`、`ChangeFavor`；`GetDiplomaticAI():GetDiplomaticStateIndex`和Alliance相关词典入口主要是UI，不能直接当Gameplay已验证。P0检测实际GS Gameplay接口，按宣友→联盟→过期分别核验。备选原生`REQUIREMENT_PLAYER_HAS_MANY_ALLIANCES`按阈值1–5计数及持续支持修正；REQUIREMENT_DECLARED_FRIEND有官方紧急事件用例但关系参照对象仍要确认。任何组合都须确保F包含联盟且不重复。

持续支持已查`EFFECT_ADJUST_PLAYER_EXTRA_FAVOR_PER_TURN`；优先用可撤销状态载体进入每回合明细，只有白银自己得到F+2A+B。余额退路用ChangeFavor并保存最后结算回合，同时显示自有来源说明；两条不能并发双发。**禁止依赖单个本地UI客户端报告外交状态来决定多人规则收益**。

刷新魅力覆盖种树/砍树、保护地球、埃菲尔/桥/总督和邻接区变化；事件即时＋每玩家回合对已登记保护区六邻格复核。旅游不要求工作，林地粮食等仍需工作。

### WP6：群星圣殿与取得项目

取得项目显示名“改造深层动力舱”（ID `PROJECT_TSOD_SILVER_REFIT_TEMPLE`）；两档成长在文本里称“第一次修复”“换装反重力阵列”，单位提示附响应率70/80/90%文字，不新增修正。

基础50/60、移动1、射程2、维护6；`Units.CanTrain=false`有原版吸血鬼先例，PurchaseYield不开放，项目完成生成一次。试验大主教礼拜堂、军团训练等旁路，确保不是CanTrain关了仍能购买。唯一实例状态、项目MaxPlayerInstances=1共同兜底；不能在Units表虚构MaxPlayerInstances。

为单一巨型单位设置不合编队路线（GS的CanFormMilitaryFormation字段有GDR先例），避免大将军把唯一平台直接变为另一档军团/军队；经验/晋升沿远程类的具体范围待原型，不附GDR未来升级包。

**成长差值**：弹道学相对初始近战+20、远程+25；高级弹道相对上一档近战再+30、远程再+5。提丰实际SQL确认基础近战修正不能替代远程成长：分别用`MODIFIER_UNIT_ADJUST_BASE_COMBAT_STRENGTH`与攻击方/COMBAT_RANGED条件下的`MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH`。面板基础值和战斗预览分开验，不能只看数据库字段说已经100/90。

圣殿存续信仰+15%：按拥有已完成先祖林地的己方城市计；圣殿生成/终结刷新，捕城/新区域自动更新。可用玩家持有存续显示/内部状态承载原生城市百分比产出修正；不能每回合给信仰余额加15%冒充产率。

生成先在完成城市合法军事落点尝试，若被占满保存**待部署权利**而非立即标记终结/重开项目；每回合有限重试。项目完成≠实体已生成，两个收据分开。陆地浮空视觉为首个移动原型，跨山/海能力保留验证，见WP11。

### WP7：真正坠毁按钮与命令验证

官方黑死病GetUnitActionsTable扩展与EXECUTE_SCRIPT桥为主要先例。优先轻量AddUserInterfaces上下文/动作扩展；必须整合UnitPanel时用一个接力文件，捕获现函数再追加，不整份重写官方脚本。对提丰实际include链：可莉→基础GS/XP1/Base→BuilderLagFix→提丰过滤→白银追加，逐一验证缺失分支不报错。

命令只传必要player/unit/action/sequence等标识；Gameplay重新检查玩家、类型、当前坐标、存续状态、使用资格和序列，不能接受UI传入的“要删哪些单位”名单。确认框列范围及己方/盟友受影响数量；确认本身不改变规则。

坠毁流程：设置事务锁→遍历全体玩家单位容器、按有效坐标与Map.GetPlotDistance≤1收集ID快照→逐一重取并移除→圣殿最后→解锁花园→古精灵战吼。使用已查UnitManager.Kill官方先例；不能在删除后读取失效引用。贸易/宗教/空军/驻军/支援/伟人的实际处理逐类验，不只查军事层。

普通战死记录理由并解锁项目；主动坠毁死亡回调不重入。`Events.UnitRemovedFromMap(playerID,unitID)`本身不含原因，不能见任何移除就当坠毁；结合战斗事件/明确命令收据、存续快照区分解散。普通解散不领奖；若目前某移除原因无法辨认，记录未解决并追加原型，不直接取消普通战死或主动按钮。

脚本删除中立单位的外交后果单测；保持“所有单位”规则，不擅自排除友好单位，也不借核武自动污染或摧毁地块。

**古精灵战吼**（只在主动坠毁成功后）：
- 能力`ABILITY_TSOD_SILVER_ELDER_WARCRY`（+5战斗力），用`ChangeAbilityCount(+1)`挂给白银全部陆海空军事单位；结构照提丰军队回血的挂/撤做法（E14所在提丰工程）。
- 到期回合写入Player属性`TSOD_SILVER_WARCRY_UNTIL`；标准速度10回合，其他速度按`GameSpeeds`比例换算。
- 持续期间新生成的军事单位补挂；到期在玩家回合开始统一`ChangeAbilityCount(-1)`。
- 读档按属性与单位能力计数重建，不重复挂；正常战死、解散不触发。坠毁格不生成任何改良。

### WP8：静谧花园

Projects：Cost=30，NO_PROGRESSION_MODEL，MaxPlayerInstances=1，UnlocksFromEffect=true，无区域前置；项目没有TraitType。只向已终结圣殿的白银玩家开放私有`COLLECTION_OWNER + EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY`类型，提丰当前Core/TsoDTE_Project.sql有相同结构，普通非秘密结社可用。

`Events.CityProjectCompleted`过滤项目/文明/终结状态/bCancelled，先锁一次领奖，再保存城市和授予永久园林收益；并发其他城市移除资格/队列，不让它们白做第二遍。隐藏工程不能拿PrereqCivic直接暴露给全体文明的市政树。

花园特殊建筑由CreateBuilding创建，正常列表不开放。全国园林+2文/+2信仰用已查建筑产出修正，未来园林同样受益；原建筑保持不变。城丢失后保存国家遗产，不再次解锁领奖。

**真奇观备选**：Buildings有TraitType/IsWonder/MaxWorldInstances/MaxPlayerInstances/RequiresPlacement。60锤、玩家选格，终结后开放需要动态可建验证；原生世界唯一影响镜像玩家。测试“奇观外观＋每玩家一次”组合，不凭字段组合断言必成/必不成。主方案项目已满足无自动空地需求，此备选保留为实体表现路线。

### WP9：宗教、议程、百科与外交文本

参照提丰实际宗教Types/Religions/颜色/IconString/历史时刻/开局选项结构，自定义为自然之神信仰，不挂强制FavoredReligions或专属信条。公共宗教池、重复图集符号、关闭开关和两教共存需测。

议程“盟约的守望者”为拟定文案。照抄官方`AGENDA_ALLY_OF_ENKIDU`：两条修正`AGENDA_ALLY_OF_ENKIDU_FRIEND`、`_DENOUNCED_FRIEND`及其参数，原版外交AI列表`GilgameshDiplomacy`、风云变幻讨论列表`AllyOfEnkiduDiscussions`（E24），只换文本与ID；不擅自加全球砍树监控或惩罚。AI的建塔/坠毁另需Gameplay策略：合法且有观察价值才建；坠毁评估己方/友好/敌方损失再决定，实际执行仍清除全部范围单位。不能只在人类按钮里写规则。

对白以dialogue-draft的“改写”列为候选，所有原句先逐行比对来源。正式对陌生玩家不写高文专用称呼。没有原著宣战/帝国灭亡场景时明确为改编。10-28补入的三句原句（Q19–Q21）按dialogue-draft §4的用途登记；“高文叔叔，茶凉了”只对高文，先查外交台词能否按对方领袖区分，查不到就只用在系列联动的态度说明里。

### WP15：誓约石环

- 世界奇观`BUILDING_TSOD_SILVER_OATH_RING`，不挂TraitType（所有文明可建）；`PrereqCivic=CIVIC_DIPLOMATIC_SERVICE`；造价照同时代官方奇观。
- 落点：平坦、无地貌的陆地格。用奇观落点表限定地形，不要求邻接特定区域。
- 修正一：`MODIFIER_PLAYER_ADJUST_DIPLOMATIC_VICTORY_POINTS`，Amount=2，照摩诃菩提寺`MAHABODHI_DIPLOVP`（E25）。
- 修正二：`MODIFIER_PLAYER_ADJUST_ALLIANCE_POINTS`，Amount=1，照政策民主兵工厂`ARSENALOFDEMOCRACY_ALLIANCEPOINTS`（E25）；修正挂在建筑上时作用对象是否为建造者全部同盟需实测。
- 白银AI在`AiFavoredItems`里偏好它（WP9议程/AI文件一并登记）。模型先借官方巨石阵（WP11），图标见assets-needed A24（WP10）。
- 验收：建成后外交胜利点+2只给建造者；同盟点数增速在外交界面可见；被占领时随城市转移（同官方奇观）。

### WP10–12：图标、地图模型与领袖美术

依 [assets-needed.md](assets-needed.md) A编号收图。占位用IconAliases，自己的图齐后切到私有图集。尺寸/FOW/肖像/通知/宗教透镜/历史时刻插画逐类核对；Moment图标256不等于插画460×325。

先祖林地完整引用原版保护区模型与建筑阶段。监视塔参考官方构件与已安装塔mod的ArtDef层级；第三方成品不自动复制。群星圣殿需要真实UnitMember/骨架/攻击/高度/缩放研究，不能因为找不到同名官方飞船就删特色单位。先做可见、能移动攻击的悬浮占位，再追求原作外形。2D AI图不直接算成3D完成。

提丰已有FallbackLeaders/Overlay/XLP及Cecil无人机ArtDef可作结构参考。多情绪、空塔视野、地图可见花园等分别保留验证，不以美术尚缺为机制不可实现。FrontEnd UpdateArt和cooker TB_ERROR引用修复纳入构建检查。

**用户后续美术决定**：女皇只需先完成2D立绘/头像，不要求3D领袖；森林尘世黎明号图可借作白银界面背景；保护区/塔组合原版与可用mod构件。圣殿按[制作路线](art-production-plan.md)优先验证主壳体→Blender→CN6/FGX/SDK链，再加城市构件；[详细提示词](art-prompts.md)覆盖整模/分件/一致多视图。**领袖配音、单位语音和TTS由用户明确取消**，不再列入WP12或发布前素材前置；原版音乐/音效照常。

### WP13：系列兼容

- Cecil：实际`TsoDCE_CivilizationTraits.lua`按`DISTRICT_PRESERVE`字符串判断诺里斯等；核对DistrictReplaces是否满足其原有效果，必要时白银自有Compat文件适配。先判断触发玩家范围，不能见字符串就无条件改旧mod。
- Typhon：实际UnitPanel接力和特殊WMD过滤、两个宗教池/图标不相互覆盖；圣殿坠毁不借提丰WMD。
- DreamCity：宗主宜居度/区域相关收益照常，别让内部账本建筑额外触发可见内容奖励。
- Watchtower/FRE：同开时侦察兵原生建造充能与白银私有次数不互相补充；不挪用FRE认领地块逻辑把塔变成自有地。

---

## 6. 集成、测试与验收

### 6.1 四层检查

1. **静态**：skill的validate_mod/loc_audit/modifier_lint/lua_lint；实际有工程后再运行，文档阶段不伪造通过记录。
2. **数据库副本**：db_load_test，检查外键、DLC criteria、0/1/2覆盖修正数量、隐藏载体、可选宗教与PlayerItems；不写真实缓存或原游戏文件。
3. **小场景实机**：P0与下表用例，记录游戏版本、mod组合、存档、日志和前后截图。UI数值与真正产出/旅游压力分别读。
4. **完整经营**：4/7人口、俄罗斯独立完整职业道德对照、文美完整双条件＋电影厂对照、公园密度与塔损毁情景；再测三个旧mod同开与多人。

### 6.2 必测用例

| 编号 | 场景 | 通过标准 |
|---|---|---|
| T01 | 重载、连续回合、镜像白银 | 遗产每玩家一次，不重抽，不补前置 |
| T02 | 无林/奇数林圣地＋经典/职业道德 | 每林总计1且政策/生产正确，无1.5误叠 |
| T03 | 0/1/2先祖林地共享林格 | 白银额外奖励不重复，跨城/外国来源正确 |
| T04 | 行会/保护地球/避难所先后次序 | 4→6→13核心锤及晚期文信正确，既有/新造建筑都响应 |
| T05 | 种树/砍树/修路/改良/掠夺 | 自然产出、魅力和额外旅游及时更新，未工作林地仍有旅游 |
| T06 | 塔本国/中立/开放边界/交战地 | 合法性在扣次数之前判定，失败无损 |
| T07 | 升级/读档/塔换主/同格重建 | 次数不补、原建造者不串、旧代次收益清零 |
| T08 | 友谊→联盟→过期＋单塔邻两国 | F并集、A、B正确，只有白银增支持 |
| T09 | 动态旅游72→0、迁都/捕城 | 旧载体撤掉，余额/旅游来源归属正确，无累计漂移 |
| T10 | 圣殿三档、新生成/读档 | 实战近战/远程精确50/60、70/85、100/90；禁止旁路量产 |
| T11 | 坠毁中心/邻格多单位类别 | 全归属、全层符合范围，地块建筑不被删 |
| T12 | 战死/解散/主动坠毁/重复命令 | 终结理由正确，只主动动作有范围清除；花园不双解锁 |
| T13 | 双城同时花园、取消、丢接收城 | 全国一份永久奖励，未来园林也有，旧队列正常退出 |
| T14 | 旧三mod＋可莉/BuilderLagFix | 按钮均存、原功能不丢；不靠一个环境本地UI算规则 |
| T15 | AI与多人 | AI能取得/使用核心内容，规则同步、无本地随机差异 |
| T16 | 主动坠毁后古精灵战吼；期间造新单位、读档、到期；战死/解散对照 | 陆海空军事单位+5，新单位补挂，读档不重挂，到期全部撤掉；战死与解散不触发 |
| T17 | 誓约石环：白银建/AI建/被占领 | 建造者外交胜利点+2、同盟点数增速可见；被占领随城市转移 |

没有实机日志就标“未测”，不得把数学脚本通过当作T01–T15通过。

---

## 7. 派发与交接模板

总调度会话按 [session prompt](session-orchestrator-prompt.txt) 派执行单、整合单和独立验收单。下面是给执行代理的简版任务主体。

```text
任务：WPx，只修改本包列出的文件。
先读：impl-plan对应小节、ids.md、master对应章节。
先查：本包表/Effect/Collection/Requirement/Lua环境与官方例子。
实现：保留master全部规则；不确定先做P0，不自行降级。
回报：文件清单、ID、证据号、已做检查、实机未测项、工程登记项。
若拟删功能：先交90%以上不可能的验证证据及备选排除记录。
```

---

## 8. 已读源码与证据索引（本轮新增核验）

前缀G=`D:/Games/Steam/steamapps/common/Sid Meier's Civilization VI/`，W=`D:/Games/Steam/steamapps/workshop/content/289070/`。行号供本机复查；路径/实际文件比旧文档描述优先。

| 证据 | 读过的文件/查询 | 支持什么，不能证明什么 |
|---|---|---|
| E01 A | G/Base/Assets/Gameplay/Data/Buildings.xml:509–510,892–894 | 空中花园城市增长15；负数须白银实测 |
| E02 A | G/DLC/KublaiKhan_Vietnam/Data/KublaiKhan_Vietnam_Civilizations.xml:184及其Modifiers | 早植树解锁效果，不等于免费建造者 |
| E03 A | G/DLC/VikingsScenario/Scripts/VikingScenario.lua:38–57 | 完整SetTech/SetCivic；普通局副奖励仍需测 |
| E04 A | G/DLC/KublaiKhan_Vietnam/Data/KublaiKhan_Vietnam_Districts.xml:25,33–62,84–107 | 保护区成本、人口、魅力产出/住房与文化炸弹，必须完整继承 |
| E05 A | skill查询EFFECT_FEATURE_ADJACENCY、两种PLOT_ADJACENT_*TYPE_MATCHES、schema Adjacent_AppealYieldChanges | 确认参数/列，没有FeatureType列或OnlyOutside列 |
| E06 A | G/Base/Assets/Gameplay/Data/Civics.xml的CONSERVATION_*_WALL_TOURISM；G/DLC/Expansion1/Data/Expansion1_Buildings.xml:329–330,651–653 | 固定区域旅游正面例子，不是百分比 |
| E07 B | W/3822125087/Core.lua:82–101，Gameplay.sql内部建筑 | CityBits用创建/删除载体；是代码证据，非本mod动态旅游已测 |
| E08 B | W/1127339491/Core/Gameplay/Suk_Al_Hasan_Units.sql:184–193；W/3822125087/Gameplay.sql:337起 | 词典漏列PlotProperty Requirement的实际SQL先例；不虚构CityProperty版本 |
| E09 B | W/1897241626/Core/Defines.sql:1–110、Trigger.sql及Artdefs | 侦察兵建塔、境外/视野；原mod全局加充能不照搬 |
| E10 A | G/DLC/Portugal/Data/Portugal_Improvements.xml:7；G/DLC/Ethiopia/Data/Ethiopia_SecretSocieties_MODE.xml:491 | 外国许可/境外不可工作先例，不能拼成任意外土均可建 |
| E11 B | W/2925050670/Foreign Resource Extraction.lua:92–102,118–120 | 无主格认领首都与掠夺删除；本塔不认领土地 |
| E12 A | G/DLC/AlexanderScenario/Scripts/AlexanderScenario.lua:52–69 | ChangeVisibilityCount官方Gameplay用例，空塔动态撤销需测 |
| E13 A/P | skill查HasDeclaredFriendship/ChangeFavor、EXTRA_FAVOR_PER_TURN、HAS_MANY_ALLIANCES | 有Gameplay宣友/支持与原生联盟需求；UI联盟方法环境不能混用 |
| E14 B | TSODTyphonEmpire/src/Core/TsoDTE_Unit_BattleMage.sql:147–210 | 两种战力分别成长，且注有该modI1经验；白银差值不同 |
| E15 A | G/DLC/Ethiopia/Data/Ethiopia_SecretSocieties_MODE.xml:563；G/DLC/Expansion2/Data/Expansion2_Units.xml | CanTrain=false及GS禁合编字段先例；项目/购买旁路仍要测 |
| E16 A | G/DLC/BlackDeathScenario/UI/Replacements/UnitPanel_BlackDeathScenario.lua:13–59、Scripts/BlackDeathScenario_UnitCommands.lua | 真正单位按钮到Gameplay命令 |
| E17 A | G/DLC/BlackDeathScenario/UI/BlackDeathScenario_PopupHandler.lua:8–28 | RequestPlayerOperation EXECUTE_SCRIPT官方注释说明同步客户端 |
| E18 B | TSODTyphonEmpire/src/UI/UnitPanel_TsoDTE.lua:4–50 | 实际include/接力链；普通AddUserInterfaces不自动修改其局部变量 |
| E19 A | 官方AustraliaScenario的UnitManager.Kill；skill查Map.GetPlotDistance、UnitRemovedFromMap、UnitUpgraded | 清除与距离存在；移除事件没有死亡原因参数 |
| E20 A/B | G/DLC/Expansion2/Data/Expansion2_Modifiers.xml:1282–1285；Typhon/src/Core/TsoDTE_Project.sql:1–65 | 原生项目开放效果＋私有OWNER类型结构，不依赖秘密结社 |
| E21 A/B | G/Base/Assets/Gameplay/Data/Schema/01_GameplaySchema.sql Projects/Buildings；Typhon/src/Scripts/TsoDTE_Project.lua | 项目次数/隐藏开放/完成事件，不能给Projects编TraitType |
| E22 B | Cecil/src/Core/TsoDCE_CivilizationTraits.lua:150–177 | 原区域字符串判断的实际兼容点，先核玩家范围 |
| E23 A/B | G/Base/ArtDefs/Units.artdef；Cecil/src/ArtDefs/Units.artdef；Typhon/src/ArtDefs/FallbackLeaders.artdef | 地图/静态领袖结构，不证明巨大浮城rig已经可用 |
| E24 A | G/Base/Assets/Gameplay/Data/Agendas.xml:8,204,325,372–373,451,456；DiplomaticActions.xml:297；G/DLC/Expansion2/Data/Expansion2_AI.xml:377 | “恩奇都之友”议程的全部数据，照抄结构即可 |
| E25 A | G/DLC/Expansion2/Data/Expansion2_Buildings.xml:521,568–569（MAHABODHI_DIPLOVP，ModifierType行）；G/DLC/Expansion1/Data/Expansion1_Policies.xml:114（ARSENALOFDEMOCRACY_ALLIANCEPOINTS）；Expansion2_GlobalParameters.xml:72（外交胜利需20点） | 奇观给外交胜利点、同盟点数加速的官方先例；后者原挂政策，挂奇观时作用对象需测 |
| E26 B | 素材库`徽记与地图/49ffcccf….jpg`白银主岛手绘地图 | 城市名来源；圆点城市与湖名、航线端点已分别标注 |

单位/改良原版数值的更多逐项来源沿用三份research-v0.4和mechanic-audit-v0.4；此处新增的是实现链路，而非又一次替代平衡结论。

---

## 9. 验证后调整/删除记录

**验证后删除：无。** 本轮没有任何已定功能达到用户要求的“90%以上确信不可能完成”。

语音制作的取消来自用户明确决定，不是“因为验证后不可能而删除”；玩法机制没有因此缩减。原定2D/3D素材路线的变更见art-production-plan。

| 情况 | 处理 |
|---|---|
| 某列/API不存在 | 换原生效果/事件/组合/脚本；不等于功能不可能 |
| 仅UI有同名方法 | 研究Gameplay接口/原生需求；多人规则不能用本地UI凑数 |
| A路线原型失败 | 保留目标，验证B路线，记录失败原因和日志 |
| 缺原图/模型 | 列入assets-needed，先占位验证机制；不删能力 |
| 真正验证后仍不可能 | 登记功能原文、环境、复现、源码边界、已排除替代与影响；明确写“因为验证后删除”，同步master修订 |

用户已选的主案变化（项目替代自动选地、末级100/90等）是v0.4已确认设计，和本轮因不可实现而删功能是两类事情，不能混记。
