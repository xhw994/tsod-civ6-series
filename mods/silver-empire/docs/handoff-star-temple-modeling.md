# 群星圣殿 3D 交接

范围是单位 `UNIT_TSOD_SILVER_STAR_TEMPLE` 的地图模型、阵亡动画、单位图标和肖像。模型用 P9B Tripo 白石精雕版。

## 外形和游戏网格

- 外形：象牙白甲板和香槟金舷缘，中央塔与金环，尾部花园和八角亭，两舷羽饰，下船体是 Tripo H3.5 重拓的浮雕船腹（四个推进环、龙骨尾鳍）。舰艏是尖艏，朝宿主 `+X`。
- 面数：

| 层级 | 总 tris | 去向 |
|---|---:|---|
| LOD0 | 35,436 | 游戏包使用 |
| LOD1 | 15,943 | 仅 GLB |
| LOD2 | 5,660 | 仅 GLB |

- 游戏网格两组，一组对应一份材质和一套 2K 源贴图：

| 网格与材质 | tris | 顶点 | 内容 | 源贴图前缀 |
|---|---:|---:|---|---|
| `StarTemple_Deck` | 16,151 | 25,182 | 甲板、主殿、花园 | `StarTemple_*` |
| `StarTemple_Keel` | 19,285 | 21,351 | 下船体 | `LowerHull_Tripo_*` |

- 贴图照 GDR 单位材质的规格：BaseColor、Normal、Emissive 是 1024 的 RGBA8，Metalness、Gloss 是 R8，Gloss = 1 - Roughness。发光层只有淡蓝推进环和符文，`Emissive_Minimum_Weight` 取官方 GDR 的 2.0。材质槽位、顺序和各贴图像素格式与官方 `GDR.mtl` 一一对应：`AO`、`TintMask` 用两张 16×16 平贴图（`StarTemple_AO` 全白、`StarTemple_TintMask` 全黑，舰体不染文明色）。
- 宿主：Expansion2 的 GDR 骨架 160 根。两份网格都是刚体，只绑 `GDR_Root`（骨骼 #1），顶点格式照 GDR 的刚体网格 `head_back`：位置、法线、切线、副法线、一套 UV，没有骨骼权重。官方 GDR 材质配这个格式有现成的渲染管线。舰长 420 宿主单位，模型最低点 165（离地高度）。
- 坑：网格只绑一根骨骼却带 GDR 身体的格式（骨骼权重加三套 UV）时，游戏找不到渲染管线，`Renderer.log` 写 `Unable to locate appropriate Pipeline State Object`，模型不画或画成一团淡紫色剪影（test-log 第二十八、二十九轮）。刚体格式由 `tools/star_temple_granny.cs` 的 `rigid` 命令转换，打包脚本自动调用。

## 动画

| 槽位 | 动画 |
|---|---|
| `DEATH_1`、`DEATH_A` | 自带的 `TSOD_StarTemple_Death`，4.667 秒 |
| 其余待机、移动、转向、攻击、受击、跳跃 | 官方 GDR 与 `AircraftCarrier_IdleA` |

- 绑 `GDR_Root` 的理由：绑定的 17 段官方动画里它和 `Root` 完全不动，船体在这些动作里保持悬停原样。`GDR_Death` 真正倾倒的是 `GDR_Hip` 及以下（舰体范围内最大位移约 493 单位、转 90°），但 `GDR_Hip` 在待机里也移动约 117 单位，在 `DEFEND_A` 里移动约 378 单位、转 55°，整舰绑上去会晃坏。
- 阵亡经过：悬停处抖两下，约 0.55 秒起下坠，2.2 秒撞地并弹一次，之后侧倾约 25°、艏部下沉约 8° 停住，慢慢陷进地面 34 单位。不加爆炸特效。
- 动画文件是 `GDR_Death` 的副本，只换 `GDR_Root` 的位移和旋转曲线，只保留 `Root` 这一个 track group。其他骨骼照官方阵亡动作走，没有网格绑在上面。
- 姿态表在 `tools/star_temple_game_pack.py` 的 `STORY`（时间、侧倾、俯仰、偏航、最低点高度、前冲）。

## 游戏源码

| 内容 | 位置 |
|---|---|
| 网格 | `src/Geometries/TSOD_StarTemple.geo`、`.fgx` |
| 阵亡动画 | `src/Animations/TSOD_StarTemple_Death.anm`、`.fgx` |
| 资产与材质 | `src/Assets/TSOD_StarTemple.ast`、`src/Materials/StarTemple_*.mtl`、`src/Textures/StarTemple_*` |
| 封包 | [TSOD_StarTemple.xlp](../src/XLPs/TSOD_StarTemple.xlp)，包名 `units/tsod_star_temple`，在 [Art.xml](../src/TSODSilverEmpire.Art.xml) 的 `Unit` 库登记 |
| 单位表现 | [Units.artdef](../src/ArtDefs/Units.artdef) |
| 图标与肖像 | `src/Textures/ICON_UNIT_TSOD_SILVER_STAR_TEMPLE*`（单位图标含 `_FOW`，肖像 `_PORTRAIT_*`），登记在 `src/Icons/TsoDSE_Icons_Content.sql` |
| 玩法与文本 | `src/Core/TsoDSE_StarTemple.sql`、`src/Scripts/TsoDSE_StarTemple.lua`、`src/Texts/TsoDSE_Text_StarTemple.sql` |

- `src/Animations/` 只靠 cooker 按资产引用读取，不用登记进工程或 Art.xml；烘焙结果在 `Platforms/*/BLPs/SHARED_DATA/ANIMATION_TSOD_StarTemple_Death`。
- `Units.artdef` 里自定义成员是 `TSOD_StarTemple_Member`，移动类型和战斗用官方 `GDR` / `GDR_Combat`。调大小改这里的 `Scale`（单位条目 0.75，另有 0.9 和 1.0 两处），不用重做模型。
- 离地高度做在网格里：`tools/star_temple_game_export.py` 的 `HOVER`。ArtDef 的 `FlyingHeight` 对陆地单位没有作用（实机改到 200 位置不变）；带自定义移动类型时，远程攻击后模型停在原格之外，直到下一次移动。改 `HOVER` 后阵亡动画要重算（重跑打包脚本即可）。
- 模型包引用 `SHARED_DATA` 里的动画和贴图，部署用 `src` 全量构建，不单独复制 BLP。游戏运行时不要覆盖 Mods 目录。
- `Art.xml` 里还登记着誓约石环的封包，见 [誓约石环交接](handoff-oath-ring.md)。

## 复现

只重建游戏包，在项目根目录运行：

```powershell
python -B -X utf8 "../Civ6 modding/civ6-modding-suite/scripts/make/build_mod.py" src/TSODSilverEmpire.civ6proj --to "<隔离用户目录的绝对路径>"
```

从终稿源到游戏文件（Blender 一律无界面 `blender -b`）：

| 步 | 命令 | 输入到输出 |
|---:|---|---|
| 1 | `blender -b <p9b.blend> --python tools/star_temple_game_export.py` | P9B 工程到 `game-p9b/lod/` 三档 GLB、`civ6/star-temple-p9b.cn6` |
| 2 | `python tools/star_temple_game_pack.py` | CivNexus6 写 FGX、补 UV2/UV3、逐面回读核对，生成阵亡动画并核对，写出隔离 pantry `game-p9b/pantry/` |
| 3 | `python tools/star_temple_game_pack.py --cook` | 单独烘焙该 pantry（Windows、macOS、ArtDef）到 `game-p9b/cooked/` |
| 4 | `python tools/star_temple_game_pack.py --install` | 重做第 2 步并把单位文件复制进 `src` |
| 5 | `blender -b --factory-startup --python tools/star_temple_anim_replay.py`，再 `python tools/star_temple_anim_replay.py` | 在回读网格上重放动画、渲染三档 LOD，出接触表 |
| 6 | `blender -b --factory-startup --python tools/star_temple_icons.py`，再 `python tools/star_temple_icons.py --install` | 渲染剪影和肖像源图，存素材库，重写图标 DDS |

- P9B 终稿工程由 `tools/` 里的 `star_temple_retopo10k_finalize.py`、`star_temple_retopo10k_clean_p1.py` 到 `_p4.py`、`_p9b_tripo.py` 依次生成，输出在 `models/star-temple/redesign-v02/` 的同名目录。下船体的 Tripo 收到件是 `retopo10k-clean-p9b-tripo/tripo_lower_hull_h35_retopo10k.glb`。
- 图标源图在素材库 `模组/白银帝国/图标源图/群星圣殿单位图标.png`、`群星圣殿肖像.png`。第 6 步覆盖前，目标名下的另一张图只在第一次改名保留（`-旧版浮岛.png`）。
- 第 2 步用 `tools/star_temple_granny.cs`（脚本自行用 .NET Framework 的 `csc.exe` 编译），`tools/star_temple_game_scene.py` 是第 5、6 步共用的场景代码。
- 转换用的本机输入在 [toolchain](../../../../TSODSilverEmpire/models/star-temple/toolchain)：`host/host-gdr.cn6`、`host-gdr.fgx`（GDR 宿主）；`civnexus6/bin/CivNexus6.exe` 带命令行入口，`cli.patch` 是相对 [上游提交 fc3ac86](https://github.com/deliverator23/CivNexus6/tree/fc3ac86c2ef3b02459e101b5930df95e0b68f70d) 的改动。它写网格时只写 UV1。
- 另需 SDK 与 SDK Assets（动画、材质模板、cooker，路径写在打包脚本头部），建模环境是 `$BLENDER`。
- `art/`、`models/` 受 `.gitignore` 忽略，只在 Windows 工作机，换机器或换工作树时要随工作区另行保留。

## 核对数据和渲染

| 内容 | 位置（`models/star-temple/game-p9b/` 下） |
|---|---|
| FGX 逐面回读（索引、权重、法线、切线、UV、材质组） | `civ6/fgx-verification.json` |
| 阵亡动画回采误差、其余动画下骨骼偏移、最低点高度曲线 | `death/death-verification.json` |
| 阵亡动画重放、其他动画重放、三档 LOD | `renders/replay-death.png`、`renders/replay-other-clips.png`、`renders/lod-levels.png` |
| 单独烘焙日志 | `cooked/cook-*.log` |

终稿源渲染在 `models/star-temple/redesign-v02/retopo10k-clean-p9b-tripo/renders/`。

## 验收状态

离线已核对：三档 GLB 重新导入面数一致；FGX 回读 160 根骨骼、2 组网格、35,436 tris 逐面一致；pantry 单独烘焙和整包构建成功；阵亡动画在回读网格上重放，其余 17 段绑定动画下舰体不动。

游戏里要看（见 [test-log](test-log.md) 记录结果）：

0. 地图上画出模型，`Renderer.log` 没有 `Unable to locate appropriate Pipeline State Object`。
1. 外观：贴图、法线光照、发光强度、地面阴影和大小，近景与远景。
2. 阵亡：真实战斗里击毁圣殿，舰体下坠撞地后消失；对照没有残留悬停。
3. 待机、移动、转向、远程攻击、近战受击时舰体不晃、不漂出格子，攻击和移动时长与之前一致。
4. 单位图标（旗帜、生产列表、百科）、战争迷雾图标和肖像。

LOD1、LOD2 没有进游戏包，实机性能或远景有问题时再接入。

## 历史记录

此前版本的演进、部件生成回执和验收记录在 git 提交 `68d68b4` 的 `docs/` 里（`archive/handoff-star-temple-modeling-history.md`、`star-temple-*.md`、`model-specs.md`）。
