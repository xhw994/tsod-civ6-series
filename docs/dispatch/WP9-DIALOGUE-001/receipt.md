# WP9-DIALOGUE-001 执行回执

基线 `main@d82ad94c069eb19ae8a31141ccc58bacece1a319`。OMP 用实际 `google-antigravity/gemini-4-argon` 生成两份 SQL 及初版自测，随后超时。证据位于本单 `omp-session/2026-11-09T04-19-48-711Z_01a1be88-a567-7151-883d-37c3fbabf895.jsonl`，第 427 行记录 `aborted / Deadline exceeded`。Codex 承接文字复核、必要修正、复跑和本回执。实机未测，主工程及部署未改。

| 当前文件 | SHA-256 | 分工 |
|---|---|---|
| `src/Texts/TsoDSE_Text_Diplomacy.sql` | `92051E6CA78BA5299139E516136F79C22FCD2D01E7F53CC06C687D0D99390DF3` | OMP 交付，Codex 原样保留。41 个双语 LOC，含原稿 31 个场景和额外 10 个外交位。 |
| `src/Texts/TsoDSE_Text_Pedia.sql` | `D317BD33107CF0DBC57E3A8EC14F1012633AC37EF0F3B64D61F90C931C2944D5` | OMP 生成 27 个双语 LOC，原哈希 `7D728A3D51DDA241D730A5736090DA082642591781A7C11A84927908E5EDE248`。Codex 修订女皇条目的实效摘要，将增长减益与信仰产出分开，说明旅游对应相邻且己方拥有的未改良树林/雨林，并明确花园只在圣殿主动坠毁或战斗阵亡后开放。民族性英文删去“每位居民均持武器”的过度引申。LOC 身份与段落数量不变。 |

## 原著与专名

- Q10 作为文明历史引言，卷5第1124章《指向废土》5198 行。Q15 作领袖百科引语，卷5第1310章《崛起》14952 行。两处中文片段逐字核对。
- Q19 卷5第1075章《不曾记载的历史》2445 行，原句用于制止传教相关位。Q20 卷6第1409章《善后与恢复联系》4878 行，原片段补句号放在接受使馆。两条的英文为此项目翻译，适配的外交场景是改写。
- Q21 卷5第1075章2450 行已查实原句。官方 `Base/Assets/Gameplay/Data/Schema/Diplomacy_Tables.xml:3–10` 的 DiplomacyStatements 维度为 Type、SubType、Initiator、Leader、Mood，无会谈对手字段。现有白银通用文本未写入高文专称。官方 `GreatNegotiators_Leaders.xml` 的 `REQUIRES_PLAYER_IS_LINCOLN` 和提丰定向好感证明可按领袖配态度说明，尚无按对手派发该问候的证据。只有可隔离 `LEADER_TSOD_GAWAIN_CECIL` 的实现与非高文对照通过后，再接专用问候。
- 白银民族性两段逐字片段位于卷5第1174章7821 行和卷6第1366章2753 行。女皇情报一句见卷5第1076章2496 行。大国重任见卷5第1310章14980 行。百科主体为原创转述，各条的章节范围保留在 SQL 注释，暂定英文专名按现有白银词汇承接。原版 `LOC_BUILDING_GROVE_NAME` 简中为“古树林”，百科沿用。

## 整合请求

1. 将两份 SQL 注册为 IG UpdateText Content，沿用常规文本动作。现有 FE 白名单服务建局项目，未找到这两份文件的前端选人依赖。官方 `Base/Assets/UI/FrontEnd/LoadScreen.lua:287–290,308–310` 自动查 `LOC_LOADING_INFO_<LeaderType>`，`LoadingInfo.LeaderText` 可覆盖。可沿用提丰显式接线，也可保留官方自动分支，实机检查中文与英文加载页。
2. 由整合代理在 `src/Core/TsoDSE_Leader.sql` 已插入 Leaders 行之后登记 `INSERT INTO LeaderQuotes (LeaderType, Quote) VALUES ('LEADER_TSOD_BELSETIA_MORNINGSTAR', 'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_QUOTE');`。`CivilopediaPage_Leader.lua:161–166` 从 LeaderQuotes 逐行显示引语，字段定义在 `01_GameplaySchema.sql:1912`。QuoteAudio 留空。文明开篇引语是历史段落，使用现有章节规则。两个项目在官方 Civilopedia.xml:262 属 WONDERS 的 Projects 页，376 行为 Project 注册 HISTORY 章节。

## 自测与验收边界

- OMP 在中断前留下 `evidence/self-test-report.json`。报告哈希对应 OMP 两份初稿，记录 31/31 原稿位匹配、41/41 外交模板、控制码、13 份 SQL 无重复以及临时隔离构建与结构检查。该临时候选的 Pedia 为旧哈希，不能替代本轮最终整合构建。
- Codex 从项目根运行 `python -X utf8 -B docs/dispatch/WP9-DIALOGUE-001/evidence/check_dialogue_codex.py`，结果 `evidence/codex-replay.json`。13 份文本 SQL 无重复语言/tag 对，候选 68 个 tag 的 136 行双语完整。41 个外交 tag 均可从 XP2 的 `DiplomacyStatements.StatementText` 得到。13 份 SQL 在 DebugLocalization 内存副本重放通过。DebugGameplay 内存副本回放文明、领袖及建议的 LeaderQuotes 后，外键违例 0，并能查到双语引语与加载文本。
- Codex 复跑 civ6-modding `scripts/check/loc_audit.py <项目>/src` 通过，静态工具识别的 206 个项目 tag 均双语。引语来源与 tag 可静态确认，游戏是否选择这些行仍待实机。
- 最短实机复验使用同一冻结候选，在中英文分别打开女皇、文明、圣殿和两个项目百科，核对引语、段落和加载页。普通陌生领袖初见贝尔塞提娅，检查初见、常规问候、至少一个使团/使馆和议程语句，条件允许时再触发 Q19 与 Q20。按日志、截图和候选版本记录。高文专用问候留待单独证实定向链。
