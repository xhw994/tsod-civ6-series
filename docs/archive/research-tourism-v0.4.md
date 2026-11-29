# 白银帝国 mod：森林、保护地球与旅游基准（v0.4）

只读核对本机《文明 VI》官方 XML/SQL 与英文 LOC：`D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI`。行号为 2026-10-27 本机文件的 1-based 行号。以下数值是原版机制证据；末尾的白银设计目标是策划判断，不代表游戏可行性已验证。

最终数值以 [master plan v0.4](master-plan-v0.4.md) 和 [模型](balance-model.md) 为准：主计划采用六项地块收益预算与独立自然旅游预算；下文“仅文化＋科学增量”是研究中的备选比较口径，没有替代当前方案。监视塔按用户要求在保护地球同时给文化与旅游。

## 结论摘要

- 作为文美（Bull Moose Teddy）森林/景观基准：每个**惊艳（Breathtaking，Appeal≥4）**且邻接条件合格的地块，得到 **+2 文化和/或 +2 科学**；若同一惊艳地块同时满足两类邻接条件，则两种加成可叠加为 +2 文化、+2 科学。具体是：邻接森林或任意奇观得 +2 文化；邻接自然奇观或山脉得 +2 科学。该城市只要有至少一个国家公园，全城地块 +1 Appeal；多座公园不重复叠加。英文描述及数据分别见 `DLC\TeddyRoosevelt\Text\en_US\TeddyRoosevelt_ConfigText.xml:13-15`、`DLC\TeddyRoosevelt\Data\TeddyRoosevelt_Leaders.xml:63-80,94-111,143-165`。
- “保护地球”不等于“飞行”：保护（Conservation）开放自然学家/国家公园，并让城墙在 Conservation 开始产旅游；海滨度假村由无线电（Radio）科技开放；滑雪场由职业体育（Professional Sports）市政开放。飞行（Flight）科技则让指定的文化型改良设施从文化产出旅游。原版国家公园、海滨度假村和滑雪场能直接产旅游；保护区本身没有旅游产出行。
- 原版旅游改良设施提供合适的对照：海滨度假村旅游=地块 Appeal；滑雪场旅游随地块 Appeal（基础常为4）；国家公园旅游=园内四格 Appeal 总和。长城、莫艾、城堡、Chemamull 等的文化型旅游主要等 Flight 后开放；瑞典露天博物馆按境内城市覆盖的地貌类别直接给旅游，不依赖 Flight 条件行。
- 若白银“后期森林总收益”目标是文美比较值的 1.5–2 倍，先把比较口径定为**相同数量、相同 Appeal/邻接门槛地块上的文化+科学增量**。文美同格可同时拿两项；城市有至少一个国家公园便触发城市内 +1 Appeal，多园不叠加。文美若同格两项都触发，合计每格 +4；1.5–2 倍意味着目标总加成为每格 +6 至 +8（即比文美多 +2 至 +4），这只是按口径换算出的设计目标。不要把公园的整体旅游、海滨度假村旅游或 Flight 转换旅游与文美的地块文化/科学直接混为同一条基准。

## 关键机制及原版参照

| 项目 | 原版数值、条件、时点 | 工作人口/范围 | 原文件证据 |
|---|---|---|---|
| Bull Moose Teddy | 惊艳地块（Appeal≥4）邻接森林或奇观：+2 文化；邻接自然奇观或山脉：+2 科学；同一格可同时符合两种条件并叠加。城市至少有一个国家公园时，全城地块 +1 Appeal，多园不重复。 | 文化/科学加成计在符合条件的地块；Appeal加成以城市为范围。 | `DLC\TeddyRoosevelt\Text\en_US\TeddyRoosevelt_ConfigText.xml:13-15`; `DLC\TeddyRoosevelt\Data\TeddyRoosevelt_Leaders.xml:63-80,94-111,143-165`; `Base\Assets\Gameplay\Data\Leaders.xml:1673-1677,5350-5354,5664-5668,3951-3955` |
| 保护区 Preserve | 解锁市政 Mysticism；自带 +1 Housing、+1 Appeal。自身没有 `Improvement_Tourism` 行，因此不直接给旅游。Grove（同为 Mysticism）给相邻未改良迷人地块 +1 食物/+1 信仰，惊艳地块 +2 食物/+2 信仰/+2 文化。Sanctuary（Conservation）给相邻未改良迷人地块 +1 科学/+1 金币，惊艳地块 +2 科学/+2 金币/+2 生产。 | 建造保护区需要人口与落位；邻接产出明确要求目标地块未改良。收益加到相邻地块，作为地块收益只有在城市派人口工作该地块时才收取；这是一般地块收益规则。 | `DLC\KublaiKhan_Vietnam\Data\KublaiKhan_Vietnam_Districts.xml:25,33-34,42-60`; `DLC\KublaiKhan_Vietnam\Text\en_US\KublaiKhan_Vietnam_ConfigText.xml:92-105`; 地块收益需人口工作见 `Base\Assets\Text\en_US\Civilopedia_Concepts_Text.xml:54-55,180` |
| 国家公园 | 由自然学家设立；Conservation 解锁自然学家购买和国家公园。旅游/回合=公园四格 Appeal 总和。公园本身没有人口工作的要求，城市获 +2 Amenities，文明内最近四城各 +1。 | 文明百科描述是四格 Appeal 求和。自然学家每单位一次建园；不占用地块工作人口。 | `Base\Assets\Text\en_US\Civics_Text.xml:67`; `Base\Assets\Text\en_US\Civilopedia_Concepts_Text.xml:1104-1116`; 自然学家说明 `Base\Assets\Text\en_US\Units_Text.xml:164` |
| 海滨度假村 Seaside Resort | Radio 科技解锁；旅游=地块 Appeal；需惊艳 Appeal≥4，海岸沙漠/平原/草原。 | Builder 建造。不是人口建筑；地块通常仍可被工作以领取其其他地块收益，但旅游等于Appeal，不依赖人口工作。 | `Base\Assets\Gameplay\Data\Improvements.xml:51,293`; `Base\Assets\Text\en_US\Improvements_Text.xml:9-10` |
| 滑雪场 Ski Resort | Professional Sports 市政解锁；山脉地块，+1 Amenity；旅游表为 Appeal 源、倍率100%，所以旅游等于该山脉地块当前 Appeal。英文 LOC 的 +4 是常见基础山地的描述值，不是上限或固定产量；更高 Appeal 会提高旅游。 | `Workable=false`；明确不能被工作、移除或掠夺，所以不占人口工作位。 | `DLC\Expansion2\Data\Expansion2_Improvements.xml:36,88,182-186,293`; `DLC\Expansion2\Text\en_US\Expansion2_Improvements_Text.xml:62-63` |
| 长城 Great Wall | Builder、Masonry 解锁，必须沿边境连线。每邻接一段长城，Masonry 后 +2 金币、Castles 后 +2 文化；Flight 后文化来源转旅游（100%）。 | 可工作地块改良；线段可在整国边界扩展。工作状态对改良旅游的影响未由 XML 说明。 | `Base\Assets\Gameplay\Data\Improvements.xml:56,300,332-333,371-380`; GS覆盖邻接 +2：`DLC\Expansion2\Data\Expansion2_Improvements.xml:309-310`; 英文说明 `DLC\Expansion2\Text\en_US\Expansion2_ConfigText.xml:540-541` |
| 莫艾 Moai | 拉帕努伊城邦改良设施；基础 +1 文化，地貌/邻接可增文化；邻接数量的文化档位在 Medieval Faires 政策后变化。Flight 后文化转旅游（100%）。 | Builder 建造；符合地貌，不能紧邻森林/雨林；正常可工作。 | `DLC\Expansion2\Data\Expansion2_Improvements.xml:33,173-176,227-245,292,300-301`; `DLC\Expansion2\Text\en_US\Expansion2_Improvements_Text.xml:41-42` |
| 法国城堡 Château | Humanism 解锁；基础 +2 文化/+1 金币；邻奇观增加文化，Flight 后邻奇观文化加成变大；Flight 后文化转旅游（100%）。 | Builder 建造；须邻接奖励或奢侈资源，不能相邻建造；正常可工作。 | `Base\Assets\Gameplay\Data\Improvements.xml:54,298,328-329,371`; `DLC\Expansion2\Text\en_US\Expansion2_ConfigText.xml:561-562` |
| Mapuche Chemamull | Craftsmanship 解锁；仅能建在 Appeal≥4 地块，文化=Appeal的75%，另 +1 生产；Flight 后文化转旅游（100%）。 | Builder 建造；正常可工作。 | `DLC\Expansion1\Data\Expansion1_Improvements_Major.xml:11,70,92`; 英文说明 `DLC\Expansion1\Text\en_US\Expansion1_ConfigText.xml:194-195` |
| 瑞典露天博物馆 Open-Air Museum | Nationalism 解锁，每城限一座。其城市每覆盖一种至少有一座瑞典城市建立的地貌类型（雪地/冻土/沙漠/平原/草原），给 +2 文化、+2 旅游、+2 Loyalty；五类全覆盖为每座 +10 文化/+10 旅游。 | Builder 建造；一城一座；不能交换地块。 | `DLC\Expansion2\Data\Expansion2_Improvements_Major.xml:13,77,99`; 英文说明 `DLC\Expansion2\Text\en_US\Expansion2_ConfigText.xml:505` |
| 美国 Film Studio | 城市旅游压力 +100%，Modifier 参数为 MinimumEra=ERA_MODERN；静态 XML 未揭示该原生效果内部判定的是旅游目标文明还是建筑所属文明。本模型将双方均达到现代时代视为 Film Studio 已生效，具体仍需实机核对。 | 加成挂在建有 Film Studio 的城市；时代条件的比较对象见上文，静态 XML 未揭示。 | `DLC\Expansion2\Text\en_US\Expansion2_ConfigText.xml:114-115`; 参数 `Base\Assets\Gameplay\Data\Buildings.xml:699-700,1217-1224,1663-1665` |

## “保护地球”与 Flight 的策划切分

1. **保护地球阶段**：可用 Conservation、自然学家、国家公园、Sanctuary；可用海滨度假村的前提其实是 Radio，通常是相邻但独立的科技门槛。国家公园以四格 Appeal 直接形成旅游，海滨度假村按高 Appeal 直接旅游。保护区自身没有旅游；其价值是抬 Appeal、加住宅与邻接多产出，使自然地块成为国家公园/高吸引力设施的基础。
2. **Flight 阶段**：常见文化改良设施开始额外生成旅游。例子包括 Château、Great Wall、Chemamull、Moai；具体文化底数与邻接决定后期旅游量。该转换不是“所有文化都自动变成旅游”，要看 `Improvement_Tourism` 是否有对应行与解锁科技。
3. **例外/独立来源**：Ski Resort 直接按山脉 Appeal 源产旅游、LOC按典型地块列 +4；Seaside Resort 直接按 Appeal；Open-Air Museum 直接给旅游且数据行没有 Flight 门槛。Film Studio 则有 +100% 城市旅游压力乘数，并设 MinimumEra=ERA_MODERN；双方现代时按本模型视为生效，静态 XML 未说明内部判定对象。
4. **人口口径**：国家公园、滑雪场不要求人口工作；滑雪场 XML 明确不可工作。保护区邻接产出锁定“未改良地块”。普通地块文化/科学/食物/金币收益需要人口工作该地块（官方概念说明）；国家公园、海滨度假村、滑雪场的旅游走专门旅游机制。对于文化型改良设施的旅游是否也受工作状态影响，静态 XML 未明确，仍建议游戏内对照。

## 对白银帝国设计目标的读法

- 若原设定希望“保护自然后塔防/监视塔转文化和旅游”，按本项目已定设定，监视塔在 Conservation 同时开放文化与旅游；这是白银自己的阶段设计，不照搬原版 Flight 才把文化设施转旅游的门槛。原版中 Flight 是长城、城堡、Chemamull、Moai 等文化型改良旅游转换的条件，可作为对照而非白银的强制门槛。
- 按用户给的文美标杆，目标应先比较每个惊艳且符合森林/奇观/山脉邻接条件的地块：文美每格 +2 文化或 +2 科学。若对同一组地块计文化+科学总收益，文美每格 +4；白银目标的 1.5–2 倍应是 +6 至 +8/格。塔的文化与旅游按白银设定在 Conservation 同时开放，作为独立设计机制列账；原版参照则包括海滨度假村按 Appeal、国家公园按四格 Appeal 总和、Flight设施按其文化底数。避免把 Tourism 的百分比压力当成直接产出的文化/科学倍数。
- 这份静态数据核对不能证明 1.5–2 倍在不同地图、地块人口配置或胜利节奏下是否平衡；需再做游戏内同规模局面比较。没有在此宣称数值可行或写入任何 mod。

## 数据缺口与版本注意

- Preserve（保护区）位于本机 `DLC\KublaiKhan_Vietnam\Data\KublaiKhan_Vietnam_Districts.xml`；这属于游戏安装内容的数据载体，不代表其仅在特定领袖下可用。本文只根据本机现有官方文件读取。
- 自然公园有效布局的约束由自然学家/游戏逻辑决定；本节只引用 Civopedia 的四格总 Appeal 旅游公式，没有尝试反推引擎代码。
- 旅游数据表的 `TourismSource`、`ScalingFactor=100` 表明旅游源类型和倍率，但未直接说明是否受人口工作状态影响；需用游戏界面做实测。





