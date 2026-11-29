# F03 主殿拓扑精简试验 · v004

2026-10-28（America/Vancouver）。应用户要求，对 v002 做局部精简试验。未使用 Tripo、未扣 credits，船体只作只读装配参考。

结论：可以减少约 10% 的三角面和编辑边，材质外观及主要轮廓基本保持；但这是一版轻量化试验，不是规则建筑拓扑。狭长三角面总体没有改善，因此保留 v002 为原默认版本，不自动将最新试验标成全面更好的拓扑成稿。

## 文件

- [v004 单件工作文件](../models/star-temple/components/palace/blender/star-temple-palace-working-v004.blend)
- [v004 GLB](../models/star-temple/components/palace/exports/star-temple-palace-v004.glb)
- [装配检查 v005](../models/star-temple/blender/star-temple-assembly-wip-v005.blend)
- [制作与测量数据](../models/star-temple/components/palace/inspection/v004/production-report.json)
- [独立验证](../models/star-temple/components/palace/inspection/v004/verification/final-verification.json)
- [未覆盖的 v002](../models/star-temple/components/palace/blender/star-temple-palace-working-v002.blend)

## 实测变化

| 项目 | v002 原版 | v004 试验 |
|---|---:|---:|
| 最终三角面 | 6,130 | **5,516**（−614，约 10.0%） |
| 顶点 | 3,055 | 2,748 |
| 编辑边 | 9,195 | **8,264**（−931，约 10.1%） |
| 编辑面 | 6,130 | 5,506（包含 8 个四边面和 1 个 n-gon） |
| 最小角小于 5° 的三角面 | 209 | 231 |
| 开边 / 非流形边 / 零面积面 | 0 / 0 / 0 | 0 / 0 / 0 |

导出三角数由 Blender 实际三角化计算，不用编辑多边形数代替。工作版仍为单一连通网格、一个材质、一套 UV。船体加主殿共 9,921 tris。

| 原版局部线框 | 精简试验局部线框 |
|---|---|
| ![before](../models/star-temple/components/palace/inspection/v004/before-detail-top.png) | ![after](../models/star-temple/components/palace/inspection/v004/after-detail-top.png) |

| 原版完整线框 | 精简试验完整线框 |
|---|---|
| ![before](../models/star-temple/components/palace/inspection/v004/before-wire-upper.png) | ![after](../models/star-temple/components/palace/inspection/v004/after-wire-upper.png) |

## 实际尝试与选择

1. 对近共面的边做两档溶边，限制 UV 仿射误差。保守档只将 6,130 tris 减至 6,064，较强档为 6,036。大部分随机线条存在于非平面表面，单纯溶边收益有限；两档都作为试验保存，没有替换成品。
2. 对 UV 接缝、硬折线和塔尖建立保护权重，实测两种权重方向。全保护一档保留全部 2,778 个标记顶点，只能降至 5,858 tris。另一档降至 5,516 tris，保留的原标记顶点为 2,196 个；不声称它把全部特征点严格锁住。材质固定机位对照基本一致，因此保留为较轻的可审阅候选。
3. 在 5,516-tris 候选上清理少量 UV 连续、近共面的对角线，再对凸四边形区域局部翻边。翻边限制相邻面夹角不大于 3°、法向高度差不大于 0.00015、UV 仿射残差不大于 0.5 个 2K 像素；Z>0.23 的塔尖区域不参与。这一步完成 21 次翻边，不移动顶点，局部改善了三角形形状，但没有消除原网格的整体随机布线。

保留所有中间场景：[溶边和权重试验目录](../models/star-temple/components/palace/inspection/topology-study-v003/)、[v003 轻量化初稿](../models/star-temple/components/palace/blender/star-temple-palace-working-v003.blend)、[翻边记录](../models/star-temple/components/palace/inspection/v004/flip-report.json)。没有全局焊接、填洞、细分或平滑整个模型，也没有重做船体。

## 形状、UV 与材质

相对 v002 的双向表面采样最大距离约 0.001807，99 百分位约 0.000285；均为船体归一化单位，不是米。最大值约为主殿宽度的 0.39%，99 百分位约为 0.062%。这些是表面采样误差，不能解释成所有原顶点都未移动。

使用原来的 2K 图集和材质。修改器传递每个面角的 UV 数据，翻边时保留原四个角的 UV，并限制插值残差；没有重新展开或重排 UV 岛。因为面与 loop 数量变化，**UV 哈希不再等同 v002**，不能声称 UV 完全未改变。没有重新生成或烘焙贴图，源图仍在 `textures/v002/` 并打包进本版本。固定机位检查没有发现明显新增接缝或大块颜色错位。

![精简后的材质预览](../models/star-temple/components/palace/inspection/v004/material-upper.png)

![装配预览](../models/star-temple/components/palace/inspection/v004/assembly-material-upper.png)

## 验证与限制

独立无头作业重开 v004、重新导入 GLB，复核实际三角数、形状、尺寸、三个真实内嵌 2K 图片、四个材质通道连接、Normal 强度 0.18、安装接触和重复对象。导出角点的 UV/法线分裂与真实几何孔洞分开检查，工作文件及 GLB 几何均闭合。原 v002 和船体 v02 的 SHA-256 作为只读基准核对。

本轮主要减少几何密度。原始图生网格的歪斜台阶、局部皱褶和随机三角布局仍在；狭长三角形由 209 增至 231，因此不以较低 tris 作为“拓扑全面变干净”的证据。若下一步要求整齐、便于继续手工修改的建筑布线，需要按墙面、台阶和曲肋做局部重拓扑，再进行材质转移或烘焙。

额外 credits：**0**。此前 F03 累计仍为 165；最后可见余额记录仍为 2,885。本轮没有提交新 Studio 任务，F04/F05 与 Civ6 适配范围均未改变。
