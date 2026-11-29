# 群星圣殿 · 对照设定图的清理版

2026-10-29（America/Vancouver）。本轮清理新增 Studio credits 为 0，船体源 v02 SHA-256 未变。原始生成网格、旧 UV、材质和各工作版本均保留。

## 选用结果

| 部件 | 修改前 tris | 清理版 tris | 工作文件 |
|---|---:|---:|---|
| 船体 | 4,405 | 3,259 | `models/star-temple/blender/star-temple-hull-working-v03.blend` |
| 主殿 | 6,130 | 4,388 | `models/star-temple/components/palace/blender/star-temple-palace-working-v005.blend` |
| 引擎单件 | 636 | 492 | `models/star-temple/components/engine/blender/star-temple-engine-working-v002.blend` |
| 六引擎装配合计 | 14,351 | 10,599 | `models/star-temple/blender/star-temple-assembly-wip-v009.blend` |

总三角面减少约 26.1%。六个引擎仍共用一份网格与材质。用户后续明确要求进一步降低 poly，因此主殿与引擎选用了低于最初建议范围的版本；并非把初始预算误写为已满足。

## 对照参考做了什么

- 保留主殿中央高塔、四座较低辅塔、连通平台、粗曲肋和浅窗结构，没有重生良好部件。
- 试验多个减面档位；普通减面会增加主殿细长三角形，故未直接选用。最终增加 16 次受约束的局部对角边翻转，保留 UV 接缝；候选曲面偏差 p99 约 0.000599、最大约 0.001367（归一化坐标）。主殿小于 5° 的三角形数从 209 降为 199。
- 对主殿九处近水平的甲板/台阶局部找平，单顶点最大位移约 0.000747。没有全局平滑、细分、焊接或盲目填洞。保留有用的 UV；局部翻边限制 UV 仿射误差不超过 2K 图约 1.5 像素。
- 在实际大转折处设置锐边法线，保留曲面连续性。引擎减面候选的狭长三角形数从 17 降到 3；浅圆舱、三根粗支撑和不透明蓝色圆心保留。
- 船体仅在新副本减面，保留已知的 49 条开边及源模型已有的一处相邻面绕序不一致。没有把这些旧问题冒称已修复；源 v02 完全未写入。

## 验证与限制

`models/star-temple/inspection/cleanup-v003/verification.json` 已通过：新进程独立重开三个单件，再导入各自 GLB；tris、尺寸、材质、packed 贴图符合，尺寸误差小于 1e-6；无零面积面、孤立点；主殿/引擎闭合。装配 8 个网格对象，六引擎共享源网格；除有意与船体嵌合外，无部件间三角面交叉。船体源哈希不变。

清理版仍是生成模型的三角网，未重建成规则建筑四边面；设定图中的细台阶与尖拱在低模中有简化，近景仍能看见部分原始起伏。未宣称适配 Civ6。

每件都有新便携 GLB 和独立源贴图，具体路径与 SHA-256 见同目录 `exports.json`。预览：`verified-upper.png`、`verified-bottom.png`、`palace-upper.png`、`engine-bottom.png` 等。

## F05 接续

根据整体设定，把 +Y 窄而抬高的一端选为本装配的花园端；这不是对飞船绝对船头方向的断言。按实际甲板射线采样冻结候选包络与接口，见 `models/star-temple/assembly-spec.json` 的 F05。

F05 目标 2,000 tris，最多 3 次几何、2 次贴图、2 次其它付费处理。主 Edge 已接通 DCC；提交前先确认设定图上传成功、可见费用和余额，并在 garden manifest 逐笔记录。清理完成不等于 F05 已生成。
