# 工程流程：文档、分包、会话、提交、测试

通用的规划方法（范围、模块、LoadOrder、criteria、可行性）在 `civ6-modding/domains/plan/index.md`；测试分层与测试记录的写法在 `civ6-modding/domains/test/index.md`。本文件写本系列怎么组织这些。

## 1. 文档套件（`docs/`）

各 mod 的 `docs/` 都入库，忽略规则见各自的 `.gitignore`。本仓库是公开的，不能写进去的内容见 §3。新 mod 照提丰建齐：

| 文件 | 内容 | 谁改 |
|---|---|---|
| `master-plan.md` | 设计定稿（下有骨架） | 设计会话；用户拍板 |
| `impl-plan.md` | 工作包、依赖、派发模板、验收 | 统筹者 |
| `ids.md` | ID 与文件归属登记、专名对照（§6） | **只由统筹者改** |
| `test-plan*.md` | 每次集成的实测清单：已自动验证的、准备、作弊菜单快速流程、按包的需实证项、没做的 | 统筹者 |
| `test-log.md` | 每轮实测记录 + 「用户已定的规则与决定」表 | 统筹者（每轮必写） |
| `notes.md` | 代码注释迁出的依据，按源文件分节 | 写代码的一方 |
| `icon-prompts.md` | 出图规格书（见 `art.md`） | 统筹者 |
| `dialogue-draft.md` / `pedia-draft.md` | 台词、百科的对照稿，用户点头后进 SQL | 统筹者 |
| `en-proofread.md` | 英文校对表（见 `writing.md`） | 校对子代理 |
| `release-checklist.md` | 发布清单（见 `release.md`） | 统筹者 |
| `projects.md` | 发布后的需求池：项 / 难度（易 · 中 · 难）/ 状态（待定 · 可做 · 进行中 · 完成 · 不做）/ 说明；「不做」留着原因，免得再讨论 | 统筹者 |

### master-plan.md 骨架

```markdown
# <国名> · <领袖> — Master Plan（vN）
> 状态、本版改了什么、依据（原著精读多少章、地图、机制核对方式）
## 0. 一页纸      —— 定位一句话 + 表：槽位 | 名称 | 一句话
## 1. 和已有 mod 的分工 —— 与其它系列 mod 的核心、替代槽位、原著路线对比；联动点
## 2. 原作里的<国名>（摘要）
## 3. 设计支柱
## 4–8. 文明能力 / 领袖能力 / 特色内容 / 宗教 / 议程与外交（含系列联动）
## 9. 美术      —— 国徽、配色、模型、美术清单（每个尺寸都要）
## 10. 实现评估 —— 每项的官方先例与风险
## 11. 命名     —— 内部 ID、城市名、市民名
## 12. 原作出处 —— 章 | 内容
## 13. 修订记录 —— 每版改了什么；「明确不做」「延后」
## 14. 决定汇总 —— 已定的；「待你定」编号列出
```

### ids.md 骨架

§1 Mod 身份与外部 ID（GUID、ProjectGuid、依赖 GUID、criteria）· §2 前缀约定 · §3 内容 ID 登记（内容 | ID | 所属包）· §4 LOC tag 归属（同一个 (Tag, Language) 只能由一个文件插入）· §5 文件归属与工程动作（文件 | 包 | 动作；同一动作内的文件顺序；LoadOrder 表）· §6 专名英文对照 · §7 待登记（城市英文名待用户过目、各包回报的跨包 ID）· §8 之后：美术、模型、可选内容的登记。

## 2. 分包与会话

照提丰 impl-plan 的做法：

- **统筹者**一个干净的会话，只读 `impl-plan.md` 与 `ids.md`，不读小说、不读 master plan 全文。
- **每个工作包（WP）独占自己的文件**；`.civ6proj`、`*.Art.xml`、`docs/*`、`tools/*` 只由统筹者改。同一阶段内文件不重叠的包并行派；有依赖的等前一个包合并、静态检查过了再派。
- 子代理用 `general-purpose`，派发模板（照抄改尖括号）：

  ```
  你负责《黎明之剑》<国名> mod 的工作包 <WPn：名称>。
  仓库：<仓库路径>
  必读（只读这些）：docs/impl-plan.md 的 §1、§3 和 <WPn> 一节；docs/master-plan.md 的 <章节>；docs/ids.md
  你独占的文件：<清单>。不要创建或修改清单以外的任何文件，尤其不要碰 .civ6proj 和 docs/ids.md。
  做法：用 civ6-modding 技能（及子技能 <…>）；标识符写之前先用查询脚本核实，照官方先例抄；
  写完对自己的文件跑 validate_mod / loc_audit / modifier_lint / lua_lint。
  过程产物：job 目录 <job 绝对路径>。可重建的放 tmp/<WPn>/，要交付或当证据的放 keep/；不放 /tmp、Workspace 根或家目录根。
  结束前清掉自己产生的东西（含临时 mod、测试存档、后台进程；游戏目录和用户设置复原），回报删了什么、留了什么及用途；结论写全在回报里，不只给本地路径。
  只回报（不贴代码全文）：1 文件清单与各自的工程动作；2 用到的 ID，标出 ids.md 没有的；
  3 静态检查结果；4 需实证项与进游戏的测试步骤；5 与 master plan 的出入及原因。
  ```

- 日志排错交给套件的 `log-debugger` 角色（`vendor/civ6-modding-suite/roles/log-debugger.md`）或 `tester` 子代理，只带回结论与证据。
- 测试与实机验收按「每用例一个新 `tester` 子代理」派发：隔离上下文，不携带前一个用例的假设，不改被测代码，只回传结论与证据。
- 大块的独立工作（如可选宗教、发布准备）可开**独立会话**，在 git worktree 里做；合并要点（会冲突的文件、怎么解）写进会话组共用的笔记文件夹。worktree 里构建输出到 `<worktree>/Cooked`（不入库），别输出到更深的路径（见 `civ6-modding/domains/build/index.md` 的路径长度一条）。
- 会话之间的交接、大段发现写进共用笔记文件夹，不贴进消息。

## 3. 代码与提交

- **代码就是注释，用英文。** 说明性注释最多 2 行，坑最多 3 行；更长的依据（设计取舍、官方先例、原著章节）写进 `docs/notes.md` 对应源文件那一节。注释里不点名第三方 mod（提丰 `71d687e`）。
- 每个工作包本地提交一次；提交说明英文，前缀照仓库历史：`feat:` `fix:` `text:` `art:` `chore:`，末尾带署名行。
- **提交后直接推送，不用问**。本仓库是公开的，推送即公开，issue 和评论也一样。
- 不进提交、issue 和评论的：密钥和令牌、邮箱等个人信息、含用户名的本机路径、小说正文（考据只写章节和自己的概括，台词逐句核对的短引文除外）、截图和日志整份文件、私有套件里的大段内容。不确定能不能公开的先问。
- 只提交自己改的文件；别的会话可能同时在改同一个仓库（例如 `.gitignore`），看见不是自己改的未提交改动就不要碰。
- `docs/` 按上面第 1 节；`art/generated/`、`Cooked/`、`cooker.log`、`.claude/`、`__pycache__/` 也不入库。

## 4. 每轮实测

用户只管测和反馈，记录由我们维护：

1. 用户说测完了 → **立刻**读 `Lua.log`（下次启动游戏就被覆盖），优先用套件 `scripts/check/log_triage.py` / `scripts/check/test_summary.py` 归并出精简结论与原文行；画面项才用 `tools/devbox_shot.sh` 裁窗截图。
2. 在 `docs/test-log.md` 写一轮：构建提交号、测了什么（没测到的也写）、结果（用户原话）、日志证据、据此的改动提交号。用户新定的规矩记进开头的决定表。
3. 以后被问「以前生效过没有」，先查 test-log 和 git 历史，**不问用户**。
4. 特性上的修正只在新开局挂上：读旧存档测的那轮要写明。
5. 这一轮实机确认的结论，先查有没有知识卡（套件 `python scripts/query/search_notes.py <关键词>` 或 grep `domains/`、`knowledge-base/`），没有就当轮补卡（铁律 14）：一张卡一个结论簇，英文，`verified-ingame`，证据 `<日期> <日志>: <原文>`，样例 ID 用 `MYMOD`；在对应 `index.md` 的 Situations 加一行，账本 `maintenance/ledgers/<域>.jsonl` 加 `kept` 行，`maintenance/tools/lint_notes.py domains knowledge-base` 无输出才提交。推翻旧结论时改原卡和 test-log，不留两张矛盾的卡。

自动化的部分（每次集成都跑）：四条静态检查（对**部署出来的目录**再跑一次，ModBuddy 的 `.modinfo` 是构建时生成的）、`db_load_test.py`（前缀见 `series-map.md` §3）、`tools/harness/run_case.sh <mod> unit`（调用 `luajit tests/run_tests.lua`）。难触发的机制做测试开关 mod，放 `tests/<名>_harness/`，永不发布（提丰的世界议会 `tests/congress_harness/`）；跨 mod 共享实机驱动与单用例入口在 `tools/harness/`（`run_case.sh`、`common.sh`、`start_game.sh`、`standin.sh`）。
