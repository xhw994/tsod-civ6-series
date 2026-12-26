目录名现为仓库里的 `library/`（原「黎明之剑-素材」）。图片和小说不进 Git；本文件和 `catalogue.csv` 进 Git。下文里的旧目录名就是 `library/`。

# 黎明之剑素材库

《黎明之剑》系列 mod（塞西尔帝国、提丰帝国、梦境之城、白银帝国、塔尔隆德帝国）共用的设定图、插画、小说原文，以及各 mod 自己的美术工作文件。
2026-10-27 从 `TSODCecilEmpire/imgs/`、`TSODCecilEmpire/refs/`、`TSODTyphonEmpire/images/` 与工作区根目录汇总、去重而来：
共清点 273 个文件：本库留下 169 个；53 个重复副本进了回收站（清单在文末，可还原）；另有 51 个不属于本系列的通用素材，已移进 `civ6-modding` 技能或因技能已有而删掉（见「通用素材」一节）。

每个文件一行的完整目录在 [`catalogue.csv`](catalogue.csv)（UTF-8，路径相对 `Civ6 modding/`）。列：`path`、`folder`、`depicts`（画了什么）、`width`、`height`、`bytes`、`origin`（原位置）、`used_by`（哪个 mod 拿它做什么）、`dropped_duplicates`（去重时删掉的副本）、`status`（`待用户标注` 表示还缺信息）。

## 待用户标注（0 项）

目前没有（2026-10-27 用户补完了 5 项）。以后认不出的图在 `catalogue.csv` 的 `status` 标 `待用户标注`，列在这里。

## 新图放哪

- **设定图、插画、截图**（任何 mod 都可能用）→ `新素材/`。之后让 Claude 看图归进下面的主题文件夹、补进目录；没归档前工具读不到它。
- **某个 mod 照它的 `docs/icon-prompts.md` 生成的图标源图** → `模组/<mod>/图标源图/`，文件名照提示词文档写的；工具直接读这里。新 mod 照样建 `模组/<mod 中文名>/`。
- **小说相关文本** → `小说/`。
- **不限本系列的通用素材**（PS 模板、官方参考图、工具）→ `civ6-modding` 技能的 `assets/`（`civ6-modding-suite/skills/civ6-modding/assets/`），并登记进技能的 `references/local-resources.md`；技能脚本能直接生成的（如 `art_pipeline.py ref` 裁的官方图标）不存副本。
- 别再放进各 mod 仓库的 `imgs/`、`refs/`、`images/`：这几个名字还在 `.gitignore` 里防误提交，但工具已经不读了。

## 目录

```text
Civ6 modding/
├─ 黎明之剑-素材/
│  ├─ 人物/                           31  人物与神明的立绘、设定稿、表情稿
│  ├─ 地点与场景/                        20  城市、地点、场景插画与黑白场景速写
│  ├─ 徽记与地图/                         7  国旗、国徽与地图
│  ├─ 建筑与造物/                        15  建筑、浮空要塞、载具与武器的设定稿
│  ├─ 小说/                            8  《黎明之剑》全文（6 卷 txt + epub）、英文译本（`英文版/`，同样六卷，对章方法和译名表见其 README）与命名清单
│  ├─ 模组/塞西尔帝国/图标源图/                11  塞西尔照 docs/icon-prompts.md 生成的源图，tools/make_art.py 直接读
│  ├─ 模组/塞西尔帝国/加工图/                 27  塞西尔的抠图、各贴图母图、封面 PSD 与旧导出图
│  ├─ 模组/塞西尔帝国/草图与生成图/              10  塞西尔图标的 AI 生成草稿
│  ├─ 模组/塞西尔帝国/琥珀3D模型/               4  给琥珀建 3D 模型的三视图与抠图
│  ├─ 模组/塞西尔帝国/生图参考/                 7  从人物图裁出的伟人头像，给生图工具当参考
│  ├─ 模组/塞西尔帝国/旧版导出/                30  早期工具导出的 DDS + XML，已被 src/Textures 取代，留档
│  ├─ 模组/提丰帝国/图标源图/                  5  提丰照 docs/icon-prompts.md 生成的源图，tools/icon_art.py / make_religion_art.py 直接读
│  ├─ 模组/白银帝国/加工图/                  22  白银的女皇全身立绘（平静 / 微笑 / 愤怒，各有原图、透明底、油画底，另有抠图用的遮罩与脸部）、林海游侠与英雄索尔德林三形态及双遗物透明底抠图、资产设定集概念拼图、群星圣殿肖像与誓约石环的备选版、誓约石环模型渲染
│  ├─ 模组/白银帝国/图标源图/                 35  白银照 docs/icon-prompts.md 生成或抠出的源图，文件名照提示词文档
│  ├─ 模组/系列合集/                         2  Steam 工坊「黎明之剑系列」合集封面（正方形与合集页横幅各一，高文、琥珀与同伴 + 标题牌），提丰的 tools/make_cover.py 生成
│  ├─ 模组/塔尔隆德帝国/加工图/                11  塔尔隆德三位领袖立绘透明底、背景母图、建筑/巨龙肖像与三件遗物透明底
│  ├─ 模组/塔尔隆德帝国/图标源图/                44  塔尔隆德照 docs/icon-prompts.md 生成的源图与领袖立绘，tools/bake_icons.py、process_step3.py 直接读
│  ├─ 模组/塔尔隆德帝国/旧版图标源图/              40  塔尔隆德早先的源图备份（多为程序绘制），没有工具读它，也不进 catalogue.csv
│  ├─ 新素材/                           0  新图先放这里
│  └─ README.md、catalogue.csv
└─ civ6-modding-suite/          通用模板与参考图在 skills/civ6-modding/assets/（不入库）
```

## 哪些工具读这里

- **塞西尔** `tools/make_art.py`：`IMG = ../Civ6 modding/黎明之剑-素材`。读 `人物/` 的 6 张伟人图、`建筑与造物/57c9a50d….jpg`（外交背景：高文本体的轨道站）、`地点与场景/` 的两张巨作海报、`建筑与造物/尘世黎明号4.jpg`（戈尔贡平台历史时刻）、`模组/塞西尔帝国/加工图/` 的两张高文抠图、`模组/塞西尔帝国/图标源图/`。
- **提丰** `tools/make_art.py`：`IMG` 同上，另有 `ICON_SRC = 模组/提丰帝国/图标源图`（`icon_art.py`、`make_religion_art.py` 读）、`ICON_REFS = art/generated/refs`（`--preview` 并排对照的官方图标，用技能的 `art_pipeline.py ref` 现裁，不在本库）。
- **白银帝国** `tools/validate_docs.py`、`build_dialogue_document.py`：`小说/` 的六卷 txt。`make_art.py`：`模组/白银帝国/加工图/` 的三张透明底立绘、`图标源图/自然之神信仰标志.png`。`portrait_recut.py`：`加工图/` 的平静原图、粗抠遮罩与两张脸部，写出三张透明底。`make_cover.py`：`图标源图/载入画面背景.png`、`加工图/` 的平静与微笑透明底立绘、石环渲染。环境变量 `TSOD_LIBRARY` 可改库的位置。
- **塔尔隆德** `tools/bake_icons.py` 读 `模组/塔尔隆德帝国/图标源图/`；`tools/process_step3.py` 另读写 `加工图/`，并读 `地点与场景/`；`tools/extract_crest.py` 读 `徽记与地图/洛伦五常.png`。

**被读的文件改名、挪动之前，先改工具里的路径。** 裁切框是按源图像素写的：换成另一个分辨率的「同一张图」会裁歪。搬家后两个 mod 的工具都重跑过一遍（输出到临时目录），与仓库里已提交的贴图逐字节相同。

## 文件

> 已在图片表格最左列加入缩略图预览（`width="120"`）；点击「文件」列链接可打开原图。`.psd` 等非图片文件无法直接预览。

### 人物（31）

人物与神明的立绘、设定稿、表情稿。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="人物/0194186f35444562a183df410273d459.png" width="120" alt="0194186f35444562a183df410273d459.png"> | [0194186f35444562a183df410273d459.png](<人物/0194186f35444562a183df410273d459.png>) | 高文·塞西尔：骑士甲、蓝披风、持燃烧巨剑的半身像（透明底） | 1080×606 · 205 KB |  | `TSODCecilEmpire/imgs/0194186f35444562a183df410273d459.png` |
| <img src="人物/1bc63409973d70624b90b16a228dd4e318011f18.jpg" width="120" alt="1bc63409973d70624b90b16a228dd4e318011f18.jpg"> | [1bc63409973d70624b90b16a228dd4e318011f18.jpg](<人物/1bc63409973d70624b90b16a228dd4e318011f18.jpg>) | 琥珀服装设定稿「服装 1」：兜帽、尖耳、黑色轻甲，正面与局部 | 971×1357 · 91 KB |  | `TSODCecilEmpire/imgs/1bc63409973d70624b90b16a228dd4e318011f18.jpg` |
| <img src="人物/3EMoJ5c.jpg" width="120" alt="3EMoJ5c.jpg"> | [3EMoJ5c.jpg](<人物/3EMoJ5c.jpg>) | 高文（居中持剑）与塞西尔众人的群像，黑底；其余人物可补名字 | 2139×1080 · 510 KB | 塞西尔：载入画面背景的来源（加工图 LEADER_TSOD_GAWAIN_CECIL_LOADING_BACKGROUND.png） | `TSODCecilEmpire/imgs/3EMoJ5c.jpg` |
| <img src="人物/3f04f025306545678e95393311783f41~tplv-ry4let6mk6-image.jpg" width="120" alt="3f04f025306545678e95393311783f41~tplv-ry4let6mk6-image.jpg"> | [3f04f025306545678e95393311783f41~tplv-ry4let6mk6-image.jpg](<人物/3f04f025306545678e95393311783f41~tplv-ry4let6mk6-image.jpg>) | 高文·塞西尔全身立绘：骑士甲、蓝披风、燃烧的巨剑 | 1080×1527 · 162 KB | 塞西尔：立姿抠图（加工图 LEADER_TSOD_GAWAIN_CECIL_NEUTRAL.png）的原图 | `TSODCecilEmpire/imgs/3f04f025306545678e95393311783f41~tplv-ry4let6mk6-image.jpg` |
| <img src="人物/8ab7bc0520467578f5c7a9e28db4febb322c0962.jpg" width="120" alt="8ab7bc0520467578f5c7a9e28db4febb322c0962.jpg"> | [8ab7bc0520467578f5c7a9e28db4febb322c0962.jpg](<人物/8ab7bc0520467578f5c7a9e28db4febb322c0962.jpg>) | 高文坐姿、手扶额头，顶部「The sword of dawn」（无琥珀的版本） | 4134×5847 · 3.0 MB | 塞西尔：坐姿抠图（加工图 LEADER_TSOD_GAWAIN_CECIL_NEUTRAL-1.png）的原图 | `TSODCecilEmpire/imgs/8ab7bc0520467578f5c7a9e28db4febb322c0962.jpg` |
| <img src="人物/8f44c1a3bae8af2455fca1b2a58091b3e1311da0.png" width="120" alt="8f44c1a3bae8af2455fca1b2a58091b3e1311da0.png"> | [8f44c1a3bae8af2455fca1b2a58091b3e1311da0.png](<人物/8f44c1a3bae8af2455fca1b2a58091b3e1311da0.png>) | 梅丽塔·珀尼亚（龙族的搞笑角色，「My little pony」）：白发紫裙，背景有龙与白色城堡，带《黎明之剑》标 | 955×1353 · 1.8 MB |  | `TSODCecilEmpire/imgs/8f44c1a3bae8af2455fca1b2a58091b3e1311da0.png` |
| <img src="人物/aEChaBZ.jpg" width="120" alt="aEChaBZ.jpg"> | [aEChaBZ.jpg](<人物/aEChaBZ.jpg>) | 横幅：高文挥剑、琥珀在后，带《黎明之剑》标 | 3000×1604 · 1.1 MB | 梦境之城：与 TSODDreamCity/imgs/poster.jpg 是同一个文件（那份是工坊海报，留在仓库里）；塞西尔：旧版外交背景（加工图 LEADER_TSOD_GAWAIN_CECIL_DIPLOMACY_BACKGROUND.png） | `TSODCecilEmpire/imgs/aEChaBZ.jpg` |
| <img src="人物/c255074cee000815bacf1a8402b0e3ccd9a48e71.jpg" width="120" alt="c255074cee000815bacf1a8402b0e3ccd9a48e71.jpg"> | [c255074cee000815bacf1a8402b0e3ccd9a48e71.jpg](<人物/c255074cee000815bacf1a8402b0e3ccd9a48e71.jpg>) | 高文与琥珀：高文坐姿扶额，琥珀趴在他肩后（无字） | 4134×5847 · 3.6 MB | 塞西尔：封面（加工图 TSOD Cecil Empire.psd、previewfile_1865655620.jpg）、琥珀侦察兵历史时刻、高文与琥珀抠图 | `TSODCecilEmpire/imgs/c255074cee000815bacf1a8402b0e3ccd9a48e71.jpg`；去重删掉：`TSODCecilEmpire/imgs/Cover.jpg` |
| <img src="人物/db81ee959449945f28813b1c0c34f060881ea3de.jpg" width="120" alt="db81ee959449945f28813b1c0c34f060881ea3de.jpg"> | [db81ee959449945f28813b1c0c34f060881ea3de.jpg](<人物/db81ee959449945f28813b1c0c34f060881ea3de.jpg>) | 琥珀表情设定四格（「老烦子!」「发出了（被）摸爆的声音」） | 982×1368 · 113 KB |  | `TSODCecilEmpire/imgs/db81ee959449945f28813b1c0c34f060881ea3de.jpg` |
| <img src="人物/上层叙事者-最后一个故事.jpg" width="120" alt="上层叙事者-最后一个故事.jpg"> | [上层叙事者-最后一个故事.jpg](<人物/上层叙事者-最后一个故事.jpg>) | 上层叙事者「最后一个故事」：白色多足巨神与渺小人影 | 1769×1152 · 821 KB |  | `TSODTyphonEmpire/images/上层叙事者-最后一个故事.jpg`；去重删掉：`TSODCecilEmpire/imgs/2fed0455551747b096bac02119251ff90c6fc910.jpg` |
| <img src="人物/丹尼尔和玛丽.jpg" width="120" alt="丹尼尔和玛丽.jpg"> | [丹尼尔和玛丽.jpg](<人物/丹尼尔和玛丽.jpg>) | 丹尼尔与玛丽：老法师坐在烛光书房里，少女侍立 | 756×1355 · 100 KB |  | `TSODTyphonEmpire/images/丹尼尔和玛丽.jpg`；去重删掉：`TSODCecilEmpire/imgs/2fa9a8985e488beb762e2d008a1619a5a091320e.jpg` |
| <img src="人物/塔尔隆德众神-恩雅.jpg" width="120" alt="塔尔隆德众神-恩雅.jpg"> | [塔尔隆德众神-恩雅.jpg](<人物/塔尔隆德众神-恩雅.jpg>) | 龙神恩雅（塔尔隆德众神）：巨龙与金发女子 | 597×1359 · 156 KB |  | `TSODCecilEmpire/imgs/塔尔隆德众神-恩雅.jpg`；去重删掉：`TSODTyphonEmpire/images/龙神恩雅.jpeg` |
| <img src="人物/安德莎·温德尔.jpg" width="120" alt="安德莎·温德尔.jpg"> | [安德莎·温德尔.jpg](<人物/安德莎·温德尔.jpg>) | 安德莎·温德尔：白毛领黑甲女骑士，双手拄长剑立于大厅 | 977×1353 · 102 KB |  | `TSODTyphonEmpire/images/安德莎·温德尔.jpg` |
| <img src="人物/安达尔议长.jpg" width="120" alt="安达尔议长.jpg"> | [安达尔议长.jpg](<人物/安达尔议长.jpg>) | 安达尔议长（Amdal, President of the Council）：龙族议长头部速写，羊皮纸设定稿 | 1591×2391 · 3.6 MB |  | `TSODTyphonEmpire/images/安达尔议长.jpg`；去重删掉：`TSODCecilEmpire/imgs/35499c710af067767f8c89409884955fc920a857.jpg` |
| <img src="人物/巨鹿阿莫恩-印象插画.jpg" width="120" alt="巨鹿阿莫恩-印象插画.jpg"> | [巨鹿阿莫恩-印象插画.jpg](<人物/巨鹿阿莫恩-印象插画.jpg>) | 自然之神巨鹿阿莫恩印象插画：晶体般的巨鹿倒卧在黑暗中（字幕「你吓我一跳」） | 2051×1356 · 349 KB | 白银帝国：自然信仰与百科插画候选（docs/assets-needed.md A13） | `TSODCecilEmpire/imgs/巨鹿阿莫恩-印象插画.jpg`；去重删掉：`TSODTyphonEmpire/images/巨鹿阿莫恩-印象插画.jpg` |
| <img src="人物/弗朗西斯二世.jpg" width="120" alt="弗朗西斯二世.jpg"> | [弗朗西斯二世.jpg](<人物/弗朗西斯二世.jpg>) | 弗朗西斯二世：白发老者，白袍拄杖 | 4134×5846 · 4.5 MB |  | `TSODTyphonEmpire/images/弗朗西斯二世.jpg` |
| <img src="人物/所尔德林.webp" width="120" alt="所尔德林.webp"> | [所尔德林.webp](<人物/所尔德林.webp>) | 索尔德林（文件名写作「所尔德林」）：金发精灵游侠，绿斗篷持弓（百度百科图） | 737×1080 · 149 KB | 白银帝国：精灵服饰参考（docs/assets-needed.md） | `TSODCecilEmpire/imgs/所尔德林.webp` |
| <img src="人物/拜伦·柯克.jpeg" width="120" alt="拜伦·柯克.jpeg"> | [拜伦·柯克.jpeg](<人物/拜伦·柯克.jpeg>) | 拜伦·柯克：灰发铠甲骑士拄剑（百度百科图） | 905×1281 · 105 KB | 塞西尔：伟人肖像 ICON_GREAT_PERSON_INDIVIDUAL_TSOD_CE_BYRON_KIRK | `TSODCecilEmpire/imgs/拜伦·柯克.jpeg` |
| <img src="人物/提尔.jpg" width="120" alt="提尔.jpg"> | [提尔.jpg](<人物/提尔.jpg>) | 提尔：蓝发海妖盘踞于浪涛中 | 4133×5847 · 6.3 MB |  | `TSODTyphonEmpire/images/提尔.jpg` |
| <img src="人物/梅丽塔·珀尼亚.jpg" width="120" alt="梅丽塔·珀尼亚.jpg"> | [梅丽塔·珀尼亚.jpg](<人物/梅丽塔·珀尼亚.jpg>) | 梅丽塔·珀尼亚：紫色面纱、角冠的女子 | 1384×1431 · 623 KB |  | `TSODTyphonEmpire/images/梅丽塔·珀尼亚.jpg` |
| <img src="人物/玛蒂尔达·奥古斯都.jpg" width="120" alt="玛蒂尔达·奥古斯都.jpg"> | [玛蒂尔达·奥古斯都.jpg](<人物/玛蒂尔达·奥古斯都.jpg>) | 玛蒂尔达·奥古斯都：黑裙女子立于大厅红毯旁 | 1999×3508 · 4.2 MB | 提丰：战斗法师历史时刻 MOMENT_UNIT_TSOD_BATTLE_MAGE（裁切） | `TSODTyphonEmpire/images/玛蒂尔达·奥古斯都.jpg`；去重删掉：`TSODCecilEmpire/imgs/matilda.jpg` |
| <img src="人物/琥珀.jpg" width="120" alt="琥珀.jpg"> | [琥珀.jpg](<人物/琥珀.jpg>) | 琥珀全身立绘：兜帽、黑色轻甲、持弓与匕首 | 1080×1527 · 249 KB | 塞西尔：琥珀3D模型/琥珀-Photoroom.png 是它的抠图 | `TSODCecilEmpire/imgs/琥珀.jpg` |
| <img src="人物/瑞贝卡·塞西尔.jpeg" width="120" alt="瑞贝卡·塞西尔.jpeg"> | [瑞贝卡·塞西尔.jpeg](<人物/瑞贝卡·塞西尔.jpeg>) | 瑞贝卡·塞西尔：持红晶石法杖的少女，蓝蝴蝶结（百度百科图） | 1080×1528 · 183 KB | 塞西尔：伟人肖像 ICON_GREAT_PERSON_INDIVIDUAL_TSOD_CE_REBECCA_CECIL | `TSODCecilEmpire/imgs/瑞贝卡·塞西尔.jpeg` |
| <img src="人物/皮特曼·劳伦.jpg" width="120" alt="皮特曼·劳伦.jpg"> | [皮特曼·劳伦.jpg](<人物/皮特曼·劳伦.jpg>) | 皮特曼·劳伦：戴宽檐帽的白胡子老人 | 1080×1080 · 226 KB | 塞西尔：伟人肖像 ICON_GREAT_PERSON_INDIVIDUAL_TSOD_CE_PITMAN_LAUREN | `TSODCecilEmpire/imgs/皮特曼·劳伦.jpg` |
| <img src="人物/索尔德林.webp" width="120" alt="索尔德林.webp"> | [索尔德林.webp](<人物/索尔德林.webp>) | 索尔德林（原著中的女装版本）：金发、羽饰帽、青绿衣裙、手持杯子（百度百科图） | 737×1080 · 134 KB |  | `TSODCecilEmpire/imgs/索尔德林.webp` |
| <img src="人物/罗塞塔·奥古斯都大帝.jpg" width="120" alt="罗塞塔·奥古斯都大帝.jpg"> | [罗塞塔·奥古斯都大帝.jpg](<人物/罗塞塔·奥古斯都大帝.jpg>) | 罗塞塔·奥古斯都大帝：黑铁王座前的红阶上，红披风，两侧四分盾加皇冠的旗帜 | 1236×2000 · 939 KB | 提丰：领袖图标、开局 / 载入立绘、外交备用立绘、外交背景（tools/make_art.py）；创意工坊封面候选 | `TSODTyphonEmpire/images/罗塞塔·奥古斯都大帝.jpg`；去重删掉：`TSODCecilEmpire/imgs/84db6684119f0945bbfb0bc160f07a99c8e47ec4.jpg` |
| <img src="人物/自然之神巨鹿阿莫恩的设定概念图.jpg" width="120" alt="自然之神巨鹿阿莫恩的设定概念图.jpg"> | [自然之神巨鹿阿莫恩的设定概念图.jpg](<人物/自然之神巨鹿阿莫恩的设定概念图.jpg>) | 自然之神巨鹿阿莫恩设定速写（羊皮纸） | 1969×1235 · 583 KB | 白银帝国：鹿角 / 树枝宗教符号参考（A13） | `TSODCecilEmpire/imgs/自然之神巨鹿阿莫恩的设定概念图.jpg` |
| <img src="人物/莱特.jpg" width="120" alt="莱特.jpg"> | [莱特.jpg](<人物/莱特.jpg>) | 莱特：跪地的铠甲男子安抚少女，身后有幽灵般的身影，配竖排文字 | 870×1352 · 1.2 MB | 塞西尔：伟人肖像 ICON_GREAT_PERSON_INDIVIDUAL_TSOD_CE_LEITE_AVIKEN | `TSODCecilEmpire/imgs/莱特.jpg`；去重删掉：`TSODCecilEmpire/imgs/e4295193a2d976d1.jpg` |
| <img src="人物/菲利普.jpg" width="120" alt="菲利普.jpg"> | [菲利普.jpg](<人物/菲利普.jpg>) | 菲利普：金发骑士，蓝罩袍、持盾 | 4134×5846 · 2.0 MB | 塞西尔：伟人肖像 ICON_GREAT_PERSON_INDIVIDUAL_TSOD_CE_SIR_PHILIP | `TSODCecilEmpire/imgs/菲利普.jpg` |
| <img src="人物/赫蒂·塞西尔.jpeg" width="120" alt="赫蒂·塞西尔.jpeg"> | [赫蒂·塞西尔.jpeg](<人物/赫蒂·塞西尔.jpeg>) | 赫蒂·塞西尔：红裙持长杖，纸页飞舞（百度百科图） | 1925×2533 · 539 KB | 塞西尔：伟人肖像 ICON_GREAT_PERSON_INDIVIDUAL_TSOD_CE_HETTIE_CECIL | `TSODCecilEmpire/imgs/赫蒂·塞西尔.jpeg` |
| <img src="人物/黑暗女教长贝尔提拉.jpg" width="120" alt="黑暗女教长贝尔提拉.jpg"> | [黑暗女教长贝尔提拉.jpg](<人物/黑暗女教长贝尔提拉.jpg>) | 黑暗女教长贝尔提拉：黑绿长发、深色长裙，雷电背景 | 884×1357 · 126 KB |  | `TSODTyphonEmpire/images/黑暗女教长贝尔提拉.jpg` |

### 地点与场景（20）

城市、地点、场景插画与黑白场景速写。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="地点与场景/上层塔尔隆德-神殿.jpg" width="120" alt="上层塔尔隆德-神殿.jpg"> | [上层塔尔隆德-神殿.jpg](<地点与场景/上层塔尔隆德-神殿.jpg>) | 上层塔尔隆德神殿：金色尖刺环绕，红毯通往殿门 | 2560×1440 · 424 KB |  | `TSODCecilEmpire/imgs/上层塔尔隆德-神殿.jpg` |
| <img src="地点与场景/上层塔尔隆德设定更新，云顶神殿.jpg" width="120" alt="上层塔尔隆德设定更新，云顶神殿.jpg"> | [上层塔尔隆德设定更新，云顶神殿.jpg](<地点与场景/上层塔尔隆德设定更新，云顶神殿.jpg>) | 上层塔尔隆德云顶神殿：云雾中的光球与神殿内部 | 2549×1277 · 282 KB |  | `TSODCecilEmpire/imgs/上层塔尔隆德设定更新，云顶神殿.jpg`；去重删掉：`TSODTyphonEmpire/images/上层塔尔隆德云顶神殿.jpg` |
| <img src="地点与场景/场景-联盟成立-誓约石环.jpg" width="120" alt="场景-联盟成立-誓约石环.jpg"> | [场景-联盟成立-誓约石环.jpg](<地点与场景/场景-联盟成立-誓约石环.jpg>) | 联盟成立·誓约石环：兜帽人坐在石环边，远处水晶塔 | 2407×1347 · 267 KB | 白银帝国：女王外形参考（docs/research/queen-visual-reference.md） | `TSODCecilEmpire/imgs/场景-联盟成立-誓约石环.jpg`；去重删掉：`TSODTyphonEmpire/images/誓约石环.jpg` |
| <img src="地点与场景/场景——旧时代的骑士们.jpg" width="120" alt="场景——旧时代的骑士们.jpg"> | [场景——旧时代的骑士们.jpg](<地点与场景/场景——旧时代的骑士们.jpg>) | 旧时代的骑士们：雾中骑马擎旗的骑士（黑白） | 753×1350 · 74 KB | 塞西尔：巨作《烽火》的海报图标 ICON_GREATWORK_TSOD_CE_BEACON_FIRE | `TSODCecilEmpire/imgs/场景——旧时代的骑士们.jpg`；去重删掉：`TSODTyphonEmpire/images/场景——旧时代的骑士们.jpg` |
| <img src="地点与场景/场景速写-防线.jpg" width="120" alt="场景速写-防线.jpg"> | [场景速写-防线.jpg](<地点与场景/场景速写-防线.jpg>) | 场景速写·防线：高塔探照灯照向雾中原野（黑白） | 4516×2500 · 4.6 MB |  | `TSODCecilEmpire/imgs/场景速写-防线.jpg` |
| <img src="地点与场景/场景速写-防线2.jpg" width="120" alt="场景速写-防线2.jpg"> | [场景速写-防线2.jpg](<地点与场景/场景速写-防线2.jpg>) | 场景速写·防线 2：雷电中的巨型机械与飞行器（黑白） | 4516×2500 · 3.9 MB |  | `TSODCecilEmpire/imgs/场景速写-防线2.jpg` |
| <img src="地点与场景/场景速写——旧日农庄.jpg" width="120" alt="场景速写——旧日农庄.jpg"> | [场景速写——旧日农庄.jpg](<地点与场景/场景速写——旧日农庄.jpg>) | 场景速写·旧日农庄：风车、马匹与栅栏（黑白） | 2160×1080 · 1.3 MB |  | `TSODCecilEmpire/imgs/场景速写——旧日农庄.jpg` |
| <img src="地点与场景/场景速写——魔能列车穿过原野.jpg" width="120" alt="场景速写——魔能列车穿过原野.jpg"> | [场景速写——魔能列车穿过原野.jpg](<地点与场景/场景速写——魔能列车穿过原野.jpg>) | 场景速写·魔能列车穿过原野：石柱间的铁轨与骑马人（黑白） | 4417×2000 · 3.6 MB |  | `TSODCecilEmpire/imgs/场景速写——魔能列车穿过原野.jpg` |
| <img src="地点与场景/场景速写——魔能列车穿过原野2.jpg" width="120" alt="场景速写——魔能列车穿过原野2.jpg"> | [场景速写——魔能列车穿过原野2.jpg](<地点与场景/场景速写——魔能列车穿过原野2.jpg>) | 场景速写·魔能列车穿过原野 2：巨柱下的旅人与狗（黑白） | 4417×2000 · 3.4 MB | 塞西尔：巨作《移民》的海报图标 ICON_GREATWORK_TSOD_CE_IMMIGRANTS | `TSODCecilEmpire/imgs/场景速写——魔能列车穿过原野2.jpg` |
| <img src="地点与场景/场景速写更新——魔能列车·旅途2.jpg" width="120" alt="场景速写更新——魔能列车·旅途2.jpg"> | [场景速写更新——魔能列车·旅途2.jpg](<地点与场景/场景速写更新——魔能列车·旅途2.jpg>) | 场景速写·魔能列车·旅途 2：车站大厅里戴礼帽的男子与旅客（黑白） | 4000×2000 · 3.0 MB |  | `TSODCecilEmpire/imgs/场景速写更新——魔能列车·旅途2.jpg` |
| <img src="地点与场景/塞西尔城-帝国计算中心与观景台前启动中的全息投影.jpg" width="120" alt="塞西尔城-帝国计算中心与观景台前启动中的全息投影.jpg"> | [塞西尔城-帝国计算中心与观景台前启动中的全息投影.jpg](<地点与场景/塞西尔城-帝国计算中心与观景台前启动中的全息投影.jpg>) | 塞西尔城：帝国计算中心与观景台前启动中的全息投影 | 2713×1306 · 281 KB |  | `TSODCecilEmpire/imgs/塞西尔城-帝国计算中心与观景台前启动中的全息投影.jpg` |
| <img src="地点与场景/奥尔德南%20冬日%20修图.jpg" width="120" alt="奥尔德南 冬日 修图.jpg"> | [奥尔德南 冬日 修图.jpg](<地点与场景/奥尔德南 冬日 修图.jpg>) | 奥尔德南冬日街景的修图版：去掉了前景戴礼帽的男子，画幅 2:1 | 2880×1440 · 2.7 MB | 提丰：载入画面背景 LEADER_TSOD_ROSETTA_AUGUSTUS_LOADING_BACKGROUND | `TSODTyphonEmpire/images/奥尔德南 冬日 修图.jpg` |
| <img src="地点与场景/奥尔德南%20冬日.jpg" width="120" alt="奥尔德南 冬日.jpg"> | [奥尔德南 冬日.jpg](<地点与场景/奥尔德南 冬日.jpg>) | 奥尔德南冬日街景：乌鸦掠过，雪中行人，前景戴礼帽的男子 | 2558×1279 · 411 KB |  | `TSODTyphonEmpire/images/奥尔德南 冬日.jpg` |
| <img src="地点与场景/奥尔德南，雨夜，从燃石酸化工厂前的大道上驶过的马车.png" width="120" alt="奥尔德南，雨夜，从燃石酸化工厂前的大道上驶过的马车.png"> | [奥尔德南，雨夜，从燃石酸化工厂前的大道上驶过的马车.png](<地点与场景/奥尔德南，雨夜，从燃石酸化工厂前的大道上驶过的马车.png>) | 奥尔德南雨夜：燃石酸化工厂前大道上驶过的马车 | 2559×1399 · 2.6 MB | 提丰：领袖选择背景 LEADER_TSOD_ROSETTA_AUGUSTUS_BACKGROUND、燃石酸化工厂历史时刻 MOMENT_BUILDING_TSOD_BURNSTONE_WORKS | `TSODTyphonEmpire/images/奥尔德南，雨夜，从燃石酸化工厂前的大道上驶过的马车.png` |
| <img src="地点与场景/早期塞西尔士兵.jpg" width="120" alt="早期塞西尔士兵.jpg"> | [早期塞西尔士兵.jpg](<地点与场景/早期塞西尔士兵.jpg>) | 早期塞西尔士兵：风车下持长矛的士兵（黑白） | 5000×2500 · 4.5 MB |  | `TSODCecilEmpire/imgs/早期塞西尔士兵.jpg` |
| <img src="地点与场景/早期塞西尔士兵2.jpg" width="120" alt="早期塞西尔士兵2.jpg"> | [早期塞西尔士兵2.jpg](<地点与场景/早期塞西尔士兵2.jpg>) | 早期塞西尔士兵 2：风车前的两名士兵（黑白） | 5000×2500 · 4.7 MB |  | `TSODCecilEmpire/imgs/早期塞西尔士兵2.jpg` |
| <img src="地点与场景/永恒摇篮庇护下的塔尔隆德.jpg" width="120" alt="永恒摇篮庇护下的塔尔隆德.jpg"> | [永恒摇篮庇护下的塔尔隆德.jpg](<地点与场景/永恒摇篮庇护下的塔尔隆德.jpg>) | 永恒摇篮庇护下的塔尔隆德：发光的人影俯身照看摇篮（速写） | 1024×726 · 349 KB |  | `TSODTyphonEmpire/images/永恒摇篮庇护下的塔尔隆德.jpg` |
| <img src="地点与场景/海妖首都，安塔维恩，星舰坠毁区.jpg" width="120" alt="海妖首都，安塔维恩，星舰坠毁区.jpg"> | [海妖首都，安塔维恩，星舰坠毁区.jpg](<地点与场景/海妖首都，安塔维恩，星舰坠毁区.jpg>) | 海妖首都安塔维恩·星舰坠毁区：海上巨大的残骸与岛屿 | 7075×4608 · 2.5 MB |  | `TSODTyphonEmpire/images/海妖首都，安塔维恩，星舰坠毁区.jpg` |
| <img src="地点与场景/魔能列车·旅途.jpg" width="120" alt="魔能列车·旅途.jpg"> | [魔能列车·旅途.jpg](<地点与场景/魔能列车·旅途.jpg>) | 魔能列车·旅途：车窗上映出的女子侧脸（黑白） | 4000×2000 · 2.6 MB |  | `TSODCecilEmpire/imgs/魔能列车·旅途.jpg` |
| <img src="地点与场景/翡翠瀑布上的精灵圣城.png" width="120" alt="翡翠瀑布上的精灵圣城.png"> | [翡翠瀑布上的精灵圣城.png](<地点与场景/翡翠瀑布上的精灵圣城.png>) | 翡翠瀑布上的精灵圣城：浮空岩岛上的白石哥特城、绿穹顶亭台、拱桥与多级瀑布，黑底 | 1254×1254 · 2.1 MB | 白银：城市风貌参考，未用于贴图 | 参考，未用于贴图；用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「翡翠瀑布上的精灵圣城.png」 |

### 徽记与地图（7）

国旗、国徽与地图。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="徽记与地图/49ffcccf2b284bf4f344e1ddfea921b53461562356467987.jpg" width="120" alt="49ffcccf2b284bf4f344e1ddfea921b53461562356467987.jpg"> | [49ffcccf2b284bf4f344e1ddfea921b53461562356467987.jpg](<徽记与地图/49ffcccf2b284bf4f344e1ddfea921b53461562356467987.jpg>) | 白银帝国主岛手绘地图（中英标注：南方海峡、回流海岸、移民海岸、离岛、南大洋，白石城、风谷城、王城等） | 5142×3656 · 1.4 MB |  | `TSODCecilEmpire/imgs/49ffcccf2b284bf4f344e1ddfea921b53461562356467987.jpg` |
| <img src="徽记与地图/600eb00478ab0aeeb40c10263528afab3461562356467987.png" width="120" alt="600eb00478ab0aeeb40c10263528afab3461562356467987.png"> | [600eb00478ab0aeeb40c10263528afab3461562356467987.png](<徽记与地图/600eb00478ab0aeeb40c10263528afab3461562356467987.png>) | 大陆北部地图：北海、西大洋、宏伟之墙与刚铎废土 | 3550×1524 · 8.0 MB |  | `TSODCecilEmpire/imgs/600eb00478ab0aeeb40c10263528afab3461562356467987.png` |
| <img src="徽记与地图/a63f48979cd62e10a9b3f476685b85303461562356467987.png" width="120" alt="a63f48979cd62e10a9b3f476685b85303461562356467987.png"> | [a63f48979cd62e10a9b3f476685b85303461562356467987.png](<徽记与地图/a63f48979cd62e10a9b3f476685b85303461562356467987.png>) | 提丰帝国一带地图（带领地色块）：西接塞西尔帝国与刚铎废土，南为高岭王国，东临无尽汪洋 | 3717×3357 · 12.9 MB |  | `TSODCecilEmpire/imgs/a63f48979cd62e10a9b3f476685b85303461562356467987.png` |
| <img src="徽记与地图/b48edcf12d500f514a8f5a978a976aef1a40f321.jpg" width="120" alt="b48edcf12d500f514a8f5a978a976aef1a40f321.jpg"> | [b48edcf12d500f514a8f5a978a976aef1a40f321.jpg](<徽记与地图/b48edcf12d500f514a8f5a978a976aef1a40f321.jpg>) | 世界地图（羊皮纸）：中央大陆（中部刚铎废土）、北方塔尔隆德、永恒风暴与周边诸大陆 | 2062×1422 · 435 KB |  | `TSODCecilEmpire/imgs/b48edcf12d500f514a8f5a978a976aef1a40f321.jpg` |
| <img src="徽记与地图/d26e74dba2451b2938534fc72e3cade73461562356467987.png" width="120" alt="d26e74dba2451b2938534fc72e3cade73461562356467987.png"> | [d26e74dba2451b2938534fc72e3cade73461562356467987.png](<徽记与地图/d26e74dba2451b2938534fc72e3cade73461562356467987.png>) | 同一张提丰地图的底图（无领地色块） | 3717×3357 · 13.5 MB |  | `TSODCecilEmpire/imgs/d26e74dba2451b2938534fc72e3cade73461562356467987.png` |
| <img src="徽记与地图/提丰地图和国徽.jpg" width="120" alt="提丰地图和国徽.jpg"> | [提丰地图和国徽.jpg](<徽记与地图/提丰地图和国徽.jpg>) | 提丰帝国地图与国徽：右侧红黑旗上是四分盾加皇冠 | 3717×3357 · 3.3 MB | 提丰：国徽的盾形与互换色皇冠照它画（tools/make_art.py 的 emblem） | `TSODTyphonEmpire/images/提丰地图和国徽.jpg` |
| <img src="徽记与地图/洛伦五常.png" width="120" alt="洛伦五常.png"> | [洛伦五常.png](<徽记与地图/洛伦五常.png>) | 洛伦五常：五面国旗并列，带「Cecil Empire」「Silver Empire」等字样 | 1719×1074 · 2.3 MB | 白银帝国：旗面参考（docs/assets-needed.md A0） | `TSODCecilEmpire/imgs/洛伦五常.png` |

### 建筑与造物（15）

建筑、浮空要塞、载具与武器的设定稿。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="建筑与造物/441cbb86af0d4df3f99f0e8750f26dc1fe43362f.jpg" width="120" alt="441cbb86af0d4df3f99f0e8750f26dc1fe43362f.jpg"> | [441cbb86af0d4df3f99f0e8750f26dc1fe43362f.jpg](<建筑与造物/441cbb86af0d4df3f99f0e8750f26dc1fe43362f.jpg>) | 校准者-虹光炮设定稿（羊皮纸） | 2262×1354 · 568 KB |  | `TSODCecilEmpire/imgs/441cbb86af0d4df3f99f0e8750f26dc1fe43362f.jpg` |
| <img src="建筑与造物/57c9a50de27fe58a5dbac4a33ecf461d4c709593.jpg" width="120" alt="57c9a50de27fe58a5dbac4a33ecf461d4c709593.jpg"> | [57c9a50de27fe58a5dbac4a33ecf461d4c709593.jpg](<建筑与造物/57c9a50de27fe58a5dbac4a33ecf461d4c709593.jpg>) | 高文的本体：环绕洛伦星球的卫星轨道站（环形空间站与舰队） | 4000×2115 · 7.5 MB | 塞西尔：外交背景 LEADER_TSOD_GAWAIN_CECIL_DIPLOMACY_BACKGROUND（tools/make_art.py）、领袖背景（加工图 LEADER_TSOD_GAWAIN_CECIL_BACKGROUND.png） | `TSODCecilEmpire/imgs/57c9a50de27fe58a5dbac4a33ecf461d4c709593.jpg` |
| <img src="建筑与造物/7bf3087bly1gewtbt04phj20nh11qn38.jpg" width="120" alt="7bf3087bly1gewtbt04phj20nh11qn38.jpg"> | [7bf3087bly1gewtbt04phj20nh11qn38.jpg](<建筑与造物/7bf3087bly1gewtbt04phj20nh11qn38.jpg>) | 魔能方尖碑-基础型设定稿（羊皮纸） | 845×1358 · 242 KB | 塞西尔：魔力方尖碑历史时刻（加工图 MOMENT_BUILDING_TSOD_MANA_OBELISK.png）与图标的参考 | `TSODCecilEmpire/imgs/7bf3087bly1gewtbt04phj20nh11qn38.jpg` |
| <img src="建筑与造物/fe8f7110c347c6a7a5c0a13e9c521e8b1458fecf.jpg" width="120" alt="fe8f7110c347c6a7a5c0a13e9c521e8b1458fecf.jpg"> | [fe8f7110c347c6a7a5c0a13e9c521e8b1458fecf.jpg](<建筑与造物/fe8f7110c347c6a7a5c0a13e9c521e8b1458fecf.jpg>) | 没起飞的尘世黎明号：灰雾中地面上的巨大舰体与高塔，前景一人远望（黑白，带《黎明之剑》标）。库里没有它的副本；加工图 MOMENT_UNIT_TSOD_GORGON_PLATFORM.png 是从它裁的 | 2000×1000 · 859 KB | 塞西尔：戈尔贡平台旧版历史时刻（加工图 MOMENT_UNIT_TSOD_GORGON_PLATFORM.png） | `TSODCecilEmpire/imgs/fe8f7110c347c6a7a5c0a13e9c521e8b1458fecf.jpg` |
| <img src="建筑与造物/尘世黎明号-云端.jpg" width="120" alt="尘世黎明号-云端.jpg"> | [尘世黎明号-云端.jpg](<建筑与造物/尘世黎明号-云端.jpg>) | 尘世黎明号·云端：浮空要塞悬在原野上空（黑白） | 2000×1000 · 552 KB |  | `TSODCecilEmpire/imgs/尘世黎明号-云端.jpg` |
| <img src="建筑与造物/尘世黎明号.jpg" width="120" alt="尘世黎明号.jpg"> | [尘世黎明号.jpg](<建筑与造物/尘世黎明号.jpg>) | 尘世黎明号：浮空要塞（黑白） | 1367×969 · 422 KB |  | `TSODCecilEmpire/imgs/尘世黎明号.jpg` |
| <img src="建筑与造物/尘世黎明号2.jpg" width="120" alt="尘世黎明号2.jpg"> | [尘世黎明号2.jpg](<建筑与造物/尘世黎明号2.jpg>) | 尘世黎明号 2：浮空要塞与舰体局部（黑白） | 1248×869 · 417 KB |  | `TSODCecilEmpire/imgs/尘世黎明号2.jpg` |
| <img src="建筑与造物/尘世黎明号3.jpg" width="120" alt="尘世黎明号3.jpg"> | [尘世黎明号3.jpg](<建筑与造物/尘世黎明号3.jpg>) | 尘世黎明号 3：云中的巨大舰体下方（黑白） | 2000×1365 · 385 KB |  | `TSODCecilEmpire/imgs/尘世黎明号3.jpg` |
| <img src="建筑与造物/尘世黎明号4.jpg" width="120" alt="尘世黎明号4.jpg"> | [尘世黎明号4.jpg](<建筑与造物/尘世黎明号4.jpg>) | 尘世黎明号 4：护盾下的六边形浮空要塞与装着合成脑的穹顶飞行器（彩色） | 2931×2000 · 2.2 MB | 塞西尔：戈尔贡平台历史时刻 MOMENT_UNIT_TSOD_GORGON_PLATFORM | `TSODCecilEmpire/imgs/尘世黎明号4.jpg` |
| <img src="建筑与造物/战锤坦克.jpg" width="120" alt="战锤坦克.jpg"> | [战锤坦克.jpg](<建筑与造物/战锤坦克.jpg>) | 战锤-I 主战坦克设定稿（羊皮纸） | 2264×1352 · 767 KB |  | `TSODTyphonEmpire/images/战锤坦克.jpg`；去重删掉：`TSODCecilEmpire/imgs/d422f1d630c6c674aba44199556fe526f5e8ffc9.jpg` |
| <img src="建筑与造物/正在飞过森林上空的尘世黎明号.jpg" width="120" alt="正在飞过森林上空的尘世黎明号.jpg"> | [正在飞过森林上空的尘世黎明号.jpg](<建筑与造物/正在飞过森林上空的尘世黎明号.jpg>) | 正在飞过森林上空的尘世黎明号（彩色，森林仰视） | 4020×2500 · 3.0 MB | 白银帝国：借作背景（docs/art-production-plan.md） | `TSODCecilEmpire/imgs/正在飞过森林上空的尘世黎明号.jpg` |
| <img src="建筑与造物/法师塔.jpg" width="120" alt="法师塔.jpg"> | [法师塔.jpg](<建筑与造物/法师塔.jpg>) | 法师塔：环绕光环的白塔俯瞰城市（塞西尔的法师塔） | 2709×1348 · 266 KB | 提丰：法师塔历史时刻 MOMENT_DISTRICT_TSOD_MAGE_TOWER（用户同意借用一段塔身） | `TSODTyphonEmpire/images/法师塔.jpg` |
| <img src="建筑与造物/炮台.jpg" width="120" alt="炮台.jpg"> | [炮台.jpg](<建筑与造物/炮台.jpg>) | 炮台：雾中的巨炮工事（黑白） | 1363×964 · 222 KB |  | `TSODCecilEmpire/imgs/炮台.jpg` |
| <img src="建筑与造物/龙骑兵.jpg" width="120" alt="龙骑兵.jpg"> | [龙骑兵.jpg](<建筑与造物/龙骑兵.jpg>) | 龙骑兵-I 型空战机设定稿（羊皮纸） | 5086×3042 · 2.7 MB |  | `TSODTyphonEmpire/images/龙骑兵.jpg` |
| <img src="建筑与造物/璀璨精灵高塔观测台.png" width="120" alt="璀璨精灵高塔观测台.png"> | [璀璨精灵高塔观测台.png](<建筑与造物/璀璨精灵高塔观测台.png>) | 璀璨精灵高塔观测台：白石金饰塔身与翡翠窗，塔顶金色尖塔，立在长满青苔的岩石上，黑底 | 1254×1254 · 1.3 MB | 白银：监视塔的另一版，未用于贴图 | 参考，未用于贴图；用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「璀璨精灵高塔观测台.png」 |

### 小说（8）

《黎明之剑》全文（6 卷 txt + epub）、英文译本（`英文版/`，同样六卷，对章方法和译名表见其 README）与命名清单。

| 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|
| [1-《黎明之剑》（校对版全本）作者：远瞳.txt](<小说/1-《黎明之剑》（校对版全本）作者：远瞳.txt>) | 《黎明之剑》校对版全本 txt，第 1 卷（UTF-8，可 grep） | 3.1 MB | 白银帝国 tools/build_*_document.py、validate_docs.py 读这六卷 | `TSODCecilEmpire/refs/1-《黎明之剑》（校对版全本）作者：远瞳.txt` |
| [2-《黎明之剑》（校对版全本）作者：远瞳.txt](<小说/2-《黎明之剑》（校对版全本）作者：远瞳.txt>) | 《黎明之剑》校对版全本 txt，第 2 卷（UTF-8，可 grep） | 3.1 MB | 白银帝国 tools/build_*_document.py、validate_docs.py 读这六卷 | `TSODCecilEmpire/refs/2-《黎明之剑》（校对版全本）作者：远瞳.txt` |
| [3-《黎明之剑》（校对版全本）作者：远瞳.txt](<小说/3-《黎明之剑》（校对版全本）作者：远瞳.txt>) | 《黎明之剑》校对版全本 txt，第 3 卷（UTF-8，可 grep） | 2.7 MB | 白银帝国 tools/build_*_document.py、validate_docs.py 读这六卷 | `TSODCecilEmpire/refs/3-《黎明之剑》（校对版全本）作者：远瞳.txt` |
| [4-《黎明之剑》（校对版全本）作者：远瞳.txt](<小说/4-《黎明之剑》（校对版全本）作者：远瞳.txt>) | 《黎明之剑》校对版全本 txt，第 4 卷（UTF-8，可 grep） | 3.1 MB | 白银帝国 tools/build_*_document.py、validate_docs.py 读这六卷 | `TSODCecilEmpire/refs/4-《黎明之剑》（校对版全本）作者：远瞳.txt` |
| [5-《黎明之剑》（校对版全本）作者：远瞳.txt](<小说/5-《黎明之剑》（校对版全本）作者：远瞳.txt>) | 《黎明之剑》校对版全本 txt，第 5 卷（UTF-8，可 grep） | 3.8 MB | 白银帝国 tools/build_*_document.py、validate_docs.py 读这六卷 | `TSODCecilEmpire/refs/5-《黎明之剑》（校对版全本）作者：远瞳.txt` |
| [6-《黎明之剑》（校对版全本）作者：远瞳.txt](<小说/6-《黎明之剑》（校对版全本）作者：远瞳.txt>) | 《黎明之剑》校对版全本 txt，第 6 卷（UTF-8，可 grep） | 3.9 MB | 白银帝国 tools/build_*_document.py、validate_docs.py 读这六卷 | `TSODCecilEmpire/refs/6-《黎明之剑》（校对版全本）作者：远瞳.txt` |
| [名字.md](<小说/名字.md>) | 命名清单：各国城市名、人名等（附正则） | 2 KB | 取城市名 | `TSODCecilEmpire/refs/名字.md` |
| [黎明之剑.epub](<小说/黎明之剑.epub>) | 《黎明之剑》全本电子书 | 10.8 MB | 查人名、地名 | `Civ6 modding/黎明之剑.epub` |

### 模组/塞西尔帝国/图标源图（11）

塞西尔照 docs/icon-prompts.md 生成的源图，tools/make_art.py 直接读。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="模组/塞西尔帝国/图标源图/gorgon_mod_combat.png" width="120" alt="gorgon_mod_combat.png"> | [gorgon_mod_combat.png](<模组/塞西尔帝国/图标源图/gorgon_mod_combat.png>) | 戈尔贡「作战火控型」卡片图标源图：UnitActions 银灰样式，战术准星环与倾斜穿甲箭矢 | 1024×1024 | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塞西尔帝国/图标源图/gorgon_mod_farm.png" width="120" alt="gorgon_mod_farm.png"> | [gorgon_mod_farm.png](<模组/塞西尔帝国/图标源图/gorgon_mod_farm.png>) | 戈尔贡「云底种田型」卡片图标源图：UnitActions 银灰样式，分层云台、向上的吊运箭头与麦穗 | 1024×1024 | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塞西尔帝国/图标源图/gorgon_mod_support.png" width="120" alt="gorgon_mod_support.png"> | [gorgon_mod_support.png](<模组/塞西尔帝国/图标源图/gorgon_mod_support.png>) | 戈尔贡「防守基建型」卡片图标源图：UnitActions 银灰样式，垛口棱堡盾与双层上向护盾山纹 | 1024×1024 | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塞西尔帝国/图标源图/gorgon_refit.png" width="120" alt="gorgon_refit.png"> | [gorgon_refit.png](<模组/塞西尔帝国/图标源图/gorgon_refit.png>) | 戈尔贡「模块整备」按钮图标源图：UnitActions 银灰样式，双弧旋换箭头、六角模块甲板与斜置扳手 | 1024×1024 | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塞西尔帝国/图标源图/project_dawn_115.png" width="120" alt="project_dawn_115.png"> | [project_dawn_115.png](<模组/塞西尔帝国/图标源图/project_dawn_115.png>) | 「115号工程：尘世黎明号」项目图标源图：Projects256 银灰深青样式，轨道飞舰与双道链路波弧 | 1024×1024 | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塞西尔帝国/图标源图/promotion_master_thief.jpg" width="120" alt="promotion_master_thief.jpg"> | [promotion_master_thief.jpg](<模组/塞西尔帝国/图标源图/promotion_master_thief.jpg>) | 晋升「南境盗圣」图案：白底黑剪影（用户原图名「南境盗圣 · 1 铜」） | 2048×2048 · 445 KB | 塞西尔：tools/make_art.py 读它做 ICON_PROMOTION_TSOD_CE_MASTER_THIEF_32 | `TSODCecilEmpire/imgs/icons/promotion_master_thief.jpg`；去重删掉：`TSODCecilEmpire/imgs/南境盗圣 · 1 铜.jpg` |
| <img src="模组/塞西尔帝国/图标源图/promotion_night_mistress.jpg" width="120" alt="promotion_night_mistress.jpg"> | [promotion_night_mistress.jpg](<模组/塞西尔帝国/图标源图/promotion_night_mistress.jpg>) | 晋升「夜幕之城的女主人」图案：白底黑剪影（用户原图名「夜幕之城的女主人 · 3 金」） | 2048×2048 · 806 KB | 塞西尔：tools/make_art.py 读它做 ICON_PROMOTION_TSOD_CE_NIGHT_MISTRESS_32 | `TSODCecilEmpire/imgs/icons/promotion_night_mistress.jpg`；去重删掉：`TSODCecilEmpire/imgs/夜幕之城的女主人.jpg` |
| <img src="模组/塞西尔帝国/图标源图/promotion_shadow_chosen.jpg" width="120" alt="promotion_shadow_chosen.jpg"> | [promotion_shadow_chosen.jpg](<模组/塞西尔帝国/图标源图/promotion_shadow_chosen.jpg>) | 晋升「暗夜神选」图案：白底黑剪影（用户原图名「暗夜神选 · 3 金」） | 2048×2048 · 473 KB | 塞西尔：tools/make_art.py 读它做 ICON_PROMOTION_TSOD_CE_SHADOW_CHOSEN_32 | `TSODCecilEmpire/imgs/icons/promotion_shadow_chosen.jpg`；去重删掉：`TSODCecilEmpire/imgs/暗夜神选 · 3 金.jpg` |
| <img src="模组/塞西尔帝国/图标源图/promotion_shadow_creature.jpg" width="120" alt="promotion_shadow_creature.jpg"> | [promotion_shadow_creature.jpg](<模组/塞西尔帝国/图标源图/promotion_shadow_creature.jpg>) | 晋升「暗影生物」图案：白底黑剪影（用户原图名「暗影生物 · 2 银」） | 2048×2048 · 787 KB | 塞西尔：tools/make_art.py 读它做 ICON_PROMOTION_TSOD_CE_SHADOW_CREATURE_32 | `TSODCecilEmpire/imgs/icons/promotion_shadow_creature.jpg`；去重删掉：`TSODCecilEmpire/imgs/暗影生物 · 2 银.jpg` |
| <img src="模组/塞西尔帝国/图标源图/promotion_shadow_realm.jpg" width="120" alt="promotion_shadow_realm.jpg"> | [promotion_shadow_realm.jpg](<模组/塞西尔帝国/图标源图/promotion_shadow_realm.jpg>) | 晋升「暗影视界」图案：白底黑剪影（用户原图名「暗影视界 · 1 铜」） | 2048×2048 · 1.2 MB | 塞西尔：tools/make_art.py 读它做 ICON_PROMOTION_TSOD_CE_SHADOW_REALM_32 | `TSODCecilEmpire/imgs/icons/promotion_shadow_realm.jpg`；去重删掉：`TSODCecilEmpire/imgs/暗影视界 · 1 铜.jpg` |
| <img src="模组/塞西尔帝国/图标源图/promotion_tavern_queen.jpg" width="120" alt="promotion_tavern_queen.jpg"> | [promotion_tavern_queen.jpg](<模组/塞西尔帝国/图标源图/promotion_tavern_queen.jpg>) | 晋升「酒馆女王」图案：白底黑剪影（用户原图名「酒馆女王 · 2 银」） | 2048×2048 · 1.2 MB | 塞西尔：tools/make_art.py 读它做 ICON_PROMOTION_TSOD_CE_TAVERN_QUEEN_32 | `TSODCecilEmpire/imgs/icons/promotion_tavern_queen.jpg`；去重删掉：`TSODCecilEmpire/imgs/酒馆女王 · 2 银.jpg` |

### 模组/塞西尔帝国/加工图（27）

塞西尔的抠图、各贴图母图、封面 PSD 与旧导出图。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="模组/塞西尔帝国/加工图/FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL-1.png" width="120" alt="FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL-1.png"> | [FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL-1.png](<模组/塞西尔帝国/加工图/FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL-1.png>) | 高文与琥珀的抠图（透明底），取自人物/c255074c….jpg | 1600×3200 · 3.3 MB |  | `TSODCecilEmpire/imgs/Processed Images/FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL-1.png` |
| <img src="模组/塞西尔帝国/加工图/FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL.png" width="120" alt="FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL.png"> | [FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL.png](<模组/塞西尔帝国/加工图/FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL.png>) | 39×39 空白占位图（早期占位，已不用） | 39×39 · 1 KB |  | `TSODCecilEmpire/imgs/Processed Images/FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL.png`；去重删掉：`TSODCecilEmpire/imgs/Processed Images/LEADER_TSOD_GAWAIN_CECIL_LOADING_FOREGROUND.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_BUILDING_TSOD_MANA_OBELISK.png" width="120" alt="ICON_BUILDING_TSOD_MANA_OBELISK.png"> | [ICON_BUILDING_TSOD_MANA_OBELISK.png](<模组/塞西尔帝国/加工图/ICON_BUILDING_TSOD_MANA_OBELISK.png>) | 魔力方尖碑建筑图标母图（抠图，取自草图与生成图/dfea27b1….webp） | 905×905 · 944 KB | 塞西尔：ICON_BUILDING_TSOD_MANA_OBELISK_* | `TSODCecilEmpire/imgs/Processed Images/ICON_BUILDING_TSOD_MANA_OBELISK.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_CIVILIZATION_CECIL_EMPIRE-scout.png" width="120" alt="ICON_CIVILIZATION_CECIL_EMPIRE-scout.png"> | [ICON_CIVILIZATION_CECIL_EMPIRE-scout.png](<模组/塞西尔帝国/加工图/ICON_CIVILIZATION_CECIL_EMPIRE-scout.png>) | 琥珀头像白剪影 | 435×435 · 11 KB |  | `TSODCecilEmpire/imgs/Processed Images/ICON_CIVILIZATION_CECIL_EMPIRE-scout.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_CIVILIZATION_TSOD_CECIL_EMPIRE-old.png" width="120" alt="ICON_CIVILIZATION_TSOD_CECIL_EMPIRE-old.png"> | [ICON_CIVILIZATION_TSOD_CECIL_EMPIRE-old.png](<模组/塞西尔帝国/加工图/ICON_CIVILIZATION_TSOD_CECIL_EMPIRE-old.png>) | 旧版文明徽记：剑与双三叉戟圆章，金线深蓝底 | 680×680 · 224 KB |  | `TSODCecilEmpire/imgs/Processed Images/ICON_CIVILIZATION_TSOD_CECIL_EMPIRE-old.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_CIVILIZATION_TSOD_CECIL_EMPIRE.png" width="120" alt="ICON_CIVILIZATION_TSOD_CECIL_EMPIRE.png"> | [ICON_CIVILIZATION_TSOD_CECIL_EMPIRE.png](<模组/塞西尔帝国/加工图/ICON_CIVILIZATION_TSOD_CECIL_EMPIRE.png>) | 文明图标母图：白色交叉双剑与新月轮 | 640×640 · 30 KB | 塞西尔：ICON_CIVILIZATION_TSOD_CECIL_EMPIRE_* | `TSODCecilEmpire/imgs/Processed Images/ICON_CIVILIZATION_TSOD_CECIL_EMPIRE.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_LEADER_TSOD_GAWAIN_CECIL.png" width="120" alt="ICON_LEADER_TSOD_GAWAIN_CECIL.png"> | [ICON_LEADER_TSOD_GAWAIN_CECIL.png](<模组/塞西尔帝国/加工图/ICON_LEADER_TSOD_GAWAIN_CECIL.png>) | 领袖图标母图：高文圆形头像 | 256×256 · 92 KB | 塞西尔：ICON_LEADER_TSOD_GAWAIN_CECIL_* | `TSODCecilEmpire/imgs/Processed Images/ICON_LEADER_TSOD_GAWAIN_CECIL.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_RESOURCE_TSOD_CE_POTION.png" width="120" alt="ICON_RESOURCE_TSOD_CE_POTION.png"> | [ICON_RESOURCE_TSOD_CE_POTION.png](<模组/塞西尔帝国/加工图/ICON_RESOURCE_TSOD_CE_POTION.png>) | 药剂资源图标母图（紫色奢侈资源底板） | 256×256 · 33 KB | 塞西尔：ICON_RESOURCE_TSOD_CE_POTION_* | `TSODCecilEmpire/imgs/Processed Images/ICON_RESOURCE_TSOD_CE_POTION.png`；去重删掉：`TSODCecilEmpire/imgs/Processed Images/RESOURCE_TSOD_CE_POTION_22.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_RESOURCE_TSOD_CE_POTION_FOW.png" width="120" alt="ICON_RESOURCE_TSOD_CE_POTION_FOW.png"> | [ICON_RESOURCE_TSOD_CE_POTION_FOW.png](<模组/塞西尔帝国/加工图/ICON_RESOURCE_TSOD_CE_POTION_FOW.png>) | 药剂资源图标的战争迷雾版 | 256×256 · 45 KB | 塞西尔：ICON_RESOURCE_TSOD_CE_POTION_FOW_* | `TSODCecilEmpire/imgs/Processed Images/ICON_RESOURCE_TSOD_CE_POTION_FOW.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_UNIT_GORGON_PLATFORM_PORTRAIT.png" width="120" alt="ICON_UNIT_GORGON_PLATFORM_PORTRAIT.png"> | [ICON_UNIT_GORGON_PLATFORM_PORTRAIT.png](<模组/塞西尔帝国/加工图/ICON_UNIT_GORGON_PLATFORM_PORTRAIT.png>) | 戈尔贡平台单位肖像母图：浮空平台 | 1514×1515 · 2.4 MB | 塞西尔：ICON_UNIT_TSOD_GORGON_PLATFORM_PORTRAIT_* | `TSODCecilEmpire/imgs/Processed Images/ICON_UNIT_GORGON_PLATFORM_PORTRAIT.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_UNIT_TSOD_GORGON_PLATFORM.png" width="120" alt="ICON_UNIT_TSOD_GORGON_PLATFORM.png"> | [ICON_UNIT_TSOD_GORGON_PLATFORM.png](<模组/塞西尔帝国/加工图/ICON_UNIT_TSOD_GORGON_PLATFORM.png>) | 戈尔贡平台单位图标白剪影 | 843×843 · 38 KB | 塞西尔：ICON_UNIT_TSOD_GORGON_PLATFORM_* | `TSODCecilEmpire/imgs/Processed Images/ICON_UNIT_TSOD_GORGON_PLATFORM.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_UNIT_TSOD_SCOUT_AMBER-old.png" width="120" alt="ICON_UNIT_TSOD_SCOUT_AMBER-old.png"> | [ICON_UNIT_TSOD_SCOUT_AMBER-old.png](<模组/塞西尔帝国/加工图/ICON_UNIT_TSOD_SCOUT_AMBER-old.png>) | 旧版琥珀单位图标白剪影（带花纹） | 815×815 · 153 KB |  | `TSODCecilEmpire/imgs/Processed Images/ICON_UNIT_TSOD_SCOUT_AMBER-old.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT.png" width="120" alt="ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT.png"> | [ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT.png](<模组/塞西尔帝国/加工图/ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT.png>) | 琥珀单位肖像母图（头像） | 293×293 · 114 KB | 塞西尔：ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT_* | `TSODCecilEmpire/imgs/Processed Images/ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT.png` |
| <img src="模组/塞西尔帝国/加工图/ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT_pre.png" width="120" alt="ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT_pre.png"> | [ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT_pre.png](<模组/塞西尔帝国/加工图/ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT_pre.png>) | 琥珀单位肖像的早期版本（头像抠图） | 324×324 · 129 KB |  | `TSODCecilEmpire/imgs/ICON_UNIT_TSOD_SCOUT_AMBER_PORTRAIT_pre.png` |
| <img src="模组/塞西尔帝国/加工图/LEADER_TSOD_GAWAIN_CECIL_BACKGROUND.png" width="120" alt="LEADER_TSOD_GAWAIN_CECIL_BACKGROUND.png"> | [LEADER_TSOD_GAWAIN_CECIL_BACKGROUND.png](<模组/塞西尔帝国/加工图/LEADER_TSOD_GAWAIN_CECIL_BACKGROUND.png>) | 领袖背景母图：太空行星场景（建筑与造物/57c9a50d….jpg 的裁切） | 4000×2000 · 14.6 MB | 塞西尔：LEADER_TSOD_GAWAIN_CECIL_BACKGROUND | `TSODCecilEmpire/imgs/Processed Images/LEADER_TSOD_GAWAIN_CECIL_BACKGROUND.png` |
| <img src="模组/塞西尔帝国/加工图/LEADER_TSOD_GAWAIN_CECIL_DIPLOMACY_BACKGROUND.png" width="120" alt="LEADER_TSOD_GAWAIN_CECIL_DIPLOMACY_BACKGROUND.png"> | [LEADER_TSOD_GAWAIN_CECIL_DIPLOMACY_BACKGROUND.png](<模组/塞西尔帝国/加工图/LEADER_TSOD_GAWAIN_CECIL_DIPLOMACY_BACKGROUND.png>) | 旧版外交背景：横幅 aEChaBZ.jpg 的裁切（已被 tools/make_art.py 的太空背景取代） | 1920×960 · 2.0 MB |  | `TSODCecilEmpire/imgs/Processed Images/LEADER_TSOD_GAWAIN_CECIL_DIPLOMACY_BACKGROUND.png` |
| <img src="模组/塞西尔帝国/加工图/LEADER_TSOD_GAWAIN_CECIL_LOADING_BACKGROUND.png" width="120" alt="LEADER_TSOD_GAWAIN_CECIL_LOADING_BACKGROUND.png"> | [LEADER_TSOD_GAWAIN_CECIL_LOADING_BACKGROUND.png](<模组/塞西尔帝国/加工图/LEADER_TSOD_GAWAIN_CECIL_LOADING_BACKGROUND.png>) | 载入画面背景母图：群像 3EMoJ5c.jpg 裁成 2:1 | 2139×1067 · 2.2 MB | 塞西尔：LEADER_TSOD_GAWAIN_CECIL_LOADING_BACKGROUND | `TSODCecilEmpire/imgs/Processed Images/LEADER_TSOD_GAWAIN_CECIL_LOADING_BACKGROUND.png` |
| <img src="模组/塞西尔帝国/加工图/LEADER_TSOD_GAWAIN_CECIL_NEUTRAL-1.png" width="120" alt="LEADER_TSOD_GAWAIN_CECIL_NEUTRAL-1.png"> | [LEADER_TSOD_GAWAIN_CECIL_NEUTRAL-1.png](<模组/塞西尔帝国/加工图/LEADER_TSOD_GAWAIN_CECIL_NEUTRAL-1.png>) | 坐姿高文抠图（透明底），取自人物/8ab7bc05….jpg | 2048×4096 · 4.0 MB | 塞西尔：tools/make_art.py 读它做外交备用立绘 FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL | `TSODCecilEmpire/imgs/Processed Images/LEADER_TSOD_GAWAIN_CECIL_NEUTRAL-1.png` |
| <img src="模组/塞西尔帝国/加工图/LEADER_TSOD_GAWAIN_CECIL_NEUTRAL.png" width="120" alt="LEADER_TSOD_GAWAIN_CECIL_NEUTRAL.png"> | [LEADER_TSOD_GAWAIN_CECIL_NEUTRAL.png](<模组/塞西尔帝国/加工图/LEADER_TSOD_GAWAIN_CECIL_NEUTRAL.png>) | 立姿高文抠图（透明底，731×1461），取自人物/3f04f025….jpg | 731×1461 · 1.2 MB | 塞西尔：tools/make_art.py 读它做开局与载入立绘 LEADER_TSOD_GAWAIN_CECIL_NEUTRAL / _LOADING_FOREGROUND | `TSODCecilEmpire/imgs/Processed Images/LEADER_TSOD_GAWAIN_CECIL_NEUTRAL.png` |
| <img src="模组/塞西尔帝国/加工图/LOYALTY_OVERLAY_TSOD_CECIL_EMPIRE.png" width="120" alt="LOYALTY_OVERLAY_TSOD_CECIL_EMPIRE.png"> | [LOYALTY_OVERLAY_TSOD_CECIL_EMPIRE.png](<模组/塞西尔帝国/加工图/LOYALTY_OVERLAY_TSOD_CECIL_EMPIRE.png>) | 忠诚度警告贴图母图（512，白色徽记加暗色光晕） | 512×512 · 99 KB | 塞西尔：LOYALTY_OVERLAY_TSOD_CECIL_EMPIRE | `TSODCecilEmpire/imgs/Processed Images/LOYALTY_OVERLAY_TSOD_CECIL_EMPIRE.png` |
| <img src="模组/塞西尔帝国/加工图/LOYALTY_PRESSURE_TSOD_CECIL_EMPIRE.png" width="120" alt="LOYALTY_PRESSURE_TSOD_CECIL_EMPIRE.png"> | [LOYALTY_PRESSURE_TSOD_CECIL_EMPIRE.png](<模组/塞西尔帝国/加工图/LOYALTY_PRESSURE_TSOD_CECIL_EMPIRE.png>) | 忠诚度压力指针母图（128，白色徽记） | 128×128 · 5 KB | 塞西尔：LOYALTY_PRESSURE_TSOD_CECIL_EMPIRE | `TSODCecilEmpire/imgs/Processed Images/LOYALTY_PRESSURE_TSOD_CECIL_EMPIRE.png` |
| <img src="模组/塞西尔帝国/加工图/MOMENT_BUILDING_TSOD_MANA_OBELISK.png" width="120" alt="MOMENT_BUILDING_TSOD_MANA_OBELISK.png"> | [MOMENT_BUILDING_TSOD_MANA_OBELISK.png](<模组/塞西尔帝国/加工图/MOMENT_BUILDING_TSOD_MANA_OBELISK.png>) | 魔力方尖碑历史时刻（456×332，魔能方尖碑设定稿的裁切） | 456×332 · 302 KB | 塞西尔：MOMENT_BUILDING_TSOD_MANA_OBELISK | `TSODCecilEmpire/imgs/Processed Images/MOMENT_BUILDING_TSOD_MANA_OBELISK.png` |
| <img src="模组/塞西尔帝国/加工图/MOMENT_UNIT_TSOD_GORGON_PLATFORM.png" width="120" alt="MOMENT_UNIT_TSOD_GORGON_PLATFORM.png"> | [MOMENT_UNIT_TSOD_GORGON_PLATFORM.png](<模组/塞西尔帝国/加工图/MOMENT_UNIT_TSOD_GORGON_PLATFORM.png>) | 戈尔贡平台旧版历史时刻（灰雾巨墙的裁切，已换成尘世黎明号 4） | 456×332 · 139 KB |  | `TSODCecilEmpire/imgs/Processed Images/MOMENT_UNIT_TSOD_GORGON_PLATFORM.png` |
| <img src="模组/塞西尔帝国/加工图/MOMENT_UNIT_TSOD_SCOUT_AMBER.png" width="120" alt="MOMENT_UNIT_TSOD_SCOUT_AMBER.png"> | [MOMENT_UNIT_TSOD_SCOUT_AMBER.png](<模组/塞西尔帝国/加工图/MOMENT_UNIT_TSOD_SCOUT_AMBER.png>) | 琥珀侦察兵历史时刻（456×332，高文与琥珀的裁切） | 456×332 · 266 KB | 塞西尔：MOMENT_UNIT_TSOD_SCOUT_AMBER | `TSODCecilEmpire/imgs/Processed Images/MOMENT_UNIT_TSOD_SCOUT_AMBER.png` |
| — | [TSOD Cecil Empire.psd](<模组/塞西尔帝国/加工图/TSOD Cecil Empire.psd>) | 封面 PSD（4 个图层：底图、底框、「黎明之剑：塞西尔帝国」、「TSOD: Cecil Empire」） | 4134×4134 · 51.0 MB | 塞西尔：创意工坊封面 | `TSODCecilEmpire/imgs/TSOD Cecil Empire.psd` |
| <img src="模组/塞西尔帝国/加工图/TSODCecilEmpire.jpg" width="120" alt="TSODCecilEmpire.jpg"> | [TSODCecilEmpire.jpg](<模组/塞西尔帝国/加工图/TSODCecilEmpire.jpg>) | 旧版封面导出（1080×1080，标题错拼成「Cicil」） | 1080×1080 · 679 KB |  | `TSODCecilEmpire/imgs/Processed Images/TSODCecilEmpire.jpg` |
| <img src="模组/塞西尔帝国/加工图/previewfile_1865655620.jpg" width="120" alt="previewfile_1865655620.jpg"> | [previewfile_1865655620.jpg](<模组/塞西尔帝国/加工图/previewfile_1865655620.jpg>) | 创意工坊预览图：高文与琥珀的方形裁切 | 1058×1058 · 617 KB | 塞西尔：创意工坊预览 | `TSODCecilEmpire/imgs/previewfile_1865655620.jpg` |

### 模组/塞西尔帝国/草图与生成图（10）

塞西尔图标的 AI 生成草稿。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| — | [37f66f80-2186-4b50-9dfa-cd33d3c5ca6c.psd](<模组/塞西尔帝国/草图与生成图/37f66f80-2186-4b50-9dfa-cd33d3c5ca6c.psd>) | 琥珀剪影图标的 PSD（815×815，3 个图层：头像与两侧弯刃） | 815×815 · 1.0 MB |  | `TSODCecilEmpire/imgs/37f66f80-2186-4b50-9dfa-cd33d3c5ca6c.psd` |
| <img src="模组/塞西尔帝国/草图与生成图/37f66f80-2186-4b50-9dfa-cd33d3c5ca6c.webp" width="120" alt="37f66f80-2186-4b50-9dfa-cd33d3c5ca6c.webp"> | [37f66f80-2186-4b50-9dfa-cd33d3c5ca6c.webp](<模组/塞西尔帝国/草图与生成图/37f66f80-2186-4b50-9dfa-cd33d3c5ca6c.webp>) | 琥珀剪影图标：黑色圆角方块上的白色头像与新月 | 1024×1024 · 31 KB |  | `TSODCecilEmpire/imgs/37f66f80-2186-4b50-9dfa-cd33d3c5ca6c.webp` |
| <img src="模组/塞西尔帝国/草图与生成图/4c76c254-f249-4359-8695-b25a87fb370b.webp" width="120" alt="4c76c254-f249-4359-8695-b25a87fb370b.webp"> | [4c76c254-f249-4359-8695-b25a87fb370b.webp](<模组/塞西尔帝国/草图与生成图/4c76c254-f249-4359-8695-b25a87fb370b.webp>) | 白色新月匕首图案（灰底） | 1024×1024 · 12 KB |  | `TSODCecilEmpire/imgs/4c76c254-f249-4359-8695-b25a87fb370b.webp` |
| <img src="模组/塞西尔帝国/草图与生成图/548ea9c4-37ea-4475-a443-9fd0b20f6e08.webp" width="120" alt="548ea9c4-37ea-4475-a443-9fd0b20f6e08.webp"> | [548ea9c4-37ea-4475-a443-9fd0b20f6e08.webp](<模组/塞西尔帝国/草图与生成图/548ea9c4-37ea-4475-a443-9fd0b20f6e08.webp>) | 文明徽记草稿：剑与双三叉戟圆章，金线深蓝底 | 1024×1024 · 40 KB |  | `TSODCecilEmpire/imgs/548ea9c4-37ea-4475-a443-9fd0b20f6e08.webp` |
| <img src="模组/塞西尔帝国/草图与生成图/DALL·E%202024-04-13%2002.24.01%20-%20Create%20a%20monochrome%20black%20and%20white%20icon%20of%20a%20military%20floating%20platform,%20further%20refining%20the%20previous%20style.%20The%20icon%20should%20feature%20a%20base%20shaped%20l.webp" width="120" alt="DALL·E 2024-04-13 02.24.01 - Create a monochrome black and white icon of a military floating platform, further refining the previous style. The icon should feature a base shaped l.webp"> | [DALL·E 2024-04-13 02.24.01 - Create a monochrome black and white icon of a military floating platform, further refining the previous style. The icon should feature a base shaped l.webp](<模组/塞西尔帝国/草图与生成图/DALL·E 2024-04-13 02.24.01 - Create a monochrome black and white icon of a military floating platform, further refining the previous style. The icon should feature a base shaped l.webp>) | DALL·E 生成的浮空平台黑白图标（戈尔贡平台单位图标的来源） | 1024×1024 · 66 KB |  | `TSODCecilEmpire/imgs/DALL·E 2024-04-13 02.24.01 - Create a monochrome black and white icon of a military floating platform, further refining the previous style. The icon should feature a base shaped l.webp` |
| <img src="模组/塞西尔帝国/草图与生成图/ICON_CIVILIZATION_CECIL_EMPIRE-nil.png" width="120" alt="ICON_CIVILIZATION_CECIL_EMPIRE-nil.png"> | [ICON_CIVILIZATION_CECIL_EMPIRE-nil.png](<模组/塞西尔帝国/草图与生成图/ICON_CIVILIZATION_CECIL_EMPIRE-nil.png>) | 同一徽记草稿的白色透明底版 | 1024×1024 · 112 KB |  | `TSODCecilEmpire/imgs/ICON_CIVILIZATION_CECIL_EMPIRE-nil.png` |
| <img src="模组/塞西尔帝国/草图与生成图/ICON_CIVILIZATION_CECIL_EMPIRE-null.png" width="120" alt="ICON_CIVILIZATION_CECIL_EMPIRE-null.png"> | [ICON_CIVILIZATION_CECIL_EMPIRE-null.png](<模组/塞西尔帝国/草图与生成图/ICON_CIVILIZATION_CECIL_EMPIRE-null.png>) | 文明徽记草稿：交叉双剑与新月轮，金色深蓝底（现用文明图标的来源） | 1024×1024 · 671 KB |  | `TSODCecilEmpire/imgs/ICON_CIVILIZATION_CECIL_EMPIRE-null.png` |
| <img src="模组/塞西尔帝国/草图与生成图/ce0ed9e1-4ae9-4d3a-ba94-3866a96daa2b.webp" width="120" alt="ce0ed9e1-4ae9-4d3a-ba94-3866a96daa2b.webp"> | [ce0ed9e1-4ae9-4d3a-ba94-3866a96daa2b.webp](<模组/塞西尔帝国/草图与生成图/ce0ed9e1-4ae9-4d3a-ba94-3866a96daa2b.webp>) | 魔力方尖碑生成图：带说明文字的信息图样式 | 1024×1024 · 217 KB |  | `TSODCecilEmpire/imgs/ce0ed9e1-4ae9-4d3a-ba94-3866a96daa2b.webp` |
| <img src="模组/塞西尔帝国/草图与生成图/dfea27b1-380e-4779-bd5f-b4b60aedbd65.webp" width="120" alt="dfea27b1-380e-4779-bd5f-b4b60aedbd65.webp"> | [dfea27b1-380e-4779-bd5f-b4b60aedbd65.webp](<模组/塞西尔帝国/草图与生成图/dfea27b1-380e-4779-bd5f-b4b60aedbd65.webp>) | 魔力方尖碑生成图：蓝晶方尖碑，透明底（建筑图标的来源） | 1024×1024 · 278 KB |  | `TSODCecilEmpire/imgs/dfea27b1-380e-4779-bd5f-b4b60aedbd65.webp` |
| <img src="模组/塞西尔帝国/草图与生成图/f80e12d6-5d16-42cf-8129-6f223160fb36.webp" width="120" alt="f80e12d6-5d16-42cf-8129-6f223160fb36.webp"> | [f80e12d6-5d16-42cf-8129-6f223160fb36.webp](<模组/塞西尔帝国/草图与生成图/f80e12d6-5d16-42cf-8129-6f223160fb36.webp>) | 魔力方尖碑生成图：魔法阵上的蓝晶石柱 | 1024×1024 · 220 KB |  | `TSODCecilEmpire/imgs/f80e12d6-5d16-42cf-8129-6f223160fb36.webp` |

### 模组/塞西尔帝国/琥珀3D模型（4）

给琥珀建 3D 模型的三视图与抠图。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="模组/塞西尔帝国/琥珀3D模型/ChatGPT%20Image%20Jun%202,%202026,%2006_43_50%20PM.png" width="120" alt="ChatGPT Image Jun 2, 2026, 06_43_50 PM.png"> | [ChatGPT Image Jun 2, 2026, 06_43_50 PM.png](<模组/塞西尔帝国/琥珀3D模型/ChatGPT Image Jun 2, 2026, 06_43_50 PM.png>) | 琥珀 T 字站姿三视图之一（生成图，给建 3D 模型用） | 1024×1536 · 332 KB |  | `TSODCecilEmpire/imgs/Amber 3D Model/ChatGPT Image Jun 2, 2026, 06_43_50 PM.png` |
| <img src="模组/塞西尔帝国/琥珀3D模型/ChatGPT%20Image%20Jun%202,%202026,%2006_43_55%20PM.png" width="120" alt="ChatGPT Image Jun 2, 2026, 06_43_55 PM.png"> | [ChatGPT Image Jun 2, 2026, 06_43_55 PM.png](<模组/塞西尔帝国/琥珀3D模型/ChatGPT Image Jun 2, 2026, 06_43_55 PM.png>) | 琥珀 T 字站姿三视图之一（生成图，给建 3D 模型用） | 1024×1536 · 441 KB |  | `TSODCecilEmpire/imgs/Amber 3D Model/ChatGPT Image Jun 2, 2026, 06_43_55 PM.png` |
| <img src="模组/塞西尔帝国/琥珀3D模型/ChatGPT%20Image%20Jun%202,%202026,%2006_43_58%20PM.png" width="120" alt="ChatGPT Image Jun 2, 2026, 06_43_58 PM.png"> | [ChatGPT Image Jun 2, 2026, 06_43_58 PM.png](<模组/塞西尔帝国/琥珀3D模型/ChatGPT Image Jun 2, 2026, 06_43_58 PM.png>) | 琥珀 T 字站姿三视图之一（生成图，给建 3D 模型用） | 1024×1536 · 435 KB |  | `TSODCecilEmpire/imgs/Amber 3D Model/ChatGPT Image Jun 2, 2026, 06_43_58 PM.png` |
| <img src="模组/塞西尔帝国/琥珀3D模型/琥珀-Photoroom.png" width="120" alt="琥珀-Photoroom.png"> | [琥珀-Photoroom.png](<模组/塞西尔帝国/琥珀3D模型/琥珀-Photoroom.png>) | 琥珀全身立绘的抠图（透明底） | 905×1280 · 525 KB |  | `TSODCecilEmpire/imgs/Amber 3D Model/琥珀-Photoroom.png` |

### 模组/塞西尔帝国/生图参考（7）

从人物图裁出的伟人头像，给生图工具当参考。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="模组/塞西尔帝国/生图参考/O1CN01LbqT6i1NyhpGw2UGr_!!2904771639-0-cib.jpg" width="120" alt="O1CN01LbqT6i1NyhpGw2UGr_!!2904771639-0-cib.jpg"> | [O1CN01LbqT6i1NyhpGw2UGr_!!2904771639-0-cib.jpg](<模组/塞西尔帝国/生图参考/O1CN01LbqT6i1NyhpGw2UGr_!!2904771639-0-cib.jpg>) | 实物照片：两把弯柄匕首（网店商品图，标「长度22CM」）；以前给琥珀的匕首当参考，现已不用 | 800×1018 · 235 KB |  | `TSODCecilEmpire/imgs/O1CN01LbqT6i1NyhpGw2UGr_!!2904771639-0-cib.jpg` |
| <img src="模组/塞西尔帝国/生图参考/greatperson_ref_byron_kirk.png" width="120" alt="greatperson_ref_byron_kirk.png"> | [greatperson_ref_byron_kirk.png](<模组/塞西尔帝国/生图参考/greatperson_ref_byron_kirk.png>) | 从人物图裁出的头像（给生图工具当伟人肖像参考） | 280×280 · 88 KB |  | `TSODCecilEmpire/imgs/icon-refs/greatperson_ref_byron_kirk.png` |
| <img src="模组/塞西尔帝国/生图参考/greatperson_ref_hettie_cecil.png" width="120" alt="greatperson_ref_hettie_cecil.png"> | [greatperson_ref_hettie_cecil.png](<模组/塞西尔帝国/生图参考/greatperson_ref_hettie_cecil.png>) | 从人物图裁出的头像（给生图工具当伟人肖像参考） | 580×580 · 427 KB |  | `TSODCecilEmpire/imgs/icon-refs/greatperson_ref_hettie_cecil.png` |
| <img src="模组/塞西尔帝国/生图参考/greatperson_ref_leite_aviken.png" width="120" alt="greatperson_ref_leite_aviken.png"> | [greatperson_ref_leite_aviken.png](<模组/塞西尔帝国/生图参考/greatperson_ref_leite_aviken.png>) | 从人物图裁出的头像（给生图工具当伟人肖像参考） | 370×370 · 173 KB |  | `TSODCecilEmpire/imgs/icon-refs/greatperson_ref_leite_aviken.png` |
| <img src="模组/塞西尔帝国/生图参考/greatperson_ref_pitman_lauren.png" width="120" alt="greatperson_ref_pitman_lauren.png"> | [greatperson_ref_pitman_lauren.png](<模组/塞西尔帝国/生图参考/greatperson_ref_pitman_lauren.png>) | 从人物图裁出的头像（给生图工具当伟人肖像参考） | 960×960 · 967 KB |  | `TSODCecilEmpire/imgs/icon-refs/greatperson_ref_pitman_lauren.png` |
| <img src="模组/塞西尔帝国/生图参考/greatperson_ref_rebecca_cecil.png" width="120" alt="greatperson_ref_rebecca_cecil.png"> | [greatperson_ref_rebecca_cecil.png](<模组/塞西尔帝国/生图参考/greatperson_ref_rebecca_cecil.png>) | 从人物图裁出的头像（给生图工具当伟人肖像参考） | 390×390 · 216 KB |  | `TSODCecilEmpire/imgs/icon-refs/greatperson_ref_rebecca_cecil.png` |
| <img src="模组/塞西尔帝国/生图参考/greatperson_ref_sir_philip.png" width="120" alt="greatperson_ref_sir_philip.png"> | [greatperson_ref_sir_philip.png](<模组/塞西尔帝国/生图参考/greatperson_ref_sir_philip.png>) | 从人物图裁出的头像（给生图工具当伟人肖像参考） | 1450×1450 · 1.8 MB |  | `TSODCecilEmpire/imgs/icon-refs/greatperson_ref_sir_philip.png` |

### 模组/塞西尔帝国/旧版导出（30）

早期工具导出的 DDS + XML，已被 src/Textures 取代，留档。

23 个 DDS（`ICON_CIVILIZATION_TSOD_CECIL_EMPIRE_*` 13 个尺寸、`ICON_LEADER_TSOD_GAWAIN_CECIL_*` 8 个、`IMG_DIPLOMACY_*_CECIL_EMPIRE` 2 张）与 7 个说明 XML，尺寸不规整（如 126×128），和 `src/Textures` 的现用贴图都不相同。逐个文件见 `catalogue.csv`。

### 模组/提丰帝国/图标源图（5）

提丰照 docs/icon-prompts.md 生成的源图，tools/icon_art.py / make_religion_art.py 直接读。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="模组/提丰帝国/图标源图/去神圣化项目.jpg" width="120" alt="去神圣化项目.jpg"> | [去神圣化项目.jpg](<模组/提丰帝国/图标源图/去神圣化项目.jpg>) | 去神圣化项目图案源图：碎裂光环下的书，黑底 | 2048×2048 · 2.1 MB | 提丰：ICON_PROJECT_TSOD_DESANCTIFICATION（tools/icon_art.py 读它） | `TSODTyphonEmpire/images/去神圣化项目.jpg` |
| <img src="模组/提丰帝国/图标源图/战斗法师单位图标.jpg" width="120" alt="战斗法师单位图标.jpg"> | [战斗法师单位图标.jpg](<模组/提丰帝国/图标源图/战斗法师单位图标.jpg>) | 战斗法师单位图标源图：握着闪电的拳头，黑剪影白底 | 2048×2048 · 412 KB | 提丰：ICON_UNIT_TSOD_BATTLE_MAGE（+_FOW）（tools/icon_art.py 读它） | `TSODTyphonEmpire/images/战斗法师单位图标.jpg` |
| <img src="模组/提丰帝国/图标源图/战斗法师肖像.jpg" width="120" alt="战斗法师肖像.jpg"> | [战斗法师肖像.jpg](<模组/提丰帝国/图标源图/战斗法师肖像.jpg>) | 战斗法师肖像源图：持杖施法的法师，品红底 | 2048×2048 · 2.2 MB | 提丰：ICON_UNIT_TSOD_BATTLE_MAGE_PORTRAIT（tools/icon_art.py 读它） | `TSODTyphonEmpire/images/战斗法师肖像.jpg` |
| <img src="模组/提丰帝国/图标源图/法师塔区域图案.jpg" width="120" alt="法师塔区域图案.jpg"> | [法师塔区域图案.jpg](<模组/提丰帝国/图标源图/法师塔区域图案.jpg>) | 法师塔区域图案源图：带光环的冰蓝尖塔，黑底 | 2048×2048 · 1.6 MB | 提丰：ICON_DISTRICT_TSOD_MAGE_TOWER（+_FOW）（tools/icon_art.py 读它） | `TSODTyphonEmpire/images/法师塔区域图案.jpg` |
| <img src="模组/提丰帝国/图标源图/燃石酸化工厂.jpg" width="120" alt="燃石酸化工厂.jpg"> | [燃石酸化工厂.jpg](<模组/提丰帝国/图标源图/燃石酸化工厂.jpg>) | 燃石酸化工厂源图：哥特式厂房与烟囱，品红底 | 2048×2048 · 2.3 MB | 提丰：ICON_BUILDING_TSOD_BURNSTONE_WORKS（+_FOW）（tools/icon_art.py 读它） | `TSODTyphonEmpire/images/燃石酸化工厂.jpg` |

### 模组/白银帝国/加工图（22）

白银的女皇全身立绘母图，用户用外部生图工具修改后定稿；原作者许可本系列使用 AI 生成的美术。三种表情同一构图（一手前伸掌心向上）。原图 1792×2400；透明底与油画底 1122×1402，比例与外交备用立绘 825×1024 一致，是原图右移 64 像素放进 1921×2400 画布再等比缩小。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-平静-透明底.png" width="120" alt="贝尔塞提娅-立绘-平静-透明底.png"> | [贝尔塞提娅-立绘-平静-透明底.png](<模组/白银帝国/加工图/贝尔塞提娅-立绘-平静-透明底.png>) | 平静表情，透明底：金色长发、叶冠、白绿长裙 | 1122×1402 · 2.2 MB | 白银：外交立绘 DEFAULT、载入画面前景、开局设置界面立绘、领袖头像（tools/make_art.py）；工坊封面 | tools/portrait_recut.py 从平静原图抠出（2026-12-02）；上一版在 `_backup_20261202/` |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-微笑-透明底.png" width="120" alt="贝尔塞提娅-立绘-微笑-透明底.png"> | [贝尔塞提娅-立绘-微笑-透明底.png](<模组/白银帝国/加工图/贝尔塞提娅-立绘-微笑-透明底.png>) | 微笑表情，透明底；与平静版只有脸部不同 | 1122×1402 · 2.2 MB | 白银：外交立绘 HAPPY_IDLE、工坊封面 | tools/portrait_recut.py：平静抠图换上微笑脸部（2026-12-02）；上一版在 `_backup_20261202/` |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-平静-油画底.png" width="120" alt="贝尔塞提娅-立绘-平静-油画底.png"> | [贝尔塞提娅-立绘-平静-油画底.png](<模组/白银帝国/加工图/贝尔塞提娅-立绘-平静-油画底.png>) | 平静表情，深棕油画笔触背景 | 1122×1402 · 2.6 MB | 白银：带背景的母图，备封面与宣传图 | `TSODSilverEmpire/art/generated/ChatGPT 图像 2026年11月1日 01_09_21-1.png` |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-微笑-油画底.png" width="120" alt="贝尔塞提娅-立绘-微笑-油画底.png"> | [贝尔塞提娅-立绘-微笑-油画底.png](<模组/白银帝国/加工图/贝尔塞提娅-立绘-微笑-油画底.png>) | 微笑表情，深棕油画笔触背景 | 1122×1402 · 2.6 MB | 白银：带背景的母图，备封面与宣传图 | `TSODSilverEmpire/art/generated/ChatGPT 图像 2026年11月1日 01_09_22-2.png` |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-愤怒-透明底.png" width="120" alt="贝尔塞提娅-立绘-愤怒-透明底.png"> | [贝尔塞提娅-立绘-愤怒-透明底.png](<模组/白银帝国/加工图/贝尔塞提娅-立绘-愤怒-透明底.png>) | 愤怒表情，透明底；与平静版只有脸部不同 | 1122×1402 · 2.2 MB | 白银：外交立绘 UNHAPPY_IDLE 与两种宣战对话 | tools/portrait_recut.py：平静抠图换上愤怒脸部（2026-12-02）；上一版在 `_backup_20261202/` |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-愤怒-油画底.png" width="120" alt="贝尔塞提娅-立绘-愤怒-油画底.png"> | [贝尔塞提娅-立绘-愤怒-油画底.png](<模组/白银帝国/加工图/贝尔塞提娅-立绘-愤怒-油画底.png>) | 愤怒表情，深棕油画笔触背景 | 1122×1402 · 2.6 MB | 白银：带背景的母图，备封面与宣传图 | 女皇三态立绘定稿的愤怒版，2026-11-29 放进素材库 |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-平静-原图.jpg" width="120" alt="贝尔塞提娅-立绘-平静-原图.jpg"> | [贝尔塞提娅-立绘-平静-原图.jpg](<模组/白银帝国/加工图/贝尔塞提娅-立绘-平静-原图.jpg>) | 平静表情，深色油画底上的原画（未抠图） | 1792×2400 · 3.2 MB | 白银：tools/portrait_recut.py 从它抠出平静透明底 | `TSODSilverEmpire/art/portraits/belsetia-final/belsetia_calm_master_1792x2400.jpg` |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-平静-粗抠遮罩.png" width="120" alt="贝尔塞提娅-立绘-平静-粗抠遮罩.png"> | [贝尔塞提娅-立绘-平静-粗抠遮罩.png](<模组/白银帝国/加工图/贝尔塞提娅-立绘-平静-粗抠遮罩.png>) | 平静原图的粗抠遮罩（灰度，白为人物），与原图同尺寸 | 1792×2400 · 191 KB | 白银：tools/portrait_recut.py 的三分图 | `TSODSilverEmpire/art/portraits/belsetia-final/belsetia_calm_transparent_1921x2400.png` 的 alpha，去掉左右补边 |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-微笑-原图.jpg" width="120" alt="贝尔塞提娅-立绘-微笑-原图.jpg"> | [贝尔塞提娅-立绘-微笑-原图.jpg](<模组/白银帝国/加工图/贝尔塞提娅-立绘-微笑-原图.jpg>) | 微笑表情，深色油画底上的原画（未抠图） | 1792×2400 · 3.0 MB | 白银：微笑脸部的来源，留档 | `TSODSilverEmpire/art/portraits/belsetia-final/r7-expressions/belsetia_smile_v2_raw.jpg` |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-微笑-脸部.png" width="120" alt="贝尔塞提娅-立绘-微笑-脸部.png"> | [贝尔塞提娅-立绘-微笑-脸部.png](<模组/白银帝国/加工图/贝尔塞提娅-立绘-微笑-脸部.png>) | 微笑版与平静版不同的脸部像素，其余透明；立绘画布 | 1122×1402 · 63 KB | 白银：tools/portrait_recut.py 贴到平静抠图上得到微笑透明底 | 上一版微笑与平静透明底（`_backup_20261202/`）相减得出 |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-愤怒-原图.jpg" width="120" alt="贝尔塞提娅-立绘-愤怒-原图.jpg"> | [贝尔塞提娅-立绘-愤怒-原图.jpg](<模组/白银帝国/加工图/贝尔塞提娅-立绘-愤怒-原图.jpg>) | 愤怒表情，深色油画底上的原画（未抠图） | 1792×2400 · 2.6 MB | 白银：愤怒脸部的来源，留档 | `TSODSilverEmpire/art/portraits/belsetia-final/r8-angry-v2/belsetia_angry_v2_raw.jpg` |
| <img src="模组/白银帝国/加工图/贝尔塞提娅-立绘-愤怒-脸部.png" width="120" alt="贝尔塞提娅-立绘-愤怒-脸部.png"> | [贝尔塞提娅-立绘-愤怒-脸部.png](<模组/白银帝国/加工图/贝尔塞提娅-立绘-愤怒-脸部.png>) | 愤怒版与平静版不同的脸部像素，其余透明；立绘画布 | 1122×1402 · 35 KB | 白银：tools/portrait_recut.py 贴到平静抠图上得到愤怒透明底 | 上一版愤怒与平静透明底（`_backup_20261202/`）相减得出 |
| <img src="模组/白银帝国/加工图/银辉帝国奇幻资产设定集-1.png" width="120" alt="银辉帝国奇幻资产设定集-1.png"> | [银辉帝国奇幻资产设定集-1.png](<模组/白银帝国/加工图/银辉帝国奇幻资产设定集-1.png>) | 白银帝国奇幻资产设定集概念拼图：各项图标、载入与外交背景、历史时刻速写、女皇表情稿的缩略总览（不是交付物） | 1254×1254 · 3.1 MB | 白银：整套资产的概念参考，未用于贴图 | 参考，未用于贴图；用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「银辉帝国奇幻资产设定集-1.png」 |
| <img src="模组/白银帝国/加工图/备选-群星圣殿肖像.png" width="120" alt="备选-群星圣殿肖像.png"> | [备选-群星圣殿肖像.png](<模组/白银帝国/加工图/备选-群星圣殿肖像.png>) | 群星圣殿肖像的另一版：同一座浮空要塞的另一次生成，底部引擎蓝光更亮，品红底 | 1254×1254 · 2.0 MB | 白银：ICON_UNIT_TSOD_SILVER_STAR_TEMPLE_PORTRAIT 的备选版，未用于贴图 | 备选；用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「悬浮星殿要塞城市-2.png」 |
| <img src="模组/白银帝国/加工图/备选-誓约石环-品红底.png" width="120" alt="备选-誓约石环-品红底.png"> | [备选-誓约石环-品红底.png](<模组/白银帝国/加工图/备选-誓约石环-品红底.png>) | 誓约石环奇观的品红底版（1024×1024）：构图与黑底版相同，石柱顶部有深色阴影晕 | 1024×1024 · 1.3 MB | 白银：ICON_BUILDING_TSOD_SILVER_OATH_RING 的备选版，未用于贴图 | 备选；用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「誓约石环奇观_厚涂版.png」 |
| <img src="模组/白银帝国/加工图/誓约石环-v03-封面渲染.png" width="120" alt="誓约石环-v03-封面渲染.png"> | [誓约石环-v03-封面渲染.png](<模组/白银帝国/加工图/誓约石环-v03-封面渲染.png>) | 誓约石环 v03 模型透明底渲染 | 1800×1100 · 2.2 MB | 白银：工坊封面（tools/make_cover.py） | TSODSilverEmpire/tools/render_cover_ring.py 渲染 models/oath-ring/redesign-v02/modular-v03/oath-ring-v03-final.blend |
| <img src="模组/白银帝国/加工图/林海游侠单位肖像-透明底.png" width="120" alt="林海游侠单位肖像-透明底.png"> | [林海游侠单位肖像-透明底.png](<模组/白银帝国/加工图/林海游侠单位肖像-透明底.png>) | 林海游侠单位肖像透明底抠图：银绿甲金发精灵弓手，前景引导抠图并去品红溢色 | 1024×1024 · 994 KB | 白银：ICON_UNIT_TSOD_SILVER_RANGER_PORTRAIT（art_pipeline.py icon unitportrait --key none） | 从 `模组/白银帝国/图标源图/林海游侠单位肖像.png` 抠出透明底（2026-12-04） |
| <img src="模组/白银帝国/加工图/索尔德林单位肖像-透明底.png" width="120" alt="索尔德林单位肖像-透明底.png"> | [索尔德林单位肖像-透明底.png](<模组/白银帝国/加工图/索尔德林单位肖像-透明底.png>) | 英雄索尔德林（形态 1）单位肖像透明底抠图：金发精灵游侠持长弓，品红抠图并去溢色 | 1024×1024 · 860 KB | 白银：ICON_UNIT_TSOD_SILVER_HERO_SOLDRIN_PORTRAIT、Heroes105_Soldrin、Heroes_Soldrin（+_Expired） | 从 `模组/白银帝国/图标源图/索尔德林单位肖像.png` 抠出透明底（2026-12-05） |
| <img src="模组/白银帝国/加工图/索尔德琳单位肖像-透明底.png" width="120" alt="索尔德琳单位肖像-透明底.png"> | [索尔德琳单位肖像-透明底.png](<模组/白银帝国/加工图/索尔德琳单位肖像-透明底.png>) | 索尔德琳女士（形态 2）单位肖像透明底抠图：金发绿披风精灵女游侠背弓，品红抠图并去溢色 | 1024×1024 · 704 KB | 白银：ICON_UNIT_TSOD_SILVER_SOLDRINA_PORTRAIT | 从 `模组/白银帝国/图标源图/索尔德琳单位肖像.png` 抠出透明底（2026-12-05） |
| <img src="模组/白银帝国/加工图/武僧德林单位肖像-透明底.png" width="120" alt="武僧德林单位肖像-透明底.png"> | [武僧德林单位肖像-透明底.png](<模组/白银帝国/加工图/武僧德林单位肖像-透明底.png>) | 武僧德林大师（形态 3）单位肖像透明底抠图：光头绿袍缠布拳精灵武僧与半透明白气劲，品红抠图并去溢色 | 1024×1024 · 1018 KB | 白银：ICON_UNIT_TSOD_SILVER_DELIN_PORTRAIT | 从 `模组/白银帝国/图标源图/武僧德林单位肖像.png` 抠出透明底（2026-12-05） |
| <img src="模组/白银帝国/加工图/精制金发假发遗物-透明底.png" width="120" alt="精制金发假发遗物-透明底.png"> | [精制金发假发遗物-透明底.png](<模组/白银帝国/加工图/精制金发假发遗物-透明底.png>) | 精制金发假发遗物透明底抠图：雕纹银架上的金发假发与翡翠瓶，品红抠图并去溢色 | 1024×1024 · 721 KB | 白银：ICON_GREATWORK_HERO_SYMBOL_TSOD_SILVER_SOLDRIN（+_FOW） | 从 `模组/白银帝国/图标源图/精制金发假发遗物.png` 抠出透明底（2026-12-05） |
| <img src="模组/白银帝国/加工图/高文塞西尔绝笔遗物-透明底.png" width="120" alt="高文塞西尔绝笔遗物-透明底.png"> | [高文塞西尔绝笔遗物-透明底.png](<模组/白银帝国/加工图/高文塞西尔绝笔遗物-透明底.png>) | 高文·塞西尔绝笔遗物透明底抠图：羊皮卷轴、鹅毛笔、绿丝带与树叶红蜡封，品红抠图并去溢色 | 1024×1024 · 1013 KB | 白银：ICON_GREATWORK_HERO_EPIC_TSOD_SILVER_SOLDRIN（+_FOW） | 从 `模组/白银帝国/图标源图/高文塞西尔绝笔遗物.png` 抠出透明底（2026-12-05） |

### 模组/白银帝国/图标源图（30）

白银照 `TSODSilverEmpire/docs/icon-prompts.md` 生成或抠出的源图放这里，文件名照提示词文档。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="模组/白银帝国/图标源图/白银国徽.png" width="120" alt="白银国徽.png"> | [白银国徽.png](<模组/白银帝国/图标源图/白银国徽.png>) | 白银国徽黑剪影白底：剑形主干顶端十字星芒、两侧三羽展翼、下方卷叶与卷须 | 1024×1024 · 47 KB | 白银：文明图标与忠诚度透镜的来源 | 从 `徽记与地图/洛伦五常.png` 左起第四面旗抠出；海报切掉的左侧叶尖用右半镜像补齐 |
| <img src="模组/白银帝国/图标源图/群星圣殿单位图标.png" width="120" alt="群星圣殿单位图标.png"> | [群星圣殿单位图标.png](<模组/白银帝国/图标源图/群星圣殿单位图标.png>) | 群星圣殿单位图标源图：游戏模型的黑剪影白底，前左上方看、舰艏朝左，一道舷缘白线和三个推进环白圈，甲板塔群与尾部弯角 | 1024×1024 · 51 KB | 白银：ICON_UNIT_TSOD_SILVER_STAR_TEMPLE（+_FOW） | `TSODSilverEmpire/tools/star_temple_icons.py` 从游戏模型渲染 |
| <img src="模组/白银帝国/图标源图/群星圣殿单位图标-旧版浮岛.png" width="120" alt="群星圣殿单位图标-旧版浮岛.png"> | [群星圣殿单位图标-旧版浮岛.png](<模组/白银帝国/图标源图/群星圣殿单位图标-旧版浮岛.png>) | 群星圣殿单位图标源图：浮空要塞侧面略俯视的黑剪影白底，平台上一簇尖塔、尾部圆顶亭、底部三个引擎舱 | 1024×1024 · 29 KB | 未使用（圣殿旧外形） | 用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「002_群星圣殿单位图标_1024.png」 |
| <img src="模组/白银帝国/图标源图/群星圣殿肖像.png" width="120" alt="群星圣殿肖像.png"> | [群星圣殿肖像.png](<模组/白银帝国/图标源图/群星圣殿肖像.png>) | 群星圣殿单位肖像源图：游戏模型四分之三俯视渲染，象牙白甲板与香槟金舷缘，中央塔与金环，尾部花园，船腹淡蓝推进环与符文，品红底 #FF00FF | 1254×1254 · 836 KB | 白银：ICON_UNIT_TSOD_SILVER_STAR_TEMPLE_PORTRAIT | `TSODSilverEmpire/tools/star_temple_icons.py` 从游戏模型渲染 |
| <img src="模组/白银帝国/图标源图/群星圣殿肖像-旧版浮岛.png" width="120" alt="群星圣殿肖像-旧版浮岛.png"> | [群星圣殿肖像-旧版浮岛.png](<模组/白银帝国/图标源图/群星圣殿肖像-旧版浮岛.png>) | 群星圣殿单位肖像源图：彩绘浮空要塞四分之三俯视，象牙白平台配深绿嵌板，银白尖塔群与哥特主殿，甲板花园，底部引擎发淡蓝光，品红底（角点约 252,2,252） | 1254×1254 · 2.1 MB | 未使用（圣殿旧外形） | 用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「ChatGPT 图像 2026年11月10日 02_15_47.png」 |
| <img src="模组/白银帝国/图标源图/先祖林地区域图案.png" width="120" alt="先祖林地区域图案.png"> | [先祖林地区域图案.png](<模组/白银帝国/图标源图/先祖林地区域图案.png>) | 先祖林地区域图案源图：银白与翡翠叶的对称古树，根部围着发光银色符文环，黑底 | 1254×1254 · 2.1 MB | 旧版，已被 先祖林地区域图案-v2.png 取代，不再用于贴图 | 用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「远古发光符文圣树徽章.png」 |
| <img src="模组/白银帝国/图标源图/先祖林地区域图案-v2.png" width="120" alt="先祖林地区域图案-v2.png"> | [先祖林地区域图案-v2.png](<模组/白银帝国/图标源图/先祖林地区域图案-v2.png>) | 先祖林地区域图案重做版源图：浅银白单色抽象古树，粗树干分出左右对称的两道弧形枝杈合围成圆，外侧带尖叉，圆心一片三瓣嫩芽，底部四道短根，轻微浮雕，黑底（角点 0,0,0） | 2048×2048 · 2.3 MB | 白银：ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE（+_FOW） | 用户生成（Gemini），2026-11-18 验收；下载时文件名「Gemini_Generated_Image_wzcoajwzcoajwzco.jpg」，原图 JPG 无损转存为 PNG |
| <img src="模组/白银帝国/图标源图/改造深层动力舱项目.png" width="120" alt="改造深层动力舱项目.png"> | [改造深层动力舱项目.png](<模组/白银帝国/图标源图/改造深层动力舱项目.png>) | 改造深层动力舱项目源图：圆形反重力引擎舱，银灰金属外壳与淡蓝发光核心环，缺口旁悬着一块新装甲板，接缝符文发光，黑底 | 1254×1254 · 1.7 MB | 白银：ICON_PROJECT_TSOD_SILVER_REFIT_TEMPLE | 用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「ChatGPT 图像 2026年11月10日 02_15_54.png」 |
| <img src="模组/白银帝国/图标源图/安置静谧花园项目.png" width="120" alt="安置静谧花园项目.png"> | [安置静谧花园项目.png](<模组/白银帝国/图标源图/安置静谧花园项目.png>) | 安置静谧花园项目源图：椭圆浮空花园平台，中央圆顶亭，圆锥形树丛与草坪，黑底 | 1254×1254 · 1.5 MB | 白银：ICON_PROJECT_TSOD_SILVER_SETTLE_GARDEN | 用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「黑色宇宙中的精灵宁静花园.png」 |
| <img src="模组/白银帝国/图标源图/静谧花园建筑.png" width="120" alt="静谧花园建筑.png"> | [静谧花园建筑.png](<模组/白银帝国/图标源图/静谧花园建筑.png>) | 静谧花园建筑源图：与项目同一座浮空花园，象牙白环形外壳带绿嵌板，品红底 | 1254×1254 · 1.1 MB | 白银：ICON_BUILDING_TSOD_SILVER_QUIET_GARDEN（+_FOW） | 用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「静谧花园建筑.png」 |
| <img src="模组/白银帝国/图标源图/监视塔改良图标.png" width="120" alt="监视塔改良图标.png"> | [监视塔改良图标.png](<模组/白银帝国/图标源图/监视塔改良图标.png>) | 监视塔改良图标源图：精灵翡翠水晶瞭望塔，银白塔身与暖光窗口，塔顶绿水晶，两侧各一座尖碑，黑底 | 1254×1254 · 1.0 MB | 白银：ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER（建造监视塔的动作共用） | 用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「精灵翡翠水晶瞭望塔.png」 |
| <img src="模组/白银帝国/图标源图/群星的落幕动作图标.png" width="120" alt="群星的落幕动作图标.png"> | [群星的落幕动作图标.png](<模组/白银帝国/图标源图/群星的落幕动作图标.png>) | 群星的落幕动作图标源图：坠落的浮空圣殿拖着光迹砸向地面，金色线条，一道开口圆环，黑底；原图顶部的四角星已抹成纯黑（docs/dispatch/ART-ICONS-002/evidence/erase_star.py），原始版本未存 | 1254×1254 · 994 KB | 白银：ICON_UNITOPERATION_TSOD_SILVER_CRASH | 用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「坠落星环要塞.png」 |
| <img src="模组/白银帝国/图标源图/誓约石环奇观.png" width="120" alt="誓约石环奇观.png"> | [誓约石环奇观.png](<模组/白银帝国/图标源图/誓约石环奇观.png>) | 誓约石环奇观源图：游戏模型四分之三俯视渲染，十二石柱与环梁、正门尖拱与晶灯、列国垂旗、石椅环绕的符文石桌和中央泉池，透明底 | 1024×1024 · 1.0 MB | 白银：ICON_BUILDING_TSOD_SILVER_OATH_RING（+_FOW） | `TSODSilverEmpire/tools/oath_ring_icons.py` 从游戏模型渲染 |
| <img src="模组/白银帝国/图标源图/群星圣殿历史时刻.png" width="120" alt="群星圣殿历史时刻.png"> | [群星圣殿历史时刻.png](<模组/白银帝国/图标源图/群星圣殿历史时刻.png>) | 群星圣殿时刻源图：浮空要塞飞过丛林，几只巨鹰和两艘精灵飞舟伴飞，单色棕褐钢笔速写 | 2400×1792 · 7.4 MB | 白银：MOMENT_UNIT_TSOD_SILVER_STAR_TEMPLE | 用户生成（Gemini），2026-12-01 验收；下载时文件名「Gemini_Generated_Image_k8qjfgk8qjfgk8qj.jpg」，原图 JPG 无损转存为 PNG |
| <img src="模组/白银帝国/图标源图/群星的落幕插图.png" width="120" alt="群星的落幕插图.png"> | [群星的落幕插图.png](<模组/白银帝国/图标源图/群星的落幕插图.png>) | 群星的落幕插图源图：浮空要塞冲向旋涡屏障，地面精灵举起兵器相送，单色棕褐钢笔速写 | 2400×1792 · 7.4 MB | 白银：MOMENT_FALL_TSOD_SILVER_STAR_TEMPLE | 用户生成（Gemini），2026-12-01 验收；下载时文件名「Gemini_Generated_Image_7szx4l7szx4l7szx.jpg」，原图 JPG 无损转存为 PNG |
| <img src="模组/白银帝国/图标源图/静谧花园历史时刻.png" width="120" alt="静谧花园历史时刻.png"> | [静谧花园历史时刻.png](<模组/白银帝国/图标源图/静谧花园历史时刻.png>) | 静谧花园时刻源图：湖上的圆形花园平台，岸边古树与尖顶建筑、小舟和精灵，单色棕褐钢笔速写 | 2400×1792 · 7.4 MB | 白银：MOMENT_BUILDING_TSOD_SILVER_SERENE_GARDEN | 用户生成（Gemini），2026-12-01 验收；下载时文件名「Gemini_Generated_Image_xuoaijxuoaijxuoa.jpg」，原图 JPG 无损转存为 PNG |
| <img src="模组/白银帝国/图标源图/誓约石环奇观-旧版树印祭坛.png" width="120" alt="誓约石环奇观-旧版树印祭坛.png"> | [誓约石环奇观-旧版树印祭坛.png](<模组/白银帝国/图标源图/誓约石环奇观-旧版树印祭坛.png>) | 誓约石环奇观源图（黑底版）：一圈刻有树叶纹的石柱围成石环，中央树印祭坛，浮空岩石底座铺草地与白花 | 1254×1254 · 2.2 MB | 未使用（石环旧外形） | 用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「誓约石环：翡翠树印祭坛.png」 |
| <img src="模组/白银帝国/图标源图/外交场景背景.png" width="120" alt="外交场景背景.png"> | [外交场景背景.png](<模组/白银帝国/图标源图/外交场景背景.png>) | 外交场景背景源图：精灵圆桌议会大厅，环形圆桌与围坐的座椅，藤蔓石柱，列国旗帜，远处悬空水晶塔 | 1672×941 · 2.4 MB | 白银：LEADER_TSOD_BELSETIA_MORNINGSTAR_DIPLOMACY_BACKGROUND（居中裁成 1920:1010 再放大到 1920×1010） | 用户生成（ChatGPT 图像），2026-11-10 验收；下载时文件名「精灵圆桌议会大厅.png」 |
| <img src="模组/白银帝国/图标源图/载入画面背景.png" width="120" alt="载入画面背景.png"> | [载入画面背景.png](<模组/白银帝国/图标源图/载入画面背景.png>) | 载入画面背景源图：晨光里的精灵王城，左侧白色王庭宫殿架在连拱高台与长桥上，河流穿过密林，右上空中是浮空要塞，2:1 | 2048×1024 · 2.9 MB | 白银：LEADER_TSOD_BELSETIA_MORNINGSTAR_LOADING_BACKGROUND（载入画面）与 _BACKGROUND（开局设置界面）；工坊封面的背景 | 图像生成（原图元数据带 Google C2PA 标记）；仓库 art/scenes/13_loading_bg_16x9.jpg 缩到 2048 宽后居中裁成 2:1 |
| <img src="模组/白银帝国/图标源图/林海游侠单位图标.png" width="120" alt="林海游侠单位图标.png"> | [林海游侠单位图标.png](<模组/白银帝国/图标源图/林海游侠单位图标.png>) | 林海游侠单位图标源图：白剪影黑底，斜置精灵长弓配羽箭与叶纹弓梢 | 1024×1024 · 445 KB | 白银：ICON_UNIT_TSOD_SILVER_RANGER（+_FOW） | AI 图像生成，2026-12-04 验收；原图 JPG 转存为 PNG |
| <img src="模组/白银帝国/图标源图/林海游侠单位肖像.png" width="120" alt="林海游侠单位肖像.png"> | [林海游侠单位肖像.png](<模组/白银帝国/图标源图/林海游侠单位肖像.png>) | 林海游侠单位肖像源图：金银长发精灵游侠，绿银交错轻甲与披风，背负箭囊，双手持银弓搭箭，品红底 #FF00FF | 1024×1024 · 1.2 MB | 白银：ICON_UNIT_TSOD_SILVER_RANGER_PORTRAIT（经加工图透明底烘焙） | AI 图像生成，2026-12-04 验收；原图 JPG 转存为 PNG |
| <img src="模组/白银帝国/图标源图/林海游侠历史时刻.png" width="120" alt="林海游侠历史时刻.png"> | [林海游侠历史时刻.png](<模组/白银帝国/图标源图/林海游侠历史时刻.png>) | 林海游侠历史时刻源图：古树粗枝上三名精灵游侠张弓警戒，右侧白银尖顶监视塔露台上一名游侠远眺山谷，4:3 水彩钢笔线稿 | 1200×896 · 2.1 MB | 白银：MOMENT_UNIT_TSOD_SILVER_RANGER（笔触模板 10.psd） | AI 图像生成，2026-12-04 验收；原图 JPG 转存为 PNG |
| <img src="模组/白银帝国/图标源图/索尔德林单位肖像.png" width="120" alt="索尔德林单位肖像.png"> | [索尔德林单位肖像.png](<模组/白银帝国/图标源图/索尔德林单位肖像.png>) | 英雄索尔德林（形态 1）单位肖像源图：金发绿瞳精灵游侠，绿银轻甲配皮带与长弓，品红底 #FF00FF | 1024×1024 · 1.2 MB | 白银：ICON_UNIT_TSOD_SILVER_HERO_SOLDRIN_PORTRAIT、Heroes105_Soldrin、Heroes_Soldrin（经加工图透明底烘焙） | AI 图像生成，2026-12-05 验收；原图 JPG 转存为 PNG |
| <img src="模组/白银帝国/图标源图/索尔德林单位图标.png" width="120" alt="索尔德林单位图标.png"> | [索尔德林单位图标.png](<模组/白银帝国/图标源图/索尔德林单位图标.png>) | 英雄索尔德林（形态 1）单位图标源图：白剪影黑底，长发精灵游侠侧脸与搭箭长弓 | 1024×1024 · 456 KB | 白银：ICON_UNIT_TSOD_SILVER_HERO_SOLDRIN（+_FOW） | AI 图像生成，2026-12-05 验收；原图 JPG 转存为 PNG |
| <img src="模组/白银帝国/图标源图/索尔德琳单位肖像.png" width="120" alt="索尔德琳单位肖像.png"> | [索尔德琳单位肖像.png](<模组/白银帝国/图标源图/索尔德琳单位肖像.png>) | 索尔德琳女士（形态 2）单位肖像源图：金发绿瞳精灵女游侠，深绿兜帽披风与背负长弓，品红底 #FF00FF | 1024×1024 · 1.0 MB | 白银：ICON_UNIT_TSOD_SILVER_SOLDRINA_PORTRAIT（经加工图透明底烘焙） | AI 图像生成，2026-12-05 验收；原图 JPG 转存为 PNG |
| <img src="模组/白银帝国/图标源图/索尔德琳单位图标.png" width="120" alt="索尔德琳单位图标.png"> | [索尔德琳单位图标.png](<模组/白银帝国/图标源图/索尔德琳单位图标.png>) | 索尔德琳女士（形态 2）单位图标源图：白剪影黑底，舞会半面具、斜置匕首与林叶羽饰 | 1024×1024 · 461 KB | 白银：ICON_UNIT_TSOD_SILVER_SOLDRINA（+_FOW） | AI 图像生成，2026-12-05 验收；原图 JPG 转存为 PNG |
| <img src="模组/白银帝国/图标源图/武僧德林单位肖像.png" width="120" alt="武僧德林单位肖像.png"> | [武僧德林单位肖像.png](<模组/白银帝国/图标源图/武僧德林单位肖像.png>) | 武僧德林大师（形态 3）单位肖像源图：光头绿瞳精灵武僧，无袖绿袍、银布缠拳与双拳白色旋风气劲，品红底 #FF00FF | 1024×1024 · 1.2 MB | 白银：ICON_UNIT_TSOD_SILVER_DELIN_PORTRAIT（经加工图透明底烘焙） | AI 图像生成，2026-12-05 验收；原图 JPG 转存为 PNG |
| <img src="模组/白银帝国/图标源图/武僧德林单位图标.png" width="120" alt="武僧德林单位图标.png"> | [武僧德林单位图标.png](<模组/白银帝国/图标源图/武僧德林单位图标.png>) | 武僧德林大师（形态 3）单位图标源图：白剪影黑底，缠布铁拳与放射冲击气浪 | 1024×1024 · 475 KB | 白银：ICON_UNIT_TSOD_SILVER_DELIN（+_FOW） | AI 图像生成，2026-12-05 验收；原图 JPG 转存为 PNG |
| <img src="模组/白银帝国/图标源图/精制金发假发遗物.png" width="120" alt="精制金发假发遗物.png"> | [精制金发假发遗物.png](<模组/白银帝国/图标源图/精制金发假发遗物.png>) | 英雄象征遗物「精制金发假发」源图：雕纹银架上的编辫金色假发配翡翠玻璃瓶，品红底 #FF00FF | 1024×1024 · 1.1 MB | 白银：ICON_GREATWORK_HERO_SYMBOL_TSOD_SILVER_SOLDRIN（+_FOW，经加工图透明底烘焙） | AI 图像生成，2026-12-05 验收；原图 JPG 转存为 PNG |
| <img src="模组/白银帝国/图标源图/高文塞西尔绝笔遗物.png" width="120" alt="高文塞西尔绝笔遗物.png"> | [高文塞西尔绝笔遗物.png](<模组/白银帝国/图标源图/高文塞西尔绝笔遗物.png>) | 英雄史诗遗物「高文·塞西尔绝笔」源图：木轴手写羊皮卷轴、金白鹅毛笔、深绿丝带与树叶纹红蜡封，品红底 #FF00FF | 1024×1024 · 1.2 MB | 白银：ICON_GREATWORK_HERO_EPIC_TSOD_SILVER_SOLDRIN（+_FOW，经加工图透明底烘焙） | AI 图像生成，2026-12-05 验收；原图 JPG 转存为 PNG |

### 模组/塔尔隆德帝国/加工图（11）

塔尔隆德领袖与内容立绘/建筑/遗物透明底抠图，以及领袖界面的场景裁切母图。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="模组/塔尔隆德帝国/加工图/安达尔立绘-透明底.png" width="120" alt="安达尔立绘-透明底.png"> | [安达尔立绘-透明底.png](<模组/塔尔隆德帝国/加工图/安达尔立绘-透明底.png>) | 安达尔议长半身透明底立绘（品红抠图并去溢色，头部居中） | 1024×1024 · 1.5 MB | 塔尔隆德：ICON_LEADER_TSOD_TALRONDE_ANDAR（、_NEUTRAL、_LOADING_FOREGROUND、FALLBACK_NEUTRAL） | mods/talronde-empire/tools/process_step3.py（源于 图标源图/安达尔立绘.png） |
| <img src="模组/塔尔隆德帝国/加工图/赫拉戈尔立绘-透明底.png" width="120" alt="赫拉戈尔立绘-透明底.png"> | [赫拉戈尔立绘-透明底.png](<模组/塔尔隆德帝国/加工图/赫拉戈尔立绘-透明底.png>) | 赫拉戈尔半身透明底立绘（品红抠图并去溢色，头部居中） | 1024×1024 · 1.2 MB | 塔尔隆德：ICON_LEADER_TSOD_TALRONDE_HERAGOR（、_NEUTRAL、_LOADING_FOREGROUND、FALLBACK_NEUTRAL） | mods/talronde-empire/tools/process_step3.py（源于 图标源图/赫拉戈尔立绘.png） |
| <img src="模组/塔尔隆德帝国/加工图/赫拉戈尔背景.png" width="120" alt="赫拉戈尔背景.png"> | [赫拉戈尔背景.png](<模组/塔尔隆德帝国/加工图/赫拉戈尔背景.png>) | 赫拉戈尔领袖背景母图（取自上层塔尔隆德神殿设定图裁切放大并去边缘噪点） | 1920×1080 · 2.5 MB | 塔尔隆德：LEADER_TSOD_TALRONDE_HERAGOR_BACKGROUND | mods/talronde-empire/tools/process_step3.py（源于 地点与场景/上层塔尔隆德-神殿.jpg） |
| <img src="模组/塔尔隆德帝国/加工图/恩雅立绘-透明底.png" width="120" alt="恩雅立绘-透明底.png"> | [恩雅立绘-透明底.png](<模组/塔尔隆德帝国/加工图/恩雅立绘-透明底.png>) | 龙神恩雅半身透明底立绘（品红抠图并去溢色，头部居中） | 1024×1024 · 1.3 MB | 塔尔隆德：ICON_LEADER_TSOD_TALRONDE_ENYA（、_NEUTRAL、_LOADING_FOREGROUND、FALLBACK_NEUTRAL） | mods/talronde-empire/tools/process_step3.py（源于 图标源图/恩雅立绘.png） |
| <img src="模组/塔尔隆德帝国/加工图/恩雅背景.png" width="120" alt="恩雅背景.png"> | [恩雅背景.png](<模组/塔尔隆德帝国/加工图/恩雅背景.png>) | 恩雅开局与外交背景母图（取自上层塔尔隆德云顶神殿设定图裁切放大） | 1920×1080 · 1.8 MB | 塔尔隆德：LEADER_TSOD_TALRONDE_ENYA_BACKGROUND | mods/talronde-empire/tools/process_step3.py（源于 地点与场景/上层塔尔隆德设定更新，云顶神殿.jpg） |
| <img src="模组/塔尔隆德帝国/加工图/永恒摇篮背景.png" width="120" alt="永恒摇篮背景.png"> | [永恒摇篮背景.png](<模组/塔尔隆德帝国/加工图/永恒摇篮背景.png>) | 恩雅载入画面背景母图（取自永恒摇篮庇护下的塔尔隆德，裁切并清理右下角水印） | 1920×1080 · 1.2 MB | 塔尔隆德：LEADER_TSOD_TALRONDE_ENYA_LOADING_BACKGROUND | mods/talronde-empire/tools/process_step3.py（源于 地点与场景/永恒摇篮庇护下的塔尔隆德.jpg） |
| <img src="模组/塔尔隆德帝国/加工图/极限竞技场建筑-透明底.png" width="120" alt="极限竞技场建筑-透明底.png"> | [极限竞技场建筑-透明底.png](<模组/塔尔隆德帝国/加工图/极限竞技场建筑-透明底.png>) | 极限竞技场建筑彩绘透明底抠图（品红抠图并去溢色） | 1024×1024 · 1.2 MB |  | （源于 图标源图/极限竞技场建筑.png） |
| <img src="模组/塔尔隆德帝国/加工图/纯血巨龙单位肖像-透明底.png" width="120" alt="纯血巨龙单位肖像-透明底.png"> | [纯血巨龙单位肖像-透明底.png](<模组/塔尔隆德帝国/加工图/纯血巨龙单位肖像-透明底.png>) | 纯血巨龙单位肖像透明底抠图（品红抠图并去溢色） | 1024×1024 · 1.3 MB |  | （源于 图标源图/纯血巨龙单位肖像.png） |
| <img src="模组/塔尔隆德帝国/加工图/守护者之盾遗物-透明底.png" width="120" alt="守护者之盾遗物-透明底.png"> | [守护者之盾遗物-透明底.png](<模组/塔尔隆德帝国/加工图/守护者之盾遗物-透明底.png>) | 安祖王国「守护者之盾」遗物透明底抠图（品红抠图并去溢色） | 1024×1024 · 427 KB |  | （源于 图标源图/守护者之盾遗物.png） |
| <img src="模组/塔尔隆德帝国/加工图/恶龙与骑士-透明底.png" width="120" alt="恶龙与骑士-透明底.png"> | [恶龙与骑士-透明底.png](<模组/塔尔隆德帝国/加工图/恶龙与骑士-透明底.png>) | 梅丽塔英雄象征遗物「《恶龙与骑士》」透明底抠图（品红抠图并去溢色） | 1024×1024 · 405 KB |  | （源于 图标源图/恶龙与骑士.png） |
| <img src="模组/塔尔隆德帝国/加工图/第三颗辅助心脏-透明底.png" width="120" alt="第三颗辅助心脏-透明底.png"> | [第三颗辅助心脏-透明底.png](<模组/塔尔隆德帝国/加工图/第三颗辅助心脏-透明底.png>) | 梅丽塔英雄史诗遗物「第三颗辅助心脏」透明底抠图（品红抠图并去溢色） | 1024×1024 · 581 KB |  | （源于 图标源图/第三颗辅助心脏.png） |

### 模组/塔尔隆德帝国/图标源图（44）

塔尔隆德的国徽、领袖、内容图标、按钮、历史时刻、梅丽塔与守护者之盾的源图。要重绘哪些、哪些改用官方图标，看仓库的 docs/art-todo.md。

| 预览 | 文件 | 内容 | 尺寸 | 用途 | 原位置 |
|---|---|---|---|---|---|
| <img src="模组/塔尔隆德帝国/图标源图/塔尔隆德国徽.png" width="120" alt="塔尔隆德国徽.png"> | [塔尔隆德国徽.png](<模组/塔尔隆德帝国/图标源图/塔尔隆德国徽.png>) | 塔尔隆德国徽黑剪影白底：对称展翼巨龙环护剑盾纹章（由 洛伦五常.png 旗面抠出并左右对称修复） | 1024×1024 · 94 KB | 塔尔隆德：ICON_CIVILIZATION_TSOD_TALRONDE 与忠诚度透镜来源 | mods/talronde-empire/tools/extract_crest.py（源于 徽记与地图/洛伦五常.png） |
| <img src="模组/塔尔隆德帝国/图标源图/安达尔立绘.png" width="120" alt="安达尔立绘.png"> | [安达尔立绘.png](<模组/塔尔隆德帝国/图标源图/安达尔立绘.png>) | 安达尔议长半身彩绘源图（保留白银深青银甲礼服特征，头部居中，品红底 #FF00FF） | 1024×1024 · 1.3 MB | 塔尔隆德：LEADER_TSOD_TALRONDE_ANDAR（经加工图透明底烘焙） | AI 图像生成（Nano Banana）参考 人物/安达尔议长.jpg，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/安达尔背景.png" width="120" alt="安达尔背景.png"> | [安达尔背景.png](<模组/塔尔隆德帝国/图标源图/安达尔背景.png>) | 安达尔议长领袖背景源图：塔尔隆德阿尔贡多议会大厅、秘银浮雕穹顶与龙纹廊柱 | 1920×1080 · 2.7 MB | 塔尔隆德：LEADER_TSOD_TALRONDE_ANDAR_BACKGROUND | AI 图像生成（Nano Banana），2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/赫拉戈尔立绘.png" width="120" alt="赫拉戈尔立绘.png"> | [赫拉戈尔立绘.png](<模组/塔尔隆德帝国/图标源图/赫拉戈尔立绘.png>) | 赫拉戈尔半身彩绘源图：银发龙角战甲工程师领袖（头部居中，品红底 #FF00FF） | 1024×1024 · 1.1 MB | 塔尔隆德：LEADER_TSOD_TALRONDE_HERAGOR（经加工图透明底烘焙） | AI 图像生成（Nano Banana），2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/恩雅立绘.png" width="120" alt="恩雅立绘.png"> | [恩雅立绘.png](<模组/塔尔隆德帝国/图标源图/恩雅立绘.png>) | 龙神恩雅半身彩绘源图：金发冰蓝瞳雪白金边长袍龙神（头部居中，品红底 #FF00FF） | 1024×1024 · 1.2 MB | 塔尔隆德：LEADER_TSOD_TALRONDE_ENYA（经加工图透明底烘焙） | AI 图像生成（Nano Banana）参考 人物/塔尔隆德众神-恩雅.jpg，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/秘银宝库区域图案.png" width="120" alt="秘银宝库区域图案.png"> | [秘银宝库区域图案.png](<模组/塔尔隆德帝国/图标源图/秘银宝库区域图案.png>) | 秘银宝库区域图案：银与淡金的圆形金库门，中央龙首浮雕（黑底） | 1024×1024 · 789 KB | 塔尔隆德：ICON_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/极限竞技场建筑.png" width="120" alt="极限竞技场建筑.png"> | [极限竞技场建筑.png](<模组/塔尔隆德帝国/图标源图/极限竞技场建筑.png>) | 极限竞技场建筑彩绘源图：白岩秘银浮雕环廊与龙翼看台，品红底 #FF00FF | 1024×1024 · 1.4 MB | 塔尔隆德：ICON_BUILDING_TSOD_TALRONDE_EXTREME_ARENA（+_FOW，经加工图透明底烘焙） | AI 图像生成（Nano Banana），2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/纯血巨龙单位图标.png" width="120" alt="纯血巨龙单位图标.png"> | [纯血巨龙单位图标.png](<模组/塔尔隆德帝国/图标源图/纯血巨龙单位图标.png>) | 纯血巨龙单位剪影：张口前扑的龙首与一只高举的宽翼（白图黑底） | 1024×1024 · 258 KB | 塔尔隆德：ICON_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/纯血巨龙单位肖像.png" width="120" alt="纯血巨龙单位肖像.png"> | [纯血巨龙单位肖像.png](<模组/塔尔隆德帝国/图标源图/纯血巨龙单位肖像.png>) | 纯血巨龙单位肖像源图：蓝银鳞翼与冰蓝胸晶四分之三胸像，品红底 #FF00FF | 1024×1024 · 1.4 MB | 塔尔隆德：ICON_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON_PORTRAIT（经加工图透明底烘焙） | AI 图像生成（Nano Banana），2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/秘银龙使单位图标.png" width="120" alt="秘银龙使单位图标.png"> | [秘银龙使单位图标.png](<模组/塔尔隆德帝国/图标源图/秘银龙使单位图标.png>) | 秘银龙使单位剪影：龙角、高领的头肩侧影与封印卷轴（白图黑底） | 1024×1024 · 253 KB | 塔尔隆德：ICON_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/失控神卫图标.png" width="120" alt="失控神卫图标.png"> | [失控神卫图标.png](<模组/塔尔隆德帝国/图标源图/失控神卫图标.png>) | 失控神卫单位剪影源图：持盾戟重装神卫，黑剪影转置 | 1024×1024 · 49 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/元素畸变图标.png" width="120" alt="元素畸变图标.png"> | [元素畸变图标.png](<模组/塔尔隆德帝国/图标源图/元素畸变图标.png>) | 元素畸变单位剪影源图：碎晶环绕的元素畸变灵体剪影 | 1024×1024 · 64 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/错乱之龙图标.png" width="120" alt="错乱之龙图标.png"> | [错乱之龙图标.png](<模组/塔尔隆德帝国/图标源图/错乱之龙图标.png>) | 成年礼错乱之龙单位剪影源图：暴走双翼展姿与魔力裂纹翼膜剪影 | 1024×1024 · 84 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制（源于 纯血巨龙单位图标.png 改绘） |
| <img src="模组/塔尔隆德帝国/图标源图/神圣祭典信条.png" width="120" alt="神圣祭典信条.png"> | [神圣祭典信条.png](<模组/塔尔隆德帝国/图标源图/神圣祭典信条.png>) | 神圣祭典信仰信条图标源图：龙翼圣杯与圣环单色剪影，黑底 | 1024×1024 · 16 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/神圣祭典项目.png" width="120" alt="神圣祭典项目.png"> | [神圣祭典项目.png](<模组/塔尔隆德帝国/图标源图/神圣祭典项目.png>) | 神圣祭典城市项目图标源图：金蓝魔力祭典环与龙徽，黑底 | 1024×1024 · 126 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/赫拉戈尔航天项目.png" width="120" alt="赫拉戈尔航天项目.png"> | [赫拉戈尔航天项目.png](<模组/塔尔隆德帝国/图标源图/赫拉戈尔航天项目.png>) | 赫拉戈尔高空发射城市项目图标源图：魔力轨道火箭与升空星环，黑底 | 1024×1024 · 285 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/蛋认领按钮.png" width="120" alt="蛋认领按钮.png"> | [蛋认领按钮.png](<模组/塔尔隆德帝国/图标源图/蛋认领按钮.png>) | 蛋认领按钮：双手托起一枚有鳞纹的龙蛋（银灰蓝图标样式，品红底） | 1024×1024 · 867 KB | 塔尔隆德：ICON_TSOD_TALRONDE_EGG_CLAIM | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/蛋自动分配按钮.png" width="120" alt="蛋自动分配按钮.png"> | [蛋自动分配按钮.png](<模组/塔尔隆德帝国/图标源图/蛋自动分配按钮.png>) | 自动分配龙卵 UI 动作按钮源图：UnitActions 银灰样式，龙卵与循环分流箭头 | 1024×1024 · 238 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/人龙切换按钮.png" width="120" alt="人龙切换按钮.png"> | [人龙切换按钮.png](<模组/塔尔隆德帝国/图标源图/人龙切换按钮.png>) | 人龙切换按钮：龙首与人首背靠背，外绕一支环形箭头（银灰蓝图标样式，品红底） | 1024×1024 · 1.0 MB | 塔尔隆德：ICON_TSOD_TALRONDE_DRAGON_SWITCH | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/注入增效剂按钮.png" width="120" alt="注入增效剂按钮.png"> | [注入增效剂按钮.png](<模组/塔尔隆德帝国/图标源图/注入增效剂按钮.png>) | 注入增效剂 UI 动作按钮源图：UnitActions 银灰样式，斜置针管与十字/晶体液滴 | 1024×1024 · 340 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/开设秘银分部按钮.png" width="120" alt="开设秘银分部按钮.png"> | [开设秘银分部按钮.png](<模组/塔尔隆德帝国/图标源图/开设秘银分部按钮.png>) | 开设秘银宝库分部 UI 动作按钮源图：UnitActions 银灰样式，钥匙盾与秘银徽印 | 1024×1024 · 280 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/账本按钮图标.png" width="120" alt="账本按钮图标.png"> | [账本按钮图标.png](<模组/塔尔隆德帝国/图标源图/账本按钮图标.png>) | 顶部菜单龙籍账本按钮图标源图（280×280 金属边框四态竖条图集） | 280×280 · 14 KB | 塔尔隆德：TsoDTL_LedgerIcon（UI/TsoDTL_Ledger.xml） | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/通知图标_成年礼危机.png" width="120" alt="通知图标_成年礼危机.png"> | [通知图标_成年礼危机.png](<模组/塔尔隆德帝国/图标源图/通知图标_成年礼危机.png>) | 成年礼失控危机通知图标源图：赤红警徽配裂纹龙爪 | 1024×1024 · 205 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/通知图标_成年礼完成.png" width="120" alt="通知图标_成年礼完成.png"> | [通知图标_成年礼完成.png](<模组/塔尔隆德帝国/图标源图/通知图标_成年礼完成.png>) | 成年礼圆满加冕通知图标源图：金蓝星环配塔尔隆德国徽 | 1024×1024 · 173 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/秘银宝库历史时刻.png" width="120" alt="秘银宝库历史时刻.png"> | [秘银宝库历史时刻.png](<模组/塔尔隆德帝国/图标源图/秘银宝库历史时刻.png>) | 秘银宝库历史时刻：立柱长廊尽头敞开的圆形金库门，门内宝箱与发光晶体，龙角书记员持账册（棕褐墨线，浅羊皮纸底） | 1152×864 · 1.5 MB | 塔尔隆德：MOMENT_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/极限竞技场历史时刻.png" width="120" alt="极限竞技场历史时刻.png"> | [极限竞技场历史时刻.png](<模组/塔尔隆德帝国/图标源图/极限竞技场历史时刻.png>) | 极限竞技场历史时刻：探照灯下两头披甲巨龙在圆形斗场中央对扑，看台坐满观众（棕褐墨线） | 1152×864 · 1.9 MB | 塔尔隆德：MOMENT_BUILDING_TSOD_TALRONDE_EXTREME_ARENA | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/纯血巨龙历史时刻.png" width="120" alt="纯血巨龙历史时刻.png"> | [纯血巨龙历史时刻.png](<模组/塔尔隆德帝国/图标源图/纯血巨龙历史时刻.png>) | 纯血巨龙历史时刻：展翼巨龙掠过冰山海面，身后是环形导引塔（棕褐墨线） | 1152×864 · 1.3 MB | 塔尔隆德：MOMENT_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/成年礼开始历史时刻.png" width="120" alt="成年礼开始历史时刻.png"> | [成年礼开始历史时刻.png](<模组/塔尔隆德帝国/图标源图/成年礼开始历史时刻.png>) | 成年礼开始历史时刻：大祭司背影立于神殿露台，城市熄灯，穹顶护盾碎裂，天光直泻（棕褐墨线） | 1152×864 · 1.8 MB | 塔尔隆德：MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/成年礼结束历史时刻.png" width="120" alt="成年礼结束历史时刻.png"> | [成年礼结束历史时刻.png](<模组/塔尔隆德帝国/图标源图/成年礼结束历史时刻.png>) | 成年礼结束历史时刻：山顶神殿废墟上空，龙群与一艘细长飞船迎光升起，两个小小人影仰望（棕褐墨线） | 1152×864 · 1.6 MB | 塔尔隆德：MOMENT_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_END | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/守护者之盾遗物.png" width="120" alt="守护者之盾遗物.png"> | [守护者之盾遗物.png](<模组/塔尔隆德帝国/图标源图/守护者之盾遗物.png>) | 遗物「守护者之盾」：银白金属古盾，表面流动细碎光点（品红底） | 1024×1024 · 958 KB | 塔尔隆德：ICON_GREATWORK_TSOD_TALRONDE_GUARDIAN_SHIELD | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/恶龙与骑士.png" width="120" alt="恶龙与骑士.png"> | [恶龙与骑士.png](<模组/塔尔隆德帝国/图标源图/恶龙与骑士.png>) | 遗物「恶龙与骑士」：蓝皮金角旧故事书，封面浮雕巨龙与持枪骑士（品红底） | 1024×1024 · 1.2 MB | 塔尔隆德：ICON_GREATWORK_TSOD_TALRONDE_MELITA_RELIC_2 | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/第三颗辅助心脏.png" width="120" alt="第三颗辅助心脏.png"> | [第三颗辅助心脏.png](<模组/塔尔隆德帝国/图标源图/第三颗辅助心脏.png>) | 遗物「第三颗辅助心脏」：蓝钢机械龙心，外绕一圈青色灯环（品红底） | 1024×1024 · 1.3 MB | 塔尔隆德：ICON_GREATWORK_TSOD_TALRONDE_MELITA_RELIC_1 | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/梅丽塔单位肖像.png" width="120" alt="梅丽塔单位肖像.png"> | [梅丽塔单位肖像.png](<模组/塔尔隆德帝国/图标源图/梅丽塔单位肖像.png>) | 梅丽塔（人形）单位肖像：紫发、紫纱、黑色角冠（品红底） | 1024×1024 · 1.1 MB | 塔尔隆德：ICON_UNIT_TSOD_TALRONDE_MELITA_PORTRAIT | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/蓝龙梅丽塔肖像.png" width="120" alt="蓝龙梅丽塔肖像.png"> | [蓝龙梅丽塔肖像.png](<模组/塔尔隆德帝国/图标源图/蓝龙梅丽塔肖像.png>) | 梅丽塔（蓝龙）单位肖像：修长蓝龙的头颈与部分翅膀（品红底） | 1024×1024 · 1.2 MB | 塔尔隆德：ICON_UNIT_TSOD_TALRONDE_MELITA_DRAGON_PORTRAIT | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/梅丽塔英雄横幅.png" width="120" alt="梅丽塔英雄横幅.png"> | [梅丽塔英雄横幅.png](<模组/塔尔隆德帝国/图标源图/梅丽塔英雄横幅.png>) | 梅丽塔英雄召募面板双拼横幅（400×256：蓝龙真身与梅丽塔半身合绘底板，用于生成在任/期满横幅） | 400×256 · 164 KB | 塔尔隆德：Heroes_Melita、Heroes_Melita_Expired | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/梅丽塔单位图标.png" width="120" alt="梅丽塔单位图标.png"> | [梅丽塔单位图标.png](<模组/塔尔隆德帝国/图标源图/梅丽塔单位图标.png>) | 梅丽塔（人形）单位剪影：角冠侧脸与飘起的面纱（白图黑底） | 1024×1024 · 279 KB | 塔尔隆德：ICON_UNIT_TSOD_TALRONDE_MELITA | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/蓝龙梅丽塔图标.png" width="120" alt="蓝龙梅丽塔图标.png"> | [蓝龙梅丽塔图标.png](<模组/塔尔隆德帝国/图标源图/蓝龙梅丽塔图标.png>) | 英雄梅丽塔（蓝龙形态）单位剪影源图：昂首振翅蓝龙剪影 | 1024×1024 · 69 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/梅丽塔委托按钮.png" width="120" alt="梅丽塔委托按钮.png"> | [梅丽塔委托按钮.png](<模组/塔尔隆德帝国/图标源图/梅丽塔委托按钮.png>) | 梅丽塔「秘银委托」技能按钮图标源图：UnitActions 银灰样式，封印卷轴配星盾 | 1024×1024 · 156 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/梅丽塔过载按钮.png" width="120" alt="梅丽塔过载按钮.png"> | [梅丽塔过载按钮.png](<模组/塔尔隆德帝国/图标源图/梅丽塔过载按钮.png>) | 梅丽塔「心脏过载」技能按钮图标源图：UnitActions 银灰样式，双环晶心配闪电放射纹 | 1024×1024 · 238 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/梅丽塔切形态按钮.png" width="120" alt="梅丽塔切形态按钮.png"> | [梅丽塔切形态按钮.png](<模组/塔尔隆德帝国/图标源图/梅丽塔切形态按钮.png>) | 梅丽塔「人龙形态切换」技能按钮图标源图：UnitActions 银灰样式，双向弧箭配人形/龙首 | 1024×1024 · 225 KB | 未使用：改用官方图标，见 docs/art-todo.md | 程序绘制 |
| <img src="模组/塔尔隆德帝国/图标源图/秘银龙使单位肖像.png" width="120" alt="秘银龙使单位肖像.png"> | [秘银龙使单位肖像.png](<模组/塔尔隆德帝国/图标源图/秘银龙使单位肖像.png>) | 秘银龙使单位肖像：银蓝短发、一对后掠龙角的青年，深蓝银边礼服，手持封印契约卷轴（品红底） | 1024×1024 · 1.0 MB | 塔尔隆德：ICON_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY_PORTRAIT | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/元素畸变单位图标.png" width="120" alt="元素畸变单位图标.png"> | [元素畸变单位图标.png](<模组/塔尔隆德帝国/图标源图/元素畸变单位图标.png>) | 元素畸变单位剪影：晶石宽肩、双爪、下身碎裂的元素怪正面（白图黑底） | 1024×1024 · 298 KB | 塔尔隆德：ICON_UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/元素畸变单位肖像.png" width="120" alt="元素畸变单位肖像.png"> | [元素畸变单位肖像.png](<模组/塔尔隆德帝国/图标源图/元素畸变单位肖像.png>) | 元素畸变单位肖像：暗岩与冰蓝晶体构成的元素怪上半身，裂缝透出熔光（品红底） | 1024×1024 · 1.2 MB | 塔尔隆德：ICON_UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION_PORTRAIT | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |
| <img src="模组/塔尔隆德帝国/图标源图/成年礼项目.png" width="120" alt="成年礼项目.png"> | [成年礼项目.png](<模组/塔尔隆德帝国/图标源图/成年礼项目.png>) | 成年礼项目图标：裂开的龙蛋向两侧展开一对小翼（银灰蓝图标样式，品红底） | 1024×1024 · 888 KB | 塔尔隆德：ICON_PROJECT_TSOD_TALRONDE_COMING_OF_AGE | Antigravity CLI（gemini-helium-high，Nano Banana）照 mods/talronde-empire/docs/icon-prompts.md 生成，2026-12-24 |

## 通用素材：移进了 civ6-modding 技能

2026-10-27 按用户要求：不属于本系列的通用素材放进 `civ6-modding` 技能（`civ6-modding-suite/skills/civ6-modding/assets/`，体积大、是第三方作品，不入库，清单在技能的 `references/local-resources.md`）；技能已经有的就删掉（在回收站）。原来的 `Civ6 modding/通用模板/` 已不存在。

| 原位置 | 现在 | 说明 |
|---|---|---|
| `通用模板/历史图片模板（集合）/（25 个：1.psd、10.psd、11.psd、12.psd……）` | `civ6-modding/assets/templates/moment/` | 技能原来没有，加进去 |
| `通用模板/历史图片模板（集合）/（1 个：如何使用.docx）` | 删掉 | 技能已有：步骤写在 civ6-modding-art「历史时刻插图」，texture --moment 是它的脚本版 |
| `通用模板/忠诚度Overlay/（3 个：Loyalty_Overlay_Template.psd、Loyalty_Pressure_Template.psd、制作一组Overlay.docx）` | `civ6-modding/assets/templates/loyalty-overlay/` | 技能原来没有，加进去 |
| `通用模板/（1 个：领袖头像模板.psd）` | `civ6-modding/assets/templates/` | 技能原来没有，加进去 |
| `通用模板/资源图标底板/（4 个：Resources256BG.png、Resources256FOWBG.png、战略资源.png、战略资源（战争迷雾）.png）` | `civ6-modding/assets/templates/resource-plates/` | 技能原来没有，加进去 |
| `通用模板/官方图标参考/（1 个：building_factory.png）` | 删掉 | 技能已有：art_pipeline.py ref ICON_BUILDING_FACTORY 裁出的图铺在 (70,90,120) 底色上逐像素相同 |
| `通用模板/官方图标参考/（1 个：building_factory_FOW.png）` | 删掉 | 技能已有：art_pipeline.py ref ICON_BUILDING_FACTORY（_FOW） 裁出的图铺在 (70,90,120) 底色上逐像素相同 |
| `通用模板/官方图标参考/（1 个：district_campus.png）` | 删掉 | 技能已有：art_pipeline.py ref ICON_DISTRICT_CAMPUS 裁出的图铺在 (70,90,120) 底色上逐像素相同 |
| `通用模板/官方图标参考/（1 个：district_campus_FOW.png）` | 删掉 | 技能已有：art_pipeline.py ref ICON_DISTRICT_CAMPUS（_FOW） 裁出的图铺在 (70,90,120) 底色上逐像素相同 |
| `通用模板/官方图标参考/（9 个：greatperson_generic_admiral.png、greatwork_writing_index0.png、promotion_26.png、promotion_ranger_alpine_15.png、promotion_spyglass_17.png、religion_icon_270_islam.png、religion_icons_50.png、religion_moment_book.png、upload_2019-7-4_10-40-47.png）` | `civ6-modding/assets/official-refs/` | 技能原来没有，加进去 |
| `通用模板/官方图标参考/（1 个：project_campus.png）` | 删掉 | 技能已有：art_pipeline.py ref ICON_PROJECT_ENHANCE_DISTRICT_CAMPUS 裁出的图铺在 (70,90,120) 底色上逐像素相同 |
| `通用模板/官方图标参考/（1 个：unit_icon_crossbowman.png）` | 删掉 | 技能已有：art_pipeline.py ref ICON_UNIT_CROSSBOWMAN 裁出的图铺在 (70,90,120) 底色上逐像素相同 |
| `通用模板/官方图标参考/（1 个：unit_icon_crossbowman_FOW.png）` | 删掉 | 技能已有：art_pipeline.py ref ICON_UNIT_CROSSBOWMAN（_FOW） 裁出的图铺在 (70,90,120) 底色上逐像素相同 |
| `通用模板/官方图标参考/（1 个：unit_portrait_crossbowman.png）` | 删掉 | 技能已有：art_pipeline.py ref ICON_UNIT_CROSSBOWMAN_PORTRAIT 裁出的图铺在 (70,90,120) 底色上逐像素相同 |
| `文明6 MOD辅助工具 v1.64.exe` | `civ6-modding/assets/tools/文明6 MOD辅助工具 v1.64.exe` | 技能原来没有，加进去 |
| `Effects, Reqs & Collections1120` | 删掉 | 技能已有：26 个 HTML 与 kb/companion-html/ 逐字节相同（resources/sheet.css 先拷了过去） |
| `通用模板/README.md` | 删掉 | 目录说明，内容并入 local-resources.md |

## 去重：删掉的 53 个文件

都在 Windows 回收站里，按原路径可以还原。比较方法：SHA-256 找逐字节相同的；8×8 差值哈希与均值哈希（汉明距离 ≤ 10、宽高比差 ≤ 3%）找同一张图的不同版本，再逐对看图确认（裁切、抠图、修图、加字的都算不同的图，留着）。同一组里留分辨率最高的，其次 PNG 优先于 JPG，再次文件大的；完全相同时留工具读的那份或有名字的那份。

| 删掉的文件 | 尺寸 | 原因 | 留下的那份（现在的位置） |
|---|---|---|---|
| `TSODCecilEmpire/imgs/2fa9a8985e488beb762e2d008a1619a5a091320e.jpg` | 756x1355 · 100 KB | 逐字节相同；留有名字的那份 | `黎明之剑-素材/人物/丹尼尔和玛丽.jpg` |
| `TSODCecilEmpire/imgs/2fed0455551747b096bac02119251ff90c6fc910.jpg` | 1769x1152 · 821 KB | 逐字节相同；留有名字的那份 | `黎明之剑-素材/人物/上层叙事者-最后一个故事.jpg` |
| `TSODCecilEmpire/imgs/35499c710af067767f8c89409884955fc920a857.jpg` | 1591x2391 · 3.6 MB | 逐字节相同；留有名字的那份 | `黎明之剑-素材/人物/安达尔议长.jpg` |
| `TSODCecilEmpire/imgs/84db6684119f0945bbfb0bc160f07a99c8e47ec4.jpg` | 1236x2000 · 939 KB | 逐字节相同；留工具读的那份 | `黎明之剑-素材/人物/罗塞塔·奥古斯都大帝.jpg` |
| `TSODCecilEmpire/imgs/Cover.jpg` | 1080x1528 · 710 KB | 同一张画的缩小版（1080×1528 对 4134×5847） | `黎明之剑-素材/人物/c255074cee000815bacf1a8402b0e3ccd9a48e71.jpg` |
| `TSODCecilEmpire/imgs/DDS/IMG_LOADING_BACKGROUND_CECIL_EMPIRE.dds` | 2134x1067 · 12.1 MB | 逐字节相同 | `黎明之剑-素材/模组/塞西尔帝国/旧版导出/IMG_DIPLOMACY_BACKGROUND_CECIL_EMPIRE.dds` |
| `TSODCecilEmpire/imgs/DDS/IMG_LOADING_FOREGROUND_CECIL_EMPIRE.dds` | 757x1514 · 6.1 MB | 逐字节相同 | `黎明之剑-素材/模组/塞西尔帝国/旧版导出/IMG_DIPLOMACY_FOREGROUND_CECIL_EMPIRE.dds` |
| `TSODCecilEmpire/imgs/DDS/IMG_SELECTION_FOREGROUND_CECIL_EMPIRE.dds` | 757x1514 · 6.1 MB | 逐字节相同 | `黎明之剑-素材/模组/塞西尔帝国/旧版导出/IMG_DIPLOMACY_FOREGROUND_CECIL_EMPIRE.dds` |
| `TSODCecilEmpire/imgs/Processed Images/IMG_LOADING_FOREGROUND.jpg` | 757x1514 · 233 KB | 同一张图（757×1514）；JPG 有损，DDS 无损 | `黎明之剑-素材/模组/塞西尔帝国/旧版导出/IMG_DIPLOMACY_FOREGROUND_CECIL_EMPIRE.dds` |
| `TSODCecilEmpire/imgs/Processed Images/LEADER_TSOD_GAWAIN_CECIL_LOADING_FOREGROUND.png` | 39x39 · 1 KB | 逐字节相同（39×39 空白占位图） | `黎明之剑-素材/模组/塞西尔帝国/加工图/FALLBACK_NEUTRAL_LEADER_TSOD_GAWAIN_CECIL.png` |
| `TSODCecilEmpire/imgs/Processed Images/RESOURCE_TSOD_CE_POTION_22.png` | 22x22 · 2 KB | 256 母图直接缩成的 22px（游戏用的贴图在 src/Textures） | `黎明之剑-素材/模组/塞西尔帝国/加工图/ICON_RESOURCE_TSOD_CE_POTION.png` |
| `TSODCecilEmpire/imgs/d422f1d630c6c674aba44199556fe526f5e8ffc9.jpg` | 2264x1352 · 767 KB | 同一张图，尺寸相同、只差 4 字节元数据；留有名字的那份 | `黎明之剑-素材/建筑与造物/战锤坦克.jpg` |
| `TSODCecilEmpire/imgs/e4295193a2d976d1.jpg` | 500x778 · 59 KB | 同一张画的缩小版（500×778 对 870×1352） | `黎明之剑-素材/人物/莱特.jpg` |
| `TSODCecilEmpire/imgs/matilda.jpg` | 1999x3508 · 4.2 MB | 逐字节相同；留工具读的那份 | `黎明之剑-素材/人物/玛蒂尔达·奥古斯都.jpg` |
| `TSODCecilEmpire/imgs/南境盗圣 · 1 铜.jpg` | 2048x2048 · 445 KB | 逐字节相同；留工具读的那份 | `黎明之剑-素材/模组/塞西尔帝国/图标源图/promotion_master_thief.jpg` |
| `TSODCecilEmpire/imgs/夜幕之城的女主人.jpg` | 2048x2048 · 806 KB | 逐字节相同；留工具读的那份 | `黎明之剑-素材/模组/塞西尔帝国/图标源图/promotion_night_mistress.jpg` |
| `TSODCecilEmpire/imgs/暗夜神选 · 3 金.jpg` | 2048x2048 · 473 KB | 逐字节相同；留工具读的那份 | `黎明之剑-素材/模组/塞西尔帝国/图标源图/promotion_shadow_chosen.jpg` |
| `TSODCecilEmpire/imgs/暗影生物 · 2 银.jpg` | 2048x2048 · 787 KB | 逐字节相同；留工具读的那份 | `黎明之剑-素材/模组/塞西尔帝国/图标源图/promotion_shadow_creature.jpg` |
| `TSODCecilEmpire/imgs/暗影视界 · 1 铜.jpg` | 2048x2048 · 1.2 MB | 逐字节相同；留工具读的那份 | `黎明之剑-素材/模组/塞西尔帝国/图标源图/promotion_shadow_realm.jpg` |
| `TSODCecilEmpire/imgs/酒馆女王 · 2 银.jpg` | 2048x2048 · 1.2 MB | 逐字节相同；留工具读的那份 | `黎明之剑-素材/模组/塞西尔帝国/图标源图/promotion_tavern_queen.jpg` |
| `TSODCecilEmpire/imgs/领袖头像模板.psd` | 256x256 · 20.6 MB | 逐字节相同 | `civ6-modding-suite/skills/civ6-modding/assets/templates/领袖头像模板.psd` |
| `TSODTyphonEmpire/images/上层塔尔隆德云顶神殿.jpg` | 2549x1277 · 282 KB | 逐字节相同 | `黎明之剑-素材/地点与场景/上层塔尔隆德设定更新，云顶神殿.jpg` |
| `TSODTyphonEmpire/images/场景——旧时代的骑士们.jpg` | 753x1350 · 74 KB | 逐字节相同；留工具读的那份 | `黎明之剑-素材/地点与场景/场景——旧时代的骑士们.jpg` |
| `TSODTyphonEmpire/images/巨鹿阿莫恩-印象插画.jpg` | 2051x1356 · 349 KB | 逐字节相同 | `黎明之剑-素材/人物/巨鹿阿莫恩-印象插画.jpg` |
| `TSODTyphonEmpire/images/誓约石环.jpg` | 2407x1347 · 267 KB | 逐字节相同；留名字更全的那份 | `黎明之剑-素材/地点与场景/场景-联盟成立-誓约石环.jpg` |
| `TSODTyphonEmpire/images/龙神恩雅.jpeg` | 597x1359 · 156 KB | 逐字节相同 | `黎明之剑-素材/人物/塔尔隆德众神-恩雅.jpg` |
| `TSODCecilEmpire/refs/历史图片模板（集合）/` 全部 26 个（25 个 PSD + `如何使用.docx`） | 60.5 MB | 与工作区根目录那份逐个逐字节相同 | `civ6-modding/assets/templates/moment/`（`如何使用.docx` 后来也删了：技能已有其步骤） |

## 备注

- 塞西尔 `src/Textures/*.tex` 里的 `m_SourceFilePath`（如 `//civ6/main/src\imgs\Processed Images\…_128.png`）只是 AssetEditor 记下的来源，构建不读：这些路径搬家前就不存在，mod 照常构建、进游戏。没改。
- 梦境之城的 `imgs/`（工坊海报、图标、说明图）已入库、随工坊发布，没动；其中 `poster.jpg` 与 `人物/aEChaBZ.jpg` 是同一个文件。
- 提丰的 worktree 分支 `war-god-religion-1aa74f` 里的工具还指向旧的 `images/`；main 上已改。
