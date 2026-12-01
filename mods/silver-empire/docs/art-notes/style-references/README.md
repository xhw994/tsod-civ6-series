# 女皇立绘画风参考包

2026-10-27。用户指定以现有高文、罗塞塔立绘为女皇画风参考。这里保存可直接上传到出图工具的PNG；不是新生成的女皇图，也不作为白银发布素材。

| 图片 | 用途 | 尺寸与格式 | 本机源纹理 |
|---|---|---|---|
| [gawain-neutral.png](../../../../../../TSODSilverEmpire/art/style-references/gawain-neutral.png) | 脸部块面、发束、金属反光、轮廓 | 731×1461，RGBA PNG | `$TSOD_WORKSPACE/TSODCecilEmpire/src/Textures/LEADER_TSOD_GAWAIN_CECIL_NEUTRAL.dds` |
| [rosetta-neutral.png](../../../../../../TSODSilverEmpire/art/style-references/rosetta-neutral.png) | 成年统治者气质、织物、刺绣、光照层次 | 731×1461，RGBA PNG | `$TSOD_WORKSPACE/TSODTyphonEmpire/src/Textures/LEADER_TSOD_ROSETTA_AUGUSTUS_NEUTRAL.dds` |

处理方式：Pillow读取本机DDS，解码至RGBA后保存PNG；没有缩放、裁切、补画、改色或移除背景。PNG像素应与源DDS解码后的RGBA像素逐字节相同；这不代表恢复了DDS压缩前的原始画质。源纹理保持原样。

两张均作为**风格参考**，不要作为女皇的身份参考。女皇的金发、白金饰环、白金瞳和成年女性身份按原著；白绿外交服为mod设计。不要继承参考中的男性面孔、胡须、铠甲、剑、酒杯或背景。罗塞塔图带建筑背景，高文图存在人物裁切；女皇需要另行生成完整全身透明图。

直接上传这两张，再复制[art-prompts.md的L01](../../../../../../TSODSilverEmpire/docs-backup-20261128-175113/art-prompts.md#l01--成年女皇中性立绘直接给出图ai)。选定女皇母图后，头像和表情以该母图保持同一身份。

原图作者/许可仍随既有素材记录核对；DDS文件本身不能证明作者身份或使用许可。这里没有增加作者或授权归属判断。
