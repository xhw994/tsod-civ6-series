# Round 9 实施计划：女皇收官 · 群星圣殿 P6 棱角引擎 · 誓约石环 v03 分部件 Tripo 精装拼装

## 目标概述（Goal Description）

本轮围绕您的三项明确反馈，由 **3 个零冲突并行 Hydrogen 子代理（`Model: inherit`）** 执行，彻底解决所有细节短板：

1. **贝尔塞提娅女皇 `战争愤怒 v2` 正式落盘与 `claw` 同步（三态立绘全员收官）**：将已验收的 `r8-angry-v2`（`1122×1402` 油画底 + 透明底，非面部差值 `0`、Alpha 差值 `0`）正式部署至本地素材库 `加工图\` 并逐字节 SHA-256 同步至 `claw`。
2. **群星圣殿 Pass 6（保留 P4 干净去渗染船体 × 重构 P3 棱角分明硬表面矢量喷嘴引擎）**：纠正 P5 过度柔和化的问题——以 **P3 原生网格 + P4 去渗染贴图** 为干净起点，不走柔化糊边、也不走 P4 简陋棱锥，改为按 P3 轮廓与白银帝国战舰设计语言（[star-temple-concept-B-crowned-citadel.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/star-temple/redesign-v02/star-temple-concept-B-crowned-citadel.png)、[star-temple-engine-v1.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/star-temple/star-temple-engine-v1.png)）进行**硬表面锐利折面化重构（锐角倒角护甲、8 瓣阶梯式棱角矢量喷嘴叶片、内凹暗钢与细圈青蓝重力核心喷口、严格左右对称与水密闭口）**。
3. **誓约石环 v03（彻底告别一次性生成脏拓扑 → 4 个独立 Tripo H3.5 精雕母件 + 精确同心圆架构 + 全环 11 格统一布面高清旗帜）**：
   - **完全杜绝“椅子粘柱子、前景椅与柱子平行、拓扑脏乱”**：先拆分为 **4 个干净独立的 Tripo H3.5 精雕母件**（单根高精灵凹槽柱含鎏金尖顶、正门拱门含双灯柱、单张高背石雕椅、古石垂挂常春藤），再在 Blender 中按严格同心圆半径与通道间距精准排布；
   - **除正门拱门外全部 11 个柱间空位 100% 满挂统一布形高清锦旗**：使用统一水密垂褶布面网格 + 高清自制织纹旗面图集（主弧 5 格为 [洛伦五常.png](file:///C:/Users/xegna/Documents/Workspace/Civ6%20modding/黎明之剑-素材/徽记与地图/洛伦五常.png) 五常旗、两侧 6 格为 [场景-联盟成立-誓约石环.jpg](file:///C:/Users/xegna/Documents/Workspace/Civ6%20modding/黎明之剑-素材/地点与场景/场景-联盟成立-誓约石环.jpg) 原著联盟诸国旗），近景特写零糊、全环形状 100% 统一。

---

## User Review Required

> [!IMPORTANT]
> 本计划已全部按您的最新设计决策定型，请确认后我将直接并行执行并在完成后呈上完整阶段展示板：
> 1. **群星圣殿 Pass 6** 采用 **P3 精确轮廓 + Blender 硬表面锐利折面矢量喷嘴重构**（确保绝对棱角分明、零扫描噪点、零水密回归且 100% 贴合 P4 深蓝灰装甲色系，避免 Tripo 单独生成喷口引入新的有机软边和色差）；
> 2. **誓约石环 v03** 采用 **4 个独立 Tripo H3.5 精雕母件（单柱+尖顶 / 正门拱门+灯柱 / 单张石椅 / 垂挂藤蔓）** + **100% 正圆水密底座/360° 顶梁/连续符文圆桌/中央清泉台** + **全环 11 格统一布形高清旗帜**，总面数控制在 `~28k–32k tris`（比原一次性生成 `36.2k` 更轻、精度高一个数量级）。

---

## 拟议架构与变更清单（Proposed Changes）

三个并行 **Hydrogen 子代理（`Model: inherit`）** 文件路径与浏览器资源完全隔离：

```mermaid
flowchart LR
    U["用户批准 /plan"] --> C["协调器"]
    C --> S1["Subagent 1: belsetia-angry-deployer\n(落盘愤怒 v2 + claw SHA-256 同步)"]
    C --> S2["Subagent 2: star-temple-p6-faceted-keel\n(纯本地 Blender · P4干净船体 + P6棱角分明硬表面喷嘴)"]
    C --> S3["Subagent 3: oath-ring-v03-modular-director\n(独占 Edge new_page · 4母件 Tripo H3.5 + 11面高清旗 + 同心圆精装)"]
    S1 --> W["统一视觉复核 + walkthrough.md 阶段展示"]
    S2 --> W
    S3 --> W
```

---

### 组件 1：贝尔塞提娅 `战争愤怒 v2` 正式部署与 `claw` 同步（Subagent 1）

#### [NEW] `Civ6 modding/黎明之剑-素材/模组/白银帝国/加工图/贝尔塞提娅-立绘-愤怒-{油画底,透明底}.png`
- 源文件：[贝尔塞提娅-立绘-愤怒v2-油画底.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/belsetia-final/r8-angry-v2/贝尔塞提娅-立绘-愤怒v2-油画底.png) 与 [贝尔塞提娅-立绘-愤怒v2-透明底.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/portraits/belsetia-final/r8-angry-v2/贝尔塞提娅-立绘-愤怒v2-透明底.png)（已验证 `1122×1402`、`outside_oil_max_diff == 0`、`alpha_max_diff == 0`）；
- 按既定 `加工图\` 命名规范写入本地素材库与 `claw`：`/home/xegnal/Workspace/Civ6 modding/黎明之剑-素材/模组/白银帝国/加工图/贝尔塞提娅-立绘-愤怒-{油画底,透明底}.png`（若已有同名旧文件先备份至 `_backup_r8_angry/`），双端 `SHA-256` 逐字节核验一致，绝不碰触 `平静` 与 `微笑`。

---

### 组件 2：群星圣殿 Pass 6 — 硬表面棱角矢量喷嘴与洁净去渗染船底（Subagent 2）

#### [NEW] `TSODSilverEmpire/tools/star_temple_retopo10k_clean_p6.py`
- **干净底板（保留 `p1`–`p5` 原封不动）**：
  - 网格从 [star-temple-retopo10k-clean-p3.blend](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/models/star-temple/redesign-v02/retopo10k-clean-p3/star-temple-retopo10k-clean-p3.blend) 起步，直接加载 **P4 已验证的去泥金渗染贴图**（`22,029 px` 泥金渗染已归零，上层甲板 `upper_hull_max_diff == 0.0`）；
  - 先输出 P3 底视（`-Z` 正交）与侧视尺寸采样，精确量取 P3 龙骨外廓包络、底端高度（`Z_min = 0.0000`）与前后/左右承接脊线位置；
- **棱角分明硬表面引擎与下腹折面化重构（告别 P5 软化圆边、拒绝 P4 简陋平锥）**：
  1. **下腹整流罩硬折面化（`0.060 <= Z < 0.135`）**：对 P3 脏乱下腹三角面执行**分片平面拟合 + 锐利龙骨脊线拉直 + 严格左右 X 镜像对称**，把杂乱扫描起伏重构为干净利落的战舰折面护甲板（清晰折线分界，无柔化波浪）；
  2. **核心多瓣棱角矢量喷嘴（`Z = 0.0000 – 0.075`）**：紧贴 P3 原生多瓣轮廓包络，构建 **100% 水密硬表面机械矢量喷嘴组件**（归入 `GEO-engine` 或水密衔接 `GEO-hull`）：
     - **外层八角阶梯式倒角装甲护领**：锐利 45° 斜切深蓝灰装甲肋板，前后左右四向加强筋顺接船体下腹脊线；
     - **8 瓣独立折面矢量喷口叶片（Vectored Thruster Petals）**：带清晰间隙槽与双折面倒角的梯形装甲喷瓣，100% 复现并提纯 P3 经典的硬核机械多瓣轮廓；
     - **内凹同心导流环与细圈青蓝重力核心**：深枪灰内腔导流栅 + 细条冷青发光环（呼应 6 具侧舷主推与 `star-temple-engine-v1.png`），仰视/底视均具有真实重型浮空战舰动力炉质感；
  3. **锐边法线与材质统一**：全部硬折面边显式 `mark_sharp` + `WEIGHTED_NORMAL (FACE_AREA, keep_sharp=True)`，UV 精准采样 P4 深蓝灰装甲、暗枪灰金属与青蓝自发光区域，保证整舰色温材质浑然一体；
  4. **严格水密门禁**：断言 `boundary_edges_after <= P3 baseline`、`GEO-engine.boundary_edges == 0`、`non_manifold_gt2_after <= before`、`loose_verts == 0`、`upper_hull_max_diff == 0.0`。

#### [NEW] `TSODSilverEmpire/models/star-temple/redesign-v02/retopo10k-clean-p6/`
- 输出 `star-temple-retopo10k-clean-p6.blend`、`star-temple-retopo10k-clean-p6-lod0.glb`、`audit.json` 与 6 视图对比板 `<ArtifactDir>/v08_star_temple_p6_keel_board.jpg`（包含 **P3 原版脏棱角 vs P5 过柔圆边 vs P6 硬表面锐利棱角引擎** 的仰视 3/4 素模/贴图、侧视正交、底视喷口特写）。

---

### 组件 3：誓约石环 v03 — 分部件 Tripo H3.5 精雕 + 全环 11 旗精装拼装（Subagent 3）

#### 径向精准排布蓝图（彻底根治“椅子粘柱子、前景椅朝向错误、旗帜不全”）

所有构件围绕圆心 `(0, 0)` 按严格同心圆半径落位（正门朝 `-Y`，总半径 `6.25 <= 6.48` Civ VI 六角边心距）：

| 径向区域 | 半径范围（Unit） | 归属网格 | 构件来源与朝向规范 |
|---|---:|---|---|
| 中央晴空清泉池 | `0.00 – 1.72` | `TSOD_OathRingMovie` | 精密水密正圆水池 + 镜面青蓝水纹 PBR |
| 中央阶梯大理石圆台 | `1.72 – 2.70` | `TSOD_OathRingMovie` | 精密水密同心阶梯圆台 + 鎏金镶嵌星环纹 |
| 连续 360° 符文环形石桌 | `3.22 – 3.78` | `TSOD_OathRingTile` | 精密水密无缝闭环石桌（顶面发青玉符文 + 侧壁鎏金雕框，零劈裂） |
| **11 张高背石雕议会座椅** | **`R = 4.26`** | `TSOD_OathRingTile` | **Tripo H3.5 独立精雕单椅 × 11 阵列**：位于 11 个非入口方位，**全部严格径向朝内面向石桌**（含靠近玩家的前景位），紧邻石桌外缘 |
| **椅背与柱廊清晰通道** | **`4.54 – 4.96`** | （留空走廊） | **净宽 `≥ 0.42` 明确隔离间距**，彻底杜绝椅子粘连柱子 |
| **12 根凹槽石柱 + 360° 闭环顶梁 + 11 面统一锦旗** | **`R = 5.25`** | `TSOD_OathRingTile` | **Tripo H3.5 独立精雕单柱（含尖顶）× 12 阵列（每 30° 一柱）** + 精密水密 360° 雕花环梁 + **11 面统一布形高清锦旗挂满除正门外全部 11 个柱间空位，统一朝内** |
| **正门尖拱门 + 双青玉灯柱 + 入门台阶** | **`R = 5.25`（`-Y` 位）** | `TSOD_OathRingTile` | **Tripo H3.5 独立精雕正门拱门组件 × 1**，精准居中嵌入 `-Y` 入口空位 |
| **顶梁自然垂挂常春藤** | **`R ≈ 5.25, Z ≈ 2.95`** | `TSOD_OathRingTile` | **Tripo H3.5 独立精雕藤蔓丛 × 8 变体排布**，自然垂落于 360° 环梁外缘与柱顶，不遮挡旗面与椅背 |
| 外圈石阶与青草边沿 | `5.25 – 6.25` | `TSOD_OathRingTile` | 精密水密正圆阶梯底座 + 石砌草坪收边 |

#### [NEW] `TSODSilverEmpire/models/oath-ring/redesign-v02/modular-v03/parts/`（4 个独立 Tripo H3.5 精雕母件）
- 通过 Edge MCP `new_page`（严守标签隔离，绝不碰触个人标签页）：
  1. 在 Gemini Pro 依次生成 4 张纯白底单物件正面精绘设定图（严格锁死与 [oath-ring-concept-v4.jpg](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/oath-ring/redesign-v02/oath-ring-concept-v4.jpg) 一致的暖象牙石/古金/翠绿配色）：`prop_column.jpg`（单柱+鎏金花蕾尖顶）、`prop_archway.jpg`（尖拱正门+双青玉灯柱+三级台阶）、`prop_chair.jpg`（高背浮雕石椅）、`prop_ivy.jpg`（垂挂常春藤丛）；
  2. 分别送入 Tripo 3D 走 **`HD Model (H3.5)` → `Retopo`（轻量化目标约 `600–2,800 tris/件`）→ 导出 `GLB (4K, Pack UV=ON)`**，归档至 `modular-v03/parts/`。

#### [NEW] `TSODSilverEmpire/tools/oath_ring_v03_banners.py`（全环 11 面统一高清旗帜纹理生成器）
- 从 [洛伦五常.png](file:///C:/Users/xegna/Documents/Workspace/Civ6%20modding/黎明之剑-素材/徽记与地图/洛伦五常.png) 高清提取并去文字水印整理 **5 面五常核心旗**（龙炎、提丰、塞西尔居正中对门位、白银帝国、伊奥），并从 [场景-联盟成立-誓约石环.jpg](file:///C:/Users/xegna/Documents/Workspace/Civ6%20modding/黎明之剑-素材/地点与场景/场景-联盟成立-誓约石环.jpg) 忠实绘制 **6 面原著联盟诸国旗**（蓝底金天平、黑底白冠鹰、白底红焰纹、红银格纹狮、淡紫三冠旗、橄榄金双鹰）；
- 统一打包为 `2048×2048` 含布纹法线（woven linen bump）与鎏金滚边粗糙度的高清旗帜 PBR 图集，赋予单一统一水密垂褶布形网格（带古金顶杆与统一尖尾下摆），挂满除正门外全部 **11 个柱间空位**。

#### [NEW] `TSODSilverEmpire/tools/oath_ring_v03_assemble.py` & `models/oath-ring/redesign-v02/modular-v03/`
- 统一做石材色温/粗糙度/去泛白 PBR 对齐（确保 4 个 Tripo 精雕件与精密正圆底座/环梁/圆桌色彩材质零接缝融合）；
- 自动合并为 Civ VI 双网格 **`TSOD_OathRingTile`** + **`TSOD_OathRingMovie`**，规范化 `-Y` 正门、`Z_min = 0.0000`、`outer_radius = 6.25 <= 6.48`，运行完整 `bmesh` 拓扑审计写入 `audit.json`，保存 `oath-ring-v03-final.blend` 与 `oath-ring-v03-lod0.glb`；
- 渲染 6 视图阶段展示板 `<ArtifactDir>/v08_oath_ring_v03_modular_board.jpg`：
  1. **近景主特写**（验收正门、前景椅与石桌严格对位且与柱子留出通道、旗帜高清锐利）；
  2. **背面/侧向柱廊特写**（验收全部 11 格满挂统一布形锦旗，五常正中一览无遗）；
  3. **正顶视几何排布证明**（直观校验同心圆精度、椅子与柱子清晰通道、零粘连）；
  4. **4 个独立 Tripo H3.5 精雕母件 + 11 面旗帜纹理一览条**；
  5. **Civ VI 标准中景实机视距（`42°`）**；
  6. **Civ VI 双网格拆件色彩证明（`Tile` vs `Movie`）+ 面数/水密数据条**。
- 完成后清空 `.tmp_stage` 并仅关闭自动化新开标签页。

---

## 验证计划（Verification Plan）

### 自动化检查（Automated Tests）
1. **女皇 `愤怒 v2` 双端哈希**：校验 Windows `Get-FileHash -Algorithm SHA256` 与 `claw` `sha256sum` 对 `贝尔塞提娅-立绘-愤怒-{油画底,透明底}.png` 逐字节一致，且 `平静`、`微笑` 文件哈希零变化。
2. **群星圣殿 Pass 6 审计门禁**：校验 `retopo10k-clean-p6/audit.json`：`boundary_edges_after <= P3 baseline`、`GEO-engine.boundary_edges == 0`、`loose_verts == 0`、`upper_hull_max_diff == 0.0`、底部泥金渗染残留 `0 px`。
3. **誓约石环 v03 几何与间距门禁**：校验 `modular-v03/audit.json`：椅背最大半径与柱廊内缘最小半径差 `>= 0.35`（程序断言零穿插粘连）、挂旗数 `== 11`（除正门 `-Y` 外 100% 满挂）、`Z_min == 0.0000`、`outer_radius <= 6.48`、`TSOD_OathRingMovie.boundary_edges == 0`、`loose_verts == 0`。

### 视觉复核与阶段展示（Manual Verification）
- 协调器用 `read_file` 亲验 `v08_star_temple_p6_keel_board.jpg` 与 `v08_oath_ring_v03_modular_board.jpg`，确认无瑕后更新 [walkthrough.md](file:///C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/walkthrough.md) 交付阶段验收。
