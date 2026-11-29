# BATCH-01-QA 独立验收回执

2026-11-09（America/Vancouver），Codex 原生独立验收代理 `/root/batch_qa`。冻结候选离线通过。实机因桌面仍有游戏而阻塞，所有实机项目标未测。

## 实际候选

- 候选目录 `C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/BATCH-01-INTEGRATE/evidence/build/Mods/TSODSilverEmpire`，白银 GUID `ee886c1e-b449-4f75-8fd6-c130914b33d6`，mod version 1。工作树基线 `d82ad94c069eb19ae8a31141ccc58bacece1a319`。
- `TSODSilverEmpire.modinfo` SHA-256 `d9d2da2b22147ef4b321d25ff4b885acef7bbbd26c107d393d05fb2f3e52dc78`。整合回执的 65 项 `candidate.sha256` 清单 SHA-256 `66373f7140ebc12b663583dab12ce2978cd7629afd743c5c96800623b29dc9fa`，逐项复算均匹配。
- 包内 `TSODSilverEmpire.dep` SHA-256 `c6988d0ec384253f2fea93af88bdb0b918e179f05e29e81f4396b2ac0c0c120b`，`Scripts/TsoDSE_Commands.lua` SHA-256 `6ef651af3a26af8be24c6314f72e79577855865cd5b31cb3d247fc8636f926ee`，`ArtDefs/Districts.artdef` SHA-256 `327c343920f48cffb06597b2b279dd61b7d2b14e5aa69a7b962df5f19fc4398f`，末项与恢复源文件字节一致。

## 独立离线结果

| 范围 | 结果 | 证据 |
| --- | --- | --- |
| 文件、动作和资产 | 通过。64 条 manifest 文件登记全部存在，独立验证两端 `UpdateArt` 同指实际 `.dep`，7 个 ArtDef 消费者已配对，Windows 和 MacOS 各 3 个 BLP 与 2 个共享贴图在位。宗教 3 个局内动作各自独立受同一开关限制，前端配置和文字不受其限制。国徽与头像两端加载，没有旧别名重复。 | [包核对脚本](evidence/verify_candidate.py)、[结果](evidence/package-check.log)、[逐项哈希](evidence/frozen-inventory-check.log) |
| 静态检查 | 通过。`validate_mod` 0 错误，20 项间接引用为参考信息。`loc_audit` 209 个 LOC，英语与简中各 209。`modifier_lint --ruleset xp2` 0 错误，2 条使用原版友谊/谴责友邦需求集的提示，回放无外键违例。`lua_lint` 0 错误，26 条联机提示，实机 T15 留测。 | [manifest](evidence/validate_mod.log)、[LOC](evidence/loc_audit.log)、[修正](evidence/modifier_lint.log)、[Lua](evidence/lua_lint.log) |
| SQL 分库与模拟开关 | 通过。对 10-29 XP2 Gameplay 缓存的两份副本分别回放全部局内数据与 `--skip TsoDSE_AmornReligion`，两份 0 语句错误、0 新外键违例。宗教、类型、创建时刻分别开 1 / 关 0，两组议程与领袖引语均在。前端配置副本有一项 GS 高级设置布尔参数，默认开启。按官方 ColorManager/IconManager schema 复核前端与局内两组，开时出现白银宗教颜色与 Custom 8 别名，关时两者均无。国徽及头像共 21 个图集行、2 个图标定义。首次使用沙箱默认临时路径时工具写入被拒，指定 QA 证据目录后重跑成功。 | [开启副本](evidence/sql-on.log)、[关闭副本](evidence/sql-off.log)、[分库检查](evidence/sql-layers.log)、[复验脚本](evidence/verify_sql_layers.py) |
| 冻结包 LuaJIT 回归 | 通过。测试根目录中的 `src/Scripts` 和 `src/UI` 来自冻结包。五套桩分别 80、74、104、28、28，共 314 项通过、0 失败。 | [基础](evidence/run_tests.lua.log)、[WP6/WP8](evidence/wp6_wp8_tests.lua.log)、[WP7/WP4](evidence/wp7_wp4_tests.lua.log)、[WP7 UI](evidence/wp7_ui_tests.lua.log)、[WP9 AI](evidence/wp9_ai_tests.lua.log) |
| 独立 AI 风险复验 | 通过，12 项。两位 AI 白银用回合钩子分别坠毁，先到期者保留另一位的有效战吼，并清掉非白银持有者的残留。单向战况矛盾时盟友、圣殿均存活。确定交战正例只删除三支敌军和圣殿各一次。新档、缺日期属性的旧档同回合重载保留事务标记，后者下一回合解锁。原初版复现中的三项缺陷在此冻结包消失。 | [探针](evidence/wp9-risk-probe.lua)、[结果](evidence/wp9-risk-probe.lua.log) |

数据库副本里的开关组由 manifest 动作筛选模拟。实际开局设置界面、criteria 引擎选择和 Lua 钩子的到达时序仍需实机证据。分库图标检查只为官方 Custom 8 加载了对应原版目标，既有别名所指其他原版图标按原位保留，完整游戏 UI 解析留实机。

## 实机与技能证据

- 只读 `sky.list_windows()` 复查仍看到 Phantom Blade Zero 的运行窗口，未见 Civ6 窗口。按工作单保留该桌面，未激活、未启动 Civ6。验收代理未改部署。
- 2026-11-09 00:36（America/Vancouver），[部署回执](../BATCH-01-DEPLOY/receipt.md) 已确认实际包 65 文件与冻结候选逐哈希一致。部署后再次只读枚举，Phantom Blade Zero 仍在运行，未见 Civ6。I0 实机阻塞维持，未操作桌面。
- 白银单开冒烟、真实单位面板建塔、地图与领袖显示、宗教开关、外交和议程、T01–T17 均未进游戏。已附 [同候选实机顺序与证据粒度](evidence/acceptance-matrix.md)。同一候选后续验证重点为真实 UI→Gameplay 按钮链、合法开关的应用或略过、账本载体的实际生命周期以及 AI 战吼与事务的引擎回合。
- 本批暂无带日期的游戏日志支持新增或提升 `verified-ingame`。现有 cooker 实证与离线数据保持各自证据等级。
