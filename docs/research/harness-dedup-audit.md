# Harness 与测试文档去重审计（#89 第一阶段）

> 日期：2026-12-25 · 分支：`chore/shared-test-harness`（基于 `origin/main` `7213afe`） · 范围：只读审计 + Phase 1 基础设施，未迁移 `mods/*/tests/*_harness/`。

## 1. 审计范围与总体分布

| 目录 | 文件数 / 现状 | 说明 |
|---|---|---|
| `tools/` | 8 个（本阶段新增 `devbox_shot.sh`） | `devbox_start.sh`、`devbox_logs.sh`、`devbox_modgroup.py`、`scratch_modinfo.py`、`paths.py`、`novel_grep.py`、`term_check.py`、`check_release_sources.py` |
| `docs/` | 8 篇系列文档 | `devbox.md`、`workflow.md`、`series-map.md`、`art.md`、`writing.md`、`release.md`、`release-sources.md`、`local-resources.md` |
| `skills/tsod-civ6-series/` | 1 个 `SKILL.md` | 铁律 1–16 与路由表 |
| `vendor/civ6-modding-suite/` | git submodule | 见 §4 同步状态 |
| `mods/talronde-empire/tests/` | 224 个文件（9 个 `*_harness/`，99 个 probes） | 8 份 `common.sh`、7 份 `start_game.sh`、5 份 `standin*.sh`、6 份 `modgroup_extra.py` |
| `mods/cecil-empire/tests/` | 36 个文件（`gorgon_harness/` + 27 个 probes） | 手写探针 mod（`TSODCecilGorgonProbe`）+ `RUN.txt` + `run_tests.lua` |
| `mods/silver-empire/tests/` | 12 个文件 | 仅 LuaJIT 桩测试，无实机 harness |
| `mods/typhon-empire/tests/` | 5 个文件（`congress_harness/`） | 手写开关 mod（`TSODTyphonCongressTest`）+ `run_tests.lua` |
| `mods/dream-city` / `sorin-giant-tree` / `cult-societies` | 0 个测试文件 | 无 `tests/` 目录 |

## 2. 塔尔隆德重复脚本明细

### 2.1 `common.sh`（8 份，总计 802 行，md5 全部不同）

| Harness | 行数 | md5（前 8 位） | 与 `andar_harness` 的差异摘要 |
|---|---:|---|---|
| `andar_harness/drive/common.sh` | 64 | `97393951` | 基线版：`run`/`prop`/`gpx`/`mark`/`count`/`rows`/`field`/`uierrors`/`turn_now`/`dismiss_popup`/`pass_turn`/`gp_step`/`ui_step` |
| `rite_harness/drive/common.sh` | 64 | `b5872544` | 几乎与 `andar` 相同，仅改注释、`TMPDIR_RITE`、`gpx` 临时文件名、`uierrors` 过滤 `RiteProbe`、`rite_endturn.lua` |
| `dragon_harness/drive/common.sh` | 59 | `56d605b9` | 去掉 `gpx`/`gp_step`/`ui_step`/`ERRSTART`，新增 `step_gp`/`step_ui`/`gp`/`ui`/`seen`（写 `$ALL`）和 `TSODTL_X8_CMD`，用 `x6_endturn.lua` |
| `enya_harness/drive/common.sh` | 78 | `a5d2a340` | 在简化版上加 `step`/`look`/`turns`/`val`/`pairval`/`cityval`/`pct`/`players`（围绕 `TSODTL_ENYA_*` 和 `enya_setup.lua`/`enya_read.lua`），用 `enya_endturn.lua` |
| `heragor_harness/drive/common.sh` | 86 | `ab6878a4` | 在 `enya` 模板上改 `TSODTL_HERAGOR_*`、`heragor_setup.lua`/`heragor_read.lua`/`heragor_endturn.lua`，另加 Heragor 专属 `PID`/`PROJECT` 辅助 |
| `mithril_harness/drive/common.sh` | 45 | `b23c2ce5` | 最精简通用子集，仅 `uierrors` 过滤 `MithrilProbe`，用 `x6_endturn.lua`，无 `dismiss_popup` |
| `eggs_harness/drive/common.sh` | 21 | `dce50212` | 早期最小版：仅 `run`/`count`/`rows`（无 `LOGSTART`） |
| `retest_harness/drive/common.sh` | 385 | `a2bf9335` | 最完整演进版：新增 `RT_STATE`/`results.tsv`、`res`/`expect`/`summary`、`guard`（进程与端口独占保护）、`lua_params`/`probe`/`gp`/`ui`/`good`/`val`/`must`、`clear_popups`、`shot`（第 169 行直接调 `scrot -o` 整屏）、`win_origin`/`click`、`finish_loading`/`to_menu`/`start_game`/`check_seats`/`open_game`/`rt_save`/`rt_load`、`close_dialog`/`walk_to_meet`/`greet` |

**重复核心**：`run()`、`prop()`、`mark()`、`rows()`、`count()`、`field()`、`turn_now()`、`pass_turn()`、`dismiss_popup()` 在 6–8 份文件里反复复制，且 `uierrors()` 正则与 `*_endturn.lua` 各自漂移。

### 2.2 `start_game.sh`（7 份，每份 54 行，总计 378 行，md5 全部不同）

7 份文件（`andar`、`dragon`、`eggs`、`enya`、`heragor`、`mithril`、`rite`）**逻辑完全一致**，仅头部 2 行注释不同（路径示例与 harness 名称）：

- `andar`：`430e86a3`（基线）
- `dragon`：`e76d49e2`（仅注释）
- `eggs`：`6ab4c181`（仅注释）
- `enya`：`8c6feef7`（仅注释）
- `heragor`：`dd206719`（仅注释）
- `mithril`：`64581753`（仅注释）
- `rite`：`2903b837`（仅注释）

此外 `retest_harness/drive/common.sh` 的 `start_game()`（第 210–236 行）又实现了一份同类逻辑，增加了 `guard`、`to_menu`、`owner` 记录和 `RT_DRY` 兼容。

### 2.3 `standin*.sh`（5 份，总计 39 行，md5 全部不同）

| 文件 | 行数 | md5（前 8 位） | 内容 |
|---|---:|---|---|
| `dragon_harness/dryrun/standin_tuner.sh` | 4 | `8f69ceef` | `exec luajit "$(dirname "$0")/stub_env.lua" "$@"`（仅注释不同） |
| `enya_harness/dryrun/standin_tuner.sh` | 4 | `d43c03a9` | 同上（仅注释不同） |
| `heragor_harness/dryrun/standin_tuner.sh` | 4 | `13971375` | 同上（仅注释不同） |
| `rite_harness/dryrun/standin_tuner.sh` | 4 | `4154c44d` | 同上（仅注释不同） |
| `retest_harness/dryrun/standin.sh` | 23 | `7af830a4` | 完整 PATH 替身：拦截 `standin.sh`/`ps`/`scrot`/`xdotool`/`python3`（拒绝真实 `tuner_client` 与 `devbox_modgroup`）及 `steam`/`setsid` |

### 2.4 额外发现：`modgroup_extra.py`（6 份）

在 `andar`、`dragon`、`enya`、`heragor`、`mithril`、`rite` 的 `drive/` 下发现 6 份 `modgroup_extra.py`（`dragon` 与 `enya` 同 md5 `6d854a5c`，其余各异，差异仅 docstring）。全部存在同一根因：

- `tools/devbox_modgroup.py` 的 `--also` 只能传一个 GUID，且 `ALLOW` 白名单不含塔尔隆德主 mod（`b2076a79-a97c-4a10-9bf3-f3249ae961fd`）。
- 6 份脚本都是读取 `tools/devbox_modgroup.py` 源码，字符串替换 `ALLOW = {` 后写临时文件再执行。

### 2.5 其他 mod 的测试结构

- `mods/cecil-empire/tests/gorgon_harness/`：手写探针 mod（`TSODCecilGorgonProbe`，GUID `f205baa8-94a1-4bb2-b4ca-8523f68b2428`）+ 27 个独立 probe 脚本 + `RUN.txt`（手动命令文档，未脚本化驱动）。
- `mods/typhon-empire/tests/congress_harness/`：纯开关 mod（`TSODTyphonCongressTest`，GUID `8c810569-c6bb-45dc-bf4f-296699a9998b`），加速世界议会开会频率。
- `mods/cecil-empire`、`silver-empire`、`typhon-empire`、`talronde-empire` 的 `tests/run_tests.lua` 各自内联了 `check()` 与 `GameInfo` 桩实现。

## 3. 失联指针与文档/工具缺口

| 位置 | 问题 | 本阶段处理 |
|---|---|---|
| `docs/workflow.md:64` | 引用不存在的代理名 `civ6-modding-debugger`（套件实际为 `roles/log-debugger.md`，dotfiles 为 `tester.md`） | 已在 Phase 1 修正 |
| `tools/devbox_logs.sh` | 硬编码 5 个旧 mod GUID 前缀，缺塔尔隆德 `b2076a79`；Lua 过滤写死 `TsoDSE` | 本阶段记录；在 `docs/devbox.md` 指向 `log_triage.py` / `test_summary.py` |
| `tools/devbox_modgroup.py` | `ALLOW` 缺塔尔隆德 GUID，`--also` 不支持重复传入（直接导致 6 份 `modgroup_extra.py`） | 本阶段记录，交 Phase 2 统一改造 |
| `mods/talronde-empire/tests/retest_harness/drive/common.sh:169` | `shot()` 调 `scrot -o` 截整屏 1920×1080（token 开销高且泄露桌面） | 本阶段新增 `tools/devbox_shot.sh`（裁游戏窗口并缩放到宽 1024–1280）；`retest_harness` 接线交 Phase 2 |
| `docs/devbox.md:51-52` | 日志行未指向 `log_triage.py` / `test_summary.py`；截图行教人直接跑 `scrot -o` | 已在 Phase 1 更新 |
| `skills/tsod-civ6-series/SKILL.md:48`（铁律 16） | 未明确「每个用例新开一个 `tester` 子代理（隔离上下文、只回结论与证据、不改被测代码）」 | 已在 Phase 1 更新（并同步 dotfiles `tester.md` 与 suite 文档） |
| `mods/*/tests/retest_harness/drive/run_all.sh` | 用内联 `awk` 汇总 `results.tsv`，未结合 `log_triage.py` | Phase 1 在 suite 新增可复用 `scripts/check/test_summary.py` |

## 4. `vendor/civ6-modding-suite` 子模块同步状态

- `origin/main` 钉住提交：`2c176bc73e20cd5ea0269780dcef312a5b1d6051`
- 主工作区 `~/Workspace/tsod-civ6-series/vendor/civ6-modding-suite` 处于**未提交**改动：`2c176bc -> 60e0491`（领先 2 个本地已推提交：`52fea59`、`60e0491`），且**落后 `origin/master`（`18b4ecc`）6 个提交**：
  1. `465c66a` Notes: rows generated from loaded districts and resources; terrain adjacency modifier; stale yields after a terrain edit; notification title does not wrap
  2. `b3f3e33` Tools: row-by-row comparison of two mod versions (`scripts/check/db_diff.py`); the SQL replay rejects syntax newer than the game's SQLite
  3. `4cff1b5` fix: split several SQL statements on one line; test the row comparison
  4. `cccfac2` fix(loc_audit): a tag composed with printf is a prefix, not a tag
  5. `fe949fc` fix(db_load_test): the game's SQLite has the JSON functions
  6. `18b4ecc` feat(notes): rewrite workflow, action-row SQL, SQLite limits, and text properties read back as numbers
- 本阶段未碰主工作区子模块指针；通用工具 `scripts/check/test_summary.py` 与 `tester` 规范改动写在 `civ6-modding-suite` 独立分支 `chore/log-triage-and-tester-rule`（基于 `origin/master` `18b4ecc`），未合入 `master`。

## 5. Phase 2 迁移方案（交 `agy Neon`）

目标目录建议：`tools/harness/`（跨 mod 共享壳层，不侵入某个 mod）+ 各 mod 只保留薄配置和专属探针。

1. **改造公共工具（先做，风险最低）**
   - `tools/devbox_modgroup.py`：把 `--also` 改为 `action='append'`（可多次传入），评估是否把 `b2076a79`（塔尔隆德）加入默认白名单或按参数表管理。完成后即可删掉 6 份 `modgroup_extra.py`。
   - `tools/devbox_logs.sh`：改为从 `docs/series-map.md` 或参数读取 GUID/前缀，内部优先调用 `vendor/civ6-modding-suite/scripts/check/log_triage.py`。
2. **抽取 `tools/harness/` 共享库**
   - `tools/harness/common.sh`：合并 8 份 `common.sh` 的公共函数（`run`/`prop`/`mark`/`rows`/`count`/`field`/`uierrors`/`turn_now`/`clear_popups`/`pass_turn`/`guard`/`res`/`expect`/`summary`/`win_origin`/`click`/`start_game`/`rt_save`/`rt_load`），`shot()` 直接复用 `tools/devbox_shot.sh`。各 harness 通过环境变量传入 `PROBE_DIR`、`ENDTURN_LUA`、`ERR_REGEX`、`MOD_PREFIX`。
   - `tools/harness/start_game.sh`：替换 7 份只差注释的 `start_game.sh`。
   - `tools/harness/standin.sh`：合并 `retest_harness/dryrun/standin.sh` 与 4 份 4 行版 `standin_tuner.sh`（默认 `stub_env.lua` 路径由 `$STANDIN_HOME` 或参数指定）。
   - `tools/harness/run_case.sh`：统一单用例入口（加锁/检查 `guard`、跑前置与探针、调 `test_summary.py` 输出精简结论、退出码透传），支持被「每用例一个新 `tester` 子代理」直接调用。
3. **逐个迁移顺序（由简到繁，每次迁移必跑对应 dryrun）**
   1. `start_game.sh`（7 份 → 1 份，仅注释差异，零行为变化）。
   2. `modgroup_extra.py`（6 份 → `devbox_modgroup.py --also ...`）。
   3. 4 份 `standin_tuner.sh` → `tools/harness/standin.sh`。
   4. `eggs`、`mithril`、`rite`、`andar`、`dragon`、`enya`、`heragor` 的 `common.sh`。
   5. 最后迁移 `retest_harness`（保留 `g5_dod.sh` 的 `RT_STATE`/`RT_DRY` 接口兼容性）并接线 `devbox_shot.sh` 与 `test_summary.py`。
   6. 更新 `mods/cecil-empire/tests/gorgon_harness/RUN.txt` 示例指向 `tools/harness/` 与 `devbox_shot.sh`（不强迁历史探针本身）。
4. **收尾子模块指针**
   - 确认主工作区 `60e0491` 未提交指针与 `chore/log-triage-and-tester-rule` 合入节奏后，再一次性把 `vendor/civ6-modding-suite` 升到目标提交，并验证 `validate_mod.py`/`loc_audit.py`/`lua_lint.py`/`db_load_test.py` 全绿。

## 6. 迁移风险点

- **Dryrun 桩耦合**：`retest_dryrun.lua`、`loan_dryrun.lua`、`recheck_dryrun.lua` 等通过 `TUNER`/`STANDIN_HOME`/`RT_DRY` 劫持外部命令；重构 `common.sh` 或 `standin.sh` 时必须保留全部环境变量契约，避免静默漏检。
- **状态与日志偏移**：各 harness 对 `LOGSTART`/`LOGMARK`/`ERRSTART` 语义略有差异（`eggs` 无 `LOGSTART`，`dragon`/`enya` 用 `$ALL` 累积）；统一时需明确默认增量起点。
- **`retest_harness` 体量**：`common.sh`（385 行）与 `g5_dod.sh`（40 KB）耦合紧，且 `results.tsv` 是 `test_summary.py` 的输入源，需保持 5 列 TSV 契约（`time\tgame\titem\tstatus\tmsg`）不变。
- **并发与端口**：迁移/验证阶段严禁与正在跑实机的会话抢占 `4318` 端口或 Civ6 窗口；`guard()` 必须保留。
- **窗口裁剪兼容性**：`devbox_shot.sh` 在无 Civ6 窗口时默认拒绝整屏截图并返回非零；如某些旧流程依赖无窗口回退，需在调用处显式处理而不是静默回退全屏。
- **子模块冲突**：主工作区 `vendor/civ6-modding-suite` 已有未提交指针 `60e0491`，合入 `chore/shared-test-harness` 前须先由维护者协调子模块指针，避免回退他人已验证的知识卡。
