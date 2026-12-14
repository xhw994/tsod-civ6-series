# 塔尔隆德：英文专名核定

依据官方英译本（Atlas Studios 译，`Sword_of_Dawnbreaker_Ch1-1319.txt`）逐词核对，对应 issue #68。表格式与白银 `docs/ids.md` §6 一致，可整表并入塔尔隆德 `ids.md` §6：第 1 列只写中文，第 2 列是单一英文写法，备选、次数、出处放在后面几列（`tools/term_check.py` 按位置配对前两列）。

## 口径

- 英文次数是该词在英译本全文的出现次数，不区分大小写；区分大小写的统计在格内另注。中文次数来自 `tools/novel_grep.py`，按字面检索。
- 译本覆盖中文第 1–1318 章，卷 6 只译了开头五章。表里「卷6 N 处」的中文命中没有官方英文可对。
- 对章用「中文章号 c = 英文块号 − 1（c ≥ 227）」，再看同一章里相同段落序号的英文。
- 首见章节写中文原著的首个命中，格式「卷N，第M章《标题》，L行」。
- 译者在同一个词上前后不一致时取次数最多的写法，其余列入「备选及次数」。
- 结论列：官方 = 译本里就是这个词；自拟 = 原文没有这个词，按官方零件组出来；待用户 = 官方写法有分歧或自拟有两种合理写法，需要用户拍板，格内给出建议。

## 1. 核定表

| 中文 | 官方英文 | 命中次数 | 备选及次数 | 首见章节 | 结论 |
|---|---|---|---|---|---|
| 塔尔隆德 | Talronde | 1168（中文 1380，卷6 188 处无译文） | Tarlande 12（只在块 947 一章，笔误） | 卷3，第0625章《作战方案，进军红枫》，3482行；本土首次出场 卷3，第0688章《塔尔隆德》 | 官方 |
| 阿贡多尔 | Argondor | 译本 Agondale 79、Argondale 35、Argondor 1（中文 117，卷6 2 处）。Argondor 只在块 690（首见章，「Argondor, the City of Dragons」，指同一座城） | Agondale 79；Argondale 35（块 1041–1270 与 Agondale 交错出现） | 卷3，第0689章《安达尔议长》，7630行 | Dylan 12-13 指定 Argondor；译本多数写法是 Agondale |
| 安达尔议长 | Speaker Andar | 107（Andar 单写 311，区分大小写；中文 安达尔 313） | Chairman Andar 1；Chairman Amdal 0 | 卷3，第0688章《塔尔隆德》，7597行 | 官方 |
| 评议团最高议长 | Supreme Speaker | 5（块 689、690、950） | Honorable Speaker 6（敬称，同在块 690）；Chairman 5（块 689、969，含 Council Chairman 1、Chairman Andar 1） | 卷3，第0688章《塔尔隆德》，7608行 | 官方 |
| 议长 | Speaker | 单写约 25（另 Speaker Andar 107、Supreme Speaker 5、Honorable Speaker 6） | Chairman 5 | 卷3，第0688章《塔尔隆德》，7597行 | 官方 |
| 评议团 | Talronde Council | 7（临时评议团 Talronde Provisional Council 另 2） | Five Kings Council 30（原文 五王评议团 只有 2 处，指奥古雷部族国，译者在塔尔隆德语境也写了约 14 次）；评议团总部 Council Headquarters 13；另有单写 Council | 塔尔隆德评议团首见 卷3，第0688章《塔尔隆德》，7580行；五王评议团 卷1，第0210章《魔潮中的出路》，10863行 | Dylan 12-13 指定；官方写法，避开与奥古雷五王评议团相混 |
| 赫拉戈尔 | Heragor | 470（中文 600，卷6 80 处无译文） | Helagor 36（块 924–973）；Helagol 10；Heragol 5（只在块 1026，即第1025章《成年礼》） | 卷3，第0688章《塔尔隆德》，7615行 | 官方 |
| 高阶龙祭司 | High-ranked Dragon Priest | 22 | Dragon Priest 62（简称）；Leader Heragor 13（称呼领袖时） | 卷3，第0688章《塔尔隆德》，7615行 | 官方 |
| 龙神恩雅 | Dragon God Enya | 31（Enya 单写 660；中文 恩雅 819，龙神恩雅 39，卷6 8 处） | Dragon Goddess 4；Dragon God 单写 358（指代用） | 卷4，第0829章《龙翼》，2322行 | 官方 |
| 梅丽塔·珀尼亚 | Melita Ponia | 429（Melita 单写 1796；Ponia 单写 439；中文 梅丽塔 1593、珀尼亚 109） | Merita 76（笔误，块 29、677、733、735、743、746、854、1112）；中文另有 梅莉塔 304、柏妮亚 3，英文都是 Melita、Ponia | 卷1，第0028章《新的访客》，1525行 | 官方 |
| 圣龙公国 | Sacred Dragon Kingdom | 240（中文 270，卷6 27 处）；简写 Dragon Kingdom 约 63 | 公国未译 Duchy 或 Principality（0）；Holy Dragon 开头的写法 0 | 卷1，第0037章《龙的消息》，1988行 | 官方 |
| 秘银宝库 | Mithril Vault | 252（区分大小写；中文 255，卷6 2 处） | Mithril vault 1（小写） | 卷1，第0020章《投资价值》，1081行 | 官方 |
| 极限竞技场 | Extreme Arena | 10（中文 9，卷6 1 处） | 无；Agondale Extreme Arena 1（块 1221） | 卷4，第0958章《单独邀请》，10325行 | 官方 |
| 成年礼 | Coming-of-Age Ceremony | 11（coming-of-age 共 11，其中 ceremony 9、rites 1、day 1；中文 76，卷6 58 处无译文） | adulthood ceremony 2（块 1051、1140）。译本正文是小写，游戏内标题用首字母大写 | 卷4，第1024章《史无前例》，14645行；章名为《成年礼》的是第1025章 | 官方 |
| 神圣祭典 | Sacred Festival | 译本小写 sacred festival 1（块 690）、divine festival 2（块 689，相邻两段各一处）；中文 3，卷6 1 处 | Divine Festival 2 | 卷3，第0688章《塔尔隆德》，7594行 | Dylan 12-13 指定；信条与项目共用这一个名字 |
| 龙卵 | Dragon Egg | 256（dragon egg 与 dragon eggs 合计，其中 synthetic dragon egg 1） | 中文原著通称龙蛋 283（卷6 3 处），龙卵只有 1 处（合成龙卵）；英文都是 dragon egg | 龙卵 卷3，第0688章《塔尔隆德》，7579行；龙蛋 卷1，第0073章《所以这个会是套路么？》，3886行 | 官方 |
| 纯血巨龙 | Pureblood Dragon | 6（Pureblood Dragons 的各种大小写，块 1068、1145、1149、1219、1223；中文 15，卷6 4 处） | Pureblood Great Dragon 6（块 1068、1152、1223、1225）；pure-blood red dragon 2；true dragon 10（泛指或口语，含 true dragon style 一处习语，只在第1067章有一句与纯血巨龙相邻）；Great Dragon 全书 7 处，其中 6 处就在 Pureblood Great Dragon 里，巨龙通常译成 dragon | 卷5，第1067章《塔尔隆德的使者》，2025行 | 官方；与龙裔 Dragonborn 对举时用 pureblood |
| 增效剂 | Enhancer | 99（中文 99，卷6 4 处） | 无；植入体一侧的增效器写 enhancer device | 卷2，第0515章《丹尼尔的往事》，11541行；龙族语境首见 卷3，第0734章《冬日的龙影》，10621行 | 官方 |
| 错乱之龙 | Dragon of Chaos | 29（中文 33，卷6 4 处无译文） | 无 | 卷4，第0951章《闲谈》，9849行 | 官方 |
| 生命静滞车间 | Life Suspension Workshop | life suspension workshop 1（译本小写，游戏内标题式大写）；相关零件 Hall of Stasis 10（静滞大厅）、stasis 20 | 无 | 卷4，第0956章《工厂》，10225行 | 官方；原著术语，Dylan 12-14 定名 |
| 静滞车间 | Suspension Workshop | 取生命静滞车间的后两词；译本 suspension workshop 仅作 life suspension workshop 的一部分出现 | Stasis Workshop（自拟，译本 0 处，不取） | 同上 | 简称；Dylan 12-14 定为国家级龙卵库存设施的名字，文明能力名仍是「生命静滞」 |
| 秘银分部 | Mithril Vault Branch | 原文无此词；官方词组 Mithril Vault branch 2（块 29、134，原文中文是秘银宝库代理点）、branches 1（块 29） | Mithril Branch（界面缩写，不入表） | 卷1，第0029章《秘银宝库》，1571行（秘银宝库代理点） | 自拟，依官方 branch 的用法 |
| 秘银龙使 | Mithril Dragon Envoy | 原文无此词；相关：dragon envoy 3（块 842、1069、1093，其中 1069 即巨龙使者）、Dragonkin envoy 5、Dragonkin ambassador 5（块 1065、1092、1202；中文 巨龙大使 3 处全在卷6，无译文） | Mithril Dragonkin Envoy（Dragonkin 与 Envoy 连用在译本里略多，但 巨龙使者 直译是 dragon envoy） | 卷5，第1068章《礼物》，2060行（巨龙使者） | Dylan 12-13 指定；自拟 |
| 熄灯 | Polar Night Blackout | 原文无此词；polar night 13（极夜）；熄灯 在原文只是日常用语（译成 lights out 等）；原文该刻是极昼的黄昏（卷4，第1025章，14650行） | Polar Night Lights-Out（字面对应） | 极夜 卷1，第0172章《康德领的客人》，8923行；塔尔隆德语境首见 卷4，第0946章《塔尔隆德》，9591行 | Dylan 12-13：中文名「熄灯」，英文 Polar Night Blackout；自拟 |
| 失控神卫 | Uncontrolled Divine Guard | 原文无此词；相关：失控的神明之力 译成 uncontrolled divine power（块 1031） | Out-of-Control Divine Guard；Rogue Divine Guard；失控的神 在译本里 out-of-control god 4、uncontrolled god 2、rogue 或 runaway god 2 | 失控的神明之力 卷4，第1031章《撕裂之战》，15006行 | Dylan 12-13 指定；自拟；失控龙神恩雅 照此写成 Uncontrolled Dragon God Enya |
| 元素畸变体 | Elemental Aberration | 原文无此词；畸变体 译成 aberration 442；元素生物 译成 elemental creature、monster、being 等，合计 110 | Elemental Creature（元素生物，不取） | 畸变体 卷1，第0006章《这是啥玩意儿》，361行；元素生物 卷1，第0029章《秘银宝库》，1540行 | 自拟，aberration 是全书统一译法 |
| 永恒大屏障 | Eternal Great Shield | 原文无此词；唯一相近的句子 永恒的塔尔隆德大屏障 译成 great barrier of the Eternal Talronde（块 746） | Eternal Great Barrier（塔尔隆德穹顶在译本里通称 Great Shield 61；Great Barrier 90 次指的是宏伟之墙的屏障） | 卷3，第0745章《龙与龙》，11399行 | Dylan 12-13 指定；与穹顶通称 Great Shield 一致 |

## 2. Dylan 12-13 指定的写法

| 中文 | 指定写法 | 译本情况 |
|---|---|---|
| 阿贡多尔 | Argondor | 译本 Agondale 79、Argondale 35、Argondor 1；Argondor 只在首见章出现一次（卷3，第0689章，7630行，「Argondor, the City of Dragons」，指同一座城） |
| 安达尔议长 | Speaker Andar | Speaker Andar 107、Chairman Andar 1、Chairman Amdal 0 |
| 赫拉戈尔 | Heragor | Heragor 470；Heragol 只有 5 处且全在第1025章；另有 Helagor 36、Helagol 10 |
| 评议团 | Talronde Council | 译本 Talronde Council 7 |
| 永恒大屏障 | Eternal Great Shield | 自拟；穹顶在译本里通称 Great Shield |
| 神圣祭典 | Sacred Festival | 译本小写 sacred festival 1、divine festival 2 |
| 秘银龙使 | Mithril Dragon Envoy | 自拟 |
| 熄灯 | Polar Night Blackout | 自拟；中文名「熄灯」 |
| 失控神卫 | Uncontrolled Divine Guard | 自拟 |

与 issue 一致、不用改的：Talronde、Dragon God Enya、Melita Ponia、Mithril Vault、Extreme Arena、成年礼（Coming-of-Age Ceremony，译本小写，游戏内标题式大写）。

中文侧另有两处值得告知：

- 龙卵：原著通称龙蛋（283 处），龙卵只有 1 处（合成龙卵）。英文不受影响，都是 Dragon Egg。
- 梅丽塔：原著中文有 梅丽塔 1593 与 梅莉塔 304 两种写法，珀尼亚 109 与 柏妮亚 3（只在卷1 早期）。issue 用的 梅丽塔·珀尼亚 是多数写法。

## 3. 已定与待确认

已定：上表九项照 Dylan 12-13 的写法；信条与项目共用 Sacred Festival。

待确认：阿贡多尔的 Argondor 与译本多数写法 Agondale 不同，按 Dylan 指定；译本里 Argondor 只在首见章出现一次，Argondale 35、Agondale 79。

## 4. 相关辅助词

供名字池、台词和百科引用。同样按位置配对。

| 中文 | 官方英文 | 命中次数 | 备选及次数 | 首见章节 | 结论 |
|---|---|---|---|---|---|
| 龙族 | Dragonkin | 656（区分大小写） | 无 | 卷2，第0379章《和平？》，4076行 | 官方，与系列译名对照一致 |
| 龙裔 | Dragonborn | 324 | 无 | 卷3，第0625章《作战方案，进军红枫》，3481行 | 官方 |
| 元老院 | Senate | 18 | 无 | 卷3，第0688章《塔尔隆德》，7579行 | 官方 |
| 龙血议会 | Dragon Blood Council | 23 | 无 | 卷4，第0849章《父女》，3616行 | 官方 |
| 欧米伽 | Omega | 285 | 无 | 卷3，第0688章《塔尔隆德》，7578行 | 官方 |
| 大护盾 | Great Shield | 61（great shield 另 4） | Great Barrier 90（指宏伟之墙的屏障，不是塔尔隆德穹顶） | 卷3，第0688章《塔尔隆德》，7575行 | 官方 |
| 永恒摇篮 | Eternal Cradle | 13 | 无 | 卷4，第0952章《“神选”琥珀》，9983行 | 官方 |
| 永恒风暴 | Eternal Storm | 78 | 无 | 卷3，第0745章《龙与龙》，11450行 | 官方 |
| 诺蕾塔 | Nuoletta | 219 | Noreta 113；Noletta 38 | 卷3，第0688章《塔尔隆德》，7588行 | 官方，取多数 |
