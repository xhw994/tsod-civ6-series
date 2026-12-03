# 白银帝国 · 实现计划（impl plan）

> 配套：[Master Plan v1.0](master-plan.md)。玩法及数字以 master 为准；本文件记目标环境、工程结构、工作包划分、验收矩阵与证据索引。各源文件的实现依据与引擎限制见 [实现依据笔记](notes.md)。
> 待办见 [windows-todo.md](windows-todo.md)，实机结果见 [test-log.md](test-log.md)。官方游戏、已安装 Workshop 与系列 mod 是只读参考。
> 用户边界：**不到90%以上确信不可能完成，不因困难删除功能**。改走另一条实现路线不等于削掉玩法；验证后删除必须写证据、复现和被排除的备选。

---

## 0. 怎么用这份计划

按工作包读取 master 对应章节和 [ids.md](ids.md)。原著材料由 [names.md](names.md)、[dialogue-draft.md](dialogue-draft.md) 及 `research/` 的报告提供，不要求每个实现包重新读六卷。

- 各包独占自己的 SQL / Lua / 文本。
- **证据级别**：A＝已找到官方定义/实际源码；B＝本机现有 mod 有同结构；P＝多个已知部件组合，需要实机原型。A/B 都不等于本 mod 已生效。
- API 词典的 `?` 或缺项不是不存在；官方源码和已安装模组再查。UI 可用不等于 Gameplay 可用。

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
| 路径 | `$TSOD_WORKSPACE/TSODSilverEmpire` | docs位置已获用户确认，本轮沿用 |
| 语言 | 简中＋英文，英文发布前校订 | 原文名/对白先定中文，英文工程拼写是候选 |

---

## 2. 工程骨架

```text
TSODSilverEmpire/
├─ docs/                     索引见 docs/README.md
├─ tools/                    工程生成器、数学模型、模型转换脚本
├─ （无 images/）            用户原图、参考与作者来源放工作区 ../Civ6 modding/黎明之剑-素材/模组/白银帝国/（素材库目录见 ../Civ6 modding/黎明之剑-素材/README.md）
├─ src/
│  ├─ TSODSilverEmpire.civ6proj  [统筹者]
│  ├─ TSODSilverEmpire.Art.xml
│  ├─ Core/                  TsoDSE_*.sql
│  ├─ Scripts/               Gameplay模块
│  ├─ UI/                    同步动作按钮、联动问候
│  ├─ Texts/                 每包独立文本
│  ├─ Icons/                 图集登记/临时IconAliases
│  ├─ ArtDefs/ XLPs/ Textures/ Materials/
│  └─ Compat/                塞西尔、索林巨树联动
└─ tests/                    LuaJIT 桩测试
```

### 2.1 动作与加载顺序

| 动作 | 类型 | 文件 | LoadOrder / criteria |
|---|---|---|---|
| 类型壳 | UpdateDatabase | Civilization/Leader | 16000，GS＋所需内容包 |
| 颜色与前端配置 | UpdateColors / 前端 UpdateDatabase | Colors/Config/Config_Amorn | 16000 |
| 核心内容/修正 | UpdateDatabase | CivTrait/District/Watchtower/StarTemple/SereneGarden/Accounting/OathRing/Leader_Pedia | 16100，依赖类型壳 |
| 议程与 AI | UpdateDatabase | Agenda_AI | 16110 |
| 可选宗教 | UpdateDatabase | Religion_Amorn | 16200，GS＋开局选项 |
| 联动 | UpdateDatabase / UpdateText | Compat/*、Text_Compat | 17100，数据按 ModInUse 条件 |
| 文本与图标 | UpdateText/UpdateIcons | Texts/Icons | 16300；FrontEnd也要登记 |
| 美术 | UpdateArt/ImportFiles | Art.xml/ArtDefs/XLP/Textures | 包名全部带TsoDSE |
| 规则脚本 | AddGameplayScripts | Scripts/* | 16400；启动顺序用模块初始化契约控制 |
| 轻量UI | ImportFiles＋AddUserInterfaces | UI/TsoDSE_{Actions,Greeting} | 16400，InGame；不覆盖整份UnitPanel |

工程清单由 `tools/gen_civ6proj.py` 按目录和文件名生成。LoadOrder 不是 Gameplay 事件先后顺序。不覆盖官方 UnitPanel 脚本；按钮做法见 notes.md。

---

## 3. 共享约定

1. 新内容与状态键见 [ids.md](ids.md)。不创建全局通用名如`MODIFIER_PLAYER_ALLOW_PROJECT`，使用私有类型壳，避免模式/他mod碰撞。
2. SQL追加自己的行；需要改变原版时精确限定。额外森林产出只挂白银特质，不全局提高园林、侦察兵充能或旅游。
3. 所有玩法写在Gameplay；UI只显示和请求。使用官方同步`EXECUTE_SCRIPT`命令桥，不用本地选中单位/本地随机数直接授奖。
4. 规则随机用已查`Game.GetRandNum`，保存整包；单位/玩家/地块状态进Property，Lua局部缓存读档可重建但不能重新授奖。
5. 可撤销的收益用**目标状态差量同步**，不是每次刷新Attach同一修正累加。`AttachModifierByID`不代表已找到通用RemoveModifier API。
6. 账本数值写在地块属性上；内部建筑载体零住房/宜居度/伟人点/维护，不能被普通建造、购买、卖出或进百科。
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

## 4. 工作包与文件归属

| 包 | 依赖 | 独占主要文件 | master章节 |
|---|---|---|---|
| WP0 工程与统筹 | — | civ6proj、Art.xml、docs/ids、测试框架登记 | 全部结构 |
| WP1 文明与领袖 | WP0 | Core/TsoDSE_Civilization.sql、Leader.sql、Colors.sql、Config.sql | §0/1/11 |
| WP2 文明能力 | WP1 | Core/TsoDSE_CivTrait.sql（林格地块与区域格产出、林上宜居、增长）、Scripts/TsoDSE_Heritage.lua | §4 |
| WP3 先祖林地 | WP1 | Core/TsoDSE_District.sql（含 Compat_Sorin 共用的城市区域产出类型）、Scripts/TsoDSE_ForestRegistry.lua | §6.2 |
| 保留地貌 | WP1 | Scripts/TsoDSE_FeatureKeep.lua | 文明能力：区域、奇观、新城不移除森林/雨林 |
| WP4 监视塔 | WP1＋WP7命令契约 | Core/TsoDSE_Watchtower.sql、Scripts/TsoDSE_Watchtower.lua | §6.3 |
| WP5 旅游/外交账本 | WP2/3/4 | Core/TsoDSE_Accounting.sql、Scripts/TsoDSE_Accounting.lua | §5/6.2/6.3 |
| WP6 群星圣殿 | WP1/3 | Core/TsoDSE_StarTemple.sql、Scripts/TsoDSE_StarTemple.lua | §6.1 |
| WP7 同步动作与UI | WP0，和WP4/6约定接口 | UI/TsoDSE_Actions.*、Scripts/TsoDSE_Commands.lua | §6.1/6.3 |
| WP8 静谧花园 | WP6/7 | Core/TsoDSE_SereneGarden.sql、Scripts/TsoDSE_SereneGarden.lua | §6.4 |
| WP9 宗教/议程/文本 | WP1，文本依各包ID | Core/TsoDSE_Religion_Amorn.sql、Agenda_AI.sql、Texts/* | §2/7/8/11/12 |
| WP10 图标与时刻 | 图源＋内容ID | Icons/*、Textures/ICON_*、对应XLP；时刻插图行写在各内容的 Core 文件里 | §9 |
| WP11 地图模型 | WP3/4/6/8＋模型来源 | ArtDefs/Units/Landmarks/Improvements/Buildings等 | §9.3 |
| WP12 领袖与场景 | 领袖图源 | FallbackLeaders/Overlay/Civilizations、领袖XLP/背景 | §9.1/2/5 |
| WP13 系列适配 | WP2–WP8 | Compat/* | §1/8.4 |
| WP14 验收与发布 | 全部 | tests/*、test-log、README/发布说明 | 全部 |
| WP15 誓约石环 | WP1 | Core/TsoDSE_OathRing.sql、Texts/TsoDSE_Text_OathRing.sql | §6.5 |

Texts 按包分为 `TsoDSE_Text_<包名>.sql`。Art.xml 和图集总体登记由当批整合代理串行合并。

---

## 5. 集成、测试与验收

### 5.1 四层检查

1. **静态**：skill 的 validate_mod / loc_audit / modifier_lint / lua_lint，对部署出来的目录再跑一次。
2. **数据库副本**：db_load_test，检查外键、DLC criteria、0/1/2覆盖修正数量、隐藏载体、可选宗教与PlayerItems；不写真实缓存或原游戏文件。
3. **小场景实机**：下表用例，记录游戏版本、mod组合、存档、日志和前后截图。UI数值与真正产出/旅游压力分别读。
4. **完整经营**：4/7人口、俄罗斯独立完整职业道德对照、文美完整双条件＋电影厂对照、公园密度与塔损毁情景；再测三个旧mod同开与多人。

### 5.2 必测用例

| 编号 | 场景 | 通过标准 |
|---|---|---|
| T01 | 重载、连续回合、镜像白银 | 遗产每玩家一次，不重抽，不补前置 |
| T02 | 无林/奇数林圣地＋经典/职业道德 | 每林总计1且政策/生产正确，无1.5误叠 |
| T03 | 先祖林地相邻0–6个迷人格；建古树林前后；与别城林地共用相邻格 | 信仰＝2N，古树林后生产＝2N；格子魅力变化即时更新；别城林地旁的本城地块按已知局限计入 |
| T04 | 古树林、避难所先后次序；既有与新建城市 | 古树林后才有生产；避难所后林地每回合+4大音乐家点数、避难所有3个音乐巨作槽位；建筑先后与新城都响应 |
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
| T18 | 林格产出、雨林魅力、林上宜居与增长 | 树林/雨林+1食物，迷人再+1文化、惊艳再+3信仰，伐木场格照拿，区域格与市中心不重复；雨林旁格子魅力不降；林上市中心、区域、奇观各+1宜居，雨林上不给；市中心不在林上的城市增长−30%，林上城不扣 |

没有实机日志就标“未测”，不得把数学脚本通过当作T01–T15通过。

---

## 6. 已读源码与证据索引

前缀G=`$CIV6_GAME_DIR/`，W=`$CIV6_WORKSHOP_DIR/`。行号供本机复查；路径/实际文件比旧文档描述优先。

| 证据 | 读过的文件/查询 | 支持什么，不能证明什么 |
|---|---|---|
| E01 A | G/Base/Assets/Gameplay/Data/Buildings.xml:509–510,892–894 | 空中花园城市增长15；负数须白银实测 |
| E02 A | G/DLC/KublaiKhan_Vietnam/Data/KublaiKhan_Vietnam_Civilizations.xml:184及其Modifiers | 早植树解锁效果，不等于免费建造者 |
| E03 A | G/DLC/VikingsScenario/Scripts/VikingScenario.lua:38–57 | 完整SetTech/SetCivic；普通局副奖励仍需测 |
| E04 A | G/DLC/KublaiKhan_Vietnam/Data/KublaiKhan_Vietnam_Districts.xml:25,33–62,84–107 | 保护区成本、人口、魅力产出与文化炸弹照搬；魅力住房白银另定（master §6.2） |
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
| E27 A/B | G/DLC/TeddyRoosevelt/Data/TeddyRoosevelt_Leaders.xml的`REQUIREMENTS_PLOT_ADJACENT_FORESTS_OR_WONDERS_BREATHTAKING`；G/Base/Assets/Gameplay/Data/Civilizations.xml的`TRAIT_DOUBLE_ARCHAEOLOGY_SLOTS`；G/DLC/GreatNegotiators/Data/GreatNegotiators_Modifiers.xml的`MODIFIER_PLAYER_DISTRICTS_ADJUST_DISTRICT_AMENITY`；套件案例 housing-count-threshold | 嵌套任一条件、额外巨作槽位、玩家区域宜居、城市地块计数的写法；没有槽位的避难所能否加槽、计数放在所有者条件上是否生效需实测 |

单位/改良原版数值的逐项来源见 [强化改良研究](research-improvements-v0.4.md) 与 `balance-baseline.json`。

---

## 7. 验证后调整/删除记录

**验证后删除：无。** 本轮没有任何已定功能达到用户要求的“90%以上确信不可能完成”。

领袖配音与单位语音不做来自用户明确决定（master §9.5），不是“因为验证后不可能而删除”；玩法机制没有因此缩减。载入画面旁白按用户 12-02 的决定制作。

| 情况 | 处理 |
|---|---|
| 某列/API不存在 | 换原生效果/事件/组合/脚本；不等于功能不可能 |
| 仅UI有同名方法 | 研究Gameplay接口/原生需求；多人规则不能用本地UI凑数 |
| A路线原型失败 | 保留目标，验证B路线，记录失败原因和日志 |
| 缺原图/模型 | 列入 icon-prompts 或 windows-todo，先占位验证机制；不删能力 |
| 真正验证后仍不可能 | 登记功能原文、环境、复现、源码边界、已排除替代与影响；明确写“因为验证后删除”，同步master修订 |

用户已选的主案变化（项目替代自动选地、末级100/90等）是v0.4已确认设计，和本轮因不可实现而删功能是两类事情，不能混记。
