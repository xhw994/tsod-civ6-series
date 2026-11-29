# I0-QA-001 白银单开冒烟与建塔命令桥

- 工作包及用例：I0 / WP0 / WP1 / WP4 / WP7。只覆盖 T06 的中立地最小链，另记其余 T06 场景未测。
- 角色与所有者：独立验收代理，调度负责回收。后端为 Codex 原生子代理（继承调度模型）。OMP CLI 原生组件缓存启动失败，且本单需 Windows 游戏界面。首轮按明确步骤复验，出现引擎问题时交回调度另派排错。
- 仓库与工作目录：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire。
- 基线：main@d82ad94c069eb19ae8a31141ccc58bacece1a319。部署目录为 C:/Users/xegna/Documents/My Games/Sid Meier's Civilization VI/Mods/TSODSilverEmpire，TSODSilverEmpire.modinfo 的 SHA-256 为 C4CA5E34A6E8B03A153B1A250C1FE034458BE5C4AA911A374DC1E5A7C3A16CCF，GUID ee886c1e-b449-4f75-8fd6-c130914b33d6，Mod version 1。
- 依赖与锁：INV-001 的候选核对、可用 Civ6 桌面和所需 DLC、空闲游戏会话。接单后独占 Civ6 启动、会话及日志，记录测试前日志时间和实际启用组合。无写入 Mods 锁。
- 必读：docs/impl-plan.md §1、§5 WP0/WP4/WP7、§6；docs/notes-wp7-wp4.md §实机步骤；docs/ids.md；docs/master-plan.md §6.3；civ6-modding 的 test、lua playbook。
- 目标与操作：先用 git rev-parse HEAD、Get-FileHash -Algorithm SHA256 核对实际候选。选择风云变幻，启用迭起兴衰和越南与忽必烈包，社区模组只启用白银。新建单人局，确认能选择贝尔塞提娅、进入地图并结束一回合。记录游戏版本、语言、DLC、启用模组、存档和截图。
- 命令链：选白银侦察兵，观察“建造监视塔”按钮。普通开局如无侦察兵就训练一支。移到合法中立空地且保有行动力，点击按钮。按按钮可见、请求到 Gameplay、物理塔生成、次数消耗四项分别记录证据。通过要求为塔出现在点击地块，Gameplay 日志对应同次成功及塔代次，建塔机会耗尽。仅用 FireTuner 调用 TryBuild 不可代替按钮链。
- 同场证据：从 C:/Users/xegna/AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Logs/ 收集 Database.log、Modding.log、Lua.log、UserInterface.log、ArtDef.log 和相关日志，以时间、测试顺序和 GUID 关联。用 rg -n 'TsoDSE|TSOD_SILVER|ee886c1e|Error' 查日志，引用具体行。若已有运行中的他局、候选或 DLC 不匹配、游戏无法启动，保留现场并明确标阻塞。分别给出通过、失败、未测或阻塞。
- 允许的操作：用现有游戏与部署启动单人测试和产生正常存档/日志。写入白名单只含 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/I0-QA-001/receipt.md 及该单 evidence/ 下的测试证据。不改源码、安装、构建、部署、兼容模组或费用。
- 预期产物和回执：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/I0-QA-001/receipt.md。每项给候选身份、具体操作、预期与实际、日志/存档/截图绝对路径。保留或恢复测试前已有的模组启用状态。
