# 誓约石环交接

范围是白银帝国的世界奇观 `BUILDING_TSOD_SILVER_OATH_RING`（Oath Stone Circle）。

## 当前版本

- 外形是 v03 分部件模型：十二根带金色花苞顶饰的凹槽石柱和环梁，正门尖拱、两座晶灯与台阶，十一张朝向池心的高背石椅，十一面列国垂旗，符文环形石桌，八丛常春藤，中央抬高的泉池，外缘一圈草地与石沿。
- 原点在地面，正面朝 `-Y`，`Z` 向上。占地为六边形边心距 210.6 游戏单位（源模型 ×33.696），高 128，泉池半径 91。官方地块底座 `DIS_SimpleHexOB` 的边心距是 220.8，石沿留在格内。
- 共 45,214 三角面：源模型 41,923 面，加 3,291 面反向副本。游戏剔除背面，凡能从某个方向看到背面的面（常春藤 2,972，其余是椅脚、石柱、拱门的小缺口）都补了一张反面。
- 地块资产 `TSOD_OathRingTile` 有两个网格：`TSOD_OathRingTile`（台基、环梁、石桌、拱门、椅子、旗，17,414 面 / 30,225 顶点）和 `TSOD_OathRingColumns`（石柱与常春藤，25,016 / 55,644）。水池资产 `TSOD_OathRingMovie` 一个网格（2,784 / 4,618）。每个网格的顶点数必须在 65,535 以内，`.ast` 给两个地块网格各写五个状态。
- 一个 Landmark 材质 `TSOD_OathRing`，2048 的 BaseColor、Normal、Gloss（Gloss = 1 − roughness）。图集由六套源材质的 UV 岛按遮罩重排而成：同一母件的各个实例共用一块，不同内容之间不重叠。法线强度已写进贴图，符文和晶灯的发光叠进 BaseColor，金属度没有对应贴图。
- 所有文明在市政「外交事务」后可在平坦、无地貌的陆地格建造。见 [设计 §6.5](master-plan.md#65-世界奇观誓约石环) 和 [实测记录](test-log.md)。

| 交付物 | 路径（`models/` 不入库） |
|---|---|
| 源模型（只读） | [oath-ring-v03-final.blend](../../../../TSODSilverEmpire/models/oath-ring/redesign-v02/modular-v03/oath-ring-v03-final.blend) |
| 工作输出 | [models/oath-ring/v03](../../../../TSODSilverEmpire/models/oath-ring/v03)：图集、FBX、`oath-ring-v03-atlas.blend` |
| 预览 | [斜俯视](../../../../TSODSilverEmpire/models/oath-ring/v03/views/hero.png) · [正视](../../../../TSODSilverEmpire/models/oath-ring/v03/views/front.png) · [侧视](../../../../TSODSilverEmpire/models/oath-ring/v03/views/side.png) · [俯视](../../../../TSODSilverEmpire/models/oath-ring/v03/views/top.png) |
| 源与图集对比 | [compare](../../../../TSODSilverEmpire/models/oath-ring/v03/compare)：`source`、`source-plain`（去掉金属与发光）、`atlas` 三组同机位 |
| 核对数据 | [图集](../../../../TSODSilverEmpire/models/oath-ring/v03/atlas.json) · [FBX 检查](../../../../TSODSilverEmpire/models/oath-ring/v03/mesh-check.json) · [FGX 回读](../../../../TSODSilverEmpire/models/oath-ring/v03/civ6/fgx-check.json) |

## 游戏源码

沿用星舰圣殿的源资产目录、XLP、`.Art.xml` 和 SDK 构建链。奇观走 `WonderMovie` 和 `TileBase`。正式构建直接读取 [src 工程](../src/TSODSilverEmpire.civ6proj)，模组 GUID 为 `ee886c1e-b449-4f75-8fd6-c130914b33d6`。

1. [WonderMovie.artdef](../src/ArtDefs/WonderMovie.artdef) 中的建筑类型指向 [TSOD_OathRingMovie.xlp](../src/XLPs/TSOD_OathRingMovie.xlp)。`TSOD_OathRingMovie.ast` 的主模型是水池，通过根节点挂载 `TSOD_OathRingTile`，其余主体由 `TileBase` 提供。掠夺态两个资产都用 `DefaultBurnMaterial`。
2. [Buildings.artdef](../src/ArtDefs/Buildings.artdef) 指向 [StrategicView.artdef](../src/ArtDefs/StrategicView.artdef) 的施工、完工、掠夺条目。[TSOD_OathRingStrategic.xlp](../src/XLPs/TSOD_OathRingStrategic.xlp) 有完工和施工的可见、已探索四张精灵，掠夺条目复用完工精灵。精灵由模型渲染经 `strategic_texture` 加深色描边，迷雾版用官方赭色阶。
3. [TSODSilverEmpire.Art.xml](../src/TSODSilverEmpire.Art.xml) 登记三套封包。官方构建生成 `.dep` 和 `.modinfo`，由现有 `UpdateArt` 加载。

图标 `ICON_BUILDING_TSOD_SILVER_OATH_RING` 是模型渲染（32、38、50、80、128、256），照官方奇观图标加深色描边：缩放后再描，256 号约 3 像素，小尺寸不细于 1 像素。登记在 `TsoDSE_Icons_Content.sql`：迷雾图集只有 38 号，读正常图标的 38 号文件。`src/Textures` 的 6 张 `_FOW` 贴图和 `TsoDSE_UITextures.xlp` 里对应的条目没有图标引用。图标源图在素材库 `模组/白银帝国/图标源图/誓约石环奇观.png`。

## 复现入口

从仓库根目录依次运行。`<blend>` 是源模型，`<work>` 是 `models/oath-ring/v03`，Blender 一律 `-b` 无界面。

| 步 | 命令 | 做什么 |
|---:|---|---|
| 1 | `blender -b <blend> --python tools/oath_ring_model.py -- dump <work>` | 导出三角化后的网格数据与材质表 |
| 2 | `python tools/oath_ring_textures.py <work> models/oath-ring/redesign-v02/modular-v03/textures` | 图集与新 UV（约 3 分钟） |
| 3 | `blender -b <blend> --python tools/oath_ring_model.py -- export <work>` | 反向副本、分网格、缩放、三个 FBX、逐角数据 |
| 4 | `blender -b --factory-startup --python tools/oath_ring_model.py -- render <work> <blend>` | 对比图、预览、战略视图与图标底图；省掉 `<blend>` 就不画对比 |
| 5 | `python tools/oath_ring_civ6.py <work> --pantry <SDK Assets 的 Civ6/pantry> --importer <AssetEditor/FbxImporter_Release.dll> --nexus <带命令行的 CivNexus6 目录>` | FGX、`.geo`、`.ast` 状态、贴图、精灵写入 `src/` |
| 6 | `python tools/oath_ring_icons.py --render <work>/views/icon.png` | 用新渲染写素材库源图并出图标（源图已存在时先改名备份）；只重出图标时省掉 `--render` |

本机的 CivNexus6 在 `models/star-temple/toolchain/civnexus6/bin`。构建检查用套件 `scripts/make/build_mod.py <工程> --to <隔离目录>`，再跑 `validate_mod.py` 和 `restore_cooked.py <src/ArtDefs> <输出包> --check`。

转换链的两个坑：

- SDK 的 `FbxImporter` 不写 Tangent / Binormal，烘焙后顶点切线字节全为 0，法线贴图没有切线基。第 5 步先用导入器转换并逐面回读，再把 Blender 的切线写进 CN6，用 CivNexus6 `overwrite` 灌进官方地标格式的宿主 FGX（pantry 的 `WON_Stonehenge_StoneS.fgx`）。
- 宿主保留自己的名字和地图摆放偏移；[oath_ring_fgx.cs](../tools/oath_ring_fgx.cs) 把模型、骨骼名和摆放改回导入器的值。不改的话石环会偏出格子。CivNexus6 只写 16 位索引，所以每个网格限 65,535 顶点。

源模型的搭建脚本 `tools/oath_ring_v03_*.py` 未入库；当前链路只读终稿 `.blend`。

## 验收证据和下一步

- 导入器 FGX 与最终 FGX 逐三角面对照 Blender：45,214 面全部配对且绕序一致，位置差 ≤0.00005，法线 ≤0.06°，切线与副切线 ≤0.04°。UV 一致，只有 66 个角点被导入器按约 1 个像素焊并。
- 图集渲染对“去掉金属与发光的源模型”，五个机位平均像素差 0.75–1.11 / 255。
- 隔离构建成功，`validate_mod` 0 错误，ArtDef 核对 0 项。烘焙包里地块网格的顶点切线全部非零，两个网格各自的索引范围正确（共 42,430 面），抽样的三角面与源一致。
- 当前版本还没进过游戏。要在 Linux 盒子看：施工占位、完工模型（石柱和常春藤这第二个网格是否显示、常春藤有没有洞、法线光照有没有异样、金边和晶灯的亮度、大小和贴地）、完工弹窗、掠夺（水池是否还在，[test-log](test-log.md) 第二十五轮记到掠夺后水池消失）与读档、修复、迷雾 3D、有视野和迷雾的战略视图精灵、生产列表与百科里的图标、`Database.log` / `Modding.log` / `ArtDef.log` 无新错误。
- 为静态 WonderMovie，没有专属施工动画或运镜。
- 玩法实测见 [test-log](test-log.md)：建成外交胜利点 +2、同盟点数增速、随城易手记在 T17。
