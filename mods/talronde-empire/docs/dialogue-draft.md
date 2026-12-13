# 塔尔隆德三位领袖外交台词、成年礼历史时刻与通知文案

2026-12-13。三位领袖（安达尔 Speaker Andar、赫拉戈尔 Heragor、龙神恩雅 Dragon God Enya）的基础外交台词、系列联动问候、成年礼独特历史时刻与通知中英文案，对应 issue #68。配套 [master-plan](master-plan.md) §8 与 §7.5、[原著考据](lore-notes.md)。台词按 `docs/writing.md` 的做法先做对照表，**用户逐条点头后才写进 SQL**；游戏内文本以后落在 `src/Texts/` 下。下文除逐字短引（Q 编号）外，全部是依据原著的改写或迁移创作，不冒充原句。

## 1. 口吻与边界

### 1.1 三位领袖的口吻

| 领袖 | 口吻 | 写作上避免 |
|---|---|---|
| 安达尔 | 苍老、温和、带笑，说话慢而周全；对后辈像长者，对外族像迎宾的主人，对神明恭敬却不盲从；务实，先肯定，再补一句「还有一个问题」。秘银宝库议长，账目分明 | 写成冷酷的放贷人；写成对神明唯命是从 |
| 赫拉戈尔 | 严肃、克制、低沉；称客人「阁下」，话少而准，遇到不愿回答的问题会换个说法绕开；关键时刻下令干脆 | 写成滔滔不绝；把对神明的「吾主」用在外交对象身上 |
| 恩雅 | 平静、温和、好奇，偶尔带笑，偏爱「母亲」这个角色；神性与母性并存，知道自己是龙族的枷锁 | 写成冷漠高傲的「高远淡漠」（F34）；用 Q26「神会驱散你的疲惫和伤痛」当她的话 |

### 1.2 规矩

- **说话人**：Q26「神会驱散你的疲惫和伤痛」（卷3，第0689章，7683行）是安达尔对梅丽塔说的，不是恩雅或大护盾说的（F33）。恩雅的台词与文本一律不引用它；领土内回血的意象若要出处，标安达尔，或另找恩雅的句子（§8）。
- **无原著场景的一律标「迁移创作」**：原著没有向普通国家宣战、被灭亡、向普通国家求和的场面，这类台词只借口吻与相近情境，不冒充原句。
- **改写原则**：保留原句的标志性措辞与语气，改成对玩家说话，不整段照搬；一句台词依据多条短引时，全部列在「依据」列。
- **第二人称**：外交台词是人物说话，可以称「你」「阁下」；历史时刻与通知属于游戏文本，不用第二人称（§5、§6 全文已核）。
- **原文里的 k**：原著用 `k` 指代神明，台词一律写「神明」或「龙神」。
- **恩雅的时间线**：恩雅的外交台词只取成年礼之前、或不依赖成年礼的材料；成年礼之后的句子（Q15–Q17、Q64–Q68）不用于外交台词，Q64 版的联动句记在待定表（§4.2）。恩雅取消成年礼的理由未定（F30，§8）。
- **议程方向未定**：议程名称与取值由 D11 决定。KUDO_EXIT 与 WARNING_EXIT 两行按拟定方向写（安达尔：信用与还账；赫拉戈尔：向星空迈进；恩雅：稳定与试错余地），议程定下后同步改。
- **契合度**：高 = 原著情境与游戏情境几乎同构；中 = 情境相近，需要迁移；迁移创作 = 原著没有同构场景，只借口吻。
- **英文**：专名取官方英译（Talronde、Agondale、Dragonkin、Mithril Vault、Omega、Great Shield 等）；评议团暂写 the Council，不带国名，避开与奥古雷五王评议团相混（§8）。

## 2. 逐字短引（Q01–Q68）

编号沿用[广搜](research/lore-quotes-breadth.md)，每条用 `python3 tools/novel_grep.py "<短引>" --verify` 核对，结果在 [dialogue-source-check.json](dialogue-source-check.json)。Q69–Q87（梅丽塔、秘银宝库）见 [lore-notes](lore-notes.md) §3、§9。

### 2.1 成年礼（Q01–Q17）

| 编号 | 短引 | 说话人 | 场景与口吻 | 出处 |
|---|---|---|---|---|
| Q01 | “授权指令——成年礼。” | 安达尔 | 安达尔，心灵王座大厅里老龙一声嘶吼，是启动词 | 卷4，第1024章《史无前例》，14645行 |
| Q02 | “欧米伽，你自由了！！” | 安达尔 | 安达尔，紧接上句，对机器说话 | 卷4，第1024章《史无前例》，14646行 |
| Q03 | “你们准备好了么？” | 恩雅 | 恩雅，神明漠然平静，声音像跨越百万年的寒风 | 卷4，第1025章《成年礼》，14655行 |
| Q04 | “纵使这会让你们成为欧米伽的一部分？” | 恩雅 | 恩雅，追问代价 | 卷4，第1025章《成年礼》，14657行 |
| Q05 | “只要砸碎锁链，总有新的苗木会从废墟中生长出来” | 赫拉戈尔 | 赫拉戈尔，艰难站直后的回答，克制而坚定 | 卷4，第1025章《成年礼》，14658行 |
| Q06 | “我们会成为泥土，而种子……早已种下。” | 赫拉戈尔 | 赫拉戈尔，同一句的后半 | 卷4，第1025章《成年礼》，14658行 |
| Q07 | “那么今天……你们成年了。” | 恩雅 | 恩雅，张开双手宣告 | 卷4，第1025章《成年礼》，14659行 |
| Q08 | “迟到了一百八十七万年的成年之日” | 叙述 | 叙述句，不是对白 | 卷4，第1025章《成年礼》，14665行 |
| Q09 | “时代变了，可我们没告诉你” | 罗塞塔 | 罗塞塔，对神之眼，愉快而轻松 | 卷4，第1025章《成年礼》，14698行 |
| Q10 | “抬起头，你们本身就是龙！” | 巴洛格尔 | 巴洛格尔，化龙升空前对龙裔的呼喊 | 卷4，第1031章《撕裂之战》，14998行 |
| Q11 | “从今往后，龙裔便可自称为龙了” | 戈洛什·希克尔 | 戈洛什·希克尔爵士，送别巴洛格尔 | 卷4，第1031章《撕裂之战》，14997行 |
| Q12 | “让这些幻影解脱吧，他们已经长驻在我们心中了。” | 赫拉戈尔 | 赫拉戈尔，授权安达尔激活引擎，不回头 | 卷4，第1032章《永恒的尽头》，15092行 |
| Q13 | “迈向星空就是最大的反击” | 赫拉戈尔 | 赫拉戈尔，飞船被错乱之龙攀爬时的喊话 | 卷5，第1033章《沐浴星光》，40行 |
| Q14 | “我们花了一百多万年，等的就是这一刻” | 巴洛格尔 | 巴洛格尔，操纵引擎时的呼喊 | 卷5，第1033章《沐浴星光》，50行 |
| Q15 | “从今往后……你们就要自己走了。” | 恩雅 | 恩雅，漂浮残骸深处的声音，温柔而不舍 | 卷5，第1033章《沐浴星光》，68行 |
| Q16 | “外面的世界很危险，保护好自己。” | 恩雅 | 恩雅，接上句，母亲式叮嘱 | 卷5，第1033章《沐浴星光》，70行 |
| Q17 | “不要忘了偶尔回头看看……” | 恩雅 | 恩雅，道别的最后一句；赫拉戈尔每次答「是，吾主」 | 卷5，第1033章《沐浴星光》，72行 |

### 2.2 安达尔（Q18–Q34）

| 编号 | 短引 | 说话人 | 场景与口吻 | 出处 |
|---|---|---|---|---|
| Q18 | “我们已经很多很多年不曾正式邀请过异族来到这里了” | 安达尔 | 迎接高文，承认塔尔隆德多年封闭，语气温和 | 卷4，第0949章《龙，祭司》，9720行 |
| Q19 | “高文·塞西尔这个变数，确实有点不一样” | 安达尔 | 听完梅丽塔汇报后评价外来者，好奇多于戒备 | 卷3，第0689章《安达尔议长》，7666行 |
| Q20 | “他当年那次出航是受了谁的指引，我们至今还未调查清楚” | 安达尔 | 同一段，对高文的身世存疑 | 卷3，第0689章《安达尔议长》，7666行 |
| Q21 | “精灵的白银帝国也在逐渐‘解冻’” | 安达尔 | 向梅丽塔列举「变数」，评价白银 | 卷3，第0689章《安达尔议长》，7664行 |
| Q22 | “他们也陷入了和我们类似的技术泥潭” | 安达尔 | 同一段，白银与塔尔隆德处境相似 | 卷3，第0689章《安达尔议长》，7664行 |
| Q23 | “人类的提丰帝国同样在产生规模巨大的变化” | 安达尔 | 同一段，评价提丰 | 卷3，第0689章《安达尔议长》，7664行 |
| Q24 | “目前的接触等级已经够高了，暂时没有提升的必要” | 安达尔 | 谨慎的外交判断，先与欧米伽交换数据再开口 | 卷3，第0689章《安达尔议长》，7662行 |
| Q25 | “我反而希望你能长久地保持这份好奇心” | 安达尔 | 对莽撞的年轻后辈，宽厚中带界线 | 卷3，第0689章《安达尔议长》，7681行 |
| Q26 | “神会驱散你的疲惫和伤痛” | 安达尔 | 觐见前对梅丽塔说，神明赐福的说法（issue #77 回血意象的出处，说话人是安达尔） | 卷3，第0689章《安达尔议长》，7683行 |
| Q27 | “可是还有一个问题，你们有没有想过？” | 安达尔 | 战后营地里先肯定再追问，不抱怨 | 卷5，第1052章《一点光亮》，1161行 |
| Q28 | “我建议至少两个龙认领一枚龙蛋，或结成小组共同养育” | 安达尔 | 战后分配龙蛋的办法，务实 | 卷5，第1052章《一点光亮》，1172行 |
| Q29 | “等价交换啊……现在我们可是欠下许多债务了。” | 安达尔 | 听完赫拉戈尔谈洛伦的援助，苦笑 | 卷5，第1054章《乍现》，1277行 |
| Q30 | “我们本应该成为他们的庇护和指引” | 安达尔 | 谈圣龙公国的龙裔替龙族承担太多，自责 | 卷5，第1054章《乍现》，1294行 |
| Q31 | “‘旅游业’……这可真是个值得怀念的词汇了” | 安达尔 | 听高文的建议，怀念塔尔隆德还不「停滞」的年代 | 卷5，第1121章《大使小姐》，5003行 |
| Q32 | “要再看两眼么？启动之后，就再也看不到他们了。” | 安达尔 | 启动飞船前问老友，轻声，不舍 | 卷4，第1032章《永恒的尽头》，15090行 |
| Q33 | “感慨的时间就到此为止吧，我们还要完成最后一步” | 安达尔 | 打断叙旧，催促 | 卷4，第1032章《永恒的尽头》，15074行 |
| Q34 | “留在星球表面的同胞们……造不出第二艘塔尔隆德号。” | 安达尔 | 飞船升空后的低声感叹 | 卷5，第1033章《沐浴星光》，61行 |

### 2.3 赫拉戈尔（Q35–Q47）

| 编号 | 短引 | 说话人 | 场景与口吻 | 出处 |
|---|---|---|---|---|
| Q35 | “你们可以直接称呼我的名字，赫拉戈尔” | 赫拉戈尔 | 接引高文一行去上层圣殿，礼貌而简短 | 卷4，第0949章《龙，祭司》，9776行 |
| Q36 | “恰恰相反，k并不喜欢星空。” | 赫拉戈尔 | 琥珀赞叹圣殿适合看星，他一晃身子后纠正；恩雅与星空关系的直接出处 | 卷4，第0950章《龙的神明》，9801行 |
| Q37 | “塔尔隆德是一个足够富足的家园，并没有离开的必要” | 赫拉戈尔 | 回答高文，不正面回答自己是否出过国 | 卷4，第0950章《龙的神明》，9794行 |
| Q38 | “比起学习一门语言，倒是理解一个异族的思维方式更困难一些” | 赫拉戈尔 | 淡然谈通用语，外交式的客气 | 卷4，第0950章《龙的神明》，9792行 |
| Q39 | “从现在开始的三分钟内，我们都在神明的视线之外。” | 赫拉戈尔 | 捏碎护符投影后对安达尔说，密谋的开端 | 卷4，第0968章《变局开端》，11045行 |
| Q40 | “那就学，从头学” | 赫拉戈尔 | 龙族不会孵蛋时的决断 | 卷5，第1052章《一点光亮》，1169行 |
| Q41 | “从零开始，从孵化后代开始” | 赫拉戈尔 | 战后重建的第一步，语气低沉而肯定 | 卷5，第1052章《一点光亮》，1171行 |
| Q42 | “一切已经改变了，历史不会在这里重复” | 赫拉戈尔 | 一百八十七万年前没有挡住神明，今日不同 | 卷4，第1032章《永恒的尽头》，15061行 |
| Q43 | “我用了一百多万年来尝试破解‘k’说出的每一条隐喻” | 赫拉戈尔 | 谈神明的第三个故事，坦承自己仍不懂 | 卷5，第1056章《回暖》，1375行 |
| Q44 | “对龙族而言，我们所认知的众神已经离去了。” | 赫拉戈尔 | 面对神明遗留的龙蛋，判断它不是回归预兆 | 卷5，第1056章《回暖》，1383行 |
| Q45 | “我们必须在承认现实的前提下采取行动。” | 赫拉戈尔 | 对巴洛格尔，拒绝等一个不存在的十年 | 卷6，第1514章《不曾止步》，10621行 |
| Q46 | “您可以在这片土地上多停留些日子，耐心等待转机出现。” | 赫拉戈尔 | 对失忆的冒险家，礼貌而留有余地 | 卷5，第1195章《无姓之人》，8867行 |
| Q47 | “导航员安达尔，我授权你激活引擎” | 赫拉戈尔 | 舰长对导航员下令，是 Q12 的前半 | 卷4，第1032章《永恒的尽头》，15092行 |

### 2.4 恩雅（Q48–Q68）

| 编号 | 短引 | 说话人 | 场景与口吻 | 出处 |
|---|---|---|---|---|
| Q48 | “对我而言，出乎意料的事情比万事尽在掌握要更加难得。” | 恩雅 | 高文问是否兴师问罪，她笑着回答，是赞赏 | 卷4，第0950章《龙的神明》，9816行 |
| Q49 | “握手——这应该是凡人世界最新的礼节？” | 恩雅 | 走下圣座，对高文伸手 | 卷4，第0950章《龙的神明》，9817行 |
| Q50 | “我开始越来越欣赏你了” | 恩雅 | 对高文，带笑 | 卷4，第0951章《闲谈》，9864行 |
| Q51 | “你几乎是我见过的最有趣的人类之一了” | 恩雅 | 同一句的后半 | 卷4，第0951章《闲谈》，9864行 |
| Q52 | “那是你们的神，终究是要你们自己去面对的” | 恩雅 | 谈战神，不插手也不吝提醒 | 卷4，第0951章《闲谈》，9880行 |
| Q53 | “至少对我而言，‘母亲’这个角色更令我满意一点。” | 恩雅 | 谈神明的性别与保护者角色 | 卷4，第0959章《深入话题》，10401行 |
| Q54 | “既不知道，也不能说” | 恩雅 | 说明自己是「众神」融合的结果，仍有无法解释之处 | 卷4，第0960章《“众神”》，10489行 |
| Q55 | “保持这种警惕和果决的心态吧” | 恩雅 | 赞许高文，同时给出建议 | 卷4，第0960章《“众神”》，10458行 |
| Q56 | “这场交易需要‘象征’，赫拉戈尔就是这个象征。” | 恩雅 | 解释龙族与神明的双向枷锁 | 卷4，第0960章《“众神”》，10496行 |
| Q57 | “神确实是身不由己的……但你低估了我们‘身不由己’的程度” | 恩雅 | 讲故事之后，坦率承认自己的处境 | 卷4，第0961章《故事》，10527行 |
| Q58 | “我不得不把塔尔隆德变成了这样一个摇篮，让一切静止下来” | 恩雅 | 说明永恒摇篮是为了不失手杀光龙族（issue #77 摇篮意象的出处） | 卷4，第0961章《故事》，10573行 |
| Q59 | “何不假设你也有能力打破这片大陆上的‘摇篮’呢？” | 恩雅 | 逗高文，半真半假 | 卷4，第0962章《回响》，10586行 |
| Q60 | “第三个故事还没有发生。” | 恩雅 | 讲完两个故事后的狡黠一笑 | 卷4，第0962章《回响》，10604行 |
| Q61 | “你们该返回洛伦大陆了。” | 恩雅 | 看似逐客令，实为预警 | 卷4，第0972章《龙神的最后一个问题》，11258行 |
| Q62 | “我想和你谈谈……凡人与神明最终的落幕。” | 恩雅 | 最后一个问题的开场，认真 | 卷4，第0972章《龙神的最后一个问题》，11264行 |
| Q63 | “羡慕他们还没有走的太远，所以仍然有选择和试错的机会” | 恩雅 | 对赫拉戈尔谈高文一行，疲惫而羡慕 | 卷4，第0973章《离开与火花》，11334行 |
| Q64 | “我这一百八十七万年来只有你这么一个朋友” | 恩雅 | 对高文，重生后的坦率 | 卷5，第1236章《触碰》，11011行 |
| Q65 | “要不要尝试尝试我最近新调配出来的饮品？” | 恩雅 | 重生后的日常，对高文 | 卷5，第1236章《触碰》，11016行 |
| Q66 | “你可以直接叫我恩雅” | 恩雅 | 对赫拉戈尔，随意 | 卷6，第1499章《特殊的会面安排》，9861行 |
| Q67 | “从宇宙的尺度来看，或许我们这颗星球都还远未成年” | 恩雅 | 对两位龙族领袖，温和而宽广 | 卷6，第1499章《特殊的会面安排》，9870行 |
| Q68 | “我曾经造过一个避难所，我们所有人都知道它的结局” | 恩雅 | 比较避难所与母星屏障两个方案 | 卷6，第1500章《XX觉得你冷》，9924行 |

## 3. 外交台词候选

每位领袖 31 条，条目集与白银一致。类型键登记在各 mod 的 `src/Texts/*_Text_Diplomacy.sql`；只生成 LOC 不等于引擎会显示，默认接收对象与代表团方向分别实测。

### 3.1 安达尔（Speaker Andar）

| 情境 / 类型键 | 中文 | English | 依据 | 契合度 |
|---|---|---|---|---|
| FIRST_MEET 初次见面 | 我是评议团的议长安达尔。这里已经很多很多年不曾正式邀请过异族来访了——欢迎，请不必拘束，慢慢谈。 | I am Andar, Speaker of the Council. It has been many, many years since we last formally invited a foreign guest here. Welcome. Please be at ease, and let us take our time. | Q18 | 高 |
| VISIT_RECIPIENT 邀请来首都 | 来阿贡多尔看看吧。山巅的宫殿向来客敞开着门，评议团会备好座位。 | Come and see Agondale. The palace on the summit stands open to guests, and the Council will have a seat ready. | Q18；卷3，第0689章，7630行 | 中 |
| NO_MANS_INFO_EXCHANGE 交换首都位置 | 让两国的使者交换一份首都的方位吧。知道彼此住在哪里，本就是往来的第一步。 | Let our envoys exchange the whereabouts of our capitals. Knowing where the other lives is the first step of any friendship. | Q18 | 迁移创作 |
| GREETING 问候 | 请讲，我在听。我有个习惯，听完之后总要补上一句：这件事，你们有没有想过？ | Please, speak. I am listening. I have a habit of adding one last question afterward: have you thought this through? | Q27 | 中 |
| NEAR_INITIATOR_POSITIVE 回礼 | 这份心意，评议团收下了。秘银宝库的账目一向分明，人情也记在上面。 | The Council accepts your kindness. The Mithril Vault keeps its accounts in order, and favors are written in them too. | Q82；Q83 | 迁移创作 |
| DECLARE_FRIEND_FROM_AI 提议友谊 | 塔尔隆德也在慢慢解冻。我提议，两国先订一份友好宣言，从互相了解开始。 | Talronde is thawing too, little by little. I propose a declaration of friendship between us, beginning with getting to know one another. | Q21 | 中 |
| ACCEPT_DECLARE_FRIEND_FROM_AI 玩家接受宣友 | 很好。愿这份友好不成为谁的负担，只成为彼此的助力。 | Splendid. May this friendship be a burden to no one, and a help to us both. | Q25 | 迁移创作 |
| REJECT_DECLARE_FRIEND_FROM_AI 玩家拒绝宣友 | 我明白。再给彼此一点时间吧——塔尔隆德等得起，评议团的大门也不会关上。 | I understand. Let us give each other a little more time. Talronde can wait, and the Council's doors will stay open. | Q24 | 迁移创作 |
| ACCEPT_DECLARE_FRIEND_FROM_HUMAN 接受玩家宣友 | 我愿意接受。我反而希望，这份好奇与善意能长久地保持下去。 | I am glad to accept. I hope, if anything, that this curiosity and goodwill will last a long time. | Q25 | 中 |
| REJECT_DECLARE_FRIEND_FROM_HUMAN 拒绝玩家宣友 | 眼下的往来已经足够深入，再进一步还为时尚早。请见谅，这是评议团的谨慎。 | Our present contact is deep enough for now, and to go further would be premature. Forgive me; this is the Council's caution speaking. | Q24 | 高 |
| MAKE_ALLIANCE_FROM_AI 提议结盟 | 塔尔隆德封闭得太久，不愿再让后人只剩孤立。结盟吧——共同承担，也共享成果。 | Talronde stayed closed for too long, and we would not leave our descendants with nothing but isolation. Let us ally: share the burdens, and share what comes of them. | Q18；Q31 | 迁移创作 |
| DECLARE_WAR_FROM_HUMAN 被宣战 | 我很遗憾。龙族活得太久，见过太多无谓的战争。可既然战火已经烧到门前，评议团不会再沉默。 | I am sorry for it. Dragonkin live long, and we have seen too many pointless wars. But since the fire has reached our door, the Council will no longer stay silent. | Q33 | 迁移创作 |
| DECLARE_WAR_FROM_AI 主动宣战 | 感慨的时间到此为止。评议团已经算清了账，现在，是动手的时候。 | The time for sentiment ends here. The Council has settled its accounts, and now the time has come to act. | Q33 | 迁移创作 |
| DEFEAT_FROM_HUMAN 被玩家消灭 | 最后再看一眼吧——阿贡多尔的灯光，正一盏一盏地熄灭。愿后来的人，替我们记住这片天空。 | Take one last look. The lights of Agondale are going out, one by one. May those who come after remember this sky for us. | Q32 | 迁移创作 |
| DEFEAT_FROM_AI 被AI消灭 | 留在这片土地上的同胞，等不到第二艘船了……请记住，塔尔隆德曾是一座摇篮，而不是一座坟墓。 | The kin who remain on this land will not see a second ship. ...Remember that Talronde was a cradle, and not a grave. | Q34 | 迁移创作 |
| ACCEPT_DELEGATION_FROM_HUMAN 接受代表团 | 使团请留下。旅游业这样的词，塔尔隆德已经很久没有听过了——就让宫殿热闹一回吧。 | Please let the delegation stay. It has been a long time since Talronde last heard a word like "tourism". Let the palace be lively for once. | Q31 | 中 |
| REJECT_DELEGATION_FROM_HUMAN 拒绝代表团 | 眼下不是合适的时机。请转告贵方的使节，评议团会在适当的时候再作联络。 | This is not the right moment. Please tell your envoy that the Council will be in touch when the time is right. | Q24 | 迁移创作 |
| DELEGATION_FROM_AI 派出代表团 | 我派出了一支使团，带去评议团的问候与薄礼。塔尔隆德太久没有向外人开口，若有失礼之处，请多包涵。 | I have sent a delegation with the Council's greetings and a modest gift. Talronde has not spoken to outsiders for a very long time, so please forgive any clumsiness. | Q18；Q31 | 中 |
| DENOUNCE_FROM_HUMAN 被谴责 | 我听见了。可你应当记得，秘银宝库的账目，从来不会因为一句指责就被改写。 | I have heard you. But you should remember that the Mithril Vault's ledgers have never been rewritten by an accusation. | Q82；Q83 | 迁移创作 |
| DENOUNCE_FROM_AI 谴责玩家 | 我很失望。年轻人莽撞，评议团可以宽容；可拒不认账的人，评议团不会再信任。 | I am disappointed. The Council can forgive rashness in the young, but it will no longer trust one who refuses to honor an account. | Q25；Q83 | 迁移创作 |
| KUDO_EXIT 议程赞许 | 你守约，账目也清清楚楚，评议团都看在眼里。这样的往来，才走得长久。 | You keep your word, and your accounts are clear. The Council has taken note. Dealings like these are the ones that last. | Q82；Q83；议程方向（拟）：信用与还账 | 迁移创作 |
| WARNING_EXIT 议程警告 | 有一笔账拖得太久了。评议团的耐心有限，请不要让秘银宝库亲自上门。 | One account has been left open too long. The Council's patience is not endless; please do not make the Mithril Vault come to your door. | Q82；Q83；议程方向（拟）：信用与还账 | 迁移创作 |
| ACCEPT_MAKE_DEAL_FROM_AI 玩家接受交易 | 条件可以接受。条目写清楚，评议团与秘银宝库都认这份契约。 | The terms are acceptable. Write them clearly, and both the Council and the Mithril Vault will honor the contract. | Q82；Q86 | 迁移创作 |
| REJECT_MAKE_DEAL_FROM_AI 玩家拒绝交易 | 这笔交易的条件还欠一些火候。再算一算，我们下次接着谈。 | The terms still need some work. Let each of us count again, and we will continue another time. | Q24 | 迁移创作 |
| MAKE_PEACE_FROM_AI 提议和平 | 这场战事，双方都付出得太多了。停手吧——战场上的得失，换不回逝去的生命。 | Both sides have paid too much for this war. Let us stop. No gain on the battlefield will bring back the lives that were lost. | Q30 | 迁移创作 |
| MAKE_PEACE_AI_ACCEPT_DEAL 接受和平 | 很好。战后的日子很长，让我们把这份和平认真地过完。 | Good. The days after a war are long. Let us live this peace through with care. | Q27；Q29 | 中 |
| MAKE_PEACE_AI_REFUSE_DEAL 拒绝和平 | 现在还不行。评议团需要先与欧米伽交换数据，再给出答复。 | Not yet. The Council must first exchange data with Omega before it can give an answer. | Q24；卷3，第0689章，7662行 | 中 |
| OPEN_BORDERS_FROM_AI 提议开放边界 | 边界不必永远关着。让塔尔隆德的大门敞开一些，也让贵国的使者自由往来。 | Borders need not stay shut forever. Let Talronde open its gates a little, and let your envoys come and go freely. | Q18；Q31 | 中 |
| ACCEPT_OPEN_BORDERS_FROM_HUMAN 接受开放边界 | 可以。塔尔隆德的天空封闭得太久了，也该有客人来看一看了。 | Very well. Talronde's sky has been closed for too long. It is time for guests to see it. | Q18；Q31 | 中 |
| REJECT_OPEN_BORDERS_FROM_HUMAN 拒绝开放边界 | 边界暂时还不能开放。请见谅，评议团还有一些事情需要先安顿好。 | The borders cannot be opened yet. Forgive us; there are matters the Council must settle first. | Q24 | 迁移创作 |
| WARNING_TOO_MANY_TROOPS_NEAR_ME 边境驻军警告 | 贵方的部队在我们的边境停留已有一段时间了。评议团想听听，这是怎样的打算。 | Your troops have been stationed at our border for some time now. The Council would like to hear what you intend. | Q27 | 迁移创作 |

### 3.2 赫拉戈尔（Heragor）

| 情境 / 类型键 | 中文 | English | 依据 | 契合度 |
|---|---|---|---|---|
| FIRST_MEET 初次见面 | 我是赫拉戈尔。阁下可以直接称呼我的名字——塔尔隆德的祭司，不靠头衔与客人说话。 | I am Heragor. You may simply call me by my name. A priest of Talronde does not hide behind titles when speaking with a guest. | Q35 | 高 |
| VISIT_RECIPIENT 邀请来首都 | 请到阿贡多尔的上层圣殿来。那里视野开阔，只是……并不适合看星星。 | Come to the Upper Sanctum in Agondale. The view is wide, but it is not a good place to watch the stars. | Q36 | 高 |
| NO_MANS_INFO_EXCHANGE 交换首都位置 | 交换首都的位置吧。比起学一门语言，认清对方住在哪里要容易得多。 | Let us exchange the locations of our capitals. Learning where the other dwells is far easier than learning another's tongue. | Q38 | 中 |
| GREETING 问候 | 阁下请说。我话不多，但会认真听。 | Speak, please. I say little, but I listen with care. | 口吻（话少而准） | 迁移创作 |
| NEAR_INITIATOR_POSITIVE 回礼 | 这份礼物，龙族记下了。我们不习惯受人恩惠，所以更要先道一声谢。 | The Dragonkin will remember this gift. We are not used to accepting favors, which is all the more reason to begin with thanks. | Q29 | 迁移创作 |
| DECLARE_FRIEND_FROM_AI 提议友谊 | 既然要重新学起，就从认识朋友开始。龙族愿与阁下订一份友好宣言。 | If we must learn everything anew, let us begin by learning who our friends are. The Dragonkin offer you a declaration of friendship. | Q40 | 中 |
| ACCEPT_DECLARE_FRIEND_FROM_AI 玩家接受宣友 | 明智的选择。从零开始的事业，有同伴总归是好的。 | A wise choice. A work begun from nothing is better with companions. | Q41 | 中 |
| REJECT_DECLARE_FRIEND_FROM_AI 玩家拒绝宣友 | 我尊重阁下的判断。龙族不会勉强，我们已经习惯了等待。 | I respect your judgment. The Dragonkin will not press you; we are used to waiting. | Q43 | 迁移创作 |
| ACCEPT_DECLARE_FRIEND_FROM_HUMAN 接受玩家宣友 | 我接受。这份友好，我会像对待每一条誓言那样对待它。 | I accept. I will treat this friendship as I treat every oath. | 口吻（克制而坚定） | 迁移创作 |
| REJECT_DECLARE_FRIEND_FROM_HUMAN 拒绝玩家宣友 | 龙族的家园足够富足，眼下还没有走得更近的必要。 | The Dragonkin's homeland is rich enough, and there is no need yet to draw closer. | Q37 | 中 |
| MAKE_ALLIANCE_FROM_AI 提议结盟 | 我们必须在承认现实的前提下行动。现实是：一个文明走不了太远。结盟吧，阁下。 | We must act with reality acknowledged, and the reality is that one civilization cannot go very far alone. Let us ally. | Q45 | 中 |
| DECLARE_WAR_FROM_HUMAN 被宣战 | 一切已经改变了，历史不会在这里重复。龙族不会再次束手。 | Everything has changed, and history will not repeat itself here. The Dragonkin will not stand bound again. | Q42 | 中 |
| DECLARE_WAR_FROM_AI 主动宣战 | 我不愿说这样的话，但现实要求行动。龙族宣战，责任由我来负。 | I do not wish to say this, but reality demands action. The Dragonkin declare war, and the responsibility is mine. | Q45 | 迁移创作 |
| DEFEAT_FROM_HUMAN 被玩家消灭 | 龙族会化作泥土。可种子早已播下，总有新的苗木，会从废墟里长出来。 | The Dragonkin will become soil. But the seeds were sown long ago, and new saplings will rise from the ruins. | Q05；Q06 | 高 |
| DEFEAT_FROM_AI 被AI消灭 | 吾主，请原谅。……但这片废墟之下，一定会有人继续向前走。 | My lord, forgive us... But beneath these ruins, someone will go on walking forward. | Q05；Q06；卷3，第0688章，7616行（「吾主」） | 迁移创作 |
| ACCEPT_DELEGATION_FROM_HUMAN 接受代表团 | 使团可以留下。龙族会让客人看到值得看的东西，也会留下一些，暂不给阁下看。 | Your delegation may stay. The Dragonkin will show your guests what is worth seeing, and keep some things from their eyes for now. | Q37 | 迁移创作 |
| REJECT_DELEGATION_FROM_HUMAN 拒绝代表团 | 此时不便。请阁下的使节先在边境等候消息。 | This is not a convenient time. Please have your envoy wait at the border for word. | 口吻（话少而准） | 迁移创作 |
| DELEGATION_FROM_AI 派出代表团 | 我派出了使团。他们带着龙族的问候，也带着几个需要耐心回答的问题。 | I have sent a delegation. They carry the Dragonkin's greetings, and a few questions that call for a patient answer. | Q38 | 迁移创作 |
| DENOUNCE_FROM_HUMAN 被谴责 | 阁下的话我听见了。龙族走过的路，不必向谁解释每一步的缘由。 | I have heard your words. The road the Dragonkin have walked needs no explaining, step by step, to anyone. | Q43 | 迁移创作 |
| DENOUNCE_FROM_AI 谴责玩家 | 阁下的所作所为，龙族都看在眼里。我们不会再沉默。 | The Dragonkin have seen everything you have done. We will not stay silent any longer. | 口吻（话少而准） | 迁移创作 |
| KUDO_EXIT 议程赞许 | 阁下走在通往星空的路上。龙族等待这样的同行者，已经很久了。 | You walk the road toward the stars. The Dragonkin have waited a very long time for such a companion. | Q13；Q14；议程方向（拟）：向星空迈进 | 中 |
| WARNING_EXIT 议程警告 | 阁下自己不肯迈步，却想拦住别人。星空不会因谁的犹豫而等待。 | You will not take the step yourself, yet you would stop others from taking it. The stars do not wait on anyone's hesitation. | Q13；Q14；议程方向（拟）：向星空迈进 | 迁移创作 |
| ACCEPT_MAKE_DEAL_FROM_AI 玩家接受交易 | 成交。条款清楚，龙族照办。 | Agreed. The terms are clear, and the Dragonkin will honor them. | Q47 | 迁移创作 |
| REJECT_MAKE_DEAL_FROM_AI 玩家拒绝交易 | 这笔交易，龙族不能接受。请阁下重新斟酌。 | The Dragonkin cannot accept this deal. Please consider it again. | Q47 | 迁移创作 |
| MAKE_PEACE_FROM_AI 提议和平 | 战争已经让龙族失去了足够多。停手吧，阁下，让我们谈谈战后的事。 | The war has already cost the Dragonkin enough. Let us stop, and talk of what comes after. | Q41 | 迁移创作 |
| MAKE_PEACE_AI_ACCEPT_DEAL 接受和平 | 好。从这里开始，一块砖一块砖地重建。 | Good. From here, we rebuild brick by brick. | Q41 | 中 |
| MAKE_PEACE_AI_REFUSE_DEAL 拒绝和平 | 我不能同意。有些账，不是一次停火就能算清的。 | I cannot agree. Some debts are not settled by a ceasefire. | Q45 | 迁移创作 |
| OPEN_BORDERS_FROM_AI 提议开放边界 | 龙族的疆域，如今愿意向阁下的来客开放。请记住，这是信任，不是让步。 | The Dragonkin's lands are now open to your travelers. Remember: this is trust, not concession. | Q46 | 中 |
| ACCEPT_OPEN_BORDERS_FROM_HUMAN 接受开放边界 | 可以。通行的许可已经备好，请阁下的人耐心停留，等待合适的时机。 | Granted. The passage permits are prepared. Let your people stay a while and wait with patience for the right moment. | Q46 | 高 |
| REJECT_OPEN_BORDERS_FROM_HUMAN 拒绝开放边界 | 抱歉，不行。塔尔隆德的空域，暂时不对任何人开放。 | I am sorry, no. Talronde's skies are closed to everyone for the time being. | Q37 | 中 |
| WARNING_TOO_MANY_TROOPS_NEAR_ME 边境驻军警告 | 阁下的军队在龙族的边境停留得太久了。请给我一个明确的说法。 | Your army has lingered at the Dragonkin's border for too long. Give me a clear account. | 口吻（话少而准） | 迁移创作 |

### 3.3 恩雅（Dragon God Enya）

| 情境 / 类型键 | 中文 | English | 依据 | 契合度 |
|---|---|---|---|---|
| FIRST_MEET 初次见面 | 握手——我听说这是凡人世界最新的礼节？我是恩雅。请不必拘谨，出乎意料的客人，比一切尽在掌握要难得多。 | A handshake—I am told that is the newest courtesy among mortals. I am Enya. Please do not stand on ceremony; for me, a surprise is worth far more than having everything in hand. | Q48；Q49 | 高 |
| VISIT_RECIPIENT 邀请来首都 | 阿贡多尔的高处有一座圣所，晴天能望见很远的云海。若不嫌弃，来坐一坐吧。 | High above Agondale there is a sanctum from which one can see far across the sea of clouds on a clear day. If you do not mind, come and sit with me for a while. | 卷3，第0688章，7612–7613行 | 中 |
| NO_MANS_INFO_EXCHANGE 交换首都位置 | 把彼此的住处告诉对方吧。认识一位新邻居，是一件有趣的事。 | Let us tell each other where we live. Getting to know a new neighbor is an interesting thing. | Q51 | 迁移创作 |
| GREETING 问候 | 你好。差不多一百万年了，我看的都是同一片风景，来了客人，倒是新鲜。 | Hello. For nearly a million years I have watched the same scenery, so a visitor is a welcome novelty. | 卷3，第0688章，7614行 | 中 |
| NEAR_INITIATOR_POSITIVE 回礼 | 多谢。这份心意，比任何仪式都更让我愉快。 | Thank you. This gesture pleases me more than any ceremony could. | Q48 | 迁移创作 |
| DECLARE_FRIEND_FROM_AI 提议友谊 | 我越来越欣赏你的做派了。不妨做个朋友，订下这份友好宣言。 | I find myself admiring you more and more. Why not be friends? Let us sign this declaration of friendship. | Q50 | 高 |
| ACCEPT_DECLARE_FRIEND_FROM_AI 玩家接受宣友 | 很好。朋友的数目，我一向数得过来——愿这个数字不会变小。 | Good. I have always been able to count my friends on one hand. May that number never shrink. | Q50；Q51 | 迁移创作 |
| REJECT_DECLARE_FRIEND_FROM_AI 玩家拒绝宣友 | 那是你们自己的事，终究要你们自己去面对。我不勉强。 | That is your own matter, and in the end you must face it yourselves. I will not force you. | Q52 | 迁移创作 |
| ACCEPT_DECLARE_FRIEND_FROM_HUMAN 接受玩家宣友 | 好啊。你几乎是我见过的最有趣的凡人之一——这份友好，我欣然接受。 | Of course. You are among the most interesting mortals I have ever met. I accept this friendship gladly. | Q51 | 中 |
| REJECT_DECLARE_FRIEND_FROM_HUMAN 拒绝玩家宣友 | 现在还不能答应。有些事，我既不知道，也不能说。请别见怪。 | I cannot agree just now. There are things I neither know nor am able to say. Please do not take offense. | Q54 | 中 |
| MAKE_ALLIANCE_FROM_AI 提议结盟 | 我很少真正信任谁。你愿意与我并肩么？我愿意与你结盟。 | I seldom trust anyone truly. Will you stand beside me? I am willing to ally with you. | Q51；Q55 | 迁移创作 |
| DECLARE_WAR_FROM_HUMAN 被宣战 | 你选择了战争。我并不愿意，但我仍是他们的保护神——摇篮会抬起手来。 | You have chosen war. I take no pleasure in it, but I remain their protector, and the Cradle will raise its hand. | Q58；卷3，第0688章，7623行 | 迁移创作 |
| DECLARE_WAR_FROM_AI 主动宣战 | 神也有身不由己的时候。这一次，我不能让你们再靠近了。 | Even a god is sometimes not her own master. This time, I cannot let you come any closer. | Q57 | 中 |
| DEFEAT_FROM_HUMAN 被玩家消灭 | 这就是凡人与神明最终的落幕么……也好。第三个故事，本就不该只由我来写。 | So this is how mortals and gods come to their last curtain... Very well. The third story was never meant to be written by me alone. | Q60；Q62 | 迁移创作 |
| DEFEAT_FROM_AI 被AI消灭 | 看了差不多一百万年的同一片风景，今天终于要换一幅了。……保重，孩子们。 | After nearly a million years of the same scenery, it is finally to change. ...Take care, children. | Q53；卷3，第0688章，7614行 | 迁移创作 |
| ACCEPT_DELEGATION_FROM_HUMAN 接受代表团 | 使团请留下。塔尔隆德没有太多繁复的仪式，倒是有足够多的时间，慢慢聊。 | Please let the delegation stay. Talronde has few elaborate rituals, but plenty of time for a long conversation. | Q48；Q51 | 迁移创作 |
| REJECT_DELEGATION_FROM_HUMAN 拒绝代表团 | 你们该回去了。我是认真的——这是为你们好。 | It is time for you to go back. I mean it. It is for your own good. | Q61 | 高 |
| DELEGATION_FROM_AI 派出代表团 | 我派了人去向你们问好。别担心，没有仪式，只有一点好奇。 | I have sent someone to greet you. Do not worry. There is no ceremony, only a little curiosity. | Q48 | 迁移创作 |
| DENOUNCE_FROM_HUMAN 被谴责 | 你在评判我？这倒有趣。可有些事，我既不知道，也不能说。 | You judge me? How interesting. Yet there are things I neither know nor am able to say. | Q54 | 中 |
| DENOUNCE_FROM_AI 谴责玩家 | 我对你有些失望。警惕和果决是好事，可不要把它们用在不该用的地方。 | I am somewhat disappointed in you. Wariness and resolve are good things; do not spend them where they do not belong. | Q55 | 迁移创作 |
| KUDO_EXIT 议程赞许 | 你们还没有走得太远，仍有选择与试错的余地。这样的处境，我有些羡慕。 | You have not gone too far yet, and you still have room to choose and to err. I confess I envy that. | Q63；议程方向（拟）：稳定与试错余地 | 高 |
| WARNING_EXIT 议程警告 | 走得太快太远，就没有试错的余地了。请想一想，有没有人能替你们兜底。 | Go too far, too fast, and no room to err remains. Consider whether anyone is there to catch you. | Q58；Q63；议程方向（拟）：稳定与试错余地 | 迁移创作 |
| ACCEPT_MAKE_DEAL_FROM_AI 玩家接受交易 | 好，成交。这笔交易，我很乐意。 | Good, it is done. I am happy with this arrangement. | Q48 | 迁移创作 |
| REJECT_MAKE_DEAL_FROM_AI 玩家拒绝交易 | 这个条件……不太合适。再想想吧，我不着急，我有很多时间。 | These terms... are not quite right. Think again. I am in no hurry; I have a great deal of time. | 口吻（平静，自嘲年龄） | 迁移创作 |
| MAKE_PEACE_FROM_AI 提议和平 | 停手吧。再打下去不会有赢家，只会多出更多需要被照顾的废墟。 | Stop. No one wins if this goes on; there will only be more ruins to tend. | Q58 | 迁移创作 |
| MAKE_PEACE_AI_ACCEPT_DEAL 接受和平 | 谢谢。比起胜利，我更愿意看见孩子们平安地长大。 | Thank you. More than victory, I would like to see my children grow up in safety. | Q53 | 中 |
| MAKE_PEACE_AI_REFUSE_DEAL 拒绝和平 | 还不行。孩子们的伤，还没有养好。 | Not yet. The children's wounds have not healed. | Q53 | 迁移创作 |
| OPEN_BORDERS_FROM_AI 提议开放边界 | 摇篮的门可以开一道缝。请带着善意进来，也请带着善意离开。 | The Cradle's door may open a crack. Come in with goodwill, and leave with goodwill. | Q58 | 中 |
| ACCEPT_OPEN_BORDERS_FROM_HUMAN 接受开放边界 | 可以。请随意走走看看——只是极北的风很冷，别着凉了。 | Very well. Look around as you please. Only, the northern wind is cold, so do not catch a chill. | Q53 | 迁移创作 |
| REJECT_OPEN_BORDERS_FROM_HUMAN 拒绝开放边界 | 边界暂时还不能开放。我不想让这里的孩子，先去替别人冒险。 | The borders cannot open yet. I would not have the children here be the first to take risks for others. | Q53；Q58 | 迁移创作 |
| WARNING_TOO_MANY_TROOPS_NEAR_ME 边境驻军警告 | 你的士兵离我的孩子们太近了。我是认真的——请退后一些。 | Your soldiers are too close to my children. I mean it. Please step back. | Q53 | 迁移创作 |

## 4. 系列联动问候

对象是三个系列 mod 的领袖。联动文本只写在塔尔隆德自己的 `Compat/` 文件里，criteria 为 `ModInUse <对方 GUID>`（master-plan §1）。**只写有原著依据的**，没有依据的列入 §4.2。

### 4.1 已写（6 条）

| 键 / 说话人 → 对象 | 对象 ID | 中文 | English | 依据 | 契合度 |
|---|---|---|---|---|---|
| LINK_ANDAR_GAWAIN 安达尔→高文·塞西尔 | LEADER_TSOD_GAWAIN_CECIL | 高文·塞西尔。塔尔隆德已经很久没有这样的访客了。您当年那次出航由谁指引，我们至今没有查清——这个谜，令我格外好奇。您的委托，秘银宝库接下了，也会照看到底。 | Gawain Cecil. Talronde has not had a visitor like you in a very long time. We have still not learned who guided your voyage all those years ago, and that mystery makes me all the more curious. As for your commission, the Mithril Vault accepted it and will see it through. | Q18；Q19；Q20；卷3，第0689章，7668行 | 中 |
| LINK_HERAGOR_GAWAIN 赫拉戈尔→高文·塞西尔 | LEADER_TSOD_GAWAIN_CECIL | 高文·塞西尔。神明的第三个故事，我研究了一百多万年，至今仍不明白。或许答案要由阁下来写。 | Gawain Cecil. The god's third story—I have studied it for more than a million years and still do not understand it. Perhaps the answer is for you to write. | Q43；Q60；卷5，第1056章，1379行 | 中 |
| LINK_ENYA_GAWAIN 恩雅→高文·塞西尔 | LEADER_TSOD_GAWAIN_CECIL | 域外游荡者，握手吧——我听说这是凡人最新的礼节。你几乎是我见过的最有趣的人类之一。 | Wanderer from Outer Realm, shall we shake hands? I am told it is the newest courtesy among mortals. You are among the most interesting humans I have ever met. | Q49；Q51；卷4，第0961章，10525行（称呼） | 高 |
| LINK_ANDAR_ROSETTA 安达尔→罗塞塔·奥古斯都 | LEADER_TSOD_ROSETTA_AUGUSTUS | 罗塞塔·奥古斯都。提丰帝国正在发生规模巨大的变化，评议团一直注视着。愿两国的往来，能让彼此少走些弯路。 | Rosetta Augustus. Typhon is undergoing change on a vast scale, and the Council has been watching it. May our dealings spare us both a few wrong turns. | Q23 | 中 |
| LINK_ENYA_ROSETTA 恩雅→罗塞塔·奥古斯都 | LEADER_TSOD_ROSETTA_AUGUSTUS | 奥古斯都，听说你们的家族与一位自称为神的存在同行了两个世纪。我陪伴龙族，已经一百八十七万年了。我们大概有不少话可以说。 | Augustus. I hear your house walked beside a self-proclaimed god for two centuries. I have kept the Dragonkin for 1.87 million years. I expect we have a great deal to talk about. | Q08；卷5，第1084章，2969行；原著没有二人直接对话 | 中 |
| LINK_ANDAR_BELSETIA 安达尔→贝尔塞提娅·晨星 | LEADER_TSOD_BELSETIA_MORNINGSTAR | 贝尔塞提娅女皇。白银与塔尔隆德陷入过相似的技术泥潭，而白银正在逐渐‘解冻’。两国有许多可以互相学习的地方。 | Empress Belsetia. Silver and Talronde have both been caught in a similar technological mire, and Silver is thawing, little by little. We have much that we could learn from each other. | Q21；Q22 | 高 |

说明：安达尔对高文的三句评语在原著里是对梅丽塔说的（Q19、Q20），当面致词是迁移；恩雅对罗塞塔的问候两端各有出处、中间没有对话，属迁移创作。

### 4.2 待定（依据不足，不入已写清单）

| 缺口 | 对象 ID | 现有素材与缺口 | 备选方向 |
|---|---|---|---|
| 赫拉戈尔 → 罗塞塔 | LEADER_TSOD_ROSETTA_AUGUSTUS | 原著没有赫拉戈尔对罗塞塔或冬堡之战的直接表态。成年礼与冬堡战役同一时刻发生（卷4，第1024章，14643–14646行），但龙族是否把战神陨落归功于冬堡，原文没有写。 | Q09 只是罗塞塔一侧的话；备选方向：写成对「同一个黄昏」的感慨（迁移创作），需要用户点头。 |
| 赫拉戈尔 → 贝尔塞提娅 | LEADER_TSOD_BELSETIA_MORNINGSTAR | 二人只有同席的记录（卷6，第1499章，9851–9853行），没有对话。群星圣殿与塔尔隆德号同为先祖遗产的对照是迁移创作（白银 dialogue-draft Q10 与本文 Q14）。 | 备选方向：遗产对照；需要用户点头。 |
| 恩雅 → 贝尔塞提娅 | LEADER_TSOD_BELSETIA_MORNINGSTAR | 阿莫恩称贝尔塞提娅理论上是自己的「女祭司」（卷6，第1316章，174行），恩雅与阿莫恩同为退休神明、常打牌局（卷5，第1160章，7084行；第1163章，7279–7280行）。这些都属成年礼之后的时间线，与恩雅取消成年礼的方案（F30）互相牵连；古神遗产对照（F35）原著没有二人对话。 | 备选句：「阿莫恩说你是他的女祭司。我们这些退休的神明，常在牌桌上谈起你。」（改写，依据上列行号）；待用户先定 F30。 |
| 恩雅 → 高文（成年礼之后版） | LEADER_TSOD_GAWAIN_CECIL | Q64「我这一百八十七万年来只有你这么一个朋友」（卷5，第1236章，11011行）属成年礼之后的时间线。 | F30 若选「成年礼发生过」，可把 LINK_ENYA_GAWAIN 的后半句换成「我这一百八十七万年里，朋友只有你一个」。 |
| 赫拉戈尔的星海 / 起航者彩蛋 | LEADER_TSOD_GAWAIN_CECIL | master-plan §1 联动表列了这一项。原著里「起航者」是另一个已离去的文明，塔尔隆德号是龙族自己造的船（F21），赫拉戈尔与高文没有谈起航者的场景。 | 缺原著依据；LINK_HERAGOR_GAWAIN 只取「第三个故事」；起航者彩蛋待用户定方向。 |

## 5. 成年礼独特历史时刻

### 5.1 形式

实现用套件 `domains/lua/runtime/moment-from-script.md` 的做法（master-plan §7.5）：独立载体建筑加 `MomentIllustrations`。官方句式是「{BuildingType}体现出了我们的价值观和先进性，人民十分自豪。」/ "Our people take pride in the {BuildingType}, which reflects our values and priorities."，所以**载体名称要能嵌进这句话**。「描述」是载体的百科或悬浮文本，「面板正文」是时间线面板的两三句叙事。全部不用第二人称，不写地下武器阵列（F24）。

### 5.2 三版文案

保留全部三版。**推荐 A 版**；C 版是诠释，见 §5.3。

| 版本 / 载体名称（中） | 载体名称（英） | 描述（中） | 描述（英） | 面板正文（中） | 面板正文（英） | 依据 |
|---|---|---|---|---|---|---|
| A（推荐） 迟到的成年日 | The Overdue Coming-of-Age | 极昼的黄昏里，龙族砸碎锁链，等来迟到了一百八十七万年的成年之日。 | In the dusk of the polar day the Dragonkin broke their chains and met a coming-of-age day 1.87 million years overdue. | 灯火熄灭两秒，大护盾消散，未经过滤的霞光第一次落在龙族的大地上。锁链断裂，种子在废墟里开始生长。 | For two seconds the lights went out and the Great Shield faded; then unfiltered dusk fell on the Dragonkin's land for the first time. The chains broke, and seeds began to grow from the ruins. | Q05；Q06；Q07；Q08；I01–I09 |
| B 向星空迈进 | Reaching for the Stars | 三位龙族驾驶沉睡百万年的塔尔隆德号冲出永恒风暴，迈向星空。 | Three Dragonkin took the Talronde Ship, asleep for a million years, up through the Eternal Storm and on toward the stars. | 永恒风暴之外，星光落在外壳上。最后一步只能由凡人亲自迈出，欧米伽不能代劳，神明也不能。 | Beyond the Eternal Storm, starlight touched the hull. The last step could be taken only by mortals themselves; Omega could not take it for them, and neither could any god. | Q12；Q13；Q14；I14–I16；卷5，第1139章，5986行 |
| C（诠释） 第三个故事 | The Third Story | 龙神讲过两个故事，第三个迟迟未曾发生；成年礼之后，故事交到龙族自己手里。 | The Dragon God told two stories and left the third unwritten; after the Coming-of-Age Ceremony, the story passes into the Dragonkin's own hands. | 神明张开双手，宣告龙族今天成年。错乱之龙在星光下沉寂，从此龙族自己走下去。 | The Dragon God opened both arms and declared the Dragonkin grown. The Dragon of Chaos fell silent beneath the stars, and the Dragonkin walked on alone. | Q07；Q15；Q16；Q17；Q60（诠释） |

嵌入官方句式的读法：

- A：「迟到的成年日」体现出了我们的价值观和先进性，人民十分自豪。 / Our people take pride in The Overdue Coming-of-Age, which reflects our values and priorities.
- B：「向星空迈进」体现出了我们的价值观和先进性，人民十分自豪。 / Our people take pride in Reaching for the Stars, which reflects our values and priorities.
- C：「第三个故事」体现出了我们的价值观和先进性，人民十分自豪。 / Our people take pride in The Third Story, which reflects our values and priorities.

### 5.3 取舍说明

- **A（推荐）**：名称取自 Q08 的措辞，意象全部来自第 1025 章的仪式现场（熄灯、大护盾、霞光、锁链、苗木），最稳。
- **B**：名称与赫拉戈尔的能力主题「最终极的忤逆」同源，意象来自第 1032–1033 章的启航；不依赖仪式本身的细节。
- **C（诠释）**：把「第三个故事」读成成年礼是**诠释**。原著里龙神说第三个故事「还没有发生」（Q60，卷4，第0962章，10604行），赫拉戈尔事后也没有把它与成年礼画等号（卷5，第1056章，1373–1375行）。用 C 版需要用户拍板。

## 6. 成年礼通知文案

槽位：Gameplay Lua 用官方 `NotificationTypes.USER_DEFINED_1..9`，不登记自定义类型。已占用：提丰 1–5、白银 6–7（各自 `docs/ids.md`），塔尔隆德取 **8（启动）与 9（完成）**；最终以塔尔隆德 `docs/ids.md` 登记为准。摘要 ≤ 10 字，正文 ≤ 60 字，已逐条核对字数；不用第二人称，不写武器阵列。通知与历史时刻同版配套。

| 版本 | 槽位 | 摘要（中） | 正文（中） | 摘要（英） | 正文（英） |
|---|---|---|---|---|---|
| A | USER_DEFINED_8（启动） | 锁链断裂 | 灯火熄灭，大护盾消散。成年礼开始：海外秘银分部收益、龙卵孵化与溢出宜居加成暂停。 | The Chains Break | The lights die and the Great Shield fades. The Coming-of-Age Ceremony begins: overseas Mithril Vault Branch income, Dragon Egg incubation and the overflow-amenity bonus are suspended. |
| A | USER_DEFINED_9（完成） | 迟到的成年日 | 错乱之龙倒下，灯火重燃。暂停的收益全部恢复，成礼回报永久生效。 | The Overdue Coming-of-Age | The Dragon of Chaos has fallen and the lights return. Suspended income resumes and the ceremony's rewards take effect permanently. |
| B | USER_DEFINED_8（启动） | 授权指令 | 议长下达授权指令，欧米伽接管龙族意志。灯火熄灭，海外分部收益、龙卵孵化与溢出加成暂停。 | Authorization Granted | The Speaker issues the authorization and Omega takes the Dragonkin's will. The lights go out; overseas branch income, Dragon Egg incubation and the overflow bonus are suspended. |
| B | USER_DEFINED_9（完成） | 向星空迈进 | 错乱之龙沉寂，塔尔隆德号冲出永恒风暴。暂停的收益恢复，成礼回报永久生效。 | Reaching for the Stars | The Dragon of Chaos falls silent and the Talronde Ship breaks through the Eternal Storm. Suspended income resumes and the rewards take effect permanently. |
| C | USER_DEFINED_8（启动） | 故事翻开 | 龙神讲过两个故事，第三个迟迟未曾发生。锁链断裂，故事翻开第一页；海外分部收益、龙卵孵化与溢出加成暂停。 | The Story Begins | The Dragon God told two stories and left the third unwritten. The chains break and the first page turns; overseas branch income, Dragon Egg incubation and the overflow bonus are suspended. |
| C | USER_DEFINED_9（完成） | 第三个故事 | 锁链已断，错乱之龙倒下。故事不再由神明执笔，暂停的收益恢复。 | The Third Story | The chains are broken and the Dragon of Chaos has fallen. The story is no longer written by a god, and suspended income resumes. |

「暂停的收益」对应 issue #74 的熄灯冻结：海外秘银分部收益、龙卵孵化、溢出宜居加成；具体冻结项以 [balance-analysis](balance-analysis.md) 为准。「成礼回报」对应终局爆发。三版文案都没有使用「极夜熄灯」这个名字（见 §8）。

## 7. 来源与复查

- 机器可查的短引与逐条核对结果：[dialogue-source-check.json](dialogue-source-check.json)，共 87 条（Q01–Q87）全部通过；另记了正文里依赖的几个原著词语的核对。重建命令：`python3 mods/talronde-empire/tools/build_names_document.py`。
- 原始候选与说话人核对：[成年礼与领袖广搜](research/lore-quotes-breadth.md)。
- 对白批准或改字时，同步更新来源标签和英文，不能让「改写」在后续搬运时变成「逐字原句」；用户没采用的那条照原稿留着，并记进 test-log 的决定表。

## 8. 待用户确认

英文差异、人名池层级、杜克摩尔与巴洛格尔、《恶龙与骑士》、「极夜熄灯」等命名类项目的选项在 [names](names.md) §7，下表只列与对白直接相关的项并给出影响。

| 编号 | 事项 | 选项或现状 | 对本文的影响 |
|---|---|---|---|
| 1 | 恩雅取消成年礼的理由（F30） | 原著里恩雅亲口宣告成年（Q07）并道别（Q15–Q17）。选项：(a) 写成平行时间线，成年礼没有发生；(b) 把取消理由改成「不愿失手伤害龙族」，用 Q58 | 恩雅台词已避开成年礼之后的材料；(a) 选定则 §4.2 里成年礼之后的句子留作备选，(b) 选定则 DECLARE_WAR、OPEN_BORDERS 等摇篮意象直接可用 |
| 2 | 领土内回血意象的出处（F33） | 「神会驱散你的疲惫和伤痛」是安达尔的话。选项：出处改标安达尔；或另找恩雅的句子 | 恩雅台词与文本均未使用该句 |
| 3 | 「极夜熄灯」命名（F10） | 成年礼发生在极昼的黄昏，熄灯约两秒。选项：(a) 改称「熄灯」；(b) 保留「极夜熄灯」作游戏名，百科注明是改编 | 历史时刻与通知三版均未使用该名，不受影响 |
| 4 | 历史时刻 C 版（诠释） | C 版把「第三个故事」读成成年礼，依据 Q60 与 Q15–Q17 但属诠释；推荐 A | 选定版本后通知同版；未选的两版照原稿留在本文 |
| 5 | 联动缺口 | §4.2 的五项缺口：赫拉戈尔对罗塞塔、赫拉戈尔对贝尔塞提娅、恩雅对贝尔塞提娅、恩雅对高文（成年礼之后版）、赫拉戈尔的星海 / 起航者彩蛋 | 已写 6 条，缺口不写台词，等用户定方向 |
| 6 | 议程名称与方向（D11） | KUDO_EXIT / WARNING_EXIT 按拟定方向写 | 议程定下后同步改写这两行 |
| 7 | 《恶龙与骑士》（F05） | 选项见 [names](names.md) §7.5 | 与外交台词无关，遗物与百科文本相关 |
| 8 | 评议团英文 | 本文写 the Council；[names](names.md) §7.3 列了 Talronde Council 的建议 | 采用 Talronde Council 则 §3.1 里的 the Council 同步改 |
| 9 | 台词逐条确认 | writing.md：用户逐条点头后才写进 SQL | 全部 93 条外交台词与 6 条联动问候待逐条确认 |
