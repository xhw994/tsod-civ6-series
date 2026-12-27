# 塔尔隆德帝国：出图规格与提示词

哪些要画、画到哪一步、哪些改用官方图标，看 [`docs/art-todo.md`](../../../docs/art-todo.md)。本文件只写规格。

- 源图：`library/模组/塔尔隆德帝国/图标源图/<名称>.png`；抠图与裁好的背景在同级 `加工图/`。
- 贴图：`src/Textures/`；对照拼图在 `art/generated/`（不进 Git）。

## 1. 工具

| 工具 | 做什么 |
|---|---|
| [`tools/bake_icons.py`](../tools/bake_icons.py) | 源图 → 图标、肖像、按钮、历史时刻、遗物的全部尺寸与迷雾版 |
| [`tools/process_step3.py`](../tools/process_step3.py) | 领袖立绘、头像、背景，国徽，忠诚度透镜 |
| [`tools/extract_crest.py`](../tools/extract_crest.py) | 从 `洛伦五常.png` 的旗面取出国徽 |
| [`tools/build_dragon_models.py`](../tools/build_dragon_models.py)、[`export_game_dragons.py`](../tools/export_game_dragons.py)、[`pack_game_dragons.py`](../tools/pack_game_dragons.py) | 纯血巨龙与蓝龙的模型：建模（Blender）、导出、打包 |
| [`tools/setup_talronde_art.py`](../tools/setup_talronde_art.py) | 写 XLP、ArtDef、`Art.xml` 与图标 SQL，借用的官方图标也在这里 |

## 2. 尺寸

| 类型 | 尺寸 |
|---|---|
| 单位图标与 `_FOW` | 22、32、38、50、80、256 |
| 单位肖像 | 38、50、70、95、200、256 |
| 区域与 `_FOW` | 22、32、38、50、80、128、256 |
| 建筑与 `_FOW` | 32、38、50、80、128、256 |
| 项目 | 30、32、38、50、70、80、256 |
| 单位面板按钮 | 38、50、80、256 |
| 遗物 | 45、64、256，`_FOW` 只有 256 |
| 历史时刻 | 456×332 |
| 领袖 `_NEUTRAL` / `_LOADING_FOREGROUND`、`FALLBACK_NEUTRAL_*` / 背景 | 712×1024 / 825×1024 / 1920×1080 |

## 3. 领袖、国徽、配色

| 领袖 | 立绘依据 | 背景 |
|---|---|---|
| 安达尔 | `人物/安达尔议长.jpg` | `图标源图/安达尔背景.png`（阿贡多尔评议厅） |
| 赫拉戈尔 | 卷 4 第 949 章：金色高阶法冠、淡金祭司长袍 | `地点与场景/上层塔尔隆德-神殿.jpg` |
| 恩雅 | `人物/塔尔隆德众神-恩雅.jpg` | `地点与场景/上层塔尔隆德设定更新，云顶神殿.jpg`；载入画面用 `地点与场景/永恒摇篮庇护下的塔尔隆德.jpg` |

国徽取自 `徽记与地图/洛伦五常.png` 最左侧的旗面。配色在 [`Core/TsoDTL_Colors.sql`](../src/Core/TsoDTL_Colors.sql)：安达尔钴蓝配冰白，赫拉戈尔石板灰配淡香槟金，恩雅雪白配冰川蓝，与塞西尔、提丰、白银、梦境之城都拉开了距离。

## 4. 每张图都要满足

- 不要文字、数字、水印、签名、画框。
- 不要新月、五角星、六芒星、十字，也不要像真实宗教或国旗的符号。
- 主体居中，四周留白约 6%。

## 5. 画风（给生图工具的英文原文）

参考图用官方图标裁出：`art_pipeline.py ref <官方图标名> --out art/generated/refs`。

**MOMENT** - 4:3 landscape, at least 1024 px wide. Hand-drawn sepia pen-and-ink illustration on plain pale parchment, like `moment_Infrastructure_Korea.png` and `moment_UniqueUnit_Mongolia.png`: confident ink contour lines, hatching, light brown wash, one clear focal subject, strong value contrast, the drawing dissolves into empty paper at all four edges. The lowest fifth stays nearly empty. Not a photo filter, no gray fog.

**SILHOUETTE** - 1:1, at least 1024 px. Flat pure white silhouette on pure black, like `unit_icon_style.png`: one bold compact shape, thick masses, a few wide black interior cuts, no thin lines, no gradients, no gray. It is shown at 22 x 22 pixels, so it must be readable when tiny. The shape is wider than tall.

**PORTRAIT** - 1:1, at least 1024 px. Painted game unit portrait like `ICON_UNIT_GREAT_MERCHANT_PORTRAIT_256.png` and `portrait_robot.png`: 3/4 view, light from upper left, crisp edges, flat pure magenta #FF00FF background with no shadow, glow or magenta light on the subject.

**BUTTON** - 1:1, at least 1024 px. Icon in exactly the style of `button_style.png`: chunky simplified object, light silver-gray upper planes, steel-blue shaded planes, dark blue-gray outline of even width, flat pure magenta #FF00FF background. Shown at 38 x 38 pixels.

**PROJECT** - as BUTTON, but in the style of `project_style.png`.

## 6. 逐张提示词

### 1. 秘银宝库历史时刻

贴图 `MOMENT_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT`。

> MOMENT. Refs: argondor_hall, both moment refs. A deep vault hall of a dragon civilization: two rows of monumental columns, tall round vault door standing open in the center, inside it stacked treasure chests and one glowing artifact on a pedestal, a small robed dragon-horned clerk with a ledger for scale.

### 2. 极限竞技场历史时刻

贴图 `MOMENT_BUILDING_TSOD_TALRONDE_EXTREME_ARENA`。

> MOMENT. Refs: arena, pureblood_dragon, both moment refs. Night duel in a huge round arena: two armored, partly mechanical dragons lunge at each other in the center, wings spread, floodlights on masts, stands full of spectators as tiny ink marks.

### 3. 纯血巨龙历史时刻

贴图 `MOMENT_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON`。

> MOMENT. Refs: pureblood_dragon, both moment refs. One gigantic dragon with fully spread wings, seen from slightly below, glides over sea and icebergs; a tall ring-shaped guidance tower stands behind. The dragon fills two thirds of the width.

### 4. 成年礼开始历史时刻

贴图 `MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START`。

> MOMENT. Refs: cloud_temple, temple, both moment refs. The moment all lights of a dragon metropolis go out: a high priest seen from behind stands on a temple terrace above a dark city of spires, the great dome shield over the city breaks into shards, raw polar light falls through the gap.

### 5. 成年礼结束历史时刻

贴图 `MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_END`。

> MOMENT. Refs: cloud_temple, both moment refs. After the last battle: a ruined temple on a mountain top, in the sky a flock of dragons and one slender spacecraft rise together toward the light, two small robed figures look up from the ruins.

### 6. 秘银龙使单位肖像

贴图 `ICON_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY_PORTRAIT`。

> PORTRAIT. Refs: ICON_UNIT_GREAT_MERCHANT_PORTRAIT_256, crest. A dragon in human form, envoy of the Mithril Treasury: young adult, short silver-blue hair, two small backswept dragon horns, calm professional look, deep blue formal long coat with silver (mithril) trim and high collar, holds a sealed contract scroll at chest height. Head and torso.

### 7. 秘银龙使单位图标

贴图 `ICON_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY`。

> SILHOUETTE. Head and shoulders of the same envoy in profile: two backswept dragon horns, high collar, a large rolled contract scroll with a round seal in front. No staff, no full body.

### 8. 纯血巨龙单位图标

贴图 `ICON_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON`。

> SILHOUETTE. A dragon seen from the side, attacking to the right: large horned head with open jaws, thick curved neck, one huge raised wing with three bold finger cuts. Leave out legs and tail tip. Also used for hostile dragons, so make it fierce.

### 9. 元素畸变单位图标

贴图 `ICON_UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION`。

> SILHOUETTE. A hulking elemental monster, front view: broad jagged shoulders of crystal, small head with two cut-out eyes, two heavy clawed arms, body breaking into three or four large shards at the bottom. No wings.

### 10. 元素畸变单位肖像

贴图 `ICON_UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION_PORTRAIT`。

> PORTRAIT. Refs: portrait_robot. The same elemental monster: body of dark rock and jagged ice-blue crystal, molten cracks, small glowing eyes, threatening pose. Upper body.

### 11. 成年礼项目

贴图 `ICON_PROJECT_TSOD_TALRONDE_COMING_OF_AGE`。

> PROJECT. A large dragon egg cracking open, two small dragon wings unfold from it to both sides, short light rays from the crack.

### 12. 人龙切换按钮

贴图 `ICON_TSOD_TALRONDE_DRAGON_SWITCH`。

> BUTTON. A dragon head in profile facing left and a human head in profile facing right, back to back, joined into one shape, one bold circular arrow around them.

### 13. 蛋认领按钮

贴图 `ICON_TSOD_TALRONDE_EGG_CLAIM`。

> BUTTON. One large dragon egg with a few big scales, held from below by two open hands.

### 14. 秘银宝库区域图案

贴图 `ICON_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT`。

> 1:1, at least 1024 px, pure black background. Center emblem of a district badge, style of `refs/district_style.png` without the hexagon: a round vault door in polished silver and pale gold, embossed, with a simplified horned dragon head (refs: crest) in the middle. Must read at 22 x 22 pixels.

### 15. 梅丽塔单位肖像

贴图 `ICON_UNIT_TSOD_TALRONDE_MELITA_PORTRAIT`。

> PORTRAIT. Refs: melita_face, melita_and_blue_dragon. The same woman as in the references: dark violet hair, dark horned circlet, violet veil and robe, self-assured smile. Head and shoulders.

### 16. 蓝龙梅丽塔肖像

贴图 `ICON_UNIT_TSOD_TALRONDE_MELITA_DRAGON_PORTRAIT`。

> PORTRAIT. Refs: melita_and_blue_dragon, pureblood_dragon. A slender elegant blue dragon, head and neck with part of a wing, intelligent look, sapphire scales, light belly.

### 17. 梅丽塔单位图标

贴图 `ICON_UNIT_TSOD_TALRONDE_MELITA`。

> SILHOUETTE. Refs: melita_face. Head of the same woman in profile: horned circlet and a flowing veil that makes the shape wide.

### 18. 第三颗辅助心脏

贴图 `ICON_GREATWORK_TSOD_TALRONDE_MELITA_RELIC_1`。

> 1:1, magenta background as PORTRAIT. A relic: mechanical dragon heart of blue steel and silver, visible valves and tubes, surrounded by one flashy ring of cyan lamps. Painted, single object.

### 19. 恶龙与骑士

贴图 `ICON_GREATWORK_TSOD_TALRONDE_MELITA_RELIC_2`。

> 1:1, magenta background as PORTRAIT. A relic: thick old story book, blue leather, gold corner fittings and clasp, on the cover an embossed dragon facing a knight with a lance. No letters.

### 20. 守护者之盾遗物

贴图 `ICON_GREATWORK_TSOD_TALRONDE_GUARDIAN_SHIELD`。

> 1:1, magenta background as PORTRAIT. A relic: ancient one-handed heater shield of silver-white metal with a faint blue sheen, tiny points of light flowing over the surface, worn edges, simple engraved lines, no emblem.

## 7. 梅丽塔由 #80 烘焙的内容

源图与模型已有，不用新画。盒子上的占位见 [`docs/art-todo.md`](../../../docs/art-todo.md) §2。

| 内容 | 名称 | 用在哪 |
|---|---|---|
| 英雄类别头像 105 | `Heroes105_Melita` | 英雄清单 |
| 弹窗头像 | `Heroes_Melita`、`Heroes_Melita_Expired` | 发现、寿命到期、阵亡弹窗；弹窗表里梅丽塔那一行届时改指它们 |
| 单位图标与肖像 | 第 15–17 张 | 单位旗帜、单位面板 |
| 两件遗物图标 | 第 18、19 张 | 巨作（遗物） |
| 龙形模型 | `TSOD_MelitaDragon`（进 `units` 包，成员改挂它自己的盔甲组，组名带 `TalrondeMelita`） | 蓝龙形态 |

两个特技按钮与切换按钮借官方图标和本 mod 的人龙切换按钮，不画。
