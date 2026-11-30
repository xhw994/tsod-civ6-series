# 誓约石环交接

范围是白银帝国的世界奇观 `BUILDING_TSOD_SILVER_OATH_RING`（Oath Stone Circle）。

## 当前版本

- 采用原著场景的十二根石柱、悬挑环梁、垂旗和中央水池。象牙白、金边和绿叶纹取自图标。正门用宽入口、踏石和绿金冠饰辨认，模型直接贴地。
- 中央水池已抬高。十二把座椅朝向池心，与柱位一一对应。椅背约为环梁顶高的 10%，座椅圈半径为 3.31 个建模单位。灌木、阔叶和小花集中在内庭座椅外侧，正门通道留空。
- 完工模型共 28,388 tris。柱环等部分为 23,652 tris，水池为 4,736 tris。共用一套 UV 和一个 Landmark 材质组。BaseColor 中画入叶纹亮部，另有 Normal 和按 `1 − roughness` 制作的 Gloss。原点在地面，正面朝 `-Y`，`Z` 向上，FBX 已三角化并按巨石阵占地定了初始比例。
- 所有文明在市政「外交事务」后可在平坦、无地貌的陆地格建造。见 [设计 §6.5](master-plan.md#65-世界奇观誓约石环) 和 [实测记录](test-log.md)。

| 交付物 | 路径 |
|---|---|
| 可编辑模型与完整 FBX | [Blender](../models/oath-ring/oath-ring.blend) · [FBX](../models/oath-ring/TSOD_OathRing.fbx) |
| 最新渲染 | [斜俯视](../models/oath-ring/views/hero.png) · [正视](../models/oath-ring/views/front.png) · [侧视](../models/oath-ring/views/side.png) · [俯视](../models/oath-ring/views/top.png) |
| 贴图与验证数据 | [贴图](../models/oath-ring/textures) · [FBX 检查](../models/oath-ring/mesh-check.json) · [FGX 回读](../models/oath-ring/civ6/fgx-check.json) |

## 游戏源码与安装

沿用星舰圣殿的源资产目录、XLP、`.Art.xml` 和 SDK 构建链。奇观走 `WonderMovie` 和 `TileBase`，星舰圣殿走 `Unit`。正式构建直接读取 [src 工程](../src/TSODSilverEmpire.civ6proj)。

1. [WonderMovie.artdef](../src/ArtDefs/WonderMovie.artdef) 中的建筑类型指向 [TSOD_OathRingMovie.xlp](../src/XLPs/TSOD_OathRingMovie.xlp)。`TSOD_OathRingMovie.ast` 的主模型是水池，通过根节点挂载 `TSOD_OathRingTile`，其余主体由 `TileBase` 提供。`.ast`、`.geo/.fgx`、`.mtl`、`.tex/.dds` 分别在 `src/Assets`、`Geometries`、`Materials`、`Textures`。
2. [Buildings.artdef](../src/ArtDefs/Buildings.artdef) 指向 [StrategicView.artdef](../src/ArtDefs/StrategicView.artdef) 的施工、完工、掠夺条目。[TSOD_OathRingStrategic.xlp](../src/XLPs/TSOD_OathRingStrategic.xlp) 有完工和施工的可见、已探索四张精灵，掠夺条目复用完工精灵。
3. [TSODSilverEmpire.Art.xml](../src/TSODSilverEmpire.Art.xml) 登记三套封包。官方构建生成 `.dep` 和 `.modinfo`，由现有 `UpdateArt` 加载。Windows 和 macOS 均有 `TSOD_OathRingMovie.blp`、`landmarks/TSOD_OathRingTile.blp`、`strategicview/TSOD_OathRingStrategic.blp` 和共享纹理。

模组 GUID 为 `ee886c1e-b449-4f75-8fd6-c130914b33d6`。[隔离构建包](../models/oath-ring/staged/Mods/TSODSilverEmpire) 和 [回退备份](../models/oath-ring/staged/backup-before-oath-ring-20261122-233823)（含巨石阵占位版的 `.modinfo`、`.dep`、两份 ArtDef 和新增文件清单）在 `models/`。

石环的源码、资产和三个生成脚本在 Git 里。`models/` 受项目 `.gitignore` 忽略，Blender 源档和核对记录需随工作区另行保留。

## 复现入口

- 仅重新构建游戏包时，从 `src` 运行 `python -B -X utf8 'C:/Users/xegna/.codex/skills/civ6-modding/scripts/make/build_mod.py' TSODSilverEmpire.civ6proj --to <隔离用户目录的绝对路径>`。对输出包运行同一技能里的 `validate_mod.py` 和 `restore_cooked.py <src/ArtDefs> <输出包> --check`。
- 修改网格或贴图时，[oath_ring_textures.py](../tools/oath_ring_textures.py) 生成贴图，[oath_ring_model.py](../tools/oath_ring_model.py) 由 Blender 生成源场景、FBX 与渲染，[oath_ring_civ6.py](../tools/oath_ring_civ6.py) 用 SDK FBX 导入器转换、用 CivNexus6 回读，并写入游戏源码。转换脚本的 `--help` 列出 SDK pantry、导入 DLL 和 CivNexus6 参数。
- 核查路线参照 Civ VI 模组技能 `domains/model3d/tilebase-fbx.md`、`wonder-art-link.md`、`wonder-strategic-sprite.md` 和 `domains/build/cooker/check-staged-output.md`。备份旁的部署脚本只用于从巨石阵占位版迁移。

## 验收证据和下一步

- FBX 回读和 FGX 逐三角面对照通过，UV 匹配，法线最大角误差低于 0.04°。SDK 构建、安装清单、ArtDef 和包哈希核对通过。
- 实机已看（[test-log](test-log.md) 第十四轮）：施工占位、完工模型、完工弹窗、掠夺态（读档后仍在）、修复、迷雾下的 3D 模型和战略视图精灵，都正常。第二十六轮发现迷雾战略视图里石环太淡，精灵源图已加描边、改赭色阶，待烘焙复看。玩法：建成外交胜利点 +2、同盟点数增速、随城易手见同一记录的 T17。
- 当前为静态 WonderMovie，没有专属施工动画或运镜。
- 剩下的只有外形：在 Blender 里再看一遍，没有明确想改的地方就定稿（见 [windows-todo](windows-todo.md)）。
