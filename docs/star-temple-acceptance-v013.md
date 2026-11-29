# 群星圣殿 v013 验收

2026-11-19。整舰 v012 通过复验。v013 新增两个远景 LOD、三档整舰 GLB 和 Civ6 自定义模型试装包。

## 整舰

v012 的四类部件都通过 Blender 拓扑检查。九个网格对象均为零开边、零非流形边、零退化面。六个引擎使用同一个网格。检测到八处船体和各部件的预期接触，其余部件之间没有三角面交叉。源船体 v02、v012 装配和 raw 文件的哈希均通过复核。本轮新增 Tripo Studio 用量为零。

| 层级 | Tris | 整舰 GLB | 固定机位 |
|---|---:|---|---|
| LOD0 | 12,318 | [下载](../models/star-temple/exports/star-temple-assembly-v013-lod0.glb) | [上视](../models/star-temple/inspection/acceptance-v013/lod0-upper.png) · [底视](../models/star-temple/inspection/acceptance-v013/lod0-bottom.png) |
| LOD1 | 6,990 | [下载](../models/star-temple/exports/star-temple-assembly-v013-lod1.glb) | [上视](../models/star-temple/inspection/acceptance-v013/lod1-upper.png) · [底视](../models/star-temple/inspection/acceptance-v013/lod1-bottom.png) |
| LOD2 | 2,398 | [下载](../models/star-temple/exports/star-temple-assembly-v013-lod2.glb) | [上视](../models/star-temple/inspection/acceptance-v013/lod2-upper.png) · [底视](../models/star-temple/inspection/acceptance-v013/lod2-bottom.png) |

[v013 Blender 工程](../models/star-temple/blender/star-temple-assembly-wip-v013.blend) 默认显示 LOD0。三档 GLB 都内嵌贴图，并由另一个无头作业重新导入，核对九个实例、四份网格、面数和包围盒。最大尺寸坐标偏差约 `3e-8`。减面时对花园中会产生重复面的局部区域做了保护。LOD2 因此高于约 2,000 tris 的早期目标，近处能看到花园边缘和引擎外圈的折线，适用于远景。见 [装配数据](../models/star-temple/inspection/acceptance-v013/assembly-audit.json) 和 [GLB 回读](../models/star-temple/inspection/acceptance-v013/glb-roundtrip.json)。

## Civ6 试装包

从 Expansion2 SDK 的 GDR 几何读出骨架，将整舰 12,318 tris 以 100% 权重绑定至 `Root`。四个网格组沿用船体、主殿、花园、引擎各自的材质。单件导出比例以宿主坐标为依据，候选将开阔甲板端朝向宿主 `+X`，舰体长取 420 个宿主模型单位，最低点为 45 个宿主模型单位。朝向、大小和离地高度需要在地图镜头下确认。

通过 CivNexus6 写出并重开 FGX，复核 160 根骨骼的层级和变换、四组材质、三角形索引、根骨权重、法线、切线和 UV。位置最大误差小于 `5e-5` 宿主单位，法线分量最大误差小于 `1e-7`，UV 最大误差小于 `5e-7`。转换使用 [CivNexus6 源码](https://github.com/deliverator23/CivNexus6/tree/fc3ac86c2ef3b02459e101b5930df95e0b68f70d) 的临时副本，修正命令行覆写时对 WinForms 选择列表的依赖。参考 [作者的 CN6 骨骼绑定格式说明](https://forums.civfanatics.com/resources/civnexus6.25987/) 和 SDK 的 GDR `.geo`、`.ast` 与 `Unit_Bins.artdef`。

Windows 和 macOS 的 SDK Cooker 都生成了自定义单位 BLP。`Unit` 库已登记 `units/tsod_star_temple.blp`，烘焙后的单位条目指向独立的 `TSOD_StarTemple_Member`。`restore_cooked.py --check` 为 0 项，候选包结构校验为 0 错误、0 提示。SDK 在打包自带的 GDR 动画时报告部分文件含四个 track group，而对应类型预期一个。Cook 完成，运动及攻击播放仍需实机确认。

[试装包目录](../models/star-temple/inspection/acceptance-v013/civ6/test-package/TSODSilverEmpire) 以当前安装版为基准。包内只有自定义模型所需的三份引用文件变更和两个平台 BLP 新增，玩法文件逐字节一致。Windows 和 macOS 的 Cooker 输出都已生成。文件清单见 [包哈希](../models/star-temple/inspection/acceptance-v013/civ6/test-package-verification.json)；网格读回见 [FGX 数据](../models/star-temple/inspection/acceptance-v013/civ6/fgx-verification.json)。

当前已有 Civ6 会话，试装包留在隔离目录。实机验收需在风云变幻新局载入这一候选，复核出现、选择、移动、转向、攻击和死亡。地图目前使用 LOD0 的试装链，LOD1 和 LOD2 已独立交付，Civ6 中的切换距离及行为仍待验证。
