# Round 7/8 精准修正与子代理并行实施计划（修订版）

## 目标概述（Goal Description）

- **Edge MCP 状态**：✅ 已重新连通验证成功（`list_pages` 正常返回，当前 1–5 号均为您的个人标签页；执行时子代理将严格通过 `new_page` 新开独立标签，绝不碰触 1–5 号个人页）。
- **本轮聚焦三项明确目标**（零多余工序，每步聚焦直出对比证据）：
  1. **群星圣殿 Pass 5（保留 P4 干净船体 + 找回并轻修 P3 原生矢量喷嘴龙骨）**：放弃 P4 过度简化的棱锥龙骨，回到 P3 原生富有机械层叠质感的矢量喷嘴龙骨几何，仅对其崎岖脏拓扑做保形轻度平滑 + 左右对称 + 锐边法线，同时叠加 P4 已验证的底部 `22,029 px` 泥金去渗染校准贴图（严格水密，开口边只减不增）。
  2. **贝尔塞提娅女皇（高贵微笑 v2 立即落盘同步 + 战争愤怒 v2 仅修眼部）**：
     - `平静` 与 `高贵微笑 v2` 均已验收通过 → 立即将 `微笑 v2`（`1122×1402` 油画底 + 透明底，非面部零像素差）覆盖落盘本地素材库并 SHA-256 同步至 `claw`；
     - `战争愤怒 v2` → **严格保留 `平静` 原版暖金琥珀瞳色、清晰圆瞳孔与干净眼下肌肤**（彻底去掉“熬夜黑眼圈”、眼角过重皱纹与诡异浅灰变色瞳孔），仅做**克制微蹙修眉 + 冷冽略怒眼神**，并**完整保留您认可的微噘嘴威严神态**。
  3. **誓约石环 Tripo H3.5 直接导出 + 实机近/中/远三档视距范例（暂不做额外旗面覆绘）**：直接拉取云端已跑完拆件的 `be320419-bff1-453f-ae41-dbfa0aa046ae`（`18,044 Faces` 精模重拓扑 + `Segment`），做 2K PBR 去泛白与 Civ VI 双网格整理，输出 **奇观特写 / 常规中景 / 远景战略地图** 多视距实机清晰度对照板，看实图再决定是否需要精修旗面。

---

## User Review Required

> [!IMPORTANT]
> 请确认以下三点与您的预期完全一致，点击批准/回复确认后我立即并行拉起 3 个零冲突 Hydrogen 子代理：
> 1. **群星圣殿 Pass 5** 先出 **P3 vs P4 vs P5 底部素模与贴图对比板** 给您验收（满意后再走 Civ VI 导出与图标渲染，不抢跑）；
> 2. **贝尔塞提娅** 立即部署同步 **`微笑 v2`** 至素材库与 `claw`；**`愤怒 v2`** 先出 1:1 面部对比板供您验收通过后再同步 `claw`；
> 3. **誓约石环 H3.5** 直接保留 Tripo 原生 4K 贴图（仅修 PBR 去泛白），不做额外五常旗面手工覆绘，直接呈上 **近/中/远三档视距实图** 供讨论。

---

## 拟议架构与变更清单（Proposed Changes）

三个 **Hydrogen 子代理（`Model: inherit`）** 并行执行，彼此文件目录与浏览器资源 100% 隔离：

```mermaid
flowchart LR
    U["用户批准 /plan"] --> C["协调器"]
    C --> S1["Subagent 1: star-temple-p5-keel-refiner\n(纯本地 Blender · P4干净船体 + P3轻修矢量喷嘴)"]
    C --> S2["Subagent 2: belsetia-smile-deployer\n(纯本地归档 + claw SHA-256 同步微笑 v2)"]
    C --> S3["Subagent 3: r8-browser-oathring-and-angry\n(独占 Edge new_page · 誓约石环导出PBR + 愤怒v2眼部重修)"]
    S1 --> W["统一视觉复核 + walkthrough.md"]
    S2 --> W
    S3 --> W
```

---

### 组件 1：群星圣殿 Pass 5 — P4 去渗染船体 × P3 保形轻修矢量喷嘴（Subagent 1）

#### [NEW] `TSODSilverEmpire/tools/star_temple_retopo10k_clean_p5.py`
- **基线来源（保留 `p3/` 与 `p4/` 原封不动）**：
  - 网格起点直接加载 [star-temple-retopo10k-clean-p3.blend](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/models/star-temple/redesign-v02/retopo10k-clean-p3/star-temple-retopo10k-clean-p3.blend)（完整找回 P3 底部层次丰富的矢量喷嘴龙骨与全部原生 UV，绝不用简陋棱锥替代）；
  - 贴图直接继承 P4 已去渗染校准的 2K PBR（[retopo10k-clean-p4/textures/](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/models/star-temple/redesign-v02/retopo10k-clean-p4/textures/)：`22,029 px` 泥金渗染已归零，同时把 P4 龙骨处法线平压改为轻度保留喷嘴层次的 35% 柔和去噪）；
- **仅对 P3 矢量喷嘴与下腹做保形轻修**：
  - 锁定喷嘴阶梯轮廓特征边与 6 具引擎环开口 1-ring 边界，对底部龙骨（`Z < 0.125`）及下腹崎岖三角面做 **轻度保形 Taubin 平滑（`lambda=0.35, mu=-0.36`, 4–6 轮）+ 左右镜像对称平均（`x ↔ -x`）+ `WEIGHTED_NORMAL (keep_sharp=True)`**，消除表面脏拓扑噪点，同时 100% 保留 P3 的实质机械喷嘴轮廓与凹槽质感；
  - 严格断言水密门禁：`boundary_edges_after <= boundary_edges_before`（`GEO-hull <= 575`, `GEO-engine == 0`）、`non_manifold_gt2_after <= before`、`loose_verts == 0`。

#### [NEW] `TSODSilverEmpire/models/star-temple/redesign-v02/retopo10k-clean-p5/`
- 输出 `star-temple-retopo10k-clean-p5.blend`、`star-temple-retopo10k-clean-p5-lod0.glb`、`audit.json` 与同机位对比板 `<ArtifactDir>/v07_star_temple_p5_keel_board.jpg`（展示 **P3 原喷嘴脏渗染** vs **P4 淘汰简化锥** vs **P5 去渗染干净船体 + 保形轻修 P3 矢量喷嘴** 的素模与贴图 6 图对比）。

---

### 组件 2：贝尔塞提娅 `高贵微笑 v2` 正式落盘与 `claw` 同步（Subagent 2）

#### [MODIFY] `Civ6 modding/黎明之剑-素材/模组/白银帝国/加工图/贝尔塞提娅-立绘-微笑-{油画底,透明底}.png`
- 先将上一版微笑备份至 `_backup_r6_smile/`（Windows 与 `claw` 双端）；
- 将已验通过的 `r7-expressions/贝尔塞提娅-立绘-微笑v2-{油画底,透明底}.png`（`1122×1402`，与平静版非面部差值 `0`）写入正式文件名并 `scp` 同步至 `claw`，校验双端 `SHA-256` 完全一致。

---

### 组件 3：誓约石环 H3.5 导出与多视距测试 + 贝尔塞提娅 `战争愤怒 v2`（Subagent 3）

#### [NEW] `TSODSilverEmpire/models/oath-ring/redesign-v02/tripo-h35/oath-ring-v4-h35-retopo15k-seg.glb` & `tools/oath_ring_h35_finalize.py`
- 通过 Edge MCP `new_page` 打开 `https://studio.tripo3d.ai/workspace/segmentation/be320419-bff1-453f-ae41-dbfa0aa046ae` → 确认云端 `Segment` 已完成 → 点击 `Save` → 导出 `GLB`（`4K`、`Pack UV = ON`）；
- 运行 `oath_ring_h35_finalize.py`：
  - 保留 Tripo 原生 4K 旗帜与石雕贴图不做手工重绘，仅做 **2K PBR 去泛白校准**（压低白石/绿藤错误金属度、恢复鎏金尖顶与清泉镜面、修复法线坏块）；
  - 按拆件自动归并为 Civ VI 双网格 `TSOD_OathRingMovie`（中央圆台+清泉）与 `TSOD_OathRingTile`（外环柱廊、360° 梁、藤蔓、内挂锦旗、椅桌、拱门灯柱），规范化 `Z_min = 0.0`、正门朝 `-Y`、占地半径 `<= 6.48`，并做全量水密审计写入 `audit.json`；
  - 输出 **4 档视距与拆件实测对比板** `<ArtifactDir>/v07_oath_ring_h35_distance_board.jpg`：
    1. **近景特写（奇观建成镜头 / 旗帜与雕花椅近读）**
    2. **标准中景（Civ VI 常规游玩缩放视距）**
    3. **远景战略（拉远帝国俯瞰视距 — 直观展示旗帜实际模糊边界）**
    4. **俯视全景 + 双网格拆件色彩证明**（`Tile` vs `Movie`）。

#### [NEW] `TSODSilverEmpire/art/portraits/belsetia-final/r8-angry-v2/`
- 通过 Edge MCP `new_page` 打开干净的 `https://gemini.google.com/app`，上传 `belsetia_calm_master_1792x2400.jpg`（基准母版）与 `belsetia_angry_raw.jpg`（仅参考微噘唇形），定向生成 **`战争愤怒 v2`**：
  - **严格锁死眼部**：100% 保持原版 `平静` 的暖金琥珀瞳色、清晰圆瞳孔与干净清透的下眼睑肌肤（**严禁黑眼圈/熬夜暗影、严禁改瞳色/变细缝瞳、严禁眼角过度皱褶**）；
  - **克制威严怒意**：仅将细长修眉轻轻内压微蹙，眼神略收锋利威压，并保留原 `愤怒` 稿中自然克制的微噘不满唇形；
- `phaseCorrelate` 亚像素面部移植回 `belsetia_calm_master_1792x2400.jpg` + 100% 复用平静版透明底 Alpha，生成 `1122×1402` 油画底/透明底并拼出 `<ArtifactDir>/v07_belsetia_angry_v2_board.jpg`（`平静` | `高贵微笑 v2 (已同步)` | `旧愤怒 (过重)` | `新愤怒 v2 (眼部修正)` 1:1 面部特写对比）供您终审后再同步 `claw`。清理 `.tmp_stage`。

---

## 验证计划（Verification Plan）

### 自动化检查（Automated Tests）
1. **群星圣殿 Pass 5 水密与差异门禁**：运行 `star_temple_retopo10k_clean_p5.py`，校验 `audit.json` 中 `boundary_edges_after <= boundary_edges_before`、`GEO-engine.boundary_edges == 0`、`loose_verts == 0`、上层甲板贴图 `max_diff == 0.0`。
2. **贝尔塞提娅 `微笑 v2` 跨端哈希核验**：Windows `Get-FileHash -Algorithm SHA256` 与 `ssh claw "sha256sum ..."` 逐字节核对 2 个正式文件完全一致；校验 `愤怒 v2` `outside_oil_max_diff == 0`、`alpha_max_diff == 0`。
3. **誓约石环 H3.5 拓扑与坐标审计**：运行 `oath_ring_h35_finalize.py`，核验 `audit.json` 含 `TSOD_OathRingTile` & `TSOD_OathRingMovie` 三角面数、开口边统计、`Z_min == 0.0000` 及占地外接半径 `<= 6.48`。

### 视觉复核与交付（Manual Verification）
- 所有三张对比板（`v07_star_temple_p5_keel_board.jpg`、`v07_oath_ring_h35_distance_board.jpg`、`v07_belsetia_angry_v2_board.jpg`）均由协调器用 `read_file` 亲验无瑕后，汇总写入 `walkthrough.md`（全 `/C:/...` 规范路径）交付验收。
