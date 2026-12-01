# 待生成图片：提示词与规格（索林巨树）

替换现在借用的巨石阵战略视图精灵。要你出 **2 张图**：① 巨树本体，② 施工徽章（可选）。其余 4 张战略视图精灵（已探索版、施工中的两张）和阴影、缩放到 256、DDS、登记，都由我这边脚本做。每项只生成 1 张；放进 `黎明之剑-素材/新素材/`，文件名照每项，我来归档。

## 总表

| # | 资产 | 游戏里在哪、多大 | 要出的图 | 优先 |
|---|---|---|---|---|
| ① | 巨树战略视图本体 | 战略视图（地图缩到最远）里奇观所在格，256×256 | 彩绘，品红底，斜 35° 俯视 | P1 |
| ② | 施工徽章 | 施工中的奇观，叠在 ① 中央，约占画面 40% | 彩绘，品红底，只画徽章 | P2（不出的话我用代码画一个简化版，你看过再定） |

**不需要出的**（我从 ① ② 派生）：

| 派生图 | 做法 |
|---|---|
| 已探索（迷雾里记忆）版 | 原版是同一幅画换成单色赭黄。我量过五座原版奇观，两者亮度相关 0.87 到 0.97，所以用亮度映射到 RGB(68,56,18) 到 RGB(213,172,102) 的色带即可 |
| 施工中两张（可见、已探索） | ① 与 ② 合成，徽章叠在中央 |
| 阴影 | 原版是向右下偏移的半透明黑影（透明度约 0.32），由 ① 的轮廓生成，所以 ① 里**不要画投影** |
| 劫掠两张 | 不做。游戏里没见过奇观被劫掠，劫掠条目直接复用完工图 |

## 风格参考图

放在 `C:\Users\xegna\Documents\Workspace\TSODSorinGiantTree\.sorin-build\strategic-view\refs\`，出图时一并发给生图工具。原版图是 256 像素，我已放大到 768 并垫了品红底。

| 参考图 | 用在 | 看什么 |
|---|---|---|
| `ref-风格-空中花园.png`、`ref-风格-摩诃菩提寺.png`、`ref-风格-巨石阵.png` | ① | 笔触和描边：粗深色轮廓线、平涂分块上色、少量白黄色高光笔触、饱和色、主体下方有一小块地台；空中花园的叶丛和摩诃菩提寺旁的树是植物的画法参考 |
| `ref-形状-游戏内模型斜视角.png` | ① | 游戏里这棵树的形状：宽扁的树冠、四周一圈支柱、根部铺开。视角（约 35° 俯视）照它 |
| `黎明之剑-素材\索林巨树\索林巨树-三维概念图-v1.png` | ① | 细节与配色：深褐扭结的主干与气生根、层叠的绿色叶片、苔藓、藤蔓、小花、少数叶片上的浅金色符文。视角不要照它，它是平视 |
| `ref-徽章-施工中-神谕所.png` | ② | 官方施工徽章的样子：金色圆盘里一把蓝灰石锤，木柄斜向右下。只要徽章，不要下面的建筑 |

## 通用规格（每张都要满足）

- 正方形 1:1，至少 1024×1024，PNG。
- 背景是纯品红 `#FF00FF`：无渐变、无纹理、无地面阴影、无光晕；主体身上**不能出现品红、粉红、紫红**（概念图里的粉色小花要改成奶白、浅黄或橙色，不然抠图会伤到花）。
- 不要文字、水印、签名、边框、UI 框。
- 光源在左上（阴影会落在右下）。
- 画法：2D 手绘游戏图标风，平涂分块上色，**粗而均匀的深色轮廓线**（轮廓线粗细约为主体高度的 2% 到 3%，缩到 256 后仍有 2 到 3 像素），少量渐变，不要写实，不要 3D 渲染感，不要油画式虚化。
- 存放：`黎明之剑-素材/新素材/`。

## ① 巨树战略视图本体 → `战略视图-巨树.png`

- 游戏里在哪：战略视图下奇观所在的一个六边形格，最终是 256×256 的小图，看到的是它的整体轮廓，细节会丢。
- 画什么：一棵榕树式的巨树，坐落在一小块不规则的草地地台上。一根深褐色粗主干居中，宽阔的层叠绿色树冠，许多粗大扭结的气生根从枝上垂到地面，围成一圈支柱，支柱之间留有可见的深色空隙。少量苔藓、藤蔓、小花，一两片叶子上有淡金色符文。
- 构图：主体（含地台）居中，宽度约占画面 70% 到 80%，上下留白均匀。最终位置由脚本重排：游戏把 256 画布的中心放在六边形中心，我会把主体包围框居中（实机第一版偏左下，已修正）。视角从南面斜向下约 35°。
- **叶片画成大块叶团**（约 15 到 25 团），不画单片叶脉；树冠分 2 到 3 层，层与层之间有清楚的暗部。256 像素下要先看到"宽扁的圆顶 + 底下一圈竖柱 + 中间深色树干"。
- 避开：写实照片感；柔光虚化；多棵树；房屋、人、石头、浮空岛；任何锤子或脚手架（那是 ② 的事）；粉色。

### 方案 A（推荐）：图生图，一次发 3 张参考

发给哈基米：`ref-形状-游戏内模型斜视角.png`、`索林巨树-三维概念图-v1.png`、`ref-风格-空中花园.png`（想要更像原版再加 `ref-风格-摩诃菩提寺.png`）。

> 参考三张图画一张新图：第一张给出这棵树的形状和视角（宽扁树冠、四周一圈支柱、斜向下约 35° 俯视），第二张给出细节和配色（深褐扭结的主干与气生根、层叠绿叶、苔藓藤蔓、淡金色符文），第三张给出画风。画成《文明6》战略视图奇观图标那样的 2D 手绘游戏精灵：平涂分块上色，粗而均匀的深色轮廓线，饱和的色彩，少量白黄色高光笔触，叶片画成大块叶团而不是单片叶子。一棵榕树式的巨树坐在一小块不规则草地上，居中，占画面约 72% 宽。光源在左上。背景是纯品红色 #FF00FF，没有任何阴影、光晕和渐变。树上不要出现粉色或品红色，小花用奶白或浅黄。不要文字、边框、水印，不要人物、房屋、石头、锤子。正方形，1024×1024。

英文版（给 GPT 或 Midjourney，Midjourney 用 `--sref` 挂风格图）：

> Using the three reference images: image 1 gives the tree's shape and camera angle (a wide, flat canopy with a ring of thick aerial-root pillars, seen from about 35 degrees above), image 2 gives details and colors (dark brown twisted trunk and roots, layered green leaves, moss, vines, faint golden rune marks on a couple of leaves), image 3 gives the art style. Draw one new image as a 2D hand-drawn game sprite in the style of Civilization VI strategic-view wonder icons: flat cel-shaded color blocks, a bold, even dark outline, saturated colors, a few small white-yellow highlight strokes. Draw the leaves as large clumps (15 to 25 of them), not individual leaves. A single banyan-like giant tree on a small irregular patch of grass, centered, about 72% of the canvas width. Light from the upper left. Background: flat pure magenta #FF00FF, no shadow, no glow, no gradient. No pink or magenta anywhere on the tree; use cream or pale yellow for the small flowers. No text, border, watermark, people, houses, rocks or hammers. Square, 1024x1024. --ar 1:1 --no text, watermark, border, shadow

### 方案 B：纯文字（没有参考图时）

> 《文明6》战略视图风格的 2D 手绘游戏精灵：一棵榕树式的巨树坐在一小块不规则草地上，从南面斜向下约 35° 俯视。深褐色扭结的粗主干居中，宽阔的层叠绿色树冠分 2 到 3 层，许多粗大的气生根从枝上垂到地面围成一圈支柱，支柱之间是深色空隙；少量苔藓、藤蔓和奶白色小花，一两片叶子上有淡金色符文。叶片画成大块叶团。平涂分块上色，粗而均匀的深色轮廓线，饱和色彩，少量白黄色高光，光源在左上。主体居中，占画面约 72% 宽。背景纯品红 #FF00FF，无阴影无光晕无渐变，树上不要粉色或品红。不要文字、边框、水印，不要人物、房屋、石头。正方形 1024×1024。

- 验收：缩到 256 像素，仍能认出宽扁圆顶、一圈支柱、中间深色主干；轮廓线清楚，不糊成一团绿；品红背景干净，树上没有粉色。

## ② 施工徽章 → `战略视图-施工徽章.png`（可选）

- 游戏里在哪：施工中的奇观正中央，叠在 ① 上，约 100 像素（占 256 的 40%）。所有官方奇观用的是同一个徽章。
- 画什么：一个金色圆盘（深色描边，边缘有一圈浅金色内圈），圆盘中央一把石锤：蓝灰色方形锤头，木色锤柄斜向右下伸出圆盘一点。平涂分块，粗轮廓，左上高光。
- 避开：文字、数字、建筑、脚手架、阴影；不要跟官方徽章逐像素一样，保持"金盘加石锤"的构图即可。
- 构图：徽章居中，占画面约 70%，背景纯品红 `#FF00FF`。

> 参考图的徽章，画一个单独的 2D 手绘游戏徽章图标：金色圆盘，深色粗描边，圆盘中央一把石锤，蓝灰色方形锤头，木色锤柄斜向右下方，平涂分块上色，左上方有小块白黄色高光。居中，占画面约 70%，背景纯品红 #FF00FF，无阴影、无光晕。不要文字，不要建筑，不要脚手架。正方形 1024×1024。

英文版：

> Using the reference as a style guide, draw a single standalone 2D hand-drawn game badge icon: a golden disc with a thick dark outline, and in its center a stone sledgehammer with a blue-grey square head and a wooden handle pointing to the lower right. Flat cel-shaded color blocks, small white-yellow highlight at the upper left. Centered, about 70% of the canvas, background flat pure magenta #FF00FF, no shadow, no glow. No text, no building, no scaffolding. Square, 1024x1024. --ar 1:1 --no text, watermark, border, shadow

- 验收：缩到 100 像素仍能读出"锤子"。

## 我这边拿到图后做的事

1. 抠掉品红底，边缘去品红渗色；检查树上没有残留粉色。
2. ① 缩到 256×256，生成右下偏移的半透明黑影（透明度约 0.32），得到"可见"版。
3. 用亮度映射色带生成"已探索"版，影子同样处理。
4. 把 ② 缩到约 100 像素叠在中央，得到施工中的"可见"和"已探索"两张。（没有 ② 时用代码画一个简化徽章，先给你看。）
5. 4 张精灵（完工的可见与已探索、施工中的可见与已探索）按官方命名写成 DDS：`Wonders_SorinGreatTree_Visible`、`_Revealed`、`_UnderConstruction_Visible`、`_UnderConstruction_Revealed`；劫掠两条指向完工图。
6. 新建 `StrategicView_Sprite` 类的 XLP 和 `StrategicView.artdef`，把 `ArtDefs/Buildings.artdef` 里现在借用的 `Stonehenge` 三条引用改成这四张，重新烘焙，部署，让你进游戏拉远地图看一次。
