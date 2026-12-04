# 白银帝国文档入口

还要做的事看 [windows-todo.md](windows-todo.md)（Windows 要做的、盒子能测的、等决定的）；做过什么、实机结果和用户的决定看 [test-log.md](test-log.md)。`docs/` 由 Git 跟踪。

## 现行文档

| 文档 | 内容 |
|---|---|
| [windows-todo.md](windows-todo.md) | 唯一的待办清单 |
| [test-log.md](test-log.md) | 检查与实机记录、用户决定 |
| [master-plan.md](master-plan.md) | 设计：原作、能力、特色内容、美术、命名、决定 |
| [impl-plan.md](impl-plan.md) | 目标环境、工程结构、工作包与文件归属、验收矩阵 T01–T17、证据索引 |
| [impl-plan-soldrin-hero.md](impl-plan-soldrin-hero.md) | 英雄模式内置联动实现计划：三形态切换英雄「索尔德林·霜叶」 |
| [notes.md](notes.md) | 按源文件分节的实现依据与引擎限制 |
| [ids.md](ids.md) | ID、状态键、文件命名、专名中英对照 |
| [icon-prompts.md](icon-prompts.md) | 还要出的图、已收到的源图、提示词与规格 |
| [handoff-star-temple-modeling.md](handoff-star-temple-modeling.md) | 群星圣殿地图模型：版本、游戏源码、复现链、待办 |
| [handoff-oath-ring.md](handoff-oath-ring.md) | 誓约石环模型：版本、游戏源码、复现链、待办 |
| [names.md](names.md) | 城市名与人物备用池（手工维护） |
| [dialogue-draft.md](dialogue-draft.md) | 台词与原著出处对照（手工维护；游戏内文本以 `src/Texts/` 为准） |

## 数值模型

[balance-analysis.md](balance-analysis.md) 是合并后的比较报告，按 v0.4 输入计算，与现行数值的差别写在它开头。输入 `balance-baseline.json`，结果 `balance-results.json`、`diplomacy-results.json`，原版强化改良的来源见 [research-improvements-v0.4.md](research-improvements-v0.4.md)。

在项目根目录复算：

```powershell
python tools/balance_model.py
python tools/diplomacy_model.py
python tools/build_balance_analysis.py
python tools/validate_docs.py
```

前三条覆盖上面的结果文件和 `balance-analysis.md`。`validate_docs.py` 只读：检查本地链接、模型关键值、城市名去重（`names-pool.json`），并对照素材库 `Civ6 modding/黎明之剑-素材/小说` 逐字核对短引（`dialogue-source-check.json`）。

`tools/build_names_document.py`、`tools/build_dialogue_document.py` 会整篇覆盖 `names.md`、`dialogue-draft.md`，这两篇以手工维护的内容为准，不要运行。

## 原著考据

- [原著考据](lore-notes.md)：早期问题、盟约与原初精灵。
- [地名与命名广搜](research/names-places-breadth.md)、[王庭与对白广搜](research/court-dialogue-breadth.md)、[圣殿、自然与军制广搜](research/temple-nature-breadth.md)。
- [女皇视觉参考](research/queen-visual-reference.md)、[精灵人名补充](research/elf-names-extra.md)。

## 历史版本

旧版策划稿、建模过程记录、派工回执与被合并的笔记在 git 提交 `68d68b4` 的 `docs/` 里，例如 `git show 68d68b4:docs/archive/master-plan-v0.4.md`。历史版本不作实现依据。
