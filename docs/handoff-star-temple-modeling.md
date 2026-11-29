# 群星圣殿 3D 交接

更新于 2026-11-26。范围是单位 `UNIT_TSOD_SILVER_STAR_TEMPLE` 的地图模型。当前版本是 v018（v017 外形，整体抬高 120 宿主单位），源码、游戏包和本地安装一致。

## 当前版本

- 外形：连续内凹侧舷，象牙白甲板，舰艏两组柏树花坛和低拱廊，主殿两侧窄绿化带。主殿和尾部静谧花园是独立部件，六台引擎共用一个网格。
- 面数：

| 层级 | 总 tris | 去向 |
|---|---:|---|
| LOD0 | 14,512 | 游戏包使用。船体组 5,236、主殿 4,388、引擎 2,952、花园 1,936 |
| LOD1 | 7,968 | 仅 GLB |
| LOD2 | 2,734 | 仅 GLB |

- 材质：四组（Hull、Garden、Palace、Engine），各有 BaseColor、Normal、Metalness、Gloss。Hull 组把 Blender 色块烘成 4×4 调色板贴图，其余三组沿用部件的 2K 贴图。
- 宿主：Expansion2 的 GDR 骨架，160 根骨骼，网格 100% 绑到 `Root`。舰长 420 宿主单位，模型最低点 165（这就是离地高度），开阔甲板端朝宿主 `+X`。
- v017 的美术定稿没有用户确认记录。

| 交付物 | 路径 |
|---|---|
| 可编辑工程 | [v017 装配](../models/star-temple/blender/star-temple-assembly-wip-v017.blend) |
| 三档 GLB（贴图内嵌） | [LOD0](../models/star-temple/redesign-v01/assembly-v017/star-temple-redesign-v017-lod0.glb) · [LOD1](../models/star-temple/redesign-v01/assembly-v017/star-temple-redesign-v017-lod1.glb) · [LOD2](../models/star-temple/redesign-v01/assembly-v017/star-temple-redesign-v017-lod2.glb) |
| 固定机位渲染 | [斜俯视](../models/star-temple/redesign-v01/assembly-v017/lod0-upper.png) · [俯视](../models/star-temple/redesign-v01/assembly-v017/lod0-top.png) · [侧视](../models/star-temple/redesign-v01/assembly-v017/lod0-side.png) · [底视](../models/star-temple/redesign-v01/assembly-v017/lod0-bottom.png) |
| 核对数据 | [装配审计](../models/star-temple/redesign-v01/assembly-v017/assembly-audit.json) · [GLB 回读](../models/star-temple/redesign-v01/assembly-v017/glb-roundtrip.json) · [FGX 回读](../models/star-temple/redesign-v01/assembly-v017/civ6/fgx-verification.json) |
| 本版新部件的来源 | [Tripo 收到件](../models/star-temple/redesign-v01/tripo-received) · [前庭植栽](../models/star-temple/redesign-v01/forecourt-planting-v01) · [参考图与提示词](../art/star-temple/base-redesign-v01) |

## 游戏源码与安装

| 内容 | 位置 |
|---|---|
| 网格 | `src/Geometries/TSOD_StarTemple.geo`、`.fgx` |
| 资产与材质 | `src/Assets/TSOD_StarTemple.ast`、`src/Materials/StarTemple_*.mtl`、`src/Textures/StarTemple_*` |
| 封包 | [TSOD_StarTemple.xlp](../src/XLPs/TSOD_StarTemple.xlp)，包名 `units/tsod_star_temple`，在 [Art.xml](../src/TSODSilverEmpire.Art.xml) 的 `Unit` 库登记 |
| 单位表现 | [Units.artdef](../src/ArtDefs/Units.artdef) |
| 玩法与文本 | `src/Core/TsoDSE_StarTemple.sql`、`src/Scripts/TsoDSE_StarTemple.lua`、`src/Texts/TsoDSE_Text_StarTemple.sql` |

- `Units.artdef` 里自定义成员是 `TSOD_StarTemple_Member`，移动类型和战斗用官方 `GDR` / `GDR_Combat`。调大小改这里的 `Scale`（单位条目 0.75，另有 0.9 和 1.0 两处），不用重做模型。
- 离地高度在网格里：`tools/star_temple_civ6_export.py` 的 `HOVER`。ArtDef 的 `FlyingHeight` 对陆地单位没有作用（实机改到 200 位置不变）；带自定义移动类型时，远程攻击后模型停在原格之外，直到下一次移动。
- 以上源文件已提交。`Art.xml` 里还登记着誓约石环的封包，见 [誓约石环交接](handoff-oath-ring.md)。
- 本地模组 `C:\Users\xegna\Documents\My Games\Sid Meier's Civilization VI\Mods\TSODSilverEmpire` 是从 `src` 全量构建的 v018。v018 的 CN6、FGX 回读核对和隔离 pantry 在 `models/star-temple/redesign-v01/assembly-v018/civ6`。
- 回退到 v013 的 BLP 和 [安装记录](../models/star-temple/redesign-v01/assembly-v017/civ6/deployment-backups/20261121-015616-731514Z/receipt.json) 在备份目录。
- 模型包引用 `SHARED_DATA` 里的动画和贴图，所以部署用 `src` 全量构建，不单独复制 BLP。游戏运行时不要覆盖 Mods 目录。

## 复现入口

只重建游戏包，在项目根目录运行：

```powershell
python -B -X utf8 "../Civ6 modding/civ6-modding-suite/scripts/make/build_mod.py" src/TSODSilverEmpire.civ6proj --to "<隔离用户目录的绝对路径>"
```

改模型时按下面的链走。脚本在 `tools/`，多数是一次性脚本：输出文件已存在就停止，版本号写在脚本里。出新版本要复制脚本并改版本号与输入工程。

| 步 | 脚本或工具 | 输入到输出 |
|---:|---|---|
| 1 | `star_temple_forecourt_planting.py` | Tripo 前庭件到植栽工程 |
| 2 | `star_temple_redesign_assembly.py` | v012 到 v014 |
| 3 | `star_temple_redesign_deck.py` | v014 到 v015 |
| 4 | `star_temple_redesign_clean.py` | v015 到 v016，重建封闭的船体与前庭平台 |
| 5 | `star_temple_redesign_finish.py` | v016 到 v017 和三档 GLB |
| 6 | `star_temple_verify_assembly_exports.py` | 重新导入三档 GLB 核对 |
| 7 | `star_temple_civ6_export.py` | v017 到 CN6。只认文件名以 `v017` 结尾的工程为本版 |
| 8 | CivNexus6 | `overwrite <fgx> <cn6>` 写入宿主 FGX 的副本，`export <fgx>` 导出回读 CN6 |
| 9 | `star_temple_civ6_probe.py` | 环境变量 `TSOD_STAR_TEMPLE_COOK_DIR` 指向 `assembly-v017/civ6`，核对 FGX 并生成隔离 pantry `probe/` |
| 10 | 复制进 `src` | 取 `probe/` 的 Geometries、Assets、Materials、Textures、XLPs。`Units.artdef` 和 `Art.xml` 保留 `src` 版本 |

转换用的本机输入保存在 [toolchain](../models/star-temple/toolchain)：

- `host/host-gdr.cn6`、`host-gdr.fgx`：GDR 宿主。第 7 步读 `%TEMP%\TSOD-StarTemple-host-v013\host-gdr.cn6`，该目录被清理后从这里复制回去。
- `civnexus6/bin/CivNexus6.exe`：带命令行入口的构建。`cli.patch` 是相对 [上游提交 fc3ac86](https://github.com/deliverator23/CivNexus6/tree/fc3ac86c2ef3b02459e101b5930df95e0b68f70d) 的改动。

建模环境：Blender 5.2.3 LTS（`D:/Games/Steam/steamapps/common/Blender/blender.exe`），DSH × Blender 插件。建模技能是 [blender-modeling](C:/Users/xegna/Documents/Workspace/Blender/dsh-blender-plugin/docs/feedback/skill-v2/SKILL.md)。渲染、烘焙和批量几何走异步作业。

上表的脚本和公共模块 `star_temple_palace_common.py` 在 Git 里。`tools/` 里其余 `star_temple_*.py` 是早期版本脚本，未纳入 Git。`docs/`、`art/`、`models/` 受 `.gitignore` 忽略，换机器或换工作树时要随工作区另行保留。

## 验收状态和下一步

已完成：三档 GLB 重新导入核对；FGX 回读 160 根骨骼、4 组网格、14,512 tris 一致；Windows 和 macOS 烘焙成功。游戏里单位能带自定义模型落地，日志无资源报错。SDK 打包 GDR 自带动画时提示部分文件有四个 track group。

实机已看（近景，2026-11-26）：浮在地面上方，地面有错开的影子；移动一格后高度保持，船头朝移动方向；远程攻击时转向目标，攻击后停在自己格子上。

待实机检查：

1. 死亡动作。
2. 远近镜头下的配色和轮廓，迷雾中的显示。
3. 用户对外形和离地高度的确认。

LOD1、LOD2 没有进游戏包，实机性能或远景有问题时再接入。

## 历史记录

版本演进、各部件生成回执和早期恢复记录见 [历史交接](archive/handoff-star-temple-modeling-history.md)、[v013 验收](star-temple-acceptance-v013.md)、[v012 修整](star-temple-finish-v001.md)、[船体 v02](star-temple-hull-v02.md)、[主殿](star-temple-palace-v002.md)、[引擎](star-temple-engine-v001.md)、[花园](star-temple-garden-v002.md)、[清理](star-temple-cleanup-v003.md)。
