# 白银森林收益与矿山 / 采石场 / 伐木场基准核对（v0.4）

## 结论先读

- 以用户提供的白银核心目标值为准：早期（惊艳魅力）`5F 4P 3C 2Faith`，中期 `5F 5P 3C 2Faith`，后期（按最新 v0.4 配置）`5F 12P 6C 4Faith 2Sci 2Gold`，总和31。先前 v0.3 对照值`5F 12P 3C 2Faith 2Sci 2Gold`总和26，少计了 Conservation 未改良森林的+3C、+2Faith；下文当前对照统一用31，外围林仍不计园林收益。
- vanilla/GS 中，常规平地森林本底只是地形+森林 `2F 1P`（草原）或 `1F 2P`（平原）；同平地草原伐木场是 `2F 3P`，未来科技后 `2F 5P`。因此拿**生产力单项**比，白银目标分别是普通伐木场的 `1.33x / 1.67x / 2.4x`；拿未加权产出总和比则为 `14:5=2.8x / 15:5=3x / 31:7≈4.43x`。这组最可比，但白银目标含核心区建筑加成，伐木场格本身不是等价投资条件。按现版31总和，普通伐木场未加权比为早期2.8x、中期3x、后期约4.43x。
- “约两倍”不能覆盖每个强势矿山/采石场样本：对一般丘陵矿山，白银早中期的P实际高于对照（4比3、5比4）；对加拿大劳里埃冻土丘陵矿，早中期持平（4比4、5比5），后期白银12P高于该样本7P。资源与鲁尔会继续抬高矿/采石场P，但不推翻现版森林综合总和领先。建议机制文案写成森林核心的**综合产出约为普通改良地块的2.5–4.5倍**，生产力另算，不要写“生产力两倍于所有矿山文明”。

## 数据口径与原版/GS核对

产出顺序为 `F=食物、P=生产力、C=文化、Faith=信仰、Sci=科学、Gold=金币`。表内基准不含具体资源自身的本底、不含政策卡、城市建筑、相邻工业区、地形资源加成或奇观，除非该行明确列出；实际资源矿/采石场往往会再加原生资源产出。丘陵按 Terrain yield 行叠加，不把“丘陵+1/2P”误算成改良产出。

| 地块/改良 | 早期 | 中期/时代科技后 | 后期 | 数据拆分与注意 |
|---|---:|---:|---:|---|
| 平草森林（未改良，普通文明） | 2F 1P | 同左 | 同左 | 草原2F；森林+1P。Forest 加成不会随科技自然增长。 |
| 平原森林（未改良，普通文明） | 1F 2P | 同左 | 同左 | 平原1F1P；森林+1P。 |
| 平草森林 + 伐木场 | 2F 3P | Construction 后可建；Steel 后 2F 4P | Cybernetics 后 2F 5P | GS 把 Lumber Mill 基础产出改为+2P；Construction 解锁伐木场，Steel再+1P，Cybernetics再+1P。Forest自带+1P仍保留。 |
| 平原山丘矿 | 1F 3P | Apprenticeship 后 1F 4P；Industrialization 后 1F 5P | Smart Materials 后 1F 6P | 平原山丘地形本身1F2P，Mine基础+1P；三项科技提升属于矿山改良。无资源假设。 |
| 加拿大劳里埃：冻土山丘矿 | 1F 4P | Apprenticeship后1F5P；Industrialization后1F6P | Smart Materials后1F7P | 冻土山丘地形1F1P + Mine 1P + 劳里埃在冻土/山丘矿山+2P。无资源假设。加拿大数值是劳里埃领袖能力，不是所有加拿大领袖共享。 |
| 加拿大劳里埃：平冻土森林伐木场 | 1F 5P | Steel 后1F6P | Cybernetics 后1F7P | 冻土1F + 森林1P + 伐木场2P + 劳里埃冻土伐木场+2P；Steel/Cybernetics各+1P。适用于森林未被移除、伐木场可建的情形。 |
| 毛利：平草未改良森林 | 2F 2P | Mercantilism 后2F3P | Conservation 后2F5P | 平草地形2F+森林1P；毛利未改良树林+1P，Mercantilism再+1P，Conservation再+2P。该文明把森林留为未改良地块，不是伐木场比较。 |
| 普通平地采石场（平原，无资源） | 1F 2P | Gunpowder 后1F3P | Rocketry、Predictive Systems 后1F5P、Banking 后另+2Gold | 平原1F1P+采石场基础1P；GS 给采石场 Gunpowder、Predictive Systems各+1P，原版 Rocketry再+1P、Banking+2Gold。 |
| 石圈 + 上一行采石场 | 1F 2P 2Faith | Gunpowder 后1F3P 2Faith | 后期1F5P 2Gold 2Faith | Stone Circles Pantheon给有 Quarry 的地块+2Faith；不属于 Quarry 自带产出。晚期含资源/鲁尔实例如下表。 |

| 有煤资源的平原丘陵 Mine + Ruhr | — | — | 1F 9P | 地形2P + 煤资源2P + Mine 1P + Apprenticeship/Industrialization/Smart Materials各+1P + Ruhr每Mine+1P；未加权总和10。煤的+2P来自资源产出表，不是Mine产能。 |
| 平草 Stone Quarry + Stone Circles + Ruhr | — | — | 2F 6P 2Gold 2Faith | 草原2F + Stone资源Masonry后+1P + Quarry 1P + Gunpowder/Rocketry/Predictive Systems各+1P + Ruhr每Quarry+1P + Banking+2Gold + Stone Circles+2Faith；未加权总和12。 |

说明：时代划分会因版本/模式/科技路径而变；表格用明确科技门槛，不用“早、中、晚”替代科技事实。平地采石场数值不含 Stone/Marble/Gypsum 等资源原生收益。丘陵采石场/矿的地形底产不同，比较时应改算对应丘陵行。

## civ 与设施机制校正

- **Mali 是“矿山更有金币而非更多生产力”比较样本**：GS Mali 对 Mine 地块 `-1P,+4Gold`。无资源平原山丘矿初始为`1F2P4Gold`，Apprenticeship 后`1F3P4Gold`，Industrialization 后`1F4P4Gold`，Smart Materials 后`1F5P4Gold`。勿把 Mali 说成生产加成矿山文明。
- **毛利是最干净的未改良森林竞品**：其 modifier 的 requirement set 明确区分普通未改良森林、Mercantilism阶段森林和Conservation阶段森林；数值分别+1/+1/+2P。不能把这组加成都套给伐木场格。
- **高卢矿山**：高卢 trait 给 Mine +1C；其 Mine 与地区相邻关系可以提升地区相邻加成，是额外的城市/地区收益，不应全折算成单格产出。高卢矿山文化转旅游属于 Flight 后的旅游机制，不能当文化产出，也不计入这里的 yield 总和。
- **鲁尔山谷**：奇观在所在城市范围内给每个 Mine/Quarry 格+1P；城市另有+20%城市生产力效果（这是城市生产效率，不能当作每个地块的固定P，也不加入上表）。本机最终文本数据明确是20%，全DLC XML检索未见XP1/XP2覆盖；旧说+30%不符合本机最终资料。因此“鲁尔矿山”通常比平原山丘矿多1P，再视地形/资源/科技增加。
- **德国**：德国强在汉萨及地区相邻生产力、城市可建地区数量/人口规则，不是单格 Mine 固定收益加成；本表不把 Hansa adjacency 均摊到矿格。
- **韩国**：Seowon 邻接的 Mine 有科学收益，属于文明/地区邻接收益，不能加到 Mine 的生产力分子。可作为白银后期`2Sci`的邻接层类比，但不是普通矿山底数。
- **越南**：其森林加成主要通过森林相邻建筑的文化产出与地区落位规则实现，不是每片森林直接+文化；不作为单格 yield 竞品。
- **丘陵地形本底**：Grass Hills=2F1P、Plains Hills=1F2P、Tundra Hills=1F1P。故“山丘矿”对照不能用平地矿的生产力底数；资源与加拿大领袖加成还要另外列出。

## 可用于平衡讨论的比率

| 对照 | 白银目标 vs 对照 | P项对比 | 未加权总和对比 | 解释 |
|---|---|---:|---:|---|
| 普通平草伐木场（2F3P → 2F5P） | 早期/中期/后期 | 4/3=1.33x；5/3=1.67x；12/5=2.4x | 14/5=2.8x；15/5=3x；31/7≈4.43x | 最可比但白银目标含核心建设层；产出篮子并不相同。 |
| 普通平原山丘 Mine（1F3P → 1F6P） | 早/中/晚 | 4/3=1.33x；5/4=1.25x；12/6=2x | 14/4=3.5x；15/5=3x；31/7≈4.43x | 单比P时，白银早/中/晚均高于无资源普通矿；早中期分别高1P，后期高6P。强资源/鲁尔样本见下两行。 |
| 煤资源平原丘陵 Mine + Ruhr | 后期 | 12/9≈1.33x | 31/10=3.1x | 含煤资源+Ruhr的强矿山P可接近白银；煤额外产出属于资源本底。 |
| 草原Stone Quarry + Stone Circles + Ruhr | 后期 | 12/6=2x | 31/12≈2.58x | 石圈+Ruhr Quarry 的P为白银一半；信仰/金币已列入产出和。 |
| 加拿大劳里埃冻土山丘 Mine（1F4P → 1F7P） | 早/中/晚 | 4/4=1x；5/5=1x；12/7≈1.71x | 14/5=2.8x；15/6=2.5x；31/8≈3.88x | 早中期P持平，后期P为1.71倍；综合产出比为2.8/2.5/3.88倍。 |
| 毛利平草未改良森林（2F2P → 2F5P） | 早/中/晚 | 4/2=2x；5/3≈1.67x；12/5=2.4x | 14/4=3.5x；15/5=3x；31/7≈4.43x | 对比保留森林的自然地块，非改良矿/伐木场。 |

此处“未加权总和”只是算术加总，不代表游戏价值等价：Faith、Sci、Gold、Culture用途与产能不同；适合作为量级直观，不建议拿来做单一平衡系数。尤其白银现版后期`12P`与`6C+4Faith+2Sci+2Gold`应拆开评价；若与旧v0.3的26总和并列，须明确旧值少计了Conservation的+3C/+2Faith。

## 本机 XML 来源（行号为1-based；安装版本为本机 Civ VI + Gathering Storm）

- 地形本底：`D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI\Base\Assets\Gameplay\Data\Terrains.xml`：55–67（Grass/Plains/Tundra与丘陵食物/生产力）。
- 森林本底：`...\Base\Assets\Gameplay\Data\Features.xml`：154–160（森林+1P及其他特征基础产出；此处目标仅用森林+1P）。
- 普通改良基础产出：`...\Base\Assets\Gameplay\Data\Improvements.xml`：308–325（Mine +1P、Quarry +1P、Lumber Mill +1P原版）；352–360（Steel、Apprenticeship、Industrialization、Banking、Rocketry）。`...\Base\Assets\Gameplay\Data\Resources.xml`：389（Stone +1P）、424（Coal +2P）；Coal格可出现在平原/草原丘陵见291–292。
- GS 改良更新：`...\DLC\Expansion2\Data\Expansion2_Improvements.xml`：271–275（伐木场基础值改为+2P）；278–288（Smart Materials、Cybernetics、Gunpowder、Predictive Systems等）。同文件77–86修正 Lumber Mill 的 Construction 解锁并列明其可造林地条件。
- 毛利及 Mali：`...\DLC\Expansion2\Data\Expansion2_Civilizations_Major.xml`：229–234（Mali能力关联）；452–460（Mine地块条件）；917–932（Mali -1P/+4Gold参数）；492–517（毛利林地条件）；988–1043（毛利树林+1/+1/+2P参数）；248–290（毛利能力关联）。
- Stone Circles：`...\Base\Assets\Gameplay\Data\Beliefs.xml`：266–275（Quarry requirement），1001–1013（+2Faith）。
- Ruhr：`...\Base\Assets\Gameplay\Data\Buildings.xml`：173（奇观建造条件）；851–854、1445–1453（地块Mine/Quarry +1P）；596–598、1005–1012（城市生产modifier Amount=20）；2009–2011、2107–2113（地块条件）。`...\Base\Assets\Text\en_US\Buildings_Text.xml`：159–160写明最终效果为城市+20%生产力、城内每个Mine/Quarry +1P。对已安装Base+XP1+XP2 DLC数据检索未发现Expansion1/Expansion2改写Ruhr数值；最终有效值是+20%，不是+30%。
- 高卢 Mine：`...\DLC\Byzantium_Gaul\Data\Byzantium_Gaul_Civilizations.xml`：315–324、416–438（矿山文化/旅游参数及 Mine requirement）。
- 加拿大/劳里埃描述原文：`...\DLC\Expansion2\Text\en_US\Expansion2_ConfigText.xml`：145–148（能力描述）；`...\DLC\Expansion2\Data\Expansion2_Leaders_Major.xml`：327–342（劳里埃Mine/Lumber Mill按地形modifier）；435–512（modifier及地块条件）；895–900、1015–1020（冻土矿/伐木场+2P参数）。
- 关键解释限制：XML来源的 yield 是数据事实；上表分期是按科技门槛展开的算术推演。Civilization VI 游戏UI可能把城市/地区作用显示到单格，并且具体资源本身收益、邻接和政策卡会改变实战截图。用户给出的白银核心值在本报告中视为目标方案输入，不当成本机原版XML的白银模组验证结果。






