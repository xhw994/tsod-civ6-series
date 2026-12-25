# 美术：素材库、出图规格、各 mod 的工具

尺寸、DDS / XLP、ArtDef、抠图算法、FOW、历史时刻的官方样式这些通用做法都在 `civ6-modding/domains/art/index.md`；本文件只写本系列的约定。

## 1. 素材库

系列共用的设定图、插画、小说原文和各 mod 的美术工作文件都在仓库的 `library/`（原「黎明之剑-素材」，位置见 `local-resources.md`），目录是它的 `README.md`（人读）与 `catalogue.csv`（机读，每文件一行：`path, folder, depicts, width, height, bytes, origin, used_by, dropped_duplicates, status`）。

| 文件夹 | 放什么 |
|---|---|
| `人物/` `地点与场景/` `徽记与地图/` `建筑与造物/` | 归好类的设定图、插画、截图 |
| `小说/` | 六卷 txt、epub、`名字.md` |
| `模组/<mod 中文名>/图标源图/` | 用户照该 mod `docs/icon-prompts.md` 生成的源图，文件名照提示词文档；工具直接读这里 |
| `模组/<mod 中文名>/加工图/` 等 | 该 mod 的抠图、母图、PSD、旧导出 |
| `新素材/` | **用户新给的图先放这里** |

- 用户给了新图：放进 `新素材/` → 看图、归进主题文件夹 → 在 `README.md` 的对应表和 `catalogue.csv` 各加一行（`depicts` 写画了什么，认不出的 `status` 写 `待用户标注` 并列进 README 的待标注清单）。没归档前工具读不到它。
- 不限本系列的通用素材（PS 模板、官方参考图、工具）不进这里，进 `civ6-modding` 技能的 `assets/`（见那边的 `references/local-resources.md`）；技能脚本能直接生成的（`art_pipeline.py ref` 裁的官方图标）不存副本。
- mod 仓库里不再有 `imgs/` `refs/` `images/`（`.gitignore` 里还留着防误提交）；工具生成的 PNG 中间产物在 `art/generated/`（不入库），交付物是 `src/Textures/` 的 `.dds` + `.tex`。
- **被工具读的文件改名、挪动之前，先改工具里的路径**。裁切框按源图像素写：换一张分辨率不同的「同一张图」会裁歪。挪完重跑工具到临时目录，与已提交的贴图逐字节比对。

## 2. 出图：Claude 写规格，用户生图，Claude 裁切登记

最终美术不由 Claude 生成（用户 2026-10-23 定）。流程：

1. Claude 在 mod 的 `docs/icon-prompts.md` 写规格书，**每个资产只要一张图**。
2. 用户用外部生图工具（哈基米 / Gemini、Midjourney）出图，放进 `模组/<mod>/图标源图/<文件名>`。
3. Claude 抠图、缩放到全部尺寸、做 FOW、套六边形或盾牌、出 DDS、登记、构建，在 test-log 记一轮让用户进游戏看。

`icon-prompts.md` 的结构（照提丰、塞西尔两份）：

```markdown
# 待生成图标：提示词与规格（<mod>）
一句话：替换哪些暂借官方的图标；每项只生成 1 张；我负责抠图、缩放、FOW、底座、登记。
（可选）一张总表：类 | 数量 | 游戏里在哪显示、多大 | 现在显示什么 | 要你出的图
风格参考图表：参考图文件 | 对应要生成的（用 `art_pipeline.py ref <官方图标名> --out art/generated/refs` 裁，Midjourney 用 --sref）

## 通用规格（每张都要满足）
- 正方形 1:1，至少 1024×1024，PNG；主体居中，四周留白约 6%
- 背景按每项写的纯色，无渐变、无纹理、无地面阴影；不要文字、水印、签名、边框
- 光源左上
- 存放：`library/模组/<mod>/图标源图/`，文件名照每项

## ① <资产名> → `图标源图/<文件名>.png`
- 游戏里在哪显示、最小多大（例：单位旗帜 22px）
- 要画什么、画法（例：纯黑平面剪影放在纯白背景，粗线条大块面）
- 避开（含以前被否的样子及原因）
- 方案 A（推荐）/ B / C：每个方案一段中文提示词（给哈基米）+ 一段英文提示词（给 Midjourney，带 --ar 1:1 --no text, watermark, border）
- 验收：缩到 N 像素还认得出什么

## 我这边拿到图后做的事
逐条：抠图方式、尺寸列表、FOW、底座颜色、改哪个登记文件、构建部署
```

背景色按类型（照 `civ6-modding/domains/art/index.md`「用生图工具出源图」）：单位、文明、宗教、晋升图案用纯黑剪影 + 纯白底；单位肖像、建筑用彩绘 + 纯品红底；区域、项目只画中间图案 + 纯黑底。

### 用户的美术偏好（各 mod test-log 的决定表）

- 图标里**不要新月、星星、十字、六芒星**这类会被读成宗教或国旗的符号（塞西尔「暗夜神选」第一版因此重做）。取自素材库旗面的国徽照原样保留（白银国徽顶端的十字星芒）。
- 单位图标要**宽**、有攻击感；「细杆顶一个圆」在旗帜上像棒棒糖 / 变身杖（提丰战斗法师第一版）。两根细长物交叉在 22px 会糊成一个叉。
- 宗教标志不要和本国国徽撞（不要四分盾、皇冠），也不要像官方已有的宗教符号。
- 领袖头像以**头部居中**，不加圆环、红边（官方领袖都没有）。立绘**近身裁切，人物占满画面**。
- 外交立绘不做边缘虚化（窄图虚化后像人棍），用抠图的整个宽度，**不做 AI 补图**。
- 原作者许可本系列使用 AI 生成的美术与模型。缺图源的（伟人肖像、背景、历史时刻、模型等）照该 mod 的 `icon-prompts.md` 写规格，由用户用外部工具生成。

## 3. 各 mod 的美术工具与套件里的对应物

mod 自己的 `tools/` 是为该 mod 写死参数的版本；新 mod 优先直接用 `civ6-modding` 套件的脚本，套件做不到的再照 mod 的工具写。

| mod 工具 | 做什么 | 套件对应 |
|---|---|---|
| 塞西尔 / 提丰 `tools/make_art.py` | 从素材库裁出领袖立绘、背景、外交背景、历史时刻、晋升、巨作等全部贴图 → `src/Textures/*.dds` + `.tex`、`art/generated/*.png`；`--preview DIR` 出对照拼图；顶部常量 `IMG` 指向素材库 | `art_pipeline.py texture` / `icon` / `xlp` |
| 提丰 `tools/icon_art.py` | 用户交的源图 → 单位、肖像、区域、建筑、项目图标全尺寸 + FOW | `art_pipeline.py icon <类型>` |
| 提丰 `tools/make_unit_artdef.py` | 照抄官方单位条目 + 换成员 + `USE_CIV_COLOR` 写 `Units.artdef` | `unit_artdef.py` |
| 提丰 `tools/make_building_artdef.py` | 特色建筑替换区域里的原版建筑：`Buildings.artdef` + `Landmarks.artdef`（照日本电子厂） | 无脚本；做法在 `civ6-modding/domains/art/index.md`「区域与建筑模型」 |
| 提丰 `tools/make_culture_artdef.py` | `Civilizations.artdef`（音频）与 `Cultures.artdef`（城市风格、单位外观），照一个官方文明追加 | 无脚本；做法在 `civ6-modding/domains/art/index.md`「文化外观」 |
| 提丰 `tools/make_loyalty_overlay.py` | 忠诚度 Overlay 512 / Pressure 128 | `art_pipeline.py loyalty` |
| 提丰 `tools/make_religion_art.py` | 可选宗教：宗教图标 22/50/100/270、3D 宗教透镜（Overlay 512、Pressure 128）、2D 战略视图 128、历史时刻印章 166×122，并切换登记 | 无（结构见提丰 `docs/ids.md` §10，未实测） |
| 塞西尔 / 提丰 `tools/restore_cooked_entries.py` | 构建后把 cooker 改成 `TB_ERROR` 的 DLC 引用还原 | `restore_cooked.py`（`build_mod.py` 构建后自动跑） |
| 塔尔隆德 `tools/bake_icons.py`、`process_step3.py`、`setup_talronde_art.py` | 源图 → 图标、按钮、历史时刻、遗物全尺寸；领袖图与国徽；XLP、ArtDef、图标 SQL 与借用官方图标的别名。出图进度在 [`art-todo.md`](art-todo.md) | `art_pipeline.py` 的函数 |
| 梦境之城 `tools/make_icon.py` / `make_cover.py` | 脚本画城邦图标；工坊封面（见 `release.md`） | 封面无对应 |

工具的写法：`python -X utf8 tools/<工具>.py`；读官方素材的要传游戏安装目录；可重复运行（按名字替换自己的条目）；生成后跑一次逐字节比对确认没误改已提交的贴图。

## 4. 历史时刻

两个文明 mod 的历史时刻都已改成官方的**单色速写样式**（456×332、棕黄单色、四边渐隐；塞西尔 `d029699`、提丰 `f87250c`）：`art_pipeline.py texture <图> MOMENT_<类型>_<ID> --moment [--mask 模板.psd]`。新 mod 照这个出，不放不透明的彩色截图。

- 每个特色单位 / 区域 / 建筑一张，登记进 `MomentIllustrations`（见 `civ6-modding/domains/art/index.md`）。
- 宗教的「创立宗教」时刻不是整幅画：官方所有宗教共用一本摊开的圣典，只在左页盖一个 166×122 的棕色印章。
- 图源从素材库挑：场景图、设定图截取主体（提丰的法师塔时刻经用户同意借了塞西尔的塔身）。

## 5. 国徽、配色、模型

- 国徽照素材库 `徽记与地图/` 的原著图；配色写进 `*_Colors.sql`，命名照塞西尔 `TsoDCE_Colors.sql`（主色、备色 1、备色 2 各一对）。
- 模型优先复用官方素材（法师塔用埃塞俄比亚包的炼金学会，战斗法师用审判官的法袍 + 投石兵的远程动作）。用到 DLC 素材就正式声明依赖（用户定：默认全 DLC，不做无 DLC 退路）。
