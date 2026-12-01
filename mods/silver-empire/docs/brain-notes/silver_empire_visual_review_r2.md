# 白银帝国 · 第二轮视觉方案（区域图标 / 历史时刻滤镜 / 誓约石环升级）

本轮已按你的拍板清理并同步目录状态：
- **群星圣殿 3D 模型**：已锁定 **方案 B · 翼塔版**（[star-temple-concept-B-alt-winged.png](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/art/star-temple/redesign-v02/star-temple-concept-B-alt-winged.png)），连带主体、静谧花园与圣殿单位图标/肖像统一重做；`群星的落幕动作图标.png` 保留不动。
- **⑫ 古精灵战吼**：已锁定 **号角版**（[古精灵战吼通知图标-号角.png](file:///C:/Users/xegna/Documents/Workspace/Civ6%20modding/黎明之剑-素材/模组/白银帝国/图标源图/古精灵战吼通知图标-号角.png)）；侧脸版已归档至 `加工图/备选-古精灵战吼通知图标-侧脸.png`。
- **⑯ 群星圣殿历史时刻**：偏卡通的旧墨线稿已移出 `图标源图/`，后续改按 TSOD 系列原版管线（**全彩史诗比例原图 → 官方滤镜 + PSD 笔触模板**）重做。

---

## 一、先祖林地区域图标：文明 6 官方风格重制对比

查了游戏本体 `Districts256.dds`（圣地 / 港口 / 社区 / 水渠），官方区域图标的精髓在于：**与六边形同色系的深色外轮廓勾边 + 亮色内边高光（左上光源）+ 柔和同色系渐变填充**，并且图案稳稳收在六边形内框里不溢边。

在保留 `v2` 鹿角合围树冠 + 三瓣嫩芽设计的基础上，重新按官方着色算法做出 3 套绿调候选（均已通过 `art_pipeline.py` 的 `key_black` + `badge` 实测，外描边亮度专门高于阈值 28 保证抠图完整保留）：

![先祖林地区域图标文明 6 官方风格三套配色 vs 旧版 v2 vs 官方对照](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/ancestral_grove_civ6_labeled.png)

- **新 A · 翡翠深绿（`--hex 31,90,68`，推荐）**：沿用白银帝国现有六边形底色，与白银国徽、女皇服饰和圣殿翡翠嵌板色系完全统一，观感最像官方 DLC 特色保护区。
- **新 B · 森翠绿（`--hex 44,124,72`）**：整体更明快通透，在 22px / 38px 缩略尺寸下更跳脱。
- **新 C · 原版草绿（`--hex 74,132,32`）**：与官方「社区 / 水渠」完全同一套草绿体系，融入原生 UI 零违和。

> [!TIP]
> **已按你的拍板定稿并入库（方案 C · 原版水渠草绿 + 收窄留白 padding）**：
> 已保存至 [先祖林地区域图案-v3.png](file:///C:/Users/xegna/Documents/Workspace/Civ6%20modding/黎明之剑-素材/模组/白银帝国/图标源图/先祖林地区域图案-v3.png)，给 `art_pipeline.py` 传入 `--hex 74,132,32 --fill 0.58`（实测图纹完全收在内框内，四周留白与官方社区/水渠齐平）：
>
> ![先祖林地 v3 草绿收窄留白实测（fill=0.58 / 0.62 vs 官方社区与水渠）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/grove_v3_padded_preview.png)

---

## 二、TSOD 系列历史时刻官方管线查证与实测

在 [TSODCecilEmpire/tools/make_art.py](file:///C:/Users/xegna/Documents/Workspace/TSODCecilEmpire/tools/make_art.py#L506-L539) 与 [TSODTyphonEmpire/tools/make_art.py](file:///C:/Users/xegna/Documents/Workspace/TSODTyphonEmpire/tools/make_art.py#L175-L209) 中找到了完全一致的原版流程：
1. **源图是全彩精细场景插画**（而不是直接画单色卡通线稿），既能保留彩图做封面/展示，信息密度和光影体积也远高于纯线稿；
2. 裁切缩放到 `456×332` 后跑 **`sketch_gray(blur=5, mix=0.6, lift=0.75)`**（反相模糊颜色减淡提取铅笔线条 + 提亮原图叠底保留立体明暗）；
3. 映射到从 288 张官方 `Moment*.dds` 采样的 11 档 **`MOMENT_RAMP`** 棕黄色带；
4. 乘上 25 张官方水彩笔触边 **PSD 模板**（位于 `Civ6 modding/civ6-sources/backup/phase1-20261029-2040/assets/templates/moment/`）。

下面用同一套官方算法和 PSD 模板做了实测对比（上排是现成 ⑮⑰ 墨线稿套官方笔触；下排是全彩原图经 `sketch_gray + PSD` 转换的效果）：

![TSOD 系列官方历史时刻滤镜实测对比](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/moment_filter_labeled.png)

可以看出下排的“全彩原图 → 官方滤镜”确实更有文明 6 时代画卷那种柔和炭笔水彩质感（**更对味**）！因此接下来的出图策略统一调整为：
- **⑯ 群星圣殿**：彻底抛弃卡通比例，按定稿的 **B-翼塔版** 出**全彩史诗大尺度原图**（高空远景俯瞰无边林海与云层，圣殿巨舰如悬浮山城，巨鹰与飞舟缩为极小剪影以衬托千米级巨构压迫感），再过官方滤镜 + PSD。
- **⑱ 群星的落幕** & **⑬ 载入画面背景**：同样按 **B-翼塔版** 出全彩原图，⑱ 既保彩图又出官方滤镜版。
- **⑮ 先祖林地 / ⑰ 监视塔**：上排套官方 PSD 笔触后本身质感已经不错；如果你也希望这两张同时保留**全彩原图 + 官方滤镜版**，我们一并补成全彩源图。

---

## 三、誓约石环（Oath Ring）奇观 3D 升级蓝图

对照原著设定图（[场景-联盟成立-誓约石环.jpg](file:///C:/Users/xegna/Documents/Workspace/Civ6%20modding/黎明之剑-素材/地点与场景/场景-联盟成立-誓约石环.jpg)）、图标（[誓约石环奇观.png](file:///C:/Users/xegna/Documents/Workspace/Civ6%20modding/黎明之剑-素材/模组/白银帝国/图标源图/誓约石环奇观.png)）与现版 Blender 模型（[oath_ring_model.py](file:///C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/tools/oath_ring_model.py)），现版作为世界奇观显得偏素、不够大气的主要原因有五处：

````carousel
![现版誓约石环 3D 模型（偏平顶圆环、缺少礼仪基座与视觉中心）](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/current_oath_ring_hero.png)
<!-- slide -->
![原著场景参考：石梁青藤垂挂、列国巨幅礼旗林立、广阔水池与高空符文光环](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/ref_oath_ring_scene.jpg)
<!-- slide -->
![奇观图标参考：阶梯石台、尖顶叶纹石柱、十字石道与中央树印发光祭坛](/C:/Users/xegna/.gemini/antigravity-cli/brain/5eb95c7b-2f3e-42fd-93d9-fba8371baf22/ref_oath_ring_icon.png)
````

因为誓约石环是 **纯 Blender Python 程序化建模**（本机已检测到 `Blender 5.2.3 LTS`），不用等生图额度或 Tripo 就能直接升级，建议做这 **5 项精雕升级**：
1. **阶梯式多层礼仪广场底座**：把“光秃地面 + 3 块踏石”升级为同心阶梯象牙石台 + 金绿树纹辐射地砖与十字礼仪步道，瞬间撑起世界奇观的地块占地与气场；
2. **打破平顶圆环剪影**：在十二根石柱顶加雕花尖顶/金饰柱冠（融合图标的尖碑气韵），并在环梁外缘与上方补上**垂挂青藤与花簇**（呼应原著场景画），同时把柱间礼旗加长加密、增加层次；
3. **补齐环池石桌与表决符文**：按原著第 1097 章在座椅内侧增加连续弧形雕花石桌与淡绿/暖金发光表决符文印记；
4. **水池中央核心视觉焦点**：在池心增建一座精致的**方形符文圣约碑座 / 翡翠树印水景祭坛**（呼应原著第 1104 章“巨大方形符文石”与奇观图标核心），彻底消除池心空旷感；
5. **升级正门凯旋门楼**：把现版略显局促的小拱冠升级为高挑的精灵双肋拱门、宽阶梯与对称灯柱/方尖小碑。

---

## 四、接下来立刻能动工的顺序

1. **先祖林地区域图标**：告诉我选 **新 A（翡翠深绿）/ 新 B（森翠绿）/ 新 C（原版草绿）**，我立刻写入 `图标源图/`。
2. **群星圣殿 `B-alt-winged` → Tripo AI → Blender 重做 + 阵亡动画**：刚复测 Chrome `127.0.0.1:9222` 尚未开启；你把本机 Chrome 开启 `9222` 调试（可在已登录的 Chrome 地址栏开 `chrome://inspect/#remote-debugging` 勾选启用，或带 `--remote-debugging-port=9222` 启动 / 用 `/browser`）并登录 **Tripo AI**，我就立刻上传 `star-temple-concept-B-alt-winged.png` 出 3D 网格，进 Blender 精修、补阵亡动画，并直接从新 3D 模型渲染出高精度的**群星圣殿单位图标剪影**与**肖像**！
3. **誓约石环奇观 Blender 大改**：确认上面 5 项升级方向后，我立刻在 Blender 里做出新版并渲染四视图给你验收。
4. **剩余全彩原图（新版 ⑯ 群星圣殿 + ⑬ 载入背景 + ⑱ 群星的落幕，以及是否给 ⑮⑰ 也补全彩原图）**：内置生图配额目前仍在约 4.5 小时冷却中；等冷却重置我直接补齐，或者 Chrome 调试接通后也可以直接用你浏览器里的生图工具立即出全彩图并统一过 TSOD 官方 PSD 滤镜。
