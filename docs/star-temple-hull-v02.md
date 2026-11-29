# 群星圣殿底盘 v02 · 材质精修与开边检查

2026-10-28。当前工作文件：[star-temple-hull-working-v02.blend](../models/star-temple/blender/star-temple-hull-working-v02.blend)，对象 `GEO-hull`。本轮只处理底盘；没有更改玩法、其它 mod 或游戏文件，没有调用付费 API，也没有消耗 Tripo Studio credits。

## 已完成

- 象牙白大面板、三条窄森林绿纵向嵌条、宽横向象牙白分区、少量中尺度板缝。清除了第一版预览中尖窄区域的绿色碎片，并缩短两侧嵌条。
- 下腹改为冷灰银结构与深灰凹区，保留克制的浅色支撑分区。降低了第一版预览过亮的金属反射；没有对壳体细分或整体平滑。
- 复用原 `UVMap`，异步烘焙四张 2048×2048 PNG，全部打包到工作文件：
  - [BaseColor](../models/star-temple/textures/v02/hull-basecolor-v02.png)
  - [Roughness](../models/star-temple/textures/v02/hull-roughness-v02.png)
  - [Metallic](../models/star-temple/textures/v02/hull-metallic-v02.png)
  - [Tangent Normal](../models/star-temple/textures/v02/hull-normal-v02.png)
- 四张图均为本轮 Blender 程序材质烘焙结果；Normal 仅表达浅板缝细节，不能称为找回的 Tripo Normal。原 Tripo 材质与打包 BaseColor 仍保存在文件数据块中。
- 工作对象使用一个材质 `MAT-hull-ivory-silver-v02`。[v02 GLB](../models/star-temple/exports/star-temple-hull-v02.glb) 内嵌三张图：BaseColor、Normal、合并 Metallic/Roughness。
- 原始备份与 v01 逐文件 SHA-256 复核一致。另保留 [修改前 v02 快照](../models/star-temple/inspection/v02/pre-material-v02.blend) 与 [可编辑程序材质源快照](../models/star-temple/inspection/v02/procedural-source-v02.blend)。

## 49 条边界边的定位

在修改材质之前使用只读 bmesh 检查，并以粉红线标出全部边界。以下位置名称是按归一化坐标与检查图作出的形体解释，不表示已确认这些开口是设计所需。

| 区域 | 边数 | XYZ 范围（归一化单位） | 实测拓扑与位置解释 |
|---|---:|---|---|
| 1 | 15 | X −0.3210…−0.2942；Y 0.1589…0.1975；Z 0.0977…0.1714 | 简单闭环；负 X 侧结构肋接缝 |
| 2 | 20 | X 0.2937…0.3274；Y 0.1589…0.1975；Z 0.0962…0.1704 | 有分叉，不能作为单一闭环填面；正 X 侧对应结构肋区域 |
| 3 | 7 | X 0.1189…0.1448；Y 0.4148…0.4333；Z 0.1973…0.2036 | 简单闭环；正 Y 端上缘接头 |
| 4 | 7 | X −0.1462…−0.1262；Y 0.4089…0.4343；Z 0.1973…0.2031 | 简单闭环；正 Y 端另一上缘接头 |

本轮没有焊点、填洞或重算法线，49 条边全部保留。各区域与区域外顶点没有小于 0.002 的邻近点对；区域内部发现的一对近点 1430/1431 距离约 0.000488，但它们已经由一条双面共享边连接，并非应直接焊合的重合缝。没有足够证据把这些区域当作重复顶点问题处理。

详细边索引、顶点坐标、邻面法线与包围盒见 [boundary-inspection.json](../models/star-temple/inspection/v02/boundary-inspection.json)。标注图：[上斜视](../models/star-temple/inspection/v02/boundary-upper.png)、[下斜视](../models/star-temple/inspection/v02/boundary-lower.png)、[顶面](../models/star-temple/inspection/v02/boundary-top.png)、[底面](../models/star-temple/inspection/v02/boundary-bottom.png)。

## 固定机位对照

所有 before/after 使用相同的正交机位、尺寸与双面灯光。临时相机和灯没有保存进工作模型。

| 视角 | 修改前 | v02 |
|---|---|---|
| 顶面 | [before-top](../models/star-temple/inspection/v02/before-top.png) | [after-top](../models/star-temple/inspection/v02/after-top.png) |
| 底面 | [before-bottom](../models/star-temple/inspection/v02/before-bottom.png) | [after-bottom](../models/star-temple/inspection/v02/after-bottom.png) |
| 上斜视 | [before-upper](../models/star-temple/inspection/v02/before-upper.png) | [after-upper](../models/star-temple/inspection/v02/after-upper.png) |
| 下斜视 | [before-lower](../models/star-temple/inspection/v02/before-lower.png) | [after-lower](../models/star-temple/inspection/v02/after-lower.png) |

## 独立验证

[最终验证 JSON](../models/star-temple/inspection/v02/final-verification.json)：重新打开 v02，读取实际节点与 packed 图片，再导入 GLB 复核。

- 2,223 顶点、4,405 tris；尺寸 XYZ `0.659668028 × 0.999511838 × 0.207519531`。
- 几何 SHA-256 仍为 `28030df9eda195591f5ddec2b5e766e09636ba155440b162c1e8a28f581d16f1`；UV 哈希修改前后一致。
- 49 条边界/非流形边；0 孤立顶点、0 松散边、0 零面积面。
- GLB 重新导入为一个网格、一个材质、4,405 tris；各轴尺寸误差小于 `1e-6`。导出时顶点可因 UV/法线分裂，不用导出顶点数代替 tris 预算。
- 保存与导出通过不表示已经水密，也不表示已适配 Civ6。

## 继续制作

下一次几何修整另存 v03。先对侧肋与上缘接头逐区域定义补面方案并看局部前后对照，尤其不能给区域 2 直接套单环填洞。任何新面都需要局部 UV 与贴图处理，不能继续声称 UV 完全未变。

主殿、引擎、花园仍需实际网格。优先在现有 Tripo Studio credits 内生成并经 DCC Bridge 传入，再用 Blender 定义接口、装配、复制引擎、合图与 LOD。先冻结相对尺寸与安装面，避免在底盘现有鼓包上叠加完整引擎。真实米制比例、Civ6 宿主骨架、CN6/FGX 转换与实机检查仍未完成。

## 可复查的本轮工具与作业

脚本位于项目 `tools/star_temple_v02_*.py`，相机工具为 `tools/star_temple_qc.py`。snapshot/material/bake 为带覆盖保护的一次性步骤；不要盲目重跑覆盖新进度。

DSH HTTP `127.0.0.1:9877`；先 `/doctor`、`/who`，使用租约 holder `codex-star-temple-v02`，没有强抢租约。渲染、烘焙和独立验证均走 `/job`，使用 factory startup 与 bootstrap。日志保留于 `models/star-temple/inspection/v02/jobs/`：

| 作业 | 内容 | 结果 |
|---|---|---|
| `job-mvrwvp2gvf7` | 开边定位、源材质/中性/标注检查图 | exit 0 |
| `job-mvrx07qvq66` | 可编辑程序材质与首轮预览 | exit 0 |
| `job-mvrx3dzz0mr` | 材质微调、四通道烘焙、GLB、最终预览 | exit 0 |
| `job-mvrx5p55rt2` | 独立重开、备份哈希与 GLB round trip | exit 0 |
