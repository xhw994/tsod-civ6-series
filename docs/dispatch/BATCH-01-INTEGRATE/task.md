# BATCH-01-INTEGRATE 玩法与已定素材批次整合

- 角色与所有者：本批唯一整合代理，调度回收；Codex 原生子代理。
- 基线：main@d82ad94c069eb19ae8a31141ccc58bacece1a319。仓库与实际工作目录 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire。
- 依赖：WP9-DATA-001、WP9-DIALOGUE-001、WP9-AI-001、WP11-MAP-001、WP10-12-ART-001 交回候选、哈希和登记请求，或调度明确将有实证 blocker 的切片留出。本单只整合已交接的功能。
- 资源锁：独占 .civ6proj、.Art.xml、工程生成器、ids.md 与本单 build 输出。实现文件按回执只读，缺陷报调度交原执行者；明确登记类操作可按白名单处理。
- 必读：各执行回执、docs/impl-plan.md §1–3、§6，docs/ids.md、civ6-modding project/build/art/test playbook 与系列技能。保留稳定 Mod GUID / ProjectGuid 及既有 ID。
- 白名单：tools/gen_civ6proj.py、src/TSODSilverEmpire.civ6proj、src/TSODSilverEmpire.Art.xml、src/Icons/TsoDSE_Icons_Aliases.sql、docs/ids.md、本单 evidence/、receipt.md。若对白回执确证需要 LeaderQuotes 数据且执行单未落盘，可仅增 src/Core/TsoDSE_Leader_Pedia.sql。build 只写本单 evidence/build/ 和 MSBuild 产生的本项目忽略输出；如需要调整其它实现文件先回调度。禁止实际 Mods 部署、游戏启动、Git index 写入和费用操作。
- 目标：把 WP9 前端/宗教单独开关及正确动作、议程与文本、AI Lua、地图 ArtDef、国徽与中性领袖资产登记到生成器及工程。照实际官方/已验证先例核对负载顺序、XP2 条件、可选宗教的开/关、同库动作和重复 LOC/图标。维护真实 ArtDef 消费者、XLP、原版 art dependency、DDS/TEX/资产条目。清掉与真正图集冲突的临时别名。项目由生成器可重建。
- 自测与退出：用 civ6-modding scripts/make/build_mod.py <src/TSODSilverEmpire.civ6proj> --to <本单 evidence/build> 生成隔离包。读实际 cooker 输出，核对可达资源、真实 BLP/dep/ArtDef 和可复现 manifest；单列未消除的 warnings 或 runtime 引用。对实际候选做 validate_mod、loc_audit、modifier_lint --ruleset xp2、lua_lint、LuaJIT 桩、SQL 副本。缓存绝对目录 C:/Users/xegna/AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Cache/。宗教启/停配置 SQL 及 InGame criterion 分别验证，db_load_test 直接回放时不能代替 criteria 实机。必要时按 --skip 验证关闭。实际候选通过再交独立 QA。
- 回执与产物：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/BATCH-01-INTEGRATE/receipt.md。记录工程生成命令、候选绝对路径、manifest SHA-256 与文件清单 SHA-256、Mod GUID、项目基线、构建及离线结果、排除切片及原因、发布前和集中实机剩余验收项。
