# 贝尔塞提娅 · 减饰与油画笔触 v3

2026-10-28。用户认可v2方向，要求减少AI式过度精致，增强油画感。本次使用内置image_gen对v2进行风格编辑，保留同一角色脸部、服装配色、构图和外交手势；原图另存，不覆盖。

- 输入：[v2](../../../../../TSODSilverEmpire/art/portraits/belsetia-anime-oil-v2.png)。本次只有这张编辑目标，没有重新混入其它人物身份。
- 输出：[v3](../../../../../TSODSilverEmpire/art/portraits/belsetia-anime-oil-v3.png)。生成器结果原样保存；尚待用户选择，不替换游戏正式纹理。
- 观察：零碎链饰/小星饰减少，发束归为更大块面，裙装高光减少，衣料与发束增加可见笔触；保持二次元脸部。没有叠加噪点滤镜或通过代码改图。

## 实际编辑提示词

```text
Use case: style-transfer. Edit the supplied elven empress illustration into a more confidently hand-painted anime oil-painting style.

KEEP: the same adult female character and recognizable anime facial identity, face angle and expression, pale-golden hair, pointed ears, platinum leaf circlet, ivory-white/deep forest-green gown, full-body framing, body proportions, exact welcoming hand pose, and flowing silhouette. Preserve the subject's current transparency. This is a rendering and detail-density revision of the same illustration, not a new character design.

CHANGE THE PAINTING:
Reduce the over-polished, uniformly elaborate AI finish. Simplify about half of the tiny repeated filigree, dangling chains, little stars, jewel highlights and hair flyaways. Retain the main elegant leaf ornaments, circlet, costume structure and broad ornamental borders; let larger areas of fabric breathe.
Paint hair as coherent flowing masses with visible confident brush strokes and only a few carefully chosen fine strands. Build the white and green fabric from broad interlocking warm/cool painted planes; make the cloth more matte and substantial, with fewer tiny glossy creases. Use visible oil-paint-style bristle marks following the forms, broken-color transitions, dry-brush edge accents and selective impasto highlights. Vary edges: crisp around the face and hands, looser and occasionally lost around the hair tips, sleeves and lower gown. Group shadow shapes; allow the small ornament to merge into shadow instead of rendering every detail at equal sharpness. Use quieter platinum reflections and fewer sparkle points.

Keep the refined TWO-DIMENSIONAL ANIME face: elegant stylized eyes, simplified small nose and lips, mature composed beauty. Give skin a few delicate painted color planes instead of glossy airbrush smoothing. Maintain the original luminous golden/ivory and deep green palette, without sepia or muddy gray wash. The whole character should feel painted by a skilled illustrator making deliberate choices about where to finish and where to leave expressive strokes. Increase painterliness substantially, not merely a subtle texture overlay.

Avoid: changing identity or pose, realistic Western oil-portrait facial anatomy, photographic skin, flat cel shading, heavy cartoon outlines, plastic CGI, adding extra ornaments, uniformly razor-sharp micro-detail, glitter everywhere, a canvas/noise filter over an otherwise unchanged render. Preserve the original aspect ratio and complete full-body composition. No text, signature, watermark, scenery or floor. Transparent background.
```
