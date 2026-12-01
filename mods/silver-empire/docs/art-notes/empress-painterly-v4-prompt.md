# 贝尔塞提娅 · 脸部厚涂 v4

**后续状态（2026-10-28）：用户已认可此版，作为当前女皇母图继续派生头像与其它图像。** 下文保留生成当时的过程记录；不是要求继续等待一次相同确认。

2026-10-28。用户指出v3脸部仍过于精修，本轮使用内置image_gen分两次编辑：先出头肩画法试稿，再把该试稿作为脸部/笔触参考重画全身。两张输出均原样保存，未执行代码改图或替换正式游戏纹理。

- [头肩试稿](../../../../../TSODSilverEmpire/art/portraits/belsetia-anime-oil-v4-face-study.png)：用于观察额头、眼窝、鼻梁和颧骨的厚涂。
- [v4全身候选](../../../../../TSODSilverEmpire/art/portraits/belsetia-anime-oil-v4.png)：v3提供服装/构图，头肩试稿提供脸部与笔触。
- 原有v2/v3保留；用户尚未选定v4。观察到脸部改为更明显的桃色/冷灰块面，衣料与发束保留方向性笔触。眼瞳色、边缘透明度和实机美术尚未验收。

## 第一次实际提示词：头肩画法试稿

```text
Use case: style-transfer.
Create a HEAD-AND-SHOULDERS PAINTING STUDY of the adult golden-haired elven empress in the supplied image. The purpose is specifically to repaint her FACE in much bolder, genuinely painterly oil strokes. Frame from complete circlet to upper chest so the face is large enough to see the individual paint marks. Keep her recognizable identity, head angle, expression, pointed ears, pale-golden hair, platinum leaf circlet and ivory/green costume.

本次必须重画脸，不能保留原图的光滑精修脸再只给衣服加纹理。把这张当作角色设定，整张以画家的笔重新组织。
脸部是明显的二次元造型加油画厚涂：五官仍优雅、成年、漂亮；但脸的表面由可以看清楚的大笔触构成。用带颜料的平头笔画出额头、颧骨、鼻梁、下颌，亮部为奶油色/桃色厚涂，暗部为克制的灰紫/青灰块面，局部赭红呼应。鼻梁一两笔亮色，鼻底一块暗色，嘴唇两三笔；眼窝与上眼睑归成干净的深色形状。眼睛保留神态，但不刻画每一根睫毛、虹膜花纹、泪膜或反光珠。脸侧与鬓发有自然虚实、断开的轮廓。脸和额头也必须保留明显刷痕与色块，不能又变成光滑的美容海报。不要把厚涂画成皱纹、脏脸或伤疤。
Hair is painted in several broad golden masses with loaded brush sweeps. Jewelry is simplified into a few confident pale-metal marks. Fabric uses broad painted folds. Work alla prima, opaque pigment, bristle drag, broken color, overlapping directional strokes, decisive warm/cool value planes. Selective sharp accents at eyes, nostrils and lip line; the rest is economical and visibly hand-painted. Beautiful stylized anime facial design, painterly concept-art finish, intentionally less resolved than a polished game splash illustration. Avoid photoreal anatomy, western academic portrait face, plastic CGI, smooth blended airbrush skin, intricate micro-detail, uniform canvas/noise filters.
The difference from the reference must be OBVIOUS ON THE FACE even at thumbnail size. One character, no text, no border, no signatures. Transparent background.
```

## 第二次实际提示词：全身编辑

```text
Use case: style-transfer, full-body oil-painted anime character.
Image 1: COMPOSITION AND COSTUME reference only. Preserve the empress's complete full-body pose, hands, proportions, long flowing pale-gold hair, ivory/deep-green gown, platinum leaf circlet and overall silhouette.
Image 2: PRIMARY FACE AND PAINTING reference. Use its identifiable anime elven face and OBVIOUS oil brushwork on the face and skin. This reference overrides Image 1's smooth airbrushed facial rendering.

Repaint the full-body illustration from Image 1 using the face and painting language of Image 2. This must be a major painterly change, especially on the face. Full body from the complete top of the circlet to the bottom hem, entirely within a vertical 2:3 image with small clear margins. Same welcoming hand gesture and composed adult expression. True transparent background.

脸部必须像第二张那样有显眼的厚涂笔触，但进一步简化细节：额头一组大奶油色笔触、鼻梁一两笔亮色、眼窝一组灰紫暗色、颧骨两三块桃色与冷灰色，嘴唇用两三笔不透明颜色，不画湿润玻璃唇。精灵的二次元眼型仍漂亮而有神，但不逐根描睫毛，不画细密虹膜花纹；鬓发与脸颊有少量断开的边缘。即使全身缩略图里也能看出脸部的冷暖笔触和色块，绝不能重新画回平滑精修皮肤。额头、脸颊、脖子、肩膀、手部都由实际方向性笔触构成，不是只把刷痕放到头发和裙子。
Use loaded flat-brush strokes, opaque pigment, broken warm/cool planes, bristle drag and selective impasto highlights. Keep the face elegantly stylized, recognizable and adult; the paint marks must not resemble wrinkles, dirt or scars. Hair and cloth are painted with broader masses than Image 1. Group ornaments into selective pale-metal accents instead of dozens of sparkling micro-details. Preserve selected leaf borders, while allowing shadow details to merge. Quiet matte fabric, fewer sharp glossy highlights, some lost edges around the sleeves and lower dress. Painterly 2D character art, not photo or CGI. No noise/canvas filter overlay, no uniform scratches, no new background, text, signatures or watermark.
The face must retain the BROKEN COLOR AND VISIBLE LOADED BRUSHWORK of Image 2; do not paste Image 1's smooth face back onto a textured gown.
```
