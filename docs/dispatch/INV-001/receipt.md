# INV-001 只读盘点回执

- 盘点人：Codex 原生子代理 `/root/inventory`，继承调度会话模型。OMP 在调度宿主启动失败后改派。
- 基线与候选：`main@d82ad94c069eb19ae8a31141ccc58bacece1a319`，部署 Mod version 1，GUID `ee886c1e-b449-4f75-8fd6-c130914b33d6`，manifest SHA-256 `C4CA5E34A6E8B03A153B1A250C1FE034458BE5C4AA911A374DC1E5A7C3A16CCF`。

| 项目 | 状态 | 证据 |
|---|---|---|
| 仓库 | 已核对 | `git rev-parse HEAD`、`git status --branch --porcelain --untracked-files=all`、`git worktree list --porcelain`。main 唯一工作树，跟踪文件无修改，80 个未跟踪文件均在 tools/。`git check-ignore -v` 核实 .gitignore 忽略 docs/、art/、models/。 |
| 部署 | 已核对 | `C:/Users/xegna/Documents/My Games/Sid Meier's Civilization VI/Mods/TSODSilverEmpire/TSODSilverEmpire.modinfo`，最后写入 2026-11-05 20:08:17 UTC（13:08 Vancouver）。解析 XML 核对 version/GUID，InGame 无 UpdateArt。部署目录与 src 的 Core、Icons、Scripts、Texts、UI 内容双向比对，32 对 32，`Get-FileHash` 全匹配。 |
| 离线测试 | 历史记录 | 11-08 test-log 记载结构、LOC、XP2 Modifier 通过，Lua 0 错误、26 条联机提示，四套 LuaJIT 桩 286 通过。10-29 XP2 副本回放部署动作的 9 个 Gameplay SQL，0 语句错误、0 新增外键违例。本次只读盘点未重跑。 |
| 实机日志 | 本候选未测 | 实际目录 `C:/Users/xegna/AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Logs`。Database、Modding、Lua、UserInterface、ArtDef 均为 2026-10-29 09:13–09:14 UTC，早于候选部署。`rg -i -c 'TSODSilverEmpire\|ee886c1e-b449-4f75-8fd6-c130914b33d6\|TSOD_SILVER\|TsoDSE\|TSOD_BELSETIA' -g '*.log' <日志目录>` 返回 1，无匹配。最新存档 AutoSave_0005.Civ6Save 为同日 09:06 UTC。 |
| 整舰 | 文件已核对，模型验收记录可追溯 | `C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/models/star-temple/blender/star-temple-assembly-wip-v012.blend` 在位，SHA-256 `A265647773975F56A661433D5BFE2997C108C23AD24B84FB88766E25ADDACFC5`。既有 `inspection/finish-v001/verification.json` 记 v012 12,318 tris、passed=true，四类工作件与单件 GLB 共 8 个文件的 SHA 全匹配报告。船体 v02 SHA-256 `D7CE754B1962EA06B58CCF7BF75ADE4CBFABD64ABF182C9212045A1F6EC7690C` 与既有记录一致。按交接，用户认可 v02 船体，v012 整舰待美术确认。未重开 Blender，未验证游戏资产链。 |
| 2D 源图 | 文件已核对 | `C:/Users/xegna/Documents/Workspace/Civ6 modding/黎明之剑-素材/模组/白银帝国/图标源图/白银国徽.png`、同项目素材库 `加工图/` 中四张贝尔塞提娅平静/微笑 × 透明/油画底、该库 `建筑与造物/正在飞过森林上空的尘世黎明号.jpg` 均在。已定立绘及借用背景来自用户历史决定。仓库 `art/portraits/belsetia-icon-source-v1.png` 也存在。没有运行资产转码或游戏验证。 |
| 工作单与占用 | 本机已核对 | docs/dispatch 当前见本轮 INV-001 与 I0-QA-001，未见历史工作单可续跑。盘点采样时未观察到 CivilizationVI、Blender、OMP 进程。仅据本机可见状态，不推断其他宿主或 Tripo 作业状态。 |

## 差异

- project-status.md 的 WP1 行记 6 个市民名。实际 `src/Core/TsoDSE_Civilization.sql:67–92` 为 22 个（10 男、12 女），与 ids.md §7、test-log.md 11-04 最新用户决定一致。20 个城名在同文件 43–64 行，与用户最后撤回 5 个据点名的记录一致。
- test-log.md 首次部署段落的 `UI.log` 在本机不存在。实际同场 UI 日志名是 `UserInterface.log`。Codex 沙箱将 `%LOCALAPPDATA%` 指到临时虚拟路径，工作单应列出实际日志绝对路径。
- 旧建模交接段落中的 v010/F04/F05 阶段属于历史，当前整舰用 v012。v012 的部件验证不能关闭 WP11 游戏接入。

## I0 最短链

用现有部署，在风云变幻规则集和所需 DLC（迭起兴衰、越南与忽必烈包）下仅开启白银社区模组。选贝尔塞提娅、新开局、结束一回合。没有侦察兵就训练一支，保留行动力走到可建的中立空地，从真实单位面板点击“建造监视塔”。记录按钮、Gameplay 日志 `built a tower at plot N, generation 1`、地块和次数前后。实机前后记录候选哈希、日志时间、游戏版本/规则集/启用模组、存档和截图。无日志对应就逐项记未测或失败，不把其他 T06 分支、读档或兼容算入。依赖空闲 Civ6 会话、可用游戏/DLC 和独立验收，资源锁为游戏会话与同场日志。之后按 I1/I2 回归并转 T14/T15。WP9 文本/宗教、WP10 国徽、WP11 最小宿主、WP12 平静透明立绘各可准备，统一工程登记由整合代理串行处理。

本次操作仅盘点并写入此回执。
