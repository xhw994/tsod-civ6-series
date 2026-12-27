# 塔尔隆德 · ID 与文件归属登记

> **统筹者独占**。子代理只读，不改。需要新 ID、新 LOC tag、新属性键时写进回报，由统筹者登记到这里。
> 依据：[master-plan.md](master-plan.md)（v0.3）、[research/terms-en.md](research/terms-en.md)、[names.md](names.md)、[dialogue-draft.md](dialogue-draft.md)、issue #70–#80、`tools/gen_civ6proj.py` 与 `src/` 里已有的文件。文件的动作、LoadOrder、criteria 以 `tools/gen_civ6proj.py` 为准，本表只登记文件名与归属。`.civ6proj`、`.civ6sln`、`*.Art.xml`、`docs/*`、`tools/*` 只由统筹者改。
> 包号就是 issue 号：#70 骨架、#71 文明底座①（生命静滞）、#72 底座②（秘银宝库、极限竞技场、秘银分部、账本）、#73 底座③（龙使与巨龙、增效剂）、#74 成年礼、#75 安达尔、#76 赫拉戈尔、#77 恩雅、#78 神圣祭典信条、#79 梅丽塔、#80 美术（Windows）。「统筹者」是集成、登记与改工程文件的一方。

## 1. Mod 身份与外部 ID

| 项 | 值 | 说明 |
|---|---|---|
| Mod GUID | `b2076a79-a97c-4a10-9bf3-f3249ae961fd` | 新生成，已与其余系列 mod 查重；`.civ6proj` 的 `Guid` 与将来的 `TSODTalrondeEmpire.Art.xml` 的 `<id>` 相同 |
| ProjectGuid | `72b4b6a5-7d1c-4878-8c39-e160138d7b1d` | ModBuddy 工程 GUID，`.civ6sln` 里大写 `{72B4B6A5-7D1C-4878-8C39-E160138D7B1D}` |
| 工程名 / 部署目录 | `TSODTalrondeEmpire` | 部署到 `Mods\TSODTalrondeEmpire\`；仓库目录 `mods/talronde-empire` |
| 工程文件 | `src/TSODTalrondeEmpire.civ6proj` | 由 `tools/gen_civ6proj.py` 按文件夹与文件名约定生成，增删文件后重跑；`--check` 只比对不写 |
| Mod 名 LOC | `LOC_TSOD_TALRONDE_MOD_TITLE` / `_TEASER` / `_DESCRIPTION` | 写在 `.civ6proj` 的 `LocalizedTextData` 里，**不进** `Texts/` |
| 作者署名 | `Brus Gwyn Fuchkyo` | 与系列其余 mod 相同 |
| 依赖 | 风云变幻 `4873eb62-8ccc-4574-b784-dda455e74e68`、迭起兴衰 `1B28771A-C749-434B-9053-D1380C553DE9` | `.civ6proj` 的 `Associations` |
| 塞西尔 mod id | `4883e185-c2d7-4031-aae3-b67e4e885a24` | 联动 `ModInUse` 用 |
| 提丰 mod id | `1e55d0b1-f5d9-48d4-a9b4-32e488b7bf21` | 同上 |
| 白银 mod id | `ee886c1e-b449-4f75-8fd6-c130914b33d6` | 同上 |
| 巴比伦包（英雄与传奇） | `8424840C-92EF-4426-A9B4-B4E0CB818049` | 不是依赖，只在英雄彩蛋的 criteria 里作 `ModInUse` |
| criteria | `TsoDTL_Expansion2` = `RuleSetInUse RULESET_EXPANSION_2` | 数据、脚本、界面动作都挂它；文本、图标、颜色动作不挂 |
| 联动的条件 | 没有单独的 criteria：`Compat/TsoDTL_Compat_Leaders.sql` 随 `TsoDTL_Expansion2` 总是加载，只给 `Leaders` 表里查得到的对方领袖写行 | LoadOrder 18700 晚于对方 mod 的数据（100–17100），对方没装时一行都不写 |
| criteria | `TsoDTL_HeroesMode` = `ModInUse <巴比伦包>` + `RuleSetInUse RULESET_EXPANSION_2` + `ConfigurationValueMatches Game / GAMEMODE_HEROES = 1` | 梅丽塔彩蛋；未开英雄模式时这些文件都不加载 |

联动要引用的对方 ID（对方的 ID 不含 `TALRONDE`，只在这一节与联动文件的参数里出现）：

| 对象 | 文明 | 领袖 | 领袖特性 |
|---|---|---|---|
| 塞西尔 | `CIVILIZATION_TSOD_CECIL_EMPIRE` | `LEADER_TSOD_GAWAIN_CECIL` | `TRAIT_LEADER_TSOD_GAWAIN_CECIL` |
| 提丰 | `CIVILIZATION_TSOD_TYPHON_EMPIRE` | `LEADER_TSOD_ROSETTA_AUGUSTUS` | `TRAIT_LEADER_TSOD_ROSETTA_AUGUSTUS` |
| 白银 | `CIVILIZATION_TSOD_SILVER_EMPIRE` | `LEADER_TSOD_BELSETIA_MORNINGSTAR` | `TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR` |

## 2. 前缀约定

| 类 | 前缀 / 写法 |
|---|---|
| 文件名 | `TsoDTL_` |
| 修正、属性键、AI 清单、相邻加成 `YieldChangeId`、百科分组与页面 ID | `TSOD_TALRONDE_` |
| 需求 / 需求组 | `REQ_TSOD_TALRONDE_` / `REQSET_TSOD_TALRONDE_` |
| 自建修正类型（`DynamicModifiers`） | `MODIFIER_TSOD_TALRONDE_` |
| 内容类型 | `<类型>_TSOD_TALRONDE_<名>`，见 §3 |
| 颜色 | `COLOR_PLAYER_TSOD_TALRONDE_<领袖>_PRIMARY` / `_SECONDARY` |
| 城名、市民名 | `LOC_CITY_NAME_TSOD_TALRONDE_NNN`、`LOC_CITIZEN_NAME_TSOD_TALRONDE_NNN` |
| LOC tag | 类型派生的 `LOC_<类型 ID>_NAME` / `_DESCRIPTION` / `_SHORT_NAME`；包内自定的 `LOC_TSOD_TALRONDE_<包键>_*` |
| EXECUTE_SCRIPT 命令（Gameplay 里同名 `GameEvents` 处理器） | `TSOD_TALRONDE_<动作>` |
| XLP 包 | `TsoDTL_*` |
| 图集 | `ICON_ATLAS_TSOD_TALRONDE_*` |

- **所有数据库标识符必须含 `TALRONDE`**（类型、特性、修正、需求、需求组、颜色、城名、LOC tag、属性键；每条数据库行至少有一列含它），这样 `db_load_test.py --prefix TALRONDE` 只清自己的行（`docs/series-map.md` §3）。`tests/skeleton_tests.lua` 检查 SQL 里每个含 `TSOD` 的标识符都含 `TALRONDE`。
- 修正、需求、需求组的具体 ID 由各包在自己的前缀族下自定，不必预先登记；**跨包引用的必须登记在这里**。各包只用自己的前缀族，防止撞名：

| 包 | 修正 / 需求 / 自定 LOC 的前缀族（接在 `TSOD_TALRONDE_` 之后） |
|---|---|
| #71 | `STASIS_`、`EGG_`；跨包的 `CITY_ECSTATIC`（只登记为 `REQ_` / `REQSET_`） |
| #72 | `VAULT_`、`BRANCH_`、`ARENA_`、`LEDGER_` |
| #73 | `DRAGON_`、`STIM_` |
| #74 | `RITE_`、`COMING_OF_AGE_`、`AWAKENING_`、`ORDEAL_`；`REQSET_TSOD_TALRONDE_NOT_ENYA` |
| #75 / #76 / #77 | `ANDAR_` / `HERAGOR_` / `ENYA_`（含议程、AI 清单） |
| #78 | `FESTIVAL_` |
| #79 | `MELITA_` |
| 联动（`Compat/TsoDTL_Compat_Leaders.sql`） | `<CECIL / TYPHON / SILVER>_<领袖>_`，需求与需求组同前缀，不跨文件共用 |

- **属性键**由 Gameplay 脚本读写，界面只读。`GetProperty` 取不到时返回 nil，一律按 0 处理；对没用到的玩家槽（`Players[i]` 为 nil）读属性前必须判空。
- **极夜熄灯期间的暂停统一读玩家属性 `TSOD_TALRONDE_RITE_STATE`，不跨文件调函数**（§3.11）。

## 3. 内容 ID 登记

「ID」列只放本 mod 自建的标识符；官方 ID、规则说明写在「内容」列。

### 3.1 文明、领袖、颜色与前端条目

| 内容 | ID | 所属包 |
|---|---|---|
| 文明 | `CIVILIZATION_TSOD_TALRONDE` | #70 建，#71 接手 |
| 文明能力 | `TRAIT_CIVILIZATION_TSOD_TALRONDE` | #70 建壳（`Civilization.sql`），#71 在 `CivTrait.sql` 填修正 |
| 领袖 | `LEADER_TSOD_TALRONDE_ANDAR`、`LEADER_TSOD_TALRONDE_HERAGOR`、`LEADER_TSOD_TALRONDE_ENYA` | #70 |
| 领袖能力 | `TRAIT_LEADER_TSOD_TALRONDE_ANDAR`、`TRAIT_LEADER_TSOD_TALRONDE_HERAGOR`、`TRAIT_LEADER_TSOD_TALRONDE_ENYA` | #70 建壳；#75 / #76 / #77 在各自 Core 文件填修正 |
| 玩家色（每位领袖一组，`PlayerColors` 行以领袖类型为键） | `COLOR_PLAYER_TSOD_TALRONDE_ANDAR_PRIMARY`、`COLOR_PLAYER_TSOD_TALRONDE_ANDAR_SECONDARY`、`COLOR_PLAYER_TSOD_TALRONDE_HERAGOR_PRIMARY`、`COLOR_PLAYER_TSOD_TALRONDE_HERAGOR_SECONDARY`、`COLOR_PLAYER_TSOD_TALRONDE_ENYA_PRIMARY`、`COLOR_PLAYER_TSOD_TALRONDE_ENYA_SECONDARY` | #70；取值在地图上确认后由 #80 定稿 |
| 首都名（城名序列第 1 个） | `LOC_CITY_NAME_TSOD_TALRONDE_001` | #70 建，#71 接手 |
| 前端条目（每位领袖一行 `Players`，共 3 行；特色项 `PlayerItems` 共 12 行，见 §5.6） | `Core/TsoDTL_Config.sql` | #70 建；`PlayerItems` 12 行由统筹者写在同一文件的第 2 节 |

### 3.2 生命静滞、城名与欣喜若狂（#71）

| 内容 | ID | 所属包 |
|---|---|---|
| 城名 002–020（首都 001 在 §3.1；共 20 个，英文见 §7.1） | `LOC_CITY_NAME_TSOD_TALRONDE_002` 至 `_020` | #71 |
| 市民名（只用原著层：纯血巨龙 001–008、圣龙公国龙裔 009–015，见 [names.md](names.md) §6） | `LOC_CITIZEN_NAME_TSOD_TALRONDE_001` 至 `_015` | #71 |
| 欣喜若狂的需求与需求组（Lua 每回合在市中心地块写属性 `TSOD_TALRONDE_ECSTATIC`，修正读该标记；#78 引用） | `REQ_TSOD_TALRONDE_CITY_ECSTATIC`、`REQSET_TSOD_TALRONDE_CITY_ECSTATIC` | #71 |
| 备用龙卵资源（未建：没有项目需要 `PrereqResource` 门禁；库存真值在玩家属性 `EGGS`，需要时再建） | `RESOURCE_TSOD_TALRONDE_EGG` | #71 |
| 增长停滞与每人口补粮修正、雪地冻土产出修正（生产力、金币各 1 条）、对应需求与需求组（仅 #71 内部使用；「相邻任意区域」的需求组由 `Core/TsoDTL_Dynamic.sql` 按 `Districts` 生成） | `TSOD_TALRONDE_STASIS_*`、`REQ_TSOD_TALRONDE_STASIS_*`、`REQSET_TSOD_TALRONDE_STASIS_*` | #71 |
| 认领与自动分配的界面文本、特质名「生命静滞」（英文 Life Suspension） | `LOC_TSOD_TALRONDE_STASIS_NAME`、`LOC_TSOD_TALRONDE_EGG_{CLAIM_NAME,CLAIM_DESCRIPTION,STOCK,HATCH,FAIL_EMPTY,PAUSED,AUTO_NAME,AUTO_ON_DESCRIPTION,AUTO_OFF_DESCRIPTION}`；图标 `ICON_TSOD_TALRONDE_EGG_CLAIM`、`ICON_TSOD_TALRONDE_EGG_AUTO`（后者是官方自动化图标的别名） | #71 |
| 龙使与纯血巨龙：形态能力 `ABILITY_TSOD_TALRONDE_DRAGON_FORM_ENVOY/_DRAGON`、时代战力能力 `ABILITY_TSOD_TALRONDE_DRAGON_ERA_{CLASSICAL,MEDIEVAL,RENAISSANCE,INDUSTRIAL,MODERN,INFORMATION}`、修正 `TSOD_TALRONDE_DRAGON_ENVOY_NO_ATTACK/_ENTER_LANDS`、`_DRAGON_FORM_IGNORE_TERRAIN/_MOVE`、`_DRAGON_ERA_<ERA>_STRENGTH`、`_STIM_STRENGTH`、`_STIM_MOVE`（均 #73 内部）；LOC 族 `LOC_ABILITY_TSOD_TALRONDE_DRAGON_FORM_*`、`LOC_TSOD_TALRONDE_DRAGON_*`、`LOC_TSOD_TALRONDE_STIM_*`；图标 `ICON_TSOD_TALRONDE_DRAGON_SWITCH`、`_STIM_INJECT`（后者是官方大科学家行动图标的别名）；新造英文词 Human Form、Dragon Form、Take Dragon Form、Take Human Form、Inject Enhancer | #73 |
| 成年礼：项目 `PROJECT_TSOD_TALRONDE_COMING_OF_AGE`（Cost 500，`UnlocksFromEffect`，解锁科技 `TECH_INDUSTRIALIZATION` 在 `Core/TsoDTL_Rite.sql` 一处）、`MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT`、`TSOD_TALRONDE_COMING_OF_AGE_ALLOW`、`REQ_TSOD_TALRONDE_NOT_ENYA`（#76、#78 可复用）、`REQSET_TSOD_TALRONDE_NOT_ENYA`、`REQ_TSOD_TALRONDE_COMING_OF_AGE_TECH`、`REQSET_TSOD_TALRONDE_COMING_OF_AGE_UNLOCK`；单位 `UNIT_TSOD_TALRONDE_{RAMPANT_GUARDIAN,ELEMENTAL_ABERRATION,DERANGED_DRAGON_1,_2,_3}`（`_3` 默认不用）、能力 `ABILITY_TSOD_TALRONDE_ORDEAL`、`_ORDEAL_WARD`（紧邻怪群或 Boss 的使徒不能招降）、`ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET`（`POLICY_DISCIPLINE` 持卡方作战单位对试炼怪物抵消纪律卡加成）、`_ORDEAL_ERA_<CLASSICAL…INFORMATION>`；终局回报位修正 `TSOD_TALRONDE_AWAKENING_{PRODUCTION,SCIENCE}_{1,2,4,8,16,32,64}`；载体 `BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START/_END`（贴图 `MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START/_END`）；通知槽 `USER_DEFINED_8`（开始，仅人类）、`USER_DEFINED_9`（完成，仅人类），图标用官方 `ICON_ATLAS_NOTIFICATIONS` 89 与 `ICON_ATLAS_EXPANSION1_NOTIFICATIONS` 0；LOC 族 `LOC_PROJECT_TSOD_TALRONDE_COMING_OF_AGE_*`、`LOC_UNIT_TSOD_TALRONDE_<怪物>_*`、`LOC_ABILITY_TSOD_TALRONDE_ORDEAL_*`、`LOC_ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET_*`、`LOC_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_*`、`LOC_TSOD_TALRONDE_RITE_{START,END}_{SUMMARY,MESSAGE}` | #74 |
| 成年礼免疫的数据行：纪律卡抵消的需求与需求组、授予与数值修正、使徒不能招降的修正 | `REQ_TSOD_TALRONDE_OPPONENT_IS_ORDEAL`、`REQ_TSOD_TALRONDE_OPPONENT_IS_BARBARIAN`、`REQSET_TSOD_TALRONDE_BARBARIAN_ORDEAL_OPPONENT`、`TSOD_TALRONDE_DISCIPLINE_GRANT_OFFSET`、`TSOD_TALRONDE_DISCIPLINE_OFFSET_STRENGTH`、`TSOD_TALRONDE_ORDEAL_WARD_NO_CONVERSION` | #74 |
| 分部奢侈品副本：每种奢侈品（含别的 mod 与伟人、城邦给的）一个专属资源 `RESOURCE_TSOD_TALRONDE_COPY_<资源类型第 10 个字符起>`（RESOURCECLASS_ARTIFACT，Happiness 照原品，Frequency 0，不进交易界面又给宜居度），由 `Core/TsoDTL_Dynamic.sql` 生成；名称 `LOC_TSOD_TALRONDE_COPY_<同上>_NAME` 由 `Texts/TsoDTL_Text_Dynamic.sql` 按每个奢侈品名称生成「<原名>（分部副本）」 | #72 |
| 秘银分部：额外命令参数 `CityOwner`（SYNC_LEDGER）、事件 `TSOD_TALRONDE_ADD_BRANCH_UNIT`（运行时追加商人白名单，#73 并入用）、邻接 `TSOD_TALRONDE_VAULT_ENTERTAINMENT_GOLD`、`_VAULT_WATER_PARK_GOLD`、竞技场标记备选 `REQ_/REQSET_TSOD_TALRONDE_ARENA_COVERED`、`TSOD_TALRONDE_ARENA_COVER_AMENITY`（`ARENA_COVER_MODE=false` 时休眠）、历史时刻 `MOMENT_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT`、`MOMENT_BUILDING_TSOD_TALRONDE_EXTREME_ARENA`、界面 `TsoDTL_IG_UI_BranchActions`、`TsoDTL_IG_UI_Ledger`；英文名「Mithril Ledger」（秘银总账，自拟待定） | #72 |
| 认领龙卵（城市按钮）与自动分配开关 | 命令 `TSOD_TALRONDE_CLAIM_EGG`、`TSOD_TALRONDE_SET_AUTO_CLAIM` | #71 |

### 3.3 秘银宝库、极限竞技场与秘银分部（#72）

| 内容 | ID | 所属包 |
|---|---|---|
| 特色区域（替代商业中心 `DISTRICT_COMMERCIAL_HUB`，半价、「货币」解锁、可建雪地冻土） | `DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT` | #72 |
| 区域特性 | `TRAIT_CIVILIZATION_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT` | #72 |
| 特色建筑（替代竞技场 `BUILDING_ARENA`；辐射型） | `BUILDING_TSOD_TALRONDE_EXTREME_ARENA` | #72 |
| 建筑特性 | `TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA` | #72 |
| 相邻加成（秘银宝库与娱乐中心） | `TSOD_TALRONDE_VAULT_*`（`YieldChangeId`） | #72 |
| 极限竞技场的辐射与宜居度增强（半径符号 R_ARENA；实现候选 `Buildings.RegionalRange` 或 Lua 属性标记，见 master-plan §5.2） | 修正族 `TSOD_TALRONDE_ARENA_*`（含雪地冻土文化相邻 `TSOD_TALRONDE_ARENA_CULTURE_{SNOW,SNOW_HILLS,TUNDRA,TUNDRA_HILLS}`、说明 `LOC_TSOD_TALRONDE_ARENA_ADJACENCY_CULTURE`）；走属性标记时用地块属性 `TSOD_TALRONDE_ARENA_COVER` | #72 |
| 备用份额资源（`RESOURCECLASS_ARTIFACT`，只在需要 `PrereqResource` 门禁时建行；份额真值在玩家属性 `BRANCH_SHARES`） | `RESOURCE_TSOD_TALRONDE_BRANCH_SHARE` | #72 |
| 开设秘银分部（单位按钮） | 命令 `TSOD_TALRONDE_OPEN_BRANCH` | #72 |
| 首建历史时刻（`MomentIllustrations` 行，`MOMENT_ILLUSTRATION_UNIQUE_DISTRICT` / `_UNIQUE_BUILDING`） | 贴图名见 §8 | #72 |

### 3.4 秘银龙使、纯血巨龙与增效剂（#73）

| 内容 | ID | 所属包 |
|---|---|---|
| 人形单位（低维护，可入和平外国） | `UNIT_TSOD_TALRONDE_MITHRIL_ENVOY` | #73 |
| 龙形单位（精英近战，高维护） | `UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON` | #73 |
| 单位特性（两个特色单位独立，不替代官方单位） | `TRAIT_CIVILIZATION_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY`、`TRAIT_CIVILIZATION_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON` | #73 |
| 龙形态单位标签（增效剂只作用于带此标签的单位） | `CLASS_TSOD_TALRONDE_DRAGON` | #73 |
| 增效剂能力；战后疲惫（是否设置由 balance-analysis 决定，设置时用此 ID） | `ABILITY_TSOD_TALRONDE_STIMULANT`、`ABILITY_TSOD_TALRONDE_STIMULANT_FATIGUE` | #73 |
| 形态切换、注入增效剂 | 命令 `TSOD_TALRONDE_SWITCH_FORM`、`TSOD_TALRONDE_INJECT_STIMULANT` | #73 |
| 首建历史时刻（纯血巨龙，`MOMENT_ILLUSTRATION_UNIQUE_UNIT`） | 贴图名见 §8 | #73 |

### 3.5 成年礼（#74）

| 内容 | ID | 所属包 |
|---|---|---|
| 国家项目 | `PROJECT_TSOD_TALRONDE_COMING_OF_AGE` | #74 |
| 项目解锁修正（挂文明能力；恩雅用需求组排除） | `TSOD_TALRONDE_COMING_OF_AGE_ALLOW` | #74 |
| 自建修正类型（包装 `EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY`；#78 的项目解锁复用，Belief 动作晚于 Core 动作加载） | `MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT` | #74 |
| 排除恩雅的需求组 | `REQSET_TSOD_TALRONDE_NOT_ENYA` | #74 |
| 失控神卫（怪群） | `UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN` | #74 |
| 元素畸变体（怪群） | `UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION` | #74 |
| 错乱之龙化身（Boss 的三个阶段） | `UNIT_TSOD_TALRONDE_DERANGED_DRAGON_1`、`_2`、`_3` | #74 |
| 怪群与 Boss 的标签、能力 | `CLASS_TSOD_TALRONDE_ORDEAL`、`ABILITY_TSOD_TALRONDE_ORDEAL` | #74 |
| 斩神破茧的永久终局爆发 | 修正族 `TSOD_TALRONDE_AWAKENING_*` | #74 |
| 历史时刻载体：开始时刻（启动时授予） | `BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START`（`InternalOnly = 1`、`MustPurchase = 1`） | #74 |
| 历史时刻载体：结束时刻（Boss 被击杀时授予） | `BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_END`（同上） | #74 |
| 两个载体各自的特性（挂文明，否则时刻不触发） | `TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START`、`TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_END` | #74 |
| 成年礼启动通知（`NotificationTypes.USER_DEFINED_8`；开始时刻的名称 D15 选定后写入） | `LOC_TSOD_TALRONDE_RITE_START_SUMMARY`、`LOC_TSOD_TALRONDE_RITE_START_MESSAGE` | #74 |
| 成年礼完成通知（`NotificationTypes.USER_DEFINED_9`；结束时刻固定为「临别叮嘱」） | `LOC_TSOD_TALRONDE_RITE_END_SUMMARY`、`LOC_TSOD_TALRONDE_RITE_END_MESSAGE` | #74 |
| 通知图标定义 `ICON_NOTIFICATION_USER_DEFINED_8`、`ICON_NOTIFICATION_USER_DEFINED_9`（名字由引擎按槽位固定；指向官方通知图集） | `Icons/TsoDTL_Icons_Notifications.sql` | #74 |

**通知槽位**：官方 `NotificationTypes.USER_DEFINED_1..9`，不登记自定义通知类型（实机不显示）。提丰占 1–5，白银占 6–7，塞西尔与梦境之城不用槽位；塔尔隆德用 **8（成年礼启动）与 9（成年礼完成）**，两个槽位都归 #74。#71、#72、#73 不使用通知槽，龙卵、库存、分部、增效剂的状态在城市按钮、单位按钮与账本窗口里显示。

### 3.6 安达尔（#75）

| 内容 | ID | 所属包 |
|---|---|---|
| 议程（ID 按领袖取，不随议程显示名「还款日」变化） | `AGENDA_TSOD_TALRONDE_ANDAR` | #75 |
| 议程特性 | `TRAIT_AGENDA_TSOD_TALRONDE_ANDAR` | #75 |
| 议程互斥（`ExclusiveAgendas`；官方议程，态度修正照这两条抄，同时抽到会重复计） | 官方 `AGENDA_BILLIONAIRE`、`AGENDA_BACKSTAB_AVERSE` | #75 |
| 议程态度修正：喜欢与他有商路往来的文明（`MODIFIER_PLAYER_DIPLOMACY_TRADE_RELATIONS`，`BonusPerRoute` 1、`TradeBonus` 3、`NoTradePenalty` 0、`OnlyInboundTrade` 1）；讨厌突袭宣战的文明（`MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER`，−10，每 10 回合回 1） | `TSOD_TALRONDE_ANDAR_AGENDA_TRADE`、`TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR` | #75 |
| 全额追讨能力（`Inactive = 1`，类型标签是官方 `CLASS_ALL_COMBAT_UNITS`；脚本在有未了结的违约期间给安达尔的每个战斗单位开启，只在守方格带 `TSOD_TALRONDE_ANDAR_DEBTOR_HERE` 时生效） | `ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE` | #75 |
| 全额追讨的战斗力修正（Amount = ANDAR_DEFAULT_CS） | `TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH` | #75 |
| 违约国一侧的能力与修正（`Inactive = 1`，脚本开给违约国全部战斗单位；进攻带 `TSOD_TALRONDE_ANDAR_CREDITOR_HERE` 的格时减 ANDAR_DEFAULT_CS） | `ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED`、`TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH` | #75 |
| 追讨两侧的需求与需求组 | `REQ_TSOD_TALRONDE_ANDAR_ATTACKING`、`_DEBTOR_HERE`、`_CREDITOR_HERE`、`REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_DEBTOR`、`_ATTACKS_CREDITOR` | #75 |
| 金币买区域：外层修正挂领袖特性（`MODIFIER_PLAYER_CITIES_ATTACH_MODIFIER`，条件是城里有秘银宝库），内层是官方承包商效果 `MODIFIER_CITY_ADJUST_CAN_PURCHASE_DISTRICTS` | `TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS`、`TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS_IN_CITY`、`REQ_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT`、`REQSET_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT` | #75 |
| 保管金加成、外交能见度、信用利差、违约返金 | 不建数据库修正，全部在 `Scripts/TsoDTL_Andar.lua`，状态在玩家属性（§3.11） | #75 |
| AI 清单与议程伪产出清单（策略偏好外交、文化胜利；区域与建筑偏好秘银宝库、极限竞技场；单位偏好秘银龙使与商人） | `TSOD_TALRONDE_ANDAR_VICTORIES`、`_DISTRICTS`、`_BUILDINGS`、`_UNITS`、`_AGENDA_PSEUDOYIELDS` | #75 |

### 3.7 赫拉戈尔（#76）

| 内容 | ID | 所属包 |
|---|---|---|
| 议程（显示名「迈向星空」）、议程特性 | `AGENDA_TSOD_TALRONDE_HERAGOR`、`TRAIT_AGENDA_TSOD_TALRONDE_HERAGOR` | #76 |
| 议程互斥（`ExclusiveAgendas`，官方） | `AGENDA_TECHNOPHILE`、`AGENDA_FLAT_EARTHER` | #76 |
| 议程态度修正：科技值高于基准 +8、低于基准 −8（需求组是官方 `PLAYER_HAS_HIGH_SCIENCE` / `PLAYER_HAS_LOW_SCIENCE`） | `TSOD_TALRONDE_HERAGOR_AGENDA_HIGH_SCIENCE`、`TSOD_TALRONDE_HERAGOR_AGENDA_LOW_SCIENCE` | #76 |
| 人口科研：十档，第 n 档读市中心地块属性 `TSOD_TALRONDE_HERAGOR_SCI_<n>`（§3.11），`MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_MODIFIER`，科技值 +4%，挂领袖特性 | `REQ_TSOD_TALRONDE_HERAGOR_SCI_<1–10>`、`REQSET_TSOD_TALRONDE_HERAGOR_SCI_<1–10>`、`TSOD_TALRONDE_HERAGOR_SCI_<1–10>` | #76 |
| 提前解锁成年礼（科技 `TECH_PRINTING`；用 #74 的 `MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT`，项目 `PROJECT_TSOD_TALRONDE_COMING_OF_AGE`）；挂领袖特性 | `REQ_TSOD_TALRONDE_HERAGOR_UNLOCK_TECH`、`REQSET_TSOD_TALRONDE_HERAGOR_UNLOCK`、`TSOD_TALRONDE_HERAGOR_COMING_OF_AGE_ALLOW` | #76 |
| 成年礼完成后由脚本用 `Player:AttachModifierByID` 挂上的修正（不在特性上）：揭开全图（`MODIFIER_PLAYER_EXPLORE_ENTIRE_MAP`，`RunOnce`、`Permanent`）；太空竞赛项目生产力阶梯（`MODIFIER_PLAYER_CITIES_ADJUST_SPACE_RACE_PROJECTS_PRODUCTION`，Amount = 档位 × 5） | `TSOD_TALRONDE_HERAGOR_REVEAL_MAP`、`TSOD_TALRONDE_HERAGOR_SPACE_<1,2,4,8,16>` | #76 |
| 代理发射项目（路线 `PROXY` 用：造价 1、`SpaceRace = 1`、每位玩家 1 个、`UnlocksFromEffect = 1`；完成效果是官方 `PROJECT_COMPLETION_EXPLORE_ENTIRE_MAP`）与它的解锁修正 | `PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH`、`TSOD_TALRONDE_HERAGOR_LAUNCH_ALLOW` | #76 |
| AI 清单与议程伪产出清单（策略偏好科技胜利；区域偏好校园、宇航中心；建筑偏好图书馆、大学、研究实验室；项目偏好官方 `PROJECT_LAUNCH_EARTH_SATELLITE`） | `TSOD_TALRONDE_HERAGOR_VICTORIES`、`_DISTRICTS`、`_BUILDINGS`、`_PROJECTS`、`_AGENDA_PSEUDOYIELDS` | #76 |
| 人类玩家的发射排队与完成请求（无数据行）：界面脚本、命令（§3.12）、属性（§3.11） | `UI/TsoDTL_HeragorLaunch`、`TSOD_TALRONDE_HERAGOR_FINISH_LAUNCH`、`TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT` | #76 |

火箭发射走哪条路线由 `Scripts/TsoDTL_Heragor.lua` 顶部的 `LAUNCH_ROUTE` 定，当前值 `SPACEPORT`（官方宇航中心加官方卫星项目）；`PROXY` 用上表的代理项目。依据见 §10.1。官方数据 `TECH_ROCKETRY`、`DISTRICT_SPACEPORT`、`PROJECT_LAUNCH_EARTH_SATELLITE` 只被引用，不改。

### 3.8 恩雅（#77）

| 内容 | ID | 所属包 |
|---|---|---|
| 议程（显示名「选择和试错」）、议程特性 | `AGENDA_TSOD_TALRONDE_ENYA`、`TRAIT_AGENDA_TSOD_TALRONDE_ENYA` | #77 |
| 议程互斥（`ExclusiveAgendas`，官方） | `AGENDA_DARWINIST` | #77 |
| 议程态度修正：不是好战者 +5、好战者 −8（需求组是官方 `PLAYER_NOT_WARMONGER_SUBJECT` / `PLAYER_IS_WARMONGER_SUBJECT`） | `TSOD_TALRONDE_ENYA_AGENDA_NOT_WARMONGER`、`TSOD_TALRONDE_ENYA_AGENDA_WARMONGER` | #77 |
| 永恒大屏障·寒地产出：雪地、雪丘、冻土、冻土丘四条地形需求并成一个 `ANY` 需求组；文化 +1、生产力 +1（`MODIFIER_PLAYER_ADJUST_PLOT_YIELD`） | `REQ_TSOD_TALRONDE_ENYA_TERRAIN_{SNOW,SNOW_HILLS,TUNDRA,TUNDRA_HILLS}`、`REQSET_TSOD_TALRONDE_ENYA_COLD_TERRAIN`、`TSOD_TALRONDE_ENYA_COLD_CULTURE`、`TSOD_TALRONDE_ENYA_COLD_PRODUCTION` | #77 |
| 永恒大屏障·魅力：整座城 +2（`MODIFIER_PLAYER_CITIES_ADJUST_CITY_APPEAL`；挑城靠市中心地块属性 `TSOD_TALRONDE_ENYA_COLD`） | `REQ_TSOD_TALRONDE_ENYA_COLD_CITY`、`REQSET_TSOD_TALRONDE_ENYA_COLD_CITY`、`TSOD_TALRONDE_ENYA_COLD_APPEAL` | #77 |
| 永恒大屏障·本国领土内的己方战斗单位：战斗力 +5（非活动能力，无名称与说明，由 `MODIFIER_PLAYER_UNITS_GRANT_ABILITY` 授予）、每回合额外回血 10（`MODIFIER_PLAYER_UNITS_ADJUST_HEAL_PER_TURN`，`Type = FRIENDLY`，不带对象条件）；战斗力的需求组用官方 `UNIT_IN_OWNER_TERRITORY_REQUIREMENT` | `ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD`、`TSOD_TALRONDE_ENYA_GRANT_SHIELD`、`TSOD_TALRONDE_ENYA_SHIELD_STRENGTH`、`TSOD_TALRONDE_ENYA_SHIELD_HEAL`、`REQSET_TSOD_TALRONDE_ENYA_UNIT_IN_OWN_TERRITORY` | #77 |
| 圣所仰望：溢出宜居度换文化与旅游，七位二进制位账本（Amount 1、2、4 … 64；位由市中心地块属性 `TSOD_TALRONDE_ENYA_SANCT_<0–6>` 开关） | `REQ_TSOD_TALRONDE_ENYA_CITY_CENTER`、`REQ_TSOD_TALRONDE_ENYA_SANCT_BIT_<0–6>`、`REQSET_TSOD_TALRONDE_ENYA_SANCT_CITY_<0–6>`、`REQSET_TSOD_TALRONDE_ENYA_SANCT_DISTRICT_<0–6>`、`TSOD_TALRONDE_ENYA_SANCT_CULTURE_<0–6>`（`MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_CHANGE`）、`TSOD_TALRONDE_ENYA_SANCT_TOURISM_<0–6>`（`MODIFIER_PLAYER_DISTRICTS_ADJUST_TOURISM_CHANGE`） | #77 |
| 分部单向旅游：五位二进制位账本（Amount 1、2、4、8、16 个百分点；位由首都市中心地块属性 `TSOD_TALRONDE_ENYA_BRANCH_<0–4>` 开关，玩家级需求数「拥有一个带该位的市中心」） | `REQ_TSOD_TALRONDE_ENYA_BRANCH_BIT_<0–4>`、`REQ_TSOD_TALRONDE_ENYA_BRANCH_PLAYER_<0–4>`（`REQUIREMENT_COLLECTION_COUNT_ATLEAST`，`COLLECTION_PLAYER_DISTRICTS`）、`REQSET_TSOD_TALRONDE_ENYA_BRANCH_DISTRICT_<0–4>`、`REQSET_TSOD_TALRONDE_ENYA_BRANCH_PLAYER_<0–4>`、`TSOD_TALRONDE_ENYA_BRANCH_TOURISM_<0–4>`（`MODIFIER_PLAYER_ADJUST_TOURISM`） | #77 |
| 屏蔽成年礼 | 靠 #74 的 `REQSET_TSOD_TALRONDE_NOT_ENYA`，本包不建 | #77 |
| AI 清单与议程伪产出清单（策略偏好文化胜利；区域偏好娱乐中心、水上乐园、剧院广场、秘银宝库；建筑偏好极限竞技场、竞技场、动物园、体育场；单位偏好秘银龙使） | `TSOD_TALRONDE_ENYA_VICTORIES`、`_DISTRICTS`、`_BUILDINGS`、`_UNITS`、`_AGENDA_PSEUDOYIELDS` | #77 |

### 3.9 神圣祭典信条（#78）

| 内容 | ID | 所属包 |
|---|---|---|
| 信条（全文明创教可选；追随者类，D9 已定，写进 `Beliefs`） | `BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL` | #78 |
| 城市项目（娱乐中心；`UnlocksFromEffect = 1`） | `PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL` | #78 |
| 城市项目（水上乐园） | `PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_WATER` | #78 |
| 城市项目（圣地） | `PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_HOLY_SITE` | #78 |
| 信条与项目的修正族（欣喜若狂压力增强用 #71 的 `REQSET_TSOD_TALRONDE_CITY_ECSTATIC`） | `TSOD_TALRONDE_FESTIVAL_*` | #78 |

信条与项目共用一个名字「神圣祭典」（Sacred Festival，§6）。

### 3.10 梅丽塔（#79，仅英雄与传奇模式；全部在 `Compat/TsoDTL_Compat_Heroes.sql` 与 `.lua`）

结构照白银索尔德林（`mods/silver-empire/docs/impl-plan-soldrin-hero.md`）：形态 1 是唯一真英雄，形态 2 是普通单位类型，英雄本体停放在身体之下。

| 内容 | ID | 所属包 |
|---|---|---|
| 英雄单位（人形贵宾专员，认领、寿命、遗物都挂它） | `UNIT_TSOD_TALRONDE_HERO_MELITA` | #79 |
| 蓝龙形态的普通单位类型（无英雄类别、不能训练、不能购买） | `UNIT_TSOD_TALRONDE_MELITA_DRAGON` | #79 |
| 英雄类别 | `HEROCLASS_TSOD_TALRONDE_MELITA` | #79 |
| 单位标签（`ABILITY_CLASS`） | `CLASS_HERO_TSOD_TALRONDE_MELITA` | #79 |
| 召唤项目 | `PROJECT_CREATE_HERO_TSOD_TALRONDE_MELITA` | #79 |
| 召唤修正（`MODIFIER_CITY_GRANT_HERO`） | `MODIFIER_CREATE_HERO_TSOD_TALRONDE_MELITA` | #79 |
| 官方英雄通用修正的复制行（神庙、神谕召回折扣，吉尔伽美什加速） | `MODIFIER_<官方名>_TSOD_TALRONDE_MELITA` | #79 |
| 召唤资格资源（`RESOURCECLASS_ARTIFACT`，`Frequency = 0`，不出现在交易、顶栏与报告页） | `RESOURCE_TSOD_TALRONDE_MELITA_PATRON` | #79 |
| 英雄象征物《带炫酷灯环的第三颗辅助心脏》 | `GREATWORK_HERO_SYMBOL_TSOD_TALRONDE_MELITA` | #79 |
| 英雄史诗《恶龙与骑士》（巨作名保留，Dylan 12-13） | `GREATWORK_HERO_EPIC_TSOD_TALRONDE_MELITA` | #79 |
| 形态能力（互斥，`Inactive = 1`，脚本保证任何时刻只有一个生效） | `ABILITY_TSOD_TALRONDE_MELITA_FORM_ENVOY`、`ABILITY_TSOD_TALRONDE_MELITA_FORM_DRAGON` | #79 |
| 普通身体的时代成长（八个时代） | `ABILITY_TSOD_TALRONDE_MELITA_ERA_1` 至 `_ERA_8` | #79 |
| 停放能力（英雄本体藏在身体之下） | `ABILITY_TSOD_TALRONDE_MELITA_PARKED` | #79 |
| 硬着陆的减益能力（一回合） | `ABILITY_TSOD_TALRONDE_MELITA_DAZED` | #79 |
| 修正族（形态、时代、拜访与硬着陆） | `TSOD_TALRONDE_MELITA_*`，远程攻击需求组 `REQSET_TSOD_TALRONDE_MELITA_RANGED_ATTACK` | #79 |
| 单位美术条目（`ArtDefs/Units.artdef`） | 单位 `UNIT_TSOD_TALRONDE_HERO_MELITA`（照巴比伦 `UNIT_HERO_HIMIKO`）、`UNIT_TSOD_TALRONDE_MELITA_DRAGON`；成员 `TSOD_MelitaHuman_Member`（官方女性伟大商人中世纪款）、`TSOD_MelitaDragon_Member`，染色 `TalrondeMelita_Purple`、`TalrondeDragon_Melita` | #79 |
| 命令 | `TSOD_TALRONDE_MELITA_SWITCH_ENVOY`、`TSOD_TALRONDE_MELITA_SWITCH_DRAGON`、`TSOD_TALRONDE_MELITA_CAST_SKILL` | #79 |

特技随形态决定（人形是拜访，龙形是硬着陆），目标由脚本选，命令不带坐标。

### 3.11 属性键

属性写在 Gameplay，界面只读。存读档以属性为准。

| 持有者 | 键 | 含义 | 写 | 读 |
|---|---|---|---|---|
| Player | `TSOD_TALRONDE_EGGS` | 龙卵库存 | #71 | #71 #72（账本）#74 |
| Player | `TSOD_TALRONDE_HATCH` | 孵化进度 | #71 | #71 #72（账本） |
| Player | `TSOD_TALRONDE_FREE_EGG_TURN` | 上次保底产卵回合 | #71 | #71 |
| Player | `TSOD_TALRONDE_AUTO_CLAIM` | 自动分配开关，0 或 1；开启后回合开始按权重分配库存 | #71 | #71 |
| Player | `TSOD_TALRONDE_HATCH_FRAC` | 孵化进度的小数部分（百分之一，0–99；整数部分在 `HATCH`） | #71 | #71 |
| Player | `TSOD_TALRONDE_HATCH_NEED` | H_HATCH 的镜像，供界面与账本读 | #71 | #71 #72（账本） |
| Player | `TSOD_TALRONDE_OPENING_DONE`、`TSOD_TALRONDE_TURN_DONE` | 开局投放已做、本回合已处理（读档幂等） | #71 | #71 |
| City | `TSOD_TALRONDE_FOUNDED_TURN`、`TSOD_TALRONDE_FLOOR_TURN` | 城归塔尔隆德的回合（溢出的城龄）、该城上次保底产卵回合 | #71 | #71 |
| Player | `TSOD_TALRONDE_BRANCH_SHARES` | 剩余秘银分部份额（已建成秘银宝库数减已开分部数） | #72 | #72 |
| Player | `TSOD_TALRONDE_STIM_UNTIL` | 增效剂到期回合 | #73 | #73 #72（账本） |
| Player | `TSOD_TALRONDE_STIM_READY` | 增效剂冷却结束回合 | #73 | #73 #72（账本） |
| Player | `TSOD_TALRONDE_RITE_STATE` | 成年礼状态：0 未启动；1 熄灯中；2 已完成。读到 1 的脚本暂停：孵化与溢出转化（#71）、分部收益（#72）、娱乐区溢出加成 | #74 | #71 #72 #74 |
| Player | `TSOD_TALRONDE_RITE_WAVE` | 已刷波次 | #74 | #74 |
| Player | `TSOD_TALRONDE_RITE_PHASE`、`_RITE_WAVE_TURN`、`_RITE_UNITS`、`_RITE_TURN`、`_RITE_AWAKENED`、`_RITE_MOMENT_START`、`_RITE_MOMENT_END` | 上次刷出的 Boss 阶段、上次波次回合、在场怪物单位编号（逗号串）、回合步进戳、终局回报百分比（附加后写入）、两个历史时刻已记录标记 | #74 | #74 |
| Player | `TSOD_TALRONDE_RITE_NOTICE_END` | 结束通知待发（1 = 下一个回合开始时发送槽 9，发后清除） | #74 | #74 |
| Player | `TSOD_TALRONDE_AI_SUPPLY_TURN` | AI 龙使补给上次送出的回合 | #73 | #73 |
| Unit | `TSOD_TALRONDE_RITE_UNIT` | 怪物所属的成年礼发起玩家编号 | #74 | #74 |
| Game | `TSOD_TALRONDE_RITE_FACTION` | 专属阵营分支用的玩家编号（默认分支不用） | #74 | #74 |
| Player | `TSOD_TALRONDE_RITE_BOSS` | Boss 单位编号 | #74 | #74 |
| Player | `TSOD_TALRONDE_RITE_SACRIFICE` | 献祭龙卵数（终局回报与 #76 的太空生产力乘数都按它） | #74 | #74 #76 |
| Player | `TSOD_TALRONDE_LEDGER_TURN` | 保管费统计表最近一次由界面同步的回合；界面监听全部相关变化后经命令 `TSOD_TALRONDE_SYNC_LEDGER` 请求 Gameplay 写入，读档后仍在 | #72 | #72 |
| Player | `TSOD_TALRONDE_DEBTS` | 债务账本条数；条目 `TSOD_TALRONDE_DEBTS_<i>`，编码见 §7.4 | #75 | #75 #72（账本） |
| Player | `TSOD_TALRONDE_ANDAR_SPREAD_REMAINDER`、`_ANDAR_SPREAD_TURN` | 信用利差尚未付出的千分位金币；上次付利差的回合 | #75 | #75 |
| Player | `TSOD_TALRONDE_ANDAR_WARBY_<玩家编号>`、`_ANDAR_VIS_<玩家编号>` | 安达尔与该玩家当前战争的宣战方编号；安达尔脚本上次对该玩家设置的外交能见度等级（引擎重算后与它不同，就不再收回） | #75 | #75 |
| Player | `TSOD_TALRONDE_KEEP_ITEM_PLUS` | 保管金领袖加成：单件值加成（安达尔玩家，取 `ANDAR_ITEM_PLUS`）；nil 按 0 | #75 | #72（收入公式只有一份） |
| Player | `TSOD_TALRONDE_BRANCH_OPEN`、`_BRANCH_NATIONS`、`_BRANCH_VAULTS`、`_BRANCH_REG`、`_BRANCH_SUMMARY`、`_BRANCH_UNITS`、`_BRANCH_COST`、`_KEEP_REMAINDER`、`_KEEP_TURN` | 秘银分部汇总：已开分部数、国家数、宝库数、登记串（`owner:city:x:y:copyIndex;…`，最后一段是副本资源的索引，不是真实奢侈品的索引，-1 表示没复制）、界面汇总串（`owner,city,state,feeThousandths,ww,nw,gw,relic,artifact;…`，state 0 正常 1 交战 2 熄灯暂停）、商人白名单（`;NAME;NAME;`）、开设费用、保管金千分位余数与结算回合 | #72 | #72；#75 读 `BRANCH_REG`，#77 读 `BRANCH_NATIONS` |
| Player（外国） | `TSOD_TALRONDE_BRANCH_HOSTED` | 该玩家的城里被开设的分部数 | #72 | #72 |
| Player | `TSOD_TALRONDE_HERAGOR_STACKS` | 人口科研已达的阶数（0–10，全国城市人口每 10 点一阶，不计龙卵） | #76 | #76 |
| Plot（市中心） | `TSOD_TALRONDE_HERAGOR_SCI_<1–10>` | 1 表示该国阶数不低于 n，0 反之；每回合对全部城市重写，第 n 档科研修正读它 | #76 | 对应修正 |
| Player | `TSOD_TALRONDE_HERAGOR_SPACE` | 已挂上的太空阶梯档位之和（修正不能撤回，读档只补缺的档） | #76 | #76 |
| Player | `TSOD_TALRONDE_HERAGOR_LAUNCH`、`_HERAGOR_SATELLITE`、`_HERAGOR_LAUNCH_CITY` | 发射状态（0 未开始、1 发射中、2 已发射）；官方卫星项目已完成标记（1）；承担发射项目的城市编号（未定时为 nil；发射中每次检查时，记录的城没有建成的宇航中心而别的城有，就改记那座城） | #76 | #76（含 `UI/TsoDTL_HeragorLaunch`） |
| Player | `TSOD_TALRONDE_HERAGOR_LAUNCH_PROJECT` | 界面现在可以排进发射城的项目类型名；发射城没有建成的所需区域或玩家没有前置科技时为空串（发射中每次检查时重写） | #76 | `UI/TsoDTL_HeragorLaunch` |
| Player | `TSOD_TALRONDE_HERAGOR_NO_SITE` | 1 表示已记过一次「全境没有可放宇航中心的地块」日志；放置成功后清 0 | #76 | #76 |
| Player | `TSOD_TALRONDE_HERAGOR_LAUNCH_TRIED` | 1 表示对队首的发射项目已经 `FinishProgress` 过一次，项目仍在队首时下一次检查改用 `AddProgress`；项目不在队首时清 0 | #76 | #76 |
| Player | `TSOD_TALRONDE_MELITA_HERO`、`_BODY`、`_FORM`、`_CHARGES`、`_DAMAGE`、`_MOVES`、`_LIFESPAN`、`_BX`、`_BY`、`_CAST_TURN`、`_SELECT` | 梅丽塔记录：英雄与当前身体的单位编号、形态（1 人形，2 龙形）、充能、伤害、移动力、剩余寿命、身体最后所在格、上次放特技的回合、界面要选中的单位编号。值全是数字 | #79 | #79（含 `UI/TsoDTL_MelitaActions_Heroes`） |
| Player | `TSOD_TALRONDE_MELITA_AI_TURN`、`_FLOAT_LINE` | AI 本回合已跑过的回合号；硬着陆浮字轮换序号 | #79 | #79 |
| Game | `TSOD_TALRONDE_MELITA_CLAIMED` | 认领梅丽塔的玩家编号 | #79 | #79 |
| Unit | `TSOD_TALRONDE_MELITA_DAZED_UNTIL` | 硬着陆减益的最后一回合 | #79 | #79 |
| City | `TSOD_TALRONDE_MELITA_VISITED_<玩家编号>` | 1：该玩家的梅丽塔已拜访过这座城 | #79 | #79（含界面） |
| Plot（市中心） | `TSOD_TALRONDE_ENYA_SANCT_<0–6>` | 城市溢出点数乘每点值（`ENYA_TOURISM_PER_OVERFLOW`）的二进制位，值上限 127，超出时夹住并记日志；文化与旅游修正读它 | #77 | 对应修正 |
| Plot（市中心） | `TSOD_TALRONDE_ENYA_COLD` | 1 表示市中心在雪地、雪丘、冻土或冻土丘上；魅力修正读它 | #77 | 对应修正 |
| Plot（首都市中心） | `TSOD_TALRONDE_ENYA_BRANCH_<0–4>` | 分部旅游百分比的二进制位，值上限 31；只写在首都（没有首都取第一座城）一处，换处时先清旧处 | #77 | 对应修正 |
| Player | `TSOD_TALRONDE_ENYA_BRANCH_PCT`、`_ENYA_ANCHOR` | 当前生效的分部旅游百分比（日志与界面用）；承载 `BRANCH_<0–4>` 的市中心地块索引加 1（0 表示没有） | #77 | #77 |
| Player（安达尔领袖的首个玩家） | `TSOD_TALRONDE_ANDAR_DEBTOR_PLOTS`、`_ANDAR_CREDITOR_PLOTS`、`_ANDAR_FORECLOSED` | 已打违约国标记的格号、已打安达尔标记的格号、已开违约能力的玩家号（读档后据此清理） | #75 | #75 |
| Plot | `TSOD_TALRONDE_ANDAR_DEBTOR_HERE`、`_ANDAR_CREDITOR_HERE` | 1：格上是违约国的战斗单位、城市中心或军营类区域 / 安达尔的战斗单位；只在有违约未了结时写 | #75 | 对应修正 |
| City | `TSOD_TALRONDE_STAMP_OWNER` | 盖计时戳时的主人玩家号；与现主人不同就重新盖戳 | #71 | #71 |
| Plot（市中心） | `TSOD_TALRONDE_ECSTATIC_BY` | `ECSTATIC` 标记写入者的玩家号加 1，0 表示无。#71 写塔尔隆德城；#78 写非塔尔隆德城时必须同时写该城主人的玩家号加 1 或 0，写成塔尔隆德玩家号的标记会被 #71 清掉 | #71、#78 | #71 |
| Unit | `TSOD_TALRONDE_RITE_WARD`、`_RITE_REFUND_TURN` | 脚本摘掉招降开关的使徒（到开关恢复为止）、该使徒上次退还传教次数的回合 | #74 | #74 |
| Player | `TSOD_TALRONDE_AI_FORM_TURN` | AI 切换龙形与注入增效剂上次执行的回合（挂 `PlayerTurnStartComplete`，单位移动力在 `PlayerTurnStarted` 时还是 0） | #73 | #73 |
| City（外国城） | `TSOD_TALRONDE_BRANCH` | 开设该城分部的玩家编号；nil 表示没有（每外国城限 1 家） | #72 | #72 #75 #77 |
| City（外国城） | `TSOD_TALRONDE_LEDGER_GW`、`TSOD_TALRONDE_LEDGER_RELIC`、`TSOD_TALRONDE_LEDGER_ARTIFACT` | 该城的巨作、遗物、文物件数（保管费统计表，来自界面同步）；保管金结算只读这几个键 | #72 | #72 |
| City | `TSOD_TALRONDE_FESTIVAL_*` | 神圣祭典同城冷却等（键名由 #78 定） | #78 | #78 |
| Unit | `TSOD_TALRONDE_FORM_STATE`、`_FORM_XP`、`_FORM_PROMOS` | 0 人形 1 龙形；仅 TYPE 模式：人形单位上记龙的经验与晋升（`;PROMOTION_X;`） | #73 | #73 |
| Player | `TSOD_TALRONDE_FORM_MODE`、`_FORM_SELECT`、`_FORM_TURN`、`_DRAGON_COUNT`、`_STIM_COST`、`_DRAGON_PARAMS` | 切换模式（`ABILITY` 或 `TYPE`，给 UI 读）、上次切换产生的新单位编号（UI 据此选中）、上次退维护费与 AI 补给回合、龙形态单位数（两种模式都对；#74 数龙军兵力读它，不按 `CLASS_TSOD_TALRONDE_DRAGON` 标签数）、下次注入总金币、参数串（切换移动力;增效剂回合;冷却;每龙金币） | #73 | #73 #74 |
| Plot（市中心） | `TSOD_TALRONDE_ECSTATIC` | 1 表示该城欣喜若狂，每回合重写；塔尔隆德玩家的城由 #71 写，#78 的神圣祭典对非塔尔隆德玩家城的写入由 #78 在自己的脚本里做（同键，只写非塔尔隆德玩家的城，互不覆盖） | #71（塔尔隆德城）、#78（其他玩家的城） | #71 #78 |
| Plot（己方市中心） | `TSOD_TALRONDE_ARENA_COVER` | 极限竞技场覆盖标记；只有走属性标记方案时才写 | #72 | 对应修正 |

### 3.12 命令与事件

| 命令（`UnitCommandTypes.EXECUTE_SCRIPT` 或 `PlayerOperations.EXECUTE_SCRIPT` 的 `OnStart`） | 用途 | 所属包 |
|---|---|---|
| `TSOD_TALRONDE_CLAIM_EGG` | 城市按钮「认领龙卵」 | #71 |
| `TSOD_TALRONDE_SET_AUTO_CLAIM` | 自动分配开关 | #71 |
| `TSOD_TALRONDE_OPEN_BRANCH` | 开设秘银分部 | #72 |
| `TSOD_TALRONDE_SYNC_LEDGER` | 界面把受影响城市的巨作、遗物、文物件数回传给 Gameplay，写入保管费统计表（`PlayerOperations.EXECUTE_SCRIPT`；只传城市编号与三个件数，规则在 Gameplay 里重新校验；一遍重算没有可报的城市时，发只带 `Stamp = 1` 的请求，只写 `LEDGER_TURN`） | #72 |
| `TSOD_TALRONDE_SWITCH_FORM` | 秘银龙使与纯血巨龙互换 | #73 |
| `TSOD_TALRONDE_INJECT_STIMULANT` | 注入增效剂 | #73 |
| `TSOD_TALRONDE_HERAGOR_FINISH_LAUNCH` | 发射项目已排到发射城队首，请 Gameplay 立即完成（`PlayerOperations.EXECUTE_SCRIPT`，不带参数；`UI/TsoDTL_HeragorLaunch` 发出） | #76 |
| `TSOD_TALRONDE_MELITA_SWITCH_ENVOY`、`TSOD_TALRONDE_MELITA_SWITCH_DRAGON`、`TSOD_TALRONDE_MELITA_CAST_SKILL` | 梅丽塔切换形态与放特技 | #79 |

界面只传单位或城市编号与目标坐标，规则在 Gameplay 里重新校验。

### 3.13 联动（#75–#77，写在塔尔隆德自己的 `Compat/` 与 `Texts/`，不改对方 mod）

| 内容 | ID | 所属包 |
|---|---|---|
| 双向态度修正（`MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER`，条件 `REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES`，挂各自领袖特性；取值草案见 dialogue-draft §4.3，D11 待点头） | `TSOD_TALRONDE_<MOD>_<领袖>_TO_<对方>`、`TSOD_TALRONDE_<MOD>_<对方>_TO_<领袖>`（`<MOD>` 为 `CECIL` / `TYPHON` / `SILVER`，`<对方>` 为 `GAWAIN` / `ROSETTA` / `BELSETIA`） | #75 / #76 / #77 |
| 联动的需求与需求组 | `REQ_TSOD_TALRONDE_<MOD>_<领袖>_*`、`REQSET_TSOD_TALRONDE_<MOD>_<领袖>_*` | 同上 |
| 态度说明文本 | `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_<领袖>_TO_<对方>`、`LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_<对方>_TO_<领袖>` | 同上 |
| 联动问候文本（六条已写：安达尔对高文、罗塞塔、贝尔塞提娅；赫拉戈尔对高文；恩雅对高文、罗塞塔） | `LOC_TSOD_TALRONDE_GREETING_<领袖>_<对方>` | 同上 |

| 联动的态度取值（`InitialValue`，两个方向同值；没有 `StatementKey`，AI 不因此褒贬） | 安达尔与高文 +6，安达尔与罗塞塔 +3，安达尔与贝尔塞提娅 +3，赫拉戈尔与高文 +8，恩雅与高文 +8，恩雅与罗塞塔 +3 | #75 / #76 / #77 |
| 问候登记表（数据库表，非官方；列 `SpeakerLeader`、`OtherLeader`、`TextTag`，主键是前两列；`Core/TsoDTL_Greeting.sql` 用 `CREATE TABLE IF NOT EXISTS` 建一张 `TSOD_TALRONDE_GreetingPairs`，`Compat/TsoDTL_Compat_Leaders.sql` 登记六组：安达尔×3（高文、罗塞塔、贝尔塞提娅）、赫拉戈尔×1（高文）、恩雅×2（高文、罗塞塔）；赫拉戈尔对罗塞塔与贝尔塞提娅、恩雅对贝尔塞提娅留空） | `TSOD_TALRONDE_GreetingPairs` | #75 |

联动数据文件只登记有问候依据的六组（见 §5.4 的 Compat 表）；dialogue-draft §4.2 的缺口留空，不登记（Dylan 12-14），该节给出章节索引。

### 3.14 脚本与数据里的参数常量

数值取 [balance-analysis.md](balance-analysis.md) §6 的符号；表外的常量在这里登记。

| 常量 | 值 | 所在文件 | 含义 |
|---|---|---|---|
| `ANDAR_ITEM_PLUS`、`ANDAR_INTEREST` | 1、0.1 | `Scripts/TsoDTL_Andar.lua` | balance-analysis §6；保管金单件加成、信用利差占计息本金的份额 |
| `ANDAR_DEFAULT_CS` | 5 | `Core/TsoDTL_Andar.sql`（`TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH` 的 Amount） | balance-analysis §6；全额追讨的战斗力 |
| `RECOVERY` | 0.5 | `Scripts/TsoDTL_Andar.lua` | 违约时剩余未还款项中变成违约金的份额；§4.7 的模型值，不在 §6 表里 |
| `REPAY_SHARE` | 0.25 | 同上 | 每回合还款额计入计息本金的上限，占债务国每回合总金币收入的份额；同上 |
| `PAYOUT_SLICES`、`DISTRICT_SLICES` | 5、2 | 同上 | 违约金分成的份数；劫掠区域或建筑一次取回的份数（改良设施 1 份）；同上 |
| `FEE_SCALE`、`MAX_DEBTS` | 1000、40 | 同上 | 信用利差按千分位累计；债务账本条数上限 |
| `HERAGOR_SCI_PER_POP_STEP`、`HERAGOR_SCI_CAP` | 4、40 | `Core/TsoDTL_Heragor.sql`（十档，每档 Amount 4） | balance-analysis §6；每档科技值百分点、总上限 |
| `HERAGOR_SPACE_PER_EGG`、`HERAGOR_SPACE_CAP` | 5、100 | `Scripts/TsoDTL_Heragor.lua` 与 `Core/TsoDTL_Heragor.sql`（`SPACE_<n>` 的 Amount = 档位 × 5） | balance-analysis §6；每枚献祭龙卵的百分点、总上限（至多 20 枚计入） |
| `POP_PER_STEP`、`SCI_MAX_STEPS`、`SPACE_BITS` | 10、10、{1, 2, 4, 8, 16} | `Scripts/TsoDTL_Heragor.lua` | 每阶所需人口；阶数上限（等于数据里的档数）；太空阶梯的档位 |
| `LAUNCH_ROUTE`、`GRANT_ROCKETRY` | `'SPACEPORT'`、`true` | 同上 | 发射路线开关；`SPACEPORT` 路线下是否在成年礼完成时免费给 `TECH_ROCKETRY`（§10.1） |
| `QUEUE_LIMIT` | 7 | `UI/TsoDTL_HeragorLaunch.lua` | 生产队列里现行项目之后的格数（官方 `ProductionHelper.lua` 的 `MAX_QUEUE_SIZE`） |
| `ENYA_TOURISM_PER_OVERFLOW`、`ENYA_BRANCH_TOURISM_PCT` | 3、25 | `Scripts/TsoDTL_Enya.lua` | balance-analysis §6；每点溢出宜居度换的文化与旅游、分部覆盖全部外国主要文明时的旅游百分点 |
| `ECSTATIC_MIN_SCORE`、`POP_PER_AMENITY` | 5、2 | 同上 | 与 `Scripts/TsoDTL_Eggs.lua` 的溢出公式相同，`tests/enya_tests.lua` 核对 |
| `SANCT_DIGITS`、`BRANCH_DIGITS` | 7、5 | 同上 | 数据里二进制位账本的位数（溢出值上限 127、分部百分点上限 31） |
| `ENYA_COLD_YIELD`、`ENYA_COLD_APPEAL`、`ENYA_SHIELD_CS`、`ENYA_SHIELD_HEAL` | 1、2、5、10 | `Core/TsoDTL_Enya.sql` | 局部取值（无 balance-analysis 行）：寒地地块文化与生产力各 +1；整城魅力 +2；屏障战力 +5；屏障每回合回血 10。先例分别是埃菲尔铁塔 2、哥萨克与掘进者的本土战力 5、生命之水 10 |
| `AI_SUPPLY_INTERVAL`、`AI_SUPPLY_CAP_BASE`、`AI_SUPPLY_CAP_PER_ERA` | 12、3、2 | `Scripts/TsoDTL_Dragon.lua` | AI 龙使补给：标准速度下的间隔回合（按游戏速度换算）；龙使加龙形态单位的上限 = 3 + 2 × 游戏时代序号 |

## 4. LOC tag 归属

同一个 (Tag, Language) 只能由一个文件插入一次；下表之外的新 tag 都归写它的那个包，但不得与下表冲突。文件都在 `src/Texts/`，文件名前缀 `TsoDTL_Text_`，下表只写后半。`FE` 表示 gen 还把它加入前端 UpdateText（开局界面要显示）。

| tag | 写在 | 包 |
|---|---|---|
| `LOC_CIVILIZATION_TSOD_TALRONDE_NAME` / `_DESCRIPTION` / `_ADJECTIVE`，`LOC_LEADER_TSOD_TALRONDE_<领袖>_NAME`，`LOC_CITY_NAME_TSOD_TALRONDE_001` | `CivLeader`（FE） | #70 建，#71 接手 |
| `LOC_CITY_NAME_TSOD_TALRONDE_002` 至 `_020`，`LOC_CITIZEN_NAME_TSOD_TALRONDE_001` 至 `_015` | `Cities` | #71 |
| `LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_NAME` / `_DESCRIPTION`，`LOC_TSOD_TALRONDE_EGG_*`（认领、自动分配、孵化与库存提示），`LOC_TSOD_TALRONDE_STASIS_*`（生命静滞各修正说明、静滞车间面板文字） | `CivTrait`（FE） | #71 |
| `LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_NAME` / `_DESCRIPTION`，`_HERAGOR_`、`_ENYA_` 同（能力名「信誉的力量」「最终极的忤逆」「永恒摇篮」） | `LeaderTrait`（FE） | 统筹者 |
| `LOC_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT_*`，`LOC_TSOD_TALRONDE_VAULT_*`、`LOC_TSOD_TALRONDE_BRANCH_*`、`LOC_TSOD_TALRONDE_LEDGER_*`（含账本里别包数据的标签文字） | `MithrilVault`（FE） | #72 |
| `LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME` / `_DESCRIPTION`，`LOC_TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME`，`LOC_TSOD_TALRONDE_ARENA_*` | `ExtremeArena`（FE） | #72 |
| `LOC_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY_*`，`LOC_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON_*`，`LOC_ABILITY_TSOD_TALRONDE_STIMULANT_*`（含 `_FATIGUE`），`LOC_TSOD_TALRONDE_DRAGON_*`、`LOC_TSOD_TALRONDE_STIM_*` | `Dragon`（FE） | #73 |
| `LOC_PROJECT_TSOD_TALRONDE_COMING_OF_AGE_*`，三类怪物单位与 Boss 的 `LOC_UNIT_TSOD_TALRONDE_*`，`LOC_ABILITY_TSOD_TALRONDE_ORDEAL_*`，`LOC_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START_*` 与 `_END_*`，`LOC_TSOD_TALRONDE_RITE_*`、`LOC_TSOD_TALRONDE_AWAKENING_*` | `Rite` | #74 |
| `LOC_AGENDA_TSOD_TALRONDE_ANDAR_*`，`LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_*`，`LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED_*`，`LOC_TSOD_TALRONDE_ANDAR_*`，议程态度 `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ANDAR_AGENDA_*`，`LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ANDAR`、`LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ANDAR`，全部 `LOC_DIPLO_*_LEADER_TSOD_TALRONDE_ANDAR_*` 外交台词，`LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_ANDAR` | `Andar` | #75 |
| 同上，`HERAGOR`；另有代理发射项目 `LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_NAME` / `_SHORT_NAME` / `_DESCRIPTION`，议程态度 `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_{HIGH,LOW}_SCIENCE`（恩雅同理为 `_ENYA_AGENDA_{NOT_WARMONGER,WARMONGER}`，安达尔为 `_ANDAR_AGENDA_{TRADE,SURPRISE_WAR}`） | `Heragor` | #76 |
| 同上，`ENYA` | `Enya` | #77 |
| `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_<该领袖>_TO_*`、`LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_*_TO_<该领袖>`，`LOC_TSOD_TALRONDE_GREETING_<该领袖>_*` | `Compat_Andar` / `Compat_Heragor` / `Compat_Enya`（不是 gen 认的 `Text_Compat`，随 `IG_Text` 加载；都不带 criteria，对方没装时无人引用，无害） | #75 / #76 / #77 |
| `LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_*`，`LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_*`（含 `_WATER`、`_HOLY_SITE`，各带 `_NAME` / `_SHORT_NAME` / `_DESCRIPTION`），`LOC_TSOD_TALRONDE_FESTIVAL_*` | `Belief` | #78 |
| `LOC_UNIT_TSOD_TALRONDE_HERO_MELITA_*`，`LOC_UNIT_TSOD_TALRONDE_MELITA_DRAGON_*`，`LOC_RESOURCE_TSOD_TALRONDE_MELITA_PATRON_NAME`，`LOC_PROJECT_CREATE_HERO_TSOD_TALRONDE_MELITA_*`，`LOC_GREATWORK_HERO_SYMBOL_TSOD_TALRONDE_MELITA_NAME`、`LOC_GREATWORK_HERO_EPIC_TSOD_TALRONDE_MELITA_NAME`，`LOC_ABILITY_TSOD_TALRONDE_MELITA_*`，`LOC_TSOD_TALRONDE_MELITA_*`，`LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_TALRONDE_HERO_MELITA_*`（百科单位页的历史段） | `Heroes`（`TsoDTL_HeroesMode`） | #79 |
| 全部 `LOC_PEDIA_*`（文明、领袖及领袖引语、单位、区域、建筑、人物、地点；梅丽塔单位页归 `Heroes`） | `Pedia` | 后续（§8） |

- `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<领袖>_AGENDA_*` 与 `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_*` 两个命名空间互不相交（`<领袖>` 只取 `ANDAR` / `HERAGOR` / `ENYA`，`<MOD>` 只取 `CECIL` / `TYPHON` / `SILVER`）。
- 特色单位、区域、建筑的特性行直接用单位、区域自己的 NAME 与 DESCRIPTION tag，没有单独的特性 tag；特色建筑的特性另有一个 `_NAME` tag（见上表）。
- 每位领袖的 31 条外交台词是 `LOC_DIPLO_<情境>_LEADER_TSOD_TALRONDE_<领袖>_ANY`，三个领袖的情境相同：`FIRST_MEET`、`FIRST_MEET_NEAR_INITIATOR_POSITIVE`、`FIRST_MEET_NO_MANS_INFO_EXCHANGE`、`FIRST_MEET_VISIT_RECIPIENT`、`GREETING`、`KUDO_EXIT`、`WARNING_EXIT`、`WARNING_TOO_MANY_TROOPS_NEAR_ME`、`ACCEPT_DECLARE_FRIEND_FROM_AI`、`ACCEPT_DECLARE_FRIEND_FROM_HUMAN`、`ACCEPT_DELEGATION_FROM_HUMAN`、`ACCEPT_MAKE_DEAL_FROM_AI`、`ACCEPT_OPEN_BORDERS_FROM_HUMAN`、`DECLARE_FRIEND_FROM_AI`、`DECLARE_WAR_FROM_AI`、`DECLARE_WAR_FROM_HUMAN`、`DEFEAT_FROM_AI`、`DEFEAT_FROM_HUMAN`、`DELEGATION_FROM_AI`、`DENOUNCE_FROM_AI`、`DENOUNCE_FROM_HUMAN`、`MAKE_ALLIANCE_FROM_AI`、`MAKE_PEACE_AI_ACCEPT_DEAL`、`MAKE_PEACE_AI_REFUSE_DEAL`、`MAKE_PEACE_FROM_AI`、`OPEN_BORDERS_FROM_AI`、`REJECT_DECLARE_FRIEND_FROM_AI`、`REJECT_DECLARE_FRIEND_FROM_HUMAN`、`REJECT_DELEGATION_FROM_HUMAN`、`REJECT_MAKE_DEAL_FROM_AI`、`REJECT_OPEN_BORDERS_FROM_HUMAN`。议程的赞许与警告是 `LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_<领袖>`、`LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_<领袖>`，载入画面旁白是 `LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_<领袖>`；全部在各领袖自己的文本文件里。
- 通知文字用 `LOC_TSOD_TALRONDE_RITE_*`，归 `Rite`。
- Mod 名三个 tag 在 `.civ6proj` 里，不进任何 `Texts/` 文件。
- 文本一律 `INSERT OR REPLACE INTO LocalizedText`（FE 与 IG 各加载一次的文件必须如此）。

## 5. 文件归属与工程动作

动作与 LoadOrder 由 `tools/gen_civ6proj.py` 按文件夹与文件名约定生成。各包只把文件放进约定目录并照下表命名，不改 `.civ6proj`。同一动作内的文件按**文件名字母序**加载。

### 5.1 数据（`src/Core/`）

| 文件 | 包 | 动作 |
|---|---|---|
| `TsoDTL_Civilization.sql` | #70 建，#71 接手 | IG UpdateDatabase `TsoDTL_IG_Types`（18000） |
| `TsoDTL_Leader_Andar.sql`、`_Leader_Heragor.sql`、`_Leader_Enya.sql`（类型壳：领袖、文明-领袖连接、领袖特性行） | #70 建，之后只由统筹者改 | 同上 |
| `TsoDTL_Colors.sql` | #70 建，取值 #80 定 | IG UpdateColors `TsoDTL_IG_Colors`、FE UpdateColors `TsoDTL_FE_Colors`（18100） |
| `TsoDTL_Config.sql` | #70 建，统筹者 | FE UpdateDatabase `TsoDTL_FE_Config`（18000），不进 IG |
| `TsoDTL_Cities.sql`（`CityNames` 002–020、`CivilizationCitizenNames`） | #71 | IG UpdateDatabase `TsoDTL_IG_Core`（18100） |
| `TsoDTL_CivTrait.sql`（生命静滞的修正、欣喜若狂的需求与需求组） | #71 | 同上 |
| `TsoDTL_MithrilVault.sql`（区域、特性、相邻加成、份额与分部的数据） | #72 | 同上 |
| `TsoDTL_ExtremeArena.sql` | #72 | 同上 |
| `TsoDTL_Dragon.sql`（两个单位、标签、增效剂能力） | #73 | 同上 |
| `TsoDTL_Rite.sql`（项目、自建修正类型、怪群与 Boss、两个历史时刻载体及其 `MomentIllustrations` 行） | #74 | 同上 |
| `TsoDTL_Andar.sql`、`TsoDTL_Heragor.sql`、`TsoDTL_Enya.sql`（领袖能力修正、议程特性的 `Types` 与 `Traits` 行） | #75、#76、#77 | 同上 |
| `TsoDTL_LeaderAgendas.sql`（三位领袖的议程、议程修正、AI 清单） | #75、#76、#77 | 同上 |
| `TsoDTL_Pedia.sql`（百科分组、页面、领袖引语绑定） | 后续 | 同上 |
| `TsoDTL_Belief.sql`（信条、三个项目） | #78 | IG UpdateDatabase `TsoDTL_IG_Belief`（18200） |

### 5.2 联动与英雄彩蛋（`src/Compat/`）

六组领袖联动在一个文件里：一张配对表，一行一组，修正、需求与问候都由它展开。加一组联动就加一行，对方领袖不存在的行在展开前删掉。后缀 `_Heroes` 的文件另走英雄模式的 criteria。

| 文件 | 包 | 动作 |
|---|---|---|
| `TsoDTL_Compat_Leaders.sql` | #75、#76、#77 | IG UpdateDatabase `TsoDTL_IG_Compat`（18700，`TsoDTL_Expansion2`） |
| `TsoDTL_Compat_Heroes.sql`、`TsoDTL_Compat_Heroes.lua` | #79 | `TsoDTL_IG_Compat_Heroes`、`TsoDTL_IG_CompatScripts_Heroes`（18700，`TsoDTL_HeroesMode`） |

梅丽塔绑定塞西尔不另设联动文件：脚本里比对文明类型名字符串（照白银 `IsPatronCiv`），不建跨 mod 外键。

### 5.3 文本（`src/Texts/`）

| 文件（`TsoDTL_Text_` 之后） | 包 | 动作 |
|---|---|---|
| `CivLeader.sql` | #70 建，#71 接手 | IG UpdateText + FE UpdateText |
| `Cities.sql` | #71 | IG UpdateText |
| `CivTrait.sql` | #71 | IG + FE |
| `LeaderTrait.sql` | 统筹者 | IG + FE |
| `MithrilVault.sql`、`ExtremeArena.sql` | #72 | IG + FE |
| `Dragon.sql` | #73 | IG + FE |
| `Rite.sql` | #74 | IG |
| `Andar.sql`、`Heragor.sql`、`Enya.sql` | #75、#76、#77 | IG |
| `Compat_Andar.sql`、`Compat_Heragor.sql`、`Compat_Enya.sql` | #75、#76、#77 | IG，无 criteria |
| `Belief.sql` | #78 | IG |
| `Heroes.sql` | #79 | IG UpdateText `TsoDTL_IG_Text_Heroes`（18700，`TsoDTL_HeroesMode`） |
| `Pedia.sql` | 后续 | IG |

前端要显示的是国名、领袖名、文明能力、领袖能力、四个特色项的名字与说明，所以它们的文本文件在 gen 的 `FE_TEXTS` 白名单里：`CivLeader`、`CivTrait`、`LeaderTrait`、`MithrilVault`、`ExtremeArena`、`Dragon`。

### 5.4 图标、脚本与界面

| 文件 | 包 | 动作 |
|---|---|---|
| `Icons/TsoDTL_Icons_Civilization.sql`（国徽与领袖头像图集） | #80，由 `tools/setup_talronde_art.py` 生成 | IG + FE UpdateIcons（18300） |
| `Icons/TsoDTL_Icons_Content.sql`（区域、建筑、单位、项目、按钮图集，借用官方图标的别名） | 同上 | 同上 |
| `Icons/TsoDTL_Icons_Notifications.sql` | #74 | 同上 |
| `Icons/TsoDTL_Icons_Heroes.sql` | #79，由 `tools/setup_talronde_art.py` 生成；`READY["MELITA"]` 打开前是官方图标的占位版 | IG UpdateIcons `TsoDTL_IG_Icons_Heroes`（18700，`TsoDTL_HeroesMode`） |
| `Lib/TsoDTL_Lib.lua`（全部脚本共用）、`Lib/TsoDTL_UI.lua`（界面脚本共用） | 统筹者 | IG ImportFiles `TsoDTL_IG_ImportLib`（18300） |
| `Scripts/TsoDTL_Eggs.lua` | #71 | IG AddGameplayScripts `TsoDTL_IG_Scripts`（18400） |
| `Scripts/TsoDTL_Mithril.lua` | #72 | 同上 |
| `Scripts/TsoDTL_Dragon.lua` | #73 | 同上 |
| `Scripts/TsoDTL_Rite.lua` | #74 | 同上 |
| `Scripts/TsoDTL_Andar.lua`、`_Heragor.lua`、`_Enya.lua` | #75、#76、#77 | 同上 |
| `Scripts/TsoDTL_Belief.lua` | #78 | 同上 |
| `UI/TsoDTL_EggActions.xml` + `.lua` | #71 | IG AddUserInterfaces `TsoDTL_IG_UI_EggActions`（18400）+ ImportFiles `TsoDTL_IG_ImportUI` |
| `UI/TsoDTL_BranchActions.xml` + `.lua` | #72 | `TsoDTL_IG_UI_BranchActions` |
| `UI/TsoDTL_Ledger.xml` + `.lua` | #72 | `TsoDTL_IG_UI_Ledger` |
| `UI/TsoDTL_DragonActions.xml` + `.lua` | #73 | `TsoDTL_IG_UI_DragonActions` |
| `UI/TsoDTL_Greeting.xml` + `.lua` | #75 | `TsoDTL_IG_UI_Greeting` |
| `UI/TsoDTL_HeragorLaunch.xml` + `.lua` | #76 | `TsoDTL_IG_UI_HeragorLaunch` |
| `UI/TsoDTL_MelitaActions_Heroes.xml` + `.lua` | #79 | `TsoDTL_IG_UI_MelitaActions_Heroes` + ImportFiles `TsoDTL_IG_ImportUI_Heroes`（18400，`TsoDTL_HeroesMode`） |

各脚本用 `include('TsoDTL_Lib')`（界面脚本用 `include('TsoDTL_UI')`）取共用函数，每个脚本环境各有一份，库里不放共享状态。除此之外脚本之间不跨文件调函数（没有 `ExposedMembers` 接口）：别包的状态一律读 §3.11 的属性，写入只在自己的文件里。

**界面挂载**（不使用任何 `ReplaceUIScript`：白银已替换 `UnitPanel`、`HeroesPopup`、`UnitFlagManager`，同一上下文只有一个替换能加载）：

| UI 文件 | 内容 | 挂载方式 |
|---|---|---|
| `EggActions` | 认领龙卵按钮、自动分配开关 | 城市面板；`ContextPtr:LookUpControl` + `ChangeParent`，范本 `mods/silver-empire/src/UI/TsoDSE_Actions.lua`、套件 `domains/ui/unit-panel-button.md` |
| `BranchActions` | 开设秘银分部按钮 | 单位面板，同上 |
| `DragonActions` | 人龙切换、注入增效剂 | 单位面板，同上 |
| `MelitaActions_Heroes` | 梅丽塔切形态与特技按钮（仅英雄模式） | 单位面板，同上 |
| `HeragorLaunch` | 无控件：替本地赫拉戈尔玩家排发射项目并请 Gameplay 完成 | 空 Context；`Events.GameCoreEventPublishComplete`、`LocalPlayerTurnBegin`、`CityProductionQueueChanged`、`LoadScreenClose` |
| `Ledger` | 主界面顶部菜单入口按钮 + 「秘银总账 / 静滞车间」窗口，只读，不放操作按钮 | 顶部菜单 `LaunchBar` 的 `ButtonStack`（评估见下） |

自动分配开关与注入增效剂的最终位置（城市面板、单位面板或账本窗口里）由 #71、#73 在盒子上评估；所属 UI 文件不变，账本窗口只显示它们写的属性。

**账本入口（主界面顶部菜单，与巨作、宗教按钮同一排）的挂载评估**，依据官方文件 `Base/Assets/UI/LaunchBar.xml`、`LaunchBar.lua` 与 `DLC/Expansion2/UI/Replacements/LaunchBar_Expansion2.lua`，**未在游戏里验证**：

- 顶部菜单是 Context `/InGame/LaunchBar`，`ButtonStack` 里依次放科技树、市政树、政府、宗教、伟人、巨作按钮和按钮之间的小圆点（`LaunchBar_TrackPip`）。风云变幻的气候按钮是官方在 `LaunchBar` 自己的 Context 里用实例 `LaunchBarItem` 加进去的，外部没有现成的扩展事件。
- 官方脚本的 `RealizeBacking` 在每次按钮显隐后重算 `ButtonStack` 宽度，并设置 `LaunchBacking`、`LaunchBackingTile`、`LaunchBarDropShadow` 的宽度，再发 `LuaEvents.LaunchBar_Resize(stackWidth)`；`WorldTracker` 与 `DiplomacyRibbon` 订阅该事件来让位。
- 方案（同报告列表入口的做法，那个做法已实机验证，见套件 `domains/ui/screens/reports-list-entry.md`）：`TsoDTL_Ledger.xml` 在自己的 InGame Context 里放一个隐藏的按钮和一个小圆点，`Events.LoadScreenClose` 之后用 `ContextPtr:LookUpControl("/InGame/LaunchBar/ButtonStack")` 取到栈，`ChangeParent` 到栈末端（巨作按钮之后）；只对塔尔隆德玩家 `SetHide(false)`（栈跳过隐藏的子控件）。挂入后自己 `CalculateSize()`，用 `LookUpControl` 取到三个背景控件补宽，并触发 `LuaEvents.LaunchBar_Resize`。官方之后的 `RealizeBacking` 预期会按含本按钮的栈宽重算，不会把它挤掉。
- 风险：① 整套没有实机验证，P0 先验证；② 其它 mod 替换 `LaunchBar` 时栈的名字或结构可能不同，每个 `LookUpControl` 都判空，找不到就不挂；③ 按钮与小圆点要用官方的 `LaunchBar_Hook_*` 一类贴图占位，专属图标属 #80。
- 备选：挂不进栈时，按钮留在自己的 Context，按 `move-into-hud.md` 放进 `/InGame/HUD`，定位在 `LaunchBar` 右端并订阅 `LuaEvents.LaunchBar_Resize` 跟随，视觉上仍与巨作、宗教同一排。

### 5.5 加载顺序

- 同一动作内按文件名字母序。**外键级的依赖**（`Types` 行、`Traits` 行、被 `TraitModifiers` 与 `CivilizationTraits` 引用的行）只放在 18000 的类型壳里，或与引用方同一个文件；包与包之间只靠类型字符串互相引用（修正与需求的参数、AI 清单项），不依赖先后。
- `TsoDTL_IG_Core` 里的字母序是 `Andar`、`Cities`、`CivTrait`、`Dragon`、`Enya`、`ExtremeArena`、`Greeting`、`Heragor`、`LeaderAgendas`、`MithrilVault`、`Pedia`、`Rite`。两处依赖这个顺序：`LeaderAgendas` 用领袖文件建的议程特性，`Rite` 从 `Dragon` 写好的行复制时代战力。三个领袖文件不插入以别包类型为外键的行（`TypeTags`、`Units` 等）；被别包引用的类型标签只在 §3 登记的归属文件里建，且引用方的文件名字母序不早于建立方（例：`CLASS_TSOD_TALRONDE_DRAGON` 在 `Dragon`，`Rite` 排在它后面）。
- 自建修正类型 `MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT` 在 `Rite` 建立，#78 在 18200 的 `Belief` 里复用；联动与英雄彩蛋在 18700，晚于全部主数据。

| LoadOrder | 动作 | 种类 | criteria | 文件 |
|---|---|---|---|---|
| 18000 | `TsoDTL_IG_Types` | UpdateDatabase | `TsoDTL_Expansion2` | `Civilization`、`Leader_Andar`、`Leader_Enya`、`Leader_Heragor` |
| 18000 | `TsoDTL_FE_Config`（前端） | UpdateDatabase | 无 | `Config` |
| 18100 | `TsoDTL_IG_Core` | UpdateDatabase | `TsoDTL_Expansion2` | `Andar`、`Cities`、`CivTrait`、`Dragon`、`Enya`、`ExtremeArena`、`Greeting`、`Heragor`、`LeaderAgendas`、`MithrilVault`、`Pedia`、`Rite` |
| 18100 | `TsoDTL_IG_Colors`、`TsoDTL_FE_Colors` | UpdateColors | 无 | `Colors` |
| 18200 | `TsoDTL_IG_Belief` | UpdateDatabase | `TsoDTL_Expansion2` | `Belief` |
| 18300 | `TsoDTL_IG_Text` | UpdateText | 无 | 5.3 表里除 `Heroes` 外的全部 |
| 18300 | `TsoDTL_FE_Text`（前端） | UpdateText | 无 | `CivLeader`、`CivTrait`、`Dragon`、`ExtremeArena`、`LeaderTrait`、`MithrilVault` |
| 18300 | `TsoDTL_IG_Icons`、`TsoDTL_FE_Icons` | UpdateIcons | 无 | `Icons_Civilization`、`Icons_Content`、`Icons_Notifications` |
| 18300 | `TsoDTL_IG_Art`、`TsoDTL_FE_Art` | UpdateArt | 无 | `(Mod Art Dependency File)`，第一个 ArtDef 或 XLP 出现后才写 |
| 18300 | `TsoDTL_IG_ImportLib` | ImportFiles | `TsoDTL_Expansion2` | `Lib/` 的 `.lua` |
| 18400 | `TsoDTL_IG_Scripts` | AddGameplayScripts | `TsoDTL_Expansion2` | 5.4 表里的 8 个 `Scripts/` 文件 |
| 18400 | `TsoDTL_IG_ImportUI` | ImportFiles | `TsoDTL_Expansion2` | 6 对 `UI/` 的 `.xml` 与 `.lua` |
| 18400 | `TsoDTL_IG_UI_EggActions`、`_BranchActions`、`_Ledger`、`_DragonActions`、`_Greeting`、`_HeragorLaunch` | AddUserInterfaces（Context `InGame`） | `TsoDTL_Expansion2` | 各自的 `.xml` |
| 18400 | `TsoDTL_IG_ImportUI_Heroes` | ImportFiles | `TsoDTL_HeroesMode` | `UI/TsoDTL_MelitaActions_Heroes` 的 `.xml` 与 `.lua` |
| 18400 | `TsoDTL_IG_UI_MelitaActions_Heroes` | AddUserInterfaces（Context `InGame`） | `TsoDTL_HeroesMode` | `UI/TsoDTL_MelitaActions_Heroes.xml` |
| 18700 | `TsoDTL_IG_Compat` | UpdateDatabase | `TsoDTL_Expansion2` | `Compat/TsoDTL_Compat_Leaders.sql` |
| 18700 | `TsoDTL_IG_Compat_Heroes` | UpdateDatabase | `TsoDTL_HeroesMode` | `Compat/TsoDTL_Compat_Heroes.sql` |
| 18700 | `TsoDTL_IG_CompatScripts_Heroes` | AddGameplayScripts | `TsoDTL_HeroesMode` | `Compat/TsoDTL_Compat_Heroes.lua` |
| 18700 | `TsoDTL_IG_Text_Heroes` | UpdateText | `TsoDTL_HeroesMode` | `Text_Heroes` |
| 18700 | `TsoDTL_IG_Icons_Heroes` | UpdateIcons | `TsoDTL_HeroesMode` | `Icons_Heroes` |
| 100000 | `TsoDTL_IG_Dynamic` | UpdateDatabase | `TsoDTL_Expansion2` | `Dynamic`（读别的 mod 已写入的区域与资源） |
| 100000 | `TsoDTL_IG_Text_Dynamic` | UpdateText | 无 | `Text_Dynamic` |

没有文件的动作 gen 不写。除两个 `Dynamic` 动作排在 100000 外，LoadOrder 全部在 18000–18700 之内。

### 5.6 跨包的表行归属与工程动作

| 行 / 事项 | 写在 | 谁 |
|---|---|---|
| `Types`、`Traits` 的 `TRAIT_CIVILIZATION_TSOD_TALRONDE`，`CivilizationTraits` 里它那一行 | `Civilization.sql` | #70 |
| `Types`、`Leaders`、`CivilizationLeaders`、`Traits`、`LeaderTraits`（三位领袖） | `Leader_<领袖>.sql` | #70 |
| 挂到文明能力上的 `TraitModifiers` 行 | 挂修正的那个包自己的文件 | #71 / #72 / #74 |
| 挂到领袖能力上的 `TraitModifiers` 行；议程特性的 `Types`、`Traits` 行 | `Andar.sql` / `Heragor.sql` / `Enya.sql` | #75 / #76 / #77 |
| `Agendas`、`AgendaTraits`、`HistoricalAgendas`、`ExclusiveAgendas`、议程修正、`AiListTypes` / `AiLists` / `AiFavoredItems` | `LeaderAgendas.sql` | #75 / #76 / #77 |
| 特色单位 / 区域 / 建筑各自的 `Types`、`Traits`、`CivilizationTraits` 行，以及 `DistrictReplaces`、`BuildingReplaces` | 各自的数据文件 | #72 / #73 |
| 历史时刻载体的 `CivilizationTraits` 行与 `MomentIllustrations` | `Rite.sql` | #74 |
| 首建历史时刻的 `MomentIllustrations` 行 | 各自的数据文件 | #72 / #73 |
| 欣喜若狂的 `Requirements`、`RequirementSets` | `CivTrait.sql` | #71 |
| 项目解锁的自建修正类型、`REQSET_TSOD_TALRONDE_NOT_ENYA` | `Rite.sql` | #74 |
| 信条、三个神圣祭典项目、信条修正 | `Belief.sql` | #78 |
| 梅丽塔的全部数据库行 | `Compat/TsoDTL_Compat_Heroes.sql` | #79 |
| **前端 `Players`（3 行）与 `PlayerItems`（12 行）** | `Core/TsoDTL_Config.sql`（前端唯一的数据库文件） | 统筹者 |
| 城名 001 | `Civilization.sql`（`CityNames`） | #70 建，#71 接手 |
| 城名 002–020、市民名 | `Cities.sql`（`CityNames`、`CivilizationCitizenNames`），文本在 `Texts/Cities.sql` | #71 |
| `.civ6sln` | `mods/talronde-empire/TSODTalrondeEmpire.civ6sln`，照白银、提丰的同款模板，项目名 `TSODTalrondeEmpire`，路径 `src\TSODTalrondeEmpire.civ6proj`，GUID 取 §1 的 ProjectGuid（大写） | 统筹者 |
| `.civ6proj` | `src/TSODTalrondeEmpire.civ6proj`，只经 `python3 tools/gen_civ6proj.py` 重新生成 | 统筹者 |
| `TSODTalrondeEmpire.Art.xml` | `src/`，`<id>` 同 Mod GUID，第一个 ArtDef 或 XLP 出现时建 | #80 |
| gen 里的 `COMPAT`、`FE_TEXTS`、`HEROES_FILES`、`TYPES_SHELL` | `tools/gen_civ6proj.py` | 统筹者 |

**`PlayerItems`**：每位领袖对每个特色项一行，`Domain` 为 `Players:Expansion2_Players`，`Type` 列是内容自己的类型 ID，`Name`、`Description`、`Icon` 取 `LOC_<类型 ID>_NAME`、`LOC_<类型 ID>_DESCRIPTION`、`ICON_<类型 ID>`；各包不改 `Config.sql`，只保证对应 LOC tag 与图标名存在、ID 与下表一致；12 行由统筹者写在 `Config.sql` 的第 2 节，领袖顺序是安达尔、赫拉戈尔、恩雅，每位领袖四行。

| SortIndex | `Type` | 包 |
|---|---|---|
| 10 | `UNIT_TSOD_TALRONDE_MITHRIL_ENVOY` | #73 |
| 20 | `UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON` | #73 |
| 30 | `DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT` | #72 |
| 40 | `BUILDING_TSOD_TALRONDE_EXTREME_ARENA` | #72 |

## 6. 专名英文对照

依据官方英译本（Atlas Studios 译，英文全本 `Sword_of_Dawnbreaker_Ch1-1319.txt`）与 [research/terms-en.md](research/terms-en.md)，Dylan 12-13 指定的写法优先。各包写英文文本一律用下表；表外新造的专名英文写进回报，由统筹者补登。城名英文见 §7.1。命中次数不区分大小写，出处与备选见 terms-en.md。

| 中文 | 英文 | 状态 | 依据 |
|---|---|---|---|
| 黎明之剑 | Sword of Dawnbreaker | 官方 | 系列统一写法 |
| 塔尔隆德 | Talronde | 官方 | 译本 1168 次 |
| 阿贡多尔 | Argondor | Dylan 12-13 指定 | 译本多数写法是 Agondale 79、Argondale 35；Argondor 1 次，在首见章，指同一座城（卷3，第0689章，7630行） |
| 安达尔 | Speaker Andar | 官方 | 译本 Speaker Andar 107；全称安达尔议长，议长单写 Speaker |
| 议长 | Speaker | 官方 | 单写约 25 |
| 评议团最高议长 | Supreme Speaker | 官方 | 译本 5 |
| 评议团 | Talronde Council | Dylan 12-13 指定 | 译本 7；避开奥古雷的 Five Kings Council |
| 赫拉戈尔 | Heragor | 官方 | 译本 470；Heragol 只在第1025章 |
| 高阶龙祭司 | High-ranked Dragon Priest | 官方 | 译本 22 |
| 恩雅 | Enya | 官方 | 译本单写 660 |
| 龙神恩雅 | Dragon God Enya | 官方 | 译本 31 |
| 失控龙神恩雅 | Uncontrolled Dragon God Enya | 自拟 | 照失控神卫写 |
| 梅丽塔·珀尼亚 | Melita Ponia | 官方 | 译本 429 |
| 贵宾专员 | VIP Commissioner | Dylan 12-27 定 | 自拟；#79 人形形态名 |
| 蓝龙梅丽塔 | Melita, The Blue Dragon | Dylan 12-27 定 | 自拟；#79 龙形单位名 |
| 秘银之环 | Mithril Ring | 官方 | 卷1，第0029章，1571行；#79 召唤资格资源名 |
| 《带炫酷灯环的第三颗辅助心脏》 | The Third Auxiliary Heart with Neon Rings | Dylan 12-27 定 | 自拟；原著与译本都没有 |
| 《恶龙与骑士》 | The Dragon and the Knight | Dylan 12-27 定 | 自拟；原著与译本都没有 |
| 秘银贵宾委托 | Mithril VIP Commission | 自拟 | #79 人形特技名，待 Q2 定 |
| 梅丽塔式硬着陆 | Melita-Style Hard Landing | Dylan 12-27 定 | 自拟；#79 龙形特技名 |
| 硬着陆震慑 | Hard Landing Shock | 自拟 | #79 硬着陆减益名 |
| 圣龙公国 | Sacred Dragon Kingdom | 官方 | 译本 240 |
| 秘银宝库 | Mithril Vault | 官方 | 译本 252 |
| 秘银分部 | Mithril Vault Branch | 自拟 | 依官方 Mithril Vault branch 的用法 |
| 秘银龙使 | Mithril Dragon Envoy | Dylan 12-13 指定 | 自拟；官方有 dragon envoy |
| 纯血巨龙 | Pureblood Dragon | 官方 | 译本 6；与龙裔 Dragonborn 对举 |
| 极限竞技场 | Extreme Arena | 官方 | 译本 10 |
| 成年礼 | Coming-of-Age Ceremony | 官方 | 译本小写 11，游戏内标题式大写 |
| 熄灯 | Polar Night Blackout | Dylan 12-13 指定 | 自拟；原文该刻是极昼的黄昏（卷4，第1025章，14650行） |
| 失控神卫 | Uncontrolled Divine Guard | Dylan 12-13 指定 | 自拟；译本有 uncontrolled divine power |
| 元素畸变体 | Elemental Aberration | 自拟 | aberration 是全书统一译法 |
| 错乱之龙 | Dragon of Chaos | 官方 | 译本 29 |
| 龙卵 | Dragon Egg | 官方 | 译本 256 |
| 增效剂 | Enhancer | 官方 | 译本 99 |
| 生命静滞车间 | Life Suspension Workshop | 官方 | 译本小写 life suspension workshop 1（卷4，第0956章，10225行） |
| 静滞车间 | Suspension Workshop | Dylan 12-14 定名 | 生命静滞车间的简称，取其后两词；全国龙卵库存的名字 |
| 信誉的力量 | Power of Credibility | Dylan 12-14 定名 | 自拟；信誉取译本 credibility（Mithril Vault’s credibility） |
| 永恒大屏障 | Eternal Great Shield | Dylan 12-13 指定 | 自拟；塔尔隆德穹顶在译本里通称 Great Shield |
| 神圣祭典 | Sacred Festival | Dylan 12-13 指定 | 信条与项目共用；译本小写 sacred festival 1、divine festival 2 |
| 授权指令 | Authorization Command | 定稿 | 成年礼开始时刻名（dialogue-draft §5.2，Dylan 12-14 选定） |
| 临别叮嘱 | Parting Words | 定稿 | 成年礼结束时刻名（dialogue-draft §5.3） |
| 龙族 | Dragonkin | 官方 | 译本 656 |
| 龙裔 | Dragonborn | 官方 | 译本 324 |
| 元老院 | Senate | 官方 | 译本 18 |
| 龙血议会 | Dragon Blood Council | 官方 | 译本 23 |
| 欧米伽 | Omega | 官方 | 译本 285 |
| 大护盾 | Great Shield | 官方 | 译本 61 |
| 永恒摇篮 | Eternal Cradle | 官方 | 译本 13 |
| 永恒风暴 | Eternal Storm | 官方 | 译本 78 |
| 诺蕾塔 | Nuoletta | 官方 | 译本 219，取多数 |
| 最终极的忤逆 | The Ultimate Defiance | 官方 | 赫拉戈尔领袖能力名；译本小写 ultimate defiance 2（英文全本 119713、133009 行），取标题式大写 |
| 塔尔隆德号 | Talronde Ship | 官方 | 译本写法（英文全本 119675 行） |
| 塔尔隆德号升空 | Ascent of the Talronde | 自拟 | 赫拉戈尔代理发射项目名（`PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH`） |
| 上层圣殿 | Upper Sanctum | 官方 | 译本 18；赫拉戈尔与高文的联动文本用 |
| 还款日 | Repayment Day | 自拟 | 安达尔议程名；译本只有 the third day after his debt was due（卷1，第0029章，1541行） |
| 迈向星空 | Reaching for the Stars | 官方 | 赫拉戈尔议程名；译本原句 Reaching for the stars is the greatest counterattack（英文全本 119741 行；卷5，第1033章，40行） |
| 选择和试错 | Choices and Trial and Error | 官方 | 恩雅议程名；译本原句片段 opportunities for choices and trial and error（英文全本 112431 行；卷4，第0973章，11334行） |
| 全额追讨 | Full Recovery | 自拟 | 安达尔违约后的战斗力能力名（`ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE`） |

## 7. 待登记

### 7.1 城市英文名

顺序即 `CityNames` 插入顺序（引擎按此取名）。英文照 [names.md](names.md) §2：§6 已定的照抄，译本有的照译本，自拟的标自拟；自译英文只要人名无误即默认通过（Dylan 12-14）。池共 20 个，达到 issue #68 的「20+」，不借人名凑数。

| # | 中文 | 英文 | LOC tag | 说明 |
|---|---|---|---|---|
| 1 | 阿贡多尔 | Argondor | `LOC_CITY_NAME_TSOD_TALRONDE_001` | 首都；Dylan 12-13 指定并 12-14 确认，译本多数写法 Agondale |
| 2 | 阿帕索尔 | Apasol | `LOC_CITY_NAME_TSOD_TALRONDE_002` | 译本 1 次 |
| 3 | 塔尔隆德 | Talronde | `LOC_CITY_NAME_TSOD_TALRONDE_003` | 国名，与文明名同写，承接上层与下层塔尔隆德 |
| 4 | 阿卡托许 | Akatoosh | `LOC_CITY_NAME_TSOD_TALRONDE_004` | 译本 1 次 |
| 5 | 龙临堡 | Dragonwatch Keep | `LOC_CITY_NAME_TSOD_TALRONDE_005` | 译本 33 次 |
| 6 | 唤龙峡湾 | Dragon Summoning Gulf | `LOC_CITY_NAME_TSOD_TALRONDE_006` | 译本 13 次；位置在塞西尔一侧，Dylan 12-14 保留 |
| 7 | 龙跃崖 | Dragon Leap Cliff | `LOC_CITY_NAME_TSOD_TALRONDE_007` | 译本 16 次 |
| 8 | 极北群山 | Arctic Mountains | `LOC_CITY_NAME_TSOD_TALRONDE_008` | 译本 11 次 |
| 9 | 极北之地 | Arctic Region | `LOC_CITY_NAME_TSOD_TALRONDE_009` | 译本 12 次 |
| 10 | 破碎海岸 | Broken Shore | `LOC_CITY_NAME_TSOD_TALRONDE_010` | 译本 13 次 |
| 11 | 涡流岛 | Vortex Island | `LOC_CITY_NAME_TSOD_TALRONDE_011` | 译本 1 次 |
| 12 | 晶岩山丘 | Crystal Rock Hillock | `LOC_CITY_NAME_TSOD_TALRONDE_012` | 译本 17 次 |
| 13 | 裂岩山 | Splitrock Mountain | `LOC_CITY_NAME_TSOD_TALRONDE_013` | 译本 1 次 |
| 14 | 鲁斯河谷 | Rus Valley | `LOC_CITY_NAME_TSOD_TALRONDE_014` | 译本 1 次 |
| 15 | 灼热裂谷 | Blazing Rift | `LOC_CITY_NAME_TSOD_TALRONDE_015` | 译本小写 blazing rift 1 次，取标题式大写 |
| 16 | 入海半岛 | Peninsula Toward the Sea | `LOC_CITY_NAME_TSOD_TALRONDE_016` | 译本引号专名 Peninsula toward the sea 1 次，取标题式大写 |
| 17 | 诗碑广场 | Poetry Square | `LOC_CITY_NAME_TSOD_TALRONDE_017` | 自拟，译本只有小写 poetry square 1 次 |
| 18 | 无名龙冢 | Nameless Dragon Tombs | `LOC_CITY_NAME_TSOD_TALRONDE_018` | 译本 5 次（标题式大写 4） |
| 19 | 龙印石柱 | Dragon Seal Pillar | `LOC_CITY_NAME_TSOD_TALRONDE_019` | 译本 1 次 |
| 20 | 滨海郡 | Coastal Shire | `LOC_CITY_NAME_TSOD_TALRONDE_020` | 译名对照；提丰城名池同名，放最末，前 19 个用尽才会取到（Dylan 12-14） |

### 7.2 已定与未定的专名、显示名

| 项 | 现状 |
|---|---|
| 阿贡多尔的英文 | Argondor，Dylan 12-14 确认 |
| 成年礼开始时刻（D15） | 开始时刻选定 A「授权指令」Authorization Command，启动通知取始-A；结束时刻「临别叮嘱」Parting Words（§6） |
| 三位领袖的议程显示名与联动态度取值（D11） | 「还款日」「迈向星空」「选择和试错」与态度取值已按 dialogue-draft §3.4、§4.3 写进文本与数据文件（§3.6–§3.8、§3.13），待点头；ID 按领袖取，不随显示名变化 |
| 文明能力与领袖能力的显示名（D10） | 已定：文明「生命静滞」、安达尔「信誉的力量」、赫拉戈尔「最终极的忤逆」、恩雅「永恒摇篮」；账本面板「秘银总账」 |
| 文明显示名（D1） | 已定「塔尔隆德」 |
| 《恶龙与骑士》《带炫酷灯环的第三颗辅助心脏》的英文名 | 已定：用 §6 的自拟名，Dylan 12-27（原著与译本都没有这两个名字） |
| 安苏·王国守护者之盾 | #84。英文未定：`Guardian Shield of Anzu` 或译本的 `Shield of the Protector of Anzu Kingdom`。对象类型不用 `GREATWORKOBJECT_RELIC`（master §10.1）。数据库 ID 待探针后登记，必须含 `TALRONDE` |

### 7.3 怪物所属阵营

阵营原则（Dylan 12-14）：自由城、蛮族、专属阵营三种都可以试，用哪种取决于哪种能稳定地对玩家保持敌对；P0 探针 4 先验证自由城，备选是蛮族阵营加专属免疫能力 `ABILITY_TSOD_TALRONDE_ORDEAL`（`CLASS_TSOD_TALRONDE_ORDEAL` 标签），再备选专属阵营。要求不变：免疫使徒「异教徒转化」与反蛮族政策卡（纪律），允许其他文明与城邦攻击 Boss。状态：测试中，结论由 #74 回报后登记。

### 7.4 跨包接口与待核

| 项 | 涉及包 | 说明 |
|---|---|---|
| 分部汇总 | #72 → #75、#77 | #75 读 `TSOD_TALRONDE_BRANCH_REG`（登记串每条的第一段是承载分部的外国玩家编号）取得要加外交能见度的文明；#77 读 `TSOD_TALRONDE_BRANCH_NATIONS`（国家数）；键的编码见 §3.11 |
| 债务条目编码 | #75 → #72 | `TSOD_TALRONDE_DEBTS_<i>`（i 从 1 到 `TSOD_TALRONDE_DEBTS`）是九个数字用逗号连接：债务国玩家编号、协议生效回合、期限（回合）、本金（安达尔给出的一次性金币减去对方给出的）、计息本金、每回合还款额、状态（0 未了结、1 违约）、违约金余额、违约金一份的金额；账本窗口读它 |
| 极限竞技场辐射 | #72 | `Buildings.RegionalRange` 对宜居度类效果是否生效未验证；不行就用地块属性标记（`TSOD_TALRONDE_ARENA_COVER`）；P0 评估 |
| 英雄弹窗与停放旗帜 | #79 | 官方 `HeroesPopup.lua` 的肖像表是局部表，缺行时发现、寿命到期、阵亡弹窗分别在第 169、230、287 行报错（套件 `domains/ui/screens/hero-portrait-table.md`）；停放英雄的旗帜只有替换 `UnitFlagManager` 能隐藏（`hide-unit-flag.md`）。本 mod 不替换这两个上下文，白银已经替换了它们。实测（test-log 第 17 轮）：不替换时三种弹窗都不出、停放时两面旗；`tests/heroes_harness/replace/` 的两份替换（`LoadOrder` 210100）单开和同开白银都通过。形态做法是两个单位类型加停放。替换是否接进 mod 待决（#79 Q5） |
| 联动问候的显示脚本 | #75 | 文件 `UI/TsoDTL_Greeting.xml` + `.lua`（IG AddUserInterfaces `TsoDTL_IG_UI_Greeting`，LoadOrder 18400，InGame），建表 `Core/TsoDTL_Greeting.sql`（`TsoDTL_IG_Core`）；订阅 `Events.DiplomacyStatement`，在官方 `DiplomacyActionView` 写完台词后，把 `/InGame/DiplomacyActionView/LeaderResponseText` 覆盖成配对台词，只在四种初见开场语句（`FIRST_MEET_NEAR_RECIPIENT`、`_VISIT_RECIPIENT`、`_NEAR_INITIATOR`、`FIRST_MEET_NO_MANS`，子类型 NONE）时显示，每对只一次；范本白银 `UI/TsoDSE_Greeting`；日志 `Greeting ready, N pair(s) registered`、`Greeting shown: <tag> to player <id>` |
| 顶部菜单入口 | #72 | 评估与风险见 §5.4，P0 验证；状态：测试中，先验证做完再看 |
| 保管费统计表 | #72 | 界面监听全部相关变化并经 `TSOD_TALRONDE_SYNC_LEDGER` 写入 `TSOD_TALRONDE_LEDGER_*`（§3.11）；事件覆盖由 P0 探针 1 核实，状态：测试中 |
| 火箭发射选型 | #76 | 路线开关 `LAUNCH_ROUTE`，当前 `SPACEPORT`（免费宇航中心加官方卫星项目）；新增 ID 见 §3.7，依据见 §10.1 |
| 守护者之盾 | #84 | 依赖 #72 的秘银分部。文件名仍要符合 §5.2 的 `_Cecil` 后缀，探针前不进 gen。交付方式见 master §10.1，不登记成遗物类型 |

## 8. 之后：美术、模型、可选内容

美术全部属 #80（Windows）；本节只登记名字。最终图由用户生，Claude 写规格、抠图缩放、登记。借用官方图标的每一项和出图进度记在 [`docs/art-todo.md`](../../../docs/art-todo.md)。

| 类别 | 名称 | 说明 |
|---|---|---|
| XLP 包 | `TsoDTL_Icons`（图标与国徽贴图）、`TsoDTL_Leaders`（领袖界面图、背景）、`TsoDTL_LeaderFallbacks`（外交后备立绘）、`TsoDTL_Units`（包名 `units/tsod_talronde_dragon`，巨龙模型）、`TsoDTL_Moments`（历史时刻插图）、`TsoDTL_UILensAsset`（忠诚度透镜） | 包名带前缀，避免与别的系列 mod 的 `UITextures` 等同名；`src/TSODTalrondeEmpire.Art.xml` 在第一个包出现时由 #80 建 |
| 图集 | `ICON_ATLAS_` + 图标名去掉 `ICON_`，每个图标一个图集；迷雾版加 `_FOW` | 国徽与领袖在 `Icons_Civilization`，其余在 `Icons_Content`；通知图标指向官方通知图集 |
| 图标名 | `ICON_CIVILIZATION_TSOD_TALRONDE`、`ICON_LEADER_TSOD_TALRONDE_<领袖>`（名字不可改，载入画面按类型拼名）；内容图标 `ICON_<类型 ID>`（含 `_PORTRAIT`、`_FOW`） | `Config.sql` 已引用前两类 |
| 领袖贴图 | `LEADER_TSOD_TALRONDE_<领袖>_NEUTRAL`、`_BACKGROUND`、`_LOADING_FOREGROUND`，恩雅另有 `_LOADING_BACKGROUND`；外交后备 `FALLBACK_NEUTRAL_LEADER_TSOD_TALRONDE_<领袖>`（可加 `_HAPPY`、`_ANGRY`） | 开局、载入、外交共用 `_BACKGROUND`，引用在 `Config.sql` 与 `Leader_<领袖>.sql` |
| 历史时刻贴图（456×332，复古褐调淡边） | `MOMENT_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT`、`MOMENT_BUILDING_TSOD_TALRONDE_EXTREME_ARENA`、`MOMENT_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON`、`MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START`、`MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_END` | 套件 `domains/art/illustrations/moment-rows.md` |
| 模型 | 纯血巨龙（普通龙形与 Boss 的缩放、变色变体）；秘银宝库挂 `Landmarks.artdef` 与 `Districts.artdef`；极限竞技场挂 `Buildings.artdef` 与 `Landmarks.artdef` | 不做建筑 3D 光罩 |
| 国徽与配色 | 国徽参考 `library/徽记与地图/洛伦五常.png`；配色避开塞西尔、提丰、白银 | Dylan 12-13；出图在 Windows 机上做，把关后才导入 |
| 可选内容 | 梅丽塔彩蛋（§3.10，条件加载）；百科 `Core/TsoDTL_Pedia.sql` 与 `Texts/TsoDTL_Text_Pedia.sql`（后续） | 百科分组与页面 ID 用 `TSOD_TALRONDE_` 前缀 |

## 9. 测试 harness 与测试文件（永不发布）

harness 是手写 `.modinfo` 的机制探针（做法乙，impl-plan §0.4）：`AffectsSavedGames = 1`，依赖风云变幻，**永不发布**，不进 `.civ6proj`，不计入 §1 的 Mod GUID。它们的标识符都含 `TALRONDE`（`TSOD_TALRONDE_<包键>_PROBE_*`），`db_load_test.py --prefix TALRONDE` 清得到；harness 不挂到任何特性，探针用 `Player:AttachModifierByID` 造局面。

| harness 目录（`tests/`） | 名称 | GUID | 包 |
|---|---|---|---|
| `probe_harness` | 塔尔隆德 · 数值探针 | `1bf4f888-7b6e-4fc3-9747-9c40bb2a6db2` | #70 |
| `eggs_harness` | 塔尔隆德 · 龙卵底座探针 | `b87361d0-ee3c-46d0-8520-b85dc4bdb704` | #71 |
| `mithril_harness` | 塔尔隆德 · 秘银底座探针 | `7541190e-6d25-4203-ae51-b505d8387308` | #72 |
| `dragon_harness` | 塔尔隆德 · 龙使与巨龙探针 | `eb4b56ff-3993-48d6-99d4-e31cb8f6db04` | #73 |
| `rite_harness` | 塔尔隆德 · 成年礼探针 | `0b44b365-9e29-4907-9a21-47eb1dd56b0b` | #74 |
| `andar_harness`（`TSODTalrondeAndarProbe`） | 塔尔隆德 · 安达尔探针 | `99da448c-5353-4f1e-8ada-b40e033b359f` | #75 |
| `heragor_harness`（`TSODTalrondeHeragorProbe`） | 塔尔隆德 · 赫拉戈尔探针 | `0e680e5c-c9ce-43a2-89ec-6f8b4922861c` | #76 |
| `enya_harness`（`TSODTalrondeEnyaProbe`） | 塔尔隆德 · 恩雅旅游与领土探针 | `af4aef99-c55b-478f-b4df-67bf76361c76` | #77 |
| `heroes_harness` | 塔尔隆德 · 梅丽塔探针（不带手写 `.modinfo`：正式文件的临时构建加探针覆盖层） | `daa9464d-7f1e-4585-9eb5-bdd01f9935d2` | #79 |

领袖三包的 harness 数据 ID（`.modinfo`、`TsoDTL_<包键>Probe*.sql` 在各自目录；探针不挂到正式特性）：

| 包 | 内容 | ID |
|---|---|---|
| #75 | 战斗力能力（本土与敌境各一）与修正 | `ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS`、`ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY`、`TSOD_TALRONDE_ANDAR_PROBE_CS_STRENGTH`、`TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY_STRENGTH` |
| #75 | 买区域原型与对照 | `TSOD_TALRONDE_ANDAR_PROBE_PURCHASE`、`_ANDAR_PROBE_PURCHASE_IN_CITY`、`_ANDAR_PROBE_PURCHASE_NEVER` |
| #75 | 需求与需求组 | `REQ_` / `REQSET_TSOD_TALRONDE_ANDAR_PROBE_{CITY_HAS_CC,CITY_HAS_SPACEPORT,IN_ENEMY_LAND}` |
| #76 | 代理发射项目与解锁修正 | `PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH`、`MODIFIER_TSOD_TALRONDE_HERAGOR_PROBE_ALLOW_PROJECT`、`TSOD_TALRONDE_HERAGOR_PROBE_ALLOW_LAUNCH` |
| #76 | 太空测试项目（造价 100000，读乘数用）、揭图、首都固定产出、乘数阶梯 | `PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE`、`TSOD_TALRONDE_HERAGOR_PROBE_REVEAL`、`_HERAGOR_PROBE_BASE_PROD`、`_HERAGOR_PROBE_BASE_SCI`、`_HERAGOR_PROBE_SPACE_<1,2,4,8,16>` |
| #77 | 旅游基数、旅游百分比修正、闸门（地块属性位）与宜居度 | `TSOD_TALRONDE_ENYA_PROBE_BASE_TOURISM`、`_ENYA_PROBE_PCT_25`、`_ENYA_PROBE_GATE`、`_ENYA_PROBE_GATE_PCT`、`_ENYA_PROBE_AMENITY_10` |
| #77 | 需求与需求组 | `REQ_TSOD_TALRONDE_ENYA_PROBE_{CC,GATE_BIT,GATE_PLAYER}`、`REQSET_TSOD_TALRONDE_ENYA_PROBE_{CC,GATE_DISTRICT,GATE_PLAYER}` |
| #75–#77 | 探针脚本读写的 Game 属性（只在探针里用，名字以 `TSODTL_` 开头，不进正式脚本） | `TSODTL_ANDAR_*`、`TSODTL_HERAGOR_CMD`、`TSODTL_HERAGOR_UICMD` 等 |

测试文件与脚本（`tests/`）：

| 文件 | 内容 | 包 |
|---|---|---|
| `andar_tests.lua`、`heragor_tests.lua`、`enya_tests.lua` | LuaJIT 桩测试，由 `run_tests.lua` 按 `*_tests.lua` 收集 | #75、#76、#77 |
| `andar_harness/`、`heragor_harness/`、`enya_harness/` | 各含 `RUN.txt`（部署与判据）、`drive/`（实机驱动脚本）、手写 `.modinfo` 与探针数据；`heragor_harness/` 与 `enya_harness/` 另有 `dryrun/`（用桩调试端口的干跑） | #75、#76、#77 |
| `probes/andar_*.lua`、`probes/heragor_*.lua`、`probes/enya_*.lua` | 探针脚本，经 `tuner_client.py run` 在 `GameCore_Tuner` 或 `InGame` 里跑 | #75、#76、#77 |
| `heroes_tests.lua`、`heroes_ui_tests.lua` | LuaJIT 桩测试 | #79 |
| `heroes_harness/` | `RUN.txt`（部署、顺序与判据）、`drive/`、`probes/heroes_p*.lua`、`replace/`（只在探针里用的官方界面替换） | #79 |

## 10. 设计解读与出入

每条写文件当前的事实，与 master-plan 不同的地方标明。

### 10.1 赫拉戈尔（#76）

- **发射路线**：`Scripts/TsoDTL_Heragor.lua` 的 `LAUNCH_ROUTE` 默认 `SPACEPORT`。成年礼完成（`TSOD_TALRONDE_RITE_STATE` 为 2）时，已有宇航中心的城作发射城，否则先首都、再其他己方城市，在城市周围三圈内第一个可建的己方格上用 `CityBuildQueue:CreateIncompleteDistrict`（进度 100）落地官方宇航中心；发射城记在 `HERAGOR_LAUNCH_CITY`。`CityBuildQueue:CreateDistrict` 让游戏崩溃（test-log 第 9 轮），任何脚本和探针都不调用它。用的是官方 `PROJECT_LAUNCH_EARTH_SATELLITE`：官方数据（`ProjectPrereqs`）把登月的前置写成该项目，后续太空项目与科技胜利的计数都接在它后面。`PROXY` 路线用专属项目 `PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH`，实机读数是面板第一阶段不点亮（第 9 轮 X12），所以取 `SPACEPORT`。
- **火箭研究**：`GRANT_ROCKETRY` 默认 `true`。`SPACEPORT` 路线下，成年礼完成时赫拉戈尔没有 `TECH_ROCKETRY`（官方卫星项目的科技前置）就免费给出：成年礼在 `TECH_PRINTING` 就能进行，远早于火箭研究。改为 `false` 要同步 `LeaderTrait` 文本。
- **排队**：Gameplay 不能把项目放进建造队列。本地的赫拉戈尔玩家由 `UI/TsoDTL_HeragorLaunch` 排：Gameplay 在发射中写 `HERAGOR_LAUNCH_PROJECT`（就绪判断放在 Gameplay：界面读到新给的科技要晚一回合），界面在队列空时发 `VALUE_REPLACE_AT` 槽 0 的请求（`ProductionPanel.lua` 的单槽请求），否则 `VALUE_APPEND` 到队尾，再用相邻的 `VALUE_SWAP`（`ProductionHelper.lua` 的 `SwapQueueItem`）逐格挪到队首，原有项目顺序不变；队列已满（现行项目加 7 项）时替换末位，与官方面板一致。同一种请求每回合只发一次，没生效的下回合重发。AI 不走界面脚本：AI 清单把该项目列为偏好，由 AI 自己排入。揭开全图、落地宇航中心、送科技不依赖排队。
- **完成卫星项目**：脚本只在项目已是发射城当前生产项目时完成它：界面发 `TSOD_TALRONDE_HERAGOR_FINISH_LAUNCH` 当场完成，回合开头、载入画面关闭、击杀事件各再检查一次。先用 `FinishProgress`；之后项目仍在队首就记日志，下一次检查改用 `AddProgress`，量是项目造价乘游戏速度的 `CostMultiplier`（第 9 轮在 `GameCore_Tuner` 里 `AddProgress(900)` 完成过卫星项目；其他速度没有实机读数）。
- **提前解锁**：赫拉戈尔的成年礼解锁科技是 `TECH_PRINTING`（印刷术），其他领袖是 `TECH_INDUSTRIALIZATION`；解锁只看科技，与人口无关。
- **科研台阶只数人口**：全国城市人口之和每 10 点一阶（`POP_PER_STEP` 10），最多 10 阶，每阶科技值 +4%（master-plan §8.2 写「及龙卵投放」，实现不计龙卵）；每回合对全部城市的市中心地块重写 `HERAGOR_SCI_<n>`，人口回落时加成随之回落。
- **太空阶梯**：献祭龙卵数（`TSOD_TALRONDE_RITE_SACRIFICE`）取 `min(20, 枚数)`，每枚 +5%，拆成 1、2、4、8、16 五档，各档修正用 `AttachModifierByID` 一次挂上，封顶 +100%。
- **击杀监听挂在 `LoadScreenClose`**：#74 的 Boss 被击杀时在 `Events.UnitKilledInCombat` 里结束成年礼。赫拉戈尔脚本的击杀监听在 `Events.LoadScreenClose` 里才注册，排在 #74 监听的后面，读到的是新状态；回合开头与载入画面关闭时各再检查一次，发射的每一步按 `HERAGOR_LAUNCH` 状态幂等。

### 10.2 恩雅（#77）

- **魅力是整城**：官方没有逐地块的魅力修正，`MODIFIER_PLAYER_CITIES_ADJUST_CITY_APPEAL` 抬高整座城所有地块的魅力。挑城靠市中心地块属性 `TSOD_TALRONDE_ENYA_COLD`（市中心在雪地、雪丘、冻土或冻土丘上），不是逐个雪地与冻土地块；master-plan §8.3 写的是雪地与冻土的魅力。
- **旅游百分比按分部占比，不能指定国家**：`MODIFIER_PLAYER_ADJUST_TOURISM` 是玩家外出旅游总量的百分比（官方电脑科技、环保主义同形），数据层没有「对某个国家」的需求。脚本取「开设了恩雅分部的外国主要文明数 ÷ 外国主要文明数」乘 `ENYA_BRANCH_TOURISM_PCT`（25），四舍五入，写成五位二进制到首都市中心；全部外国都有分部时是 +25%，没有分部是 0。
- **分部数滞后一回合**：`TSOD_TALRONDE_BRANCH_NATIONS` 由 `Scripts/TsoDTL_Mithril.lua` 在回合开始写；`TsoDTL_Enya.lua` 的文件名字母序在它前面，同一回合开始时先读，读到的是上一回合写入的值。
- **溢出点数**：`max(0, 宜居度 − ceil(人口 ÷ 2) − 5)`，与 `Scripts/TsoDTL_Eggs.lua` 的欣喜若狂门槛同一公式；每点换 `ENYA_TOURISM_PER_OVERFLOW`（3）点文化与 3 点旅游，七位账本上限 127。
- **局部取值**（`Core/TsoDTL_Enya.sql`，无 balance-analysis 行）：寒地地块 +1 文化 +1 生产力、整城魅力 +2、屏障战力 +5、屏障每回合额外回血 10（见 §3.14）。
- **问候表**：`TSOD_TALRONDE_GreetingPairs`（§3.13）由 `Core/TsoDTL_Greeting.sql` 建，`Compat/TsoDTL_Compat_Leaders.sql` 填行；读它的界面脚本是 §7.4 的 `UI/TsoDTL_Greeting`；只在初见显示，之后进外交界面不再问候。
- **屏蔽成年礼**：靠 #74 的 `REQSET_TSOD_TALRONDE_NOT_ENYA`，本包不解锁、不建项目门禁。

### 10.3 安达尔（#75）

- **全额追讨只对违约国**：数据层没有「对手是玩家 X」的需求，用守方所在格的属性区分两侧。安达尔进攻带 `ANDAR_DEBTOR_HERE` 的格时 +ANDAR_DEFAULT_CS；违约国单位进攻带 `ANDAR_CREDITOR_HERE` 的格时减同样数值（等效于安达尔守方加成）。违约国的城市与军营远程攻击安达尔时没有减值（城市不能带能力）。
- **贷款的识别**：安达尔给一次性金币、不给每回合金币，对方给每回合金币（期限统一且大于 0）、一次性金币少于安达尔给的；本金是两者之差。本金与每回合金额在 `DiplomacyDealEnacted` 时从 `DealManager.GetWorkingDeal` 读取；活跃协议只含债务方的每回合项（一次性金币项不保留），条目以该项仍在为存续依据，重扫与读档不新建条目。
- **信用利差**：计息本金取「本金」与「0.25 × 债务国每回合总金币收入 × 期限」（`REPAY_SHARE`）的较小者，取不到收入时用全额；每回合按 `0.1 × 计息本金 ÷ 期限` 累计千分位，满 1000 付 1 金币；协议生效后下一回合起计。
- **违约与掠夺返金**：债务国在期内宣战即违约。违约金池 = `floor(0.5 × 每回合金币 × 剩余回合)`（`RECOVERY`），分 5 份（`PAYOUT_SLICES`），每份 `ceil(池 ÷ 5)`；安达尔的单位劫掠债务国的改良设施取回 1 份，劫掠区域或建筑取回 2 份（`DISTRICT_SLICES`），不超过余额。与该国和平或该国灭亡时，这条追讨结束，余额作废。
- **议程互斥**：`AGENDA_TSOD_TALRONDE_ANDAR` 与官方 `AGENDA_BILLIONAIRE`、`AGENDA_BACKSTAB_AVERSE` 写进 `ExclusiveAgendas`，避免同一行为被两条议程重复计。
- **其余**：保管金加成写玩家属性 `KEEP_ITEM_PLUS`（1），由 Mithril 脚本读；外交能见度对每个承载安达尔分部的文明用 `SetVisibilityOn` 加 1，用 `ANDAR_VIS_<编号>` 判断那一级是否仍是脚本设置的；常量见 §3.14。
