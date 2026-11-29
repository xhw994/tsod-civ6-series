---
name: tsod-civ6-series
description: >
  《黎明之剑》（Sword of Dawnbreaker, SoD）系列《文明6》mod 的系列知识与用户的工作规矩：
  各 mod 的 GUID、ID / 文件 / XLP 前缀与新 mod 取前缀，mod 之间的联动（ModInUse、Compat 文件、
  领袖互相的外交态度），按原著考据并标章节，中英专名跨 mod 一致，效果文本与台词的写法，
  素材库与出图规格，文档套件与分包统筹，发布文案版式。通用的 Civ6 做法交给 civ6-modding 套件。
  Use when the user works on any TSOD / Sword of Dawn Civ6 mod (Cecil Empire, Typhon Empire,
  Dream City, Silver Empire, or a new one), plans a new civ from the novel, writes its text,
  art briefs or release copy, or links two series mods.
  触发词："黎明之剑"、"TSOD"、"塞西尔帝国"、"提丰帝国"、"梦境之城"、"白银帝国"、"系列 mod"、
  "系列联动"、"原著台词"、"素材库"、"icon-prompts"、"test-log"、"master plan"、"工坊简介"。
allowed-tools:
  - Read
  - Write
  - Edit
  - Grep
  - Glob
  - Bash
metadata:
  version: "1.0.0"
  language: zh-Hans
---

# 《黎明之剑》系列 mod

本技能只放**本系列特有**的知识和用户的工作规矩。怎么写 SQL、修正、Lua、ArtDef、构建、发布这些通用做法，
都在 `civ6-modding` 套件里，按下面的路由表加载对应子技能，不在这里重复。
下文的 `scripts/`、`references/` 相对本技能目录；本机路径只在 `references/local-resources.md`。

## 铁律（用户定的，跨所有系列 mod）

1. **提交后直接推送 GitHub，不用问；** 上传工坊要用户明说。只提交自己改的文件。
2. **`docs/` 可以入库**（用户定，2026-11-29；白银已纳入）：只提交文字和脚本，构建产物、数据库、截图、日志、代理会话记录忽略。公开仓库的 `docs/` 入库等于公开，先问。
3. **实测记录由我们维护。** 用户每报一次实测结果，立刻读 `Lua.log`、写进 `docs/test-log.md`；问「以前生效过没有」先查记录和 git，不问用户。
4. **不擅自降级设计。** 难做的效果继续想办法，不在文本、文档里写「未生效」「不适用」；要降级就明确问。
5. **不复活被否掉的名字和方案。** 动笔前查本 mod test-log 的决定表、master plan「修订记录 / 决定汇总」、`projects.md` 的「不做」。
6. **一个领袖能力只有一个名字。** 原著里的子概念只进百科。
7. **效果文本不用第二人称、不写介绍。** 介绍和原著背景放百科。
8. **台词、百科是依据原著的原创改写**，出处标到章；原句逐字核对过才能叫原句。
9. **中文用官方译法**（如「免费升级」）；英文专名照各 mod `ids.md` §6，跨 mod 一致。
10. **代码注释用英文，代码即注释**：说明最多 2 行、坑最多 3 行，长依据进 `docs/notes.md`。
11. **最终美术由用户生图。** Claude 写规格、抠图缩放、登记；不自己生成成品图。
12. **发布文案照塞西尔的三份 README 版式。**
13. **每个 mod 目录从第一个文件起就是 git 仓库**，手写 `.modinfo` 的单奇观小 mod 也一样：`git init -b main`；`.gitattributes` 写 `* -text`（保住 ini 等文件的 CR LF）；`.gitignore` 排除构建中间产物和 `docs/`；入库的是发布文件和能重建它们的源，脚本不从被忽略的目录读输入。做法见套件 `civ6-modding/domains/plan/source-control-first.md`。

## 路由

| 要做的事 | 先读 | 通用做法加载 |
|---|---|---|
| 各 mod 的 GUID、前缀、仓库；新 mod 取前缀 | `references/series-map.md` §1–3 | `civ6-modding/domains/project/index.md` |
| 两个系列 mod 联动（外交态度、宗主效果等） | `references/series-map.md` §4 | `civ6-modding/domains/compatibility/index.md`、`civ6-modding/domains/modifier/index.md` |
| 新 mod 立项、写 master plan / impl plan | `references/workflow.md` §1 | `civ6-modding/domains/plan/index.md` |
| 分包派子代理、开独立会话、worktree | `references/workflow.md` §2 | — |
| 查原著：人名、地名、台词、章节 | `references/writing.md` §1 | — |
| 效果文本、百科、外交台词、通知 | `references/writing.md` §2–3 | `civ6-modding/domains/text/index.md`、`civ6-modding/domains/lua/index.md`（通知） |
| 专名中英对照、城市英文名、英文校对 | `references/writing.md` §4 | `civ6-modding/domains/text/index.md` |
| 命名、被否掉的名字 | `references/writing.md` §5 | — |
| 图源放哪、写出图规格、用户的美术偏好 | `references/art.md` §1–2 | `civ6-modding/domains/art/index.md` |
| 各 mod 的美术工具、套件里的对应脚本 | `references/art.md` §3 | `civ6-modding/domains/art/index.md` |
| 历史时刻、国徽、配色、模型 | `references/art.md` §4–5 | `civ6-modding/domains/art/index.md` |
| 构建、部署、日志排错 | — | `civ6-modding/domains/build/index.md`、代理 `civ6-modding-debugger` |
| 实测轮次、test-log、桩测试、数据库加载测试 | `references/workflow.md` §4 | `civ6-modding/domains/test/index.md` |
| 在 Linux 盒子上开发、部署、实测 | `references/devbox.md` | `civ6-modding/domains/test/index.md` |
| README、封面、发布清单 | `references/release.md` | `civ6-modding/domains/publish/index.md` |
| 本机路径 | `references/local-resources.md` | — |

数据、修正、内容类型、AI、UI 这些与系列无关的问题，直接走 `civ6-modding` 的路由，本技能不参与。

## 脚本

```bash
python scripts/novel_grep.py 罗塞塔 --chapters          # 原著里哪些章提到，按章计数
python scripts/novel_grep.py "冬狼堡" --limit 20        # 命中行 + 出处（卷N，第NNNN章《标题》，行）
python scripts/novel_grep.py "只要你活着" --verify       # 原句逐字核对，找不到返回 1
python scripts/novel_grep.py --chapter 1024 --lines 60  # 读一章开头

python scripts/term_check.py <仓库> [<仓库> ...]        # 跨 mod 专名：一个中文名两种英文、或反过来
python scripts/term_check.py <仓库…> --find 高文        # 某个名字在各 mod 里怎么写
python scripts/term_check.py <仓库…> --dump             # 合并后的对照表，给新 mod 起 §6
```

两个脚本只读不写。本机的整条命令见 `references/local-resources.md`。

## 新 mod 开工清单

1. **定位与分工**：先读已有系列 mod 的 master plan §0–§1，写清新 mod 和它们的核心、替代槽位有没有冲突、哪里能联动。
2. **考据**：`novel_grep.py` 查国家、领袖、地名、组织；广搜派子代理按章检索、带回候选与行号。出处进 master plan §12。
3. **master plan** 按 `workflow.md` 的骨架写，用户逐节拍板；「明确不做」「延后」写进修订记录。
4. **取前缀、建 ids.md**（`series-map.md` §2）：新 GUID，前缀先 grep 防撞；§6 用 `term_check.py --dump` 起底稿，已有的译名照抄。
5. **impl plan**：工作包、独占文件、依赖图、派发模板、需实证项总表（项 | 包 | 不成立时的退路）。
6. **骨架**：ModBuddy 工程照塞西尔 / 提丰（`src/` 下 `Core/` `Texts/` `Icons/` `ArtDefs/` `XLPs/` `Scripts/` `UI/`；`tools/`；`tests/`）；先 `git init`（铁律 13），`.gitignore` 照提丰。
7. **美术**：`icon-prompts.md` 写规格交给用户；先用 `IconAliases` 借官方图标，图来了再换。
8. **每次集成**：静态检查 → 数据库加载测试 → 构建部署 → 用户实测 → 写 test-log。
9. **发布**：三份 README、封面、发布清单；加入系列合集；在 `series-map.md` 登记新 mod。

## 与已有 mod 打交道

- **不改别的 mod 的仓库来做联动**，联动写在后来的 mod 里（`series-map.md` §4）。
- 改既有 mod 时 GUID、`ProjectGuid`、已发布的 ID 原样保留；改 ID 会让进行中的存档丢掉修正，先问。
- 各 mod 的决定表只对那个 mod 成立；跨 mod 的规矩就是上面的铁律。
- 梦境之城是城邦 mod，结构与两个文明 mod 不同（手写 `.modinfo`、散装 DDS、`DreamCity_` 前缀），它自己的 `README.md` 写了实现要点。

## 出错时

| 现象 | 先看 |
|---|---|
| `novel_grep.py` 说找不到素材库 | `--library` 或设 `TSOD_LIBRARY`（`local-resources.md`） |
| `--verify` 找不到一句「原句」 | 先缩短片段再查；还找不到就标成改写，不冒充原句 |
| `term_check.py` 报冲突 | 看出处判断哪个对；改文本后同步 `ids.md` §6，必要时问用户 |
| 数据库加载测试一串唯一约束错误 | 自建 ID 没带前缀，或 `--prefix TSOD` 清掉了别的系列 mod 的行（`series-map.md` §3） |
| 联动态度在游戏里看不到 | 读的旧存档（特性修正只在开局挂上），或另一个 mod 没启用 / 规则集不对 |
| 用户说某个名字以前否掉过 | 立刻从文本、通知、文档里删掉，把这条记进决定表 |
