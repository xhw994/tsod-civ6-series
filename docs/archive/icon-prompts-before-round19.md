# 待生成图片：提示词与规格（白银帝国）

还差 8 项要生成：⑪ ⑫ ⑬ ⑮ ⑯ ⑰ ⑱ ⑲。每项只要 1 张图（⑫ 出两个方案由用户挑）；抠图、缩放到全部尺寸、FOW、DDS 与登记都由工程这边的 agent 做，生图的人只负责出图和按文件名存放。原作者许可本系列使用 AI 生成的美术，所以缺的图都照这里生成。

已经收到、不用再出的：见下面的「已收到」表。女皇立绘也有了（`黎明之剑-素材/模组/白银帝国/加工图/` 的四张），领袖头像直接从平静版裁出。

## 总表（还要出的）

| # | 资产 | 类 | 游戏里在哪、最小多大 | 要出的图 | 优先 |
|---|---|---|---|---|---|
| ⑪ | 自然之神信仰 | 宗教 | 宗教面板、城市旗，22px | 黑剪影，白底 | P1 |
| ⑫ | 古精灵战吼 | 通知 | 右侧通知栏，40px | 黑剪影，白底（侧脸、号角两个方案） | P1 |
| ⑬ | 载入画面背景 | 大图 | 1920×960 | 横幅彩绘 | P1 |
| ⑮ | 先祖林地历史时刻 | 时刻 | 历史时刻弹窗 456×332 | 单色墨线速写，横幅 4:3 | P1 |
| ⑯ | 群星圣殿历史时刻 | 时刻 | 同上 | 同上 | P1 |
| ⑰ | 监视塔历史时刻 | 时刻 | 同上 | 同上 | P1 |
| ⑱ | 群星的落幕插图 | 时刻 / 宣传 | 同上；也可作封面素材 | 同上 | P2 |
| ⑲ | 女皇其它表情（可选） | 立绘 | 外交画面 825×1024 | 照立绘改表情，品红底 | P2 |

派生、不需要单独出图的：宗教的「创立宗教」印章（由 ⑪ 派生）、忠诚度透镜（由国徽派生）、遗产领取 / 塔网变化 / 花园待安置三种通知（由已收到的 ⑤ ⑧ ⑥ 派生）。

## 已收到（2026-11-10 验收）

| # | 资产 | 源图文件（`黎明之剑-素材/模组/白银帝国/图标源图/`） |
|---|---|---|
| ① | 文明图标（国徽） | `白银国徽.png`（从旗面抠出） |
| ② | 群星圣殿单位图标 | `群星圣殿单位图标.png` |
| ③ | 群星圣殿单位肖像 | `群星圣殿肖像.png` |
| ④ | 先祖林地区域图案 | `先祖林地区域图案-v2.png`（2026-11-18 验收：浅银白树形徽记，两道枝杈合围成圆，圆心一片三瓣嫩芽，底部四道短根；形似鹿角，用户已接受。旧版 `先祖林地区域图案.png` 不再使用） |
| ⑤ | 改造深层动力舱（项目） | `改造深层动力舱项目.png` |
| ⑥ | 安置静谧花园（项目） | `安置静谧花园项目.png`（只画了花园模块，没有湖面涟漪，照用） |
| ⑦ | 静谧花园（城市条目） | `静谧花园建筑.png` |
| ⑧ | 监视塔（改良与建造动作共用） | `监视塔改良图标.png` |
| ⑨ | 群星的落幕（坠毁按钮） | `群星的落幕动作图标.png`（顶部的四角星已抹掉） |
| ⑩ | 誓约石环 | `誓约石环奇观.png` |
| ⑭ | 外交场景背景 | `外交场景背景.png`（精灵圆桌议会大厅，已定稿） |

## 风格参考图

官方同类图标由工程这边现裁（`art_pipeline.py ref`，放 `TSODSilverEmpire/art/generated/refs/`）。出图时把对应那张一起发给生图工具。

| 参考图 | 对应 |
|---|---|
| `ICON_RELIGION_TAOISM_100.png` | ⑪ |
| `ICON_UNIT_BOMBARD_256.png`、`ICON_NOTIFICATION_DECLARE_WAR_100.png` | ⑫ |

设计参考：

| 图 | 用于 |
|---|---|
| `TSODSilverEmpire/art/star-temple/star-temple-concept-v1.png` | ⑬ ⑯ ⑱ 里的群星圣殿 |
| `黎明之剑-素材/模组/白银帝国/图标源图/外交场景背景.png` | ⑬ 的色调与明亮感 |
| `黎明之剑-素材/模组/白银帝国/加工图/贝尔塞提娅-立绘-平静-油画底.png` | ⑬ 的画风；⑲ 的输入图 |
| `黎明之剑-素材/模组/白银帝国/图标源图/先祖林地区域图案-v2.png` | ⑮ 的树；⑪ 要避开它（它是枝杈合围成圆的树形徽记，⑪ 是鹿角带橡叶） |

## 通用规格（每张都要满足）

- 图标（⑪ ⑫）：正方形 1:1，至少 1024×1024，PNG；主体居中，四周留白约 6%。
- 背景按每项写的纯色：白 `#FFFFFF`、黑 `#000000` 或品红 `#FF00FF`；无渐变、无纹理、无地面阴影；品红底的图里，主体身上不能出现品红色。
- 不要文字、水印、签名、边框；光源左上。
- 图标里不要星星、新月、十字、六芒星（会被读成宗教或国旗）。
- 存放：`黎明之剑-素材/模组/白银帝国/图标源图/`，文件名照每项写的。

---

## ⑪ 自然之神信仰 → `图标源图/自然之神信仰标志.png`

- 游戏里：宗教面板与城市旗，最小 22px；官方宗教符号是单色的简洁图形。
- 要画：鹿角像树枝一样向上分叉成冠，中间夹着一片橡叶（巨鹿阿莫恩）。
- 避开：翅膀（国徽）、星星、新月、十字；不要像官方已有宗教的符号；**不要画成树**——先祖林地的区域图案已经是一棵树，会撞。

> 中文：纯黑平面图形，纯白背景。一对对称的鹿角从下方一点向上分叉，枝杈像树枝一样展开成冠形，两支鹿角之间夹着一片竖立的橡树叶。线条粗细适中、干净简洁，像一个宗教徽记。没有星星、新月、十字、翅膀、文字、边框。正方形构图，主体居中。

> English: Pure black flat graphic on a pure white background. A symmetrical pair of stag antlers rising from a single point and branching upward like tree limbs into a crown shape, with one upright oak leaf between them. Clean medium-weight lines, simple like a religious emblem. No star, no crescent, no cross, no wings, no text, no border. Square, centered.

- 验收：缩到 22px 认得出「鹿角」，和白银国徽、官方宗教符号都不撞。

## ⑫ 古精灵战吼 → `图标源图/古精灵战吼通知图标.png`

- 游戏里：右侧通知栏，最小 40px，白剪影。
- 要画：精灵战士的侧脸在呐喊，长发向后飞扬成几道锋利的发束，尖耳明显（原作：发色由金转银，发出古精灵战吼）。

> 中文：纯黑平面剪影，纯白背景。一个精灵战士的侧脸轮廓，张口呐喊，尖耳清晰，长发向后猛烈飞扬，散成四五道锋利的发束，占据画面右半边。粗线条、大块面，整体宽度大于高度。无文字、无边框、无阴影。正方形构图，主体居中。

> English: Pure black flat silhouette on a pure white background. Profile of an elven warrior shouting a battle cry, pointed ear clearly visible, long hair whipping backward into four or five sharp strands that fill the right half. Bold chunky shapes, wider than tall. No text, no border, no shadow. Square, centered.

- 验收：缩到 40px 认得出「呐喊的尖耳侧脸」。

**方案 B：战号角**（40px 下轮廓清楚；侧脸缩小后糊成一团时用它；两个方案都出，由用户挑）

> 中文：纯黑平面剪影，纯白背景。一支古老的弯曲战号角，喇叭口朝右上，号口喷出四五道向后飞扬的锋利发束状丝带，像被号声吹散的长发。粗线条、大块面，整体宽度大于高度。没有星星、新月、十字、文字、边框、阴影。正方形构图，主体居中。

> English: Pure black flat silhouette on a pure white background. An ancient curved war horn with its bell pointing to the upper right, four or five sharp ribbon-like strands streaming backward from the mouth like hair blown by the blast. Bold chunky shapes, wider than tall. No star, no crescent, no cross, no text, no border, no shadow. Square, centered.

- 文件名：方案 B 存为 `图标源图/古精灵战吼通知图标-号角.png`。

---

## ⑬ 载入画面背景 → `图标源图/载入画面背景.png`

- 游戏里：开局载入画面，1920×960。中央偏左会盖一条约占画宽三成的半透明文字栏，中央偏右站着女皇立绘，所以关键景物放在画面左侧和右上方，中下部不放最抢眼的东西。
- 场景（原作第 1043 章）：清晨的精灵王城，城在密林深处；白色高墙、流线型屋顶、高挑纤细的桥；一条河穿城而过，河道中段，纯白的精灵王庭被一百七十七道肋骨般的弧形骨架托在半空；西侧天空里群星圣殿正低速飞过。
- 画风附上女皇立绘（油画底版）作参考，圣殿外形附上 `star-temple-concept-v1.png`。
- 外交场景背景已经定稿（明亮通透的白色大理石、翠绿与暖金，文件 `图标源图/外交场景背景.png`）。⑬ 附上它作画风参考，用同样明亮的色调，不要画成暗色调。

> 中文：横幅 2:1 风景插画，二次元油画厚涂风格，和参考立绘同一画风。清晨的精灵王城藏在茂密的热带丛林里：洁白的高墙、流线型的屋顶、细长的高桥连接各城区，一条波光粼粼的河穿城而过；画面左侧，纯白的王庭宫殿被许多道肋骨般的弧形骨架高高托起，悬在河道上空；右上方天空里，参考图中的浮空要塞正缓缓飞过，底部引擎泛着淡蓝光。晨光从森林后升起，暖金与翠绿为主调。画面中下部保持开阔，不放人物，不要文字。

> English: Wide 2:1 landscape illustration in anime oil-painting style, matching the reference portrait. The elven royal city at dawn, hidden in dense tropical jungle: pure white walls, streamlined roofs, tall slender bridges linking the districts, a glittering river running through the city. On the left, a pure white palace is held high above the river by many rib-like curved arches. In the upper right sky, the floating fortress from the reference drifts slowly past, its engines glowing pale blue. Morning light rising behind the forest, warm gold and jade green. Keep the lower middle open, no people, no text.

- 验收：缩成缩略图也能认出「悬在河上的白色宫殿」和「天上的浮城」。

---

## ⑮–⑱ 历史时刻插图

**四张都必须出横幅 4:3（例如 1536×1152），不要竖图**：竖图裁成 456×332 会丢主体。

官方历史时刻是棕黄单色墨线速写，四边渐隐。我会用脚本把你的图转成官方色调、裁到 456×332、做渐隐边，所以直接出**单色墨线素描**最好；构图横幅约 4:3，主体居中，四周留出淡出的余地。

### ⑮ 先祖林地 → `图标源图/先祖林地历史时刻.png`

> 中文：单色棕色墨线素描，浅色纸底，横幅 4:3。古老的精灵林地：参天古树之间散落着白色流线型的精灵建筑，一条小河从中流过，细长的石桥跨过河面，林间小路上有一圈刻着符文的石环。线条细腻，排线表现明暗，像旅行家的速写本。无文字。

> English: Monochrome brown ink sketch on light paper, 4:3 landscape. An ancient elven grove: white streamlined elven buildings among towering old trees, a small river winding through, slender stone bridges over it, a ring of rune-carved stones on a forest path. Fine linework with hatching, like a traveller's sketchbook. No text.

### ⑯ 群星圣殿 → `图标源图/群星圣殿历史时刻.png`

> 中文：单色棕色墨线素描，浅色纸底，横幅 4:3。参考图里的浮空要塞飞过一望无际的丛林上空，尖塔与主殿清晰，底部圆形引擎下方有光晕；要塞周围有几只巨鹰和两三艘小型魔法飞舟伴飞。仰视角度，显出它的庞大。无文字。

> English: Monochrome brown ink sketch on light paper, 4:3 landscape. The floating fortress from the reference flies over an endless jungle, spires and central palace clearly drawn, halos of light under its round engines; a few giant eagles and two or three small magic airships fly alongside. Low angle to show its scale. No text.

### ⑰ 监视塔 → `图标源图/监视塔历史时刻.png`

> 中文：单色棕色墨线素描，浅色纸底，横幅 4:3。异国山丘上一座修长的白色精灵哨塔，塔顶嵌着一颗晶体；塔下一位披斗篷、背长弓的精灵游侠远眺山下陌生的城镇与田野。傍晚，风吹动斗篷。无文字。

> English: Monochrome brown ink sketch on light paper, 4:3 landscape. A slender white elven watchtower on a hill in a foreign land, a crystal set into its tip; below it an elven ranger in a cloak with a longbow on the back gazes out over an unfamiliar town and fields. Evening, the wind tugging the cloak. No text.

### ⑱ 群星的落幕（P2） → `图标源图/群星的落幕插图.png`

- 原作第 1310–1311 章：圣殿倾泻全部火力后坠向宏伟之墙的缺口；地面上的白银精灵发色由金转银，举剑发出战吼。

> 中文：单色棕色墨线素描，浅色纸底，横幅 4:3。远处，参考图里的浮空要塞裹着火焰与浓烟，斜斜坠向一道巨大能量屏障的缺口，碎块四散；前景是一排精灵战士的背影，长发在风中飞扬，高举充能长剑向坠落处呐喊。气氛悲壮。无文字。

> English: Monochrome brown ink sketch on light paper, 4:3 landscape. In the distance, the floating fortress from the reference, wrapped in fire and smoke, plunges at an angle into the breach of a vast energy barrier, debris scattering; in the foreground a line of elven warriors seen from behind, long hair streaming in the wind, raising charged swords and shouting toward the crash. Solemn and heroic. No text.

---

## ⑲ 女皇其它表情（可选） → `图标源图/贝尔塞提娅-<表情>.png`

- 游戏里：外交画面会按情绪换立绘；平静、微笑两张已有。要不要再做不悦、愤怒、宣战，见 master plan §14 待你定。
- 输入图：`加工图/贝尔塞提娅-立绘-平静-透明底.png`（或油画底版）。只改表情和一点手势，其余一律不动；背景改成纯品红，方便我抠图。

> 中文：以这张立绘为准，只修改人物的表情（和一点手势），其它全部保持不变：同一张脸、同样的金色长发、叶冠、白绿长裙、身材比例、构图和画风。表情改为【不悦：眉头微蹙、嘴角平直、眼神冷淡审视】/【愤怒：目光锐利、下颌收紧，前伸的手收回握拳】/【宣战：神情坚决冷峻，前伸的手改为向前指出】。背景换成纯品红色 #FF00FF，人物身上不要出现品红。

> English: Use this illustration as the exact reference and change only the facial expression (and a small hand gesture); keep everything else identical: same face, long golden hair, leaf crown, white and green gown, proportions, framing and painting style. Expression: [displeased: slight frown, flat mouth, cool appraising gaze] / [angry: sharp eyes, set jaw, the extended hand pulled back into a fist] / [declaring war: resolute and cold, the extended hand now pointing forward]. Replace the background with solid magenta #FF00FF, no magenta on the figure.

- 文件名：`贝尔塞提娅-不悦.png`、`贝尔塞提娅-愤怒.png`、`贝尔塞提娅-宣战.png`。

---

## 工程这边拿到图后做的事

1. **⑪ ⑫**：`art_pipeline.py` 按白底黑剪影抠图；⑪ 出宗教图标 22/50/100/270、3D 宗教透镜、2D 战略视图、历史时刻印章 166×122；⑫ 出通知 40/100。
2. **⑬**：裁成 1920×960 的 `LEADER_TSOD_BELSETIA_MORNINGSTAR_LOADING_BACKGROUND`，替换上一批借用的背景。
3. **⑮–⑱**：`art_pipeline.py texture --moment` 转成 456×332 官方速写样式，登记进 `MomentIllustrations`。
4. **⑲**：缩放成 825×1024 的备用立绘，登记到对应情绪。
5. **登记与构建**：图集登记进 `IconTextureAtlases` / `IconDefinitions`；⑫ 替换 `Icons/TsoDSE_Icons_Notifications.sql` 里借用的官方通知图标；构建后在 test-log 记一轮，请用户进游戏看。
6. **素材库**：源图在素材库 `README.md` 与 `catalogue.csv` 登记。

