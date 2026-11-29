# WP13-AUDIT-001 系列共存静态预检

2026-11-08（America/Vancouver），Codex 原生只读盘点。白银部署为 `main@d82ad94c069eb19ae8a31141ccc58bacece1a319` 的 v1，manifest SHA-256 `c4ca5e34a6e8b03a153b1a250c1fe034458be5c4aa911a374dc1e5a7c3a16ccf`。工作树中的 WP9 宗教和 WP11 地图资产仍是未冻结源码，本单仅审查已在位的 WP9 宗教 ID 和文件，不把它们算入已部署或整包通过。未启动游戏。

## 安装身份

本地 Mods 根目录为 `C:/Users/xegna/Documents/My Games/Sid Meier's Civilization VI/Mods`，工坊根目录为 `D:/Games/Steam/steamapps/workshop/content/289070`。以下通过 XML 读取 manifest、SHA-256 对照。前三个旧系列包各有一份本地安装和一份工坊安装，表内的 manifest 在两处逐字节相同，关键脚本或数据也与相应仓库匹配。具体运行时选中的包路径仍以 T14 的 Modding.log 为准。

| 模组 | 工坊目录及版本 | GUID | manifest SHA-256 |
|---|---|---|---|
| 塞西尔 | 3251898146，v2 | `4883e185-c2d7-4031-aae3-b67e4e885a24` | `382888d027cceec90c904a81889e555441b2ef832c3bd3fdc1a4944e71ddca37` |
| 提丰 | 3829307748，v1 | `1e55d0b1-f5d9-48d4-a9b4-32e488b7bf21` | `5389d41766a5c1e8a43b74a930b8e4fa573df54621ac1b54050c8a7b29855d3c` |
| 梦境之城 | 3795364293，v2 | `3b138c5a-bb00-42ce-9ae2-2186fbd5595b` | `425a0d0f02aa89f9ad8b4ac77283efea1202154a84f13d823fe66a56993b88ae` |
| 可莉 | 2882489805，v1 | `d7b995ea-e5f6-4dd5-bc4b-2d1da05075c2` | `3e11d900e2746a69539de571e2823c11985cc69d8797144c51ebdf597e0ec8c6` |
| BuilderLagFix | 2024939221，v4 | `8890b968-2c54-4742-8fc9-214160bfcf10` | `f16575114bfd8a2e90026dcb5cf2e0819789f5eb8418c17bbf3fe1fc96ab646f` |

关键文件 SHA-256：塞西尔 `Core/TsoDCE_CivilizationTraits.lua` `b7cc07a1e8c94c3da048909b3fb2442dafbbf24095e1bade5bb6a5936b2de0bc`，提丰 `UI/TsoDTE_UnitPanel.lua` `94d1019fe2615c4c0924c2059946518362de59d62fb7830b54e7302706205a41`，提丰 `Core/TsoDTE_Religion_WarGod.sql` `914c3583061b877d6df217cf8bbcbc771192199f6236fb31590fb85a9ee513e5`，梦境 `Data/DreamCity_Modifiers.sql` `f2851563f7d211c4e94bd8e991a1b31aadad2011553c7b1d2c215b9791759f27`，白银 `UI/TsoDSE_Actions.lua` `a385ab39bb889f9354247d0b793ca1068c7480b9aa391fba4faab08a189230de`。

## 静态判定

| 项目 | 结论及复现线索 |
|---|---|
| 塞西尔区划/诺里斯 | 未见白银冲突。`Core/TsoDCE_CivilizationTraits.lua:6,107–129,164–174,191–192,503` 先由塞西尔文明特质组成玩家表，再按玩家筛区域完成，最后才用 `DISTRICT_PRESERVE` 匹配诺里斯。白银 `src/Core/TsoDSE_District.sql:15–30` 的替换区域只授白银。保留塞西尔保护区发放，白银林地不会走这条发人路径。无跨文明兼容改动依据。 |
| 白银、塞西尔、提丰、可莉的动作行 | 白银 manifest 仅有 InGame AddUserInterfaces，`UI/TsoDSE_Actions.lua:14–16,226–241,272–285,321–343` 查找原版控制并将两按钮移入 StandardActionsStack，未注册 `ReplaceUIScript` 或重写 `GetUnitActionsTable`。塞西尔 Amber UI 与可莉 Ranger UI 也有各自的移入逻辑。提丰 v1 的 200000 优先级替换在脚本 18–40 行 include 可莉、回退原版 GS/XP1/Base、再 include BuilderLagFix，50–83 行只过滤 WMD 列表。原版 Base `UnitPanel.xml:16,34–39` 存在三处控制，`UnitPanel.lua:834–846,956–957,2122–2128` 会重置实例和重算宽度。多个独立 UI 先后重排、重选/读档、按钮焦点和原版次级动作需实机。先保留白银现有链。 |
| 可莉与 BuilderLagFix | **确认源码中的既有钩子缺口。** 可莉 `MondstadtKlee.modinfo:151–161` 对 UnitPanel 做替换并导入，`UI/Replacements/UnitPanel_Klee.lua:17–25` 包装 `IsActionLimited`，识别全部原生 WMD 类型。原版 `Base/Assets/UI/Panels/UnitPanel.lua:660–665` 在 WMD 不可发动时才调用该钩子，能发动的条目仍添加。BuilderLagFix v4 `BuilderLagFix.modinfo:46–55` 在 GS 用 160520 替换，`UnitPanel_XP2.lua:1–2` 只加载原版和自身。即使提丰手动加载可莉脚本，BuilderLagFix.lua:5,253–280 完整重写动作表，直接添加不可用的 WMD 条目且文件内无 `IsActionLimited` 调用。缺口可静态定位，是否出现多余灰按钮需 WMD 能力与无对应库存的对照。它来自旧 UI 层，无白银引入因果，且不等于可莉独立 Ranger UI 失效。若同场实证后要覆盖该组合，只在 GS 与相应两包启用时衔接已选的原版/Klee/BuilderLagFix/提丰链，并在最后恢复对不可发动 WMD 的过滤。只处理缺库存条目，保留合法武器及提丰兵种限制，无需改旧模组。 |
| 通知、宗教、动作 ID | 白银 `Scripts/TsoDSE_Commands.lua:331` 使用 `USER_DEFINED_6`，圣殿/花园各用 7。已装提丰 BattleMage/LeaderTrait/Project 使用 1–5，其余三方目标文件未命中这些槽。白银坠毁和建塔走各自命名的 `EXECUTE_SCRIPT`，提丰过滤 `WMD_STRIKE`。提丰 v1 宗教随 GS 加载，早期提丰的开关已经删除。现版战神教 `RELIGION_TSOD_WAR_GOD`、`Wg`、私有颜色和图集，与 WP9 白银 `RELIGION_TSOD_SILVER_AMORN`、`Am`、私有颜色和 Custom8 UI alias 无同名。测试只开关白银，提丰战神教应在两局都存在。白银 Custom8 可能与原版自定义 8 共用符号，名称和颜色各自验证。 |
| 梦境之城 | 未见静态冲突。`Data/DreamCity_Modifiers.sql:17–52` 的原版 `PLAYER_IS_SUZERAIN` 外层把尤里卡/鼓舞与城市区划宜居度给当前宗主；宜居度通过 `MODIFIER_CITY_DISTRICTS_ADJUST_DISTRICT_AMENITY`，白银 `Core/TsoDSE_Accounting.sql:49–74` 与 `Scripts/TsoDSE_Accounting.lua:97–100` 只在既有市中心增删内部建筑，未增加区划。梦境 manifest:120–127 只替换 CityStates 脚本。需实机验证加成、宗主交接撤回、内部建筑翻档时宜居度不变。 |
| 扩展检查 Watchtower/FRE | SailorCat 工坊 1897241626 `Core/Defines.sql:32–35,55–58` 给陆上侦察系全局原生 `BuildCharges=1` 和自己的 `IMPROVEMENT_SAILOR_WATCHTOWER`，与白银 `Scripts/TsoDSE_Watchtower.lua:95,262,567–584` 读写私有 `TSOD_SILVER_TOWER_CHARGES`、核对白银独有改良 ID 两套计数分开。FRE 工坊 2925050670 `Foreign Resource Extraction.lua:77–84,116–135` 的认领或拆除限制在其四种 Foreign 改良 ID，未见白银塔命中。实际两种塔选项、升级计数、原生用完后单位是否仍在、塔不引入领土变更，需另开可选共存测试。 |

同上下文的替换优先级参考技能 `domains/ui/replacement-chain.md`（verified-3rdparty，保持等级）及官方 `DLC/Expansion2/Expansion2.modinfo` 的 UnitPanel Replace/Import 与 GS→XP1→Base 的 include。缺口由当前安装脚本正文证明，运行时选中替换和实际界面仍未验证。

## T14 最短测序

1. 用冻结的白银候选先做 I0 单开并完成命令桥。记录候选提交、部署文件哈希、游戏版本、GS 和 DLC。使用同一白银候选及记录的五个同行版本进入下两组。
2. 白银加三个系列包。塞西尔建首座保护区，观察诺里斯与安伯退休按钮；白银建先祖林地并验证自己的改良与动作。梦境之城先由白银取得宗主，再撤回或换主，观察真实区划宜居度，翻动白银账本载体作对照。若部署已含 WP9，开关各一局，白银开时两教同时列出，关时战神教仍在。提丰用普通核载具和未消耗的战斗法师集团军分别核对其有效武器。
3. 在上一组合加可莉和 BuilderLagFix。先用一名普通建造者与可莉游侠确认原动作，切换白银侦察兵和圣殿验证建塔/坠毁及刷新，再选提丰的普通核载具和集团军。为既有 WMD 钩子缺口，追加保持可莉、关闭 BuilderLagFix 的同场配置对照，用 WMD-capable 载具、耗尽对应武器库存，比较灰掉的条目是否从隐藏变为显示。其余功能按原本组合复验。
4. 每组新局保留实际 Modding.log、Lua.log、UserInterface.log、Database.log、ArtDef.log，截图与存档。记录 LuaContext 获胜替换、各按钮和命令结果、宗主交接前后数值及宗教列表。I0-QA-001 的现有日志为 10-29 旧记录，桌面此前有其他游戏，当前 T14 全部实机项目仍未测。

本单只写回执。白银待实现的确定冲突为空，保持当前轻量 UI。
