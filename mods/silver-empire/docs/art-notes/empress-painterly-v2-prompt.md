# 贝尔塞提娅 · 二次元油画厚涂试作 v2

2026-10-27。用户否决上一轮偏写实的示例，改以人物原图中的玛蒂尔达、赫蒂作为主要画风参考，罗塞塔作为材质辅助。采用内置image_gen，透明背景；输出为新的女皇设计候选，尚未得到用户选定。

参考输入顺序：

1. `C:/Users/xegna/Documents/Workspace/Civ6 modding/黎明之剑-素材/人物/玛蒂尔达·奥古斯都.jpg`
2. `C:/Users/xegna/Documents/Workspace/Civ6 modding/黎明之剑-素材/人物/赫蒂·塞西尔.jpeg`
3. `C:/Users/xegna/Documents/Workspace/Civ6 modding/黎明之剑-素材/人物/罗塞塔·奥古斯都大帝.jpg`

三图均为画法/材质参考，未上传用户否决的女皇图作为身份或画风输入。

## 输出

[belsetia-anime-oil-v2.png](portraits/belsetia-anime-oil-v2.png)，1024×1536，RGBA PNG。采用内置image_gen，已将输出原样复制入项目，保留生成器原文件。Alpha范围0–254；有透明度，不据此宣称已完成游戏用抠图/边缘验收。尚未作为正式领袖纹理使用。

## 实际生成提示词

```text
Use case: stylized-concept.
Asset: one exquisite full-body 2D character illustration for a Civilization VI mod, on a genuinely transparent background.

REFERENCES: Image 1 (Matilda) is the PRIMARY painting and character-stylization reference. Image 2 (Hettie) is a SECONDARY reference for the beautiful illustrated face, eyes, hair rendering and polished painted cloth. Image 3 (Rosetta) supports the refined costume surfaces and regal presence. Match these supplied illustrations closely in their 2D anime-painterly visual language. Create a new female character, not a copy of any of their identities, hair colors, clothes, props or background.

核心画风：精致的二次元油画厚涂角色立绘。脸必须是参考图那样经过二次元美化的成年女性：细长漂亮的眼型，精心描绘的睫毛和眼睑，小而简练的鼻梁与鼻尖，纤巧柔和的嘴唇，精致利落的下颌。眼睛略有二次元表现力但不是幼女大眼。脸部用干净细腻的色块、薄透肤色和少量漂亮的笔触塑造，避免真人面孔的长鼻子、深眼窝、照片式皮肤。五官的简化程度和参考图玛蒂尔达、赫蒂保持一致。头发由流动的大组发束与纤细发丝结合；服装用油画式厚涂的冷暖色块和锐利高光塑形，金属、织物与刺绣精修，整体仍明确是一张二次元商业奇幻插画。

SUBJECT: Belsetia Morningstar, adult Empress of the Silver Elves. An elegant adult elven woman, visually in her late twenties, with poised authority and a subtle knowing warmth. Long flowing pale-golden hair, delicate pointed ears, a slender finely worked platinum circlet and platinum irises with tiny golden glints. A beautiful distinct elven face, attentive gaze toward the viewer, composed slight smile.

COSTUME: ivory-white and deep forest-green formal elven court dress, a fitted elegant bodice, graceful layered long skirt, flowing sleeves, exquisite platinum leaf-and-branch filigree, small star details, a few pale-green gemstones. Refined purposeful design with broad quiet silk panels balanced against selected dense ornamental borders; rich but coherent, not random jewelry everywhere. An imperial elven court silhouette, graceful and dignified. Subtle movement in hair and hanging fabric.

COMPOSITION: vertical 2:3 portrait, full body from complete circlet to complete hem within frame, generous small margins. Standing in a graceful slight three-quarter turn with an elegant asymmetrical silhouette; one relaxed hand extended slightly in diplomatic greeting and the other resting near the waist. Both hands beautifully drawn with five natural fingers each. Face large enough to read, strong illustration focal point in face and upper torso.
LIGHT: luminous warm highlights on golden hair and ivory silk, rich cool teal-green shadows, fine platinum glints, painterly directional lighting with beautifully controlled edges. Keep face clear. Rich saturated greens and luminous ivory, not muddy brown or sepia.

OUTPUT: one isolated character only, true transparent alpha background. No floor, scenery, throne, frame, typography, logos, signature or watermark.
AVOID: photographic or live-action face, Western academic oil portrait, generic realistic fantasy queen, muddy antique portrait texture, plastic CGI render, flat cel animation, child/chibi, enormous eyes, white/silver hair, male facial features, beard, weapons, goblet, dark architectural background.
```
