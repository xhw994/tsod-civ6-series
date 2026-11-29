# 群星圣殿与静谧花园：原版数据核验（v0.4）

范围：只核对本机 Civilization VI Gathering Storm（GS）数据文件与 schema，给出可实现路线判断；没有改动游戏或 mod 文件。下文所称“约 100/90”是 Combat/RangedCombat 等原版字段值，不代表不同攻击目标上的最终战斗强度。

## 附近原版单位参照

先查 DebugGameplay 数据库，再对 Base、Expansion1、Expansion2 及安装目录下官方 DLC XML 作全文交叉核对。数据库位于 `C:\Users\xegna\AppData\Local\Firaxis Games\Sid Meier's Civilization VI\Cache\DebugGameplay.sqlite`，只读查询 `Units` 表；该表的 `Combat`、`RangedCombat`、`Bombard`、`Range`、`AntiAirCombat` 列给出当前合成后的值。单位原始行来自 `D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI\Base\Assets\Gameplay\Data\Units.xml`：

| 单位 | 数据字段 | 解释 |
| --- | --- | --- |
| `UNIT_MODERN_ARMOR` | `Combat=95`，无 RangedCombat/Bombard；前置 `TECH_COMPOSITES`（第844行） | 最接近 100 的陆战近战参考；原版实际为 95，不是 100。 |
| `UNIT_MODERN_AT` | `Combat=85`，无 RangedCombat/Bombard；前置 `TECH_COMPOSITES`（第843行） | 反骑兵近战单位，不是远程参考。 |
| `UNIT_ROCKET_ARTILLERY` | `Combat=70`、`Bombard=100`、`Range=3`；前置 `TECH_GUIDANCE_SYSTEMS`（第838行） | 100 是 Bombard 字段；别把它当成普通 RangedCombat=100。用于轰击城市/区域的攻城单位。 |
| `UNIT_MISSILE_CRUISER` | `Combat=75`、`RangedCombat=90`、`Range=3`、`AntiAirCombat=110`；前置 `TECH_LASERS`（第842行） | 是最贴近 90 远程值的例子；海军远程单位，另有独立防空值 110。 |

对照 GS 文件 `D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI\DLC\Expansion2\Data\Expansion2_Units.xml:41`：`UNIT_GIANT_DEATH_ROBOT` 的 Combat/RangedCombat/Range 为 **130/120/3**，前置 `TECH_ROBOTICS`。因此圣殿取约 100/90，可定位为强过同阶段常规陆军的独特单位，但不等于 GDR。GDR 的 Range 3 可作远程距离参照。

**覆写核查结论：** DebugGameplay.sqlite 实际查询值与 Base 行一致：现代装甲 `95/0/0/0/0`，导弹巡洋舰 `75/90/0/3/110`（字段顺序 Combat/RangedCombat/Bombard/Range/AntiAirCombat）。全安装目录 XML/SQL 搜索没有发现 Gathering Storm 或其他常规 DLC 对两单位这些战斗字段的 `UPDATE` / `REPLACE`；`Expansion2_Units.xml:228-245` 只把现代装甲、导弹巡洋舰（以及火箭炮）的战略资源改为石油。检索到的场景覆写也只改经济字段：`Base\Assets\Scenarios\ColdWarScenario\ColdWarScenario_Units.xml:50-52,80-82` 改现代装甲/导弹巡洋舰成本、资源、维护费；`Base\Assets\Scenarios\NapoleonScenario\NapoleonScenario_Units.xml:278-289` 改维护费、资源。它们是对应场景专用规则，未改战斗/射程/防空数值。故常规 GS 对局中现代装甲仍为 Combat 95，导弹巡洋舰仍为 RangedCombat 90、AntiAirCombat 110；没有发现 GS 把 95 调到 100 或改动 AA 110 的证据。

**三种强度不要混写：** Combat 是近战对抗字段；RangedCombat 是常规远程攻击；Bombard 是攻城轰击字段；AntiAirCombat 则独立用于对空。单位还有目标类型、晋升和防御类别等修正，这张对照表只比较原版基础行，没有推断最终伤害。现代装甲 95 不能直接视为“100 攻击”，火箭炮的 Bombard 100 也不能写成“100 远程攻击”。

## 建筑、奇观、项目字段

根据 `D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI\Base\Assets\Gameplay\Data\Schema\01_GameplaySchema.sql`：

- `Buildings` 表定义见第423–448行：含 `Cost`、`MaxPlayerInstances`、`MaxWorldInstances`、`PrereqDistrict`、`IsWonder` 和 `TraitType`。它们是可分别配置的字段。
- `Projects` 表定义见第2178–2200行：含 `Cost`、`PrereqTech`、`PrereqCivic`、`PrereqDistrict`、`RequiredBuilding`、`MaxPlayerInstances` 和 `UnlocksFromEffect`；没有 `MaxWorldInstances`，也没有 `TraitType` 列。
- Pyramids 原版行 `Base\Assets\Gameplay\Data\Buildings.xml:156`：`MaxWorldInstances=1`、`IsWonder=true`、`RequiresPlacement=true`，且无 `MaxPlayerInstances` 或 `PrereqDistrict`。这说明单个全局奇观通过世界上限和 placement 设定表达。
- Projects 示例 `Base\Assets\Gameplay\Data\Projects.xml:29-33`：太空竞赛项目使用 `MaxPlayerInstances=1`；这表示每位玩家至多一次的容量限制，不是全地图唯一。第36-37行中的 Send Aid、Train Athletes 也表明部分项目可以没有 `PrereqDistrict`；第60行把 Send Aid 标成 `UnlocksFromEffect=true`。
- Civilization 专属建筑可在 `Buildings` 行使用 `TraitType`（例：`Base\Assets\Gameplay\Data\Buildings.xml:112,117,128,138`），所以 trait 限定建筑/奇观有静态字段路径；奇观则还需 `IsWonder=true` 与相应实例上限。静态字段能证明可配置，不能单独证明 GS UI、AI 或本 mod 的完整行为。

## 静谧花园路线建议

**主案：一次性国家项目（已按本轮决定更新）。** 项目行设固定 `Cost=30`，`MaxPlayerInstances=1`，`UnlocksFromEffect=true`，不设 `PrereqDistrict`、科技、市政或自动空地落点。白银文明的群星圣殿终结事件触发该项目解锁；任一白银城市完成一次后，Gameplay 效果在该城市创建/展示专属“静谧花园”建筑，同时授予永久全国园林类改良 +2 文化、+2 信仰。固定成本与 `NO_PROGRESSION_MODEL` 对应；项目表中 `MaxPlayerInstances` 是玩家上限，适合全国一次。`Projects` 表没有文明 trait 列，因此文明限定和事件解锁要由 trait/Gameplay 解锁链处理，而不是只靠项目行。完成后建筑展示和永久全国改良加成分别是视觉/Gameplay 效果，应接入已有奖励实现并实测；本报告不把它们说成 XML 静态行自动完成的效果。

**备选：白银专属真奇观。** 静态建筑行可配置 `TraitType=<白银特质>`、`IsWonder=true`、`MaxWorldInstances=1`，并可加 `MaxPlayerInstances=1`；但世界唯一与“每位镜像白银玩家各自一份”互斥：全局 `MaxWorldInstances=1` 只容许全场一个。若设计要每位同文明玩家各有一份，应该用 `MaxPlayerInstances=1` 的建筑而非 world wonder。另需注意原版 `Buildings.xml:153` 对 wonder 提醒不要用 `PrereqDistrict`；地图奇观使用 `RequiresPlacement` 和相邻/地形限制。

**真奇观备选：** 若需要地图 wonder 模型，建筑可设 `TraitType=<白银特质>`、`IsWonder=true`、`MaxWorldInstances=1`，并可加 `MaxPlayerInstances=1`。但 world limit 是全场唯一，会与镜像白银玩家各自拥有一个相冲突；若每位白银玩家各自一份，使用 `MaxPlayerInstances=1` 的 trait 专属普通建筑模型更合适。Buildings 没有 `UnlocksFromEffect` 字段，终结后再解锁仍需动态逻辑。

**城市展示实现边界：** `Projects.VisualBuildingType` 可指定项目视觉建筑（schema 第2191行），但它是否能呈现“完成后永久显示”的专属园林，需要选用实际建筑数据并验证；不能把项目视觉建筑误当成项目完成后自动保留的城市建筑。用完成事件显式创建白银专属建筑，更直接表达“完成城市安置可显示”。

### 可复核的本机证据路径

- 单位：`D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI\Base\Assets\Gameplay\Data\Units.xml:838,842-844`；GS GDR：`D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI\DLC\Expansion2\Data\Expansion2_Units.xml:41`。
- 当前合成数据：`C:\Users\xegna\AppData\Local\Firaxis Games\Sid Meier's Civilization VI\Cache\DebugGameplay.sqlite` 的 `Units` 表查询结果：`UNIT_MODERN_ARMOR=(Combat 95, Ranged 0, Bombard 0, Range 0, AA 0)`；`UNIT_MISSILE_CRUISER=(75,90,0,3,110)`。
- Buildings / Projects schema：`D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI\Base\Assets\Gameplay\Data\Schema\01_GameplaySchema.sql:423-448,2178-2200`。
- Wonder 与项目数据示例：`D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI\Base\Assets\Gameplay\Data\Buildings.xml:153-157`；`D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI\Base\Assets\Gameplay\Data\Projects.xml:29-37,60`。
