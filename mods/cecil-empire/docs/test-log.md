# 塞西尔帝国：实机测试

这个文件只有一个用处：**告诉你进游戏要测什么**，以及把每轮结果记下来。原来的 `test-plan.md` 已并进来。

- 第一节是**现在要测的全部内容**，测一项勾一项就行。
- 第二节是你定过的规矩；第三节是历史记录（每轮改了什么、日志证据），一般不用看。
- 测完告诉我「测完了」，写上不对的编号（比如「A3 按钮没出现」）。日志我自己读（`%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VI\Logs\`，下次启动游戏就会被覆盖，所以测完先别重开游戏）。

## 一、待测清单

**版本 3**（英文专名，不带琥珀 3D 模型）：G1–G5 已于 11-27 实机通过，见第三节。

**琥珀 3D 模型**：用户 11-27 定为做失败，不进版本 3；重做前没有要测的。

**10-28 第三轮实测全部通过**（构建 `996216d`）。之后改了两张领袖贴图：F1 已通过，看一眼 F2 即可发布。

F2（载入画面不再多一个高文）已于 11-27 实机通过。

只剩碰到再看的美术（不挡发布）：

| # | 什么时候能看到 | 看什么 |
|---|---|---|
| D2 | 菲尔姆的巨作出现在巨作界面 | 《烽火》是骑马擎旗的骑士海报，《移民》是魔能列车旁的旅人海报 |
| D3 | 忠诚度透镜，塞西尔影响别国城市时 | 压力箭头上的徽记和其他文明差不多大；「将脱离」警告图层还在 |
| D4 | 战争迷雾里的单位和魔能方尖碑 | 官方界面几乎不取单位和建筑的迷雾图标，看不到是正常的 |

## 二、你定过的规矩

| 日期 | 决定 |
|---|---|
| 10-23 | 用户美术不进仓库（10-27 起在 `../Civ6 modding/黎明之剑-素材/`）。 |
| 10-23 | 立绘近身裁切，人物占满画面；领袖头像以头部居中、不加圆环。 |
| 10-23 | 最终美术不由我们生成：写提示词与规格（`docs/icon-prompts.md`），用户出图，我们缩放、登记。 |
| 10-21 | 本地提交，不推送。 |
| 10-25 | 外交画面用坐姿高文（`imgs/8ab7bc05….jpg`）配太空星球背景（`imgs/57c9a50d….jpg`），高文站在星球这边。 |
| 10-25 | 外交立绘不做边缘虚化（原图本来就窄，虚化后像人棍）；用抠图的整个宽度、不裁他的右手；不做 AI 补图。 |
| 10-25 | 晋升等图案里不要新月、星星、十字、六芒星这类可能被读成宗教 / 国旗的符号（暗夜神选第一版因此重做）。 |
| 10-25 | 新加的场景图用作戈尔贡平台的历史时刻和两部巨作的海报图标；原著海报按提示词出图是可选的，会替换速写版。 |
| 10-27 | 美术素材移到 `../Civ6 modding/黎明之剑-素材/`（提交 `3caf3af`），仓库里不再有 `imgs/`、`refs/`。 |
| 10-27 | 剩下 6 位伟人肖像不拿 AI 做，先放弃。 |
| 10-27 | 工坊请求的取舍记在 `docs/projects.md`（前期文化、圣言录、和而不同尤里卡、P3 项都不做）。 |
| 10-28 | 测试只看这一个文件：`test-plan.md` 并进来，待测清单放最前面。 |
| 10-28 | 琥珀的新技能是隐退（伟人通用的那种），隐退后给全国加成；不是被动能力。 |
| 10-28 | 百科只加「地点」（不含索林巨树），「人物」不加。 |
| 10-28 | 自建 ID 统一加 `TSOD_CE_` 前缀（两年的 mod，不考虑旧存档）。 |
| 10-28 | 赛琳娜没有肖像。 |
| 10-28 | 琥珀隐退在**外交区**建成后解锁（不是市政广场的外交部）；建成前不显示按钮，不显示灰按钮。 |
| 10-28 | 琥珀说明只写「通过探索事件获得三倍经验值。建成外交区后可隐退。」，不展开后面的效果；隐退说明只写永久能见度。 |
| 10-28 | 魔能方尖碑不提秘密结社（10-27 加的虚空吟唱者提示撤回）。 |
| 10-28 | 文明、领袖能力说明不换行，省地方。 |
| 10-28 | 文明百科「概念」是玩法介绍，不是 lore：塞西尔、提丰都不加概念页面（地点页撤回）。 |

## 三、历史记录

### 美术补缺 · 10-24（未进游戏）

- 构建：本条所在提交，`--clean` 重建通过；部署的 artdef 里 0 个 `TB_ERROR`、0 个被清空的元素引用；`validate_mod` 0 错误；`loc_audit` 报的 3 个是 SQL 拼接前缀（`'LOC_..._TSOD_CE_' || ...`），拼出的 tag 都有定义。
- 改动：
  - 高文立绘：外交备用立绘（825×1024）和载入画面前景（731×1461）原来是 39×39 空图，现由 `tools/make_art.py` 从 `imgs/Processed Images/LEADER_TSOD_GAWAIN_CECIL_NEUTRAL.png` 生成；选领袖界面立绘同源，裁掉顶部空白（头顶从 18% 处提到约 10%）。
  - XLP 包改名加 `TsoDCE_` 前缀：`TsoDCE_UITextures`（原 CecilEmpireUITextureDDS）、`TsoDCE_UILeaders`、`TsoDCE_UIPrideMoments`、`TsoDCE_LeaderFallbacks`、`TsoDCE_UILensAsset`；Art.xml、FallbackLeaders/Overlay artdef、civ6proj 同步。
  - 琥珀、戈尔贡平台新增 FOW 图标（22–256）。注意：原版界面脚本只给资源图标加 `_FOW`，没有地方取单位的 `_FOW`，所以游戏里多半看不到它们，属于补齐。
  - `tools/restore_cooked_entries.py` 换成提丰的新版。


### 清理旧文件、补魔力方尖碑 FOW · 10-24（未进游戏，与上一条一起测即可）

- 构建：本条所在提交，`--clean` 重建。
- 删掉的旧文件（都查过没有任何引用）：
  - `src/Assets/Loyalty_Overlay_TSOD_Cecil_Empire_Box.ast`、`Loyalty_Pressure_TSOD_Cecil_Empire_Box.ast`：2024-08 改名留下的副本，和现用的 `Loyalty_*_Tsod_CE_Box.ast` 定义同名资产，材质名还是旧拼写；两份同名资产 cooker 取哪份没保证，删掉只留现用的。
  - `src/Textures/ICON_LEADER_CECIL_EMPIRE_GAWAIN_*`（8 个尺寸）：2023 年旧命名的领袖图标，早已换成 `ICON_LEADER_TSOD_GAWAIN_CECIL_*`，没在任何 XLP 或图标表里。
  - `src/` 下 10 个空的素材文件夹（Animations、Geometries 等，提丰没有它们也照常构建）。
  - 仓库根目录 `Cooked/`（2024-05 的旧烘焙产物，含旧包名的 BLP；现在的构建不写这里）：已移到回收站，没进过 git。
- 新增：魔力方尖碑 FOW 图标（32–256，棕褐色，同提丰燃石酸化工厂的做法；官方每个建筑都有 `_FOW`）。
- `tools/make_art.py` 现在能处理用户交来的晋升、巨作图（`docs/icon-prompts.md`），没图时什么都不改。


### 伟人肖像 · 10-25（未进游戏）

- 用户决定：做伟人肖像，改百科让它按个人显示；3 位用现成图裁，另外 9 位写提示词给用户出图。
- 构建：本条所在提交，`--clean` 重建。
- 做法：
  - 新文件 `src/UI/CivilopediaPage_TsoDCE_GreatPersonPortraits.lua`，经游戏内 `ImportFiles` 加载（百科会加载所有 `CivilopediaPage_*.lua`）。它包一层 `AddPortrait`：在伟人页上，如果有名为 `ICON_<伟人类型>` 的图标就显示它，没有就照旧显示伟人单位图标。没替换官方伟人页，所以和改伟人页的 mod（如 Real Great People，它用的也是同一个图标名）不冲突。
  - 瑞贝卡·塞西尔、赫蒂·塞西尔、拜伦·柯克：从 `imgs/` 的角色图裁正方形胸像（头部居中），出 40 / 160 / 256，登记在新的 `Icons/TsoDCE_GreatPeopleIcons.xml`（游戏内 `UpdateIcons`）。
  - 其余 9 位的提示词按原著外貌写在 `docs/icon-prompts.md` ③，图放进 `imgs/icons/` 后跑 `tools/make_art.py` 即可。
- 塞西尔的伟人类别在百科伟人分区里各自成组（官方查询列出所有 `GreatPersonClasses`），所以页面本来就在。


### 外交画面换坐姿高文 + 星球背景、再加 3 张伟人肖像 · 10-25（未进游戏）

- 用户给图（10-25）：
  - 伟人：菲利普 `imgs/菲利普.jpg`、皮特曼·劳伦 `imgs/皮特曼·劳伦.jpg`、莱特 `imgs/莱特.jpg`，裁成胸像，同前 3 位。
  - 外交画面（别的文明找塞西尔对话时）：人物用 `imgs/8ab7bc0520467578f5c7a9e28db4febb322c0962.jpg`（坐姿、手扶额头的高文），背景用 `imgs/57c9a50de27fe58a5dbac4a33ecf461d4c709593.jpg`（太空与星球），「最好是高文在星球那边」。
- 构建：本条所在提交，`--clean` 重建。
- 做法：
  - 人物用的是 `imgs/Processed Images/LEADER_TSOD_GAWAIN_CECIL_NEUTRAL-1.png`：同一张画已抠好的透明底版本（发丝边缘干净），裁头到腰、手部完整，人物左右两侧切口做了渐隐。
  - 位置依据：`DiplomacyActionView.lua` 把备用立绘的**左边缘**放在屏幕宽度 0.60 处（领袖说话时）或 0.667 处（普通外交），垂直居中；`LeaderScene.xml` 把外交背景拉伸铺满全屏。所以 1920 宽的屏幕上高文站在约 75%–82% 处，背景按 16:9 裁成 1920×1080，星球放在 54%–100%、偏上一点，正好在他身后。
  - 选领袖界面与载入画面仍是穿铠甲的高文，没动。
- 剩 6 位伟人等用户出图（尼古拉斯·蛋、菲尔姆、詹妮·佩罗、桑提斯·赛德、卡迈尔·斯雷恩、诺里斯），提示词在 `docs/icon-prompts.md` ③。


### 外交立绘去掉虚化；新图做历史时刻和巨作 · 10-25（未进游戏）

- 用户反馈（看了上一轮的预览图）：「外交画面不要做高文的虚化，本身那张图就太窄了，再虚化就跟人棍一样了」。又往 `imgs/` 加了 24 张图，让看看能不能做新图（可选）。
- 构建：本条所在提交，`--clean` 重建。
- 改动：
  - 外交立绘：去掉所有边缘渐隐；人物放大约 7%，右边一直取到画的边（整条手臂），头部在屏幕上的位置不变（画面左边缘固定在锚点上，往左多取披风会把他推得更靠右）。画本身的左右边界会是直边。
  - 戈尔贡平台的历史时刻：原来是灰度的城墙速写，换成 `imgs/尘世黎明号4.jpg`（护盾下的六边形浮空要塞和装着合成脑的穹顶飞行器，彩色）。原著第 6 卷里戈尔贡平台就是尘世黎明号之后量产的同类浮空要塞，带反重力引擎和「主脑」。裁掉了右下角的水印。旧图在 git 里，要换回说一声。
  - 两部巨作不再借官方那本书：《烽火》用 `场景——旧时代的骑士们.jpg`，《移民》用 `场景速写——魔能列车穿过原野2.jpg`，暖色印成纸海报，带一点倾斜和投影。《移民》画面雾大，小尺寸偏糊；原著的《移民》海报是一艘船，按 `docs/icon-prompts.md` ② 出图会自动替换。
  - 其余新图没有对应的位置：塞西尔现有的特色单位、建筑都已有历史时刻，游戏只给特色单位、建筑、区域、改良设施配历史时刻；剩下 6 位伟人也没有能裁的图。


### 外交立绘取回整幅（含右手）· 10-25（未进游戏）

- 用户反馈：「原图就有一部分的右臂，只需要不裁剪原图就行了，没必要做 AI 生成图的版本；你做的那版把右臂裁掉太多了看得突兀」。
- 查证：抠好的 PNG（`imgs/Processed Images/LEADER_TSOD_GAWAIN_CECIL_NEUTRAL-1.png`）覆盖了原图 `8ab7bc05….jpg` 的整个宽度（原图 4134 宽，抠图覆盖 x 24–4120），所以左右都没有更多的画面；他的右手（画面左下角那只戴手套的手，x 70–600）一直在抠图里，是我的裁剪从 x=353 把它切成了两半。我上一轮把「右臂」当成了画面右边抬起扶额的那条手臂，补手臂的 AI 提示词和输入图都是按错的理解做的，已删掉（文档 ④ 节、`imgs/outpaint/`）。
- 改动：
  - 外交立绘取抠图的整个宽度和从头顶上方到底边，缩放 0.29（594×831），贴在 825×1024 画布的底边，不渐隐、不裁手。
  - 更正位置推算：游戏里 `SelectPlayer`（普通外交的主状态）把立绘左边缘放在屏幕宽度的 0.714 处（`w - w/3.5`），领袖说话时 0.60，退出说话时 0.667，我之前只算了后两个。1920 宽时 0.714 处只显示约 550 像素，所以整幅缩到 594 宽才能让脸和两只手都在屏幕里；右边的袖子会被屏幕边缘切掉一点，这是官方立绘也有的情况。
  - 背景的星球中心移到 83% 处（原来 77%），保证在说话（头在约 78%）和普通外交（头在约 90%）两种状态下他都站在星球前面。
- 构建：本条所在提交，`--clean` 重建。


### 琥珀的晋升图标（用户用哈基米出的图）· 10-25（未进游戏）

- 用户出了 7 张晋升图案（`~/Downloads`），6 张直接采用：暗影视界、南境盗圣、暗影生物、酒馆女王、夜幕之城的女主人、暗影权能。已收进 `imgs/icons/promotion_*.jpg`，由 `tools/make_art.py` 抠出剪影、画成官方样式的盾形徽章（铜 / 银 / 金 / 白金按级别）出 32×32。
- 第 7 张「暗夜神选」被用户否掉：月牙加四芒星像伊斯兰的新月星标，是我给的图案建议不好。`docs/icon-prompts.md` ① 里给了重做的三个方案（兜帽斗篷人 / 乌鸦 / 羽毛），都明确不要新月、星星、十字。出图前这个晋升还借官方望远镜图标（第 17 格），不会空白。
- 第一版徽章里图案只占 15/32，靴子带烟、眼睛加垛口糊成一团，白金底上的王冠和匕首几乎看不见；官方图案约 20 px 且有深色细边。改成图案占 19/32，加约 0.75 px 的深色描边后，6 个在 32 像素下都认得出。
- 构建：本条所在提交，`--clean` 重建。


### 第一轮实测（10-25 美术补全批）· 构建 fb5449e

- 构建：`fb5449e`（本批最后一个提交），已 `--clean` 重建部署。
- 用户按 `docs/test-plan.md` 测，反馈：「测完了这些都没问题」。没有逐项写哪些触发到了，所以下面分成日志能证明的和日志证明不了的。
- 日志证据（`Logs/` 下 16:24–16:25 的那次运行）：
  - `Modding.log`：Cecil 的模组加载；前端加载 3 个图标文件，游戏内两次开局各加载全部 7 个（含这批新增的 `TsoDCE_GreatPeopleIcons.xml`、`TsoDCE_UnitPromotionIcons.xml`、`TsoDCE_GreatworkIcons.xml`），`TsoDCE_IG_ImportFiles`（百科肖像脚本）已应用；提到本模组的行里 0 个错误。
  - `ArtDef.log`：5 个改名后的包都加载了：`TsoDCE_UITextures`、`TsoDCE_UILeaders`、`TsoDCE_UIPrideMoments`（前端）、`TsoDCE_LeaderFallbacks`（15:46:55，进游戏时）、`TsoDCE_UILensAsset`（15:47:09，忠诚度滤镜）；0 个 `TB_ERROR`，涉及本模组文件的错误 0 个。
  - `Lua.log`：0 个错误；`TsoDCE_CivilizationTraits` 正常初始化。
  - `UserInterface.log`：我们的晋升图标、巨作图标、历史时刻、备用立绘、单位和建筑图标，没有一条「找不到图标」；有肖像的 6 位伟人（瑞贝卡、赫蒂、拜伦、菲利普、皮特曼、莱特）也没有。
  - `Database.log`：报错的是别的模组（Real Great People 自己的图标文件重复定义、点击彩蛋文本重复等），没有一条涉及本模组。
- 预期内的日志噪音：还没有肖像的 6 位伟人（尼古拉斯·蛋、菲尔姆、詹妮·佩罗、桑提斯·赛德、卡迈尔·斯雷恩、诺里斯）每打开一页就记 `IconManager is unable to find the icon "ICON_GREAT_PERSON_INDIVIDUAL_TSOD_CE_…"`：256 的是我的百科脚本在探测有没有肖像，160 的是另一个伟人模组的页面脚本。找不到时页面退回伟人单位图标，功能没问题，只是日志里多几行；有了图自然消失。
- 日志证明不了的：第四档里难触发的几项（戈尔贡平台的历史时刻、菲尔姆的巨作、忠诚度警告图层、战争迷雾里的单位和建筑图标）是否被触发过，日志只能说明「触发时没出错」，不能说明「出现过」。这几项等碰到时再看，不算未通过。
- 结果：第一至第三档按用户反馈通过；第四档无失败记录。
- 待办：6 位伟人肖像、两部巨作的原著海报（可选）等用户出图，提示词在 `docs/icon-prompts.md`。

### 琥珀「军情局局长」、虚空吟唱者提示、Lua 测试 · 10-27（未进游戏；被动能力已被 10-28 的隐退取代）

- 用户反馈：赫蒂「军事工程师建铁路返还 1 煤」实测可用。它用的是 `Events.UnitOperationStarted`；提丰那边确认过核打击（`WMD_STRIKE`）收不到这个事件，所以「收不到」只针对核打击，建路（`BUILD_ROUTE`）收得到。
- 改动：
  - 琥珀新能力「军情局局长」：塞西尔玩家建成外交部（`BUILDING_GOV_CITYSTATES`）后，Lua 给玩家挂一次 `MODIFIER_TSOD_CE_AMBER_BUREAU_DIPLO_VISIBILITY`（`MODIFIER_PLAYER_ADD_DIPLO_VISIBILITY`，RunOnce + Permanent，做法同官方大商人玛丽·凯瑟琳·戈达德），+1 对所有文明的外交能见度，来源是新的 `SOURCE_TSOD_CE_AMBER_BUREAU`（「军事安全情报局」）；琥珀单位上加 `ABILITY_TSOD_CE_AMBER_BUREAU_CHIEF` 显示出来。玩家属性 `TSOD_CE_AmberBureauChief` 防止重复；读档时外交部已建成也会补上；每回合开始给新出现的琥珀补能力。与「暗影权能」的 +1 叠加。
  - 魔能方尖碑说明末尾加一段：秘密结社模式下加入虚空吟唱者后，纪念碑由旧神方尖碑取代，不能再造魔能方尖碑（中英文）。
  - 新增 `tests/run_tests.lua`（`luajit tests/run_tests.lua`）：37 项，覆盖初始化、首个区域 / 建筑授予伟人、高文的点数加成与上限、瑞贝卡和卡迈尔的主动、赫蒂返煤、琥珀的寨子与自然奇观经验、军情局局长（含旧档与重复）。写测试时抓到一个新代码的错：`OnTurnBegin` 调用了定义在它后面的局部函数，游戏里会报 nil，已改。
- 静态检查：`loc_audit`、`lua_lint`、`modifier_lint` 没有新问题；数据库加载测试 0 错误、0 新外键违例（`--prefix` 要带上 40 个不含 TSOD 的自建 ID，列表在 `docs/release-checklist.md` §6）。顺带修了技能里 `db_load_test.py` 的清旧行：官方把 `UnitPromotionModifiers.UnitPromotionType` 声明成 INTEGER，原来只清 TEXT 列，会留下旧行报假错。


### 历史时刻改成官方样式、忠诚度压力图标缩到官方大小 · 10-27（未进游戏）

- 用户在时间线卡片里的对比图上选的：历史时刻用「墨线速写」（四个方案：不改 / 单色印相 / 墨线速写 / 保留原色）；压力图标的徽记缩到 44 px。
- 依据：
  - 官方 288 张 456×332 的 `Moment*.dds`：不透明处亮度约 53–196，深棕到暖黄单色，四边渐隐成透明；画风是墨线稿。直接调成单色时，深色的画会糊成一团深棕，所以先转成铅笔 / 墨线速写再上色。
  - 边缘：把 25 个历史时刻 PS 模板逐个和官方的平均透明度比，挑最接近的 6 个，每张时刻用一个（官方的边也各不相同）：戈尔贡平台 11、魔能方尖碑 13、琥珀 7（提丰用 12、15、6）。技能脚本自己生成的边比这 6 个都差（偏不透明）。
  - 官方 85 张 `Loyalty_Pressure_*.dds`：徽记长边中位数 43 px（36–54）；塞西尔原来 62 px。
- 改动（`tools/make_art.py`，提交 `d029699`）：
  - 三张时刻都由工具生成。戈尔贡平台照旧裁 `建筑与造物/尘世黎明号4.jpg`；原来手做的魔能方尖碑、琥珀改从库里的 `模组/塞西尔帝国/加工图/MOMENT_*.png` 生成（这两张 PNG 与原来的 DDS 逐像素相同）。琥珀那张本来四角就是透明的抠图，透明部分保留。
  - `LOYALTY_PRESSURE_TSOD_CECIL_EMPIRE`：从 `加工图/LOYALTY_PRESSURE_TSOD_CECIL_EMPIRE.png` 等比缩小生成，只写 .dds（带完整 mip），手做的 .tex 不动。
  - 模板现在在技能目录 `civ6-modding/assets/templates/moment/`（不入库），工具从那里读。
- 重跑：其余贴图和 XLP 逐字节不变；变的只有这 3 张时刻（两张手做的 .tex 换成工具的写法，只差源路径等无关字段）和压力图标。出的图与用户看过的预览逐像素相同。
- 构建：`d029699`，`--clean` 重建部署；5 个 BLP 都重新烘焙，artdef 没有 `TB_ERROR`，`restore_cooked_entries.py` 跑过（方尖碑的 `DIS_CTY_Obelisk` 还在）。

### 10-25 测试清单的结果（原 test-plan.md）

用户反馈第一至第三档（选领袖立绘、载入画面、外交画面、百科伟人肖像、琥珀晋升图标、图标包改名）都没问题；第四档的难触发项没有失败记录，已转入待测清单 D。

### 琥珀改成隐退、伟人类别、ID 前缀、百科地点 · 10-28（未进游戏）

- 用户反馈：琥珀的技能应该是伟人通用的「隐退」，隐退后给全国加成；问「暗影权能」那 +1 会不会因为琥珀没了而消失。答：会。那 +1 是挂在琥珀单位的晋升上的，单位离开地图它就跟着没了；琥珀阵亡只会撤回首都，所以以前不成问题，隐退才会。
- 改动：
  - 隐退：`src/UI/TsoDCE_AmberRetire.lua/.xml`（`AddUserInterfaces`，按钮插进官方单位面板的动作栏，不替换单位面板，所以和提丰的 `ReplaceUIScript` 单位面板不冲突），点了用 `UI.RequestPlayerOperation(EXECUTE_SCRIPT)` 交给 Gameplay 的 `GameEvents.TsoDCE_AmberRetire`。Gameplay 端检查外交部、只许一次，挂永久修正 `MODIFIER_TSOD_CE_AMBER_BUREAU_DIPLO_VISIBILITY`；有「暗影权能」时再挂 `MODIFIER_TSOD_CE_AMBER_RETIRED_SHADOW_AUTHORITY`，把那 +1 永久保住；然后 `UnitManager.Kill`。AI 不会按按钮，所以 AI 的高文建成外交部（或读档时已有）就自动隐退。原来的被动能力 `ABILITY_TSOD_CE_AMBER_BUREAU_CHIEF` 删掉。
  - 伟人类别：其实塞西尔的伟人一直都是独立的伟人类别（`GREAT_PERSON_CLASS_TSOD_CE_*`，不进伟人市场）。问题出在授予时传的类别：莱特（大牧首类）按「将军」类、赫蒂（大执政官类）按「商人」类授予。现在一律用伟人自己的类别；赫蒂照旧算进高文的商人计数，莱特改算大先知。别的玩家拿到塞西尔类别的伟人时 `Lua.log` 记一行 `Warning`，方便复现。
  - 40 个自建 ID 加 `TSOD_CE_` 前缀（`Core/` 下 4 个文件，152 处）。文本经 `ModifierStrings` 显式指向 LOC tag，tag 名不用改。数据库加载测试现在只要 `--prefix TSOD`。
  - 百科「塞西尔帝国：地点」5 页：`Core/TsoDCE_Pedia.sql`、`Texts/TsoDCE_PediaTexts.sql`，出处见 `docs/pedia-draft.md`。
  - Lua 桩测试 46 项：类别检查从「只打印」改成断言；隐退 9 项（无外交部、人类不自动、只限琥珀、别人不能替你隐退、修正、离开地图、只一次、暗影权能保留、AI 自动 / 读档）。

### 赛琳娜·格尔分 · 10-28（未进游戏）

- 用户定的设计（合并之前的方案一和三）：本城 +10% 科技与文化，立即获得 3 回合伟人点数，共两次。不碰梦境之城已有的效果（娱乐建筑宜居度、尤里卡 / 鼓舞 +10%、每区域宜居度）和名字（叙事者神经网络、梦境之城）。
- 实现（提交 `bb53156`）：「塞西尔的大科学家」，首次建成娱乐区或水上乐园时由 Lua 授予，在任一市中心激活，2 次充能。+10% 用官方牛津大学、百老汇的 `MODIFIER_SINGLE_CITY_ADJUST_CITY_YIELD_MODIFIER`（永久），伟人点数用 Lua，按每种官方伟人类别的每回合产出 ×3，算法同高文的加成。没有肖像，百科退回伟人单位图标。英文名暂定 Selena Gelfin；永眠者照提丰 `ids.md` §6 写作 Eternal Sleepers。
- 百科出处：卷1 第0171章《永暗海域的传说》（提灯是高文送给随军牧师赛琳娜的礼物）、第0189章《赛琳娜·格尔分留下的影像》（提灯记录影像）；卷5 第1162章《一份考验》、第1169章《大计划》（节点学士、葛兰重工的车间）。
- Lua 桩测试 53 项（新增赛琳娜 7 项：两种娱乐区都能送、只送一次、3 回合点数、无产出的类别不给、第二次充能、别的玩家不给）。

### 第二轮实测（10-28 隐退、ID 前缀、伟人类别、赛琳娜）· 构建 `bb53156`

- 用户反馈（截图 3 张：开局界面的能力说明、琥珀的隐退按钮悬停、琥珀的历史时刻）：
  1. 琥珀说明太长，只写「通过探索事件获得三倍经验值。建成外交区后可隐退。」
  2. 魔能方尖碑不说秘密结社。
  3. 隐退说明只说永久能见度。
  4. 隐退按钮应该在条件满足后才出现（之前是灰的，悬停有红字）。
  5. 建成外交区、再建二级建筑外交办，隐退都没亮。原因：解锁条件写的是「外交部」，那是市政广场的二级建筑 `BUILDING_GOV_CITYSTATES`，不在外交区里。问过后改成外交区建成即可。
  6. 文明能力分三行改回不换行。
  7. 百科「概念」撤掉塞西尔和提丰的页面。
  8. 问能不能给琥珀的历史时刻换标语：不能（见下）。
  9. 其他没问题。
- 日志（19:25 那次运行）：
  - `Lua.log`：`TsoDCE_CivilizationTraits` 正常初始化；`InGame: Loading InGame UI - …/Mods/TSODCecilEmpire/UI/TsoDCE_AmberRetire`，按钮注入成功（截图里也看到了按钮）；伟人计数里莱特记作 `GREAT_PERSON_CLASS_PROPHET`，符合 10-28 的类别修正；没有本 mod 的报错，也没有 `Warning: player … received a Cecil great person`。唯一的 Runtime Error 来自别的 mod（`Foreign Resource Extraction.lua`）。
  - `Database.log`：没有涉及本 mod 的行。
- 历史时刻标语：「除了塞西尔谁还能创造出琥珀？谁又能抵挡它的神威呢？」是官方 `MOMENT_UNIT_CREATED_FIRST_UNIQUE` 的共用文本 `LOC_MOMENT_UNIT_CREATED_FIRST_UNIQUE_INSTANCE_DESCRIPTION`，所有文明的特色单位共用一句，单位名作参数填进去。`Moments` 表能按对象区分的只有 `ObjectType` 列，引擎只认它自己写死的几种（登月、曼哈顿计划、海滨度假区等）；新加一种时刻类型引擎不会触发；Gameplay Lua 也没有创建历史时刻的接口（`Game.GetHistoryManager` 只在 UI 里、只读）。所以按单位换标语做不到；改共用文本会影响所有文明。
- 改动（提交 `996216d`，提丰 `b21d417`）：
  - 隐退解锁改成已建成的外交区（`DISTRICT_DIPLOMATIC_QUARTER`，`IsComplete`），没有外交区时按钮隐藏；AI 在外交区建成时自动隐退。
  - 文本按 1、2、3、6 改；三份 README 里琥珀那句同步。
  - 删掉塞西尔的 `Core/TsoDCE_Pedia.sql`、`Texts/TsoDCE_PediaTexts.sql`；提丰删 `Core/TsoDCE_Pedia.sql`，`TsoDTE_Text_Pedia.sql` 里只删概念页的三段，领袖、单位、区域、建筑的历史和外交台词不动。
  - Lua 桩测试 54 项（新增：外交区未完工不算）。提丰 45 项照过。两个 mod 都已 `--clean` 重建部署。

### 第三轮实测（10-28 晚）· 构建 `996216d`，与提丰同开

- 用户反馈：「其他的没问题了」，只剩提丰战神教的宗教图标（选宗教界面里线条是哑色、没有星星），要发布准备。
- 日志（20:05 那次运行）：提丰四个模块和塞西尔都正常初始化；`InGame: Loading InGame UI - …/TSODCecilEmpire/UI/TsoDCE_AmberRetire`；`TsoDCE_CivilizationTraits: Amber retired for player 0`，隐退走通；没有本系列 mod 的报错，`Database.log` 没有涉及 TSOD 的行。
- 结果：待测清单 A、C 组按用户反馈通过；D2–D4 仍是碰到再看，不挡发布。

### 第三轮实测（隐退改到外交区、文本精简、撤掉概念页）· 构建 `996216d`

- 用户反馈：「我们这波测试全过」。A 组（琥珀隐退）与 C 组（文本）全部通过。
- 日志（20:08 那次运行）：`Lua.log` 里 `TsoDCE_CivilizationTraits` 正常初始化，`Loading InGame UI - …/TSODCecilEmpire/UI/TsoDCE_AmberRetire`，`TsoDCE_CivilizationTraits: Amber retired for player 0`（隐退走通）；整份日志 0 个 Runtime Error；`Database.log` 没有涉及本 mod 的行。
- 结果：发布前的待测项清空；美术 D2–D4 碰到再看，不挡发布。

### 领袖背景缩到 2880 × 1440 · 10-28（未进游戏）

- 用户：「领袖背景那个能否做到质量稳定的情况下压缩一下」。
- 那张是开局设置界面的 `PortraitBackground`（`LEADER_TSOD_GAWAIN_CECIL_BACKGROUND`），4000 × 2000 未压缩，32 MB，发布包里 Windows、Mac 各一份。官方 41 张领袖背景全是 1920 × 960 未压缩。
- 按屏幕实际显示（缩放铺满）比画质：1920 × 960 在 1080p 是 37.0 dB，1440p 33.3、4K 31.8，4K 下星点和云层明显变糊；2880 × 1440 在 1440p 与原图逐像素相同，1080p 49.8 dB，4K 34.9 dB（只是细碎星点略软）。选 2880 × 1440。
- 改动（提交见 git，`make_art.py` 从素材库 `加工图/LEADER_TSOD_GAWAIN_CECIL_BACKGROUND.png` 生成，与原 DDS 逐像素相同的源）：16.6 MB；其余贴图重跑后逐字节不变。`--clean` 重建，`TsoDCE_UILeaders.blp` 53 → 38 MB，发布包 122 → 93 MB，artdef 0 个 `TB_ERROR`。

### 载入画面去掉领袖立绘 · 10-28（未进游戏）

- 用户实测（截图）：F1 开局设置界面的背景没问题（「其余的没问题了」）；载入画面的背景图本身就画了高文，前景立绘又叠了一个高文，重复了，应该删掉领袖。
- 查证：官方 `LoadScreen.lua` 在 `ForegroundImage` 为空时退回 `<领袖>_NEUTRAL`（开局设置界面那张立绘），所以不能清空这一列；改成让 `LEADER_TSOD_GAWAIN_CECIL_LOADING_FOREGROUND` 变成 16 × 16 全透明图（`make_art.py` 生成，`LoadingInfo` 不动）。
- 构建：`--clean` 重建，artdef 0 个 `TB_ERROR`，发布包 93 → 87 MB。

### 版本 2 发布 · 10-28

- 用户 10-28 21:23 上传（工坊改动说明里的时间），之后订阅了 3251898146。
- 校验：`workshop/content/289070/3251898146` 的 58 个文件（约 87 MB）与本地部署、与 `5bca7c4` 重新构建的结果逐字节相同，只有 `.modinfo` 里的构建时间不同；`.modinfo` 是 `version="2"`。
- 工坊页面：中文简介已换成新版（依赖、赛琳娜、隐退、致谢都在）。**还没做**：改动说明仍是上传器里那句英文占位；标签里还有 `Base Game`。
- 载入画面（F2）用户没有单独反馈。

### 英文专名对齐官方英译本 · 11-23（未进游戏，未部署）

- 起因：用户在素材库里发现了官方英译本（Atlas Studios 译，《Sword of Dawnbreaker》，`../Civ6 modding/黎明之剑-素材/小说/英文版/`）。我们原来的英文专名是从中文自己译的，很多和译本不同。「不改标识符，字符串和封面要改」。
- 分工（用户另开了各 mod 的会话）：提丰会话负责系列标题、封面和 README 的标题措辞（提交 `ec42456`：Sword of Dawnbreaker，缩写 SoD）；本会话负责塞西尔的专名；提丰与梦境之城的专名由提丰会话改；白银已由白银会话改完。
- 做法：中文章节与英文块按段落序号对齐，给定中文词，看同章同序号的英文段落，再用全文计数确认写法；确认结果在 `英文版/译名对照.md`。`tools/en_terms_official.py` 只改 `src/Texts/*.sql` 里的纯英文字符串和三份 README，不碰 LOC tag、标识符和中文。
- 改了：人名（Heidi、Philem、Jenni Perot、Wright Aiviken、Pittman Lauren、Santis Seid、Selena Gerfen、Ravencrest、Baldwin / Elywen Franklin、Hummel、Holme……）；地名（Anzu Kingdom、Soniel、Sherlin、Tamdor、Feldspar Town、Rocky Ridges、Broken Stone Ridge、Tanzan Town、Plains of the Holy Spirits、Dark Mountain Range、Hall / Runtatel County、The White City）；术语（Magic Obelisk、Magic Web、Magic Guide Technology、Dark Wave、Fog Month turmoil、Authority Council、Cecil Clan、Administrative Office、Grand Governor、Great Shepherd、Lady Night、Shadow Drama）；Gawain 的能力名改成 Sword of Dawnbreaker，与书名一致。
- 没改：译本里本来就有的（Combat Corps、Rune Trigger、Black Trap、Eternal Sleepers、Church of Dreams、Node Scholar 等）；游戏机制名（Great Scientist of Cecil 等类别名照 Civ6 的写法）；译本没有官方写法的词（诺伊文明 Noy 只在译本还没翻到的章节里出现；皮特曼的药店；各晋升名）。
- 检查：临时目录构建 + `validate_mod` 0 错误、`loc_audit` 通过、`lua_lint` 0 错误、数据库加载测试 0 错误。

### 琥珀 3D 模型工程整理 · 11-25（未进游戏）

- 模型由另一个会话制作；这次整理它的工程文件，说明写在 `amber-model.md`。
- 在临时目录从工作区的 `src/` 构建：ArtDef、依赖声明、`Art.xml` 和烘焙出的 BLP 与游戏里装的那份一致。
- `.civ6proj` 原来把美术原稿也登记成 Content，包有 231 MB；去掉后 139 MB，烘焙结果不变。
- 工作区里 `ICON_PROMOTION_TSOD_CE_SHADOW_AUTHORITY_32` 的 `.dds` / `.tex` 处于删除状态而 XLP 和图标表还在引用，已从 git 取回。
- 检查：`validate_mod` 0 错误 0 提示、`loc_audit` 通过、`modifier_lint` 0 错误、`lua_lint` 0 错误、Lua 桩测试 54 项全过。数据库脚本没动。
- 用户定颜色贴图缩到 1024：`stage_scout.py` 加 `ALBEDO_SIZE`（提交 `b076129`），重新生成的素材里只有颜色贴图变了；临时构建的包 99 MB，同一组检查照样通过。
- 旧版本过程稿（`rebuild`、`smart-unit`、`smart-palette`、`review-raw`，约 1.2 GB）按用户要求移进回收站。
- 版本 3 构建装进 `Mods`：`.modinfo` 是 `version="3"`，99 MB，`validate_mod`、`loc_audit` 通过。装之前的那份只在会话临时目录里留了备份。
- 用户：游戏里看不清，要能看全身动作。做了 Blender 预览 `models/amber/viewer/`（`tools/viewer.py`），31 段动作，逐段切换自检通过。
- 发现另一个会话的微调脚本把形态键开满值就出图（Blender 5.3 新建形态键默认 1.0），「原版手部」图实际是缩短后的手。脚本改成清零，`pose-tuning/` 的图重渲。

### 琥珀重做版导出进游戏 · 11-26（未进游戏）

- 用户看过身体、衣服、下巴几轮之后说“导出进游戏”。网格、挪过关节的骨架、光泽和金属度图、24 段改名动作由 `models/amber/tools/export_mesh.py`、`export_game.py` 写进 `src/`。
- 离线核对：模型文件读回与源网格一致（26,534 顶点、22,447 三角面、43 根有权重的骨头，骨架矩阵一致）；只用导出的文件重放八个姿势，画面与 Blender 一致；烘焙包里有 24 段 `ANIMATION_TSOD_CE_Amber_*` 和新网格。
- 构建装进 `Mods`：`version="3"`，96 MB，`validate_mod` 0 错误 0 提示，`loc_audit` 通过。数据库脚本没动。
- 装之前的那份在会话临时目录有备份；上一版美术在 `models/amber/backup-smart-weight-src/`。

### 琥珀重做版实机 · 11-27（Linux 盒子，Proton 版 1.0.12.74）

装的是 Windows 构建的 96 MB 包。调试端口造单位、录屏看画面；整轮 `Lua.log` 0 个 Runtime Error。

- H1 通过：单人、没有狗，黑色衣装、右臂裸露、后摆黑皮；不是白模或原版模型，网格没有炸开或缺件；单位面板头像正确。
- H2：连续看 90 秒待机，只出现一个姿势（左臂向前抬着的站姿），手臂长度正常。没看到别的待机段轮换。
- H3：移动（跑步）、近战冲锋与退回都正常，关节和衣角没有拉飞。残血时进攻后撤回城市、保留体力，按设计不会阵亡，阵亡动作看不到。
- H4 通过：同一局的普通侦察兵外形正常（盒子账号解锁了猫咪侦察兵，所以带的是猫）。
- H5 未测：盒子上没有改模型前带琥珀的存档。
- G1–G5（英文专名）未测：盒子游戏语言是简中。
- 等用户认可外形后再提交 `src/` 的美术（分支 `wip/amber`）。
- 决定（11-27）：`wip/amber` 先不并进 `mainline`。

### 版本 3 英文专名与载入画面 · 11-27（Linux 盒子，游戏切英文，测完改回简中）

- F2 通过：载入画面只有背景合影和文字面板；前景贴图是 16×16 全透明。
- G1 通过：载入画面里领袖能力 Sword Of Dawnbreaker、建筑 Magic Obelisk。
- G2、G5 通过：伟人名为 Heidi Cecil、Philem、Jenni Perot、Wright Aiviken、Pittman Lauren、Santis Seid、Selena Gerfen；百科的赫蒂页、塞西尔文明页读过，是新写法（Anzu Kingdom、Dark Wave、Fog Month）。`src/Texts` 引用的 229 个键逐个查过，没有缺键和旧拼写。
- G3 通过：Great Shepherd of Cecil、Grand Governor of Cecil。
- G4 通过：22 个城市名、23 个市民名都有文本。
- 决定：琥珀 3D 模型做失败，不进版本 3。装在盒子上的塞西尔包仍带这个模型，不能当上传包用。

### 版本 3 上传包构建与发布前检查 · 11-29（未进游戏）

- 用户：琥珀这一版做得不够好，暂时搁置，先把版本 3 做到可发布。
- 从 `3d3e46b` 的干净检出（`git archive`）`--clean` 构建，装进 Windows 的 `Mods`：`version="3"`，87 MB，58 个文件，没有琥珀模型文件。装之前的那份（带模型的 96 MB 包）只在会话临时目录里留了备份。
- 检查：`validate_mod` 0 错误 0 提示、`loc_audit` 通过、`modifier_lint` 0 错误（33 提示、6 条语句未检查）、`lua_lint` 0 错误（1 条预期提示）、Lua 桩测试 54 项全过、数据库加载测试 0 语句错误 0 外键违例（底座用盒子的风云变幻缓存副本）。
- 用户指定发布提交 `f026fe3`：它与 `3d3e46b` 的 `src/` 是同一个树对象；把 `f026fe3` 单独构建到临时目录，与装好的包逐文件比对，58 个文件只有 `.modinfo` 的构建时间戳不同。
