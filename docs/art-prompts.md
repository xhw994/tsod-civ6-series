# 白银帝国 · 立绘、群星圣殿与Tripo建模提示词

**女皇立绘已定稿**：用户修改后的四张在素材库`黎明之剑-素材/模组/白银帝国/加工图/`（平静、微笑各有透明底与油画底两版）。下面L01–L03是定稿前的生成记录，以后的表情派生用[出图规格](icon-prompts.md)⑲，以定稿立绘为输入。圣殿整体与四种部件的原图/实际提示词见[首批素材索引](generated-art-2026-10-28.md)；保护区/塔用原版＋可用mod构件。**领袖配音、单位语音和TTS制作取消。**

配套：[素材清单](assets-needed.md)、[出图规格](icon-prompts.md)、[制作与导入路线](art-production-plan.md)、[女皇外貌核对](research/queen-visual-reference.md)。

## 0. 先生成哪几张

| 顺序 | 提示词 | 交付 | 原因 |
|---|---|---|---|
| 1 | L01 | 女皇全身中性立绘PNG | 头像/静态外交即可工作，不需要女皇3D模型 |
| 2 | F01 | 圣殿整体三分之四概念图 | 先确认轮廓，不急于一次生成完整复杂模型 |
| 3 | F02 | 裸平台壳体图，至少一个清晰三分之四视角 | **最值得先拿去Tripo的部分**；顶部建筑可以后加 |
| 4 | F03 | 一个主要宫殿建筑组 | 可生成、也可改用已有构件 |
| 5 | F04/F05/F06 | 单个引擎、花园模块、武器发射器 | 需要时再做；重复件在Blender复制，不逐个花生成次数 |
| 6 | V01 | 从同一选定设计生成其它视角 | 给Tripo多视图；不是再抽一艘新舰 |

Tripo官方多视图模式目前接受2–4张图，并要求不同视角设计/尺度/光照一致；这个模式本身不以文本提示词为输入。所以下面的英文首先给**出图AI**用，再把选中图片交给Tripo。若用Text-to-3D，则用F00短描述，别把角色/背景说明一起塞进模型任务。[官方多视图说明](https://www.tripo3d.ai/product-doc/model-generation/multi-view-to-3d)

## 1. 女皇原著锚点与可设计部分

**原文已确认**：当代是成年女性；金色/淡金色长发；精美白金饰环；仪态优雅高贵。新补原文卷5第1088章《神代的记忆》3156行明确写**白金色眼瞳**。圣事祭司袍有白底绿纹、衣领/裙摆黑纹，但那是特定仪式装，不等同于已找到日常外交服完整设定。

**设计选择**：外观约二十多至三十岁、身材修长、象牙白与深绿外交长裙、低调叶枝与星纹刺绣、具体发型与鞋。这里只是mod视觉定案候选，不写成原著逐项描述。

《誓约石环.jpg》中的小个精灵身份尚待作者说明；银灰发与幼小体型不应直接成为女皇模型标准。尤其不能为了迁就这张图，把原文已确认的金发改成银发。

### 当前画风基准 · 已确认的二次元油画厚涂v4

用户已否决上一轮偏写实的女皇示例。**“半写实历史策略人物”“自然大小的眼睛”等旧描述会把结果带向真人西幻肖像，不再作为女皇的生成主提示。** 当前方向明确为精致二次元五官＋油画式厚涂材质。

已实际查看人物目录，选用以下原图：

1. **玛蒂尔达·奥古斯都.jpg**：主要参考二次元化的成年女性五官、脸部画法、优雅轮廓和服饰光照。
2. **赫蒂·塞西尔.jpeg**：辅助参考漂亮的眼型、简化鼻口、发束、细腻厚涂和织物质感。
3. **罗塞塔·奥古斯都大帝.jpg**：辅助参考统治者气质、金属/刺绣与暗部色彩。

三图位于用户的`C:/Users/xegna/Documents/Workspace/Civ6 modding/黎明之剑-素材/人物/`。高文/罗塞塔旧PNG包继续保留，但当前不以两个男性脸型来定义女皇。用户否决的女皇图不作为身份或风格输入。

### L01 · 女皇母图v4（已由定稿立绘取代）

定稿立绘见本文开头。[v4全身](../art/portraits/belsetia-anime-oil-v4.png)是它之前的母图；[头肩厚涂试稿](../art/portraits/belsetia-anime-oil-v4-face-study.png)辅助保持脸部画法。[实际生成提示词](../art/empress-painterly-v4-prompt.md)与v2/v3历史稿保留，不再要求重新确认同一张v4。

后续派生保持同一脸、金发、饰环、白绿服装和外交姿态。脸部以额头/眼窝/鼻梁/颧骨的可见冷暖色块与油画笔触塑形；眼睛有二次元神态，鼻口简练，避免退回光滑精修皮肤。服饰减少均匀碎饰和全局亮点，明暗有疏密与虚实。服装具体细节为mod设计，原著外貌锚点见§1。

### L02 · 同一张选中立绘派生头像

以已认可v4为身份母图、v4头肩试稿为画法辅助。[L02头像源图](../art/portraits/belsetia-icon-source-v1.png)已生成；实际使用的[提示词](../art/batch-01/L02-avatar-prompt.txt)为准。下方旧模板只作派生思路参考；本批未制作圆形边框、8种尺寸和游戏图集。

```text
Using the supplied empress illustration as the exact character reference, create a square head-and-shoulders portrait of the same adult woman. Preserve her facial structure, pale golden hair, platinum circlet, platinum-gold eyes, hairstyle, and ivory-and-green costume. Preserve the approved anime oil-painted face with visible warm/cool color planes and loaded brushwork, together with the same lighting and material treatment. Do not smooth the face into an airbrushed finish. Face turned slightly three-quarter toward the viewer, composed and approachable expression. Keep the head large and legible at small strategy-game UI sizes, including the top of the circlet and both pointed ears. Plain neutral background or transparent background. Do not redesign the character, add new ornaments, change her age, or change her hair color. No frame, text, or logo.
```

### L03 · 同一身份派生外交表情（可后做）

```text
Edit only the facial expression and a small amount of hand gesture in the supplied character illustration. Preserve the same adult identity, exact costume, hair, circlet, body proportions, camera framing, lighting, approved anime oil-painted facial planes and brushwork, and transparent background. Expression: [a restrained pleased smile / cool diplomatic displeasure / firm wartime resolve]. Produce one version only. No new scenery or accessories; do not change the hairstyle, age, pose scale, or hair color.
```

方括号一次选一个。中性图先完成即可，表情组不阻塞首版规则。

## 2. 群星圣殿：统一设计约束

**原著锚点**：浮空城市/要塞、古代合金底座、反重力引擎、浅蓝/淡白动力光环、顶部城市建筑、可升降通信天线、尾部静谧花园。**下列平台形状、比例、建筑数量和发射器位置属于mod设计**，并非原著尺寸图。

统一候选：横向宽阔、略拉长的圆角六边形平台，长宽约1.6:1；平台体本身厚度约全宽0.18，中央建筑至全舰最高处约全宽0.5。中央一座主要宫殿，四座较矮辅塔；尾部一个花园模块；下方六个相同反重力引擎。比例只为模型构图统一，后续可改一次并同步所有视图。

可读性优先：远看是“托着一座银白城市的机器”，顶部建筑、舰体厚度、下方动力装置三层清楚；避免长成普通圆碟UFO、带推进尾焰的太空巡洋舰或一块天然浮空土岛。

### F00 · Tripo Text-to-3D短描述备选

```text
An ancient elven flying fortress carrying a small silver-white palace city on a broad elongated beveled platform. A substantial silver-alloy hull with a complete armored underside, one central palace, four lower towers, a rear garden module, and six recessed circular anti-gravity engines. Clear solid volumes, simplified architectural details, ivory metal and muted green accents. One compact rigid vehicle, no terrain, no rock island, no people, no transparent shields, no fire, no smoke, no text. Designed as a readable real-time strategy game unit.
```

### F01 · 整体概念图／整模尝试

这是选择设计用的干净资产图，不是森林中的电影海报。若整模熔成一团，立即回F02分件，不继续往同一糊模型上加细节。

```text
Create a clean three-dimensional game-asset concept of the Star Temple, an ancient elven flying fortress that carries a small palace city. The fortress has a broad, elongated rounded-hexagonal silver-alloy platform, about 1.6 times as long as it is wide. It is an engineered vehicle, with a substantial armored underside and three clearly readable layers: hull, terraced city deck, and palace towers.

One dominant central palace rises from the deck, accompanied by four lower towers and a small rear garden module. Use ivory-white metal, platinum trim, muted forest-green roof accents, broad stepped terraces, and a few large architectural ribs. Beneath the hull are six recessed circular anti-gravity engine housings. Their pale blue inserts are visible as solid material panels, without luminous fog. Add a few thick retractable communication masts and integrated arcane weapon housings. Make all thin features thick enough to survive a game-resolution mesh. The bottom must be physically complete and consistent with the top.

Show the entire asset in an elevated front three-quarter view, looking down roughly 25 degrees, on a plain light-gray background. Neutral even lighting, modest contact shading, low perspective distortion, centered with generous margins. Crisp separation between major masses. One object only. No landscape, floating rocks, sky, clouds, ocean, ground pedestal, people, labels, diagram arrows, exploded parts, motion blur, shields, smoke, or volumetric glow.
```

如果选整模，Tripo完成后检查顶部建筑是否和甲板错误粘连、底面是否塌陷、镜像左右是否一致。**一张好概念图不等于已得到可进Civ6的模型。**

### F02 · 主壳体／平台（推荐先做）

```text
Create one isolated hard-surface hull for an ancient elven flying fortress. This is the platform only, without the city or towers. A broad elongated rounded-hexagonal plan, length approximately 1.6 times width, a thick beveled armored rim, a flat upper assembly deck, and a complete gently tapered mechanical underside. The hull is silver-white alloy with a few large platinum ribs and broad muted green inlays. Use clear solid surfaces and medium-scale panel divisions, not thousands of tiny greebles.

Provide a large unobstructed mounting area on top for a palace city. The underside has six evenly spaced shallow circular mounting recesses for identical anti-gravity engines; do not add flame or transparent effects. Keep the rear end broad enough to attach a detachable garden module. The perimeter is solid and sturdy, without railings, thin cables, hanging chains, exposed pipes, or floating rings.

Show the entire single hull in a clean elevated front three-quarter view, plain light-gray background, neutral studio lighting, consistent low perspective, centered with margins. No buildings, people, scenery, text, labels, weapons, flames, smoke, or glow.
```

这是最小外部模型：有这个底盘，顶部可以在Blender里用现成/简单建筑补齐。反重力槽位若总生成错数量，允许底盘不留槽，改由Blender布置六个引擎；这属于构件修改，不削玩法。

### F03 · 中央宫殿建筑组

```text
Create one compact ancient elven palace superstructure as an isolated modular game asset, intended to sit on a flying fortress deck. One central ivory-white tower and four shorter supporting towers connected by broad solid terraces. Elegant curved architectural ribs, platinum trim, restrained muted green roof panels, large windows indicated mostly by texture and shallow recesses. A ceremonial palace with a technological core, rather than a medieval stone castle. Keep the overall silhouette broad and stable, with sturdy spires and a flat hidden mounting base. No terrain and no hull underneath.

Clean three-dimensional asset reference, whole object fully visible, elevated front three-quarter view, plain light-gray background, neutral lighting. Simplify small balconies and ornament into readable solid masses. No fine railings, thin bridges, glass transparency, loose floating parts, trees, people, labels, smoke, or glowing haze.
```

如果图生模型仍不理想，只生成“一座主塔”，辅塔在Blender按同一造型缩放复制。无需一次生成一整套城市。

### F04 · 单个反重力引擎舱

```text
Create one isolated anti-gravity engine pod for the underside of an ancient silver-alloy elven flying fortress. A sturdy shallow circular housing, a wide rim, three thick structural braces, a solid pale-blue central insert, and a flat mounting surface on the back. The shape should be easy to duplicate six times and attach to a hull. Ivory and platinum metal with modest panel divisions. No rocket nozzle, combustion exhaust, flame, or moving mechanical blades.

Show the complete part in a three-quarter view that reveals the circular face and its depth, plain light-gray background, neutral studio lighting. Clean solid geometry, no beam, aura, volumetric light, particles, cables, text, labels, or extra copies.
```

真正光效之后在材质/VFX阶段处理，别让Tripo把一团蓝光当实体几何。引擎重复件应共享同一网格/材质。

### F05 · 尾部静谧花园模块

```text
Create an isolated detachable garden module from an ancient elven flying city. A compact elongated oval platform with an armored ivory-silver underside, one graceful low pavilion, broad garden beds, and a few simple planted shapes. The module is a self-contained escape section of a large palace fortress, with a clearly defined solid docking surface at one end. It should look like architecture carried by a small engineered vessel, not a natural floating island. Platinum framing, muted greens, restrained pale-blue inset panels.

Whole object visible in an elevated three-quarter view, plain light-gray background, neutral lighting, compact readable masses and a flat hidden mounting interface. No lake, water, terrain, people, detailed foliage cards, transparent glass dome, smoke, rocket fire, glowing aura, text, or labels.
```

花园植被首轮可以用Blender简化块/游戏构件补；不要求图生模型生成每片叶子。项目首版仍能只用2D完成图，不必等待此模块实物。

### F06 · 一个侧舷奥术发射器（可选）

```text
Create one compact arcane energy emitter integrated into a silver-white armored housing, for the side of an ancient elven flying fortress. A solid rectangular mounting block with beveled corners, a short thick forward emitter, three broad focusing ribs, and a pale-blue crystal panel. Ivory-silver alloy with modest platinum trim. The part is a rigid modular prop that can be duplicated around a ship hull. Its back has a flat mounting face.

Isolated clean game-asset reference, full part in three-quarter view, light-gray background, neutral lighting. No long gun barrel, thin rings, loose parts, beam, projectile, energy cloud, smoke, labels, text, or decorative pedestal.
```

武器发射点和攻击效果由导入后配置决定，Tripo不必生成可动炮管或射击动画。

## 3. V01 · 同一设计的多视图补图

**先选定一个版本，再引用它生成其它角度。** 不用四段独立文字分别抽四张“差不多的船”；否则底盘、建筑和引擎位置会彼此矛盾。

每次给出图AI同一张选定参考，再用下面一段，最后一句只选一个视角：

```text
Use the supplied asset as the exact same object, with the same hull outline, proportions, central tower, four smaller towers, rear garden attachment, engine positions, colors, and materials. Change only the camera. Do not redesign, add, remove, mirror, or reposition components. Plain light-gray background, neutral lighting, same subject scale and generous margins. Render only one view in this image, without captions or a multi-panel layout.

Camera: [direct front elevation / left side elevation / rear three-quarter view / low underside three-quarter view].
```

对F02裸底盘使用时删去不存在的塔/花园描述，保持“同一底盘”的条件。底面可见性很关键，但模型生成器可接收视角数量以实际界面为准；官方当前多视图上限为4，不同时上传一张整舰和一张裸底盘混成同一对象。[Tripo多视图要求](https://www.tripo3d.ai/product-doc/model-generation/multi-view-to-3d)

## 4. 所有堡垒部件的负向约束

```text
Avoid a cinematic environment, photogrammetry of a landscape, floating rocks, cliffs, soil, waterfalls, a medieval stone castle, a flat featureless UFO saucer, an airplane fuselage, a long naval battleship, giant rocket exhausts, sprawling city blocks, hundreds of tiny towers, fine railings, thin cables, detached orbiting rings, volumetric light, motion blur, transparent shields, baked directional shadows, text, labels, watermarks, and multiple alternative designs in the same image.
```

## 5. Tripo交付与Blender交接

导出优先保留带贴图的**GLB**作为完整交接，也可同时导出**FBX＋贴图文件夹**作为编辑备份；需要保留四边面时优先检查FBX。Tripo官方列有这两种格式和材质携带选项。[官方导出说明](https://www.tripo3d.ai/product-doc/export-and-integration/export-dcc)

每个选定结果保留：输入图、Tripo原始高模、减面版、BaseColor/Normal/Roughness/Metallic等实际导出的贴图、生成参数与版本。材质名/部件名用ASCII；不要只给一张渲染截图或只有STL。

本项目首轮预算是**工程目标，不是Civ6硬上限**：全舰LOD0约12k–20k三角、LOD1约5k–8k、LOD2约1k–2k；先2–3个主要材质、主色图2K，实际入局再按宿主模型调整。不要为追求数字把主轮廓减坏，也不要把Tripo的“面数”直接当导出后三角数。

最先验收的是**裸底盘模型能否走完Blender→Civ6资产→游戏**；确认后再做昂贵的完整城市。完整资产链、宿主骨架和CivNexus6版本兼容问题见[制作路线](art-production-plan.md)。
