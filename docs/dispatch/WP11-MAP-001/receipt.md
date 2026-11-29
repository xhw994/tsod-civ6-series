# WP11-MAP-001 执行回执

2026-11-08。执行代理 Codex。源码候选基于 `main@d82ad94c069eb19ae8a31141ccc58bacece1a319`。五份 ArtDef 已交付，独立验收待本批整合候选。

## 源码与身份

| 文件 | 登记 ID 与宿主 | SHA-256 |
|---|---|---|
| src/ArtDefs/Units.artdef | `UNIT_TSOD_SILVER_STAR_TEMPLE`，Expansion2 `UNIT_GIANT_DEATH_ROBOT` 单体入口，保留 GDR member、combat、movement、附件显隐和音效 | `e138c8f0117e38561ce7322f821aa19255d36f0742936d98054cf1c2d5937c14` |
| src/ArtDefs/Districts.artdef | `DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE`，越南包原版保护区地标及三个战略视图状态 | `327c343920f48cffb06597b2b279dd61b7d2b14e5aa69a7b962df5f19fc4398f` |
| src/ArtDefs/Improvements.artdef | `IMPROVEMENT_TSOD_SILVER_WATCHTOWER`，Base `IMPROVEMENT_FORT` 指向原版 `LM_FORT`，复用完成、掠夺两态 | `b23b90a71b78f948e2bc6eeb7447c6a4817918281178327d100dd0d44e5e73d9` |
| src/ArtDefs/Buildings.artdef | `BUILDING_TSOD_SILVER_OATH_RING`，Base `BUILDING_STONEHENGE` 奇观状态和战略视图 | `48e62b71f7d2d227012a99e146ea4f41b77e35519b254d85a7c93ea4d150b85c` |
| src/ArtDefs/WonderMovie.artdef | `BUILDING_TSOD_SILVER_OATH_RING`，复用 Base `WonderMovie.xlp` 内巨石阵成品、施工和演出资产入口 | `755ecb18f33d5fd219c2a77faa893b744b2df3a9c7975fa9d71eaddcfbf31d43` |

各文件只含一条白银 ID。原版节点内各字段与宿主一致。未新增游戏 SQL/LOC ID。静谧花园继续作为城市模块条目，依据 master §9.3，地图模块另有后续路线。

## 官方证据与依赖

游戏根目录为 `D:/Games/Steam/steamapps/common/Sid Meier's Civilization VI`。直接对照文件如下。

- `DLC/Expansion2/ArtDefs/Units.artdef:837`（单位入口），`:3234`、`:3895`、`:6864`（GDR 相关集合），SDK Assets `Civ6/DLC/Expansion2/pantry/XLPs/Units.xlp:61–62`（GDR BLP 对象）。
- `DLC/KublaiKhan_Vietnam/ArtDefs/Districts.artdef:35–40` 指向 `Landmarks.artdef` 的 `DISTRICT_PRESERVE`。同包 `Landmarks.artdef:803` 含空地、园林、避难所底座与变体。`StrategicView.artdef:659`、`:704`、`:749` 含三种战略视图。
- `Base/ArtDefs/Improvements.artdef:2432` 与 `Base/ArtDefs/Landmarks.artdef:37220` 给出原版要塞链接。`IMPROVEMENT_ROMAN_FORT` 也引用 `LM_FORT`，是同一地标可由多个改良引用的官方先例。
- `Base/ArtDefs/Buildings.artdef:7997`、`Base/ArtDefs/WonderMovie.artdef:1671`、`:1751` 和 SDK Assets `Civ6/pantry/XLPs/WonderMovie.xlp:78` 给出巨石阵入口及 `WON_Stonehenge_Movie`。
- 越南与忽必烈 DLC 游戏 ID `A3F42CD4-6C3E-4F5A-BC81-BE29E0C0B87C` 已在白银 civ6proj 的 `Dependency` 中。官方 `DLC/KublaiKhan_Vietnam/KublaiKhan_Vietnam.dep:3–7` 的 Art ID 是 `dd994412-6240-4685-afcf-d34e11336b83`。该 DLC 的 modinfo 第 24–29、84–86 行由支持风云变幻的 `KublaiKhanVietnam` 条件触发 `UpdateArt`，加载这个 .dep 和其声明的艺术数据；相应运行时 BLP 在 `DLC/KublaiKhan_Vietnam/Platforms/Windows/BLPs/landmarks/tilebases.blp` 与 `.../strategicview/strategicview_districts.blp`。本机 SDK Assets 无该 DLC pantry，源 `requiredGameArtIDs` 继续用 Civ6 与 Expansion2，借用官方引用的运行时解析待实机。

## 隔离自测

- `python docs/dispatch/WP11-MAP-001/evidence/prepare_probe.py` 验证五份 XML 可解析、各仅一个定名节点，其余字段与原版一致，核对七处外部元素落点。复制本单五份 ArtDef 和隔离版工程到 `evidence/probe`。探针工程对照 SDK Art.xml 补 consumer，仅用于离线测试。
- 对该副本用 SDK `MSBuild.exe /t:CheckCookAssets`。用 `Civ6_UserPath=<工作单>/evidence/staged`，详细 SDK 路径和实际 cooker 参数见 `evidence/sdk-cook-host.log`。受限环境启动 cooker 时直接报无效系统 DLL 重定位，MSBuild 日志为 9020；经沙箱复核在宿主启动已装 SDK 后，五份 ArtDef 均产出，另有 `TSOD Silver Empire Civilization.dep`。MSBuild 目标忽略 cooker 退出，核对以文件和 cooker 日志为准。
- Cooker 保留 Units、Improvements、Buildings、WonderMovie 的全部比较字段。Districts 的地标 `Xref` 清空名称及路径，三种战略视图 `XrefName` 被换为 `_MissingArt`。现有 `restore_cooked.py` 只还原地标名称，故最后对 staging 使用源码 `Districts.artdef` 原字节覆盖同名产物。四份其余文件与 .dep 保留原 cook 字节。
- `evidence/verify_staged.py` 在隔离恢复副本核对全部 69 个字段及 .dep 的 mod ID/consumer 路径。五份字段一致，SDK .dep SHA-256 `f10791ff29c2f8ed28dace1dfde4d4ff9aba1f1820586845ae03ddd69157b941` 与原 cook 一致。用 `restore_cooked.py <evidence>/probe/ArtDefs <evidence>/restored/TSODSilverEmpire --check` 返回 0 项；普通检查本身不识别 `_MissingArt` 和被清空的路径，以逐字段记录 `evidence/staged-field-verification.log` 为准。
- 所据 SDK cooker 的行为记录参见 civ6-modding `domains/build/cooker/check-staged-output.md`、`unresolved-entry-name.md`（verified-3rdparty）。本单用原版 `KublaiKhan_Vietnam.dep` 与现场 SDK `Civ6.targets`、该工作单探针产物独立复查，实机范围仍待新局证据。

## 整合登记请求

1. 把五份 ArtDef 纳入生成器的现有 `ArtDefs` 路径和共享 `UpdateArt`。`Units.artdef` 按官方路由加到 `Audio`，保持现有 `Units`。`Improvements.artdef` 加到 `Audio`、`Improvements`、`IndirectGrid`、`Landmarks`、`StrategicView_Translate`、`UnitSimulation`、`WorldView_Translate`。`WonderMovie.artdef` 加到 `WonderMovie`，保留其现有依赖。Buildings 与 Districts 使用既有 Art.xml 路由。探针中的相同映射已生成到 .dep。
2. 统一构建到隔离 staging 后，将源 `src/ArtDefs/Districts.artdef` 原字节覆盖最终候选的 `ArtDefs/Districts.artdef`。只覆盖该文件，留原 cook 和修复证据，核对上表 SHA。普通 `restore_cooked.py` 输出不足以充当这一步。
3. 检查最终 .modinfo 的 FrontEnd/InGame `UpdateArt` 绑定实际生成的 .dep 文件，核对最终 .dep 与五份 ArtDef。探针 .dep 哈希仅用于识别此隔离副本，并行资产整合后须重新登记最终哈希。

## 留给集中 QA

- 风云变幻、启用三项必需 DLC，白银单开。用 T06 在合法中立地完成监视塔，正常地图见要塞模型，切战略视图见要塞态。分别记录 Gameplay 落点与显示。
- T03/T04 建先祖林地，检查空林地、加园林、加避难所三态及完成/施工/掠夺战略视图。先核对同局 `Modding.log` 加载官方 DLC 和白银 .dep，再用 `ArtDef.log` 和截图判定。
- T10/T11 合法取得群星圣殿，检查 GDR 可见、选择、移动与攻击动画；结合玩法测试核对死亡/坠毁。T17 建誓约石环，检查巨石阵占位的施工、完成、战略视图与演出。
- v012 原件留在 `models/star-temple/blender/star-temple-assembly-wip-v012.blend`，SHA-256 `a265647773975f56a661433d5bfe2997c108c23ad24b84fb88766e25addacfc5`。四类单件已有 Blender/GLB 证据。SDK Expansion2 pantry 有 `Geometries/GDR.fgx` 与 `Assets/GDR.ast`，本机常用安装、下载及工作目录中尚未定位可核实的 CivNexus6/CN6 导出工具，也没有已核实的刚性绑定骨、轴向或可用的整舰 FGX。当前无 v012 游戏候选，下一单先锁定转换工具和宿主绑定，再在证据副本做导出与 cook。

源码与测试产物只写本单许可范围。没有启动游戏、部署、提交或写共享工程登记。
