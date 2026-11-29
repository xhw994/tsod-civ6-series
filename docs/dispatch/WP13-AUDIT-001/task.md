# WP13-AUDIT-001 系列共存静态预检

- 角色：只读兼容盘点，由总调度回收。后端与所有者由派工记录。
- 基线：main@d82ad94c069eb19ae8a31141ccc58bacece1a319，项目 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire。只对未变化的兼容行为给结论，记录其它未冻结候选细节。
- 依赖：已存在的三个系列仓库与已安装版本；仓库和安装版以 manifest/文件哈希区别。无共享写锁。
- 必读：docs/impl-plan.md WP13/T14、docs/master-plan.md §8.4、docs/notes-wp7-wp4.md、系列 skill、civ6-modding compatibility/ui。查看真实实际 Mods/Workshop、现有项目 Lua/SQL 与同系列本机文件，找已证实的冲突。
- 最短范围：塞西尔区划替换的硬编码玩家范围、提丰的 UnitPanel 路径和共享通知/自定义宗教槽、梦境之城宗主条件、可莉与 BuilderLagFix 的 UnitPanel。静态能判定的写清因果、触发条件、文件行和最小修法；运行时链待同场集中验收。避免改变旧 mod、双向数值和第三方素材依赖。
- 白名单：只写 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/WP13-AUDIT-001/receipt.md。只读检查，不启动游戏、不修改代码、部署、git 或其它工作单。
- 退出：按已确认冲突、风险、未测试分类，给最短 T14 测序与受影响同一候选版本；需要实现时交调度另派。
