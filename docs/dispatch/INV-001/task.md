# INV-001 接手盘点

- 工作包：跨包状态盘点，给 I0 / WP0 / WP1 / WP4 / WP7 定位候选。
- 角色与所有者：只读盘点代理，调度负责回收。
- 后端与模型：Codex 原生子代理，继承总调度会话模型。OMP 首选 Flash，`omp --help` 在受限宿主因 pi_natives 缓存访问失败退出，改派 Codex。
- 仓库与工作目录：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire。
- 文档基线：main@d82ad94c069eb19ae8a31141ccc58bacece1a319。候选以实际 HEAD、部署 manifest SHA-256 与内容逐文件 SHA-256 比对为准。
- 依赖与资源：只读仓库、部署、Civ6 日志与素材，无独占锁。盘点开始前 docs/dispatch 不存在。
- 必读：docs/session-orchestrator-prompt.txt、README.md、project-status.md、impl-plan.md §4/§6、ids.md、test-log.md 最近条目、assets-needed.md。模型仅定位 v012 和 v02。
- 目标与退出条件：实查 HEAD、已跟踪差异及未跟踪文件，部署 manifest 和内容、最新一批游戏日志的时间与 mod 命中、模型及素材文件和在途工作单。逐项区分当前文件、历史记录、用户确认、推断和无法核实。给出 I0 依赖、优先级、最短测试链及证据位置。
- 验证方式：git rev-parse HEAD、git status --porcelain、Get-FileHash、Get-Item、rg。实际部署路径见进度板，日志路径按 test-log.md 核对；避免把旧日志归给当前部署。
- 写入白名单：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/INV-001/receipt.md，仅记录盘点结果。无源码、资产、构建、部署、游戏启动或费用操作。
- 回执：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/INV-001/receipt.md，逐项状态、证据、差异、建议。
