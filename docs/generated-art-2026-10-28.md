# 白银帝国 · 第一批生成素材

2026-10-28。用户已认可女皇v4，并授权继续生成。采用**内置image_gen**完成下列六张源图；全部原样保存到本项目，旧稿保留。新生成的头像/圣殿设计仍是候选，不自动视为用户已逐项选定。

后续进度：用户的Tripo底盘网格已恢复并保存为项目内Blender工程与GLB，实际4,405 tris；其它部件仍只有本批参考图。详见[3D交接](handoff-star-temple-modeling.md)。

## 当前女皇母图

[全身v4](../art/portraits/belsetia-anime-oil-v4.png)是当前认可母图；[头肩厚涂试稿](../art/portraits/belsetia-anime-oil-v4-face-study.png)辅助约束脸部画法。后续表情和头像沿用同一身份、白绿服装及脸部厚涂块面，不回到v2/v3的光滑精修脸。

## 本批六张

| ID | 原图 | 实际像素 | 用途 | 实际提示词 |
|---|---|---|---|---|
| L02 / A03 | [女皇头像母图](../art/portraits/belsetia-icon-source-v1.png) | 1254×1254 RGBA | 同一女皇的头肩头像源图；后续再做圆形版式与8种尺寸 | [L02](../art/batch-01/L02-avatar-prompt.txt) |
| F01 / A08 | [群星圣殿整体](../art/star-temple/star-temple-concept-v1.png) | 1536×1024 RGB | 确定整体轮廓、配色、甲板/主殿/花园/引擎关系 | [F01](../art/batch-01/F01-temple-prompt.txt) |
| F02 | [裸平台壳体](../art/star-temple/star-temple-hull-v1.png) | 1536×1024 RGB | 优先送Tripo测试的单独底盘，顶面留安装区域 | [F02](../art/batch-01/F02-hull-prompt.txt) |
| F03 | [主殿建筑组](../art/star-temple/star-temple-palace-v1.png) | 1536×1024 RGB | 独立上层建筑；后续安装到壳体上 | [F03](../art/batch-01/F03-palace-prompt.txt) |
| F04 | [单个反重力引擎](../art/star-temple/star-temple-engine-v1.png) | 1536×1024 RGB | 只生成一件，后续在Blender复制布置 | [F04](../art/batch-01/F04-engine-prompt.txt) |
| F05 / A14 | [静谧花园模块](../art/star-temple/serenity-garden-module-v1.png) | 1536×1024 RGB | 独立尾部花园概念/图生模型参考；也可派生城市条目插图 | [F05](../art/batch-01/F05-garden-prompt.txt) |

尺寸、RGBA透明范围、输入图、生成器原文件路径和SHA-256在[manifest.json](../art/batch-01/manifest.json)。复制入项目的六张PNG与生成器原文件逐字节一致；没有通过代码滤镜重画或自动抠图。

## 圣殿设计关系与建模交接

F01为本次原创mod视觉候选：银白厚平台、深绿嵌板、中央主殿与辅塔、尾部低花园、下方圆形反重力引擎。浮空城市与反重力等是原著锚点；**具体轮廓、建筑比例、表面纹样和接口属于mod设计**，不作为原作官方设定图。没有把森林中的尘世黎明号原画当作可测量的圣殿三视图。

F02–F05均以F01为输入参考派生，保持共同设计语言。生成器仍会补足原图遮挡的底面/接口，各部件的尺寸和连接面需要在Blender统一；目前不是已验证的严密装配图。尖顶、树木和凹槽应在网格阶段简化，叶片不需要逐片保留。

建议先用F02作为一个独立图生模型任务，检查底盘的完整顶面、底面与尺度，再逐个处理F03/F04/F05。**不要把整舰、裸壳体、主殿、引擎同时上传成同一个对象的多视图**；它们是不同对象。若后续补角度，每次仅围绕同一个选定部件，并核对轮廓一致性。当前没有验证多视图几何一致性。

建筑参考使用浅灰背景、清楚结构和克制阴影，服务于建模；女皇保持用户已确认的二次元油画厚涂。正式单位肖像、历史时刻或加载插画可以在结构选定后另做绘画版，避免把工程参考误当最终界面插画。

## 接下来仍需处理

- 头像的圆形版式、8种尺寸、DDS/TEX/XLP/图标登记；现图顶端接近边界，排版时需核对冠饰留白。
- Tripo生成实际网格，以及Blender清理、缩放、接口、材质、LOD、Civ6资产转换和实机显示。
- 白银旗徽高清源图、先祖林地/监视塔/项目等图标、背景版式与女皇表情。此批没有冒充已完成这些项目。

当前只有源图与设计参考；尚未生成Tripo模型、安装模型插件或改动正式游戏纹理。完整素材台账见[assets-needed.md](assets-needed.md)。

每件面数、Tripo开关、UV/贴图/骨架与LOD的推荐参数见[model-specs.md](model-specs.md)。
