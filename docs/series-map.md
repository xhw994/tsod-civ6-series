# 系列地图：各 mod 的身份、前缀与联动

仓库在本机的位置见 `local-resources.md`；本文件只记不随机器变的东西。
**GUID 是 mod 身份，永远不改**（发新版只加 `ModVersion`）。数值有疑问时以各仓库的 `.civ6proj` / `.modinfo` 为准，改了要回来更新本表。

## 1. 各 mod 一览（2026-10-27）

| | 塞西尔帝国 | 提丰帝国 | 梦境之城 | 白银帝国 | 塔尔隆德 |
|---|---|---|---|---|---|
| 英文名 | SoD: Cecil Empire | SoD: Typhon Empire | SoD: Dream City | SoD: Silver Empire | SoD: Talronde |
| 状态 | 已发布（工坊 3251898146），版本 2 于 10-28 上传 | 已发布（工坊 3829307748，10-28） | 已发布（工坊 3795364293） | 已上传（工坊 3853790478，12-10），仅限好友可见 | Phase 0 骨架（12-12），未发布 |
| 仓库目录 | `mods/cecil-empire` | `mods/typhon-empire` | `mods/dream-city` | `mods/silver-empire` | `mods/talronde-empire` |
| 工程形式 | ModBuddy `.civ6proj`（`src/`） | ModBuddy `.civ6proj`（`src/`） | 手写 `.modinfo`，直发 | ModBuddy `.civ6proj`（`src/`，由 `tools/gen_civ6proj.py` 生成） | ModBuddy `.civ6proj`（`src/`，由 `tools/gen_civ6proj.py` 生成） |
| Mod GUID | `4883e185-c2d7-4031-aae3-b67e4e885a24` | `1e55d0b1-f5d9-48d4-a9b4-32e488b7bf21` | `3b138c5a-bb00-42ce-9ae2-2186fbd5595b` | `ee886c1e-b449-4f75-8fd6-c130914b33d6` | `b2076a79-a97c-4a10-9bf3-f3249ae961fd` |
| ProjectGuid | `5708e05e-1c10-490d-9b60-6fcefaec9649` | `b3d032d7-d210-46cf-b0c7-fee28a046eeb` | — | `a4269b48-43b7-4815-af9e-06d961171d13` | `72b4b6a5-7d1c-4878-8c39-e160138d7b1d` |
| 文件前缀 | `TsoDCE_` | `TsoDTE_` | `DreamCity_` | `TsoDSE_` | `TsoDTL_` |
| 修正 / 需求前缀 | `TSOD_CE_`（10-28 起全部自建 ID 都带，见 §3） | `TSOD_TYPHON_`、`REQ_TSOD_TYPHON_`、`REQSET_TSOD_TYPHON_` | `MINOR_CIV_TSOD_DREAM_CITY_`、`MODTYPE_TSOD_` | `TSOD_SILVER_`、`REQ_TSOD_SILVER_`、`REQSET_TSOD_SILVER_` | `TSOD_TALRONDE_`、`REQ_TSOD_TALRONDE_`、`REQSET_TSOD_TALRONDE_` |
| 内容 ID | `<类型>_TSOD_<名>` | `<类型>_TSOD_<名>` | `<类型>_TSOD_DREAM_CITY` | `<类型>_TSOD_SILVER_<名>` | `<类型>_TSOD_TALRONDE_<名>`；所有自建 ID 都含 `TALRONDE`（见 §3） |
| 文明 / 领袖 | `CIVILIZATION_TSOD_CECIL_EMPIRE` / `LEADER_TSOD_GAWAIN_CECIL` | `CIVILIZATION_TSOD_TYPHON_EMPIRE` / `LEADER_TSOD_ROSETTA_AUGUSTUS` | `CIVILIZATION_TSOD_DREAM_CITY` / `LEADER_MINOR_CIV_TSOD_DREAM_CITY` | `CIVILIZATION_TSOD_SILVER_EMPIRE` / `LEADER_TSOD_BELSETIA_MORNINGSTAR` | `CIVILIZATION_TSOD_TALRONDE` / `LEADER_TSOD_TALRONDE_ANDAR`、`_HERAGOR`、`_ENYA` |
| 领袖特性（联动要引用） | `TRAIT_LEADER_TSOD_GAWAIN_CECIL` | `TRAIT_LEADER_TSOD_ROSETTA_AUGUSTUS` | — | `TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR` | `TRAIT_LEADER_TSOD_TALRONDE_ANDAR`、`_HERAGOR`、`_ENYA`；文明特性 `TRAIT_CIVILIZATION_TSOD_TALRONDE` |
| XLP 包 | `TsoDCE_UITextures`、`_UILeaders`、`_UIPrideMoments`、`_LeaderFallbacks`、`_UILensAsset` | `TsoDTE_UITextures`、`_LeaderFallbacks`、`_UILensAsset`、`_UILensReligion`、`_StrategicViewReligion` | 无（散装 DDS + `ImportFiles`） | 包名带 `TsoDSE` | 包名带 `TsoDTL_` |
| 图集 | 一图标一图集：`ATLAS_ICON_<图标名>`（如 `ATLAS_ICON_LEADER_TSOD_GAWAIN_CECIL`） | `ICON_ATLAS_TSOD_TYPHON_<类>`（+`_FOW`） | `ATLAS_CIVILIZATION_TSOD_DREAM_CITY` | `ICON_ATLAS_TSOD_SILVER_<类>`（拟） | `ICON_ATLAS_TSOD_TALRONDE_<类>` |
| criteria | `TsoDCE_Expansion2` | `TsoDTE_Expansion2`、`TsoDTE_ModCecil`（战神教分支另加 `TsoDTE_WarGodReligion`，未合并） | `Expansion2`（`GameCoreInUse`）、`CivitasCityStates` | — | `TsoDTL_Expansion2`、`TsoDTL_HeroesMode` |
| Mod 名 LOC | `LOC_TSOD_CECIL_EMPIRE_MOD_TITLE` / `_TEASER` / `_DESCRIPTION` | `LOC_TSOD_TYPHON_EMPIRE_MOD_*` | `LOC_TSOD_DREAM_CITY_MOD_*` | `LOC_TSOD_SILVER_EMPIRE_MOD_*`（拟） | `LOC_TSOD_TALRONDE_MOD_TITLE` / `_TEASER` / `_DESCRIPTION` |
| 依赖 | 风云变幻、迭起兴衰、越南与忽必烈包、埃塞俄比亚包 | 风云变幻、迭起兴衰、埃塞俄比亚包 | 风云变幻 | 未定 | 风云变幻、迭起兴衰 |
| 作者署名 | `Brus Gwyn Fuchkyo` | 同左 | 同左 | 同左 | 同左 |

Mod 名的英文统一写 `[Sword of Dawnbreaker (SoD)] <Name> Civilization`，中文 `《黎明之剑》<名>文明`（写在 `.civ6proj` 的 `LocalizedTextData`，不进 `Texts/`）。
工坊标题另起：`SoD: <Name>` / `黎明之剑：<名>`。

## 2. 新 mod 怎么取前缀

1. 选一个两三个字母的缩写 `XX`，文件前缀 `TsoDXX_`（Cecil Empire → CE，Typhon Empire → TE，Silver Empire → SE，Talronde → TL）。先在上表和各仓库里 grep，确认没人用过。
2. 修正、需求、需求组、AI 清单、百科分组、相邻加成 ID、玩家属性键：一律 `TSOD_<国名>_`，需求前面再加 `REQ_` / `REQSET_`。
3. 内容 ID 照官方 `<类型>_TSOD_<名>`。名字可能与别的系列 mod 撞时（地名、通用词），把国名也放进去：白银帝国定的就是 `<类型>_TSOD_SILVER_<名>`，城名 `LOC_CITY_NAME_TSOD_SILVER_<KEY>`。
4. XLP 包名、图集名带 `TsoDXX` / `TSOD_<国名>`：ArtDef 按包名找贴图，与另一个系列 mod 的 `UITextures` 同名就会撞。
5. 新生成 Mod GUID 与 ProjectGuid，`.civ6proj` 的 `Guid` 与 `*.Art.xml` 的 `<id>` 用同一个。**绝不复制别的系列 mod 的 GUID。**
6. 把新 mod 加进 §1 这张表和 `local-resources.md`。

## 3. 前缀的坑（都是实际踩过的）

- **自建 ID 必须全部带前缀，包括需求与需求组。** 塞西尔原有 40 个自建 ID 不带 `TSOD`（如 `UNIVERSITY_BONUS_AMENITY`），`db_load_test.py --prefix TSOD` 清不掉缓存库里的旧行，报一串假的唯一约束错误。10-28 统一改成 `TSOD_CE_` 前缀（提交 `a05788d`），代价是旧存档丢掉这些修正；新 mod 一开始就带前缀。
- **`--prefix TSOD` 会连别的系列 mod 的行一起清掉**（所有系列 mod 都含 `TSOD`，脚本按子串匹配）。依赖另一个系列 mod 的联动动作因此会报出假外键违例：用 `--skip <联动 action id>` 跳过（提丰 test-log 10-25）。
- 两个 mod 都有 `LOC_CITY_NAME_TSOD_<名>` 时，同名地理词（「北港」「白石城」）会撞同一个 tag：新 mod 的城名 tag 带国名。
- **塔尔隆德的自建 ID 全部含 `TALRONDE`**（类型、特性、修正、需求、需求组、颜色、城名、LOC tag；每条数据库行至少有一列含它），所以 `db_load_test.py --prefix TALRONDE` 只清自己的行，不会像 `--prefix TSOD` 那样连别的系列 mod 的行一起清掉，依赖另一个系列 mod 的联动动作也不会因此报假外键违例。`tests/skeleton_tests.lua` 检查 SQL 里每个含 `TSOD` 的标识符都含 `TALRONDE`。

## 4. 联动：怎么互相发现

现有联动（2026-12-24）：

| 联动 | 写在 | 机制 | criteria / LoadOrder |
|---|---|---|---|
| 罗塞塔 ↔ 高文：互为「宿敌亦是同类」，外交态度各 +6 | 提丰 `Core/TsoDTE_Compat_Cecil.sql` + `Texts/TsoDTE_Text_Compat.sql` | 两条 `MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER`，条件 `REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES`（`LeaderType` = 对方领袖），挂在**双方各自的领袖特性**上；不写 `StatementKey`（不是议程，AI 不会因此夸或警告） | 数据：`TsoDTE_ModCecil` = `ModInUse <塞西尔 GUID>` **且** `RuleSetInUse RULESET_EXPANSION_2`，LoadOrder 200；文本：独立 action、**无 criteria**、LoadOrder 200、只进 InGame |
| 贝尔塞提娅 ↔ 高文：态度各 +6；高文玩家与她会面或问候时她说“高文叔叔，我们可以不用这样绷着，对吧？”，两人间的突袭战争她说“高文叔叔，茶凉了。”，其他宣战另有一句 | 白银 `Compat/TsoDSE_Compat_Cecil.sql` + `Texts/TsoDSE_Text_Compat.sql` + `UI/TsoDSE_Greeting.lua` | 态度照上一行的配对；专属问候由 UI 脚本写进外交界面台词控件（套件 `domains/text/diplomacy/pair-greeting.md`） | 数据：`TsoDSE_ModCecil`，LoadOrder 17100；文本与脚本不带联动条件 |
| 塔尔隆德三位领袖 ↔ 高文、罗塞塔、贝尔塞提娅，共六组：态度 +3 / +6 / +8，初见各有专属开场白 | 塔尔隆德 `Compat/TsoDTL_Compat_Leaders.sql` + `Texts/TsoDTL_Text_Compat_*.sql` + `UI/TsoDTL_Greeting.lua` | 态度照第一行的配对，六组由一张配对表展开 | 数据：只要求风云变幻，LoadOrder 18700；对方领袖不在 `Leaders` 表里就不写那一组。文本与脚本不带联动条件 |
| 梦境之城 ↔ CIVITAS City-States（第三方） | 梦境之城 `Data/DreamCity_Compat_CIVITAS.sql` | 往对方的 `CSE_ClassTypes` 插一行 | `ModInUse 7d0b57ba-…`，LoadOrder > 20（对方文档要求） |

已删除、不要再提：提丰当梦境之城宗主时法师塔城市 +1 宜居度（用户 2026-10-21 删）。

### 加一条新联动

1. **只改后来的那个 mod**，不动对方仓库；双向的效果也都写在这一个 mod 里（对方的领袖特性可以直接引用，前提是对方已加载）。
2. 数据 action 单独一个，criteria = `ModInUse <对方 GUID>`；被引用的内容只在某规则集下存在时，同一个 `<Criteria>` 里再加 `RuleSetInUse`（同一个 Criteria 内是 AND）。LoadOrder 高于双方的主数据动作（现用 200）。只往自己的表写、又晚于对方加载时，可以不设 criteria，改为在 SQL 里查对方的行在不在（塔尔隆德的做法），多个对象共用一张配对表。
3. 文本另起一个 UpdateText action，不挂 criteria：对方没装时这些 tag 没人引用，无害；挂了 criteria 反而容易在对方装了、规则集不同时漏文本。
4. 需求 / 修正 ID 用本 mod 前缀加对方名（`TSOD_TYPHON_CECIL_*`），登记进本 mod `docs/ids.md` §1 与 §4。
5. 测：只装本 mod 时联动文件不加载（`Modding.log`）；同开时态度条目出现。**必须新开局**——特性修正只在开局挂上，读旧存档看不到。
6. 写进双方 README 的「MOD 兼容性」一节（对方 README 下次发版时补）。

通用写法（ModInUse、criteria 组合、第三方 mod 兼容）在 `civ6-modding/domains/compatibility/index.md`。

## 5. 索林巨树与三大教派（2026-11-30 并入）

| | 索林巨树 | 三大教派 |
|---|---|---|
| 目录 | `mods/sorin-giant-tree` | `mods/cult-societies` |
| 状态 | 已发布奇观。施工模型不改已发布的完工树 | 设计稿 v0.3，未实现 |
| 形式 | 手写 `.modinfo`。构建用 `build_mod.py --deploy`，否则会选中 `ArtSource/` 里的美术工程 | 只有 `docs/`，还没有 `.modinfo` |
| Mod GUID | `286fcfa0-3cbe-4b1b-a917-66e252b6e986` | 未建。新建时不要复制上表任何一个 GUID |
| 联动 | 白银 `TsoDSE_ModSorin` 用这个 GUID | 前缀未定 |
