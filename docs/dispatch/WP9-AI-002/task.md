# WP9-AI-002 收敛 AI 坠毁策略

- 执行代理：OMP `google-antigravity/gemini-4-argon`，由调度登记。仓库及工作目录 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire。
- 输入：main@d82ad94c069eb19ae8a31141ccc58bacece1a319 和已交回 WP9-AI-001；当前 Commands.lua SHA-256 23EDA676DE8854C023772A4F70AA1F9EB6657DA203A17A7DCE60C86438F2A832。前单已结束，可以独占本单写入白名单。读原回执、QA 反馈、impl-plan WP7/WP9/T15、master §8.2、ids.md 及 civ6-modding Lua/AI 路由。
- 目标：按原定稿，AI 白银只在确定有足够收益的合法主动坠毁窗口才复用 Commands.Crash。收敛此前 400 多行到围绕现有状态、半径、伤亡枚举、回合入口的最小可维护实现。避免在判定安全时强依赖 Gameplay 未证实的友好/宗主/蛮族查询。己方与明确交战的主要文明有不同作用；朋友、中立、非主要或不确定阵营统统阻止，确知同队不参与伤亡计分。阈值用保守且可复现的最少条件，记录决策；删除仅为测试而暴露的新入口和重复诊断状态。保留手动坠毁的规则、异步移除/旧存档事务行为及原有战吼逻辑，除非发现直接影响本改动的可复现问题并反馈调度。不要改 AI 建塔。
- QA 已复现两个风险：双向 IsAtWarWith 不一致时 OR 合并会把目标错误视为敌人，只在双方明确返回 true 时计入。两位镜像白银的战吼错峰到期，旧 ClearWarcryEverywhere 会误清另一位仍有效的战吼；修为只清理战吼当前无效的单位持有者，保留清理其他文明俘获单位的行为。处理这两处，避免改动其它手动流程。
- 测试：复用现有四套桩，裁剪 WP9 单测到针对 AI 好时机、友军/不确定风险、AI 与人类隔离、重复回合/旧存档、镜像白银错峰战吼的必要回归。使用已证实官方的 API，并列出需要实机验证的窄声明。离线完整通过才交整合。优先落可运行改动和回执，再补可选核对。
- 白名单：src/Scripts/TsoDSE_Commands.lua、tests/wp9_ai_tests.lua、此单 receipt.md、evidence/。不改共享工程、Git、游戏、部署或其它文件。
- 回执：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/WP9-AI-002/receipt.md。实际变化、取舍、缺陷复现、哈希、离线命令、通过数和实机步骤。
