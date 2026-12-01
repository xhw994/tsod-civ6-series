# 白银帝国（TSODSilverEmpire）Round 3 视觉与 3D 总览验收

> [!NOTE]
> 主浏览器 **Microsoft Edge（`--autoConnect` + 默认 User Data）** MCP 通道已完整跑通 **Tripo Studio (H3.5 Preview)**、**NovelAI (V5 Full + Precise Reference)** 与 **Gemini Web (Pro 生图)** 全链路。本页汇总全部最新产出，待您拍板后进入 Blender 减面/死亡动画/图标渲染与 `claw` 同步。

---

## 1. 群星圣殿（方案 B `alt-winged`）Tripo H3.5 4K PBR 3D 母模

- **源文件**：[star-temple-B-winged-tripo-h35-4k.glb](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/models/star-temple/redesign-v02/star-temple-B-winged-tripo-h35-4k.glb)（156.8 MB，4,932,608 三角面，含 4096×4096 `basecolor` / `normal` / `rm` 三张 PBR 贴图，已开启 `Remove Lighting` 去除烘焙阴影）
- **实测亮点**：
  - 顶视左右对称性极佳，菱形利刃舰首、同心广场、双翼羽饰副塔、中央星瞳浑天仪 + 四主尖塔、舰尾新月形静谧花园凉亭全部精准还原；
  - 底部自带 **3 个对称凹陷反重力符文环 + 侧舷青色符文带 + 深色装甲龙骨**。
- **下一步（待确认母模后执行）**：在 Blender 中按 `HOVER=165 / length=420` 标准化，减面烘焙 LOD0（~14–18k tris）/ LOD1 / LOD2，提亮金色饰条并补青色自发光遮罩，对比修复死亡动画（重绑 GDR 下落骨骼 vs 自研无爆炸倾斜坠落动画），并重新渲染新版 `群星圣殿单位图标.png` 与 `群星圣殿肖像.png`。

![群星圣殿 Tripo H3.5 4K 母模四视图](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/r3_board1_star_temple_3d.jpg)

---

## 2. 贝尔塞提娅女皇立绘重制（NovelAI V5 Full 精准仿塞西尔官方厚涂风）

- **方案**：在 NovelAI `V5 Full` 中使用 **Precise Reference → `Style` 模式**，直接锚定官方认证的《黎明之剑》塞西尔画师厚涂油画风格（`赫蒂·塞西尔` / `高文`），去掉旧版 `artist:wlop` 与堆砌繁复镂空首饰的 AI 味，保留原著锚点：**淡金色长发、精美白金饰环、白金色眼瞳微光、平静深邃清冷目光、纯白礼服 + 墨绿绒袍 + 暗橄榄炭黑厚涂底**。
- **存档目录**：`TSODSilverEmpire/art/portraits/nai-redesign/`（共 5 版，仅消耗 155 Anlas，当前余额 1633 Anlas）

![贝尔塞提娅 5 版候选 vs 官方塞西尔参考与旧版对比](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/r3_board2_belsetia_nai.jpg)

````carousel
![NAI v4：全身持杖・强明暗逆光版（推荐全身 A）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/belsetia_nai_v4_hettie_full_dramatic.png)
<!-- slide -->
![NAI v5：全身无杖・掌心微光版（推荐全身 B，最贴原著）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/belsetia_nai_v5_hettie_full_nostaff.png)
<!-- slide -->
![NAI v3：3/4 膝上持杖版（最接近赫蒂构图，外交界面面部读度最高）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/belsetia_nai_v3_hettie_3quarter.png)
<!-- slide -->
![NAI v2：全身古典沉静版（端庄内敛）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/belsetia_nai_v2_hettie_full.png)
````

| 版本 | 构图 / 道具 | 核心特点 | 文件 |
| :--- | :--- | :--- | :--- |
| **v4（推荐）** | 全身站立 / 银金精灵权杖 | 明暗轮廓光最强、脚底橄榄油画扫刷与高文如出一辙、V 褶帝国白裙极度端庄 | [belsetia_nai_v4_hettie_full_dramatic.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/nai-redesign/belsetia_nai_v4_hettie_full_dramatic.png) |
| **v5（推荐）** | 全身站立 / 无权杖（掌心微光） | 无原著未提及的权杖，飘逸墨绿披风 + 双叶银金扣 + 淡金绿微光，手部自然 | [belsetia_nai_v5_hettie_full_nostaff.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/nai-redesign/belsetia_nai_v5_hettie_full_nostaff.png) |
| **v3（推荐 3/4）** | 3/4 膝上 / 斜持权杖 | 最贴近赫蒂官方半身/3/4 构图，白金眼瞳与清冷神情在游戏内读度最高 | [belsetia_nai_v3_hettie_3quarter.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/nai-redesign/belsetia_nai_v3_hettie_3quarter.png) |
| **v2** | 全身站立 / 竖持权杖 | 整体更静谧内敛，大面积白裙垂坠感极佳 | [belsetia_nai_v2_hettie_full.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/nai-redesign/belsetia_nai_v2_hettie_full.png) |
| **v1（基准）** | 全身站立（仅高文参考） | 笔触 100% 匹配高文，但受男性参考影响面型偏长且侧视（已被 v2–v5 迭代超越） | [belsetia_nai_v1_gawain_full.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/nai-redesign/belsetia_nai_v1_gawain_full.png) |

---

## 3. 誓约石环（Oath Ring）世界奇观升级概念图

> [!IMPORTANT]
> 按约定先出概念图讨论，**暂未修改 `oath_ring_model.py`**。

- **5 项升级全落位**：① 多层同心大理石阶梯圣殿基座 + 外环碧水渠；② 12 根加高凹槽白石柱 + 鎏金叶尖顶 + 环梁自然垂挂常春藤（呼应原著插图）+ 外围高耸万国旗帜；③ 水池内圈弧形雕花石质议事桌与发光翠玉投票符文；④ 水池中央阶梯圣台上的誓约符文基座 + 翠绿灵树徽印；⑤ 前方宏伟精灵拱门入口 + 双鎏金翠火石灯柱 + 礼仪大台阶。
- **原图**：[oath-ring-concept-v1.jpg](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/oath-ring/redesign-v02/oath-ring-concept-v1.jpg)

![誓约石环当前 3D 白模 vs 升级概念图 v1](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/r3_board3_oath_ring_concept.jpg)

---

## 4. 全彩场景原画与 TSOD 官方历史时刻滤镜实测（⑯ / ⑱ / ⑬）

### 4.1 ⑯ 群星圣殿 & ⑱ 群星的落幕（全彩原画 + 官方 `sketch_gray + MOMENT_RAMP + PSD` 滤镜）

- **⑯ 群星圣殿**：彻底根治此前卡通比例问题！严格匹配 `B-alt-winged` 造型，数公里级浮空要塞高悬于无垠云海与遥远深绿原始林海之上，下方仅点缀微粒级护卫飞艇与远空飞鸟，恢弘感拉满。
  - 原画：[16_star_temple_fullcolor.jpg](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/scenes/16_star_temple_fullcolor.jpg)
- **⑱ 群星的落幕**（兼静谧花园相关事件源图）：烈焰浓烟缠身的 `B-alt-winged` 群星圣殿斜向俯冲撞碎巨型青金能量护盾穹顶，前景山脊背影成排的白银精灵战士高举充能符文剑准备最后冲锋。
  - 原画：[18_fall_of_stars_fullcolor.jpg](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/scenes/18_fall_of_stars_fullcolor.jpg)

![⑯ 群星圣殿与 ⑱ 群星的落幕：全彩原画 vs TSOD 官方历史时刻滤镜效果](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/r3_board4_scenes_moments.jpg)

### 4.2 ⑬ 载入画面背景（黎明精灵王城 + 群星圣殿）

- 严格对齐 `外交场景背景.png` 的晴朗晨曦象牙白 / 鎏金 / 翠绿碧水色调；左侧为河谷上方高耸的白石肋拱精灵王庭与石桥，右上云霞间悬停新版 `B-alt-winged` 群星圣殿，中下方留出通透薄雾河谷以便叠加游戏 UI 与领袖立绘。
- 原图（16:9）：[13_loading_bg_16x9.jpg](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/scenes/13_loading_bg_16x9.jpg) ｜ 2:1 预览裁切（`2048×1024`）：[13_loading_bg_2048x1024.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/scenes/13_loading_bg_2048x1024.png)
  - *注：当前 2:1 居中裁切时左侧最高尖塔顶刚好贴边，若定稿我们可微调裁切框向上偏 35–45px 或保留完整 16:9 供裁切。*

![⑬ 载入画面背景 2048x1024 预览](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/13_loading_bg_2048x1024.png)
