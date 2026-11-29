# 群星圣殿 F04 · 单个反重力引擎 v001

2026-10-29。候选 001 已完成 Studio 几何生成、2K 贴图与 PBR、Blender 定向修整、六件装配，以及全新无头进程的重开和 GLB 再导入验证。本轮候选可交付，未将它标成用户已确认的美术成稿。

## 文件与预览

- [单件工作文件](../models/star-temple/components/engine/blender/star-temple-engine-working-v001.blend)；一个 `GEO-engine`，使用中的四张 2K 图片已打包。
- [便携 GLB](../models/star-temple/components/engine/exports/star-temple-engine-v001.glb)；仅单个引擎，一个材质、三张内嵌图片，无船体、灯或相机。
- [六件装配 v006](../models/star-temple/blender/star-temple-assembly-wip-v006.blend)；沿用只读船体 v02 和默认主殿 v002。
- [独立源图与本地衍生图](../models/star-temple/components/engine/textures/v001/)；[原始 Studio PBR GLB](../models/star-temple/components/engine/raw/candidate-001/pbr001/studio-pbr001.glb)。
- [组件 manifest](../models/star-temple/components/engine/manifest.json)、[生产测量](../models/star-temple/components/engine/inspection/v001/production-report.json)、[独立验证](../models/star-temple/components/engine/inspection/v001/verification.json)。

![交付总览](../models/star-temple/components/engine/inspection/v001/delivery-overview.png)

| 参考 | 最佳单件 |
|---|---|
| ![单件参考](../art/star-temple/star-temple-engine-v1.png) | ![工作版](../models/star-temple/components/engine/inspection/v001/part-upper.png) |

[顶面](../models/star-temple/components/engine/inspection/v001/part-top.png) · [背面安装面](../models/star-temple/components/engine/inspection/v001/part-bottom.png) · [侧面](../models/star-temple/components/engine/inspection/v001/part-side.png) · [中性几何](../models/star-temple/components/engine/inspection/geometry-v001/prepared-top.png)

![六件底视](../models/star-temple/components/engine/inspection/v001/assembly-bottom.png)
![独立重开的下斜视](../models/star-temple/components/engine/inspection/v001/assembly-lower.png)

## 实测与接口

| 项目 | 结果 |
|---|---|
| 单件 | 320 顶点，636 tris，1 材质，1 UV |
| 目标范围 | 500–650 tris；合格 |
| 六件 | 3,816 tris，共用一个源网格和材质 |
| 当前船体 + 主殿 + 六件引擎 | 14,351 tris；F05 尚未制作 |
| 单件 XYZ | 0.159999996 × 0.159999996 × 0.044787515 |
| 单件开边 / 非流形 / 零面积面 / 孤立点 / 松散边 | 全部 0 |
| 连通体与法线 | 单一闭合体，流形边方向一致，有符号体积为正 |
| 零面积 UV 三角形 | 0 |
| 原点与方向 | 背部平面中心为原点；本地 XY 为圆面，+Z 从安装面指向蓝色圆心 |
| 装配方向 | 绕 X 翻转 π，正面朝世界 −Z；已独立核验 |
| 蓝色圆心最小外露间隙 | 0.003999881 个归一化单位 |
| 背面中心嵌入量 | 0.033090836–0.040076205，逐件按实测曲面求得 |
| 引擎之间最小包围盒间隙 | 0.010000004 |

两列三排中心为 X=±0.15，Y=−0.20、−0.03、0.15。各件后壳嵌入已有鼓包，保留圆心外露，避免叠出另一整套舱体；背部与船体的相交列入安装白名单。15 对引擎之间的三角形相交均为 0，六件与主殿均不相交。安装矩阵、逐点射线间隙和接触范围保存在生产与验证 JSON 中。

这些是船体归一化相对单位，未定义真实米制尺寸，也没有套用毫米公差。仍未确认哪一个 Y 端为船头。

## 定向修整与材质

Studio P2.0 首轮为 596 tris，没有 UV。边界追踪得到一个 38 边背盖开口和两处各 4 边的支撑细缝。分别补面增加 40 tris，没有删除原始面或顶点，没有全局焊接或细分。原始接收场景和源 GLB 均保留。

在几何定型后首次展开 UV，再正常上传到 Studio，并启用 `Use Original UV`。返回模型经 636 个三角形逐面对应后恢复到项目原点与朝向；最大位置匹配误差约 0.000003261，使用返回模型实际 UV 配合其贴图。

首轮 2K 图已保留三根粗支撑、灰色凹槽和浅蓝不透明圆心。PBR 返回的三张真实图片是 BaseColor JPEG、Normal JPEG 和合并 Roughness/Metallic PNG，均为 2048×2048；空 Normal 节点没有被当作贴图。原始 PBR 的镜面亮斑和凹凸过强，因此最佳版保留原图，并在 Blender 做如下可复查处理：

- Normal 强度 0.25。
- Roughness 下限 0.62，Metallic 乘以 0.18；从真实 Studio RM 的 G/B 通道生成独立 PNG，未再调用纹理生成。
- Alpha 固定为 1，自发光强度为 0；没有透明能量片、火焰、烟或实体光环。

[原始 PBR 对照](../models/star-temple/components/engine/inspection/pbr001/material-upper.png) · [精修后](../models/star-temple/components/engine/inspection/v001/part-upper.png) · [源图记录](../models/star-temple/components/engine/textures/v001/source/engine-rm-studio.png)

首次装配检查因导入对象沿用四元数旋转模式，Euler 翻面没有生效而被间隙断言拦下。后续显式设为 XYZ 模式，并按每件实际前表面的射线限值计算安装高度；未为此重生几何或消费 credits。失败回执与修正后的测量均已保留。

## Studio credits 台账

| 操作 | 可见费用 | 余额变化 |
|---|---:|---:|
| Smart Mesh P2.0，Triangle，目标 600，数量 1 | 100 | 2,885 → 2,785 |
| 2K Texture，Remove Lighting 开，单件图，Style None | 10 | 2,785 → 2,775 |
| PBR 后处理 | 5 | 2,775 → 2,770 |
| 合计 | **115** | 最后核实余额 **2,770** |

几何 1/3、贴图 1/2、其它付费后处理 1/2；本轮剩余上限为几何 2 次、贴图 1 次、其它付费 1 次，达标后未继续花费。未购买、充值或使用另行计费 API。

几何资产 ID：`9825b045-e6b7-458b-91c0-4488e31f7f50`。整理后上传、贴图与 PBR 所在资产页 ID：`faaa1863-fc74-48c7-92c5-836350f3742d`；网页未提供独立的后处理子任务 ID，manifest 已区分这一点。

本轮只用用户随后明确允许的内置浏览器 DOM 操作 Studio；Blender 始终使用 DSH HTTP/MCP。已尝试安装中的 Tripo Blender DCC Bridge，日志确认收到 Studio 1.1.0 握手后立即断开，未确认原因，也未宣称桥接收到模型。按原提示词允许的回退路径正常导出下载，再通过 DSH 导入。没有向 DCC 端口发送生成命令，也没有在无头进程另开接收服务。

![Studio 导出记录](../models/star-temple/components/engine/inspection/preflight/studio-pbr-completed.jpg)

## 独立验证与限制

新 headless 进程重开单件 .blend，再导入交付 GLB：636 tris、单网格、单材质、3 张内嵌 2K 图，Alpha OPAQUE、Normal scale=0.25，无外部 URI。各轴尺寸最大误差小于 1e−6；原点、变换和朝向一致。GLB 的 UV/法线接缝会拆分顶点，仅在一次性诊断副本上以 1e−8 合并完全同位置点，得到 320 顶点、636 tris、0 开边；未修改交付 GLB。

[同机位 GLB 再导入顶视](../models/star-temple/components/engine/inspection/v001/roundtrip-top.png) · [再导入工作快照](../models/star-temple/components/engine/inspection/v001/roundtrip-import.blend)。装配重开后，六件仍共享一个网格，船体与默认主殿的几何指纹、UV 和源文件均匹配。

船体源文件 SHA-256 仍为 `d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c`。其已知 49 条开边原样保留，不计作本引擎的缺陷。本轮没有处理 F05，没有完成 Civ6 宿主骨架、CN6/FGX 或实机适配。
