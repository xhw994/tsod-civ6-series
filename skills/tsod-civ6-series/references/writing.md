# 文本：考据、措辞、命名、术语

LOC tag、语言代码、控制码、`UpdateText` 这些通用写法在 `civ6-modding/domains/text/index.md`；本文件只写本系列的规矩。

## 1. 考据：先查原著，引用写章节

全文在素材库 `小说/` 的六卷 txt（UTF-8，章节标题是 `第NNNN章 标题`，共 1594 章）。用本技能的脚本查，别整卷读进上下文：

```bash
python scripts/novel_grep.py 罗塞塔 --chapters          # 哪些章提到，按章计数
python scripts/novel_grep.py "冬狼堡" --limit 20        # 命中行 + 前后文，带出处
python scripts/novel_grep.py "只要你活着" --verify       # 原句逐字核对；找不到返回 1
python scripts/novel_grep.py --chapter 1024 --lines 60  # 读一章的开头
```

- 出处格式：`卷4，第1028章《默契》，14827行`（脚本直接给出）。master plan 的「原作出处」表至少写到章号；台词、引语再加卷与行。
- 广搜（某个人的全部台词、某国的全部地名）派子代理按章检索，每个情境带回 3 条候选与行号，主会话只看候选表。
- 原著没有的场景（向普通国家宣战、被彻底消灭）写明是「迁移创作」，不冒充原句。
- 素材库 `小说/名字.md` 有按国家整理的城市名与人名，附检索正则；`.epub` 只作备查。

## 2. 效果文本、百科与台词

用户定的规矩（提丰 test-log 10-19、10-23）：

- **效果文本**（能力、单位、建筑、区域的 `_DESCRIPTION`）：只写效果，**不用第二人称**（不写「你」「你的」），**不写介绍性文字**。照官方句式：「提丰的特色建筑，替代工厂。+6 生产力……」。介绍和原著背景一律放百科。
- **一个领袖能力只有一个名字**（如「凡人的韧性」）。不给它拆子名称，原著里的地名、概念（黄昏宫殿等）只能在百科里出现。通知摘要也用这个名字。
- **百科**：原创行文，依据原著改写，章节记在 master plan 出处表。人物、地点页放在本 mod 的百科分组（如 `TSOD_TYPHON_PEOPLE` / `_PLACES`）。
- **外交台词**：先做对照表 `docs/dialogue-draft.md`（情境 | 现台词 | 拟定台词 | 出处 | 契合度），用户逐条点头后再写进 SQL。改写的原则：保留原句的标志性措辞和语气，改成对玩家说话，不整段照搬；契合度分「高（情境同构）/ 中（需迁移）/ 保留」。用户没采用的那条照原稿留着，并记进 test-log 的决定表。
- **通知**：Gameplay Lua 发通知用官方的 `NotificationTypes.USER_DEFINED_1..9`，不登记自定义通知类型（实机不显示，见 `civ6-modding/domains/lua/index.md`）。每个 mod 在 `docs/ids.md` 里登记各编号的用途，别让两个功能共用一个编号。

## 3. 中文用官方译法

游戏里已有的概念，中文照官方简体中文文本写，不自创：晋升写「免费升级」（官方：「单位初始便获得一次免费升级」），特色建筑的特性名写「日本特色建筑：电子厂」这种格式。
动笔前在官方文本里搜一次（`civ6-modding` 技能的 `gamefiles_grep.py "免费升级" --kind xml --scope all`；英文同理搜 `Text/en_US`），做法见 `civ6-modding/domains/text/index.md`「游戏术语照官方译法」。

## 4. 专名的中英对照

- **官方英译本优先**：素材库 `英文版/` 是官方英译本（Atlas Studios，书名 Sword of Dawnbreaker，缩写 SoD；不再写 The Sword of Dawn、TSOD）。英文专名以 `英文版/译名对照.md` 为准；表里没有的，先在 `Sword_of_Dawnbreaker_Ch1-1319.txt` 里查：取中文词所在的章，在同一章里看相同段落序号的英文段落（对章方法见 `英文版/README.md`）。译本只译到中文第 1313 章，之后的章节没有官方写法，才自拟，并补进译名对照。游戏机制名（Great Scientist、Eureka 等）仍照 Civ6 官方文本。
- 每个 mod 的对照表在它 `docs/ids.md` §6，与译名对照冲突时以译名对照为准（「中文 | 英文」两列，`A / B` 的格按位置配对）。子代理写英文一律照表，表外新造的专名写进回报，由统筹者补登。
- **跨 mod 一致**：同一个人、地、组织在所有系列 mod 里只有一种写法。动笔前、发版前各跑一次：

  ```bash
  python scripts/term_check.py <塞西尔仓库> <提丰仓库> <梦境之城仓库> <白银帝国目录>
  python scripts/term_check.py <仓库…> --find 高文       # 某个名字在各 mod 里怎么写
  python scripts/term_check.py <仓库…> --dump            # 新 mod 起 §6 时的底稿
  ```

  它读各仓库的 §6 和全部文本 SQL 里的名字类 tag，列出「一个中文名两种英文」「一个英文名两个中文」，并标出处。是不是错由人判断（城名「塞西尔城」与文明名「塞西尔」都译 Cecil 就是待定项）。
- 已有的英文译名照抄：`Gawain Cecil`（不是 Gavin）、`Rosetta Augustus`、`Aldernon`、`Winterhold`……新 mod 先 `--find` 再定。

### 城市名的英文

提丰 ids.md §7.1 定下的规则，新 mod 照用：

- §6 已定的照抄；有通行译名的用通行译名；常见西文名用原名。
- 译本有的照译本（郡 County：Hall County、Enqihok County；岛 Island：Tasos Island；Mobius Port）；自拟的才意译：镇 → Town、郡 → County。
- 「X堡」译本里 Fortress、Castle、hold 都有（Winterwolf Fortress、Silver Castle、Winterhold），先查译本。
- 音译跟译本的拼法，不自己推（奥尔德南 Aldernon、奥兰戴尔 Orlandeau、赫蒂 Heidi、赛琳娜 Selena Gerfen）；译本里同一个名字有两种拼法时，选次数多的。
- 同源的名字保持同源（杜沃松 Duvosson / 杜松 Dusson，苏提姆 Sutim / 苏提尼 Sutini）。
- 城市英文名由子代理拟、用户过目后才算定。

### 英文校对

发版前出一份 `docs/en-proofread.md`：表格列「LOC tag | 现文 | 建议 | 原因」，原因打标签（Term / Grammar / Idiom / Style / Accuracy / Clarity / Consistency），可选的润色单独标出。依据是上面的规矩、§6 术语表和官方 `Text/en_US` 的措辞（官方是美式拼写，特性名用族名形容词：`Japanese unique building: …`）。用户批准后整表应用。

## 5. 命名与被否掉的名字

- 动手前先查用户否掉过什么：本 mod `docs/test-log.md` 的「用户已定的规则与决定」表、master plan 的「修订记录」与「决定汇总」（「明确不做」「取消」）、`docs/projects.md` 的「不做」表。
- 否掉的名字、设计、联动**不要再写回**文本、通知、文档或新方案里（例：提丰领袖能力的子名称「何不用之」；梦境之城宜居度联动）。拿不准就问。
- 发版前 grep 一遍：

  ```bash
  grep -rn "何不用之" src/ docs/README* README*      # 换成本 mod 决定表里否掉的每个名字
  ```

- 实现不了的设计不要自己改成「未生效」「不适用」写进文本或文档；继续想办法，真要降级就明确问用户（见 SKILL.md 铁律）。
