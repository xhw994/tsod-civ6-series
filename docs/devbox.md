# 在 Linux 盒子上开发和实测

系列 mod 的开发和实机测试在一台装 Steam 版《文明 VI》的 Linux 小主机上进行。分工：模型和美术建模、转 FGX、烘焙、构建 mod 包在 Windows 工作机做，构建好的包拷到盒子；盒子只做脚本、SQL、文本和实机测试。

## 1. 接手顺序

1. 本页。
2. 套件仓库的 `maintenance/handoff/linux-box.md`：套件自己的限制和待测项。
3. 要做的 mod 的 `mods/<name>/docs/`：测试记录 `test-log.md`；白银另有 `handoff-star-temple-modeling.md`、`handoff-oath-ring.md`；塞西尔的琥珀模型看 `amber-model.md`。

## 2. 目录

Windows 那边的 SSH 别名 `claw` 指的就是这台盒子。盒子的 `~/Workspace/` 与 Windows 的 `Workspace\` 同名同结构，仓库之间的相对路径可用。Windows 上的 Civ6 与系列文件、会话记录都在盒子上有拷贝。

| 内容 | 盒子路径 | 来源 |
|---|---|---|
| 系列仓库 | `~/Workspace/tsod-civ6-series` | `github.com/xhw994/tsod-civ6-series`，分支 `main` |
| 套件 | 仓库里的 `vendor/civ6-modding-suite` | submodule。技能链接指这里 |
| 素材库 | 图片和小说在旧目录 `~/Workspace/Civ6 modding/黎明之剑-素材`（11 月 22 日前后的拷贝），仓库里的 `library/` 只有两个索引 | 从 Windows 拷来，不进 Git。`tools/paths.py` 在 `library/` 不全时找到旧目录 |
| 套件资料源 | `~/Workspace/Civ6 modding/civ6-sources` | 不进 Git |
| 文字文档 | 随 `git pull` 在 `mods/<name>/docs/` | 已入库 |
| 旧独立目录里 Git 外的图和笔记 | `~/tsod-legacy-leftovers.tar.gz` | 旧目录下线时打包，要查阅时解到临时目录。不含做失败的琥珀模型和 `.sorin-build` |
| CivNexus6（改过的版本） | 仓库里的 `mods/cecil-empire/models/amber/civnexus6/` | 不进 Git，几个模型脚本要用 |
| 套件资料源 | `~/Workspace/Civ6 modding/.kb-src`、`.sf-src` | 不进本仓库 |
| Windows 的游戏存档 | `~/Workspace/windows-saves`（要用时拷进 `$CIV6_USER_DIR/Saves/`） | 同上 |
| Windows 的会话记录 | `~/.claude/projects/` | 同上 |
| Windows 构建好的 mod 包 | `~/Workspace/mods-cooked/<mod>`，已装进游戏的 `Mods/` | 从 Windows 的 `Mods` 目录拷 |
| 技能链接 | `~/.claude/skills/tsod-civ6-series` → 仓库 `skills/tsod-civ6-series`；`civ6-modding` → `vendor/civ6-modding-suite` | 符号链接，不用复制 |
| 记忆 | `~/.claude/projects/<工作目录编码>/memory` | 会话从 `~/Workspace/Civ6 modding` 打开时读到。目录名由本机路径编码，含用户名，不写进仓库。里面的 Windows 路径和操作按本页换算 |
| 看板 | `gh project item-list 2 --owner xhw994` 和本仓库的 issue | 带 `[Win]` 的是 Windows 的活 |

本仓库是公开的，`vendor/civ6-modding-suite` 子模块是私有的。推送本仓库、拉取和推送子模块都要先 `gh auth login`。只以本仓库为准，原来的 `TSOD*` 独立仓库已下线。

## 3. 游戏

- Proton Experimental 跑 Windows 版 1.0.12.74 (1331792)，DLC 全装（含领袖通行证），与 Windows 工作机一致。
- 游戏语言 `zh_Hans_CN`，窗口 1440×900，跳过片头，`EnableTuner 1`。
- 模组分组 `SilverTest`（选中）：官方内容、五个系列 mod、Advanced Cheat Menu (Light)、Enhanced Mod Manager；其余订阅停用。兼容测试另开 BuilderLagFix（工坊 2024939221）。
- Steam 用离线模式（`renkomei`）开游戏，不要切回在线、不要登录别的账号（用户定，2026-11-28）；**且只在实机测试时启动**（用户定，2027-01-01，省 600–900 MiB 常驻内存避免 OOM）：`devbox_start.sh` / `tools/harness/start_game.sh` 仅在 Steam 未运行时以 `steam -silent` 离线拉起并等 IPC 就绪；Civ6 退出且 #81 最新评论已写「窗口已释放」、无其他会话占用窗口时，由 `tools/harness/stop_game.sh` 或 `run_case.sh` 调 `steam -shutdown` 彻底退出 Steam，并确认 `steamwebhelper` 全部消失。
- **OOM 停机规则**（2027-01-01）：若系统 OOM 杀掉 Civ6 或 Steam（`journalctl -k` 出现 `Out of memory: Killed process ... CivilizationVI_/steam/steamwebhelper`），脚本（退出码 `3`）和会话**一律不准自动重开**，立即在 #89 评论报告并停下。
- **实机测试会话精简**（2027-01-01）：跑 Civ6 实机测试时只保留必要会话，不常驻闲置 Steam 或多余重负载会话。
- 路径变量在 `~/.civ6env`（`~/.profile` 和 `~/.bashrc` 自动加载）：`CIV6_GAME_DIR`、`CIV6_USER_DIR`（`Mods/`、`Saves/`）、`CIV6_LOGS_DIR`、`CIV6_PFX`、`CIV6_WORKSHOP_DIR`。`AppOptions.txt`、`Mods.sqlite` 在 `$CIV6_PFX/AppData/Local/Firaxis Games/Sid Meier's Civilization VI/`。

## 4. 操作

脚本在仓库的 `tools/`。图形会话是 `:0`，SSH 里操作窗口要带 `DISPLAY=:0 XAUTHORITY=/run/user/1000/gdm/Xauthority`（`devbox_start.sh` 已设）。

| 做什么 | 怎么做 |
|---|---|
| 跨 mod 用例入口 | `tools/harness/run_case.sh <mod> <case>`（`unit` / `dryrun` / `smoke [--shot] [--reload] [--autoplay N] [--keep-steam]` / mod 专属驱动），含按需启停 Steam、tuner `--wait 30`、OOM 检测、裁窗截图、日志汇总与退出还原 `Mods/` |
| 启动到主菜单 | `devbox_start.sh`（Steam 未开时自动 `steam -silent` 离线启动并等就绪；内置 `--wait 30`；遇 OOM 退出码 3 不重开） |
| 启动并开一局 | `devbox_start.sh LEADER_TSOD_BELSETIA_MORNINGSTAR` 或 `tools/harness/start_game.sh <MapSize> <Leader0> [...]` |
| 发 Lua | 套件 `scripts/check/tuner_client.py --wait 30 states` / `run <状态> -e ...`（10 fps 下连接刚断后端口短暂不监听，必带 `--wait 30`）；状态 `MainMenu`、`InGame`、`GameCore_Tuner` |
| 关游戏与收尾 | `tools/harness/stop_game.sh`（关闭己方 Civ6、还原 `Mods/` 与 `TutorialLevel`，确认 #81 最新评论含「窗口已释放」且无其他会话占用后执行 `steam -shutdown` 并校验 `steamwebhelper` 清零）；单关游戏用 `tuner_client.py --wait 30 run InGame -e 'Events.UserConfirmedClose()'` |
| 看日志 | `vendor/civ6-modding-suite/scripts/check/log_triage.py --mod <前缀>` 或 `test_summary.py --results <results.tsv>`；`tools/devbox_logs.sh [过滤前缀]` 已覆盖全部 6 个系列 mod（含塔尔隆德 `b2076a79`）并自动调 `log_triage.py`；原文件在 `$CIV6_LOGS_DIR` |
| 截图 | `tools/devbox_shot.sh <输出.png>`（仅裁 Civ6 窗口并缩放到宽 1024–1280，默认 1280；找不到窗口时拒绝整屏截）。**只对必须看画面的项截图**（UI 布局、图标、弹窗、渲染），数值与逻辑判定走日志和 `results.tsv` |
| 看动作 | `ffmpeg -f x11grab -framerate 15 -video_size 1440x900 -i :0+273,120 -t 10 out.mp4` 录游戏窗口，再抽帧拼图；逐张 `scrot` 抓不到动作 |
| 弹窗 | 开局前把 `UserOptions.txt` 的 `TutorialLevel` 设成 -1 可关掉顾问（测完改回 1）；全图揭示会连出顾问和历史时刻弹窗，只给需要的格子加视野 |
| 查对局、读存档属性、过一个回合 | 套件 `scripts/check/live_game.py overview` / `props player` / `blockers` / `endturn`。一条命令一次短连接，不用挂 MCP；先后顺序见套件 `domains/build/tuner/live-game-script.md`。整套用例仍走测试 harness |
| 点击和按键 | `xdotool mousemove <x> <y> click 1`、`xdotool key Escape` |
| 重建测试分组 | 关游戏后 `python3 devbox_modgroup.py "<上面的 AppData 目录>/Mods.sqlite" [--also GUID ...]`。白名单含全部 6 个系列 mod（含塔尔隆德 `b2076a79`），`--also` 支持重复或一次传多个额外测试 harness GUID。开局后某个系列领袖的 `PlayerConfigurations[i]` 为空，就是分组里少了那个 mod，重建一次 |
| AutoplayManager 状态读取 | 10 fps 下 `AutoplayManager.SetActive(true)` 到下一帧才生效，立刻读 `IsActive()` 会得到 `false`；至少间隔 3–4 秒再轮询（`tools/harness/common.sh` 的 `autoplay_turns` 已内置 `AUTOPLAY_SETTLE=4`） |
| 用 Lua 开局时定难度 | 单人局以游戏设置为准：`GameConfiguration.SetValue("GAME_HANDICAP", DB.MakeHash("DIFFICULTY_DEITY"))`；只设 `PlayerConfigurations[0]:SetHandicapTypeID` 会被盖回王子 |
| 清空 Lua.log | 只在游戏关着时删。游戏运行中删掉的话，进程继续写已删除的文件：`ls -l /proc/*/fd` 找指向 `Lua.log (deleted)` 的句柄，`cat` 它读出来 |
| 游戏弹出「Unhandled Exception」崩溃框 | 点 OK（约 1117,647）后进程可能还挂着，用 `ps -eo pid,comm` 找到后 `kill`。定位时先用 `mods-cooked` 原样开一局做基线，再按文件二分 |
| 判断游戏在不在跑 | `ps -eo comm \| grep CivilizationVI`（`pgrep -f` 会匹配到自己的命令行） |
| 挂机被弹窗卡住 | 顾问「确定」880,288；自然奇观、历史时刻的 X 在 1694,143 / 1694,203；外交初见对话只认真鼠标点选项（`xdotool mousemove … mousedown 1 … mouseup 1`）。`Esc` 会打开游戏菜单 |
| 游戏内读档卡死 | 不要在对局里读档：先 `Events.UserConfirmedClose()` 回主菜单（或重启到主菜单），再用 `QuerySaveGameList` 的 MainMenu 方式读。每回合会自动存档到 `Saves/Single/auto/AutoSave_NNNN.Civ6Save`，可直接当存档用；测完删掉自己产生的 |
| 开局顶掉自动配置 | 开局会改写 `Saves/Single/auto/AutoConfigGame_01.Civ6Cfg`。开游戏前先备份，测完复原 |
| 玩家城没有生产队列 | 回合被「选择生产项目」挡住，`UserForced` 过不去，自动挂机（AutoplayManager）也会卡死；开局前先给玩家城设好生产。2026-12-25 实测空队列照样过了回合；同一天确认真正挡住回合的是锁住事件队列的弹窗（自然奇观、自然灾害、奇观或项目建成、时代结束、顾问），以前的记录可能是这个原因，没有回头验证。遇到时先跑 `live_game.py blockers`，关掉它标出的弹窗 |
| 外交初见与尤里卡弹窗卡回合 | 用鼠标点（`mousedown`/`mouseup` 间隔 0.5 秒），不要只发键盘 |
| 存档没写出来、回合不前进 | 顾问弹窗还开着：`Network.SaveGame` 不报错也不写文件。开局前先按上面把顾问关掉；开着的话先点掉再存，存完 `ls` 核对 |
| 热座 | 对局不监听调试端口，只能用鼠标和快捷键；政策卡要分多步移动鼠标拖，一步跳到终点不认 |
| 要到下一个时代 | 脚本推不动世界时代，只能挂机：小地图联机速度约第 32 回合、标准速度约第 50 回合进古典 |
| 游戏卡死、调试端口 4318 连不上 | 进程名是 `CivilizationVI_`，`pkill -x CivilizationVI` 杀不到；用 `ps -eo pid,comm` 找 pid 再 `kill`。端口同时只接受一个客户端，先停掉还挂着的 `tuner_client.py`、后台过回合脚本，别用 `pkill -f` 杀自己的 shell |

## 5. 日常流程

**只改脚本、SQL、XML、文本**：在盒子上改仓库，关游戏（或回主菜单后读档），把改过的文件盖进游戏里的 mod 目录：

```bash
rsync -rc --existing --exclude 'ArtDefs/' --exclude 'Artdefs/' ~/Workspace/tsod-civ6-series/mods/silver-empire/src/ "$CIV6_USER_DIR/Mods/TSODSilverEmpire/"
```

`--existing` 只更新包里已有的文件。ArtDef 排除在外，因为包里的是烘焙后的版本。梦境之城和索林巨树没有 `src/`，源目录是 `mods/dream-city` 和 `mods/sorin-giant-tree`。桩测试用 `luajit tests/<文件>.lua`，在该 mod 目录运行。

**新增或删除文件、改工程清单、改美术和模型**：在 Windows 上做。Windows 上 `git pull`，用套件的 `build_mod.py` 构建，把新包拷到盒子的 `mods-cooked/` 和游戏 `Mods/`。游戏运行时不改 `Mods/`。

往盒子拷包只写那一个 mod 的目录（`mods-cooked/<mod>/`、`Mods/<mod>/`）。不删除、不整体替换 `Mods/` 或游戏用户目录，同步命令不带会清掉上级目录内容的选项：里面还有别的 mod 和 `Saves/`。

**取证**：结论以日志为准（`log_triage.py` / `test_summary.py`），只有画面问题才用 `tools/devbox_shot.sh` 截图；每个用例新开一个 `tester` 子代理经 `tools/harness/run_case.sh <mod> <case>` 跑验证并只回传结论与证据。

**提交**：做完就提交，只提交本轮改的文件。提交后直接推送，不用问。

测完删掉自己开局产生的存档和临时 mod。

## 6. 现在要测的

以看板和各 mod 的 `docs/windows-todo.md`、`docs/test-log.md` 为准，这里只记盒子上的限制。

- 多人联机和同步测不了：只有一个客户端，Steam 账号与 Windows 相同。
- 盒子上装的塞西尔包带做失败的琥珀模型，不能当上传包。塞西尔的上传包只能从 `mainline` 内容的干净检出构建。
- 数值测试用套件 `scripts/check/balance_run.py` 的标准开局：神难度、标准速度、泛大陆，沿海文明用千湖。

## 7. 只在 Windows 上做的事

- 模型和美术建模（Blender）。
- 转 FGX（SDK 导入器、改过的 CivNexus6）、烘焙、MSBuild 构建 mod 包。这些依赖 SDK 和 Windows 程序，盒子上没有。
- 做完把构建好的包拷到盒子的 `mods-cooked/` 和游戏 `Mods/`。
