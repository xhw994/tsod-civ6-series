# WP9-DATA-001 执行回执

候选来自 `main@d82ad94c069eb19ae8a31141ccc58bacece1a319`，由 Codex 原生执行代理完成。七个新增 SQL 文件均在共享工作树，整合登记待办。本单未启动游戏、修改工程、更新 Git index 或部署。

## 交付文件

| 路径 | SHA-256 | 内容 |
|---|---|---|
| `src/Core/TsoDSE_Config_Amorn.sql` | `DAFF7076EC6D7C95AC2B67776FFEC2C32CC7F287F28C836F96012A8E5E0176C6` | 高级设置的布尔开关。ParameterId 为 `TsodSilverAmornReligion`，配置 `Game/TSOD_SILVER_AMORN_RELIGION`，GS 默认开启，排序 2051。 |
| `src/Core/TsoDSE_Religion_Amorn.sql` | `0540AE8CB54FE00264C5B073882F1CC4CE5BD3C111C89ACEA093AF33244E39FC` | `RELIGION_TSOD_SILVER_AMORN`，公共可创立宗教，短标识 `Am`，创立时刻借 `PM_FoundedReligion_Custom8`。无文明偏好绑定或专属信条。 |
| `src/Core/TsoDSE_Religion_Amorn_Colors.sql` | `E55CC69B3B6811135800E3930BC07DF5A53D24FBF7AA071793953E3602264535` | `COLOR_RELIGION_TSOD_SILVER_AMORN`，暂选浅绿色 RGBA 108,192,138,255。 |
| `src/Icons/TsoDSE_Icons_Amorn.sql` | `DB08CE3D3C599EB3A3A604120339BF97815B417ECD451EB2F5FB6F0D15EC3DB3` | `ICON_RELIGION_TSOD_SILVER_AMORN` 借官方 `ICON_RELIGION_CUSTOM_8`，保留不同宗教 ID 与颜色。 |
| `src/Texts/TsoDSE_Text_Amorn.sql` | `0FA469558873F35567C5FD96C6119107B384F4FD45E2F8EB4EDB1FE44F995CE7` | 5 个中英 LOC，含开关名称与说明、宗教名和两段百科。百科据原著卷一第119章和卷五第1045章原创改写。英文暂用 Nature God Faith、Amorn。 |
| `src/Core/TsoDSE_Agenda_AI.sql` | `FBB1DA12828DCFEBF834FC336256C83040AE995CE49108FE734B1B4789BB800D` | `AGENDA_TSOD_SILVER_COVENANT_KEEPER` 和 `TRAIT_AGENDA_TSOD_SILVER_COVENANT_KEEPER`。官方同条件的友谊 +12 / 谴责友邦 −12，照原版衰减和对话节流，与达尔文主义互斥。复刻宣友、背刺紧急情况两个列表。贝尔塞提娅特质绑定策略、区域、建筑、项目、选址五张原生 AI 列表。 |
| `src/Texts/TsoDSE_Text_Agenda.sql` | `69888898E2D020ED53FFF23F6E2C46369611B5FAE879145B4A07C7ED1AB5156B` | 6 个中英 LOC，含议程名、说明、两条态度详情和各自的外交发言。英文名暂用 Keeper of the Covenant。 |

## 整合登记

1. `Core/TsoDSE_Config_Amorn.sql` 仅注册到 FE UpdateDatabase，可并入既有 `TsoDSE_FE_Config`。它以 `Key1=Ruleset`、`Key2=RULESET_EXPANSION_2` 将高级设置限定在风云变幻。FE UpdateText 同时载入 `Texts/TsoDSE_Text_Amorn.sql`，FE 文字动作不设宗教开关 criteria。
2. `Core/TsoDSE_Agenda_AI.sql` 进入 GS 常规 IG UpdateDatabase，排序置于 WP1 领袖和特质及 WP3/WP6/WP8/WP15 内容定义之后。`Texts/TsoDSE_Text_Agenda.sql` 与 `Texts/TsoDSE_Text_Amorn.sql` 放常规 IG UpdateText。
3. 单列 `TsoDSE_AmornReligion`，默认全条件匹配，含 `<RuleSetInUse>RULESET_EXPANSION_2</RuleSetInUse>` 与 `<ConfigurationValueMatches><Group>Game</Group><ConfigurationId>TSOD_SILVER_AMORN_RELIGION</ConfigurationId><Value>1</Value></ConfigurationValueMatches>`。共享该 criteria 的三个 IG 动作分别为 UpdateDatabase（`Core/TsoDSE_Religion_Amorn.sql`，建议 LoadOrder 16200）、UpdateColors（`Core/TsoDSE_Religion_Amorn_Colors.sql`）、UpdateIcons（`Icons/TsoDSE_Icons_Amorn.sql`）。三个文件须从通用扫描产生的同类动作排除，避免重复入库。颜色与开关配置须排除 Gameplay UpdateDatabase，宗教 alias 须排除 FE Icons。七个文件均登记为工程 Content。
4. IDS 补登议程修正 `TSOD_SILVER_AGENDA_COVENANT_FRIEND`、`TSOD_SILVER_AGENDA_COVENANT_DENOUNCED_FRIEND`，议程列表 `TSOD_SILVER_COVENANT_DIPLOMACY`、`TSOD_SILVER_COVENANT_DISCUSSIONS`，领袖列表 `TSOD_SILVER_BELSETIA_{VICTORIES,DISTRICTS,BUILDINGS,PROJECTS,SETTLEMENT}`，以及开关、宗教色和图标。成品 A13/A18 可替换同名 alias 和时刻纹理。官方 3D 宗教透镜在 Overlay.artdef 按宗教 ID 注册，当前 UI alias 不等于新增地图透镜模型，待 WP10 另验。

## 自测

- `python -B docs/dispatch/WP9-DATA-001/evidence/check_wp9.py` 通过。只读打开 10-29 XP2 的 DebugGameplay、DebugConfiguration、DebugLocalization 三份缓存，复制到内存。重放现有部署 9 个 Gameplay SQL 再加 WP9，0 新增外键违例。核对议程两个修正的类型、条件、数值参数及两张列表与原版逐项一致，确认 5 张领袖列表的所有项目均有官方或本 mod 定义。前端配置行查到 bool、默认 1、Game、GS 和 AdvancedOptions。11 个新 LOC 均有中英文，共 22 行。
- 同脚本用原版 ColorManager.sql、IconManager.sql 和官方 Custom8 图集建立内存库。模拟风云变幻开关开启、关闭、标准规则集即使开启三组。宗教、创立时刻、颜色和别名分别为 1、0、0。三组均无宗教偏好记录。这里模拟动作选择，整合后以候选 manifest 与实际游戏设置复核。
- `python -B scripts/check/modifier_lint.py "<仓库>/src/Core/TsoDSE_Agenda_AI.sql" --ruleset xp2` 为 0 错误、2 提示，两条均是原版 `PLAYER_DECLARED_FRIEND`、`PLAYER_FRIEND_DENOUNCED` 未在本 mod 内重定义，XP2 缓存已核实。 `python -B scripts/check/loc_audit.py "<仓库>/src"` 通过。上述两个 skill 脚本从 civ6-modding 技能目录执行。
- 整合后用 `python -B scripts/check/db_load_test.py "<候选目录>" --cache "C:/Users/xegna/AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Cache/DebugGameplay.sqlite" --prefix TSOD_SILVER --prefix TsoDSE --prefix TSOD_BELSETIA` 回放开启组。同命令附 `--skip TsoDSE_AmornReligion` 回放关闭组，按最终 manifest 的实际 criteria ID 调整。该工具仅跑 IG UpdateDatabase，配置、颜色、图标仍用本单脚本分库验证。

## 依据与独立验收

- 开关依据为提丰本地 Git `5507b62` 的 `Core/TsoDTE_Config_Religion.sql`、`TSODTyphonEmpire.civ6proj` 和三类宗教动作。提丰 `7494cdb` 后改为随 mod 常开，白银定稿 §7 保留独立开关。官方 `DLC/Ethiopia/Data/Ethiopia_ConfigData.xml:21` 与 `DLC/Babylon/Babylon.modinfo:69` 对应 `domains/compatibility/player-option-gate.md` 的 verified-official 模式。
- 宗教 UI 依据原版 `Base/Assets/UI/ReligionScreen.lua:643–667,931`，选取 Religions 中可创立的行，并按 `ICON_` 与 ReligionType 查图。原版 `Base/Assets/UI/Icons/Icons_Religions.xml:79,129` 和 `DLC/Expansion2/Data/Expansion1_Moments.xml:397` 证明临时图与时刻资产存在。证据目录的官方 DDS 接触表供比对。
- 议程对照原版 `Base/Assets/Gameplay/Data/Agendas.xml:307,325,372–373,450–459,1020–1079,2297–2298`、`Leaders.xml:283,310`、`DiplomaticActions.xml:292,297,302`、`DLC/Expansion2/Data/Expansion2_AI.xml:258,377,514`。需要实机确认公开议程名称、友谊加成与谴责友邦惩罚、两条态度详情以及发言文本。
- 选址依据官方 `DLC/KublaiKhan_Vietnam/Data/KublaiKhan_Vietnam_Leaders.xml:51,56–57`。建筑/区域/胜利策略依据原版 `Leaders.xml:265,491,627–630`、XP2 `Expansion2_Leaders_Major.xml:138,179` 与 `Expansion2_AI.xml:140,166`。项目使用原版 `Victories.xml:217,306–310` 和 `Expansion2_Victories.xml:17,21–24` 的 Projects 系统；原版用策略绑定该列表，白银复用一般领袖特质绑定，组合行为尚无实机证据。保留 `domains/ai/system-item-shapes.md`、`domains/ai/leader-trait-binding.md` 的 verified-official 原等级。用 AI 白银分别满足两个项目的开放条件，在 Autoplay 或可检查的 AI_Planning 日志中复验候选进入生产评估和完成。若特质绑定不被 Projects 消费，先用测试候选对比官方策略绑定形态，保留实际生产资格限制。
- 宗教最小场景为 GS 新局分别开、关两次。开时由非白银取得大预言家，在宗教选择器、创建时刻、百科和城市旗检查名称、绿色与图标。关时检查宗教缺席，普通宗教与白银议程仍正常。再开提丰共存局核对自然之神信仰和战神教两条独立选项，并检查官方 Custom8 若同时被选取时各自名称与颜色。3D 透镜的符号显示留给艺术接入验收。

本单无进一步实施阻塞。成品宗教图和 3D 透镜、AI 实际生产及外交触发留待后续验收。
