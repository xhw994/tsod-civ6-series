---
name: tsod-civ6-series
description: >
  《黎明之剑》（Sword of Dawnbreaker, SoD）系列《文明6》mod 的系列知识与用户的工作规矩：
  各 mod 的 GUID、ID / 文件 / XLP 前缀与新 mod 取前缀，mod 之间的联动（ModInUse、Compat 文件、
  领袖互相的外交态度），按原著考据并标章节，中英专名跨 mod 一致，效果文本与台词的写法，
  素材库与出图规格，文档套件与分包统筹，发布文案版式。通用的 Civ6 做法交给 civ6-modding 套件。
  Use when the user works on any TSOD / Sword of Dawn Civ6 mod (Cecil Empire, Typhon Empire,
  Dream City, Silver Empire, Sorin Giant Tree, the cult societies, or a new one), plans a new
  civ from the novel, writes its text, art briefs or release copy, or links two series mods.
  触发词："黎明之剑"、"TSOD"、"塞西尔帝国"、"提丰帝国"、"梦境之城"、"白银帝国"、"索林巨树"、
  "教派"、"系列 mod"、"系列联动"、"原著台词"、"素材库"、"icon-prompts"、"test-log"、
  "master plan"、"工坊简介"。
allowed-tools:
  - Read
  - Write
  - Edit
  - Grep
  - Glob
  - Bash
metadata:
  version: "1.4.0"
  language: zh-Hans
---

# 《黎明之剑》系列 mod

本文件是索引，不放脚本，也不重复系列文档。正本在仓库根的 `docs/` 和 `tools/`（相对本文件是 `../../docs/`、`../../tools/`）。仓库怎么构建、在哪台机器测，读仓库根的 `AGENTS.md`。

通用的 SQL、修正、Lua、ArtDef、构建、发布在 `civ6-modding` 套件，按下面的路由加载，不在这里重复。

## 铁律（用户定的，跨所有系列 mod）

1. **提交后直接推送 GitHub，不用问；** 上传工坊要用户明说。只提交自己改的文件。
2. **文字文档入库。** 本仓库是私有的，系列规范在 `docs/`，各 mod 的文字在 `mods/<name>/docs/`。截图、日志、数据库、会话记录不进。不要把这些内部文档推进仍公开的旧仓库。
3. **实测记录由我们维护。** 用户每报一次实测结果，立刻读 `Lua.log`、写进该 mod 的 `docs/test-log.md`；问「以前生效过没有」先查记录和 git，不问用户。
4. **不擅自降级设计。** 难做的效果继续想办法，不在文本、文档里写「未生效」「不适用」；要降级就明确问。
5. **不复活被否掉的名字和方案。** 动笔前查本 mod test-log 的决定表、master plan「修订记录 / 决定汇总」、`projects.md` 的「不做」。
6. **一个领袖能力只有一个名字。** 原著里的子概念只进百科。
7. **效果文本不用第二人称、不写介绍。** 介绍和原著背景放百科。
8. **台词、百科是依据原著的原创改写**，出处标到章；原句逐字核对过才能叫原句。
9. **中文用官方译法**（如「免费升级」）；英文专名照各 mod `ids.md` §6，跨 mod 一致。
10. **代码注释用英文，代码即注释**：说明最多 2 行、坑最多 3 行，长依据进该 mod 的 `docs/notes.md`。
11. **最终美术由用户生图。** Claude 写规格、抠图缩放、登记；不自己生成成品图。
12. **发布文案照塞西尔的三份 README 版式。**
13. **新 mod 建在本仓库 `mods/<kebab-name>/`，不另开仓库。** 仓库根 `.gitattributes` 是 `* -text`。入库的是发布文件和能重建它们的源。素材库 `library/` 被故意忽略，脚本通过 `tools/paths.py` 读它，不把图片拷进 mod 仓库。
14. **实机验证过的结论要有知识卡。** 在游戏里实测确认、但还没有对应知识卡的结论，当轮就新建一张：通用的引擎、数据、界面结论进 `civ6-modding` 套件对应域（`status: verified-ingame`，证据写日期和日志原文，记账本行，跑 `lint_notes`，在子模块提交推送后再提交本仓库的子模块指针）；只对本系列或本机成立的进本仓库 `docs/`（如盒子操作进 `docs/devbox.md`）。被推翻的结论改卡，不另开一张。做法见 `../../docs/workflow.md` §4。
15. **issue 和看板由我们推进，不用问。** 看板是 <https://github.com/users/xhw994/projects/2/views/1>。完成定义全部满足且实机验证过的 issue，留言写结果和证据后关掉，看板状态同步挪；只剩 Windows 美术的，留言写清楚要做什么并移交，不关。被后续反馈接替的旧卡，留言指向新卡后以「not planned」关掉。盒子上改看板需要 `gh` 令牌带 `project` 权限（`gh auth refresh -s project`）。
16. **分工默认走三个子代理。** 动手前的规划交 `planner`（opus，xhigh），写代码交 `coder`（sonnet，xhigh），测试和实机验收交 `tester`（sonnet，medium）；一两步的小事自己做。**每个用例新开一个 `tester` 子代理**（隔离上下文，只回传结论与证据，不改被测代码，不贴整份原始日志）。定义和默认规则在个人 dotfiles 仓库的 `common/agents/claude/`，链接到 `~/.claude/`。派活时写清本系列的规矩（本节）和盒子的限制（`../../docs/devbox.md`），子代理看不到对话历史；同一时间只开一局游戏，跑实机时只留必要会话，Steam 仅在测试期间离线静默启动、测完确认窗口释放后彻底退出；若 Civ6 或 Steam 被系统 OOM 杀掉，禁止自动重开，须先在 #89 评论报告并停下。

## 路由

| 要做的事 | 先读 | 通用做法加载 |
|---|---|---|
| 目录、构建命令、Windows / 盒子分工 | 仓库 `AGENTS.md` | — |
| 各 mod 的 GUID、前缀；新 mod 取前缀 | `../../docs/series-map.md` §1–3 | `civ6-modding/domains/project/index.md` |
| 两个系列 mod 联动 | `../../docs/series-map.md` §4 | `civ6-modding/domains/compatibility/index.md`、`civ6-modding/domains/modifier/index.md` |
| 新 mod 立项、写 master plan / impl plan | `../../docs/workflow.md` §1 | `civ6-modding/domains/plan/index.md` |
| 分包派子代理、开独立会话、worktree | `../../docs/workflow.md` §2 | — |
| 查原著：人名、地名、台词、章节 | `../../docs/writing.md` §1 | — |
| 效果文本、百科、外交台词、通知 | `../../docs/writing.md` §2–3 | `civ6-modding/domains/text/index.md`、`civ6-modding/domains/lua/index.md` |
| 专名中英对照、城市英文名、英文校对 | `../../docs/writing.md` §4 | `civ6-modding/domains/text/index.md` |
| 命名、被否掉的名字 | `../../docs/writing.md` §5 | — |
| 图源放哪、写出图规格、用户的美术偏好 | `../../docs/art.md` §1–2 | `civ6-modding/domains/art/index.md` |
| 发售母图和 Git 外的模型母本 | `../../docs/release-sources.md` | — |
| 各 mod 的美术工具、套件里的对应脚本 | `../../docs/art.md` §3 | `civ6-modding/domains/art/index.md` |
| 历史时刻、国徽、配色、模型 | `../../docs/art.md` §4–5 | `civ6-modding/domains/art/index.md` |
| 构建、部署、日志排错 | `AGENTS.md` | `civ6-modding/domains/build/index.md` |
| 实测轮次、test-log、桩测试、数据库加载测试 | `../../docs/workflow.md` §4 | `civ6-modding/domains/test/index.md`（`log_triage.py`、`test_summary.py`） |
| 在 Linux 盒子上开发、部署、实测、裁窗截图 | `../../docs/devbox.md` | `civ6-modding/domains/test/index.md` |
| 跨 mod 共享测试 harness（`tools/harness/run_case.sh`）与去重审计 | `../../docs/research/harness-dedup-audit.md` | `civ6-modding/domains/test/index.md` |
| README、封面、发布清单 | `../../docs/release.md` | `civ6-modding/domains/publish/index.md` |
| 本机路径 | `../../docs/local-resources.md` | — |

数据、修正、内容类型、AI、UI 这些与系列无关的问题，直接走 `civ6-modding` 的路由，本技能不参与。

## 脚本

从仓库根运行。脚本在 `../../tools/`。

```bash
python tools/novel_grep.py 罗塞塔 --chapters
python tools/novel_grep.py "冬狼堡" --limit 20
python tools/novel_grep.py "只要你活着" --verify
python tools/novel_grep.py --chapter 1024 --lines 60

python tools/term_check.py
python tools/term_check.py --find 高文
python tools/term_check.py --dump
python tools/check_release_sources.py
```

脚本只读不写。素材库和 suite 的位置由 `tools/paths.py` 决定。

## 新 mod 开工清单

1. **定位与分工**：先读已有系列 mod 的 master plan §0–§1，写清新 mod 和它们的核心、替代槽位有没有冲突、哪里能联动。
2. **考据**：`novel_grep.py` 查国家、领袖、地名、组织。出处进 master plan §12。
3. **master plan** 按 `workflow.md` 的骨架写，用户逐节拍板；「明确不做」「延后」写进修订记录。
4. **取前缀、建 ids.md**（`series-map.md` §2）：新 GUID，前缀先 grep 防撞；§6 用 `term_check.py --dump` 起底稿。
5. **impl plan**：工作包、独占文件、依赖图、需实证项总表。
6. **骨架**：在 `mods/<kebab-name>/` 建目录。ModBuddy 工程照塞西尔 / 提丰（`src/` 下 `Core/` `Texts/` `Icons/` `ArtDefs/` `XLPs/` `Scripts/` `UI/`；`tools/`；`tests/`）。
7. **美术**：`icon-prompts.md` 写规格交给用户；先用 `IconAliases` 借官方图标。
8. **每次集成**：静态检查 → 数据库加载测试 → 构建部署 → 用户实测 → 写 test-log。
9. **发布**：三份 README、封面、发布清单；加入系列合集；在 `series-map.md` 登记。上传工坊要用户明说。

## 与已有 mod 打交道

- **不改别的 mod 来做联动**，联动写在后来的 mod 里（`series-map.md` §4）。
- 改既有 mod 时 GUID、`ProjectGuid`、已发布的 ID 原样保留；改 ID 会让进行中的存档丢掉修正，先问。
- 塞西尔版本 3 和已发布的索林巨树，不因为改目录而重构建或改发布内容。
- 各 mod 的决定表只对那个 mod 成立。
- 梦境之城是城邦 mod（手写 `.modinfo`、散装 DDS、`DreamCity_` 前缀）。教派还在设计稿，没有 `.modinfo`。

## 出错时

| 现象 | 先看 |
|---|---|
| `novel_grep.py` 说找不到素材库 | `library/` 是否在仓库里，或设 `TSOD_LIBRARY`（`local-resources.md`） |
| `--verify` 找不到一句「原句」 | 先缩短片段再查；还找不到就标成改写 |
| `term_check.py` 报冲突 | 看出处判断哪个对；改文本后同步 `ids.md` §6 |
| 数据库加载测试一串唯一约束错误 | 自建 ID 没带前缀，或 `--prefix TSOD` 清掉了别的系列 mod 的行（`series-map.md` §3） |
| 联动态度在游戏里看不到 | 读的旧存档，或另一个 mod 没启用 / 规则集不对 |
| 用户说某个名字以前否掉过 | 立刻从文本、通知、文档里删掉，把这条记进决定表 |
