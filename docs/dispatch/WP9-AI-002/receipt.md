# WP9-AI-002 执行回执

基线 `main@d82ad94c069eb19ae8a31141ccc58bacece1a319`。OMP 以 `google-antigravity/gemini-4-argon` 启动，`omp-session/2026-11-09T08-18-57-863Z_01a1bf63-98c7-7759-a8a8-a5e803728794.jsonl` 记录 `aborted / Deadline exceeded`。调度确认结束后将白名单交给 Codex。Codex 从基线重建命令模块，复用 AI-001 测试桩，隔离测试通过后回填两文件。未改 Git index、工程、部署或游戏。

| 文件 | 当前 SHA-256 |
|---|---|
| `src/Scripts/TsoDSE_Commands.lua` | `6EF651AF3A26AF8BE24C6314F72E79577855865CD5B31CB3D247FC8636F926EE` |
| `tests/wp9_ai_tests.lua` | `A457C32AF45CE6408A22D9CE1B714D4AD5C394D22CB553B952893FC06389FAF2` |

两份隔离候选在本单 `evidence/codex-fallback/` 中，哈希和主树一致。命令模块相对基线增加 103 行、删除 25 行。

## 改动与取舍

- 两个既有 Gameplay 回合入口调用同一个私有 AI 函数。仅对白银、存活、非人类、持久状态为 ALIVE 且当前记录的圣殿实体仍在图上时评估。决策和执行复用 `CollectVictims` 的同一半径与单位集合，满足条件后直接调用既有 `Commands.Crash`。公开 Commands 接口维持基线，移除 AI-001 为评估和诊断增加的入口。
- 攻击对象必须为存活主要文明、双方有有效且不同的队号、双方 `IsAtWarWith` 均明确为 true。任何己方、同队、和平外方、非主要文明或不确定目标在范围内都阻止 AI 坠毁。确定敌方的非军事单位不计入收益。保守门槛为至少 3 支敌方军事单位且基础战力总和至少 120，沿用 AI-001 的较高门槛，取消战损分支。手动坠毁的范围、伤亡、清除次序及限制沿用基线。
- 战吼到期只清当前无有效战吼的持有者，仍扫描其他文明持有的原受益单位。镜像白银 A 在第 20 回合到期时，B 的第 25 回合有效状态保留。
- `TSOD_SILVER_CRASH_TXN` 保持单位 ID 契约，新增 Player 持久属性 `TSOD_SILVER_CRASH_TXN_TURN` 保存标记回合，供同回合二次事件和存读档保护。旧存档没有该属性时，从已有战吼结束回合扣除同速度的持续回合数推导已完成坠毁的回合。旧标记无实体也无战吼记录时沿用清除行为。清除标记或圣殿移除失败时同时清日期属性。请整合代理在 ids.md 登记新属性，AI 建塔无需登记变更。

## 自测

将项目 `src`、`tests` 复制到工作单目录下的隔离临时目录，仅覆盖这两份候选，再逐套执行。临时目录已清理。回填前核对主树仍是 AI-001 的两份原始 SHA，回填后核对当前哈希。

| 命令 | 通过 | 失败 |
|---|---:|---:|
| `luajit tests/run_tests.lua` | 80 | 0 |
| `luajit tests/wp6_wp8_tests.lua` | 74 | 0 |
| `luajit tests/wp7_wp4_tests.lua` | 104 | 0 |
| `luajit tests/wp7_ui_tests.lua` | 28 | 0 |
| `luajit tests/wp9_ai_tests.lua` | 28 | 0 |

WP9 桩走真实回合入口，覆盖双向战争不一致、缺少外交数据、同队及非主要文明 veto、己方和中立伤亡 veto、低收益、人类和已淘汰玩家不自动行动、手动规则、双回合入口、旧档与新事务清理、半径、花园解锁、镜像白银错峰战吼及俘获单位清理。原 BATCH-01-QA 探针的 `EvaluateCrash` 已退役，其三条场景已通过生产回合入口重测。两个文件 `luajit -bl` 均成功。主树 `lua_lint.py src` 为 0 错误、26 条已有类型的提示。总计 314 通过、0 失败。

## 官方依据与实机待验

- `DLC/VikingsScenario/Scripts/VikingScenario.lua:76–79` 在 Gameplay 查询 `IsMajor` 和 `IsAtWarWith`。`DLC/PiratesScenario/Scripts/PiratesScenario_UnitCommands.lua:399` 在 Gameplay 调 `GetTeam`，`PiratesScenario_StartScript.lua:866` 查询 `IsAlive`，`DLC/AustraliaScenario/Scripts/AustraliaScenario.lua:1198` 查询 `IsHuman`。此候选在普通 GS 同一半径下的军队枚举与状态组合尚无实机证据。
- 保留 `domains/lua/hooks/turn-repeat.md` 与 `domains/lua/bridge/exposed-members.md` 的既有 verified-3rdparty 等级。官方 `DLC/AlexanderScenario/Scripts/AlexanderScenario.lua:247` 有 Gameplay `GameEvents.PlayerTurnStarted`。同回合另一回调在白银 Gameplay 的次序、已保存属性重建和跨脚本终结通知仍由实机查验。
- 同一候选在 GS 放置 AI 白银圣殿与半径内 3 支已交战的骑士，先加入和平外方单位验证阻止，移走后再到 AI 回合验证坠毁。查 `Lua.log` 中仅一条 AI 批准和一条坠毁结果，保留距离 2 对照、花园资格和战吼。另用人类手动坠毁对照，并让两位白银错峰发动、到期及同回合存读档，验证各自战吼不串。多人确定性留 T15。
