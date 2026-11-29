# 白银帝国文档入口

2026-11-09。首批功能补全与美术接入已部署，候选 `main@1ce608c` 通过独立离线验收，待用同一包集中实机。群星圣殿地图模型是整舰 v017，已装进本地模组，实机外观验收待做。各包现状见 [项目进度板](project-status.md)。

## 接手项目

总调度会话从 [session prompt](session-orchestrator-prompt.txt) 启动。它按进度板派工，由执行、整合和独立验收代理交回结果。Codex 原生子代理与 OMP 使用同一份工作单格式。

工作包执行者按 [实现计划](impl-plan.md) 查包范围、依赖和验收，按 [策划定稿](master-plan.md) 查规则，按 [ID 与文件契约](ids.md) 查登记。过程证据记在 [test-log.md](test-log.md)，当前状态集中维护在进度板。

OMP 内部用当前会话的 `task`，跨宿主时交接同一张工作单。CLI 参数以本机可用版本为准。参考 [OMP task](https://github.com/can1357/oh-my-pi/blob/main/docs/tools/task.md) 和 [CLI 帮助](https://github.com/can1357/oh-my-pi/blob/main/docs/cli-reference.md)。

## 现行文档

| 文档 | 用途 | 状态 |
|---|---|---|
| [master-plan.md](master-plan.md) | 一页纸、原作、能力、特色内容、美术、实现评估、命名与决定；按提丰格式 | v1.0定稿，唯一当前策划入口 |
| [impl-plan.md](impl-plan.md) | 工作包、实际源码证据、P0原型、集成验收、失败备选与删除门槛 | 实现计划，保留全部已定功能 |
| [ids.md](ids.md) | 内容、文件、状态机与LOC预留契约 | 实现以此登记 |
| [test-log.md](test-log.md) | 文档/模型/引语检查记录、各工作包验收记录与实机记录边界 | 不把数学QA当游戏测试 |
| [balance-analysis.md](balance-analysis.md) | 统一模型：林地/人口/俄罗斯/强化改良/文美/旅游/外交/遗产 | 由v0.4 JSON重建 |
| [balance-model.md](balance-model.md) | 林地、文美与额外旅游的v0.4可复算模型（输入`balance-baseline.json`，结果`balance-results.json`） | 数学结果，不是游戏数据库 |
| [diplomacy-model.md](diplomacy-model.md) | 神圣盟约外交支持模型（结果`diplomacy-results.json`） | 数学结果，不是游戏数据库 |
| [names.md](names.md) | 城市名与人物备用池；写入游戏的城市名和市民名见 §2 | 原著性质与出处逐项标注 |
| [dialogue-draft.md](dialogue-draft.md) | 21条逐字原句与Civ外交改写逐项区分（出处核对`dialogue-source-check.json`） | 台词稿；是否已写入游戏以test-log.md为准 |
| [lore-notes.md](lore-notes.md) | 原著考据：早期问题、盟约与原初精灵详细核查 | 命名边界与原著事实依据 |
| [assets-needed.md](assets-needed.md) | A01–A26源图与派生资产缺口、现有图片线索、3D/音频 | 可直接按编号给素材路径 |
| [icon-prompts.md](icon-prompts.md) | 待生成的19项图片：图标、背景、历史时刻、可选表情；中英提示词、底色、验收 | 交给用户用外部工具出图 |
| [art-prompts.md](art-prompts.md) | 成年女皇立绘、圣殿整模/部件/一致多视图的详细提示词 | 可复制给出图AI，再送Tripo |
| [art-production-plan.md](art-production-plan.md) | 两张参考图核对、外部模型/Tripo/Blender/Civ6转换路线 | 背景借用与组合素材已获用户确认；语音取消 |
| [generated-art-2026-10-28.md](generated-art-2026-10-28.md) | 已确认女皇v4，以及头像/圣殿/四种部件的源图、实际提示词、输入关系 | 首批六张源图；部件进度见handoff与model-specs |
| [model-specs.md](model-specs.md) | 分件 tris 预算、Tripo 拓扑/UV/贴图与 LOD、骨架路线 | 分件预算与生成参数；实测面数见 3D 交接 |
| [handoff-star-temple-modeling.md](handoff-star-temple-modeling.md) | 群星圣殿当前模型、游戏源码与安装、复现链、待验项 | v017，实机验收待做 |
| [handoff-oath-ring.md](handoff-oath-ring.md) | 誓约石环当前模型、游戏源码与安装、待验项 | 实机验收待做 |
| [star-temple-finish-v001.md](star-temple-finish-v001.md) | v012 配色与下壳修整、单件 GLB 及装配验证 | 历史证据，当前版本见 3D 交接 |
| [star-temple-hull-v02.md](star-temple-hull-v02.md) | 船体材质、开边定位、PBR烘焙、GLB独立重开记录 | 用户已认可v02船体；保留已知开边问题 |
| [star-temple-palace-v002.md](star-temple-palace-v002.md)、[star-temple-engine-v001.md](star-temple-engine-v001.md)、[star-temple-garden-v002.md](star-temple-garden-v002.md) | 分件生成与独立验证记录 | 历史证据，当前版本见 3D 交接 |
| [star-temple-cleanup-v003.md](star-temple-cleanup-v003.md) | 对照设定图做过的八件装配清理 | 历史候选 |

## 复算

在项目根目录运行：

```powershell
python tools/balance_model.py
python tools/diplomacy_model.py
python tools/build_balance_analysis.py
python tools/build_names_document.py
python tools/build_dialogue_document.py
python tools/validate_docs.py
```

输出只写本项目docs。每个脚本整篇覆盖自己的输出文件：`balance_model.py`写`balance-model.md`/`balance-results.json`，`diplomacy_model.py`写`diplomacy-model.md`/`diplomacy-results.json`，`build_balance_analysis.py`写`balance-analysis.md`，`build_names_document.py`写`names.md`/`names-pool.json`，`build_dialogue_document.py`写`dialogue-draft.md`/`dialogue-source-check.json`，`validate_docs.py`写`documentation-check.json`。这些文档已有手工修改时，先备份再运行；`names.md`以手工维护的内容为准时不要运行`build_names_document.py`。`validate_docs.py`还读取项目上级目录`Civ6 modding/黎明之剑-素材/小说`下的原著文本核对短引，并核对`archive/master-plan-v1.0.md`与`master-plan.md`逐字节相同。

两份`balance-*.json`/`diplomacy-results.json`是数学输入/结果；不是游戏数据库。版本化v0.2/v0.3模型脚本单独运行会重写同名分项报告，日常请用上列当前入口。

## 原始研究与历史

- [地名/命名广搜](research/names-places-breadth.md)：60项候选，含归属与美术/音乐意象。
- [王庭/对白广搜](research/court-dialogue-breadth.md)：人物、场景与女皇原句定位。
- [圣殿/自然/军制广搜](research/temple-nature-breadth.md)：40条素材。
- [女皇视觉参考](research/queen-visual-reference.md)：誓约石环插画与原著外貌证据。
- [精灵人名补充](research/elf-names-extra.md)：已有名单之外的原著人名证据。
- [原著考据](lore-notes.md)：早期问题、盟约与原初精灵详细核查。
- [机制审计](mechanic-audit.md)（v0.4版）与[强化改良研究](research-improvements-v0.4.md)：数值来源背景，由balance-analysis与balance-model引用；实现链新增证据以impl plan §8为准。
- [独立方案对比](对比与建议.md)：独立版与v1.0的逐条对照，采纳项已并入master-plan.md。
- 当前策划入口始终是master-plan.md；旧版策划稿见下方归档。

尚未因“确信无法实现”删除任何已定功能。后续若验证失败，按impl plan §9记录；不要把历史方案、备选路线和当前定稿混成一个实施目标。

## 归档

`archive/`只存历史稿，不作实现依据；其中文件之间的相对链接按原位置写成，可能已不可用。

- 旧版策划稿：[v0.1](archive/master-plan-v0.1.md)、[v0.4](archive/master-plan-v0.4.md)、[v1.0美术补入前](archive/master-plan-v1.0-before-art.md)、[v1.0定稿快照](archive/master-plan-v1.0.md)、[独立版](archive/master-plan-独立版.md)。
- 机制审计：[v0.1](archive/mechanic-audit-v0.1.md)。
- v0.4研究：[旅游研究](archive/research-tourism-v0.4.md)、[单位与花园研究](archive/research-temple-garden-v0.4.md)。
- 圣殿建模过程记录：[历史交接](archive/handoff-star-temple-modeling-history.md)、[主殿拓扑精简试验v004](archive/star-temple-palace-topology-v004.md)、[Tripo内置浏览器DCC断开诊断](archive/tripo-iab-bridge-diagnosis-20261029.md)、[部件生成循环提示词](archive/continue-tripo-component-prompt.txt)、[短入口提示词](archive/continue-star-temple-prompt.txt)。
- 旧版考据：[lore-notes v0.2](archive/lore-notes-v0.2.md)。
