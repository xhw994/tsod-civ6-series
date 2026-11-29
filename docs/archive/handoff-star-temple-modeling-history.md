# 群星圣殿3D制作 · 独立会话交接

**2026-11-19 验收更新。** v013 已补齐整舰 GLB 和两档远景 LOD，三档实测 12,318 / 6,990 / 2,398 tris。Civ6 根骨绑定、FGX 回读、Windows/macOS BLP、ArtDef 与隔离试装包通过离线检查。当前运行中的 Civ6 仍使用原部署，试装与实机验收待办。见 [v013 验收报告](star-temple-acceptance-v013.md)。

**当前技术候选为整舰 v012，共 12,318 tris。** 船体 v04 3,042，花园 v003 1,936，主殿 v006 4,388，引擎 v003 492×6。四类部件有 Blender 独立重开和单件 GLB 证据。用户已认可原始船体 v02，整舰 v012 的美术确认和 Civ6 接入待办。见 [修整报告](star-temple-finish-v001.md)。

接手 WP11 从 [v012 装配工程](../models/star-temple/blender/star-temple-assembly-wip-v012.blend) 和对应工作单开始。游戏侧先验宿主与最小占位，再走绑定、CN6/FGX、ArtDef、cook 及实机。底部 §5 是 Blender MCP/DSH 工具说明。整体优先级见 [项目进度板](project-status.md)。

以下为版本历史与接收证据。文中的“当前”指该日期的会话状态。

**最新实物进度（2026-10-30）**：已根据用户要求完成既有部件减面/局部找平，并完成 F05 花园 v002 的 Studio 生成、2K Texture/PBR、接口修整、装配及独立重开/GLB 验证。当前单件 tris：船体清理副本 3,259，主殿 v005 4,388，引擎 v002 492×6，花园 v002 1,832；整舰 v010 合计 **12,431 tris**。F05 用 115 credits，最后核实余额 2,655。当前装配为 `models/star-temple/blender/star-temple-assembly-wip-v010.blend`，详见 [F05 v002 报告](star-temple-garden-v002.md)、[清理报告](star-temple-cleanup-v003.md) 与组件 manifest。船体源 v02 未变；后文旧的“F05 待制作”和旧默认版本属于历史记录。候选尚未由用户作美术定稿确认，也未完成 Civ6 实机适配。

**F04 最新实物进度（2026-10-29）**：单件引擎 v001 已完成 Studio 生成、2K 贴图/PBR、Blender 接口整理、六件装配和独立 GLB 验证。636 tris/件，六件共用网格合计 3,816 tris，当前装配 14,351 tris；累计 115 Studio credits，最后核实余额 2,770。交付与限制见 [F04 v001 报告](star-temple-engine-v001.md) 和组件 manifest。船体 v02 与默认主殿 v002 未改；F05 仍待制作。后文历史记录中 F04 未制作的描述已过时。

**会话结束状态（2026-10-28）**：已按用户要求保存当前 v004 试验文件及线框视图并正常退出 Blender。保存后几何与 UV 指纹仍匹配独立验证结果；新的文件 SHA-256 与退出回执记录在组件 manifest 的 `topology_refinement.saved_session` 和 `jobs/save-quit-state.json`。v002 仍为默认主殿版本，v004 是精简试验；下一部件代理先读本页、manifest 和原部件继续提示词，不重复提交已完成的 Studio 任务。

**F03 拓扑试验（2026-10-28）**：另存了 [v004 轻量化试验报告](archive/star-temple-palace-topology-v004.md)，6,130→5,516 tris、9,195→8,264 编辑边，0 额外 credits，独立导出验证通过。该版仍为不规则三角网，狭长三角形 209→231，所以保留 v002 为默认，不把 v004 自动标为全面更好的拓扑成稿。试验工作文件为 `models/star-temple/components/palace/blender/star-temple-palace-working-v004.blend`，装配副本 v005；原 v002 和船体 v02 均未覆盖。

**F03 续跑入口（2026-10-28）**：主殿候选 002 / v002 已实际完成并验证，见 [制作报告](star-temple-palace-v002.md) 和 [manifest](../models/star-temple/components/palace/manifest.json)。最佳单件为 `components/palace/blender/star-temple-palace-working-v002.blend`，装配为 `blender/star-temple-assembly-wip-v003.blend`，均相对于 `models/star-temple/`。主殿 6,130 tris、单一闭合连通体、三张内嵌 2K 图；船体源 SHA-256 未变。已用 165 Studio credits；几何 2/3、贴图 1/2、其它付费 2/2。不要因重启重复付费任务；F04/F05 未自动继续。候选尚待用户美术确认，不将它标成用户已认可成稿。

2026-10-28。此会话专门接手白银帝国Civ6 mod的3D资产，不重新讨论文明能力、数值或女皇画风。

**原始船体的用户决定（2026-10-28）**。用户确认 [船体 v02](../models/star-temple/blender/star-temple-hull-working-v02.blend) 为成稿与只读基准。F03–F05 首轮生成的参数和回执流程留在 [部件生成历史提示词](archive/continue-tripo-component-prompt.txt)。

**v02完成记录**：对象仍为 `GEO-hull`。已完成象牙白大面板、三条窄绿嵌条、灰银下腹的材质精修；原 UV 与几何完全不变，四张 2K PBR 图已烘焙并打包，v02 GLB 已独立重新导入检查。49 条边界边已定位到四个局部区域，**未修复**，作为已知问题保留。完整记录、预览、坐标、作业日志见 [v02 制作报告](star-temple-hull-v02.md)。raw 与 v01 文件哈希未变。下文 §1–§4 保留 v01 救援历史，其中“当前v01”“下一步做v02”与绿色甲板描述不是当前指令。以后若明确安排船体几何修整，另存 v03。

## 1. 从哪里开始

项目：`C:/Users/xegna/Documents/Workspace/TSODSilverEmpire`

**当前工作工程**：[star-temple-hull-working-v01.blend](../models/star-temple/blender/star-temple-hull-working-v01.blend)。已在用户Blender 5.2.3 LTS的GUI中重新打开，唯一场景对象为`GEO-hull`，位于`COL_Geo`。文件已保存，材质预览能看到白色边框与整块绿色甲板。

**这块大绿面不是最终认可的材质**：最初贴图太碎，后续Tripo简化又走到另一个极端。保留当前网格，在新版本中恢复清楚的中等尺度材质分区。

## 2. 找到和保存了什么

Tripo DCC Bridge日志在`C:/Users/xegna/AppData/Local/Temp/tripo3d_blender_bridge.log`。它记录同一传输ID在01:56:03与01:56:41分别成功导入，原对象名为`futuristic landing pad 3d model`与`.001`。

原始FBX经过临时目录导入后已不在磁盘上；当时工程仍是Unsaved。两份网格和两份打包颜色贴图分别具有相同哈希，并非两个不同候选版本。默认Cube遮住模型且两份模型完全重叠，是找不到/不易看清对象的原因之一。

本次先保存完整原场景，再创建单件工作文件。没有修改顶点、拓扑、UV、材质节点连接或贴图像素；只整理了对象、重命名、修正纹理引用路径和设置视口。不要把本次救援当作已经完成美术精修。

| 文件 | 作用 |
|---|---|
| [raw/tripo-received-scene.blend](../models/star-temple/raw/tripo-received-scene.blend) | 原始收到的完整场景，保留两次导入和默认Cube/Camera/Light；不覆盖 |
| [blender/star-temple-hull-working-v01.blend](../models/star-temple/blender/star-temple-hull-working-v01.blend) | 单模型工作副本，贴图已打包 |
| [raw/hull-received.glb](../models/star-temple/raw/hull-received.glb) | 从收到的网格重新导出的便携GLB，内嵌颜色贴图；不是找回的原始FBX |
| [raw/textures/hull-basecolor-received.jpg](../models/star-temple/raw/textures/hull-basecolor-received.jpg) | 从packed image直接提取的原始JPEG字节，2048×2048 |
| [inspection/received-scene-inventory.json](../models/star-temple/inspection/received-scene-inventory.json) | 清理前场景、对象、图片、几何哈希和包围盒 |
| [inspection/preservation-report.json](../models/star-temple/inspection/preservation-report.json) | 原场景/贴图备份与SHA-256 |
| [inspection/working-copy-report.json](../models/star-temple/inspection/working-copy-report.json) | 工作副本对象、材质节点和尺寸 |
| [inspection/recovery-verification.json](../models/star-temple/inspection/recovery-verification.json) | 异步重开、几何一致性、packed贴图与GLB验证 |
| [inspection/working-viewport.png](../models/star-temple/inspection/working-viewport.png) | 当前材质预览；用于说明收到时的状态 |

工作副本只保留一个`GEO-hull`。被移除的重叠副本和默认物体仍在完整原场景备份里。备份中的两张JPEG哈希相同。

## 3. 实际测量与已知问题

- 顶点：**2,223**；三角面：**4,405**，符合底盘3k–4.5k的初步预算，不必为了凑4,000强行再减面。
- 一套`UVMap`；一个使用中的材质`tripo_mat_8b4dfc2c`；已找到并验证打包的**2K BaseColor**。
- 不能据Tripo/PBR选项声称其余贴图已齐：当前数据里只找到BaseColor图片；虽有Normal Map节点，尚无经验证的独立Normal/Roughness/Metallic图片。
- 包围盒尺寸XYZ约`0.659668 × 0.999512 × 0.207520`，X宽、Y长、Z厚，底部约Z=0。保持导入时归一化单位，**不是已确定的真实米制尺寸**。
- 工作副本几何哈希与收到的网格一致：`28030df9eda195591f5ddec2b5e766e09636ba155440b162c1e8a28f581d16f1`。
- BaseColor原始JPEG哈希：`ee814fccda9b59282c6c472428b4d0cf2f61ca05a0a820f6a8ab75d689680d02`。
- 只读bmesh诊断：**49条边界边/非流形边，0孤立顶点**。尚未修复；先定位是实际孔洞、未焊合接缝或有意开口，不能直接全局填洞/大阈值焊接。恢复/导出验证通过不代表网格已经封闭合格。
- GLB导出经文件结构检查：4,405 tris、1张内嵌图片，无外部纹理依赖。尚未进入Civ6、未验证CN6/FGX/SDK资产链。

## 4. 用户目标与下一步

用户希望**尽量使用Tripo Studio credits**。复杂部件的生成、初始贴图优先Tripo；Blender用于精确材质区划、接口、装配、引擎复制、法线、合图、LOD及宿主骨架适配。API和Studio credits独立，不要因方便就默认改用另行计费API。

先做底盘v02：

1. 确认控制的是上述工作文件，另存新版本，保留raw与v01。
2. 用固定机位取得顶面/底面与中性材质检查图，定位49条边界边并记录。遵循非破坏、改一步看一步；不要重新随机生成整个底盘。
3. 恢复中等尺度配色：甲板以象牙白大面板为主，少数窄深绿纵向嵌条与宽横向白色分区；边框象牙白、少量灰银结构肋；底面冷灰银机械件和深灰凹位。避免上一版密集小面板，也避免整片绿漆/全白无分区。
4. 检查BaseColor本身与材质节点，确定需要重贴图、分配材质或烘焙的范围。UV可用则保留；换UV时需要同步重烘贴图。
5. 修整引擎安装区域时先定义接口，避免圆鼓包上再叠一套完整引擎。不要为修材质去过度平滑/细分整个壳体。
6. 保存v02、数值检查报告及至少顶/底两个可比较预览，再继续其它部件。

底盘参考：[F02壳体图](../art/star-temple/star-temple-hull-v1.png)、[F01整体](../art/star-temple/star-temple-concept-v1.png)。可用的[中等细节Tripo贴图提示词](../art/batch-01/F02-hull-texture-balanced-v1.txt)尚未在用户账号执行，可按实际结果调整。

后续主殿、引擎、花园的概念/部件参考在[首批素材索引](generated-art-2026-10-28.md)。本次仅找到了底盘实际网格，**其它部件目前只有图片**。

预算：[model-specs.md](model-specs.md)：平台4k、主殿组6.5k、引擎600×6、花园2k、其它900，整舰默认17k tris；LOD1约7k、LOD2约2k。固定部件无需Tripo自动rig；之后在Blender按Civ6宿主骨架刚性绑定。

## 5. DSH工具和异步作业：已实测可用

仓库：`C:/Users/xegna/Documents/Workspace/Blender/dsh-blender-plugin`。

先读：

- `AGENTS.md`；`README.zh-CN.md`的§2、§3、§8。
- 本机找到的建模skill：`docs/feedback/skill-v2/SKILL.md`，遵循其非破坏建模、bmesh/data API、固定机位与数值核验原则。这里是现有仓库内的skill副本，不要假设另一个未找到的技能路径。
- `docs/配置参考.md`；需要MCP参数时读`mcp/README.md`。

当前exe：`D:/Games/Steam/steamapps/common/Blender/blender.exe`，版本5.2.3 LTS。DSH配置来自`C:/Users/xegna/.dsh/dsh-blender.config.json`。GUI addon TCP `127.0.0.1:9876`；DSH HTTP `http://127.0.0.1:9877`。Tripo DCC Bridge是另一条资产传输桥，日志里端口60600，**不要把它当作DSH控制端口**。

本会话没有直接注册`blender_rt_*`工具，但通过**文档已有HTTP接口**照样成功控制Blender。普通沙箱访问localhost报套接字权限错误后，使用`exec_command(require_escalated)`经自动审批访问成功；这不是Blender未安装或桥断开。若新会话已经有对应MCP工具，优先直接使用；无需为此重装或修改插件。

实测接口（参数以当前仓库为准）：

```text
GET /doctor                   addon.kind=ok，TCP/ping/bpy往返均通过
GET /who                      写之前检查租约；不要强抢别的会话
GET /frame.png?size=1000       返回Blender视口PNG
POST /lease                   {holder, ttlMs}，不带force
POST /act                     {file:"绝对脚本.py", holder, timeoutMs}，短GUI操作
POST /job                     {op:"start", file:"工程.blend", scriptFile:"脚本.py",
                               outdir:"项目输出目录", engine:"keep", holder,
                               factoryStartup:true, bootstrap:true, timeoutMs:...}
POST /job                     {op:"wait", id:"job-...", timeoutMs:30000}
POST /release                 {holder}
```

渲染、烘焙、批量几何等重活走`blender_rt_job`或`headless(as_job=true)`，按jobId调用wait/collect，保留日志。不要反复status忙轮询，也不要把几分钟的烘焙塞进GUI `/act`。若走HTTP作业，保持bootstrap默认开启；关闭它时现有脚本暂存包装会产生`K is not defined`提示，虽然本次自包含导出脚本仍完成，但没必要在后续重复这个配置。

本次异步作业`job-mvrwdyl1vjl`，退出码0，耗时约2秒。日志在`models/star-temple/inspection/jobs/job-mvrwdyl1vjl/`。当前恢复检查脚本位于项目`tools/`，**不要盲目重跑保存/清理脚本或覆盖received-scene-inventory**；它们是一次性恢复记录，不是通用迭代入口。

几何/UV修改前做文件快照；显示单位未定时，不能把skill中的毫米规则直接当成这艘归一化飞船的实际尺寸。冻结相对尺寸与接口再组装。

## 6. 范围约束

不要改动三个既有mod、游戏源文件或白银玩法定稿。女皇v4已认可，不属于这次3D任务；语音已取消。此次授权是继续这个白银圣殿模型的可逆制作与检查，不包含发布或另行启用付费API。不要把网格导出成功描述成游戏内已生效。
