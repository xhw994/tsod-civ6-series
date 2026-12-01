# 琥珀 3D 模型：交接说明

> `docs/` 和模型工作文件都不进 git（只有 `models/amber/tools/` 里的脚本进）。这些文件只存在这台机器上。

## 现状

- **用户 11-27 判定这版模型做失败，不进版本 3 成品；11-29 定暂时搁置。** 下面记录的是它的制作和导出方法。

- 单位：`UNIT_TSOD_SCOUT_AMBER`。单人（没有侦察兵的狗），缩放 1.1，用侦察兵的移动和战斗，待机用传教士的 IdleA–D。
- 重做的模型在分支 `wip/amber`（`7aa8f62`），Windows 工作区的 `src/` 里留着同样的未提交改动；`mainline` 和 Windows 游戏 `Mods` 里的包不带它。11-27 在 Linux 盒子上进游戏看过（`test-log.md` H 组）。
- 22,447 三角面、26,534 顶点，43 根骨骼有权重；颜色贴图 1024，光泽和金属度 512，法线 / AO / 染色遮罩是纯色小图。
- 单位播放的 24 段动作是她自己的副本（`src/Animations/TSOD_CE_Amber_*`），带她的关节位置。
- `wip/amber` 不并进 `mainline`。
- 上一版模型（减面网格，认定不像人）的工程文件备份在 `models/amber/backup-smart-weight-src/`：按里面的相对路径复制回仓库根，删掉 `src/Animations`，重新构建即回到那一版。

## 模型

工作文件 `models/amber/body-v2/`，双击 `打开新身体.cmd`，空格键播放“关节弯曲测试”。打开时骨架是隐藏的，大纲里点 `RIG-Amber-Scout` 的眼睛图标显示。顶栏场景名写着当前关节值（`上臂27 前臂23 肩±12.5 髋7.0`）。

- **身体**：游戏自带女性身体（SDK `BaseFemale_body_Full_01`）的拓扑和权重，细分后套成琥珀的身形。1,754 个四边面。
- **头**：Tripo 的头，三角网。脚本清掉后颈的头发碎片；原头部是带着围巾生成的，下唇以下和下颌两侧切掉（`trim_jaw`），下巴和下颌底面是新建几何（`add_chin`），颜色取下唇下方肤色，贴图在接缝处过渡（`blend_chin`）。下巴线在 `amber_texture.JAW`。导入时带的自定义法线要删掉，焊点和切割后它会把嘴唇压出坑。开光照看，下唇下面有一道几何接缝。
- **衣物**（`tools/amber_outfit.py`，40 件）：缠颈围巾和前后垂角、破边后摆、三道腰带、六个腰包、三支药瓶、匕首、左护肩、手套翻口、靴口、左护膝、大腿绑带和吊带、鞋跟。前面不做垂布（用户不要）。
- **贴图**（`tools/amber_texture.py`）：一张图集，头在右上，躯干和手臂左上，腿左下，衣物右下；颜色从原高模按位置取。裸露的右上臂和大腿是统一肤色；短裤、细绑带、靴口、围巾圈是纯色或画上去的；后摆的黑皮高光和皱褶画在颜色里。
- 对比图：`body-v2/衣物对比.png`、`下巴对比.png`、`手臂对比.png`、`游戏姿势.png`。

## 关节

- 肩宽：`--shoulder 0.152 1.305`（游戏原位 ±19.3 厘米、高 1.268 米）。
- 肩关节在身体里的位置：`--joint 0.125 -0.022 1.33`。
- 髋关节前移到骨盆前后正中：`--hip -0.07`（游戏原位 -0.032）。下腹另有 25 个点分到大腿权重（`follow_thighs`），否则抬腿时下腹像一道檐。
- 手臂和手按日漫比例缩短：`--arms 0.844 0.80 0.82`，上臂 26.6、前臂 22.5、手约 15.7 厘米。
- 肘关节还偏在手臂后外侧约 2 厘米。

## 重建和导出

Blender 是 5.3（`D:\Games\Steam\steamapps\common\Blender\blender.exe`），在 `models/amber` 下跑。

| 步 | 命令 | 做什么 |
|---|---|---|
| 1 | `blender --background amber-working.blend --python tools/rebuild_body.py -- civ6/_local/Scout_Root.cn6 civ6/_local/BaseFemale_body_Full_01.cn6 smart-weight/amber-scout-rig.blend body-v2 --shoulder 0.152 1.305 --joint 0.125 -0.022 1.33 --hip -0.07 --arms 0.844 0.80 0.82` | 身体、头、衣物、骨架 |
| 2 | `python tools/shift_animations.py "<SDK pantry>" body-v2` | 动作副本改关节位置，写到 `body-v2/anim/` |
| 3 | `blender --background body-v2/amber-body.blend --python tools/amber_texture.py -- smart-seam/amber-smart-albedo.png body-v2` | 排 UV、画图集。第 1 步之后必须重跑 |
| 4 | `blender --background body-v2/amber-body.blend --python tools/export_mesh.py -- civ6/_local/Scout_Root.cn6 body-v2/game` | 合并成一个蒙皮网格（带新关节的骨架），出光泽和金属度图 |
| 5 | `python tools/export_game.py "<SDK pantry>" body-v2 --apply` | 写 fgx（先 `SetSkeleton.cs` 换骨架，再换网格，读回核对）、geo、贴图、改名动作、`.ast`，复制进 `src/`。不带 `--apply` 只生成到 `body-v2/game/p/` |
| 6 | civ6-modding 的 `build_mod.py src/TSODCecilEmpire.civ6proj --clean` | 烘焙并装进 `Mods` |

- 第 5 步的模型模板是 `smart-weight/civ6/_local/TSOD_CE_Amber.fgx`；`.ast` 以 `src/` 里现有的为底（槽位和动作的对应关系保留，只换动作名）。
- `civ6/_local/BaseFemale_body_Full_01.cn6` 是把 SDK `pantry/Geometries` 里同名 fgx 复制出来后用 `CivNexus6.exe export` 导的。
- `.civ6proj` 里只登记 `Unit_Bins.artdef` 和 `TSOD_CE_Amber.xlp`；`Assets`、`Geometries`、`Materials`、`Textures`、`Animations` 里的原稿**不登记**，登记了会原样打进包。
- `Units.artdef`（单位指向 `TSOD_CE_Amber_Scout`）和 `Art.xml` 已经改好，换模型不用再动。
- 身体的形态键 `Amber source pose` 是同一套拓扑摆成原始高模的姿势，画贴图用。Blender 5.3 的 `shape_key_add` 新建出来的值是 1.0，脚本里要清零。

## 动作带关节位置

侦察兵和传教士的动作把每根骨头在父骨里的位移也写进动画（多数是 `D3Constant32f` 常量曲线，个别前臂是带偏移量的压缩格式），只改模型骨架会被动作拉回原样。`tools/ShiftAnimationBones.cs` 给指定骨头的曲线加偏移，只动这几个数。

- 扭转骨多数动作不写，跟模型骨架走；`.blend` 预览这些采样时要去掉 `Twist` 骨的位移。
- 导出后验证过：在她自己的模型骨架上采样 24 段动作，动画写到的骨头和预览一致；只用导出的 fgx（读回的网格、骨架、权重）和这些动作重放八个姿势，画面和 Blender 里一致。11-27 进游戏看过移动和近战，关节和衣角没有拉飞。

## 看全身动作

双击 `models/amber/viewer/打开琥珀预览.cmd`。看的是游戏拿到的东西：导出的模型文件读回的网格、骨架和权重，进包的颜色贴图，`src/Animations` 里她自己的动作在她骨架上的采样。

- 打开后自动连播；右侧「琥珀」页单独循环某一段，左下角写着动作名和占用的游戏槽位。
- 24 段是单位绑定的全部动作（29 个槽位）；另有 7 段游戏没在用的侦察兵待机和呼吸，用来挑替代姿势。
- 正面、侧面、背面、游戏俯角；平光 / 打光两种着色；“骨架”按钮显示或隐藏骨头；鼠标中键拖动随便转。
- 平光是画进贴图的颜色，打光是 Blender 的材质预览，都不是游戏的渲染。要看引擎里的样子用 SDK 的 Asset Editor 或直接进游戏。
- Blender 5.3 在这台机器上还没存过偏好，开窗时有个欢迎框，点框外空白处即关。

换了模型后重建（在 `models/amber` 下，要先跑过 `export_game.py --apply`）：`blender --background --factory-startup --python tools/viewer.py -- build`。

## 没定的

1. 模型整体不达标（11-27 你判定），重做的方向没定。
2. 待机动作：`Missionary_IdleB` 左臂横伸、`IdleD` 两臂平伸摊掌；`IdleA`、`IdleC` 手臂自然下垂。要换只改 `.ast` 的槽位。

## 目录（`models/amber/`）

| 路径 | 内容 |
|---|---|
| `tools/` | 制作脚本（进 git） |
| `body-v2/` | 现版本：`amber-body.blend`、图集、改过的动作、`game/`（导出中间件）、对比图 |
| `amber-tripo-h31-original.glb`、`amber-working.blend`、`amber-albedo-4k.png` | 原高模和清理后的版本（重建要读） |
| `head-tripo/`、`review/`、`smart-seam/` | 头部来源和头部贴图（重建要读；`review/face-reference-patch.png` 被 blend 引用） |
| `smart-weight/` | 上一版的蒙皮和导出；第 1 步从这里取头，第 5 步从这里取 fgx 模板 |
| `civ6/_local/` | SDK 的侦察兵骨架、动作样本、女性身体底版 |
| `civnexus6/` | 改过的 CivNexus6（源码 + `bin/Release/CivNexus6.exe`） |
| `viewer/` | 全身动作预览和启动器 |
| `pose-tuning/` | 上一版的姿势比较 |
| `backup-smart-weight-src/` | 上一版装进 `src/` 的文件 |

三张参考立绘在素材库 `模组/塞西尔帝国/琥珀3D模型/`。上一版模型的制作脚本（`refine_amber.py`、`assemble_smart_head.py`、`bind_scout.py`、`stage_scout.py`）仍在 `tools/`：现版本还用到其中的头部、骨架读取和贴图写入函数。
