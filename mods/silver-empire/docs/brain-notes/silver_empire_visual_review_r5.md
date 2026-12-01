# 白银帝国（TSODSilverEmpire）Round 5 精准返修验收报告

> [!IMPORTANT]
> 本轮由两位并行 Hydrogen 子代理分别完成 **3D 硬表面几何手术（Pass 1）** 与 **原图定向精修（誓约石环 v3 + 贝尔塞提娅原图厚涂二次元重绘 R5）**，全部对比图均已采用 `/C:/...` 规范路径内嵌，`.tmp_stage` 临时目录已清空，个人浏览器标签页零打扰。

---

## 一、群星圣殿（Star Temple）Pass 1 硬表面拓扑与法线精修

> [!NOTE]
> 基线目录 `retopo10k-final/` 保持原封不动；本轮增量精修独立输出至 `retopo10k-clean-p1/`（可复现脚本 [star_temple_retopo10k_clean_p1.py](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/tools/star_temple_retopo10k_clean_p1.py)，`19,416 -> 21,310 tris`，仅增 `+1,894 tris`），并特意先用 **无贴图斜光素模（Roughness=0.55）** 做同机位 Before/After 硬核检验。

### 1. 同机位素模对比（无贴图遮瑕，直击几何进步）

![群星圣殿 Pass 1 素模 Before/After 对比（全舰3/4、舰艏台阶特写、正交侧视与尾视）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v04_star_temple_clay_before_after.jpg)

### 2. 贴图态与俯视对称校验

![群星圣殿 Pass 1 贴图 Before/After 与俯视素模对称校验](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v04_star_temple_textured_before_after.jpg)

### 3. Pass 1 已落地的四项几何/法线实质改进
- **抹平甲板平地杂噪**：对前庭平地、V 形缘、中层曲台、上层同心圆广场（Z 向标准差 `0.945mm -> 0.140mm`，降幅 **85%**）和内殿基座 5 层平台做了无裂缝平面化（保护前庭绿篱）；同步将 `StarTemple_Normal.png` 平地大理石区域的扫描噪点压降 **82.4%**，保留细微拼花缝线。
- **锐化并镜像对称菱形舰艏**：中轴 37 顶点归零 `X=0`，332 组舰艏对称顶点强制镜像拉直，消除侧折线鼓包并嵌入贴合四面菱形尖艏与 V 形内侧大理石镶边。
- **雕出清晰可数的立体楼梯与前桥栏杆**：新增水密嵌入的 **5 级下层同心大阶梯 + 4 级上层同心大阶梯 + 2 级主殿圆台台阶 + 4 级尾部花园台阶 + 6 级前桥入口阶梯**，并拉直加装弯折前桥石栏杆（素模下级级分明、零悬空穿帮）。
- **建筑硬边加权法线**：对 4 柄尖塔 96 组对称点校直，并在建筑硬边（`>33°–35°`）烘焙 `WEIGHTED_NORMAL`（绿植与星核保持光滑），显著改善了船侧装甲、尖塔和主殿墙体的“皱蜡”着色。

### 4. 后续迭代队列（按全六向素模对照设定图排定，待您指示继续推进）
- **Pass 2（上层建筑与对称精修）**：① 修正左右双羽翼侧塔的细微不对称（`X=[-0.2436, +0.2554]`）与羽片锐度，顺滑三道香槟金侧肋弧线；② 精修中央主殿哥特窗棂与浑天仪四环真圆度；③ 校直尾部新月双角对称与八角亭屋脊；④ 为前庭三角绿篱加装精致对称大理石花坛边框。
- **Pass 3（下船体与引擎精雕）**：⑤ 锐化底部中央龙骨尖与侧舷凹槽折面；⑥ 将底部 6 具反重力引擎外壳与光环校圆并加清晰倒角。

- 产出文件：[star-temple-retopo10k-clean-p1.blend](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/models/star-temple/redesign-v02/retopo10k-clean-p1/star-temple-retopo10k-clean-p1.blend) · [star-temple-retopo10k-clean-p1-lod0.glb](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/models/star-temple/redesign-v02/retopo10k-clean-p1/star-temple-retopo10k-clean-p1-lod0.glb)

---

## 二、贝尔塞提娅女皇 R5 — 原图直出厚涂油画 + 二次元脸部重绘

- **核心策略**：100% 锁定原版立绘（`贝尔塞提娅-立绘-平静-油画底.png`）的姿态、微倾头清冷神态、伸手动作、长发飘势、月桂冠与白绿礼服剪影，绝不从零重画；仅在原图上通过 **NovelAI V5 `Image2Image`** 与 **Gemini Pro 原图定向重绘** 做 **人类厚涂油画笔触化 + 简化 AI 过度琐碎微装饰 + 脸部微调更偏二次元**（本轮 NovelAI 仅耗 72 Anlas，余额 1,466 Anlas；所有候选的伸手五指均经局部放大核验通过）。

![贝尔塞提娅 R5 原图直出厚涂重绘 5 版全量/面部/手部笔触对比矩阵](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v04_belsetia_overpaint_board.jpg)

````carousel
![主推 1 · Gemini Pro Oil B（1792×2400 · 最强人类厚涂油画笔触 + 二次元清冷金瞳 + 彻底去 AI 细碎链条）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/belsetia_r5_gemini_oil_b.jpg)
<!-- slide -->
![主推 2 · NovelAI V5 Img2Img + 赫蒂厚涂风（最纯粹二次元手绘脸型 + 克制化简金叶滚边）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/belsetia_r5_nai_hettie_s52.png)
<!-- slide -->
![备选 3 · Gemini Pro Oil A（1792×2400 · 最干净的去 AI 化丝绸油画重绘，五官极度贴合原图）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/belsetia_r5_gemini_oil_a.jpg)
<!-- slide -->
![备选 4 · NovelAI V5 Img2Img s0.44（低强度保守厚涂，细节保留最多）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/belsetia_r5_nai_s44.png)
<!-- slide -->
![对照 5 · NovelAI V5 Img2Img s0.56（强笔触实验版，下裙出现杂斑，仅作强度上限参照）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/belsetia_r5_nai_s56.png)
````

| 版本 | 路线与参数 | 核心观感评估 | 源文件 |
| :--- | :--- | :--- | :--- |
| **Gemini Oil B（综合首选）** | Gemini Pro 原图强厚涂重绘 (`1792×2400`) | **同时命中全部三项诉求**：油画厚涂笔触与背景刷痕最浓、彻底去掉 AI 细碎链条改作概括手绘金叶、脸部精致偏二次元且 100% 锁住原图神态与十指解剖 | [belsetia_r5_gemini_oil_b.jpg](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/belsetia-overpaint-r5/belsetia_r5_gemini_oil_b.jpg) |
| **NAI + 赫蒂风（最二次元）** | NAI V5 Img2Img (`0.49`) + `赫蒂` Style (`0.62`) | 脸型与线条最贴合官方《赫蒂》的 **二次元厚涂手绘感**，衣物细碎链条干净化简，手部重跑校对五指完整 | [belsetia_r5_nai_hettie_s52.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/belsetia-overpaint-r5/belsetia_r5_nai_hettie_s52.png) |
| **Gemini Oil A（最稳去 AI）** | Gemini Pro 原图均衡油画重绘 (`1792×2400`) | 衣褶与发丝油画质感干净清爽、彻底摆脱 AI 琐碎感；五官相对更贴原图、二次元化幅度比 Oil B 和赫蒂版温和 | [belsetia_r5_gemini_oil_a.jpg](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/belsetia-overpaint-r5/belsetia_r5_gemini_oil_a.jpg) |
| **NAI s0.44 / s0.56** | 纯 Img2Img 强度对照 | `s0.44` 较保守（原图细碎绣纹去得不够彻底）；`s0.56` 下裙出现杂色条纹（不推荐定稿） | [s0.44](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/belsetia-overpaint-r5/belsetia_r5_nai_s44.png) · [s0.56](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/belsetia-overpaint-r5/belsetia_r5_nai_s56.png) |

---

## 三、誓约石环（Oath Ring）奇观概念图 v3 精准修缮

保留 v2 95% 的光影与建筑氛围，完成您指定的全部三处精修（经局部放大核验通过）：
1. **顶部 360° 完整闭合石环**：彻底补齐 v2 前景右下缺口，环梁、垂藤与鎏金叶尖顶首尾相接完整绕环 360°，礼仪拱门从环梁下方优雅穿入；
2. **连续环形议事长桌**：将原先断开的散桌融合为一整圈流畅相连的巨石雕花弧形议事桌与连续翠青符文带，仅在正门内侧留一道精巧通道；
3. **真实洛伦五常 + 原著参考图国徽垂旗**：后方核心五面垂旗从左至右依次呈现官方 [洛伦五常.png](file:///C:/Users/xegna/Documents/Workspace/Civ6%20modding/黎明之剑-素材/徽记与地图/洛伦五常.png) 五大国徽（圣龙红金龙焰 / 提丰红黑分色冠盾 / 塞西尔正中蓝金圆环剑戟与六芒星 / 白银森绿纯白双翼古树 / 艾欧深海碧青章鱼海怪），侧翼辅以 [场景-联盟成立-誓约石环.jpg](file:///C:/Users/xegna/Documents/Workspace/Civ6%20modding/黎明之剑-素材/地点与场景/场景-联盟成立-誓约石环.jpg) 中的经典天平/圣火/双鹰等纹章旗。

![誓约石环 v2 -> v3 精修对比与三大细节局部核验板](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/v04_oath_ring_v3_board.jpg)

![誓约石环概念图 v3 全尺寸定稿候选（2752×1536）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/oath-ring-concept-v3.jpg)

- 源文件归档：[oath-ring-concept-v3.jpg](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/oath-ring/redesign-v02/oath-ring-concept-v3.jpg)

---

## 四、下一步建议与待确认项

1. **群星圣殿 3D**：您审阅 Pass 1 素模进步方向是否对路——如果对路，我即可按上述清单派子代理继续推进 **Pass 2（双羽翼侧塔对称与羽纹、主殿与浑天仪真圆、尾月弯弧与花坛石框）**，一步步打磨干净后再做 Civ VI 导出与坠毁动画；
2. **贝尔塞提娅女皇立绘**：看看 **`Gemini Pro Oil B`** 和 **`NAI + 赫蒂厚涂风`** 是否终于对味——若其中一版达标可直接精抠透明底/补微笑版并同步，或若希望“把 Gemini Oil B 的笔触和 NAI+赫蒂的二次元脸再往中间微融合一点”也可以定向再精调一轮；
3. **誓约石环 v3**：确认 v3 是否可以定稿（注：两侧最外柱挂出的 4 面外侧仪仗旗在 3D 建模时可保留或统一收到石柱内侧），确认后即可着手升级 `oath_ring_model.py` 与 `oath_ring_textures.py`（并可把洛伦五常真实旗面直接做进贴图）。
