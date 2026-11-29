# WP9-AI-001 Gameplay AI 动作

- 角色与所有者：执行代理，归总调度回收。优先 OMP google-antigravity/gemini-4-argon，可用时改派 Codex 并记录。
- 基线：main@d82ad94c069eb19ae8a31141ccc58bacece1a319。仓库和实际工作目录 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire。候选以增改文件 SHA-256 标记。
- 依赖与资源：读 WP4、WP6、WP7 的现有实现。仅锁本单 Lua 文件。WP9-DATA-001 的原生 SQL AI 偏好与本单独立。
- 必读：docs/master-plan.md §6.1、§6.3、§8.2，docs/impl-plan.md §5 WP7/WP9、§6 T15，docs/ids.md §8，civ6-modding AI/Lua playbook，现有 Watchtower、Commands、StarTemple Lua。
- 目标：审计现有 AI 建塔（Watchtower.AutoBuild 已按原地、合法和邻接存活外国主要文明检查），只在发现与定稿不符且能有证据复现时修。实现 AI 主动坠毁的最小保守策略，确定性地评估目标范围内己方、友方、交战方及中立单位，评估不确定时跳过，禁止扩大半径或改变伤亡。仅控制 AI 白银，使用实证 Gameplay 回合入口，复用 Commands.Crash、现有状态机及实际范围收集逻辑；支持存读档与双事件调用，禁止从 UI 模拟点击。尽量用可验证官方 API，复用行为保持现有命令和玩家玩法兼容。策略阈值用可解释的保守条件，回执交代选择与待实机校准项。
- 写入白名单：src/Scripts/TsoDSE_Commands.lua；若既有建塔有确证问题，可写 src/Scripts/TsoDSE_Watchtower.lua；本单 receipt.md、evidence/。沿用既有桩；若现有桩不覆盖新增 AI 且有明确回归风险，可增 tests/wp9_ai_tests.lua。禁止写其它测试、共享工程、Git index、部署和外部目录。
- 允许操作：官方定义与 Lua 先例只读查询、LuaJIT 静态及既有桩和新增场景验证、输出本单 evidence/。禁止启动实机、改设计、费用操作和联网搜索。
- 退出条件与回执：交 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/WP9-AI-001/receipt.md，逐文件与哈希、决策场景、自测、实机复现条件、依赖/需登记点。记录 skill 的 3rdparty 或宽泛声明以及可从 Lua.log 验证的最小场景。
