# 塔尔隆德三位领袖外交台词、成年礼历史时刻与通知文案

2026-12-14。三位领袖（安达尔 Speaker Andar、赫拉戈尔 Heragor、龙神恩雅 Dragon God Enya）的基础外交台词、系列联动问候、成年礼开始与结束两个历史时刻、通知中英文案，对应 issue #68。配套 [master-plan](master-plan.md) §8 与 §7.5、[原著考据](lore-notes.md)。台词按 `docs/writing.md` 的做法先做对照表。**Dylan 已逐条通过 93 条外交台词与 6 条联动问候（12-14），可以写进 SQL**；游戏内文本落在 `src/Texts/` 下。

台词以原作原句为主（Dylan 12-13）：原句逐字取自原著，标卷章行并附官方英译，集中在 §2.5 的原句库；不能完全照原作的，用原作里的句子去补，补充句只做连接并在表里标出。

## 1. 口吻与边界

### 1.1 三位领袖的口吻

| 领袖 | 口吻 | 写作上避免 |
|---|---|---|
| 安达尔 | 苍老、温和、带笑，说话慢而周全；对后辈像长者，对外族像迎宾的主人，对神明恭敬却不盲从；务实，先肯定，再补一句「还有一个问题」。秘银宝库议长，账目分明 | 写成冷酷的放贷人；写成对神明唯命是从 |
| 赫拉戈尔 | 严肃、克制、低沉；称客人「阁下」，话少而准，遇到不愿回答的问题会换个说法绕开；关键时刻下令干脆 | 写成滔滔不绝；把对神明的「吾主」用在外交对象身上 |
| 恩雅 | 平静、温和、好奇，偶尔带笑，偏爱「母亲」这个角色；神性与母性并存，知道自己是龙族的枷锁 | 写成冷漠高傲的「高远淡漠」（F34）；用 Q26「神会驱散你的疲惫和伤痛」当她的话 |

### 1.2 规矩

- **原句优先**：中文列的**粗体**是原作原句，粗体以外是补充；英文列的粗体是官方英译。原句不再限制在 30 字内，可以是整句。
- **类型**：「全原句」= 中文列全部是原句；「原句+补」= 原句加连接补充句。补充句不冒充原作，`构成` 列只列原句编号（§2.5）。
- **逐字**：每条原句用 `python3 tools/novel_grep.py "<原句>" --verify` 核对，并回查到所引行；取句时可去掉句首的连接词与首尾标点，句中字一个不改。原文里用 `k` 指神明的句子不取。
- **借用场景**：原句来自另一个场景（例如安达尔对梅丽塔说的话），句子本身不改，情境是迁移；表里的原句出处就是原场景。
- **说话人**：Q26「神会驱散你的疲惫和伤痛」（卷3，第0689章，7683行）是安达尔对梅丽塔说的，不是恩雅或大护盾说的（F33）。恩雅的台词与文本一律不引用它；领土内回血意象不引该句，出处标安达尔（F33 已定，master-plan §8.3）。
- **第二人称**：外交台词是人物说话，可以称「你」「阁下」；历史时刻与通知属于游戏文本，不用第二人称（人物对白的引文除外）。
- **恩雅的时间线**：恩雅的原句只取成年礼之前（卷3、卷4第1025章之前）的材料；成年礼之后的句子（Q15–Q17、Q64–Q68）不用于外交台词，Q64 版的联动句记在待定表（§4.2）。恩雅取消成年礼与原著不冲突（F30 已关闭，lore-notes §11.4）：成年礼要杀的是神，恩雅既是神也是统治者。
- **议程**：议程名与联动态度取值的草案见 §3.4、§4.3（D11）。KUDO_EXIT 与 WARNING_EXIT 两行与草案方向一致（安达尔：信用与还账；赫拉戈尔：向星空迈进；恩雅：稳定与试错余地）；议程名改动时同步改这两行。
- **英文**：专名按 Dylan 12-13 指定与官方英译（Talronde、Argondor、Dragonkin、Talronde Council、Mithril Vault、Omega、Great Shield 等）；官方英译的原句里，译本把 Heragor 拼成 Helagor、Heragol 的，改回 Heragor；卷6 第1314 章之后译本未覆盖，对应英文是自译，标在 §2.5。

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

### 2.5 领袖台词与历史时刻原句库

§3、§4、§5 用到的全部原句，编号 A=安达尔、H=赫拉戈尔、E=恩雅、M=历史时刻。「原句」列是原文逐字，`--verify` 与所引行均已核对；「官方英译」列是译本中对应的片段（译本拼写的人名差异见 §1.2），译本未覆盖处标明。

| ID | 原句 | 说话人 | 出处（卷章行） | 官方英译 |
|---|---|---|---|---|
| A01 | 我们已经很多很多年不曾正式邀请过异族来到这里了 | 安达尔 | 卷4，第0949章《龙，祭司》，9720行 | We have not formally invited representatives of other races here for many years |
| A02 | 希望你对我们安排的迎接仪式还算满意 | 安达尔 | 卷4，第0949章《龙，祭司》，9722行 | I hope you find our welcoming ceremony satisfactory |
| A03 | 那么请随我来 | 安达尔 | 卷4，第0949章《龙，祭司》，9772行 | Then please follow me |
| A04 | 现在通讯断绝，恶劣的自然条件已经把塔尔隆德各个地区分割开了 | 安达尔 | 卷5，第1052章《一点光亮》，1181行 | Communication is cut off, and the harsh natural conditions have fragmented different areas in Talronde |
| A05 | 你们来了 | 安达尔 | 卷4，第0879章《触及边界》，5436行 | you have arrived |
| A06 | 等价交换啊……现在我们可是欠下许多债务了 | 安达尔 | 卷5，第1054章《乍现》，1277行 | Equivalent exchange... we owe a lot of debts now |
| A07 | 如今时代已经变了 | 安达尔 | 卷5，第1122章《好日子里的好消息》，5049行 | Now the era has changed |
| A08 | 我同意 | 安达尔 | 卷5，第1122章《好日子里的好消息》，5059行 | I agree |
| A09 | 这么简单又原始的办法，我们一开始就应该想到的 | 安达尔 | 卷5，第1052章《一点光亮》，1185行 | we should have thought of such a simple and primitive method from the beginning |
| A10 | 是啊，也是，这不是几年内就能解决的 | 安达尔 | 卷3，第0734章《冬日的龙影》，10652行 | Yes, indeed, this isn't something that can be resolved within a few years |
| A11 | 我对此没有意见，只是要注意，这件事必须格外慎重 | 安达尔 | 卷5，第1121章《大使小姐》，4998行 | I have no objections to this; just be mindful, this matter must be handled with extreme caution |
| A12 | 目前的接触等级已经够高了，暂时没有提升的必要 | 安达尔 | 卷3，第0689章《安达尔议长》，7662行 | The current contact level is already quite high, so there's no need for elevation at the moment |
| A13 | 眼下这个局面，再杰出的龙也需要更多帮手 | 安达尔 | 卷5，第1050章《进一步解锁》，1063行 | in the current situation, even the most outstanding dragons need more helpers |
| A14 | 好了，不用说下去了 | 安达尔 | 卷3，第0734章《冬日的龙影》，10645行 | Alright, no need to go on |
| A15 | 感慨的时间就到此为止吧，我们还要完成最后一步 | 安达尔 | 卷4，第1032章《永恒的尽头》，15074行 | Let the sentiment end here, we need to complete the final step |
| A16 | 要再看两眼么？启动之后，就再也看不到他们了 | 安达尔 | 卷4，第1032章《永恒的尽头》，15090行 | Want to take one last look? Once we launch, we'll never see them again |
| A17 | 留在星球表面的同胞们……造不出第二艘塔尔隆德号 | 安达尔 | 卷5，第1033章《沐浴星光》，61行 | Our kin who remain on the planetary surface... cannot build a second Talronde Ship |
| A18 | ‘旅游业’……这可真是个值得怀念的词汇了 | 安达尔 | 卷5，第1121章《大使小姐》，5003行 | 'Tourism'... now that's a word that brings back memories |
| A19 | 先观察几天吧，我们要做好准备再与之接触 | 安达尔 | 卷5，第1185章《痕迹》，8368行 | Let's observe for a few days first. We should prepare ourselves before direct contact |
| A20 | 我们在那边得有一个长期驻守的代表和联络人员 | 安达尔 | 卷5，第1121章《大使小姐》，5034行 | we need a permanent representative and liaison there |
| A21 | 希望你的判断是正确的 | 安达尔 | 卷3，第0734章《冬日的龙影》，10656行 | I hope your judgement is correct |
| A22 | 这件事情很严肃 | 安达尔 | 卷5，第1121章《大使小姐》，5022行 | this is very serious |
| A23 | 你是最合适的 | 安达尔 | 卷5，第1122章《好日子里的好消息》，5041行 | You are the most suitable |
| A24 | 可是还有一个问题，你们有没有想过 | 安达尔 | 卷5，第1052章《一点光亮》，1161行 | But there's still a problem, have you ever thought about it |
| A25 | 很好，应该这么做 | 安达尔 | 卷5，第1052章《一点光亮》，1161行 | Good, that should be the approach |
| A26 | 但我仍然不太放心 | 安达尔 | 卷5，第1196章《生死之间》，8915行 | But I still don't feel at ease |
| A27 | 我们不能继续了 | 安达尔 | 卷4，第0879章《触及边界》，5460行 | We cannot proceed further |
| A28 | 就算这是个好消息吧 | 安达尔 | 卷5，第1042章《留下些东西》，591行 | I suppose that's good news |
| A29 | 这件事情可以暂且放在一边 | 安达尔 | 卷5，第1185章《痕迹》，8368行 | This matter can be set aside for now |
| A30 | 我们将向外界敞开大门 | 安达尔 | 卷5，第1122章《好日子里的好消息》，5049行 | we are opening our doors to the outside world |
| A31 | 我认为这没有问题 | 安达尔 | 卷5，第1122章《好日子里的好消息》，5049行 | I believe there's no issue with that |
| A32 | 一切长距离活动都危险重重 | 安达尔 | 卷5，第1052章《一点光亮》，1181行 | All long-distance activities are fraught with danger |
| A33 | 我们并不是质疑，我们只是……有点惊讶 | 安达尔 | 卷5，第1052章《一点光亮》，1185行 | we're not questioning, we're just... a bit surprised |
| A34 | 高文·塞西尔这个变数，确实有点不一样 | 安达尔 | 卷3，第0689章《安达尔议长》，7666行 | The variable that is Gawain Cecil is indeed somewhat different |
| A35 | 人类的提丰帝国同样在产生规模巨大的变化，技术和文化的突破都在进行 | 安达尔 | 卷3，第0689章《安达尔议长》，7664行 | the human Typhon Empire is also undergoing massive changes. There are breakthroughs in technology and culture |
| A36 | 精灵的白银帝国也在逐渐‘解冻’ | 安达尔 | 卷3，第0689章《安达尔议长》，7664行 | the elves' Silver Empire is also gradually 'thawing,' |
| A37 | 他们也陷入了和我们类似的技术泥潭 | 安达尔 | 卷3，第0689章《安达尔议长》，7664行 | they have fallen into a technical mire similar to ours |
| H01 | 你们可以直接称呼我的名字，赫拉戈尔 | 赫拉戈尔 | 卷4，第0949章《龙，祭司》，9776行 | you may simply call me by name |
| H02 | 诸位客人，我来接引你们前往上层圣殿 | 赫拉戈尔 | 卷4，第0949章《龙，祭司》，9776行 | Guests, I have come to guide you to the Upper Sanctum |
| H03 | 请随我来 | 赫拉戈尔 | 卷4，第0950章《龙的神明》，9806行 | Please follow me |
| H04 | 我们已经记下了出现信号的方位 | 赫拉戈尔 | 卷5，第1054章《乍现》，1264行 | We have already recorded the positions of the signals |
| H05 | 塔尔隆德的变化很大 | 赫拉戈尔 | 卷5，第1247章《沧海桑田》，11636行 | Talronde has changed greatly |
| H06 | 这边的情况不必细说 | 赫拉戈尔 | 卷5，第1247章《沧海桑田》，11636行 | There's no need to go into detail about conditions here |
| H07 | 高文·塞西尔……这一次，塔尔隆德欠下了一个巨大的人情 | 赫拉戈尔 | 卷5，第1120章《渐渐复苏》，4977行 | Gawain Cecil... this time, Talronde owes a significant favor |
| H08 | 你是我们巨龙永远的朋友 | 赫拉戈尔 | 卷5，第1247章《沧海桑田》，11634行 | You are forever a friend of our dragons |
| H09 | 那就学，从头学 | 赫拉戈尔 | 卷5，第1052章《一点光亮》，1169行 | Then we learn, start learning |
| H10 | 我尊重您的选择 | 赫拉戈尔 | 卷5，第1196章《生死之间》，8882行 | I respect your choice |
| H11 | 那么您请自便 | 赫拉戈尔 | 卷5，第1196章《生死之间》，8882行 | Then feel free |
| H12 | 那么，我会尽可能帮忙 | 赫拉戈尔 | 卷5，第1195章《无姓之人》，8867行 | Then I will help as much as I can |
| H13 | 我还需要了解更多 | 赫拉戈尔 | 卷5，第1064章《阳光》，1812行 | I still need to learn more |
| H14 | 塔尔隆德是一个足够富足的家园，并没有离开的必要 | 赫拉戈尔 | 卷4，第0950章《龙的神明》，9794行 | Talronde is a sufficiently abundant home, there's no need to leave |
| H15 | 与其等着情况继续恶化 | 赫拉戈尔 | 卷5，第1054章《乍现》，1274行 | Instead of waiting for the situation to worsen |
| H16 | 我们不如主动做些什么 | 赫拉戈尔 | 卷5，第1054章《乍现》，1274行 | we should take proactive measures |
| H17 | 塔尔隆德封闭的时代已经结束了 | 赫拉戈尔 | 卷5，第1054章《乍现》，1274行 | The era of Talronde's isolation is over |
| H18 | 一切已经改变了，历史不会在这里重复 | 赫拉戈尔 | 卷4，第1032章《永恒的尽头》，15061行 | everything has changed, history will not repeat itself here |
| H19 | 我们必须在承认现实的前提下采取行动 | 赫拉戈尔 | 卷6，第1514章《不曾止步》，10621行 | （译本未覆盖） |
| H20 | 只要砸碎锁链，总有新的苗木会从废墟中生长出来 | 赫拉戈尔 | 卷4，第1025章《成年礼》，14658行 | As long as the chains are shattered, new saplings will always grow from the ruins |
| H21 | 我们会成为泥土，而种子……早已种下 | 赫拉戈尔 | 卷4，第1025章《成年礼》，14658行 | We will become the soil, and the seeds...have already been planted |
| H22 | 请坐吧 | 赫拉戈尔 | 卷5，第1195章《无姓之人》，8826行 | Please, have a seat |
| H23 | 您可以放松一些 | 赫拉戈尔 | 卷5，第1195章《无姓之人》，8826行 | you can relax a bit |
| H24 | 请见谅，因为我不希望太过引人注目 | 赫拉戈尔 | 卷5，第1195章《无姓之人》，8826行 | Please forgive me, as I wish to be less conspicuous |
| H25 | 我已经派人去安排了 | 赫拉戈尔 | 卷5，第1247章《沧海桑田》，11640行 | I've already sent people to make arrangements |
| H26 | 这确实是个问题 | 赫拉戈尔 | 卷5，第1214章《神之悬案》，9883行 | That indeed is a problem |
| H27 | 不能有一丝一毫的折扣和‘讨论’空间 | 赫拉戈尔 | 卷5，第1121章《大使小姐》，5033行 | leaving no room for any discount or 'discussable' space |
| H28 | 迈向星空就是最大的反击 | 赫拉戈尔 | 卷5，第1033章《沐浴星光》，40行 | Reaching for the stars is the greatest counterattack |
| H29 | 但这种‘安全’并无意义 | 赫拉戈尔 | 卷6，第1514章《不曾止步》，10618行 | （译本未覆盖） |
| H30 | 巨龙恪守承诺，我们欠多少就还多少，能拿出什么就拿出什么 | 赫拉戈尔 | 卷5，第1054章《乍现》，1280行 | Dragons keep their promises, we repay what we owe, whatever we can offer, we'll offer it |
| H31 | 抱歉，这方面我帮不上你的忙 | 赫拉戈尔 | 卷5，第1213章《一些答案》，9853行 | I'm sorry, I can't help you with that |
| H32 | 我们换个话题吧 | 赫拉戈尔 | 卷5，第1122章《好日子里的好消息》，5058行 | Let's change the topic |
| H33 | 比如讨论一下经济振兴计划的细节 | 赫拉戈尔 | 卷5，第1122章《好日子里的好消息》，5058行 | Perhaps we should discuss the details of the economic revitalization plan |
| H34 | 我们一点一点来，从零开始，从孵化后代开始，我们会在这片废土上重建龙族的 | 赫拉戈尔 | 卷5，第1052章《一点光亮》，1171行 | We will take it bit by bit, start from zero, beginning with nurturing offspring, and we will rebuild Dragonkin society on this wasteland |
| H35 | 现在我们没办法具体讨论这件事情 | 赫拉戈尔 | 卷5，第1196章《生死之间》，8878行 | We can't discuss this matter in detail now |
| H36 | 您可以在这片土地上多停留些日子，耐心等待转机出现 | 赫拉戈尔 | 卷5，第1195章《无姓之人》，8867行 | You can stay on this land for a few more days and patiently wait for a turn of events |
| H37 | 那座塔最近令我越来越不安了 | 赫拉戈尔 | 卷5，第1196章《生死之间》，8917行 | That tower has been making me more uneasy lately |
| E01 | 我想这样面对面的交谈会让气氛更好一些 | 恩雅 | 卷4，第0950章《龙的神明》，9817行 | I think a face-to-face conversation like this would improve the atmosphere |
| E02 | 握手——这应该是凡人世界最新的礼节 | 恩雅 | 卷4，第0950章《龙的神明》，9817行 | A handshake — this should be the newest etiquette among mortals |
| E03 | 如果你感觉不适，我可以让这里变成别的样子——甚至变成你熟悉的某个房间 | 恩雅 | 卷4，第0959章《深入话题》，10391行 | If you feel uncomfortable, I can turn this place into something else—even a familiar room of yours |
| E04 | 我让安达尔做的安排，要让我们的客人看到一个完整的塔尔隆德 | 恩雅 | 卷4，第0957章《永恒摇篮》，10305行 | I instructed Andar to arrange this, to let our guests see a complete Talronde |
| E05 | 还有什么想问的么 | 恩雅 | 卷4，第0962章《回响》，10608行 | Is there anything else you want to ask |
| E06 | 时间还早，我们可以多聊一点 | 恩雅 | 卷4，第0962章《回响》，10608行 | It's early, we can chat a bit more |
| E07 | 仅此一项，你带给我的意外就已经超过了这一季人类文明带给我意外的总和 | 恩雅 | 卷4，第0950章《龙的神明》，9814行 | just this alone, the surprise you brought me has already surpassed the total surprises brought by this entire season of human civilization |
| E08 | 我开始越来越欣赏你了 | 恩雅 | 卷4，第0951章《闲谈》，9864行 | I am starting to appreciate you more and more |
| E09 | 你几乎是我见过的最有趣的人类之一了 | 恩雅 | 卷4，第0951章《闲谈》，9864行 | you are almost one of the most interesting humans I have ever seen |
| E10 | 对我而言，出乎意料的事情比万事尽在掌握要更加难得 | 恩雅 | 卷4，第0950章《龙的神明》，9816行 | for me, unexpected things are much more precious than having everything under control |
| E11 | 邀请是一回事，赴约是另一回事 | 恩雅 | 卷4，第0959章《深入话题》，10426行 | An invitation is one thing; attending it is another |
| E12 | 既不知道，也不能说 | 恩雅 | 卷4，第0960章《“众神”》，10489行 | I neither know, nor can I say |
| E13 | 否则谁也不能独善其身 | 恩雅 | 卷4，第0964章《上古神灾与起航者》，10736行 | no one can escape unscathed |
| E14 | 自然法则对失败者从不宽容 | 恩雅 | 卷4，第0962章《回响》，10583行 | the laws of nature are never lenient to failures |
| E15 | 我确实不希望自己陷入疯狂 | 恩雅 | 卷4，第0961章《故事》，10527行 | I truly don't wish to fall into madness |
| E16 | 凡人与神明最终的落幕 | 恩雅 | 卷4，第0972章《龙神的最后一个问题》，11264行 | the final curtain between mortals and gods |
| E17 | 昨日如此，今日如此，永远如此…… | 恩雅 | 卷3，第0688章《塔尔隆德》，7623行 | yesterday, today, forever... |
| E18 | 今天不是礼拜的日子，你可以放松一些 | 恩雅 | 卷4，第0914章《龙与神》，7576行 | Today is not the day for worship; you can relax a little |
| E19 | 你们该返回洛伦大陆了 | 恩雅 | 卷4，第0972章《龙神的最后一个问题》，11258行 | You should be returning to the Loren Continent |
| E20 | 外面的世界……有趣么 | 恩雅 | 卷4，第0893章《锁链两端》，6334行 | Is the world outside...interesting |
| E21 | 不要把我想象的太过闭塞和盲目 | 恩雅 | 卷4，第0951章《闲谈》，9903行 | Do not imagine me as excessively closed or blind |
| E22 | 记住，千万记住——不管是任何凡人种族，他们都只有一次机会 | 恩雅 | 卷4，第0960章《“众神”》，10463行 | Remember this, remember it well—no matter which Mortal Races they are, they only have one chance |
| E23 | 你低估了我们‘身不由己’的程度 | 恩雅 | 卷4，第0961章《故事》，10527行 | you underestimate the degree of our 'not being our own masters' |
| E24 | 既然如此，那我就不问了 | 恩雅 | 卷4，第0951章《闲谈》，9908行 | In that case, I won't ask further |
| E25 | 可惜的是，我给不了你答案 | 恩雅 | 卷4，第0960章《“众神”》，10487行 | Unfortunately, I can't give you an answer |
| E26 | 让一切静止下来 | 恩雅 | 卷4，第0961章《故事》，10573行 | making everything stationary |
| E27 | 我很高兴 | 恩雅 | 卷4，第0961章《故事》，10560行 | I'm very pleased |
| E28 | 第三个故事还没有发生 | 恩雅 | 卷4，第0962章《回响》，10604行 | The third story hasn't happened yet |
| E29 | 不要在意，只是……风声 | 恩雅 | 卷4，第0965章《那些错过的》，10779行 | Pay it no mind, it is only... the sound of storms |
| E30 | 至少对我而言，‘母亲’这个角色更令我满意一点 | 恩雅 | 卷4，第0959章《深入话题》，10401行 | for me, the role of 'mother' is more satisfying |
| E31 | 即便陨石坠落，大护盾也能安然无恙 | 恩雅 | 卷4，第0959章《深入话题》，10438行 | Even if meteors fall, the Great Shield could remain unscathed |
| E32 | 羡慕他们还没有走的太远，所以仍然有选择和试错的机会 | 恩雅 | 卷4，第0973章《离开与火花》，11334行 | Envious that they haven't traveled too far yet, so they still have opportunities for choices and trial and error |
| E33 | 我开始越来越欣赏你了，‘高文·塞西尔’，你几乎是我见过的最有趣的人类之一了 | 恩雅 | 卷4，第0951章《闲谈》，9864行 | I am starting to appreciate you more and more, 'Gawain Cecil', you are almost one of the most interesting humans I have ever seen |
| E34 | 神明之间难以相互交流，但我通过自己的方式，可以掌握部分神明的大致情况 | 恩雅 | 卷4，第0951章《闲谈》，9868行 | communication between gods is difficult, but through my own way, I can grasp the general situation of some gods |
| M01 | 一百多万年来，塔尔隆德第一次完全消失在龙神的视线中 | 叙述 | 卷4，第1024章《史无前例》，14643行 | For the first time in over one million years, Talronde completely vanished from the Dragon God's sight |
| M02 | 授权指令——成年礼 | 安达尔 | 卷4，第1024章《史无前例》，14645行 | Authorization command—Coming-of-age ceremony |
| M03 | 欧米伽，你自由了！！ | 安达尔 | 卷4，第1024章《史无前例》，14646行 | Omega, you are free!! |
| M04 | 所有的交通停摆，所有的灯火熄灭，所有的投影幕墙都褪去光彩，还原到原本灰扑扑的形态，大护盾在一阵闪烁中消失 | 叙述 | 卷4，第1025章《成年礼》，14650行 | all transportation halted, all lights extinguished, all projection walls faded back to their original dull form, the Great Shield vanished in a flicker |
| M05 | 原始的、不经任何过滤的霞光百万年来第一次直接照耀在巨龙的大地上 | 叙述 | 卷4，第1025章《成年礼》，14650行 | the primitive, unfiltered sunset light for the first time in millions of years directly shone upon the land of dragons |
| M06 | 陷入了大约两秒钟的沉寂与昏暗 | 叙述 | 卷4，第1025章《成年礼》，14650行 | fell into about two seconds of silence and darkness |
| M07 | 你们准备好了么？ | 恩雅 | 卷4，第1025章《成年礼》，14655行 | Are you ready? |
| M08 | 是的，吾主。 | 赫拉戈尔 | 卷4，第1025章《成年礼》，14656行 | Yes, my Lord. |
| M09 | 纵使这会让你们成为欧米伽的一部分？ | 恩雅 | 卷4，第1025章《成年礼》，14657行 | Even if it means becoming part of Omega? |
| M10 | 那么今天……你们成年了。 | 恩雅 | 卷4，第1025章《成年礼》，14659行 | Then today...you have come of age. |
| M11 | 龙族们迟到了一百八十七万年的成年之日……终于到来 | 叙述 | 卷4，第1025章《成年礼》，14665行 | the overdue adulthood day of the dragonkin...finally arrived |
| M12 | 那是一团狰狞扭曲的残骸，是被缩小了许多倍的错乱之龙 | 叙述 | 卷5，第1033章《沐浴星光》，65行 | It was a mass of hideous, twisted wreckage—the Dragon of Chaos, now shrunken many times over. |
| M13 | 仍然有残存的光辉在那团残骸之间游走着 | 叙述 | 卷5，第1033章《沐浴星光》，66行 | There was still a lingering radiance wandering through that cluster of debris. |
| M14 | 从今往后……你们就要自己走了。 | 恩雅 | 卷5，第1033章《沐浴星光》，68行 | From this day forth... you must walk on your own. |
| M15 | 是，吾主。 | 赫拉戈尔 | 卷5，第1033章《沐浴星光》，69行 | Yes, my Lord. |
| M16 | 外面的世界很危险，保护好自己。 | 恩雅 | 卷5，第1033章《沐浴星光》，70行 | The world beyond is dangerous. Guard yourselves well. |
| M17 | 不要忘了偶尔回头看看…… | 恩雅 | 卷5，第1033章《沐浴星光》，72行 | Do not forget to glance back, every now and then... |
| M18 | 默默地注视着那团漂浮在宇宙中的残骸，看着它深处的光芒逐渐熄灭 | 叙述 | 卷5，第1033章《沐浴星光》，67行 | watched in silence as that cluster of wreckage drifted in the universe, watched as the light deep within it gradually went out |

## 3. 外交台词候选

**状态：Dylan 已逐条通过（12-14），可以写进 SQL。** 每位领袖 31 条，条目集与白银一致。类型键登记在各 mod 的 `src/Texts/*_Text_Diplomacy.sql`；只生成 LOC 不等于引擎会显示，默认接收对象与代表团方向分别实测。「全原句」「原句+补」的含义见 §1.2；三位领袖的统计：安达尔 全原句 11、原句+补 20；赫拉戈尔 全原句 16、原句+补 15；恩雅 全原句 7、原句+补 24。

### 3.1 安达尔（Speaker Andar）

| 情境 / 类型键 | 中文（粗体为原句） | English（粗体为官方英译） | 构成 | 类型 |
|---|---|---|---|---|
| FIRST_MEET 初次见面 | **我们已经很多很多年不曾正式邀请过异族来到这里了**。**希望你对我们安排的迎接仪式还算满意**。 | **We have not formally invited representatives of other races here for many years**. **I hope you find our welcoming ceremony satisfactory**. | A01 + A02 | 全原句 |
| VISIT_RECIPIENT 邀请来首都 | **那么请随我来**。阿贡多尔的评议团总部，随时向来客敞开。 | **Then please follow me**. The headquarters of the Talronde Council in Argondor stands open to guests at any time. | A03 | 原句+补 |
| NO_MANS_INFO_EXCHANGE 交换首都位置 | **现在通讯断绝，恶劣的自然条件已经把塔尔隆德各个地区分割开了**。彼此首都的位置，先交换一份吧。 | **Communication is cut off, and the harsh natural conditions have fragmented different areas in Talronde**. Let us first exchange the locations of our capitals. | A04 | 原句+补 |
| GREETING 问候 | **你们来了**。请讲，我在听。 | **You have arrived**. Please speak; I am listening. | A05 | 原句+补 |
| NEAR_INITIATOR_POSITIVE 回礼 | **等价交换啊……现在我们可是欠下许多债务了**。 | **Equivalent exchange... we owe a lot of debts now**. | A06 | 全原句 |
| DECLARE_FRIEND_FROM_AI 提议友谊 | **如今时代已经变了**。塔尔隆德愿与你们订下友好宣言。 | **Now the era has changed**. Talronde would make a declaration of friendship with you. | A07 | 原句+补 |
| ACCEPT_DECLARE_FRIEND_FROM_AI 玩家接受宣友 | **我同意**。**这么简单又原始的办法，我们一开始就应该想到的**。 | **I agree**. **We should have thought of such a simple and primitive method from the beginning**. | A08 + A09 | 全原句 |
| REJECT_DECLARE_FRIEND_FROM_AI 玩家拒绝宣友 | ……**是啊，也是，这不是几年内就能解决的**…… | ...**Yes, indeed, this isn't something that can be resolved within a few years**... | A10 | 全原句 |
| ACCEPT_DECLARE_FRIEND_FROM_HUMAN 接受玩家宣友 | **我对此没有意见，只是要注意，这件事必须格外慎重**。 | **I have no objections to this; just be mindful, this matter must be handled with extreme caution**. | A11 | 全原句 |
| REJECT_DECLARE_FRIEND_FROM_HUMAN 拒绝玩家宣友 | **目前的接触等级已经够高了，暂时没有提升的必要**。 | **The current contact level is already quite high, so there's no need for elevation at the moment**. | A12 | 全原句 |
| MAKE_ALLIANCE_FROM_AI 提议结盟 | **眼下这个局面，再杰出的龙也需要更多帮手**。结盟吧——共同承担，也共享成果。 | **In the current situation, even the most outstanding dragons need more helpers**. Let us ally: share the burdens, and share what comes of them. | A13 | 原句+补 |
| DECLARE_WAR_FROM_HUMAN 被宣战 | **好了，不用说下去了**。战火既已烧到门前，评议团不会再沉默。 | **Alright, no need to go on**. Since the fire has reached our door, the Talronde Council will no longer stay silent. | A14 | 原句+补 |
| DECLARE_WAR_FROM_AI 主动宣战 | **感慨的时间就到此为止吧，我们还要完成最后一步**。评议团已经决定：开战。 | **Let the sentiment end here, we need to complete the final step**. The Talronde Council has decided: war. | A15 | 原句+补 |
| DEFEAT_FROM_HUMAN 被玩家消灭 | **要再看两眼么？启动之后，就再也看不到他们了**。 | **Want to take one last look? Once we launch, we'll never see them again**. | A16 | 全原句 |
| DEFEAT_FROM_AI 被AI消灭 | **留在星球表面的同胞们……造不出第二艘塔尔隆德号**。 | **Our kin who remain on the planetary surface... cannot build a second Talronde Ship**. | A17 | 全原句 |
| ACCEPT_DELEGATION_FROM_HUMAN 接受代表团 | ‘**旅游业’……这可真是个值得怀念的词汇了**。使团请留下。 | '**Tourism'... now that's a word that brings back memories**. Please let the delegation stay. | A18 | 原句+补 |
| REJECT_DELEGATION_FROM_HUMAN 拒绝代表团 | **先观察几天吧，我们要做好准备再与之接触**。 | **Let's observe for a few days first. We should prepare ourselves before direct contact**. | A19 | 全原句 |
| DELEGATION_FROM_AI 派出代表团 | **我们在那边得有一个长期驻守的代表和联络人员**。使团已经出发。 | **We need a permanent representative and liaison there**. Our delegation has set out. | A20 | 原句+补 |
| DENOUNCE_FROM_HUMAN 被谴责 | ……**希望你的判断是正确的**。 | ...**I hope your judgement is correct**. | A21 | 全原句 |
| DENOUNCE_FROM_AI 谴责玩家 | 你所做的一切，评议团都看在眼里。**这件事情很严肃**！ | The Talronde Council has seen everything you have done. **This is very serious**! | A22 | 原句+补 |
| KUDO_EXIT 议程赞许 | **你是最合适的**。这样的往来，评议团都看在眼里。 | **You are the most suitable**. The Talronde Council has taken note of dealings like these. | A23 | 原句+补 |
| WARNING_EXIT 议程警告 | **可是还有一个问题，你们有没有想过**？ | **But there's still a problem, have you ever thought about it**? | A24 | 全原句 |
| ACCEPT_MAKE_DEAL_FROM_AI 玩家接受交易 | **很好，应该这么做**。条目写清楚，评议团与秘银宝库都认这份契约。 | **Good, that should be the approach**. Write the terms clearly, and both the Talronde Council and the Mithril Vault will honor the contract. | A25 | 原句+补 |
| REJECT_MAKE_DEAL_FROM_AI 玩家拒绝交易 | 这笔交易的条件还欠些火候。……**但我仍然不太放心**。 | The terms still need some work. ...**But I still don't feel at ease**. | A26 | 原句+补 |
| MAKE_PEACE_FROM_AI 提议和平 | 这场战事，双方都付出得太多了。**我们不能继续了**。 | Both sides have paid too much for this war. **We cannot proceed further**. | A27 | 原句+补 |
| MAKE_PEACE_AI_ACCEPT_DEAL 接受和平 | ……**就算这是个好消息吧**。战后的日子很长，让我们把这份和平认真地过完。 | ...**I suppose that's good news**. The days after a war are long; let us live this peace through with care. | A28 | 原句+补 |
| MAKE_PEACE_AI_REFUSE_DEAL 拒绝和平 | **这件事情可以暂且放在一边**。评议团需要先与欧米伽交换数据，再给出答复。 | **This matter can be set aside for now**. The Talronde Council must first exchange data with Omega before it gives an answer. | A29 | 原句+补 |
| OPEN_BORDERS_FROM_AI 提议开放边界 | **我们将向外界敞开大门**。龙族的疆域，也向贵国的来客敞开。 | **We are opening our doors to the outside world**. The Dragonkin's lands are open to your travelers as well. | A30 | 原句+补 |
| ACCEPT_OPEN_BORDERS_FROM_HUMAN 接受开放边界 | **我认为这没有问题**。塔尔隆德的天空封闭得太久了，也该有客人来看一看。 | **I believe there's no issue with that**. Talronde's sky has been closed for too long; it is time for guests to see it. | A31 | 原句+补 |
| REJECT_OPEN_BORDERS_FROM_HUMAN 拒绝开放边界 | 边界暂时还不能开放。**一切长距离活动都危险重重**。 | The borders cannot be opened yet. **All long-distance activities are fraught with danger**. | A32 | 原句+补 |
| WARNING_TOO_MANY_TROOPS_NEAR_ME 边境驻军警告 | 贵方的部队在我们的边境停留已有一段时间了。**我们并不是质疑，我们只是……有点惊讶**。 | Your troops have been stationed at our border for some time. **We're not questioning, we're just... a bit surprised**. | A33 | 原句+补 |

### 3.2 赫拉戈尔（Heragor）

| 情境 / 类型键 | 中文（粗体为原句） | English（粗体为官方英译） | 构成 | 类型 |
|---|---|---|---|---|
| FIRST_MEET 初次见面 | **你们可以直接称呼我的名字，赫拉戈尔**。 | **You may simply call me by name**, Heragor. | H01 | 全原句 |
| VISIT_RECIPIENT 邀请来首都 | **诸位客人，我来接引你们前往上层圣殿**。**请随我来**。 | **Guests, I have come to guide you to the Upper Sanctum**. **Please follow me**. | H02 + H03 | 全原句 |
| NO_MANS_INFO_EXCHANGE 交换首都位置 | **我们已经记下了出现信号的方位**。首都的位置，也请交换一份。 | **We have already recorded the positions of the signals**. Let us exchange the locations of our capitals as well. | H04 | 原句+补 |
| GREETING 问候 | **塔尔隆德的变化很大**，**这边的情况不必细说**。 | **Talronde has changed greatly**; **there's no need to go into detail about conditions here**. | H05 + H06 | 全原句 |
| NEAR_INITIATOR_POSITIVE 回礼 | **这一次，塔尔隆德欠下了一个巨大的人情**。 | **This time, Talronde owes a significant favor**. | H07 | 全原句 |
| DECLARE_FRIEND_FROM_AI 提议友谊 | **你是我们巨龙永远的朋友**。龙族愿与阁下订下友好宣言。 | **You are forever a friend of our dragons**. The Dragonkin offer you a declaration of friendship. | H08 | 原句+补 |
| ACCEPT_DECLARE_FRIEND_FROM_AI 玩家接受宣友 | **那就学，从头学**。朋友之间的往来，也从这里开始。 | **Then we learn, start learning**. Dealings between friends begin here as well. | H09 | 原句+补 |
| REJECT_DECLARE_FRIEND_FROM_AI 玩家拒绝宣友 | ……**我尊重您的选择**，**那么您请自便**。 | ...**I respect your choice**, **then feel free**. | H10 + H11 | 全原句 |
| ACCEPT_DECLARE_FRIEND_FROM_HUMAN 接受玩家宣友 | ……**那么，我会尽可能帮忙**。这份友好，龙族记下了。 | ...**Then I will help as much as I can**. The Dragonkin will remember this friendship. | H12 | 原句+补 |
| REJECT_DECLARE_FRIEND_FROM_HUMAN 拒绝玩家宣友 | **我还需要了解更多**。龙族眼下无意走得更近，请阁下见谅。 | **I still need to learn more**. The Dragonkin have no wish to draw closer for now; I ask for your understanding. | H13 | 原句+补 |
| MAKE_ALLIANCE_FROM_AI 提议结盟 | **与其等着情况继续恶化**，**我们不如主动做些什么**。结盟吧，阁下。 | **Instead of waiting for the situation to worsen**, **we should take proactive measures**. Let us ally. | H15 + H16 | 原句+补 |
| DECLARE_WAR_FROM_HUMAN 被宣战 | **一切已经改变了，历史不会在这里重复**。 | **Everything has changed, history will not repeat itself here**. | H18 | 全原句 |
| DECLARE_WAR_FROM_AI 主动宣战 | **我们必须在承认现实的前提下采取行动**。龙族宣战。 | We must act with reality acknowledged. The Dragonkin declare war. | H19 | 原句+补 |
| DEFEAT_FROM_HUMAN 被玩家消灭 | **只要砸碎锁链，总有新的苗木会从废墟中生长出来**。 | **As long as the chains are shattered, new saplings will always grow from the ruins**. | H20 | 全原句 |
| DEFEAT_FROM_AI 被AI消灭 | **我们会成为泥土，而种子……早已种下**。 | **We will become the soil, and the seeds...have already been planted**. | H21 | 全原句 |
| ACCEPT_DELEGATION_FROM_HUMAN 接受代表团 | **请坐吧**，**您可以放松一些**。 | **Please, have a seat**, **you can relax a bit**. | H22 + H23 | 全原句 |
| REJECT_DELEGATION_FROM_HUMAN 拒绝代表团 | **请见谅，因为我不希望太过引人注目**。 | **Please forgive me, as I wish to be less conspicuous**. | H24 | 全原句 |
| DELEGATION_FROM_AI 派出代表团 | **我已经派人去安排了**。 | **I've already sent people to make arrangements**. | H25 | 全原句 |
| DENOUNCE_FROM_HUMAN 被谴责 | 阁下的话，我听见了。……**这确实是个问题**。 | I have heard your words. ...**That indeed is a problem**. | H26 | 原句+补 |
| DENOUNCE_FROM_AI 谴责玩家 | 阁下的所作所为，龙族看在眼里。这件事，**不能有一丝一毫的折扣和‘讨论’空间**。 | The Dragonkin have seen what you have done. In this matter there is **no room for any discount or 'discussable' space**. | H27 | 原句+补 |
| KUDO_EXIT 议程赞许 | 阁下走在通往星空的路上。**迈向星空就是最大的反击**。 | You walk the road toward the stars. **Reaching for the stars is the greatest counterattack**. | H28 | 原句+补 |
| WARNING_EXIT 议程警告 | 阁下停在原地，以为这样便安全。**但这种‘安全’并无意义**。 | You stay where you are and believe yourself safe. But such 'safety' means nothing. | H29 | 原句+补 |
| ACCEPT_MAKE_DEAL_FROM_AI 玩家接受交易 | **巨龙恪守承诺，我们欠多少就还多少，能拿出什么就拿出什么**。 | **Dragons keep their promises, we repay what we owe, whatever we can offer, we'll offer it**. | H30 | 全原句 |
| REJECT_MAKE_DEAL_FROM_AI 玩家拒绝交易 | **抱歉，这方面我帮不上你的忙**。 | **I'm sorry, I can't help you with that**. | H31 | 全原句 |
| MAKE_PEACE_FROM_AI 提议和平 | 战争已经让龙族失去了足够多。**我们换个话题吧**，**比如讨论一下经济振兴计划的细节**。 | The war has already cost the Dragonkin enough. **Let's change the topic**. **Perhaps we should discuss the details of the economic revitalization plan**. | H32 + H33 | 原句+补 |
| MAKE_PEACE_AI_ACCEPT_DEAL 接受和平 | **我们一点一点来，从零开始，从孵化后代开始，我们会在这片废土上重建龙族的**。 | **We will take it bit by bit, start from zero, beginning with nurturing offspring, and we will rebuild Dragonkin society on this wasteland**. | H34 | 全原句 |
| MAKE_PEACE_AI_REFUSE_DEAL 拒绝和平 | **现在我们没办法具体讨论这件事情**。 | **We can't discuss this matter in detail now**. | H35 | 全原句 |
| OPEN_BORDERS_FROM_AI 提议开放边界 | **塔尔隆德封闭的时代已经结束了**。龙族的疆域，如今向阁下的来客开放。 | **The era of Talronde's isolation is over**. The Dragonkin's lands are now open to your travelers. | H17 | 原句+补 |
| ACCEPT_OPEN_BORDERS_FROM_HUMAN 接受开放边界 | **您可以在这片土地上多停留些日子，耐心等待转机出现**。 | **You can stay on this land for a few more days and patiently wait for a turn of events**. | H36 | 全原句 |
| REJECT_OPEN_BORDERS_FROM_HUMAN 拒绝开放边界 | 空域暂时不对外开放。**塔尔隆德是一个足够富足的家园，并没有离开的必要**。 | Our skies stay closed for the time being. **Talronde is a sufficiently abundant home, there's no need to leave**. | H14 | 原句+补 |
| WARNING_TOO_MANY_TROOPS_NEAR_ME 边境驻军警告 | 阁下的军队在龙族的边境停留得太久了。这**最近令我越来越不安了**，请给我一个明确的说法。 | Your army has lingered at the Dragonkin's border for too long. It **has been making me more uneasy lately**; give me a clear account. | H37 | 原句+补 |

### 3.3 恩雅（Dragon God Enya）

| 情境 / 类型键 | 中文（粗体为原句） | English（粗体为官方英译） | 构成 | 类型 |
|---|---|---|---|---|
| FIRST_MEET 初次见面 | **我想这样面对面的交谈会让气氛更好一些**。**握手——这应该是凡人世界最新的礼节**？ | **I think a face-to-face conversation like this would improve the atmosphere**. **A handshake — this should be the newest etiquette among mortals**? | E01 + E02 | 全原句 |
| VISIT_RECIPIENT 邀请来首都 | 来阿贡多尔坐一坐吧。**如果你感觉不适，我可以让这里变成别的样子——甚至变成你熟悉的某个房间**。 | Come and sit with me in Argondor. **If you feel uncomfortable, I can turn this place into something else—even a familiar room of yours**. | E03 | 原句+补 |
| NO_MANS_INFO_EXCHANGE 交换首都位置 | 把彼此的住处告诉对方吧。**我让安达尔做的安排，要让我们的客人看到一个完整的塔尔隆德**。 | Let us tell each other where we live. **I instructed Andar to arrange this, to let our guests see a complete Talronde**. | E04 | 原句+补 |
| GREETING 问候 | **还有什么想问的么**？**时间还早，我们可以多聊一点**。 | **Is there anything else you want to ask**? **It's early, we can chat a bit more**. | E05 + E06 | 全原句 |
| NEAR_INITIATOR_POSITIVE 回礼 | **仅此一项，你带给我的意外就已经超过了这一季人类文明带给我意外的总和**。 | **Just this alone, the surprise you brought me has already surpassed the total surprises brought by this entire season of human civilization**. | E07 | 全原句 |
| DECLARE_FRIEND_FROM_AI 提议友谊 | **我开始越来越欣赏你了**。不妨做个朋友，订下这份友好宣言。 | **I am starting to appreciate you more and more**. Why not be friends? Let us sign this declaration of friendship. | E08 | 原句+补 |
| ACCEPT_DECLARE_FRIEND_FROM_AI 玩家接受宣友 | **对我而言，出乎意料的事情比万事尽在掌握要更加难得**。 | **For me, unexpected things are much more precious than having everything under control**. | E10 | 全原句 |
| REJECT_DECLARE_FRIEND_FROM_AI 玩家拒绝宣友 | **邀请是一回事，赴约是另一回事**。我不勉强。 | **An invitation is one thing; attending it is another**. I will not press you. | E11 | 原句+补 |
| ACCEPT_DECLARE_FRIEND_FROM_HUMAN 接受玩家宣友 | 好啊。**你几乎是我见过的最有趣的人类之一了**，这份友好，我欣然接受。 | Of course. **You are almost one of the most interesting humans I have ever seen**; I accept this friendship gladly. | E09 | 原句+补 |
| REJECT_DECLARE_FRIEND_FROM_HUMAN 拒绝玩家宣友 | 现在还不能答应。有些事，我**既不知道，也不能说**。请别见怪。 | I cannot agree just now. There are things I **neither know, nor can I say**. Please do not take offense. | E12 | 原句+补 |
| MAKE_ALLIANCE_FROM_AI 提议结盟 | 世上的风浪，**谁也不能独善其身**。结盟吧，我愿与你并肩。 | In the storms of the world, **no one can escape unscathed**. Let us ally; I am willing to stand beside you. | E13 | 原句+补 |
| DECLARE_WAR_FROM_HUMAN 被宣战 | 你选择了战争。**自然法则对失败者从不宽容**。 | You have chosen war. **The laws of nature are never lenient to failures**. | E14 | 原句+补 |
| DECLARE_WAR_FROM_AI 主动宣战 | **我确实不希望自己陷入疯狂**……可这一次，我不能让你们再靠近了。 | **I truly don't wish to fall into madness**... but this time, I cannot let you come any closer. | E15 | 原句+补 |
| DEFEAT_FROM_HUMAN 被玩家消灭 | 这就是**凡人与神明最终的落幕**么……也好。 | So this is **the final curtain between mortals and gods**... Very well. | E16 | 原句+补 |
| DEFEAT_FROM_AI 被AI消灭 | **昨日如此，今日如此，永远如此**……保重，孩子们。 | **Yesterday, today, forever**... take care, children. | E17 | 原句+补 |
| ACCEPT_DELEGATION_FROM_HUMAN 接受代表团 | **今天不是礼拜的日子，你可以放松一些**。 | **Today is not the day for worship; you can relax a little**. | E18 | 全原句 |
| REJECT_DELEGATION_FROM_HUMAN 拒绝代表团 | **你们该返回洛伦大陆了**。我是认真的——这是为你们好。 | **You should be returning to the Loren Continent**. I mean it. It is for your own good. | E19 | 原句+补 |
| DELEGATION_FROM_AI 派出代表团 | 我派了人去向你们问好。**外面的世界……有趣么**？ | I have sent someone to greet you. **Is the world outside...interesting**? | E20 | 原句+补 |
| DENOUNCE_FROM_HUMAN 被谴责 | **不要把我想象的太过闭塞和盲目**。 | **Do not imagine me as excessively closed or blind**. | E21 | 全原句 |
| DENOUNCE_FROM_AI 谴责玩家 | 我对你们有些失望。**你低估了我们‘身不由己’的程度**。 | I am somewhat disappointed in you. **You underestimate the degree of our 'not being our own masters'**. | E23 | 原句+补 |
| KUDO_EXIT 议程赞许 | 你们还没有走得太远，**所以仍然有选择和试错的机会**。这样的处境，我有些羡慕。 | You have not gone too far yet, so you still have **opportunities for choices and trial and error**. I confess I envy that. | E32 | 原句+补 |
| WARNING_EXIT 议程警告 | **记住，千万记住——不管是任何凡人种族，他们都只有一次机会**。 | **Remember this, remember it well—no matter which Mortal Races they are, they only have one chance**. | E22 | 全原句 |
| ACCEPT_MAKE_DEAL_FROM_AI 玩家接受交易 | 好，成交。**既然如此，那我就不问了**。 | Good, it is done. **In that case, I won't ask further**. | E24 | 原句+补 |
| REJECT_MAKE_DEAL_FROM_AI 玩家拒绝交易 | **可惜的是，我给不了你答案**……这个条件，请再想一想。 | **Unfortunately, I can't give you an answer**... Please think the terms over again. | E25 | 原句+补 |
| MAKE_PEACE_FROM_AI 提议和平 | 停手吧。再打下去不会有赢家——**让一切静止下来**，是我所知的保全之法。 | Stop. No one wins if this goes on—**making everything stationary** is the only way I know to keep you safe. | E26 | 原句+补 |
| MAKE_PEACE_AI_ACCEPT_DEAL 接受和平 | **我很高兴**，你们愿意停手。孩子们的伤，会慢慢养好。 | **I'm very pleased** that you are willing to stop. The children's wounds will heal in time. | E27 | 原句+补 |
| MAKE_PEACE_AI_REFUSE_DEAL 拒绝和平 | 还不行。**第三个故事还没有发生**。 | Not yet. **The third story hasn't happened yet**. | E28 | 原句+补 |
| OPEN_BORDERS_FROM_AI 提议开放边界 | 摇篮的门，可以为你们开一道缝。**时间还早，我们可以多聊一点**。 | The Cradle's door may open a crack for you. **It's early, we can chat a bit more**. | E06 | 原句+补 |
| ACCEPT_OPEN_BORDERS_FROM_HUMAN 接受开放边界 | 可以，请随意走走看看。**不要在意，只是……风声**。 | Very well; look around as you please. **Pay it no mind, it is only... the sound of storms**. | E29 | 原句+补 |
| REJECT_OPEN_BORDERS_FROM_HUMAN 拒绝开放边界 | 边界暂时还不能开放，我不想让孩子们先去冒险。**至少对我而言，‘母亲’这个角色更令我满意一点**。 | The borders cannot open yet; I would not have the children be the first to take risks. **For me, the role of 'mother' is more satisfying**. | E30 | 原句+补 |
| WARNING_TOO_MANY_TROOPS_NEAR_ME 边境驻军警告 | 你的士兵离我的孩子们太近了。**即便陨石坠落，大护盾也能安然无恙**。 | Your soldiers are too close to my children. **Even if meteors fall, the Great Shield could remain unscathed**. | E31 | 原句+补 |

### 3.4 公开议程（草案，D11）

每位领袖一项议程。议程 ID 按领袖取（`AGENDA_TSOD_TALRONDE_ANDAR` / `_HERAGOR` / `_ENYA`，不随显示名变）；赞许与警告台词是 §3.1–§3.3 的 KUDO_EXIT 与 WARNING_EXIT 两行。显示名必须是原著里的用语，出处已用 `tools/novel_grep.py --verify` 回查；官方先例是引擎里已有的议程，条件与取值照它们落地，实现与实测归 #75–#77。

| 领袖 | 议程名（推荐） | English | 原著出处 | 喜欢（+） | 讨厌（−） | 官方先例与取值 |
|---|---|---|---|---|---|---|
| 安达尔 | 还款日 | Repayment Day（自拟，译本只有 the third day after his debt was due） | 卷1，第0029章《秘银宝库》，1541行 | 与他有商路往来的文明 | 背信突袭宣战的文明 | 喜欢项照 Wilhelmina 的 `AGENDA_BILLIONAIRE`（`MODIFIER_PLAYER_DIPLOMACY_TRADE_RELATIONS`）；讨厌项照 `AGENDA_BACKSTAB_AVERSE` 的突袭宣战项，−10，每 10 回合衰减 1 点 |
| 赫拉戈尔 | 迈向星空 | Reaching for the Stars（官方，H28 译本原句） | 卷5，第1033章《沐浴星光》，40行 | 科技值高于基准的文明 | 科技值低于基准的文明 | 照 Seondeok 的 `AGENDA_CHEOMSEONGDAE`（`PLAYER_HAS_HIGH_SCIENCE` / `PLAYER_HAS_LOW_SCIENCE`），+8 / −8 |
| 恩雅 | 选择和试错 | Choices and Trial and Error（官方片段，E32 译本） | 卷4，第0973章《离开与火花》，11334行 | 不是好战者的文明 | 好战者 | 照 Gandhi 的 `AGENDA_PEACEKEEPER`（`PLAYER_NOT_WARMONGER_SUBJECT` / `PLAYER_IS_WARMONGER_SUBJECT`），+5 / −8 |

议程描述（草案，机制文本不用第二人称）：

| 领袖 | 中文 | English |
|---|---|---|
| 安达尔 | 重视信誉与契约。喜欢与他有商路往来的文明，讨厌背信突袭宣战的文明。 | Values credit and contracts. Likes civilizations that trade with him; dislikes civilizations that declare surprise wars. |
| 赫拉戈尔 | 把希望押在星空上。喜欢科技值高于基准的文明，讨厌科技值落后、停在原地的文明。 | Stakes his hopes on the stars. Likes civilizations with high Science; dislikes those that fall behind and stand still. |
| 恩雅 | 愿凡人保有选择与试错的余地。亲近维持和平的文明，讨厌好战者。 | Wishes mortals to keep room for choice and trial and error. Favors civilizations that keep the peace; dislikes warmongers. |

备选议程名（同样已回查原著）：

| 领袖 | 备选 | 原著出处 | 取舍 |
|---|---|---|---|
| 安达尔 | 信誉举世皆知 | 卷1，第0260章《新成果？》，13195行 | 与领袖能力「信誉的力量」字面相近，易混；所以推荐「还款日」 |
| 赫拉戈尔 | 沐浴星光 | 卷5，第1033章《沐浴星光》，2行（章名） | 偏意象，不带「评价他国」的含义 |
| 恩雅 | 只有一次机会 | 卷4，第0960章《“众神”》，10463行（「不管是任何凡人种族，他们都只有一次机会」） | 对应警告一侧（E22），语气偏重；所以推荐「选择和试错」（赞许一侧，E32） |

## 4. 系列联动问候

对象是三个系列 mod 的领袖。联动只写在塔尔隆德自己的 `Compat/TsoDTL_Compat_Leaders.sql` 里，对方领袖存在时才写行（master-plan §1）。**只写有原著依据的**，没有依据的列入 §4.2。

### 4.1 已写（6 条）

**状态：Dylan 已逐条通过（12-14），可以写进 SQL。**

| 键 / 说话人 → 对象 | 对象 ID | 中文（粗体为原句） | English（粗体为官方英译） | 构成 | 类型 |
|---|---|---|---|---|---|
| LINK_ANDAR_GAWAIN 安达尔→高文·塞西尔 | LEADER_TSOD_GAWAIN_CECIL | **高文·塞西尔这个变数，确实有点不一样**。**我们已经很多很多年不曾正式邀请过异族来到这里了**。 | **The variable that is Gawain Cecil is indeed somewhat different**. **We have not formally invited representatives of other races here for many years**. | A34 + A01 | 全原句 |
| LINK_HERAGOR_GAWAIN 赫拉戈尔→高文·塞西尔 | LEADER_TSOD_GAWAIN_CECIL | **高文·塞西尔……这一次，塔尔隆德欠下了一个巨大的人情**。 | **Gawain Cecil... this time, Talronde owes a significant favor**. | H07 | 全原句 |
| LINK_ENYA_GAWAIN 恩雅→高文·塞西尔 | LEADER_TSOD_GAWAIN_CECIL | **握手——这应该是凡人世界最新的礼节**？**我开始越来越欣赏你了，‘高文·塞西尔’，你几乎是我见过的最有趣的人类之一了**。 | **A handshake — this should be the newest etiquette among mortals**? **I am starting to appreciate you more and more, 'Gawain Cecil', you are almost one of the most interesting humans I have ever seen**. | E02 + E33 | 全原句 |
| LINK_ANDAR_ROSETTA 安达尔→罗塞塔·奥古斯都 | LEADER_TSOD_ROSETTA_AUGUSTUS | 罗塞塔·奥古斯都。**人类的提丰帝国同样在产生规模巨大的变化，技术和文化的突破都在进行**。 | Rosetta Augustus. **The human Typhon Empire is also undergoing massive changes. There are breakthroughs in technology and culture**. | A35 | 原句+补 |
| LINK_ENYA_ROSETTA 恩雅→罗塞塔·奥古斯都 | LEADER_TSOD_ROSETTA_AUGUSTUS | 罗塞塔·奥古斯都。**神明之间难以相互交流，但我通过自己的方式，可以掌握部分神明的大致情况**。听说你们家族曾与一个自称为神的存在共生了两个世纪，我们大概有不少话可以说。 | Rosetta Augustus. **Communication between gods is difficult, but through my own way, I can grasp the general situation of some gods**. I hear your house lived alongside a self-proclaimed god for two centuries; I expect we have a great deal to talk about. | E34 | 原句+补 |
| LINK_ANDAR_BELSETIA 安达尔→贝尔塞提娅·晨星 | LEADER_TSOD_BELSETIA_MORNINGSTAR | 贝尔塞提娅女皇。**精灵的白银帝国也在逐渐‘解冻’**，**他们也陷入了和我们类似的技术泥潭**。 | Empress Belsetia. **The elves' Silver Empire is also gradually 'thawing,'** **they have fallen into a technical mire similar to ours**. | A36 + A37 | 原句+补 |

说明：安达尔对高文的评语在原著里是对梅丽塔说的（卷3，第0689章，7666行），当面致词是迁移；恩雅对罗塞塔的问候取自她谈神明的原句，后半句依据罗塞塔自述奥古斯都家族与自称为神的存在共生两个世纪（卷5，第1084章，2969行），原著没有二人直接对话。

### 4.2 联动缺口（留空，不写台词）

没有原著依据的缺口留空（Dylan 12-14）。下表给每个缺口对应的原著章节与可点击入口，链接到[原著考据](lore-notes.md)的相应小节；要看原文用 `python3 tools/novel_grep.py --chapter <章号> --lines 60`。

| 缺口 | 对象 ID | 现有素材与缺口 | 章节索引 |
|---|---|---|---|
| 赫拉戈尔 → 罗塞塔 | LEADER_TSOD_ROSETTA_AUGUSTUS | 原著没有赫拉戈尔对罗塞塔或冬堡之战的直接表态。成年礼与冬堡战役同一时刻发生，但龙族是否把战神陨落归功于冬堡，原文没有写。 | 卷4，第1024章，14643–14646行；第1025章，14698行（Q09 是罗塞塔一侧的话）。入口：[原著考据 §10.2](lore-notes.md#102-罗塞塔奥古斯都提丰)、[成年礼的章节与时间线](lore-notes.md#81-章节与时间线) |
| 赫拉戈尔 → 贝尔塞提娅 | LEADER_TSOD_BELSETIA_MORNINGSTAR | 二人只有同席的记录，没有对话。群星圣殿与塔尔隆德号同为先祖遗产的对照不是原著内容。 | 卷6，第1499章，9851–9853行；卷5，第1129章，5465行（女皇谈神明与星空）。入口：[原著考据 §10.3](lore-notes.md#103-贝尔塞提娅晨星白银) |
| 恩雅 → 贝尔塞提娅 | LEADER_TSOD_BELSETIA_MORNINGSTAR | 阿莫恩称贝尔塞提娅理论上是自己的「女祭司」，恩雅与阿莫恩同为退休神明、常打牌局；这些都属成年礼之后的时间线，恩雅与贝尔塞提娅没有直接对话。 | 卷6，第1316章，174行；卷5，第1160章，7084行；第1163章，7279–7280行；卷6，第1428章，5855–5857行。入口：[原著考据 §10.3](lore-notes.md#103-贝尔塞提娅晨星白银) |
| 恩雅 → 高文（成年礼之后版） | LEADER_TSOD_GAWAIN_CECIL | Q64「我这一百八十七万年来只有你这么一个朋友」属成年礼之后的时间线，恩雅外交台词不取该时间线的材料。 | 卷5，第1236章，11011、11016行；卷6，第1499章，9859行。入口：[原著考据 §10.1](lore-notes.md#101-高文塞西尔塞西尔) |
| 赫拉戈尔的星海 / 起航者彩蛋 | LEADER_TSOD_GAWAIN_CECIL | 原著里「起航者」是另一个已离去的文明，塔尔隆德号是龙族自己造的船（F21），赫拉戈尔与高文没有谈起航者的场景。 | 卷5，第1033章，6行；第1138章，5946行；第1143章，6160–6162行。入口：[原著考据 F21](lore-notes.md#113-赫拉戈尔) |

### 4.3 联动态度取值（草案，D11）

写法照白银 `Compat/TsoDSE_Compat_Cecil.sql`：每一对两条 `MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER`（塔尔隆德领袖对对方、对方对塔尔隆德领袖各一条），条件 `REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES`，挂各自的领袖特性，不写 `StatementKey`（不是议程，AI 不会因此夸或警告）；系列现有联动取值是 +6（提丰与塞西尔、白银与塞西尔）。草案按原著依据分三档：直接往来或欠人情、赞赏 +8；直接往来 +6；只有评价 +3。

| 领袖 ↔ 对象 | 对象 ID | 取值（双向各一条） | 依据 |
|---|---|---|---|
| 安达尔 ↔ 高文·塞西尔 | LEADER_TSOD_GAWAIN_CECIL | +6 | 直接往来：安达尔称高文是不一样的「变数」，秘银宝库接下他的委托（卷3，第0689章，7666、7668行） |
| 赫拉戈尔 ↔ 高文·塞西尔 | LEADER_TSOD_GAWAIN_CECIL | +8 | 欠人情：「塔尔隆德欠下了一个巨大的人情」（H07，卷5，第1120章，4977行） |
| 恩雅 ↔ 高文·塞西尔 | LEADER_TSOD_GAWAIN_CECIL | +8 | 赞赏：「几乎是我见过的最有趣的人类之一」（E33，卷4，第0951章，9864行） |
| 安达尔 ↔ 罗塞塔·奥古斯都 | LEADER_TSOD_ROSETTA_AUGUSTUS | +3 | 只有评价：提丰在产生规模巨大的变化（A35，卷3，第0689章，7664行） |
| 恩雅 ↔ 罗塞塔·奥古斯都 | LEADER_TSOD_ROSETTA_AUGUSTUS | +3 | 只有评论：谈神明与奥古斯都家族的共生（E34；卷5，第1084章，2969行），二人没有直接往来 |
| 安达尔 ↔ 贝尔塞提娅·晨星 | LEADER_TSOD_BELSETIA_MORNINGSTAR | +3 | 只有评价：白银在逐渐「解冻」（A36，卷3，第0689章，7664行） |

保守备选：六对全部取系列惯例 +6。态度说明文本（`LOC_DIPLO_MODIFIER_TSOD_TALRONDE_<MOD>_*`，ids §3.13）按各行「依据」一句话写成，由 `Compat/TsoDTL_Compat_Leaders.sql` 的配对表落地，英文照 [terms-en](research/terms-en.md)。

## 5. 成年礼历史时刻

### 5.1 形式

> 12-26 起这两个时刻改用官方剧情弹窗，不再有载体建筑，也不进时间轴。弹窗标题是下表的「载体名称」；正文：开始用「面板正文」，结束用对答全段；效果行写暂停或恢复的收益与 +4 时代得分。「描述」和官方句式的读法不再使用，留作备查。

成年礼有两个历史时刻：**开始时刻**在成年礼启动时授予，**结束时刻**在成年礼完成时授予。官方历史时刻每种类型每局只有一个，所以两个时刻各用一个独立载体建筑加 `MomentIllustrations`（套件 `domains/lua/runtime/moment-from-script.md`，master-plan §7.5）。官方句式是「{BuildingType}体现出了我们的价值观和先进性，人民十分自豪。」/ "Our people take pride in the {BuildingType}, which reflects our values and priorities."，所以**载体名称要能嵌进这句话**。「描述」是载体的百科或悬浮文本，「面板正文」是时间线面板的两三句叙事；人物对白按原著用「」引出，其余不用第二人称，不写地下武器阵列（F24）。

中文名「熄灯」对应项目名 Polar Night Blackout（Dylan 12-13）；原著里该刻是极昼的黄昏（卷4，第1025章，14650行），英文名保留 Polar Night。

开始与结束各成一套，每套含：载体名称、描述、面板正文、同槽位的通知、原句出处。结束时刻固定为「临别叮嘱」，开始时刻选定候选 A「授权指令」（Dylan 12-14）；候选 B、C 照原稿留在 §5.2 备查。

### 5.2 开始时刻（A 选定，B、C 备查）

三套都取自成年礼开始前后的原著段落（卷4，第1024–1025章）。

#### 选定：授权指令（候选 A）

| 项 | 中文 | English |
|---|---|---|
| 载体名称 | 授权指令 | Authorization Command |
| 描述 | 龙神的视线投向洛伦的一瞬间，议长安达尔下达授权指令，欧米伽获得自由，成年礼开始。 | In the instant the Dragon God's gaze turned toward Loren, Speaker Andar gave the authorization command, Omega was set free, and the Coming-of-Age Ceremony began. |
| 面板正文 | **一百多万年来，塔尔隆德第一次完全消失在龙神的视线中**。心灵王座大厅里，议长安达尔下达了授权指令：**成年礼**。 | **For the first time in over one million years, Talronde completely vanished from the Dragon God's sight**. In the hall of the Throne of the Mind, Speaker Andar gave the authorization command: **Coming-of-age ceremony**. |
| 通知摘要（USER_DEFINED_8） | 授权指令 | Authorization Command |
| 通知正文 | 议长下达授权指令，欧米伽获得自由。灯火熄灭，海外分部收益、龙卵孵化与溢出加成暂停。 | The Speaker issues the authorization command and Omega is freed. The lights go out; overseas branch income, Dragon Egg incubation and the overflow bonus are suspended. |
| 原句 | M01 M02 M03：「一百多万年来，塔尔隆德第一次完全消失在龙神的视线中。」（叙述，卷4，第1024章，14643行）；安达尔「授权指令——成年礼。」（14645行）；「欧米伽，你自由了！！」（14646行） |  |

这是仪式的真正触发点：成年礼由安达尔的授权指令启动，与「迟到」「锁链」等意象无关，最贴近游戏里「玩家下令启动」的操作。

#### 备查：准备好了（候选 B）

| 项 | 中文 | English |
|---|---|---|
| 载体名称 | 准备好了 | Ready |
| 描述 | 龙神问龙族是否准备好了，赫拉戈尔答：「是的，吾主。」 | The Dragon God asked whether the Dragonkin were ready, and Heragor answered: "Yes, my Lord." |
| 面板正文 | 神明平静地问：「**你们准备好了么？**」赫拉戈尔答：「**是的，吾主。**」「**只要砸碎锁链，总有新的苗木会从废墟中生长出来**。」 | The god calmly asked: "**Are you ready?**" Heragor answered: "**Yes, my Lord.**" "**As long as the chains are shattered, new saplings will always grow from the ruins**." |
| 通知摘要（USER_DEFINED_8） | 准备好了 | Ready |
| 通知正文 | 龙神问：「你们准备好了么？」赫拉戈尔答：「是的，吾主。」成年礼开始，海外分部收益、龙卵孵化与溢出加成暂停。 | The Dragon God asks: "Are you ready?" Heragor answers: "Yes, my Lord." The ceremony begins; overseas branch income, Dragon Egg incubation and the overflow bonus are suspended. |
| 原句 | M07 M08 H20：恩雅「你们准备好了么？」（卷4，第1025章，14655行）；赫拉戈尔「是的，吾主。」（14656行）；「只要砸碎锁链，总有新的苗木会从废墟中生长出来」（14658行）。另有 M09 M10：恩雅「纵使这会让你们成为欧米伽的一部分？」（14657行）、「那么今天……你们成年了。」（14659行）可作为百科补充 |  |

#### 备查：熄灯（候选 C）

| 项 | 中文 | English |
|---|---|---|
| 载体名称 | 熄灯 | Polar Night Blackout |
| 描述 | 灯火熄灭约两秒，大护盾消散，未经过滤的霞光第一次直接照在龙族的大地上。 | For about two seconds the lights went out and the Great Shield faded, and unfiltered sunset light fell on the land of dragons for the first time. |
| 面板正文 | **大约两秒钟的沉寂与昏暗**：**所有的交通停摆，所有的灯火熄灭，所有的投影幕墙都褪去光彩，还原到原本灰扑扑的形态，大护盾在一阵闪烁中消失**。**原始的、不经任何过滤的霞光百万年来第一次直接照耀在巨龙的大地上**。 | **About two seconds of silence and darkness**: **all transportation halted, all lights extinguished, all projection walls faded back to their original dull form, the Great Shield vanished in a flicker**. **The primitive, unfiltered sunset light for the first time in millions of years directly shone upon the land of dragons**. |
| 通知摘要（USER_DEFINED_8） | 熄灯 | Polar Night Blackout |
| 通知正文 | 灯火熄灭，大护盾消散。成年礼开始：海外秘银分部收益、龙卵孵化与溢出宜居加成暂停。 | The lights go out and the Great Shield fades. The Coming-of-Age Ceremony begins: overseas Mithril Vault Branch income, Dragon Egg incubation and the overflow-amenity bonus are suspended. |
| 原句 | M06 M04 M05：叙述，卷4，第1025章，14650行 |  |

名称就是游戏里的「熄灯」冻结项；全是叙述句，面板正文按原句缩写，没有对白。

开始时刻三套嵌入官方句式的读法：

- A（选定）：「授权指令」体现出了我们的价值观和先进性，人民十分自豪。 / Our people take pride in Authorization Command, which reflects our values and priorities.
- B：「准备好了」体现出了我们的价值观和先进性，人民十分自豪。 / Our people take pride in Ready, which reflects our values and priorities.
- C：「熄灯」体现出了我们的价值观和先进性，人民十分自豪。 / Our people take pride in Polar Night Blackout, which reflects our values and priorities.

### 5.3 结束时刻（固定）

结束时刻取恩雅消散的一段（卷5，第1033章《沐浴星光》，65–75行）：龙神残骸里的光芒熄灭，一个模糊的声音向赫拉戈尔说出三句叮嘱，他每一次都答「是，吾主」。声音的说话人是恩雅（Q15–Q17 同段，原文写作「分不清是现实还是虚幻的声音」，没有点名；归属恩雅已由 Dylan 12-14 认可，卷5，第1033章，68行）。

| 项 | 中文 | English |
|---|---|---|
| 载体名称 | 临别叮嘱 | Parting Words |
| 描述 | “从今往后……你们就要自己走了。”<br>“是，吾主。” | "From this day forth... you must walk on your own."<br>"Yes, my Lord." |
| 面板正文（原文） | 赫拉戈尔紧绷着的面孔又慢慢放松下来，他默默地注视着那团漂浮在宇宙中的残骸，看着它深处的光芒逐渐熄灭。<br>一个模模糊糊的、分不清是现实还是虚幻的声音突然在他意识深处响起：“从今往后……你们就要自己走了。”<br>“是，吾主。”<br>“外面的世界很危险，保护好自己。”<br>“是，吾主。”<br>“不要忘了偶尔回头看看……”<br>“是，吾主。”<br>“……”<br>“是，吾主。” | Heragor’s taut expression slowly relaxed. He watched in silence as that cluster of wreckage drifted in the universe, watched as the light deep within it gradually went out.<br>A vague voice—one he could not tell was real or imagined—suddenly sounded in the depths of his consciousness: "From this day forth... you must walk on your own."<br>"Yes, my Lord."<br>"The world beyond is dangerous. Guard yourselves well."<br>"Yes, my Lord."<br>"Do not forget to glance back, every now and then..."<br>"Yes, my Lord."<br>"..."<br>"Yes, my Lord." |
| 通知摘要（USER_DEFINED_9） | 临别叮嘱 | Parting Words |
| 通知正文 | “从今往后……你们就要自己走了。”<br>“是，吾主。”<br>“外面的世界很危险，保护好自己。”<br>“是，吾主。”<br>“不要忘了偶尔回头看看……”<br>“是，吾主。”<br>“……”<br>“是，吾主。”<br><br>暂停的收益恢复，成年礼的回报永久生效。 | "From this day forth... you must walk on your own."<br>"Yes, my Lord."<br>"The world beyond is dangerous. Guard yourselves well."<br>"Yes, my Lord."<br>"Do not forget to glance back, every now and then..."<br>"Yes, my Lord."<br>"..."<br>"Yes, my Lord."<br><br>Suspended income resumes and the ceremony's rewards take effect permanently. |
| 原句 | M18 M14 M16 M17 M15：「默默地注视着那团漂浮在宇宙中的残骸，看着它深处的光芒逐渐熄灭」（叙述，卷5，第1033章，67行）；「从今往后……你们就要自己走了。」（68行）；「外面的世界很危险，保护好自己。」（70行）；「不要忘了偶尔回头看看……」（72行）；赫拉戈尔「是，吾主。」（69、71、73、75行） |  |

嵌入官方句式的读法：「临别叮嘱」体现出了我们的价值观和先进性，人民十分自豪。 / Our people take pride in Parting Words, which reflects our values and priorities.

## 6. 成年礼通知文案

槽位：Gameplay Lua 用官方 `NotificationTypes.USER_DEFINED_1..9`，不登记自定义类型。已占用：提丰 1–5、白银 6–7（各自 `docs/ids.md`），塔尔隆德取 **8（启动）与 9（完成）**；最终以塔尔隆德 `docs/ids.md` 登记为准。摘要是通知标题（`…_MESSAGE` 标签，≤ 10 字），正文是标题下的说明（`…_SUMMARY` 标签）；标题不换行也不撑大提示框，长文只能放正文。启动正文 ≤ 60 字，完成正文是原著对白全段、逐行排版；不写地下武器阵列。启动通知取开始时刻 A 的版本（始-A），完成通知固定；始-B、始-C 是备查版。

| 版本 | 槽位 | 摘要（中） | 正文（中） | 摘要（英） | 正文（英） |
|---|---|---|---|---|---|
| 始-A（选定） | USER_DEFINED_8（启动） | 授权指令 | 议长下达授权指令，欧米伽获得自由。灯火熄灭，海外分部收益、龙卵孵化与溢出加成暂停。 | Authorization Command | The Speaker issues the authorization command and Omega is freed. The lights go out; overseas branch income, Dragon Egg incubation and the overflow bonus are suspended. |
| 始-B（备查） | USER_DEFINED_8（启动） | 准备好了 | 龙神问：「你们准备好了么？」赫拉戈尔答：「是的，吾主。」成年礼开始，海外分部收益、龙卵孵化与溢出加成暂停。 | Ready | The Dragon God asks: "Are you ready?" Heragor answers: "Yes, my Lord." The ceremony begins; overseas branch income, Dragon Egg incubation and the overflow bonus are suspended. |
| 始-C（备查） | USER_DEFINED_8（启动） | 熄灯 | 灯火熄灭，大护盾消散。成年礼开始：海外秘银分部收益、龙卵孵化与溢出宜居加成暂停。 | Polar Night Blackout | The lights go out and the Great Shield fades. The Coming-of-Age Ceremony begins: overseas Mithril Vault Branch income, Dragon Egg incubation and the overflow-amenity bonus are suspended. |
| 终 | USER_DEFINED_9（完成） | 临别叮嘱 | “从今往后……你们就要自己走了。”<br>“是，吾主。”<br>“外面的世界很危险，保护好自己。”<br>“是，吾主。”<br>“不要忘了偶尔回头看看……”<br>“是，吾主。”<br>“……”<br>“是，吾主。”<br><br>暂停的收益恢复，成年礼的回报永久生效。 | Parting Words | "From this day forth... you must walk on your own."<br>"Yes, my Lord."<br>"The world beyond is dangerous. Guard yourselves well."<br>"Yes, my Lord."<br>"Do not forget to glance back, every now and then..."<br>"Yes, my Lord."<br>"..."<br>"Yes, my Lord."<br><br>Suspended income resumes and the ceremony's rewards take effect permanently. |

「终」行与时刻「临别叮嘱」的文本用原著原文，应答者是赫拉戈尔，三位领袖举办成年礼时都是这一段。

「暂停的收益」对应 issue #74 的熄灯冻结：海外秘银分部收益、龙卵孵化、溢出宜居加成；具体冻结项以 [balance-analysis](balance-analysis.md) 为准。「成礼回报」对应终局爆发。

## 7. 来源与复查

- 机器可查的短引与逐条核对结果：[dialogue-source-check.json](dialogue-source-check.json)，Q01–Q87 共 87 条、§2.5 原句库 126 条全部通过；外交台词 93 条与联动问候 6 条里的每个粗体原句都回查到所列原句编号；另记了正文里依赖的原著词语的核对。重建命令：`python3 mods/talronde-empire/tools/build_names_document.py`。
- 原始候选与说话人核对：[成年礼与领袖广搜](research/lore-quotes-breadth.md)。
- 对白批准或改字时，同步更新来源标签和英文，不能让补充句在后续搬运时变成「逐字原句」；用户没采用的那条照原稿留着，并记进 test-log 的决定表。

## 8. 已定与待确认

英文差异、人名池、阿贡多尔英文等命名类项目见 [names](names.md) §7。

| 编号 | 事项 | 结果 | 出处 |
|---|---|---|---|
| 1 | 恩雅取消成年礼的理由（F30） | 与原著不冲突，F30 关闭：成年礼就是要杀神，恩雅既是神也是统治者，取消成年礼成立；§5.3 的结束时刻只在成年礼发生时才有 | Dylan 12-14（#68、#77） |
| 2 | 领土内回血意象的出处（F33） | 可以改动：恩雅的台词与文本不引用该句，出处标安达尔 | Dylan 12-14（#77） |
| 3 | 成年礼开始时刻 | 选定 A「授权指令」（§5.2），启动通知取始-A | Dylan 12-14（#68） |
| 4 | 联动缺口 | 留空，不写台词；§4.2 给章节索引 | Dylan 12-14（#68、#77） |
| 5 | 结束时刻的声音归属 | 卷5，第1033章，68行的声音归恩雅 | Dylan 12-14（#77） |
| 6 | 借用场景的原句 | 随台词整体通过（构成列的出处即原场景，句子不改，情境是迁移） | Dylan 12-14（#68） |
| 7 | 卷6 的原句没有官方英文 | H19、H29 取自卷6 第1514 章，英文是自译；人名无误即默认通过 | Dylan 12-14（#68） |
| 8 | 台词逐条确认 | 93 条外交台词与 6 条联动问候全部通过，可以写进 SQL | Dylan 12-14（#68） |
| 9 | 议程名称与联动态度取值（D11） | 草案见 §3.4、§4.3，待点头（Dylan：你来拟稿） | Dylan 12-14（#75） |
