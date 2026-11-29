# BATCH-01-QA 同一候选集中验收

- 状态：Codex `/root/batch_qa` 对同一候选完成独立离线验收。包已部署并复算哈希，实机待桌面空闲。独立验收代理与执行和整合分开。
- 仓库与工作目录：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire；基线 main@d82ad94c069eb19ae8a31141ccc58bacece1a319。正式包在 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/BATCH-01-INTEGRATE/evidence/build/Mods/TSODSilverEmpire。manifest SHA-256 `d9d2da2b22147ef4b321d25ff4b885acef7bbbd26c107d393d05fb2f3e52dc78`，65 文件 `candidate.sha256` 本身的 SHA-256 `66373f7140ebc12b663583dab12ce2978cd7629afd743c5c96800623b29dc9fa`。
- 资源锁：先核对独占的 Civ6 会话、实际 Mods 部署槽和日志。按 [部署回执](../BATCH-01-DEPLOY/receipt.md) 核对已部署包的 manifest 和文件清单。当前桌面有其他游戏时保留现场。
- 必读：docs/impl-plan.md §6、docs/ids.md、docs/test-log.md、I0-QA-001 的旧候选步骤和所有本批执行回执。Civ6 skill 的 test、lua、art、build；若进入桌面则按 Windows computer-use 技能。
- 独立离线：检查真实 modinfo（GUID、动作、筛选、前后端、包和资源文件），重复关键静态、SQL 副本和 LuaJIT 桩测试。双模组共享图标或硬编码兼容问题以已安装版本和被测候选为准。
- 同一候选实机顺序：白银单开 GS（选人、开局、过回合、读档）；中立建塔真实按钮链；地图地貌/保护区/监视塔/圣殿/奇观资源；新局对比宗教开与关（配置、Applying Component、宗教池/百科/颜色/图标）；对手为贝尔塞提娅时的议程、对白与外交立绘；再按 T01–T13、T16–T17 跑可获得场景，最后 T14 同开与 T15 AI/多人。实机每场记版本、组合、存档、操作、截图和同步日志。不同配置可用多场新局，保持候选身份一致。
- 技能条目取证：读取实际日期日志，按条目与行为逐条绑定，保留未覆盖的范围。重点核对 unit-panel-button（白银用 UnitCommandTypes.EXECUTE_SCRIPT，若只验证此变体，不能顺带升级使用 PlayerOperations 的原卡）、criteria-silent-skip（只验证合法 criteria 的开/关，未声明 ID 是另一条命题）、virtual-building（账本各次授予/撤销及其产出、读档和征服行为分项），以及执行回执标出的其它证据点。每条准备 YYYY-MM-DD 日志名、精确行号、短摘录、候选、规则集和复现步骤。
- 写入白名单：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/BATCH-01-QA/receipt.md、evidence/。实机产生正常测试存档和日志；构建由整合代理，部署须在绑定候选后明确指定，源文件和技能由其他工作单处理。
- 退出条件：各实际执行项独立给通过/失败/未测/阻塞，区分离线与实机；失败送回执行代理。回执标出能新增或提升为 verified-ingame 的窄声明及证据，未测的保留原证据等级。
