# 白银帝国机制核验与实施边界

日期：2026-10-26。本文记录“本机官方数据/技能知识库确有依据”和“仍需原型/实机”的区别。没有为白银 mod 执行数据库灌入、编译、实机或多人测试；当前只有策划文档。

## 1. 环境和来源

已运行用户技能的 `env_check.py --json`：Python、653个 Effect 的知识库、游戏本体、SDK、SDK Assets、MSBuild 均可定位。本轮规划不需要修复工具链；未将环境检查视作 mod 验证。

游戏根目录：`D:/Games/Steam/steamapps/common/Sid Meier's Civilization VI`

技能根目录：`C:/Users/xegna/Documents/Workspace/Civ6 modding/civ6-modding-suite/skills/civ6-modding`

使用 `kb_query.py`、`schema_query.py` 和 `gamefiles_grep.py` 定向查询，并用 XML 解析及 `rg` 复核官方 Data 文件。官方 XML 常把同一条记录混用属性和子元素；本轮解析合并了两者。

## 2. 核心机制的证据

| 策划机制 | 已确认的入口或表字段 | 原版/现有源码先例 | 状态 |
|---|---|---|---|
| 未改良林地 +1 生产力 | `EFFECT_ADJUST_PLOT_YIELD`，参数 `YieldType`、`Amount` | `DLC/Expansion2/Data/Expansion2_Civilizations_Major.xml` 中毛利 `TRAIT_MAORI_PRODUCTION_WOODS`，配 `MODIFIER_PLAYER_ADJUST_PLOT_YIELD`；雨林同类修正 | 原版已有同类完整组合；移植后仍需验证 |
| 地块确实未改良 | 原版 `PLOT_HAS_FOREST_NO_IMPROVEMENT_REQUIREMENTS`、`PLOT_HAS_JUNGLE_NO_IMPROVEMENT_REQUIREMENTS` | `DLC/Expansion2/Data/Expansion2_Civilizations.xml`，条件组合包含森林/雨林与 `REQUIRES_PLOT_HAS_NO_IMPROVEMENT` | 复制结构、使用私有ID；不要猜一个“NO_IMPROVEMENT”的 RequirementType |
| 半价学院 | `Districts.Cost` 与原版区域成本增长字段 | 原学院 `Base/Assets/Gameplay/Data/Districts.xml` 基础54；书院 `DLC/Expansion1/Data/Expansion1_Districts_Major.xml` 基础27 | 数值与结构已核实 |
| 森林为监控站提供相邻 | `District_Adjacencies`；`Adjacency_YieldChanges.AdjacentFeature`、`YieldChange`、`TilesRequired` | 两表结构已查询；另有 `EFFECT_FEATURE_ADJACENCY`、`MODIFIER_PLAYER_CITIES_FEATURE_ADJACENCY` 的原版先例 | 推荐自定义相邻行，只挂专属区域 |
| 森林相邻与学院其他相邻共存 | 继承规则集当前学院相邻，再追加森林行 | 不依赖记忆写一份过时的学院相邻；风云变幻还有后续规则修改 | 具体复制时机、相邻翻倍与第三方改表待测 |
| 国际商路基础 +1 科技 | `EFFECT_ADJUST_TRADE_ROUTE_YIELD_FOR_INTERNATIONAL`，`YieldType`、`Amount` | 知识库确认可用，实施时补选实际挂载的 DynamicModifier | 引擎效果存在；组合及商路预览待测 |
| 正式盟友商路额外收益 | `EFFECT_ADJUST_PLAYER_TRADE_ROUTE_ORIGIN_YIELD_FOR_ALLY_ROUTE`；官方对应 `MODIFIER_PLAYER_ADJUST_TRADE_ROUTE_ORIGIN_YIELD_FOR_ALLY_ROUTE` | `Base/Assets/Gameplay/Data/Modifiers.xml`；`DLC/Expansion2/Data/Expansion1_Policies.xml` 中民主兵工厂、维斯特伐利亚银行政策相关修正 | 原版先例明确；只给白银发出路线的精确口径必须实测 |
| 正式联盟条件 | `REQUIREMENT_PLAYER_HAS_ACTIVE_ALLIANCE_OF_AT_LEAST_LEVEL`，参数 `Level` | `DLC/Expansion2/Data/Expansion1_Leaders.xml` 中有同类使用 | 设等级1；动态失效/恢复待测 |
| 固定外交支持/回合 | `EFFECT_ADJUST_PLAYER_EXTRA_FAVOR_PER_TURN`，参数 `Amount` | 知识库确认风云变幻可用 | 挂载条件与数值上限待测 |
| 国家设施全国唯一 | `Buildings.MaxPlayerInstances`、`Capital`、`PrereqCivic`、`PrereqDistrict` | Buildings 表字段已查 | 能表达建造限制；唯一计数和城属变化不等同已验证 |
| 国家设施固定产出 | `Building_YieldChanges` 的 `BuildingType`、`YieldType`、`YieldChange` | 表结构已查 | 与阶段增量、失城停用待实现 |
| +1 商路容量 | `EFFECT_ADJUST_TRADE_ROUTE_CAPACITY`，参数 `Amount` | 知识库确认；实施时查完整建筑挂载组合 | 必须验证建筑被剥离、恢复时增减对称 |
| 后期城市 +10% 科技 | `EFFECT_ADJUST_CITY_YIELD_MODIFIER`，参数 `YieldType`、`Amount` | 知识库确认；只收集拥有监控站的己方城市 | 城市条件、作用范围、与其他百分比相加待测 |
| 有限修复项目 | `Projects.MaxPlayerInstances`、`RequiredBuilding`、`UnlocksFromEffect`；`ProjectPrereqs` | 结构已查询；提丰 `src/Core/TsoDTE_Project.sql` 有文明专属项目解锁先例 | 单次、前后顺序、城市范围及科技前置待原型 |
| 项目解锁修正 | `EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY`，参数 `ProjectType` | 提丰用自定义 DynamicModifier，避免依赖仅游戏模式定义的官方类型 | 可复用结构；使用白银私有ID |
| 项目完成事件 | `Events.CityProjectCompleted` | 知识库签名与提丰 `src/Scripts/TsoDTE_Project.lua` 一致 | 可参考，仍需白银事件筛选与取消处理 |
| 阶段状态存档 | `Player:SetProperty`、`City:SetProperty` 在 Gameplay 环境 | 知识库及塞西尔现有脚本 | 防重复、归属与恢复逻辑需单独设计 |
| 隐藏阶段建筑 | `CityBuildQueue:CreateBuilding` 为 Gameplay API；另有 `EFFECT_GRANT_BUILDING_IN_CITY_IGNORE` | 前者查到 API，后者为原版存在的发建筑效果 | 二选一先做小原型；查到方法名不代表已确认完整调用方式 |
| 游侠基础战斗/视野 | `Units.Combat`、`RangedCombat`、`Range`、`BaseMoves`、`BaseSightRange` | `DLC/Expansion2/Data/Expansion2_Units.xml` 原散兵：150锤、20/30、射程1、移动3、视野2、机械解锁 | 基础参照已核实，替代链及模型待做 |
| 忽略林地移动耗费 | `EFFECT_ADJUST_UNIT_IGNORE_TERRAIN_COST`，参数 `Ignore`、`Type` | `Base/Assets/Gameplay/Data/UnitPromotions.xml` 的 `RANGER_IGNORE_FOREST_MOVEMENT_PENALTY`，`Type=FOREST` | 对森林/雨林的实际覆盖、山丘叠加和晋升重复需实机测试 |

技术方案应优先复用已证实的整段 Collection—Effect—拥有者组合。查询工具显示 Class 的层级提示与官方先例冲突时，以具体官方组合和实机为准，不能凭名字重新拼一个看似合理的集合。

## 3. 三个需要先验证的难点

### 3.1 盟友商路是否只奖励预期的一方

官方政策同时配置 Origin 与 Destination 方向的修正，文本描述两城受益。白银的设计只奖励自己发出的路线，不能把两组全抄。

原型需比较：白银→盟友、盟友→白银、白银→友好但未结盟者、白银→普通外国、白银→宗主城邦、国内路线。记录两城产出与商路预览；联盟成立、到期、战争及读档后再检查。

如果原版特定 Effect 的实际语义无法满足单向设计，先调整为引擎能可靠表达的双向协议并重算数值，或另做定向 Lua 原型。不要把 Lua 补算当作已经验证的退路，仍需查询商路枚举与产出更新 API。

### 3.2 国家设施归属与恢复

`MaxPlayerInstances=1` 只能提供部分建造限制，不能自行解决敌人占领、迁都、夷平与旧城残留的问题。

建议一个玩家级阶段标记，加上唯一有效设施城市记录；所有修复与恢复按当前世界状态核对后处理，保持幂等。阶段不因事件重复通知而前进，重建不再发永久奖励。敌方不能持有有效设施，己方也不能同时在旧首都和新首都受益。

这是核心包最有可能增加 Lua 工作量的地方，因此排在 M0。若复杂恢复无法可靠完成，采用 master plan 中已写明的原首都收复恢复规则，保持玩家规则与实现一致。

### 3.3 一次性项目的进度、显示与 AI

已完成项目不得重新进入队列；取消项目不能发奖励；科技与阶段前置必须同时生效。提丰现有记录指出，直接给文明专属项目填市政前置，会导致其他文明的市政树出现项目图标，因此应复用专属解锁修正的表达，而非仅复制主表。

同时检查 AI 是否会投入数百生产力升级国家设施；若不会，先调整项目偏好与收益反馈。直接给 AI 免费完成会改变强度口径，不作为默认补救。

## 4. 官方数值参照与解释

- 书院基础27锤、原学院54锤；书院还有固定4科技及相邻区域惩罚。监控站保留普通学院的地形相邻，因而必须检查优质地形上的上限，不能只看平均树林数量。
- 本机毛利森林基础产能修正为+1，另有重商主义、保护地球的额外修正；白银只取基础档。
- 原版维斯特伐利亚银行政策存在联盟点机制，但内部 `Amount=1` 的文本对应每回合额外0.25联盟点。因此未把它猜成“+1点”或“+100%”写进白银能力。
- 葡萄牙的贸易强度可作外部设计参照，官方说明强调加强国际商路且限制沿海/港口目的地。具体百分比以本机数据为实施依据。官方来源：[2K 葡萄牙包公告](https://newsroom-asia.2k.com/news/civilizationr-vi-new-frontier-pass-portugal-pack-now-available-today)。

## 5. 现有项目共存核查

已读现有 README、提丰 master plan 及关键源码，并核查项目 action：

| 项目 | 已发现的关联 | 白银实现安排 |
|---|---|---|
| 塞西尔 | 伟人系统、方尖碑相邻；专有的文明百科人物界面 | 私有前缀；不改其伟人池；外交联动用单独兼容 action |
| 提丰 | 法师塔替代学院；世界议会决议；`UnitPanel` 替换 | 同类文明专属替代可并存；不重注册议会；核心不替换 UnitPanel |
| 梦境之城 | 每区域宜居度、尤里卡/鼓舞增强；城邦界面替换 | 不再提高尤里卡比例；核心不替换 CityStates 界面 |

提丰已有与塞西尔双向态度的实现：`TSODTyphonEmpire/src/Core/TsoDTE_Compat_Cecil.sql`。白银可参考结构，另设私有 ID，并只在相应 mod 启用时加载。提丰内部记录某 GUID 并不自动证明白银可以随意沿用；正式工程须从目标项目读取身份，且白银生成自己的新 GUID。

已核查：现有替代槽位、部分 UI 入口和可复用的脚本模式。尚未核查：四 mod 同局数据库完整合并、所有源文件冲突、其他第三方模组。不能把这次静态阅读写成“已验证兼容”。

## 6. DLC与模式范围

用户已确认以风云变幻为目标规则集，并要求兼顾现有三个 mod 同时启用。核心使用风云变幻及其正常内容，目标是避免额外强制购买某个领袖包。查询韩国、毛利或葡萄牙的实现用于参照，不代表直接引用它们私有资产。

若选保护区、外交区、披甲战士或专用 DLC 模型路线，先核对实际 DLC/补丁条件，再加 criteria 和替代资产方案。现有提丰对埃塞俄比亚包的依赖不自动成为白银依赖。

秘密结社、垄断与公司、英雄、戏剧时代、启示录等在核心稳定后做组合抽查；暂不承诺与区域大修或科技树大修完整兼容。

## 7. 实施后的检查清单

按用户技能先执行四项静态检查：`validate_mod.py`、`loc_audit.py`、`modifier_lint.py`、`lua_lint.py`；再用 `db_load_test.py` 检查真实数据库加载。未解析的 SQL 或未核实的修正不能归入“通过”。

新开局实机验证的必要场景：

1. 森林/雨林的工作、改良、砍伐和造林；政策翻倍；第三方区域相邻。
2. 国际、盟友、反向、城邦和国内商路，以及联盟变动。
3. 国家设施三个阶段、重复事件、取消、读档、失城、收复与恢复。
4. 游侠招募、侦察晋升、林地山丘、升级衔接和模型显示。
5. 人类和 AI 的项目建设；仅白银、与三个现有 mod 同局。
6. 富林与少林种子下的中期产出、后期科技修正、科技/外交胜利节奏。

Lua 核心使用 Gameplay 环境和持久 Property，不按 UI 的本地玩家分支改变游戏状态。联机同步和存档恢复仍需独立测试。特性新增修正应以新开局检查，旧存档不能替代。

## 8. 本轮交付范围

只新建 `TSODSilverEmpire/docs` 中三份 Markdown 策划/考据文档；没有改动既有三个 mod 或用户的 modding skill，没有生成 `.modinfo`，没有发布或部署。引擎实现细节以本表的验证级别为准。
