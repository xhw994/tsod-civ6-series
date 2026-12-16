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
| criteria | `TsoDTL_ModCecil`、`TsoDTL_ModTyphon`、`TsoDTL_ModSilver` = `ModInUse <对方 GUID>` + `RuleSetInUse RULESET_EXPANSION_2` | 同一个 `<Criteria>` 里两条都要满足：联动引用的领袖特性只在对方的风云变幻数据里存在 |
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
| 联动（#75–#77 的 Compat 文件） | `<CECIL / TYPHON / SILVER>_<领袖>_`，需求与需求组同前缀，不跨文件共用 |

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
| 前端条目（每位领袖一行 `Players`，共 3 行；特色项 `PlayerItems` 共 12 行，见 §5.6） | `Core/TsoDTL_Config.sql` | #70 建；`PlayerItems` 由统筹者写 |

### 3.2 生命静滞、城名与欣喜若狂（#71）

| 内容 | ID | 所属包 |
|---|---|---|
| 城名 002–020（首都 001 在 §3.1；共 20 个，英文见 §7.1） | `LOC_CITY_NAME_TSOD_TALRONDE_002` 至 `_020` | #71 |
| 市民名（只用原著层：纯血巨龙 001–008、圣龙公国龙裔 009–015，见 [names.md](names.md) §6） | `LOC_CITIZEN_NAME_TSOD_TALRONDE_001` 至 `_015` | #71 |
| 欣喜若狂的需求与需求组（Lua 每回合在市中心地块写属性 `TSOD_TALRONDE_ECSTATIC`，修正读该标记；#78 引用） | `REQ_TSOD_TALRONDE_CITY_ECSTATIC`、`REQSET_TSOD_TALRONDE_CITY_ECSTATIC` | #71 |
| 备用龙卵资源（未建：没有项目需要 `PrereqResource` 门禁；库存真值在玩家属性 `EGGS`，需要时再建） | `RESOURCE_TSOD_TALRONDE_EGG` | #71 |
| 增长停滞与每人口补粮修正、雪地冻土产出修正（16 条）、对应需求与需求组（仅 #71 内部使用） | `TSOD_TALRONDE_STASIS_*`、`REQ_TSOD_TALRONDE_STASIS_*`、`REQSET_TSOD_TALRONDE_STASIS_*` | #71 |
| 认领与自动分配的界面文本、特质名「生命静滞」（英文 Life Suspension） | `LOC_TSOD_TALRONDE_STASIS_NAME`、`LOC_TSOD_TALRONDE_EGG_{CLAIM_NAME,CLAIM_DESCRIPTION,STOCK,HATCH,FAIL_EMPTY,PAUSED,AUTO_NAME,AUTO_ON_DESCRIPTION,AUTO_OFF_DESCRIPTION}`；图标占位 `ICON_TSOD_TALRONDE_EGG_CLAIM`、`ICON_TSOD_TALRONDE_EGG_AUTO`（#80，暂借官方图标） | #71 |
| 龙使与纯血巨龙：形态能力 `ABILITY_TSOD_TALRONDE_DRAGON_FORM_ENVOY/_DRAGON`、时代战力能力 `ABILITY_TSOD_TALRONDE_DRAGON_ERA_{CLASSICAL,MEDIEVAL,RENAISSANCE,INDUSTRIAL,MODERN,INFORMATION}`、修正 `TSOD_TALRONDE_DRAGON_ENVOY_NO_ATTACK/_ENTER_LANDS`、`_DRAGON_FORM_IGNORE_TERRAIN/_MOVE`、`_DRAGON_ERA_<ERA>_STRENGTH`、`_STIM_STRENGTH`、`_STIM_MOVE`（均 #73 内部）；LOC 族 `LOC_ABILITY_TSOD_TALRONDE_DRAGON_FORM_*`、`LOC_TSOD_TALRONDE_DRAGON_*`、`LOC_TSOD_TALRONDE_STIM_*`；图标占位 `ICON_TSOD_TALRONDE_DRAGON_SWITCH`、`_STIM_INJECT`（#80）；新造英文词 Human Form、Dragon Form、Take Dragon Form、Take Human Form、Inject Enhancer | #73 |
| 成年礼：项目 `PROJECT_TSOD_TALRONDE_COMING_OF_AGE`（Cost 500，`UnlocksFromEffect`，解锁科技 `TECH_INDUSTRIALIZATION` 在 `Core/TsoDTL_Rite.sql` 一处）、`MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT`、`TSOD_TALRONDE_COMING_OF_AGE_ALLOW`、`REQ_TSOD_TALRONDE_NOT_ENYA`（#76、#78 可复用）、`REQSET_TSOD_TALRONDE_NOT_ENYA`、`REQ_TSOD_TALRONDE_COMING_OF_AGE_TECH`、`REQSET_TSOD_TALRONDE_COMING_OF_AGE_UNLOCK`；单位 `UNIT_TSOD_TALRONDE_{RAMPANT_GUARDIAN,ELEMENTAL_ABERRATION,DERANGED_DRAGON_1,_2,_3}`（`_3` 默认不用）、能力 `ABILITY_TSOD_TALRONDE_ORDEAL`、`_ORDEAL_DISCIPLINE`、`_ORDEAL_ERA_<CLASSICAL…INFORMATION>`；终局回报位修正 `TSOD_TALRONDE_AWAKENING_{PRODUCTION,SCIENCE}_{1,2,4,8,16,32,64}`；载体 `BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START/_END`（贴图 `MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START/_END`）；通知槽 `USER_DEFINED_8`（开始，仅人类）、`USER_DEFINED_9`（完成，仅人类），图标借官方 `ICON_ATLAS_NOTIFICATIONS` 89 与 57（#80）；LOC 族 `LOC_PROJECT_TSOD_TALRONDE_COMING_OF_AGE_*`、`LOC_UNIT_TSOD_TALRONDE_<怪物>_*`、`LOC_ABILITY_TSOD_TALRONDE_ORDEAL_*`、`LOC_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_*`、`LOC_TSOD_TALRONDE_RITE_{START,END}_{SUMMARY,MESSAGE}` | #74 |
| 分部奢侈品副本：每种奢侈品一个专属资源 `RESOURCE_TSOD_TALRONDE_COPY_<奢侈品名>`（共 28 个，RESOURCECLASS_ARTIFACT，Happiness 4，Frequency 0，不进交易界面又给宜居度；由 `tools/gen_branch_copies.py` 生成 SQL 与文本）、`LOC_TSOD_TALRONDE_COPY_<名>_NAME`；外国拥有但没有副本的奢侈品（CINNAMON、CLOVES、COSMETICS、JEANS、PERFUME、TOYS 与塞西尔 POTION）跳过并写日志 | #72 |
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
| 极限竞技场的辐射与宜居度增强（半径符号 R_ARENA；实现候选 `Buildings.RegionalRange` 或 Lua 属性标记，见 master-plan §5.2） | 修正族 `TSOD_TALRONDE_ARENA_*`；走属性标记时用地块属性 `TSOD_TALRONDE_ARENA_COVER` | #72 |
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
| 通知图标定义 `ICON_NOTIFICATION_USER_DEFINED_8`、`ICON_NOTIFICATION_USER_DEFINED_9`（名字由引擎按槽位固定；借官方通知图集占位，借用记在 #80） | `Icons/TsoDTL_Icons_Notifications.sql` | #74 |

**通知槽位**：官方 `NotificationTypes.USER_DEFINED_1..9`，不登记自定义通知类型（实机不显示）。提丰占 1–5，白银占 6–7，塞西尔与梦境之城不用槽位；塔尔隆德用 **8（成年礼启动）与 9（成年礼完成）**，两个槽位都归 #74。#71、#72、#73 不使用通知槽，龙卵、库存、分部、增效剂的状态在城市按钮、单位按钮与账本窗口里显示。

### 3.6 安达尔（#75）

| 内容 | ID | 所属包 |
|---|---|---|
| 议程（ID 按领袖取，不随议程显示名变化） | `AGENDA_TSOD_TALRONDE_ANDAR` | #75 |
| 议程特性 | `TRAIT_AGENDA_TSOD_TALRONDE_ANDAR` | #75 |
| 全额追讨能力（违约国战斗力加成） | `ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE` | #75 |
| 金币买区域（挂领袖特性，作用于建有秘银宝库的城市） | `TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS` | #75 |
| 其余修正（保管金加成、能见度、信用利差、议程态度） | 修正族 `TSOD_TALRONDE_ANDAR_*` | #75 |
| AI 清单与议程伪产出清单 | `TSOD_TALRONDE_ANDAR_VICTORIES`、`_DISTRICTS`、`_BUILDINGS`、`_UNITS`、`_AGENDA_PSEUDOYIELDS` | #75 |

### 3.7 赫拉戈尔（#76）

| 内容 | ID | 所属包 |
|---|---|---|
| 议程 | `AGENDA_TSOD_TALRONDE_HERAGOR`、`TRAIT_AGENDA_TSOD_TALRONDE_HERAGOR` | #76 |
| 人口积累增益、提前解锁成年礼、成年礼完成即火箭发射、太空项目生产力 | 修正族 `TSOD_TALRONDE_HERAGOR_*`（本人的项目解锁修正也在此族，不占用 `COMING_OF_AGE_` 族） | #76 |
| AI 清单与议程伪产出清单 | `TSOD_TALRONDE_HERAGOR_VICTORIES`、`_DISTRICTS`、`_BUILDINGS`、`_UNITS`、`_AGENDA_PSEUDOYIELDS` | #76 |

火箭发射选 ① 代理项目还是 ② 免费宇航中心由 #76 的预研定；新增的项目、建筑 ID 回报后登记。

### 3.8 恩雅（#77）

| 内容 | ID | 所属包 |
|---|---|---|
| 议程 | `AGENDA_TSOD_TALRONDE_ENYA`、`TRAIT_AGENDA_TSOD_TALRONDE_ENYA` | #77 |
| 永恒大屏障、圣所仰望、分部单向旅游 | 修正族 `TSOD_TALRONDE_ENYA_*`（屏蔽成年礼靠 #74 的需求组 `REQSET_TSOD_TALRONDE_NOT_ENYA`，本包不再建） | #77 |
| AI 清单与议程伪产出清单 | `TSOD_TALRONDE_ENYA_VICTORIES`、`_DISTRICTS`、`_BUILDINGS`、`_UNITS`、`_AGENDA_PSEUDOYIELDS` | #77 |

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
| 特技及其余能力（翻窗拜访 / 秘银贵宾委托；硬着陆 / 辅助心脏过载） | `ABILITY_TSOD_TALRONDE_MELITA_*`、修正族 `TSOD_TALRONDE_MELITA_*` | #79 |
| 命令 | `TSOD_TALRONDE_MELITA_SWITCH_ENVOY`、`TSOD_TALRONDE_MELITA_SWITCH_DRAGON`、`TSOD_TALRONDE_MELITA_CAST_SKILL` | #79 |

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
| Player | `TSOD_TALRONDE_KEEP_ITEM_PLUS`、`TSOD_TALRONDE_KEEP_CAP_PLUS` | 保管金领袖加成：单件值加成与上限加成（安达尔玩家，取 `ANDAR_ITEM_PLUS`、`ANDAR_CAP_PLUS`）；nil 按 0 | #75 | #72（收入公式只有一份） |
| Player | `TSOD_TALRONDE_BRANCH_OPEN`、`_BRANCH_NATIONS`、`_BRANCH_VAULTS`、`_BRANCH_REG`、`_BRANCH_SUMMARY`、`_BRANCH_UNITS`、`_BRANCH_COST`、`_KEEP_REMAINDER`、`_KEEP_TURN` | 秘银分部汇总：已开分部数、国家数、宝库数、登记串（`owner:city:x:y:copyIndex;…`，最后一段是副本资源的索引，不是真实奢侈品的索引，-1 表示没复制）、界面汇总串（`owner,city,state,feeThousandths,ww,nw,gw,relic,artifact;…`，state 0 正常 1 交战 2 熄灯暂停）、商人白名单（`;NAME;NAME;`）、开设费用、保管金千分位余数与结算回合 | #72 | #72 |
| Player（外国） | `TSOD_TALRONDE_BRANCH_HOSTED` | 该玩家的城里被开设的分部数 | #72 | #72 |
| Player | `TSOD_TALRONDE_HERAGOR_STACKS` | 人口积累阶数 | #76 | #76 |
| Player | `TSOD_TALRONDE_MELITA_*` | 梅丽塔记录（英雄、身体、形态、充能、寿命等，键名由 #79 定） | #79 | #79 |
| Player | `TSOD_TALRONDE_ENYA_*` | 恩雅的分部旅游累进等（键名由 #77 定） | #77 | #77 |
| City（外国城） | `TSOD_TALRONDE_BRANCH` | 开设该城分部的玩家编号；nil 表示没有（每外国城限 1 家） | #72 | #72 #75 #77 |
| City（外国城） | `TSOD_TALRONDE_LEDGER_GW`、`TSOD_TALRONDE_LEDGER_RELIC`、`TSOD_TALRONDE_LEDGER_ARTIFACT` | 该城的巨作、遗物、文物件数（保管费统计表，来自界面同步）；保管金结算只读这几个键 | #72 | #72 |
| City | `TSOD_TALRONDE_FESTIVAL_*` | 神圣祭典同城冷却等（键名由 #78 定） | #78 | #78 |
| Unit | `TSOD_TALRONDE_FORM_STATE`、`_FORM_XP`、`_FORM_PROMOS` | 0 人形 1 龙形；仅 TYPE 模式：人形单位上记龙的经验与晋升（`;PROMOTION_X;`） | #73 | #73 |
| Player | `TSOD_TALRONDE_FORM_MODE`、`_FORM_SELECT`、`_FORM_TURN`、`_DRAGON_COUNT`、`_STIM_COST`、`_DRAGON_PARAMS` | 切换模式（`ABILITY` 或 `TYPE`，给 UI 读）、上次切换产生的新单位编号（UI 据此选中）、上次退维护费与 AI 回合、龙形态单位数（两种模式都对；#74 数龙军兵力读它，不按 `CLASS_TSOD_TALRONDE_DRAGON` 标签数）、下次注入总金币、参数串（切换移动力;增效剂回合;冷却;每龙金币） | #73 | #73 #74 |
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
| `TSOD_TALRONDE_MELITA_SWITCH_ENVOY`、`TSOD_TALRONDE_MELITA_SWITCH_DRAGON`、`TSOD_TALRONDE_MELITA_CAST_SKILL` | 梅丽塔切换形态与放特技 | #79 |

界面只传单位或城市编号与目标坐标，规则在 Gameplay 里重新校验。

### 3.13 联动（#75–#77，写在塔尔隆德自己的 `Compat/` 与 `Texts/`，不改对方 mod）

| 内容 | ID | 所属包 |
|---|---|---|
| 双向态度修正（`MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER`，条件 `REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES`，挂各自领袖特性；取值草案见 dialogue-draft §4.3，D11 待点头） | `TSOD_TALRONDE_<MOD>_<领袖>_TO_<对方>`、`TSOD_TALRONDE_<MOD>_<对方>_TO_<领袖>`（`<MOD>` 为 `CECIL` / `TYPHON` / `SILVER`，`<对方>` 为 `GAWAIN` / `ROSETTA` / `BELSETIA`） | #75 / #76 / #77 |
| 联动的需求与需求组 | `REQ_TSOD_TALRONDE_<MOD>_<领袖>_*`、`REQSET_TSOD_TALRONDE_<MOD>_<领袖>_*` | 同上 |
| 态度说明文本 | `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_<领袖>_TO_<对方>`、`LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_<对方>_TO_<领袖>` | 同上 |
| 联动问候文本（六条已写：安达尔对高文、罗塞塔、贝尔塞提娅；赫拉戈尔对高文；恩雅对高文、罗塞塔） | `LOC_TSOD_TALRONDE_GREETING_<领袖>_<对方>` | 同上 |

联动数据文件只登记有问候依据的六组（见 §5.4 的 Compat 表）；dialogue-draft §4.2 的缺口留空，不登记（Dylan 12-14），该节给出章节索引。

## 4. LOC tag 归属

同一个 (Tag, Language) 只能由一个文件插入一次；下表之外的新 tag 都归写它的那个包，但不得与下表冲突。文件都在 `src/Texts/`，文件名前缀 `TsoDTL_Text_`，下表只写后半。`FE` 表示 gen 还把它加入前端 UpdateText（开局界面要显示）。

| tag | 写在 | 包 |
|---|---|---|
| `LOC_CIVILIZATION_TSOD_TALRONDE_NAME` / `_DESCRIPTION` / `_ADJECTIVE`，`LOC_LEADER_TSOD_TALRONDE_<领袖>_NAME`，`LOC_CITY_NAME_TSOD_TALRONDE_001` | `CivLeader`（FE） | #70 建，#71 接手 |
| `LOC_CITY_NAME_TSOD_TALRONDE_002` 至 `_020`，`LOC_CITIZEN_NAME_TSOD_TALRONDE_001` 至 `_015` | `Cities` | #71 |
| `LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_NAME` / `_DESCRIPTION`，`LOC_TSOD_TALRONDE_EGG_*`（认领、自动分配、孵化与库存提示），`LOC_TSOD_TALRONDE_STASIS_*`（生命静滞各修正说明、静滞车间面板文字） | `CivTrait`（FE） | #71 |
| `LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_NAME` / `_DESCRIPTION`，`_HERAGOR_`、`_ENYA_` 同 | `LeaderTrait`（FE） | 统筹者合并：三个领袖包回报各自的最终名称与说明，统筹者写入 |
| `LOC_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT_*`，`LOC_TSOD_TALRONDE_VAULT_*`、`LOC_TSOD_TALRONDE_BRANCH_*`、`LOC_TSOD_TALRONDE_LEDGER_*`（含账本里别包数据的标签文字） | `MithrilVault`（FE） | #72 |
| `LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME` / `_DESCRIPTION`，`LOC_TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME`，`LOC_TSOD_TALRONDE_ARENA_*` | `ExtremeArena`（FE） | #72 |
| `LOC_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY_*`，`LOC_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON_*`，`LOC_ABILITY_TSOD_TALRONDE_STIMULANT_*`（含 `_FATIGUE`），`LOC_TSOD_TALRONDE_DRAGON_*`、`LOC_TSOD_TALRONDE_STIM_*` | `Dragon`（FE） | #73 |
| `LOC_PROJECT_TSOD_TALRONDE_COMING_OF_AGE_*`，三类怪物单位与 Boss 的 `LOC_UNIT_TSOD_TALRONDE_*`，`LOC_ABILITY_TSOD_TALRONDE_ORDEAL_*`，`LOC_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START_*` 与 `_END_*`，`LOC_TSOD_TALRONDE_RITE_*`、`LOC_TSOD_TALRONDE_AWAKENING_*` | `Rite` | #74 |
| `LOC_AGENDA_TSOD_TALRONDE_ANDAR_*`，`LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_*`，`LOC_TSOD_TALRONDE_ANDAR_*`，议程态度 `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ANDAR_AGENDA_*`，`LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ANDAR`、`LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ANDAR`，全部 `LOC_DIPLO_*_LEADER_TSOD_TALRONDE_ANDAR_*` 外交台词，`LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_ANDAR` | `Andar` | #75 |
| 同上，`HERAGOR` | `Heragor` | #76 |
| 同上，`ENYA` | `Enya` | #77 |
| `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_<该领袖>_TO_*`、`LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_*_TO_<该领袖>`，`LOC_TSOD_TALRONDE_GREETING_<该领袖>_*` | `Compat_Andar` / `Compat_Heragor` / `Compat_Enya`（不是 gen 认的 `Text_Compat`，随 `IG_Text` 加载；都不带 criteria，对方没装时无人引用，无害） | #75 / #76 / #77 |
| `LOC_BELIEF_TSOD_TALRONDE_SACRED_FESTIVAL_*`，`LOC_PROJECT_TSOD_TALRONDE_SACRED_FESTIVAL_*`（含 `_WATER`、`_HOLY_SITE`，各带 `_NAME` / `_SHORT_NAME` / `_DESCRIPTION`），`LOC_TSOD_TALRONDE_FESTIVAL_*` | `Belief` | #78 |
| `LOC_UNIT_TSOD_TALRONDE_HERO_MELITA_*`，`LOC_UNIT_TSOD_TALRONDE_MELITA_DRAGON_*`，`LOC_RESOURCE_TSOD_TALRONDE_MELITA_PATRON_NAME`，`LOC_PROJECT_CREATE_HERO_TSOD_TALRONDE_MELITA_*`，`LOC_GREATWORK_HERO_SYMBOL_TSOD_TALRONDE_MELITA_NAME`、`LOC_GREATWORK_HERO_EPIC_TSOD_TALRONDE_MELITA_NAME`，`LOC_ABILITY_TSOD_TALRONDE_MELITA_*`，`LOC_TSOD_TALRONDE_MELITA_*` | `Heroes`（`TsoDTL_HeroesMode`） | #79 |
| 全部 `LOC_PEDIA_*`（文明、领袖及领袖引语、单位、区域、建筑、人物、地点） | `Pedia` | 后续（§8） |

- `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<领袖>_AGENDA_*` 与 `LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_*` 两个命名空间互不相交（`<领袖>` 只取 `ANDAR` / `HERAGOR` / `ENYA`，`<MOD>` 只取 `CECIL` / `TYPHON` / `SILVER`）。
- 特色单位、区域、建筑的特性行直接用单位、区域自己的 NAME 与 DESCRIPTION tag，没有单独的特性 tag；特色建筑的特性另有一个 `_NAME` tag（见上表）。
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
| `TsoDTL_CivTrait.sql`（生命静滞的修正、欣喜若狂的需求与需求组、备用龙卵资源） | #71 | 同上 |
| `TsoDTL_MithrilVault.sql`（区域、特性、相邻加成、份额与分部的数据） | #72 | 同上 |
| `TsoDTL_ExtremeArena.sql` | #72 | 同上 |
| `TsoDTL_Dragon.sql`（两个单位、标签、增效剂能力） | #73 | 同上 |
| `TsoDTL_Rite.sql`（项目、自建修正类型、怪群与 Boss、两个历史时刻载体及其 `MomentIllustrations` 行） | #74 | 同上 |
| `TsoDTL_Andar.sql`、`TsoDTL_Heragor.sql`、`TsoDTL_Enya.sql`（领袖能力修正、议程、AI 清单） | #75、#76、#77 | 同上 |
| `TsoDTL_Pedia.sql`（百科分组、页面、领袖引语绑定） | 后续 | 同上 |
| `TsoDTL_Belief.sql`（信条、三个项目） | #78 | IG UpdateDatabase `TsoDTL_IG_Belief`（18200） |

### 5.2 联动与英雄彩蛋（`src/Compat/`，后缀必须是 `_Cecil` / `_Typhon` / `_Silver` / `_Heroes`）

文件名 `TsoDTL_Compat_<领袖>_<MOD>.sql`，每个文件只含一位领袖与一个 mod 的联动，独立不依赖别的联动文件，各包独占。

| 文件 | 包 | 动作 |
|---|---|---|
| `TsoDTL_Compat_Andar_Cecil.sql`、`TsoDTL_Compat_Heragor_Cecil.sql`、`TsoDTL_Compat_Enya_Cecil.sql` | #75、#76、#77 | IG UpdateDatabase `TsoDTL_IG_Compat_Cecil`（18700，`TsoDTL_ModCecil`） |
| `TsoDTL_Compat_Andar_Typhon.sql`、`TsoDTL_Compat_Enya_Typhon.sql` | #75、#77 | `TsoDTL_IG_Compat_Typhon`（18700，`TsoDTL_ModTyphon`） |
| `TsoDTL_Compat_Andar_Silver.sql` | #75 | `TsoDTL_IG_Compat_Silver`（18700，`TsoDTL_ModSilver`） |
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
| `Icons/TsoDTL_Icons_Civilization.sql`（国徽与领袖头像图集） | #80；Linux 阶段由统筹者先写借用官方图标的占位行 | IG + FE UpdateIcons（18300） |
| `Icons/TsoDTL_Icons_Content.sql`（区域、建筑、单位、项目、信条图集） | 同上 | 同上 |
| `Icons/TsoDTL_Icons_Notifications.sql` | #74 | 同上 |
| `Icons/TsoDTL_Icons_Heroes.sql` | #79（占位借用记在 #80） | IG UpdateIcons `TsoDTL_IG_Icons_Heroes`（18700，`TsoDTL_HeroesMode`） |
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

脚本之间不跨文件调函数（没有 `ExposedMembers` 接口）：别包的状态一律读 §3.11 的属性，写入只在自己的文件里。

**界面挂载**（不使用任何 `ReplaceUIScript`：白银已替换 `UnitPanel`、`HeroesPopup`、`UnitFlagManager`，同一上下文只有一个替换能加载）：

| UI 文件 | 内容 | 挂载方式 |
|---|---|---|
| `EggActions` | 认领龙卵按钮、自动分配开关 | 城市面板；`ContextPtr:LookUpControl` + `ChangeParent`，范本 `mods/silver-empire/src/UI/TsoDSE_Actions.lua`、套件 `domains/ui/unit-panel-button.md` |
| `BranchActions` | 开设秘银分部按钮 | 单位面板，同上 |
| `DragonActions` | 人龙切换、注入增效剂 | 单位面板，同上 |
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
- `TsoDTL_IG_Core` 里的字母序是 `Andar`、`Cities`、`CivTrait`、`Dragon`、`Enya`、`ExtremeArena`、`Heragor`、`MithrilVault`、`Pedia`、`Rite`。三个领袖文件不插入以别包类型为外键的行（`TypeTags`、`Units` 等）；被别包引用的类型标签只在 §3 登记的归属文件里建，且引用方的文件名字母序不早于建立方（例：`CLASS_TSOD_TALRONDE_DRAGON` 在 `Dragon`，`Rite` 排在它后面）。
- 自建修正类型 `MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT` 在 `Rite` 建立，#78 在 18200 的 `Belief` 里复用；联动与英雄彩蛋在 18700，晚于全部主数据。

| LoadOrder | 动作 | 种类 | criteria | 文件 |
|---|---|---|---|---|
| 18000 | `TsoDTL_IG_Types` | UpdateDatabase | `TsoDTL_Expansion2` | `Civilization`、`Leader_Andar`、`Leader_Enya`、`Leader_Heragor` |
| 18000 | `TsoDTL_FE_Config`（前端） | UpdateDatabase | 无 | `Config` |
| 18100 | `TsoDTL_IG_Core` | UpdateDatabase | `TsoDTL_Expansion2` | `Andar`、`Cities`、`CivTrait`、`Dragon`、`Enya`、`ExtremeArena`、`Heragor`、`MithrilVault`、`Pedia`、`Rite` |
| 18100 | `TsoDTL_IG_Colors`、`TsoDTL_FE_Colors` | UpdateColors | 无 | `Colors` |
| 18200 | `TsoDTL_IG_Belief` | UpdateDatabase | `TsoDTL_Expansion2` | `Belief` |
| 18300 | `TsoDTL_IG_Text` | UpdateText | 无 | 5.3 表里除 `Heroes` 外的全部 |
| 18300 | `TsoDTL_FE_Text`（前端） | UpdateText | 无 | `CivLeader`、`CivTrait`、`Dragon`、`ExtremeArena`、`LeaderTrait`、`MithrilVault` |
| 18300 | `TsoDTL_IG_Icons`、`TsoDTL_FE_Icons` | UpdateIcons | 无 | `Icons_Civilization`、`Icons_Content`、`Icons_Notifications` |
| 18300 | `TsoDTL_IG_Art`、`TsoDTL_FE_Art` | UpdateArt | 无 | `(Mod Art Dependency File)`，第一个 ArtDef 或 XLP 出现后才写 |
| 18400 | `TsoDTL_IG_Scripts` | AddGameplayScripts | `TsoDTL_Expansion2` | 5.4 表里的 8 个 `Scripts/` 文件 |
| 18400 | `TsoDTL_IG_ImportUI` | ImportFiles | `TsoDTL_Expansion2` | 4 对 `UI/` 的 `.xml` 与 `.lua` |
| 18400 | `TsoDTL_IG_UI_EggActions`、`_BranchActions`、`_Ledger`、`_DragonActions` | AddUserInterfaces（Context `InGame`） | `TsoDTL_Expansion2` | 各自的 `.xml` |
| 18700 | `TsoDTL_IG_Compat_Cecil`、`_Typhon`、`_Silver`、`_Heroes` | UpdateDatabase | `TsoDTL_ModCecil`、`_ModTyphon`、`_ModSilver`、`_HeroesMode` | 5.2 表 |
| 18700 | `TsoDTL_IG_CompatScripts_Heroes` | AddGameplayScripts | `TsoDTL_HeroesMode` | `Compat/TsoDTL_Compat_Heroes.lua` |
| 18700 | `TsoDTL_IG_Text_Heroes` | UpdateText | `TsoDTL_HeroesMode` | `Text_Heroes` |
| 18700 | `TsoDTL_IG_Icons_Heroes` | UpdateIcons | `TsoDTL_HeroesMode` | `Icons_Heroes` |

没有文件的动作 gen 不写。LoadOrder 全部在 18000–18700 之内。

### 5.6 跨包的表行归属与工程动作

| 行 / 事项 | 写在 | 谁 |
|---|---|---|
| `Types`、`Traits` 的 `TRAIT_CIVILIZATION_TSOD_TALRONDE`，`CivilizationTraits` 里它那一行 | `Civilization.sql` | #70 |
| `Types`、`Leaders`、`CivilizationLeaders`、`Traits`、`LeaderTraits`（三位领袖） | `Leader_<领袖>.sql` | #70 |
| 挂到文明能力上的 `TraitModifiers` 行 | 挂修正的那个包自己的文件 | #71 / #72 / #74 |
| 挂到领袖能力上的 `TraitModifiers` 行；`Agendas`、`HistoricalAgendas`、议程特性、`AiListTypes` / `AiLists` / `AiFavoredItems` | `Andar.sql` / `Heragor.sql` / `Enya.sql` | #75 / #76 / #77 |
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

**`PlayerItems`**：每位领袖对每个特色项一行，`Domain` 为 `Players:Expansion2_Players`，`Type` 列是内容自己的类型 ID，`Name`、`Description`、`Icon` 取 `LOC_<类型 ID>_NAME`、`LOC_<类型 ID>_DESCRIPTION`、`ICON_<类型 ID>`；各包不改 `Config.sql`，只保证对应 LOC tag 与图标名存在、ID 与下表一致，统筹者在 #72、#73 交付后一次写入。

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
| 三位领袖的议程显示名（D11） | 草案「还款日」「迈向星空」「选择和试错」，见 dialogue-draft §3.4，待点头；ID 按领袖取（§3.6–§3.8），不随显示名变化 |
| 文明能力与领袖能力的显示名（D10） | 已定：文明「生命静滞」、安达尔「信誉的力量」、赫拉戈尔「最终极的忤逆」、恩雅「永恒摇篮」；账本面板「秘银总账」 |
| 文明显示名（D1） | 已定「塔尔隆德」 |
| 《恶龙与骑士》《带炫酷灯环的第三颗辅助心脏》的英文名 | 未定，原著与译本都没有这两个名字；定后补进 §6 |
| 安苏·王国守护者之盾 | #84。英文未定：`Guardian Shield of Anzu` 或译本的 `Shield of the Protector of Anzu Kingdom`。对象类型不用 `GREATWORKOBJECT_RELIC`（master §10.1）。数据库 ID 待探针后登记，必须含 `TALRONDE` |

### 7.3 怪物所属阵营

阵营原则（Dylan 12-14）：自由城、蛮族、专属阵营三种都可以试，用哪种取决于哪种能稳定地对玩家保持敌对；P0 探针 4 先验证自由城，备选是蛮族阵营加专属免疫能力 `ABILITY_TSOD_TALRONDE_ORDEAL`（`CLASS_TSOD_TALRONDE_ORDEAL` 标签），再备选专属阵营。要求不变：免疫使徒「异教徒转化」与反蛮族政策卡（纪律），允许其他文明与城邦攻击 Boss。状态：测试中，结论由 #74 回报后登记。

### 7.4 跨包接口与待核

| 项 | 涉及包 | 说明 |
|---|---|---|
| 分部汇总 | #72 → #75、#77 | #75 的外交能见度与 #77 的单向旅游修正要知道哪些外国文明建有分部、数量多少；#72 在 `TSOD_TALRONDE_BRANCH`（城市属性）之外提供按外国玩家汇总的属性，键名与编码回报后登记 |
| 债务条目编码 | #75 → #72 | 账本窗口显示债务；`TSOD_TALRONDE_DEBTS_<i>` 的字段与顺序由 #75 回报后登记 |
| 极限竞技场辐射 | #72 | `Buildings.RegionalRange` 对宜居度类效果是否生效未验证；不行就用地块属性标记（`TSOD_TALRONDE_ARENA_COVER`）；P0 评估 |
| 英雄弹窗与停放旗帜 | #79 | 官方 `HeroesPopup.lua` 的肖像表是局部表，缺行时发现、创建、阵亡弹窗报 `HeroesPopup.lua:287`（套件 `domains/ui/screens/hero-portrait-table.md`）；停放英雄的旗帜隐藏只有替换 `UnitFlagManager` 一条路（`hide-unit-flag.md`）。本 mod 不替换，白银已替换这两个上下文。#79 在盒子上实测不替换时的表现，并把结论与形态做法（单单位互斥能力，还是两个单位类型加停放）回报统筹者定 |
| 联动问候的显示脚本 | #75 建文件，#76、#77 只加数据 | 文件 `UI/TsoDTL_Greeting.xml` + `.lua`（IG AddUserInterfaces `TsoDTL_IG_UI_Greeting` + ImportFiles），范本白银 `UI/TsoDSE_Greeting`；问候文本 tag 见 §3.13，读 `Compat/` 里各联动数据文件登记的对应表 |
| 顶部菜单入口 | #72 | 评估与风险见 §5.4，P0 验证；状态：测试中，先验证做完再看 |
| 保管费统计表 | #72 | 界面监听全部相关变化并经 `TSOD_TALRONDE_SYNC_LEDGER` 写入 `TSOD_TALRONDE_LEDGER_*`（§3.11）；事件覆盖由 P0 探针 1 核实，状态：测试中 |
| 火箭发射选型 | #76 | 代理项目还是免费宇航中心，预研结论写进 `notes.md`，新增 ID 回报后登记 |
| 守护者之盾 | #84 | 依赖 #72 的秘银分部。文件名仍要符合 §5.2 的 `_Cecil` 后缀，探针前不进 gen。交付方式见 master §10.1，不登记成遗物类型 |

## 8. 之后：美术、模型、可选内容

美术全部属 #80（Windows）；本节只登记名字。最终图由用户生，Claude 写规格、抠图缩放、登记。占位借用官方资产的每一项都记在 #80。

| 类别 | 名称 | 说明 |
|---|---|---|
| XLP 包 | `TsoDTL_Icons`（图标与国徽贴图）、`TsoDTL_Leaders`（领袖界面图、背景、外交后备）、`TsoDTL_Units`（单位贴图）、`TsoDTL_Moments`（历史时刻插图） | 包名带前缀，避免与别的系列 mod 的 `UITextures` 等同名；`src/TSODTalrondeEmpire.Art.xml` 在第一个包出现时由 #80 建 |
| 图集 | `ICON_ATLAS_TSOD_TALRONDE_CIVILIZATION`、`_LEADERS`、`_DISTRICT`、`_BUILDING`、`_UNITS`、`_PROJECTS`、`_BELIEF`、`_HERO` | `_CIVILIZATION`、`_LEADERS` 在 `Icons_Civilization`；`_DISTRICT`、`_BUILDING`、`_UNITS`、`_PROJECTS`、`_BELIEF` 在 `Icons_Content`；`_HERO` 在 `Icons_Heroes`；通知图标借官方通知图集，不另建 |
| 图标名 | `ICON_CIVILIZATION_TSOD_TALRONDE`、`ICON_LEADER_TSOD_TALRONDE_<领袖>`（名字不可改，载入画面按类型拼名）；内容图标 `ICON_<类型 ID>`（含 `_PORTRAIT`、`_FOW`） | `Config.sql` 已引用前两类 |
| 领袖贴图 | `LEADER_TSOD_TALRONDE_<领袖>_NEUTRAL`、`_BACKGROUND`、`_LOADING_FOREGROUND`、`_LOADING_BACKGROUND`、`_DIPLOMACY_BACKGROUND`；外交后备 `FALLBACK_NEUTRAL_LEADER_TSOD_TALRONDE_<领袖>`（可加 `_HAPPY`、`_ANGRY`） | `_NEUTRAL`、`_BACKGROUND` 已被 `Config.sql` 引用 |
| 历史时刻贴图（456×332，复古褐调淡边） | `MOMENT_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT`、`MOMENT_BUILDING_TSOD_TALRONDE_EXTREME_ARENA`、`MOMENT_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON`、`MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START`、`MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_END` | 套件 `domains/art/illustrations/moment-rows.md` |
| 模型 | 纯血巨龙（普通龙形与 Boss 的缩放、变色变体）；秘银宝库挂 `Landmarks.artdef` 与 `Districts.artdef`；极限竞技场挂 `Buildings.artdef` 与 `Landmarks.artdef` | 不做建筑 3D 光罩 |
| 国徽与配色 | 国徽参考 `library/徽记与地图/洛伦五常.png`；配色避开塞西尔、提丰、白银 | Dylan 12-13；出图在 Windows 机上做，把关后才导入 |
| 可选内容 | 梅丽塔彩蛋（§3.10，条件加载）；百科 `Core/TsoDTL_Pedia.sql` 与 `Texts/TsoDTL_Text_Pedia.sql`（后续） | 百科分组与页面 ID 用 `TSOD_TALRONDE_` 前缀 |
