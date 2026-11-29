# 白银帝国 · 进度与派工顺序

更新于 2026-11-09。本地 `main@1ce608ce3e772f146e026b38c5badcd4c7aff8f3` 已合并首批玩法补全和美术接入，冻结包通过独立离线验收并已部署。实机待桌面空闲后用同一候选集中验证。整舰 v012 有 Blender 和 GLB 证据，本批群星圣殿使用官方地图占位。

## 证据

| 层级 | 本轮核对 | 证据范围 |
|---|---|---|
| 源码与部署 | Git 已跟踪文件无修改。部署 65 个文件与独立验收候选逐一匹配，manifest SHA-256 为 `d9d2da2b22147ef4b321d25ff4b885acef7bbbd26c107d393d05fb2f3e52dc78`，Mod GUID 保持 `ee886c1e-b449-4f75-8fd6-c130914b33d6` | [整合回执](dispatch/BATCH-01-INTEGRATE/receipt.md)、[部署与回退回执](dispatch/BATCH-01-DEPLOY/receipt.md) |
| 结构与资源 | 实产 7 ArtDef、6 BLP、4 共享纹理，两个 UpdateArt 同指实际 .dep。四项静态检查 0 错误，候选 209 个 LOC tag 中英齐备，Lua 联机提示留给 T15 验证 | [独立验收回执](dispatch/BATCH-01-QA/receipt.md) |
| 数据库副本 | 同一包的宗教开、关路径在风云变幻 `DebugGameplay.sqlite` 副本均 0 语句错误、0 新增外键违例。前端配置、颜色和图标分库重放通过 | [SQL 开启](dispatch/BATCH-01-QA/evidence/sql-on.log) 与 [SQL 关闭](dispatch/BATCH-01-QA/evidence/sql-off.log) |
| LuaJIT 桩 | 五套 80/74/104/28/28，共 314 通过、0 失败。12 条独立风险断言通过，覆盖双向敌对、镜像白银错峰战吼、旧档与新档同回合重载 | [独立风险探针](dispatch/BATCH-01-QA/evidence/wp9-risk-probe.lua.log) |
| Civ6 实机 | 桌面仍有其他游戏，Civ6 尚未启动。现有五份 10-29 旧日志仅用作对照 | T01–T17 实机待测，沿用 [同候选验收单](dispatch/BATCH-01-QA/task.md) |
| Blender 资产 | 装配 v012 为 12,318 tris。四类部件有独立重开与 GLB 检查记录。本轮核对了文件存在性及船体 v02 的源哈希 | [v012 修整报告](star-temple-finish-v001.md)、[装配工程](../models/star-temple/blender/star-temple-assembly-wip-v012.blend)、[验证 JSON](../models/star-temple/inspection/finish-v001/verification.json) |

本机另有 80 个未跟踪的 `tools/` 脚本。工程生成器 `tools/gen_civ6proj.py` 已跟踪。`docs/`、`art/`、`models/` 由本机保管。派到新工作树或 OMP 时要显式交代这些文件的读取位置和可写范围。

## 工作包

| 包 | 当前状态 | 下一步 |
|---|---|---|
| WP0 工程与原型 | 工程登记和部署就绪。P0 的引擎假设仍需验证 | 先做单开冒烟与命令桥探针，登记每个场景的构建和证据 |
| WP1 文明与领袖 | 文明、领袖、配色、前端与中英文本已登记。源码采用 20 个城名和 22 个市民名 | 新局确认选人界面、前端文案、文明归属。城名与市民名沿用 11-04 用户决定，实际名单见 [names.md §2](names.md) 和 [ids.md §7](ids.md) |
| WP2 文明能力 | SQL 与开局遗产 Lua 已实现，通过离线复查 | T01–T02 验证遗产只发一次、圣地相邻和职业道德 |
| WP3 先祖林地 | 区域 SQL 与林地登记 Lua 已实现，通过离线复查 | T03–T05 验证重叠、跨城、地块变化和读档 |
| WP4 监视塔 | 改良、建塔规则与塔登记已实现，通过离线复查 | T06–T07 先看按钮及命令进 Gameplay，再测开放边界、次数、视野和升级 |
| WP5 账本 | 载体、结算 Lua 与来源面板已实现，通过离线复查 | T08–T09 核对外交支持余额、游客压力、撤载体和迁都 |
| WP6 群星圣殿 | 三档能力、改造项目和唯一性状态已实现，通过离线复查 | T10、T12 测生成落点、强度、买卖/量产旁路和终结事件。需要时由 WP11 提供可识别地图占位 |
| WP7 同步命令和战吼 | Actions UI、同步请求、坠毁和战吼 Lua 已实现，通过离线复查 | T06、T11–T12、T16。优先证明 `EXECUTE_SCRIPT` 真正到 Gameplay，再测伤亡和到期 |
| WP8 静谧花园 | 项目、显示建筑和全国一次收据已实现，通过离线复查 | T12–T13 测两条合法解锁路径、双城排队、捕城和读档 |
| WP9 宗教、议程和文本 | 已接入可选阿莫恩宗教、公开议程、原生 AI 偏好、AI 坠毁、双语对白与百科。离线通过 | 实机验宗教开关、外交与 AI。高文专用问候等能按对手领袖分派的证据 |
| WP10 图标和历史时刻 | 国徽、头像、忠诚度贴图与 9 个内容图标（圣殿单位与肖像、先祖林地、两个项目、花园建筑、监视塔、坠毁动作、誓约石环）已 cook，登记在 `Icons/TsoDSE_Icons_Content.sql`（`c5155f6`）。宗教图标与历史时刻仍暂借原版 | 集中验收游戏显示；余下 8 张（⑪⑫⑬⑮–⑲）见 [icon-prompts.md](icon-prompts.md)，由用户生成 |
| WP11 地图模型 | 先祖林地、监视塔、群星圣殿和誓约石环有官方占位，已 cook | 实机验地图与战略视图，v012 待美术确认、可用 CN6/FGX 工具与宿主绑定 |
| WP12 领袖和场景 | 中性立绘、载入背景（借用图）、外交背景（精灵圆桌议会大厅）已 cook，微笑资产在证据目录 | 实机验载入与外交，静态微笑切换待引擎证据 |
| WP13 系列兼容 | 已装版本通过静态预检，未发现需要白银先改的冲突 | 白银单开通过后做 T14，含可莉和 BuilderLagFix 对照 |
| WP14 验收与发布 | 首次构建部署和本轮离线复查已有。实机回归、联机、平衡、发布准备待办 | 分阶段收据，按 [验收矩阵](impl-plan.md#62-必测用例) 关闭，发布由用户决定 |
| WP15 誓约石环 | SQL 和文本已实现，通过离线复查 | T17 验证外交胜利点、联盟点数和占领后的归属 |

实机要区分设计和当前实现。建塔耗尽本回合移动力、塔视野 2/圣殿视野 3、战吼到期计法、圣殿解散与落点规则均是实现阶段记录的取值。发现问题先对照原规则并复现，再向用户呈报确实需要定夺的差异。详见 [11-05 困难包记录](test-log.md)。

## 当前派工顺序

11-08 调度调整。先并行做功能，再用同一候选跑 I0 冒烟及分批回归。11-09 已完成第一批隔离构建和独立离线验收。

| 工作单 | 所有者 | 交付 |
|---|---|---|
| [WP9-DATA-001](dispatch/WP9-DATA-001/receipt.md) | Codex `/root/inventory` | 可选自然之神信仰、公开议程、原生 AI 偏好已交回，离线通过 |
| [WP9-DIALOGUE-001](dispatch/WP9-DIALOGUE-001/receipt.md) | OMP `google-antigravity/gemini-4-argon`，`01a1be88-a567-7151-883d-37c3fbabf895`，Codex `/root/inventory` 续跑 | 双语对白、引语与百科已交回，离线通过 |
| [WP9-AI-001](dispatch/WP9-AI-001/receipt.md) | OMP `google-antigravity/gemini-4-argon`，`01a1be89-f05c-74aa-a9d4-02d1067605e3` | AI 坠毁初版、现有 AI 建塔核对已交回，独立验收发现缺陷 |
| [WP9-AI-002](dispatch/WP9-AI-002/receipt.md) | OMP `google-antigravity/gemini-4-argon`，`01a1bf63-98c7-7759-a8a8-a5e803728794` 到时退出；Codex `/root/inventory` 接替 | 收敛坠毁策略，修正外交不一致和多白银战吼，独立离线通过 |
| [WP11-MAP-001](dispatch/WP11-MAP-001/receipt.md) | Codex `/root/i0_qa` | 地图 ArtDef 和圣殿宿主占位已交回，隔离烘焙通过 |
| [WP10-12-ART-001](dispatch/WP10-12-ART-001/receipt.md) | Codex `/root/art_2d` | 国徽、中性立绘、选人/载入/外交与忠诚度资产已交回，隔离烘焙通过 |
| [WP13-AUDIT-001](dispatch/WP13-AUDIT-001/receipt.md) | Codex `/root/inventory` | 静态预检已交回，按现有轻量 UI 保留 T14 对照 |
| [BATCH-01-INTEGRATE](dispatch/BATCH-01-INTEGRATE/receipt.md) | Codex `/root/integrate` | 候选已构建和冻结 |
| [BATCH-01-QA](dispatch/BATCH-01-QA/receipt.md) | Codex `/root/batch_qa` | 同一候选独立离线通过，实机待桌面空闲 |
| [BATCH-01-DEPLOY](dispatch/BATCH-01-DEPLOY/receipt.md) | Codex `/root/integrate` | 新包 65 文件已复验，旧包 33 文件已备份 |

接手盘点见 [INV-001](dispatch/INV-001/receipt.md)，已部署旧候选的桌面预检见 [I0-QA-001](dispatch/I0-QA-001/receipt.md)。受限宿主的 OMP 原生组件缓存启动失败，本机权限下已确认两个 Antigravity 会话正常运行。

1. **I0 白银单开实机**。独立 QA 先绑定现有部署 manifest、源码基线与日志。用风云变幻＋所需 DLC 新开白银，记录能否选人、开局和结束回合。接着记录塔按钮→Gameplay→地块变化，必要时缩小到命令桥探针。若由用户操作，交付最短步骤，收到反馈后立即派代理读日志。
2. **本批新增功能实机**。用同一候选的不同风云变幻新局对照宗教开关，核对议程、对白、国徽、中性立绘、忠诚度和四类地图占位。后续整舰接入从 v012 继续，见 [模型交接](handoff-star-temple-modeling.md)。
3. **I1/I2 分批实机**。先验证林地/遗产/账本，再完成塔网/圣殿/花园/战吼/奇观。每批在同一候选上完成实现、整合和独立验收，按 T01–T13、T16–T17 回填。
4. **兼容与发布准备**。待单开通过，再派 T14/T15 和平衡对照。将仍待测的场景、可选项及打包证据交给发布准备代理。

派工入口见 [总调度 session prompt](session-orchestrator-prompt.txt)。工作包定义留在 [impl-plan.md](impl-plan.md)，本页只记当前状态、证据层级和优先级。每次有新构建或实机回执时更新对应条目，过程证据追加到 [test-log.md](test-log.md)。
