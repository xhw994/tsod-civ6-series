# civ6-mcp 审计：吸收什么，不要什么

对象：[`lmwilki/civ6-mcp`](https://github.com/lmwilki/civ6-mcp) 1.1.11（提交 `b7b07ea`，MIT）。issue #90，前置实测在 #88。
决定：不挂 MCP。有用的部分做成脚本，代理需要时才调用。

## 1. 结论

`src/civ_mcp/` 约 2.8 万行，对做 mod 有用的不到十分之一。它是为让代理下完一整局写的：策略建议、战报叙述、跑分、自动重启占了大部分。

| 吸收 | 来源 | 怎么吸收 |
|---|---|---|
| 按协议信号结束等待，不靠静默超时 | `tuner_client.py`、`connection.py` | 改套件已有的 `tuner_client.py`，不另写客户端 |
| 一次连接里跑多条命令 | `connection.py` | 同上 |
| 列出全部阻塞回合的通知 | `lua/notifications.py` `build_end_turn_blocking_query` | 新脚本的查询 |
| 发一次请求，然后只问 GameCore 等回合前进 | `end_turn.py` 第 1–2 阶段 | 新脚本。用 `UI.HasSentTurnComplete()` 判断请求是否已接受 |
| 外交会话和待处理交易只报告，不强行关闭 | `end_turn.py`、`game_lifecycle.py` `dismiss_popup` | 新脚本 |
| 总览、单位、城市的查询 | `lua/overview.py`、`units.py`、`cities.py` | 只留 mod 验收会看的字段，重写成短 Lua |
| 结束状态检查（胜负、出局、回合上限） | `lua/overview.py` `build_gameover_check_gamecore` | 并进过回合的返回结果 |

## 2. 不要的部分

| 模块 | 行数 | 理由 |
|---|---|---|
| `server.py` | 3093 | MCP 外壳，76 个工具定义，挂上约 1.2 万 token |
| `game_launcher.py` | 2514 | 启动、杀进程、找窗口、点击、OCR，按 macOS、Windows 和 Linux 原生版写。Proton 下 `pgrep -f Civ6` 会匹配到无关进程，`pkill -x Civ6` 杀不到 `CivilizationVI_`，窗口也找不到。盒子已有 `devbox_start.sh` 和 #89 的 `start_game` / `stop_game` |
| `game_lifecycle.py` 的存读档 | — | `load_save` 停在「继续游戏」画面。#89 的 `rt_save` / `rt_load` 已处理，不重做 |
| `game_lifecycle.py` 的 `execute_lua` | — | `context` 只认 `ingame` 和数字，其他值**不报错，在 GameCore 里跑**。现有 `tuner_client.py` 遇到不认识的状态名会报错退出，保持这样 |
| `connection.py` 断线后自动重发 | — | 命令可能已经执行过，重发会执行两次。只在建立连接时重试 |
| `narrate.py`、`diary.py`、`spatial.py` | 约 2500 | 给模型看的战报和日记，与验收无关 |
| 选址、区域、奇观、建造者建议，威胁扫描，胜利进度提醒 | `lua/map.py`、`units.py`、`victory.py` 等 | 下棋用的建议。验收要的是数值，不是建议 |
| 移动、攻击、贸易、宗教、总督等 40 多个动作 | `lua/*.py` | 用到时直接写 Lua。封装一遍等于再造一套工具定义 |
| `end_turn.py` 的升级处理 | — | 把单位的 `StoredPromotions` 清零，会改对局数据，污染测试 |
| `end_turn.py` 自动保留叛变或攻下的城 | — | 替玩家做决定，同样会污染测试。改为报告 |
| `end_turn.py` 的间谍逃脱 | — | 源码注释说 `GetNextEscapingSpyID()` 在部分状态下会让游戏崩溃。改为报告 |
| `telemetry.py`、`web_api.py`、`spectator.py`、`run_id.py`、`logger.py`、`heartbeat.py`、`map_capture.py`、`autosave.py`、`game_over_watchdog.py`、`evals/`、`scripts/` | — | 跑分、上传、直播、看门狗。用不上，部分会往外发数据 |

## 3. 自动清阻塞：也不要

civ6-mcp 在过回合前先清阻塞。实测没有这个必要：任命总督、选科技、选生产、填政策槽、指挥单位五项都挂着，普通的 `ACTION_ENDTURN` 照样过了回合。测试工具也不该悄悄改对局。
所以脚本先发一次请求；回合不动时再列出阻塞项、外交会话和弹窗。

`docs/devbox.md` 和 #89 记过空生产队列、空政策槽挡住回合，和这次不一致，原因未查。

## 4. 实测结果（2026-12-25，10 fps，白银新局第 1–7 回合）

`tuner_client.py` 每次约 3 秒，几乎都是客户端自己的静默等待，所以不做常驻进程。常驻会独占 4318，挡住 harness 和别的会话。

| | 主菜单 | 对局内 |
|---|---|---|
| 建立连接和 `APP:` | 0.2–0.35 秒 | 0.4–0.7 秒 |
| 列状态 | 0.03 秒 | 0.1–0.2 秒 |
| 每条命令 | 0.03 秒 | 0.1–0.2 秒 |

| 现象 | 对做法的影响 |
|---|---|
| 同步 `print` 都在回执之前到（试过 300 行） | 收到回执就结束，不用哨兵行 |
| 连接后可能先收到别的脚本的输出 | 等状态列表时跳过这些帧 |
| `InGame` 的 `Players[i]:GetProperties()` 一次返回全部自定义属性 | 不用先知道键名。civ6-mcp 没有这个 |
| 对从未存活的槽位调用它，游戏原生崩溃，`pcall` 拦不住 | 只对 `IsAlive()` 的玩家调用 |
| `UI.CanEndTurn()` 有阻塞时也是 true | 不用它。civ6-mcp 用它判断 |
| 回合进行中又发了 4 次请求，没有跳回合 | civ6-mcp 注释说会跳，没有重现 |
| 等 AI 时交替查 `InGame` 和 `GameCore`，没有卡住 | civ6-mcp 注释说会卡，前 7 回合没有重现，后期没测 |

## 5. 成品和分工

| 位置 | 内容 |
|---|---|
| 套件 `scripts/check/tuner_client.py` | 去掉握手的静默等待；一次连接跑多段 |
| 套件 `scripts/check/live_game.py` | `overview`、`props`、`blockers`、`endturn` |
| 套件 `domains/build/tuner/live-game-script.md` | 按什么顺序用 |
| `docs/devbox.md` §4、系列 `SKILL.md` 路由表 | 各一行指针 |

启停游戏、存读档、弹窗、自动选科技和政策、整套用例：用 #89 的 `tools/harness/`。`endturn --request` 可以直接传它的 `probes/endturn.lua`。
#89 合并后要补一处：harness 的 `guard()` 只认 `tuner_client.py` 进程，应加上 `live_game.py`。

## 6. 验收（2026-12-25，白银对局第 1–9 回合）

- 离线：`tuner-client` 19 项、`live-game` 37 项全过（最终数见 §7）。
- 实机：`states` 0.7–1.0 秒，三段代码一次连接 1.4–1.6 秒，`live_game.py` 的查询 0.7–1.2 秒，过一回合约 7 秒。原来的 `tuner_client.py` 单次约 3 秒。
- `props` 读出数字、嵌套表、4000 字文本、中文和 `%`，与写入一致；不存在的玩家报错退出，游戏不崩。
- 阻塞都不处理，`endturn` 每次前进一回合，只发一次请求。传 #89 的 `endturn.lua` 也正常。
- #89 的 `common.sh` 配新客户端，`turn_now`、`pass_turn` 正常。

## 7. 和旧做法的对照（2026-12-25，三局：塔尔隆德一局、白银两局，10 fps）

旧做法是合并前的 `tuner_client.py --wait 30`，加 #89 的 `tools/harness/common.sh`。

| 项目 | 旧做法 | 新做法 |
|---|---|---|
| 连续 5 条短命令（3 次） | 27.8 秒 | 新客户端 13.1 秒；一次连接发 5 段 1.9 秒 |
| 过一回合，中位数（白银第 1–13 回合，各 4 次，每次核对界面回合数） | `pass_turn` 37.7 秒 | `pass_turn` 配新客户端 20.4 秒；`endturn` 9.7 秒 |
| 读一个玩家的 mod 属性（各 3 次） | 先翻源码抄键名、写探针，5.6 秒 | `props` 1.1 秒 |
| 白银玩家 0 读到的属性 | 抄了 38 个键名，读到 2 个 | 16 个。多出的 14 个，键名是代码拼出来的 |

- `pass_turn` 还会关弹窗、选科技和生产，`endturn` 不做，所以两者不完全对等。
- 塔尔隆德第 23 回合存档再读档，29 个玩家属性和 2 个单位属性没有变化。
- 自然奇观弹窗开着时，`endturn` 退出 3 并写出弹窗名；关掉后接着跑，没有多发请求。超时退出 4 也在实机见到了。
- 开着交易会话时回合照样过了，只是请求发了两次。
- **对照中抓到并修掉的错误**：自然灾害弹窗开着时，GameCore 已到第 5 回合，界面停在第 4 回合，原来的 `endturn` 报「4 -> 5」成功。现在要两边一致才算过了回合。引擎先走、界面被锁住的这种情况，最终版只有离线测试。
- 离线：`tuner-client` 19 项、`live-game` 42 项全过。
- 没测：后期 AI 回合很长的对局、灭亡过的玩家、Windows。
