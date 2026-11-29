# 群星圣殿 F03 主殿建筑组 · v002

2026-10-28（America/Vancouver）。本轮完成 Tripo Studio 实际生成、两候选比较、UV、2K 贴图与 PBR、Blender 接口整理、船体装配预览和独立 GLB 再导入验证。最佳候选为 `candidate-002`，交付版本 `v002`。这是本阶段可交付候选，尚不是 Civ6 游戏资产。

## 文件与预览

- [打包贴图的单件 Blender 工作文件](../models/star-temple/components/palace/blender/star-temple-palace-working-v002.blend)
- [便携单件 GLB](../models/star-temple/components/palace/exports/star-temple-palace-v002.glb)：仅主殿，一个网格对象、一个材质；不含船体、灯或相机。
- [装配检查工程 v003](../models/star-temple/blender/star-temple-assembly-wip-v003.blend)：主殿加只读船体副本，两个网格对象。
- [独立贴图目录](../models/star-temple/components/palace/textures/v002/)；[manifest 与完整费用台账](../models/star-temple/components/palace/manifest.json)。
- [最终独立验证 JSON](../models/star-temple/components/palace/inspection/v002/verification/final-verification.json)；[制作数据](../models/star-temple/components/palace/inspection/v002/production-report.json)。

![装配三分之四视角](../models/star-temple/components/palace/inspection/v002/assembly-material-upper.png)

![单件三分之四视角](../models/star-temple/components/palace/inspection/v002/material-upper.png)

固定机位包含单件材质与中性几何的顶、底、正、侧、三分之四视，以及装配顶、正、侧、三分之四视，均位于 `inspection/v002/`。

## 候选与定向迭代

输入仅为 [F03 单件图](../art/star-temple/star-temple-palace-v1.png)，SHA-256 `18fe4eda40f781c3aa9301a1957724f5b4367f3e844e2dc0b8679c05f3305db6`。整体概念图只用于布局判断，未作为多视图上传。图生界面没有文字提示词输入框，未声称使用了文字负向提示。

| 候选 | Studio 设置与实测 | 选择依据 |
|---|---|---|
| [001](https://studio.tripo3d.ai/workspace/generate/55d7eeda-e3f2-4e2a-a215-1622e98f8029) | Smart Mesh P2.0；Triangle；目标 6,500；数量 1；实测 5,627 tris | 101 个拓扑岛、1,378 条开边，实际接触图仍有 5 个孤立结构片；墙体过度镂空。归档保留，未选用，也未花费贴图预算。 |
| [002](https://studio.tripo3d.ai/workspace/generate/dd2c7f2f-2d6c-4779-9737-65c79101ccff) | HD H3.1；Ultra Mesh Quality 开；AI Complete 关；Texture 关；Generate in Parts 关；Triangle；目标 6,500；实测 6,130 tris | 完整墙体、主塔和四座辅塔、粗曲肋及连通平台；单一闭合连通体，选用。 |

两轮都未运行 Rig、Animation 或独立付费 Retopo。候选 002 达到面数范围，因此未额外减面或细分。Studio 图生页面的可用选项以截图和 manifest 为准。

原始下载、完整接收场景、接收前后对象清单分别位于 [候选 001](../models/star-temple/components/palace/raw/candidate-001/) 和 [候选 002](../models/star-temple/components/palace/raw/candidate-002/)。DCC 曾显示连接但没有真实新增模型对象，因此使用 Studio 正常 GLB 下载再经 DSH 导入；没有另开接收实例，也没有将不存在的 FBX 称为原文件。每次接收前的对象均保留在完整归档中。

## 最终实测与安装接口

| 项目 | 结果 |
|---|---|
| 主殿 LOD0 | **6,130 tris，3,055 顶点**；允许范围 5,000–7,500 |
| 对象 / 材质 / UV | 1 / 1 / 1，`GEO-palace` / `MAT-palace-ivory-green-v002` / `UVMap` |
| 局部 XYZ 尺寸 | `0.460000008 × 0.421511561 × 0.278053284`，船体归一化单位 |
| 变换与原点 | 单件变换为单位矩阵；原点在底部中心；X 宽、Y 深、Z 向上 |
| 网格健康 | 1 个连通体；0 开边、0 非流形边、0 法线不一致边、0 零面积面、0 孤立点、0 松散边；有符号体积为正 |
| 船体加主殿 | **10,535 tris**，不含尚未制作的 F04/F05 |

接口规格保存在 [assembly-spec.json](../models/star-temple/assembly-spec.json)，基于船体实测与参考图作相对尺寸判断，没有套用毫米公差，也没有将 +Y 命名为船头。

单件相对船体安装矩阵为单位旋转、单位缩放，加平移 `(0, 0, 0.1631248207)`。只对新主殿进行统一缩放、底部居中和隐藏安装面整理，船体没有变形。安装面整理将 130 个向下底面顶点投影到同一底平面，最大归一化位移约 0.00533；轮廓、三角数与 UV 不变，修改前快照和试验报告均保留。25 个甲板采样点的底面嵌入范围为 `0.001353607–0.004590496`，没有悬空安装点。所有数字均为相对单位，不表示真实米制尺度。

## UV 与贴图来源

候选 002 的几何原件无 UV，随后实际运行并保存 Studio Smart UV，界面显示利用率约 72.8%。UV 修整、打包及归一化之后的哈希保持为 `b46af5ab1cf06fb588eb9a64a37113a2de071ff30fe1b07cb619af68946492da`，没有移动 UV 岛或换 UV 后沿用旧贴图。

Studio Texture 使用原 F03 图，2K，Remove Lighting 开，Style 为 None。首次导入仅实际存在 BaseColor，因此另运行 PBR，得到真实 BaseColor、Normal、合并 Roughness/Metallic 三张 2048×2048 图片。

| 文件 | 来源与用途 |
|---|---|
| [BaseColor](../models/star-temple/components/palace/textures/v002/palace-basecolor-source.jpg) | Tripo 原始 packed JPEG 字节，保留不改 |
| [Normal](../models/star-temple/components/palace/textures/v002/palace-normal-source.jpg) | Tripo 原始 packed JPEG 字节，保留不改；最终法线强度 0.18 |
| [RM](../models/star-temple/components/palace/textures/v002/palace-rm-v002.png) | Blender 从原 Tripo RM 派生的材质修正，G=Roughness、B=Metallic |
| [Roughness](../models/star-temple/components/palace/textures/v002/palace-roughness-v002.png) / [Metallic](../models/star-temple/components/palace/textures/v002/palace-metallic-v002.png) | 从 v002 RM 拆出的独立通道，方便后续转换 |

v001 保留了原 PBR 表现，但白色建筑反射过亮、法线起伏过强。v002 只调整材质：Roughness=`clip(0.68 + 0.25 × (source−0.5), 0.56, 0.78)`，Metallic=`clip(source×0.25, 0, 0.25)`，Normal 强度 0.18。几何、UV 和 BaseColor 不变，原始 PBR 仍在 raw 与 `textures/v001/`，派生图没有冒称 Tripo 原图。

| 原 PBR v001 | 材质修正 v002 |
|---|---|
| ![v001](../models/star-temple/components/palace/inspection/v001/material-upper.png) | ![v002](../models/star-temple/components/palace/inspection/v002/material-upper.png) |

## 独立验证

最终验证使用全新 headless Blender 进程，先重开 v002 `.blend`，再导入 GLB，复核实际节点连接、贴图分辨率、打包状态、对象数、方向、变换和三角数，并使用相同机位渲染。Base Color、Roughness、Metallic、Normal 四个 Principled 输入均连接到真实图片，GLB 内嵌三张 2K 图片，无外部依赖、相机、动画、骨架或重复模型。

GLB 再导入的 6 条原始边界边来自 2 个重合导出角点的 UV/硬法线分裂，不是新增孔洞。只在未保存的诊断副本中以 `1e-7` 相对单位合并这些重合边界角点，几何审计为 0 开边、0 非流形边、单一连通体；实际 GLB 法线和 UV 接缝未修改。导出前后形状哈希一致，尺寸各轴误差小于 `1e-6`。

| 重新打开工作文件 | GLB 再导入 |
|---|---|
| ![blend](../models/star-temple/components/palace/inspection/v002/verification/blend-reopen-upper.png) | ![glb](../models/star-temple/components/palace/inspection/v002/verification/glb-reimport-upper.png) |

船体 v02 SHA-256 仍为 `d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c`。原船体 4,405 tris、49 条已知局部开边均原样保留，没有重生、修洞、重贴图或覆盖。

| 交付 | SHA-256 |
|---|---|
| 工作 v002 `.blend` | `56581c88425e1bc105c7816daa498138c934c83f49b81adae0782df9406d9411` |
| 单件 v002 `.glb` | `68b853aa54f3a3b07a9626e8fefd60e725fda26e6af95f38f0840c43f4ff1169` |
| 装配 v003 `.blend` | `230dc604fb24c286bd21d0ef6e126f40f965e704c5ca940f6767a655bdd04648` |

## Studio credits 台账

| 操作 | 费用 | 余额 |
|---|---:|---:|
| 初始可见余额 | — | 3,050 |
| 候选 001 P2.0 几何 | 100 | 2,950 |
| 候选 002 H3.1 几何 | 30 | 2,920 |
| Smart UV | 20 | 2,900 |
| 2K Texture | 10 | 2,890 |
| PBR | 5 | **2,885** |
| **合计** | **165** | — |

本组件预算已用：几何 **2/3**、贴图 **1/2**、其它付费后处理 **2/2**。没有充值、购买、独立 API、付费 Rig 或 LOD。仍允许一次几何和一次贴图，但本轮已达交付条件，停止付费循环。每项费用和余额均取自操作前后可见界面，证据在 `inspection/preflight/`；后处理子任务 ID 未在界面公开，manifest 记录模型 ID、页面和可见状态，不编造 ID。

## 保留限制与续跑

- 当前是策略地图尺度候选；台阶和局部曲肋比参考图更柔和，非近景建筑硬表面重拓扑成稿。
- 船体与主殿尚未定义真实米制尺度；船头/船尾语义保持未确定。
- 船体自身 49 条已知局部开边属于用户确认的只读成稿，不在本轮修复。
- F04 引擎、F05 花园未在本轮自动继续；装配里的大面积空甲板保留给后续部件。
- 未进行 Civ6 宿主骨架、CN6/FGX、材质转换或实机测试，不宣称已经适配 Civ6。
- 续跑先读 manifest；所有 Studio 任务都已完成，不应因应用重启重新提交同一付费任务。独立验证恢复作业为 `job-mvsuvcz3yho`，其回执和日志均在组件 `jobs/` 内。
