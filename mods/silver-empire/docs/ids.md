# 白银帝国 · ID与文件契约（初版）

本表登记设计预留与已实现的 ID，进度见 [待办](windows-todo.md) 与 [实测记录](test-log.md)。统筹者指定当批唯一登记者，各工作包按本表使用 ID。新增 ID 随实现回执交登记者复核。`TSOD_SILVER_`/`TsoDSE_` 用于区分塞西尔、提丰、梦境之城。

## 1. 内容ID

| 内容 | 预留ID | 包 |
|---|---|---|
| 文明 | `CIVILIZATION_TSOD_SILVER_EMPIRE` | WP1 |
| 领袖 | `LEADER_TSOD_BELSETIA_MORNINGSTAR` | WP1 |
| 文明能力 | `TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE` | WP1建壳/WP2填充 |
| 领袖能力 | `TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR` | WP1建壳/WP5填充 |
| 特色区域 | `DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE` | WP3 |
| 区域特质 | `TRAIT_CIVILIZATION_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE` | WP3 |
| 特色改良 | `IMPROVEMENT_TSOD_SILVER_WATCHTOWER` | WP4 |
| 改良特质 | `TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_WATCHTOWER` | WP4 |
| 古代制造站（#50，取代伐木场） | `IMPROVEMENT_TSOD_SILVER_LUMBER_MILL` / `TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_LUMBER`，相邻加成 `TsoDSE_SilverLumberMill_HalfProduction`，加成行 Id 17050 起 | #50 |
| 群星圣殿 | `UNIT_TSOD_SILVER_STAR_TEMPLE` | WP6 |
| 单位特质/类标签 | `TRAIT_CIVILIZATION_UNIT_TSOD_SILVER_STAR_TEMPLE` / `CLASS_TSOD_SILVER_STAR_TEMPLE` | WP6 |
| 圣殿取得项目（改造深层动力舱） | `PROJECT_TSOD_SILVER_REFIT_TEMPLE`（10-28 由 `_AWAKEN_TEMPLE` 改名） | WP6 |
| 静谧花园项目 | `PROJECT_TSOD_SILVER_SETTLE_GARDEN` | WP8 |
| 花园显示建筑 | `BUILDING_TSOD_SILVER_SERENE_GARDEN` | WP8 |
| 可选自然宗教 | `RELIGION_TSOD_SILVER_AMORN` | WP9 |
| 公开议程 | `AGENDA_TSOD_SILVER_COVENANT_KEEPER` | WP9 |
| 两档成长能力 | `ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS` / `ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS` | WP6 |
| 古精灵战吼能力 | `ABILITY_TSOD_SILVER_ELDER_WARCRY` | WP7 |
| 世界奇观：誓约石环 | `BUILDING_TSOD_SILVER_OATH_RING` | WP15 |
| 誓约石环修正 | `TSOD_SILVER_OATH_RING_DIPLOVP` / `TSOD_SILVER_OATH_RING_ALLIANCE_POINTS` | WP15 |
| 誓约石环文本 | `LOC_BUILDING_TSOD_SILVER_OATH_RING_NAME` / `_DESCRIPTION`、`LOC_PEDIA_WONDERS_PAGE_BUILDING_TSOD_SILVER_OATH_RING_CHAPTER_HISTORY_PARA_1` | WP15 |
| 建塔与坠毁命令事件 | `TSOD_SILVER_BUILD_WATCHTOWER` / `TSOD_SILVER_CRASH_TEMPLE` | WP7 |
| 旅游/产出内部载体 | 地块属性 `TSOD_SILVER_LEDGER_<FAMILY>_<BIT>`，城市属性 `…_GROVE_PLOT`，玩家属性 `…_MARKS` | 修正器 `TSOD_SILVER_LEDGER_<FAMILY>_<BIT>_{TOURISM,CULTURE,SUPPORT}`，类型 `MODIFIER_TSOD_SILVER_ALL_{DISTRICTS_TOURISM,DISTRICTS_YIELD,CITIES_FAVOR}` |

不新增园林/避难所的玩家可见替代物；先复用原建筑。圣地若需数据壳，仅作为“每森林总计1信仰”的实现备选，不增加新的玩法槽位。真奇观花园的备选ID仅在选择该路线后登记，不与项目双领奖。

## 2. 命名约定

- 文件：`TsoDSE_<模块>.sql/.lua`；修正：`TSOD_SILVER_<模块>_<含义>`。
- 需求/需求组：`REQ_TSOD_SILVER_...` / `REQSET_TSOD_SILVER_...`。
- LOC：`LOC_<内容ID>_NAME`、`_DESCRIPTION`、`_SHORT_NAME`；中英文本分包登记。英文人名暂用Belsetia Morningstar作为工程拼写，不声称已按官方译本校订。
- 城名：`LOC_CITY_NAME_TSOD_SILVER_<ASCII_KEY>`，不沿用提丰通用城市LOC前缀，以免同名地理词相撞。
- 图标：`ICON_<内容ID>`；FOW/Portrait按官方同类命名；图集/XLP包名带`TsoDSE`。
- mod GUID `ee886c1e-b449-4f75-8fd6-c130914b33d6`，ProjectGuid `a4269b48-43b7-4815-af9e-06d961171d13`（2026-11-03建工程时生成，固定）。Art.xml的`<id>`同mod GUID。依赖：风云变幻、迭起兴衰、越南与忽必烈包。
- 工程文件`src/TSODSilverEmpire.civ6proj`由`tools/gen_civ6proj.py`按文件夹与文件名约定生成（Core/Texts/Icons/Scripts/UI/Compat），新增文件后统筹者重跑脚本；各包只需把文件放进对应文件夹并按`TsoDSE_`命名。Compat文件名以`_Cecil`/`_Typhon`/`_DreamCity`/`_Sorin`结尾。

## 3. 持久状态契约

| 拥有者 | 属性前缀/键 | 含义 |
|---|---|---|
| Player | `TSOD_SILVER_STATE_VERSION` | 存档状态结构版本 |
| Player | `TSOD_SILVER_HERITAGE_PACKAGE` / `_GRANTED` | 抽中整包与发放收据；不重抽 |
| Player | `TSOD_SILVER_TEMPLE_STATE` | LOCKED/AVAILABLE/ALIVE/TERMINATED/GARDEN_SETTLED，由状态机单向转移 |
| Player | `TSOD_SILVER_TEMPLE_UNIT_ID` / `_GENERATION` | 圣殿实例身份；不能只靠地图当前位置 |
| Player | `TSOD_SILVER_GARDEN_CLAIMED` / `_CITY_ID` | 唯一领奖及安置城市 |
| Player | `TSOD_SILVER_FAVOR_LAST_TURN` | 如走余额结算路线，挡重复发放 |
| Player | `TSOD_SILVER_WATCHTOWER_REGISTRY` | 塔index/原建造者/代次/完好状态，或拆成等价索引结构 |
| Unit | `TSOD_SILVER_TOWER_CHARGES` | 侦察系专属建塔剩余次数；不修改全体侦察兵数据库充能 |
| Unit | `TSOD_SILVER_CRASH_IN_PROGRESS` | 本次坠毁事务锁 |
| Player | `TSOD_SILVER_WARCRY_UNTIL` | 古精灵战吼到期回合；读档据此重建，不重复挂能力 |
| Plot | `TSOD_SILVER_TOWER_FOUNDER` / `_GENERATION` | 物理塔来源，和当前领主分开 |
| City | `TSOD_SILVER_LEDGER_*` | 当前应有旅游/文化/支持数值、载体状态和最后核对值 |

全体可影响规则的状态在Gameplay写入；UI仅读取/发送官方同步指令。升级、移除、迁都、读档等重建缓存不得重发一次性收益。

## 7. WP1回报的跨包ID（2026-11-03）

| 类别 | ID | 备注 |
|---|---|---|
| 文本 | `LOC_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME/_DESCRIPTION/_ADJECTIVE`、`LOC_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME` | Text_CivLeader |
| 城名 | `LOC_CITY_NAME_TSOD_SILVER_001`–`020` | 顺序即建城顺序，首都为001精灵王城；备用池见names.md |
| 市民名 | `LOC_CITIZEN_NAME_TSOD_SILVER_{VALENDIAN,SOLDELIN,LOMAR,GIDEON,QUILDOAN,CRONAN,BANNER,ORAN,AZMOR,KARL,BERNA,SONIA,ILENE,VELANIA,SELIA,SHANA,KILIYE,SHEVA,KOSTINA,VI,LERNA,FILNA}` | 22个；性别依原文，原文未明处按用户的意思登记 |
| 颜色 | `COLOR_PLAYER_TSOD_SILVER_EMPIRE_{PRIMARY,SECONDARY,ALT1_PRIMARY,ALT1_SECONDARY,ALT2_PRIMARY,ALT2_SECONDARY}` | 主色#1F5A44，备色#D8E6DD，待用户确认 |
| 图标名 | `ICON_CIVILIZATION_TSOD_SILVER_EMPIRE`、`ICON_LEADER_TSOD_BELSETIA_MORNINGSTAR`、`ICON_UNIT_/DISTRICT_/IMPROVEMENT_TSOD_SILVER_*` | 全部在私有图集，登记在 `Icons/TsoDSE_Icons_Civilization.sql` 与 `TsoDSE_Icons_Content.sql` |
| 领袖贴图名 | `LEADER_TSOD_BELSETIA_MORNINGSTAR_{NEUTRAL,BACKGROUND,LOADING_FOREGROUND,LOADING_BACKGROUND,DIPLOMACY_BACKGROUND}` | `BACKGROUND`（开局设置界面）与 `LOADING_BACKGROUND`（载入画面）内容相同，源图 `图标源图/载入画面背景.png`；`DIPLOMACY_BACKGROUND` 是圆桌议会大厅 |
| 前端特色项 | PlayerItems：圣殿10、先祖林地20、监视塔30 | 对应文本由WP3/4/6补；`FE_TEXTS`白名单已含 |
| 待补文本 | `LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME/_DESCRIPTION`、`LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME/_DESCRIPTION` | WP2/WP5；前端选人屏要用 |
| 领袖引语 | `LeaderQuotes`、`LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_QUOTE` | WP9 的双语百科引语通过独立 Core 文件绑定 |

## 8. WP2–WP8回报的跨包ID（2026-11-05）

Gameplay脚本之间只经`ExposedMembers`取对方模块，调用时才取，加载时不取。

| 模块 | `ExposedMembers.…`成员 | 谁调用 |
|---|---|---|
| `TsoDSE_Accounting`（WP5） | `Refresh`、`MarkDirty(playerID)`、`SetTowerProvider`、`ReadCity`、`DebugOverride` | 监视塔变化时调`MarkDirty`；`DebugOverride`供FireTuner |
| `TsoDSE_Watchtower`（WP4） | `GetTowers(playerID)`→`{plotIndex, founderID, generation, intact}`、`GetCharges`、`Refresh`、`TryBuild`、`AutoBuild` | 账本读塔；`AutoBuild`归WP9 |
| `TsoDSE_Commands`（WP7/WP9） | `Crash(playerID, unitID)`、`IsCrashing(playerID)`、`GetWarcryUntil` | UI按钮；圣殿读坠毁窗口。AI评估由脚本内部调用 |
| `TsoDSE_StarTemple`（WP6） | `GetState`（状态名）、`IsAliveTemple`、`OnTempleTerminated(playerID, reason)`、`MarkGardenSettled`、`HasPendingLanding` | 坠毁命令终结圣殿；花园安置回写 |
| `TsoDSE_SereneGarden`（WP8） | `Sync`、`IsClaimed`、`GetClaimCityID` | 圣殿读花园是否已被认领 |
| `TsoDSE_Heritage`、`TsoDSE_ForestRegistry`（WP2/WP3） | `Process`、`Scan(playerID)` | 账本读林地登记 |

| 类别 | ID | 备注 |
|---|---|---|
| GameEvents（备用） | `TSOD_SILVER_TEMPLE_TERMINATED`、`TSOD_SILVER_GARDEN_SETTLED` | 取不到`ExposedMembers`时的回退 |
| 命令事件 | `TSOD_SILVER_BUILD_WATCHTOWER`、`TSOD_SILVER_CRASH_TEMPLE` | UI→Gameplay，只带`PARAM_NAME/X/Y` |
| 通知槽 | `USER_DEFINED_6`（古精灵战吼）、`USER_DEFINED_7`（圣殿与花园）；图标登记在 `Icons/TsoDSE_Icons_Notifications.sql`：6 用私有号角图标，7 借官方通知图集第 57 格 | 提丰占`1–5`，塞西尔与梦境之城没用槽位 |
| 玩家属性 | `TSOD_SILVER_CRASH_TXN`、`TSOD_SILVER_CRASH_TXN_TURN`、`TSOD_SILVER_TEMPLE_{STATE,UNIT_ID,GENERATION,PENDING,REMOVED_TURN,COMBAT_TURN,END_REASON}`、`TSOD_SILVER_GARDEN_{CLAIMED,CITY_ID,X,Y}`、`TSOD_SILVER_HERITAGE_GRANTED` | 圣殿状态存数字0–4；坠毁窗口随存档记录回合 |
| 单位/地块属性 | `TSOD_SILVER_TOWER_CHARGES`、`TSOD_SILVER_TOWER_{FOUNDER,GENERATION,VISION}`、`TSOD_SILVER_WATCHTOWER_REGISTRY` | 登记表存条数，条目`_<i>`值为`plotIndex×1000+代次` |
| 单位类型修正 | `MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_TEMPLE`、`…_GARDEN` | 项目开放 |
| 私有修正类型 | `MODIFIER_TSOD_SILVER_PLAYER_DISTRICTS_ADJUST_AMENITY`（CivTrait）、`MODIFIER_TSOD_SILVER_CITY_DISTRICTS_ADJUST_YIELD_CHANGE`（District，Compat_Sorin 共用） | 官方没有这两种集合与效果的组合，或只在本 mod 不依赖的内容包里 |
| 内部建筑 | `BUILDING_TSOD_SILVER_TEMPLE_ALIVE`、`BUILDING_TSOD_SILVER_GARDEN_{RIGHT,LEGACY}`、`BUILDING_TSOD_SILVER_SERENE_GARDEN`（显示建筑） | |
| 能力 | `ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT`、`ABILITY_TSOD_SILVER_ELDER_WARCRY`、`ABILITY_TSOD_SILVER_TEMPLE_{BALLISTICS,ADV_BALLISTICS}` | |
| 项目 | `PROJECT_TSOD_SILVER_REFIT_TEMPLE`、`PROJECT_TSOD_SILVER_SETTLE_GARDEN` | WP9登记AI偏好 |
| 修正族 | `TSOD_SILVER_{FOREST_JUNGLE,DISTRICT_FOREST_JUNGLE,FOREST_DISTRICT,CITY_GROWTH}_*`、`TSOD_SILVER_JUNGLE_APPEAL`（WP2）、`TSOD_SILVER_{GROVE,SANCTUARY}_*`（WP3）、`TSOD_SILVER_LEDGER_*`（WP5）、`TSOD_SILVER_WATCHTOWER_*`、`TSOD_SILVER_ELDER_WARCRY_STRENGTH`（WP4/7）、`TSOD_SILVER_TEMPLE_*`、`TSOD_SILVER_GARDEN_*`（WP6/8） | 需求与需求集同前缀`REQ_`/`REQSET_` |
| 文本前缀 | `LOC_TSOD_SILVER_{TOWER,CRASH,WARCRY,TEMPLE,GARDEN,HOLY_SITE}_*`、`LOC_ABILITY_TSOD_SILVER_*` | |
| 内容图标名 | `ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE`、`ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER`、`ICON_UNIT_TSOD_SILVER_STAR_TEMPLE`（含 `_PORTRAIT`、`_FOW`）、`ICON_PROJECT_TSOD_SILVER_{REFIT_TEMPLE,SETTLE_GARDEN}`、`ICON_BUILDING_TSOD_SILVER_{SERENE_GARDEN,OATH_RING}`、`ICON_UNITOPERATION_TSOD_SILVER_CRASH` | 私有图集 `ICON_ATLAS_*`；改良与单位动作走官方的 `ICON_ATLAS_UNIT_ACTIONS` 尺寸（38/50/80/256），建造监视塔的动作与改良共用一个图标 |

## 9. WP9–WP12 首批集成登记（2026-11-08）

| 类别 | ID | 用途 |
|---|---|---|
| 可选宗教 | `RELIGION_TSOD_SILVER_AMORN`、`COLOR_RELIGION_TSOD_SILVER_AMORN`、`ICON_RELIGION_TSOD_SILVER_AMORN` | 公共可创立。图标与创立印章是私有资产（§12），无宗教地图透镜与战略视图符号 |
| 开局配置 | `TsodSilverAmornReligion`、`Game/TSOD_SILVER_AMORN_RELIGION`、`TsoDSE_AmornReligion` | 高级设置默认开启。风云变幻且值为 1 时载入宗教数据、颜色和图标。开关文字独立载入 |
| 议程 | `TRAIT_AGENDA_TSOD_SILVER_COVENANT_KEEPER`、`TSOD_SILVER_AGENDA_COVENANT_{FRIEND,DENOUNCED_FRIEND}` | 复制恩奇都之友条件与权重，白银独立文本 |
| 原生 AI | `TSOD_SILVER_COVENANT_{DIPLOMACY,DISCUSSIONS}`、`TSOD_SILVER_BELSETIA_{VICTORIES,DISTRICTS,BUILDINGS,PROJECTS,SETTLEMENT}` | 独立议程和领袖偏好列表，行为待实机 |
| 外交文本 | `LOC_DIPLO_*_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY` | `TsoDSE_Text_Diplomacy.sql` 的 41 个双语位，仅局内载入。高文专用问候见 §11 |
| 百科与加载文字 | `LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_QUOTE`、`LOC_LOADING_INFO_LEADER_TSOD_BELSETIA_MORNINGSTAR` | `TsoDSE_Text_Pedia.sql` 的 27 个双语位仅局内载入；引语经 `TsoDSE_Leader_Pedia.sql` 绑定，加载页走官方默认 LOC 命名 |
| 私有图集 | `ICON_ATLAS_CIVILIZATION_TSOD_SILVER_EMPIRE`、`ICON_ATLAS_LEADER_TSOD_BELSETIA_MORNINGSTAR` | 两个同名旧图标别名移除，前端与局内登记定义 |
| 美术包 | `TsoDSE_UITextures`、`TsoDSE_LeaderFallbacks`、`TsoDSE_UILensAsset` | 国徽、领袖五种界面图、中性外交立绘及忠诚度透镜 |
| 外交后备与透镜 | `FALLBACK_{NEUTRAL,HAPPY,ANGRY}_LEADER_TSOD_BELSETIA_MORNINGSTAR`、`Loyalty_Overlay_TsoDSE_Box`、`Loyalty_Pressure_TsoDSE_Box` | 由 `FallbackLeaders.artdef` 与 `Overlay.artdef` 引用。`DEFAULT`=NEUTRAL（平静），`HAPPY_IDLE`=HAPPY（微笑），`UNHAPPY_IDLE`、`DECLARE_WAR_FROM_HUMAN`、`DECLARE_WAR_FROM_AI`=ANGRY（愤怒） |
| 地图模型 | `UNIT_TSOD_SILVER_STAR_TEMPLE`、`DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE`、`IMPROVEMENT_TSOD_SILVER_WATCHTOWER`、`BUILDING_TSOD_SILVER_OATH_RING` | 圣殿是 GDR 宿主骨架上的自定义模型，石环是自定义奇观模型；林地引用原版保护区，监视塔引用要塞。越南保护区链接由白银工程在 SDK 烘焙后恢复 |

## 10. 联动：索林巨树（2026-11-18）

| 类别 | ID / 文件 | 用途 |
|---|---|---|
| 联动文件 | `src/Compat/TsoDSE_Compat_Sorin.sql` | 动作 `TsoDSE_IG_Compat_Sorin`，LoadOrder 17100，criteria `TsoDSE_ModSorin` = `ModInUse 286fcfa0-3cbe-4b1b-a917-66e252b6e986`（独立奇观模组 TSODSorinGiantTree）且风云变幻规则集 |
| AI 偏好 | `TSOD_SILVER_BELSETIA_BUILDINGS` 加一条 `BUILDING_SORIN_GREAT_TREE`，Favored 1、Value 0 | 贝尔塞提娅的 AI 倾向建造索林巨树；复用 §9 的建筑清单，不新建清单。按用户决定写了不测 |
| 登记位置 | `tools/gen_civ6proj.py` 的 `COMPAT` 表加 `Sorin` | 联动数据只写在白银这边，奇观模组不带白银数据 |

## 6. 专名中英对照（2026-11-22，依据英文原版《Sword of Dawnbreaker》，Atlas Studios 译，1–1319 块）
白银 mod 的英文显示文本一律照这一张表；标识符（ID）不变。工具：`tools/en_terms_official.py`（规则表）。

| 中文 | 英文（译本写法） | 说明 |
|---|---|---|
| 黎明之剑 | Sword of Dawnbreaker | mod 标题、简介用 |
| 白银帝国 / 白银女皇 | Silver Empire / Silver Empress | 文明短名仍是 Silver |
| 贝尔塞提娅·晨星 | Belsetia Morningstar | 家族名译本写 Morning Star Family |
| 群星圣殿 | Sacred Stars Temple（173 次；译本从无 Star Temple） | 单位名、文本、百科 |
| 静谧花园 | Tranquil Garden（译本 6 次，serene garden 1 次） | 11-18 曾定 Serene Garden，现按译本改 |
| 先祖林地 | Ancestral Forest(s) | 区域名；先祖林地建筑 Grove、避难所 Sanctuary 沿用官方 |
| 誓约石环 | Oath Stone Circle | |
| 神圣盟约 | Sacred Alliance | 领袖能力名、议程「Keeper of the Sacred Alliance」 |
| 原初精灵 | Primordial Elves | |
| 永暗海域 | Sea of Eternal Darkness | |
| 十林盟约 | Sherlin Pact | 译本写法 |
| 神权理事会 | Theocracy Council | 译本也写 Theocracy Authority |
| 凡人文明共同体联盟 | Alliance of Common Civilizations（CLC） | |
| 统御大厅 / 统御之座 | Hall of Domination | |
| 首辅 瓦伦迪安·金谷 | Prime Minister Valendian Gold Valley | |
| 大星术师 薇兰妮亚 | Grand Astrologer Vilanya | 译本没有姓氏 |
| 高阶信使 索尼娅·霜叶 | Sonia Frostleaf | |
| 高阶侍女 伊莲 | Handmaiden Elaine | 译本没有姓氏 |
| 归乡者之桥 | Homeward Bridge | |
| 回流海岸 / 灰眼海岸 | Backflow Coast / Grey-eyed Coast | |
| 瑟兰杜门 | Serandu | |
| 月亮谷 / 风谷城 / 白湖 / 白银森林 / 白石城 | Moon Valley / Wind Valley City / White Lake / Silver Forest / Whitestone City | |
| 风语者 / 听风者 | Wind Speaker / Wind Listener | |
| 千年战士 / 千年军团 | thousand-year warriors / Thousand-Year Legion | |
| 高岭王国 | Highmountain Kingdom | |
| 宏伟之墙 / 哨兵之塔 | Great Wall / Sentinel Tower | 本 mod 的监视塔改良仍叫 Watchtower，与墙上的哨兵之塔区分 |
| 自然之神 阿莫恩 | Amon, God of Nature | 标识符里仍是 AMORN |
| 精灵王城 / 精灵王庭 | Elven Royal City / Elven Royal Court | |
| 魔潮 | Magic Tide | |
| 魔网 | Magic Web | |

## 11. 联动：塞西尔（2026-11-28）

| 类别 | ID / 文件 | 用途 |
|---|---|---|
| 联动数据 | `src/Compat/TsoDSE_Compat_Cecil.sql`：`TSOD_SILVER_CECIL_{BELSETIA_TO_GAWAIN,GAWAIN_TO_BELSETIA}`、`REQ_/REQSET_TSOD_SILVER_OTHER_IS_{GAWAIN,BELSETIA}` | 动作 `TsoDSE_IG_Compat_Cecil`，LoadOrder 17100，criteria `TsoDSE_ModCecil`；双方态度各 +6 |
| 联动文本 | `src/Texts/TsoDSE_Text_Compat.sql`：`LOC_TSOD_SILVER_GREETING_GAWAIN`、`LOC_TSOD_SILVER_SURPRISE_WAR_GAWAIN`、`LOC_TSOD_SILVER_WAR_GAWAIN`、`LOC_DIPLO_MODIFIER_TSOD_SILVER_{BELSETIA_TO_GAWAIN,GAWAIN_TO_BELSETIA}` | 无 criteria |
| 问候脚本 | `src/UI/TsoDSE_Greeting.{xml,lua}` | 把问候写进官方外交界面的台词控件；脚本自己判断双方领袖 |

## 12. 第二批美术名（2026-11-28）

- 图集：`ICON_ATLAS_TSOD_SILVER_RELIGION`、`ICON_ATLAS_TSOD_SILVER_NOTIFICATION`
- 贴图：`MOMENT_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE`、`MOMENT_IMPROVEMENT_TSOD_SILVER_WATCHTOWER`、`PM_FoundedReligion_TsoDSE_Amorn`
- 时刻速写预留贴图名（源图见 [icon-prompts.md](icon-prompts.md)）：`MOMENT_UNIT_TSOD_SILVER_STAR_TEMPLE`、`MOMENT_FALL_TSOD_SILVER_STAR_TEMPLE`、`MOMENT_BUILDING_TSOD_SILVER_SERENE_GARDEN`

## 13. 美术脚本

| 脚本 | 产出 | 输入 |
|---|---|---|
| `tools/portrait_recut.py` | 女皇三张透明底立绘 → 素材库 `加工图/`（被替换的先移进 `_backup_<日期>/`）；`--preview` 出新旧对照 | 素材库的平静原图、粗抠遮罩、微笑与愤怒脸部 |
| `tools/make_art.py` | 领袖立绘五张贴图、领袖头像、创立印章 → `src/Textures/`；`--preview` 出对照图 | 素材库的三张透明底立绘与 `自然之神信仰标志.png`；套件 `art_pipeline.py`（`CIV6_MODDING`、`TSOD_LIBRARY` 可改位置） |
| `tools/make_cover.py` | 工坊横版封面 → `art/generated/TSODSilverEmpire_cover_{wide,banner}.jpg` | 素材库的载入背景、平静与微笑立绘、石环渲染 |
| 套件 `scripts/make/quote_bank.py --spec tools/dawn_speech_bank.json --out src`，再跑 `tools/gen_civ6proj.py` | 载入旁白语音库 → `src/Platforms/{Windows,MacOS}/Audio/`：`TsoDSE_Speech.bnk`（基础事件 `Play_TSOD_SILVER_DAWN_SPEECH`，加 27 个变体 `Play_TSOD_SILVER_DAWN_SPEECH_<语言>_<时代>`：语言 `ENGLISH_US`、`CHINESE_PRC`、`CHINESE_TAIWAN`，时代 `ANCIENT` 至 `FUTURE` 共 9 个，每个变体延迟 = 该语言原版时代句时长 + 1 秒；停止事件 `Stop_TSOD_SILVER_DAWN_SPEECH` 作用在全部 sound 之上的 mixer）、`TsoDSEBanks.ini`（库列在 `[Menu]` 段，由脚本 `UI.LoadSoundBankGroup(1)` 载入，`LoadScreenClose` 时卸载；`[Global]` 段的模组库不会载入，`[InGame]` 段在载入画面早期还没就绪）、English(US) 与两种中文文件夹的 wem；由 `UI/TsoDSE_DawnSpeech.lua` 播放：先载入库组，再播原版 `Play_DawnOfMan_Speech`（只出时代句），再播本语言与本时代的变体；其他音频语言只有时代句 | `SourceAudio/SILVER_Dawn_{EN,ZH}.wav`：ElevenLabs Eleven v4，英文 Darren、中文 Haoran，稳定度 85、相似度 75，只调增益到原版旁白响度（英文 -30.4、中文 -32.2 LUFS） |
| `tools/render_cover_ring.py` | 石环透明底渲染（Blender 脚本，不保存 .blend） | `models/oath-ring/redesign-v02/modular-v03/oath-ring-v03-final.blend` |
