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
| 11-30 | 方尖碑提供与原版纪念碑相同的文化值（取代 10-27「前期文化太卡先不做」里关于方尖碑的部分）；加「改建魔能方尖碑」城市项目。 |
| 11-30 | 改建项目保留，条件是塞西尔的城市、已解锁魔能方尖碑、城里有普通纪念碑；图标沿用方尖碑的。占领城吃不到方尖碑相邻加成：不重要，不修。 |
| 12-10 | 高文要有载入语音。中文声音 Adrian - Chinese Mandarin Narration，英文声音 Darren，Eleven v4。 |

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

### 魔能方尖碑的文化值、改建项目 · 11-30（Linux 盒子，Proton 版 1.0.12.74，提交 `b4f6bf0`）

起因：用户 11-30 02:40 要求方尖碑照抄原版纪念碑的产出，并加一个把纪念碑转成方尖碑的城市项目。

- 动手前比对：工坊版本 3（11-30 01:08 上传，90,376,744 字节）下载后与 `mainline` 比对，34 个脚本、文本、图标、界面文件和封面逐字节相同。
- 原版纪念碑（风云变幻）：+1 文化；`MONUMENT_LOYALTY` 每回合 +1 忠诚度；`MONUMENT_CULTURE_AT_FULL_LOYALTY` 忠诚度满时再 +1 文化；造价 60。没有其他产出。方尖碑照抄，研究电力后的翻倍会带上这 +1 基础文化。
- 改建项目：官方先例是风云变幻的转换发电站（`Projects_XP2.CreateBuilding` + `Project_BuildingCosts`），工坊先例 2566402054 同样写法。纯 SQL，没有 Lua。
  - 造价 40 = 60 × 2/3，官方转换是 200/300、300/450、400/580，约 2/3。不随时代涨价（官方转换项目也不涨）。
  - 只给塞西尔：`UnlocksFromEffect` 加挂在方尖碑特性上的修正；需要数学，用修正的需求判断而不写 `PrereqTech`，否则所有文明的科技树都会列出它。
  - 纪念碑会移除，与「替代纪念碑」一致，不叠加两份文化和忠诚度。
- 项目实测：有纪念碑的塞西尔城能选，40 生产力；完成后纪念碑没了、方尖碑在，区域相邻加成生效；已有方尖碑的城、没有纪念碑的城不显示；没研究数学时不显示（见下面「改建项目条件核对」）；被掠夺的纪念碑也能改建；罗马有数学和纪念碑但看不到。图标借方尖碑，生产面板和当前生产都有图（30 和 70 没有对应尺寸，这两处没看到有界面用到）。
- 首都实测：方尖碑文化 +1 基础、满忠诚 +1 修正，忠诚度每回合 +20 → +21。
- V3 旧存档：能读，+1 基础文化立即生效；已建成的方尖碑没有满忠诚的 +1，项目不出现。这两项要新开局。
- **发现（影响需求前提）：玩家得到城市时，引擎自动把原版纪念碑换成魔能方尖碑。** 攻占、自由城市倒戈、中世纪开局建城，三种都测了，拿到的都是方尖碑，不会留下原版纪念碑。用 V3 旧数据测过，攻占时同样如此，不是这次改动引起的。所以正常游戏里几乎遇不到能用改建项目的城市；留着只对脚本或其他 mod 直接给纪念碑的情况有用。
- **「被占领城市吃不到方尖碑」的真正原因**：相邻加成的修正是 `RunOnce` + `Permanent`，自动转换的那一刻不生效。实测占领城学院只有自然相邻；之后在别处再建一座方尖碑才补上。
- 候选修法（没进仓库，测试用临时改动）：`UPDATE Modifiers SET RunOnce = 0, Permanent = 0 WHERE ModifierId LIKE 'TSOD_MANA_OBELISK_%_ADJACENCY';`。实测占领城多出方尖碑的 +1，首都仍是 +1，没有叠加。只测了一局，没测失去方尖碑、读档、多城长局。
- 没有采用：`MutuallyExclusiveBuildings`（方尖碑与纪念碑互斥）加过，但挡不住在有纪念碑的城里直接造方尖碑，去掉了。这种城直接造会两座并存。
- 日志：全部场次 `Lua.log` 0 个 Runtime Error，`Database.log` 的 Gameplay 没有报错。数据库加载测试（风云变幻缓存）0 语句错误、0 外键违例，桩测试 54 项全过。

### 方尖碑补测 · 11-30 上午（Linux 盒子，先 `b4f6bf0`，后 `3e9f8cd`）

- 与原版纪念碑并排（两座 4 人口、忠诚度 100 的塞西尔城，一座纪念碑、一座方尖碑）：文化明细逐项相同（+1 修正、+1.1 人口、+1 建筑、-0.3 宜居度），忠诚度每回合都是 +14。
- 改建项目：做到 20/40 存档，读档后仍是 20/40；按正常回合 25、30、35，第 5 回合完成，纪念碑没了、方尖碑在，学院相邻 +1。
- 打下来的城市（再次攻占有纪念碑、有学院的罗马城）：纪念碑直接变方尖碑，文化 +1 建筑保住；方尖碑的 +1 区域相邻没有生效，存读档后仍没有；之后改建项目在另一座城造出方尖碑，它才补上 +1。
- **发现并修掉（`3e9f8cd`）**：研究电力后方尖碑文化是 +3，应为 +2（科技、生产力 2→4 正常）。翻倍修正按所有建筑各生成一条，引擎把纪念碑那条也算到它的替代建筑方尖碑上；V3 就有，只是方尖碑当时没有基础文化。把纪念碑从翻倍列表排除。修后新开局实测：方尖碑文化 +2、科技 +4、生产力 +4，宫殿照常翻倍。
- `b4f6bf0` 存的档在新数据上读，翻倍仍是 +3（修正存在存档里）；`b4f6bf0` 没发布过，不影响玩家。
- 每次研究电力后要过一回合翻倍才显示，原来就是这样。
- 全场 `Lua.log` 0 个 Runtime Error，Gameplay 数据库 5 次校验全过；部署包、存档、分组、顾问设置已还原。
- 白银会话提到高文建城时弹「除了塞西尔谁还能创造出琥珀？」+4 时代分：是官方特色单位的通用时刻，原来就有，见 `projects.md`「不做」。

### 改建项目条件核对 · 11-30 下午（Linux 盒子，`3e9f8cd`，代码没改）

起因：用户 13:12 定条件为「塞西尔的城市，已解锁魔能方尖碑，且城里有普通纪念碑」，要求核对实现是否正好是这个条件。结论：相符，没有改动。

- 方尖碑自己的前置只有 `TECH_MATHEMATICS`（缓存库 `Buildings` 查过，没有市政前置，没有别的脚本改它），项目放行用的是同一项科技。方尖碑前置以后若改，项目的需求要一起改。
- 新开一局（高文对图拉真），四座塞西尔城加一座罗马城，读生产面板用的 `CanProduce(hash, true)`：

| 城市 | 研究数学前 | 研究数学后 |
|---|---|---|
| 塞西尔，只有纪念碑 | 不显示 | 显示，能开工 |
| 塞西尔，纪念碑和方尖碑并存 | 不显示 | 显示，能开工 |
| 塞西尔，两座都没有（首都、另一座城） | 不显示 | 不显示 |
| 罗马，有纪念碑 | 不显示 | 不显示 |

- 方尖碑在没有它的塞西尔城里也是研究数学前不显示、研究后显示，两者同时解锁。
- 两座城都用玩家操作开工、过回合完成：纪念碑没了、方尖碑在；并存的城完成后科技 2.5、生产力 4 不变，文化 4.3 → 3.3（少掉纪念碑那 +1），没有叠加。完成后项目不再显示。
- `Lua.log` 0 个 Runtime Error，`Database.log` 的 Gameplay 0 个报错。部署包、存档、分组、顾问设置已还原。

### 旧神方尖碑改建（秘密结社，issue #57）· 12-07（Linux 盒子，Proton 版 1.0.12.74，提交 `00f411c`）
包：`mods-cooked` 加当前 `src` 的脚本、SQL、文本、图标，临时 modinfo 登记新增的三个文件。高文、神级、标准速度、泛大陆。证据在盒子 `~/Workspace/acceptance-cecil-57/`。局面主要用调试端口摆（建城、给建筑和遗物、给项目进度），入会走正常流程（村庄发现虚空吟唱者，再任命）。

**加入虚空吟唱者后的现状（改动前）**
- 已建的魔能方尖碑当场变成旧神方尖碑；入会前就有的原版纪念碑不变。
- 城市只能建旧神方尖碑，建不了魔能方尖碑。
- 现有项目「改建魔能方尖碑」照常出现，做完得到的是**旧神方尖碑**。

**试过的做法**
| 做法 | 结果 |
|---|---|
| 项目 `CreateBuilding = BUILDING_TSOD_MANA_OBELISK` | 成员得到旧神方尖碑 |
| 脚本 `CreateBuilding`（Gameplay） | **得到魔能方尖碑**，过回合和读档后仍在。采用 |
| 项目用 `RequiredBuilding` 限定城市 | 没有旧神方尖碑的城也列出该项目（灰的开不了工，用官方「黑暗召唤」核对过），不采用 |
| 项目用 `Project_BuildingCosts` 吃掉旧神方尖碑 | 只在有它的城出现；但**里面的巨作一起销毁**，所以要先移走。采用 |
| `MutuallyExclusiveBuildings` 挡住改建后再造旧神方尖碑 | 单向、双向都挡不住，删掉 |
| 秘密结社模式下纪念碑项目仍带 `CreateBuilding`、脚本事后拆旧神方尖碑 | 复核时发现：纪念碑和旧神方尖碑并存的城会连原有的碑和里面的巨作一起拆掉。改为该模式下清掉 `CreateBuilding` |

**现在的做法**：`Core/TsoDCE_SecretSocieties.sql` 只在秘密结社模式加载；新项目「改建旧神方尖碑」（40 生产力，需要数学）吃掉旧神方尖碑；两个改建项目都不带 `CreateBuilding`，由 `TsoDCE_CivilizationTraits.lua` 在项目完成时建魔能方尖碑；`UI/TsoDCE_ObeliskConvert.lua` 在项目是当前生产时把巨作移到别的空槽，没有空槽就把项目撤下并飘字。

| 实测 | 结果 |
|---|---|
| 没有旧神方尖碑的城 | 不显示新项目（入会前后都是） |
| 改建旧神方尖碑 | 得到魔能方尖碑；科技 +2、生产力 +2，+4 信仰消失；学院有方尖碑的 +1 |
| 里面有巨作、别处有空槽 | 开工即移走，完成后还在 |
| 里面有巨作、没有空槽 | 项目撤下，飘「没有空的巨作槽，改建已撤下」（`no-slot-float.png`） |
| 项目进行中新遗物进了这座碑、没有空槽 | 项目撤下，遗物保住 |
| 项目排在队列第二位 | 轮到它的那个回合开始时巨作移走 |
| 进行中存读档、按正常回合完成 | 通过 |
| 成员只有纪念碑，跑纪念碑项目 | 得到魔能方尖碑 |
| 成员纪念碑与旧神方尖碑并存（碑里有遗物），跑纪念碑项目 | 纪念碑换成魔能方尖碑，旧神方尖碑和遗物不动 |
| 秘密结社模式、未入会，跑纪念碑项目 | 得到魔能方尖碑 |
| 「黑暗召唤」 | 只有仍有旧神方尖碑的城能开工 |
| 项目名称、说明、图标 | 简中正常（`project-tooltip.png`）；英文只过了静态检查 |
| 不开秘密结社 | 新项目不在数据库，界面脚本不加载，纪念碑项目照常得到魔能方尖碑，模组 0 个运行时错误 |

**取舍（自己定的）**
- 巨作：能移就移，移不了就不让改建，不让它丢。
- 改建后失去 +4 信仰、1 个巨作槽，该城不能做「黑暗召唤」。
- 改建后的城仍能再花 60 造旧神方尖碑，两座并存；引擎的互斥表挡不住，没有另用脚本拦。

**看到但没改**
- 成员城里一建旧神方尖碑，该城的区域就拿到魔能方尖碑的 +1 相邻加成（城里没有魔能方尖碑也一样），移除建筑后也不掉。方尖碑的相邻修正是 `RunOnce` + `Permanent`（11-30 定过不修）。

**没测**：AI 塞西尔做改建项目（AI 没有界面脚本，碑里的巨作会丢）；被掠夺的旧神方尖碑；联机；Windows 构建出来的包。

**静态**：`validate_mod` 0 错（临时 modinfo）；`loc_audit` 通过（中英各 235）；`modifier_lint`、`lua_lint` 0 错（新增提示是自定义事件名和界面端的 `LocalPlayerTurnBegin`）；数据库加载测试 0 语句错误、0 外键违例；桩测试 59/59。


### 一城一碑 · 12-08（盒子，Steam 离线）
起因：12-07 那版改建后还能再花 60 造旧神方尖碑，两座并存。用户定：**有魔能方尖碑的城不能造旧神方尖碑**（改建单向）；造出魔能方尖碑时拆掉纪念碑。

做法
- `UI/TsoDCE_ObeliskConvert.lua`（只在秘密结社模式加载）：
  - 有魔能方尖碑的城，队列里的旧神方尖碑撤下并飘字；每次只发一个删除请求，核对队列再发下一个。
  - 买到旧神方尖碑（金币或信仰）：按余额下降匹配 `GetPurchaseCost` 判断付的币种，通知玩法脚本拆掉并退回同币种同数额；判不出币种就拆、不退，写一行日志。
  - 改建项目（旧神→魔能、纪念碑→魔能）：碑里的巨作入队时先移到别的空槽（每城一次，预留槽位），没有空槽就撤下项目。魔能方尖碑与带巨作的旧神方尖碑并存时：有空槽就移走再拆，没有就保留、每回合提示一次；空的旧神方尖碑直接拆。
  - AI 城（非人类）：只拆空的旧神方尖碑，带巨作的不动。
- `Core/TsoDCE_CivilizationTraits.lua`：改建项目完工时没有魔能就造一座，再拆纪念碑；`BuildingConstructed` 造出魔能方尖碑时拆纪念碑；回合开始只拆魔能方尖碑旁的纪念碑，**不拆旧神方尖碑**（拆建筑会连里面的巨作一起毁）；旧神方尖碑只在界面脚本带 `Remove=1` 的请求下拆，并按请求里的币种退款。
- 查到的现成禁造效果是世界议会用的 `EFFECT_ADJUST_PLAYER_BAN_CITY_PRODUCTION`（按玩家），没有试过按城使用。`MutuallyExclusiveBuildings` 对两座替换建筑无效（12-07）。

**第一轮：`dcda139` 实机（深度、小型泛大陆、秘密结社开）：三处失败**
证据：`~/Workspace/acceptance-cecil-57/one-obelisk/`。
- A 队列被连删：魔能城队列 [投石兵、勇士、建造者]，点旧神方尖碑后界面发了 6 次按索引删除，整队被删光。界面请求是异步生效的，落地前同一项被重复发请求。12-07 的“没有空槽撤下项目”是同一写法；12-07 验收时队列太短没有暴露。
- B 回合开始拆旧神方尖碑会毁里面的巨作：詹妮在魔能城加出的旧神方尖碑（带遗物）、纪念碑项目在“纪念碑+带遗物的旧神方尖碑”城完工，遗物都丢了。12-07 版后一种情形遗物是保留的，`dcda139` 退步了。
- C 信仰买旧神方尖碑退了 240 金币而不是 120 信仰（`CityMadePurchase` 不带币种，脚本一律按金币退）。

**探针（实机，`~/Workspace/acceptance-cecil-57/probes/`）确认的引擎事实**：界面请求只在本地玩家回合有效，回合外的被丢弃而不是延后；请求落地后 `CityProductionQueueChanged` 到达时队列已更新；`BuildingAddedToMap` 在排队时就会触发，生产完工只触发 `CityProductionCompleted`；`CityMadePurchase` 的类型是 `DB.MakeHash('BUILDING')`、没有币种；`LuaEvents.ProductionPanel_ListModeChanged` 的 1/2/3 是生产/金币购买/信仰购买；界面能读到 AI 城的巨作槽但不能移动 AI 的巨作；`UnitGreatPersonActivated` 比建筑落地早。已记套件知识卡（`queue-requests-async`、`building-events`）。

**修复后复测（盒子，同样设置，工作区版本，证据 `~/Workspace/acceptance-cecil-57/fix-round/`）：全部通过**
测试副本只加了 `DBGQ`/`DBGG` 调试打印（请求与飘字），测完已还原；点击生产面板、购买、詹妮都是真鼠标。

| 项 | 结果 |
|---|---|
| A1 魔能城队列 [投石兵、勇士、建造者] 点旧神方尖碑 | 只删那一项，1 次请求、1 次飘字 |
| A2 追加到队尾 / 替换第 2 项 | 各只删对应一项，其余原样 |
| A3 纪念碑项目排在队首、旧神方尖碑在后，自然产出完工 | 队列剩 [勇士、建造者]，1 次删除 |
| A4 队首旧神方尖碑删不掉时再改产 | **模拟**（临时包住 `RequestOperation` 丢掉一次删除）：不重发、别的城队列不变，解除后只删卡住的那项 |
| A5 无空槽、旧神方尖碑里有遗物，项目在队首 | 项目撤下、飘字 1 次、遗物仍在 |
| A6 / A7 遗物移到空槽再改建；两城抢空槽 | 遗物移走后项目完工得魔能；两个空槽分到不同槽，只有一个空槽时另一城撤下项目 |
| A8 转化中存读档 | 读档后零个请求，状态与存档前一致（没测读档时仍有未落地的移动请求） |
| B1 詹妮 | 魔能城里点：当回合拆旧神方尖碑，遗物保留；旧神城里点：只耗一次充能，不生成魔能 |
| B2 / B2b 纪念碑+带遗物旧神方尖碑，跑纪念碑项目 | 遗物先移走，完工后只剩魔能；无空槽时项目撤下，纪念碑、旧神方尖碑、遗物都在 |
| B3 魔能+带遗物旧神方尖碑并存 | 无空槽：两座保留，飘字每回合 1 次；腾出空槽：同回合移遗物并拆旧神方尖碑 |
| B4 AI 塞西尔两座魔能+旧神方尖碑城，一座空、一座带遗物 | 空的那座旧神方尖碑被拆；带遗物的那座魔能和旧神方尖碑都留着，遗物过 2 回合仍在（过回合时 AI 自己把遗物挪进别处的槽，实际被拆的是挪走后变空的那座，规则相同） |
| B5 魔能城里造出旧神方尖碑 | 完工后被拆，宫殿里的遗物仍在 |
| C1 金币 240 买 | 拆掉并退 240 金币，信仰不变 |
| C2 信仰 120 买（瓦莱塔修饰） | 拆掉并退 120 信仰，金币不变 |
| C3 金币买别的东西再信仰买旧神方尖碑；无魔能城信仰买旧神方尖碑后在魔能城金币买 | 各按实际币种退，无魔能城的购买照常保留 |
| C4 连续 5 次信仰购买 | 每次退 120 信仰，净变化 0 |
| R1 入会，4 座魔能城换成旧神方尖碑 | 过 2 回合没有任何删除、飘字 |
| R2 不开秘密结社 | 界面脚本不加载；纪念碑项目完工得魔能；詹妮拆纪念碑建魔能；0 运行时错误 |
| R3 空的旧神方尖碑走改建项目；项目说明；黑暗召唤；存读档 | 完工得魔能；说明简中显示；魔能城不能开工、旧神城可以 |
| R4 整个会话的 `Lua.log` | 0 条运行时错误，0 条涉及本 mod |

**取舍（自己定的）**
- 巨作：能移就移，移不了就不让改建，不让它丢；魔能与带巨作的旧神方尖碑并存又无空槽时，两座都留着并每回合提示。
- 改建后失去 +4 信仰、1 个巨作槽，该城不能做「黑暗召唤」。
- 成员詹妮的充能：按钮写“建魔能方尖碑”，成员实际得到旧神方尖碑（无碑时、只有纪念碑时），已有旧神方尖碑时只耗充能，已有魔能时在魔能旁加一座旧神方尖碑（随后被拆，里面没有遗物时）。

**看到但没改**
- 成员城里一建旧神方尖碑，该城的区域就拿到魔能方尖碑的 +1 相邻加成，移除建筑后也不掉。方尖碑的相邻修正是 `RunOnce` + `Permanent`（11-30 定过不修）。

**没测、残余风险**
- 引擎拒绝移动某些巨作（如遗物类型规则）：请求停在途中，项目不会撤下。
- 其他玩家回合里遗物落进正在改建的城的旧神方尖碑，到本地回合开始前可能被改建项目消耗。
- AI 塞西尔跑改建项目：AI 没有界面脚本，碑里的巨作会丢（12-07 起的缺口）。
- 玩家在请求落地前自己拖动巨作，有一个很小的竞态窗口。
- 付款币种判不出时拆、不退（日志一行）。
- 联机；被掠夺的旧神方尖碑；Windows 构建出的包。

**静态**：`validate_mod` 0 错 1 提示（临时 modinfo，盒子）；`loc_audit` 通过（定义 240 个 tag）；`modifier_lint` 0 错（35 提示、6 条未检查）；`lua_lint` 0 错 4 提示；桩测试 `run_tests` 84/84、`obelisk_ui_tests`（异步引擎模型）80/80。新界面桩测试对 `dcda139` 的界面脚本能复现 A（6 次删除）和 C（`YIELD_GOLD:240`），旧玩法脚本对新 `run_tests` 能复现 B。

### 载入语音（issue #67）· 12-10（Windows，用户试听通过）

- 做法照白银（套件卡 `domains/audio/cases/dawn-narration-after-era.md`）：`LoadingInfo.PlayDawnOfManAudio` 为 0；`UI/TsoDCE_DawnSpeech` 在载入时放原版时代句，停约 1 秒后放高文的语音，点“开始游戏”时停。语音库由套件 `quote_bank.py --spec tools/dawn_speech_bank.json --out src` 生成到 `src/Platforms/{Windows,MacOS}/Audio/`（`TsoDCE_Speech.bnk`，事件 `Play_TSOD_CECIL_DAWN_SPEECH`）。
- 语音念载入画面介绍词。ElevenLabs Eleven v4，稳定度 0.85、相似度 0.75：中文 Adrian - Chinese Mandarin Narration，45.9 秒；英文 Darren - Clean, Natural and Engaging，53.2 秒；各取第 1 条。只调增益到中文 -32.2、英文 -30.4 LUFS，母带在 `SourceAudio/`。其余音频语言只放时代句。
- 离线检查：临时目录构建通过，`validate_mod`、`loc_audit`、`modifier_lint`、`lua_lint` 0 错；桩测试 `dawn_speech_tests` 60/60，原有桩测试照过；数据库加载测试结果与改动前一致。
- 实机：用户用高文开局试听认可。`Lua.log`：`TsoDCE_DawnSpeech: narration started era=ANCIENT lang=Chinese(Taiwan) event=Play_TSOD_CECIL_DAWN_SPEECH_CHINESE_TAIWAN_ANCIENT`，没有 Lua 报错。
- 没进游戏听过：英文音频语言。

### 戈尔贡 Step 0 探针（issue #81）· 12-16（Linux 盒子）

探针 mod `tests/gorgon_harness`（GUID f205baa8-94a1-4bb2-b4ca-8523f68b2428，手写 modinfo，永不发布），三局 A/B/C。证据（不入库）在盒子 `~/Workspace/acceptance-cecil-81/step0/`。探针缺陷已修（de259e7）：P3 的余粮判据拿了界面一侧的旧值，改为 Gameplay 一侧写属性再比；P1 空袭动画要 10 秒以上，sleep 6 改 12。

| 假设 | 探针 | 结论 |
|---|---|---|
| H1 陆地 AirSlots=1 能载机、飞机随它走 | P1 | 通过（变体甲） |
| H2 到飞行科技观测气球退出列表 | P2 | 通过；科技树卡片没看成 |
| H3 市中心区域食物计入余粮 | P3 | 通过 |
| H4 写属性后 `Plot:GetYield` 同步 | P3 | 不通过 |
| H5 进口开关奢侈品宜居度与战略资源 | P4 | 部分：宜居度与铁通过；进口副本不可交易；种植园没测 |
| H6 Gameplay 判开放边界 | A2 | 不通过（只有 UI 有） |
| H8 `ChangeMovesRemaining`、`GetWorkerCount`、`GetPlotPurchaseCity` | A2 | 通过 |
| H9 UI 读单位属性 | A2 | 通过 |
| A1 去掉 +1 射程 | A1 | 不通过 |
| H7、H10、H11 | — | 没测，不归 Step 0 |

- P1：戈尔贡 `AirSlots=1`，双翼机换防目标含戈尔贡格；落格后随戈尔贡移动（31,15→30,13）；下回合空袭敌方战士伤害 93，之后仍在戈尔贡格；槽满后第二架 `CanStartOperation` 为 false；存读档后仍在；戈尔贡被消灭飞机一并消失。变体乙（Inactive 能力加 `ChangeAbilityCount`）槽位 1→2→1。
- P2：授予飞行后戈尔贡可造、观测气球不可造，气球升级目标是戈尔贡；授予计算机后无人机对塞西尔仍不可造；换成 AI 读，戈尔贡不可造、无人机可造。百科页取代项仍显示「无人机」，说明文字是旧的。
- P3：市中心区域、市中心地块、城市级三种加食物都当回合改变 Gameplay 余粮，粮库按新余粮增长，置 0 恢复；产出（PROD）城市产出当回合变，但 `Plot:GetYield` 在 Gameplay 一侧始终读旧值，UI 一侧当回合读新值。B 包的防滚雪球公式不能靠 Gameplay 的 `GetYield` 读已生效的位。
- P4：丝绸、葡萄酒置 1 后首都宜居度 2→3，当回合生效、过回合不变、置 0 回落；Gameplay `GetResourceAmount` 读 0，UI 读 1；进口副本不在交易列表，铁在交易列表；开两回合铁储量 0→2→4，关掉后停住。对照 COFFEE 挂 AI 同样 +1。变体丁（`ChangeResourceAmount`）能被交易。
- A1：`ChangeAbilityCount` 去不掉 +1 射程（授予后 nearRange 3，去掉后仍 3），+1 射程按 plan 写成底座常驻。
- A2：Gameplay 的 PlayerDiplomacy 没有开放边界方法，UI 有；`PlayerResources` 的 Gameplay 只有 `ChangeResourceAmount`、`GetResourceAmount`、`HasResource`。
- 引擎事实：Gameplay `SetTech` 后 UI 的本地玩家 `HasTech` 到下一回合才更新（`CanProduce` 当回合已更新）；UI 余粮与城市食物滞后一回合，宜居度读数与 UI `GetResourceAmount` 当回合就变。局 1 回合 1 卡死 10 分钟以上（`kRecieveMessage_AIProcessing`），反复切本地玩家后积压命令才一起执行，重开一局无此现象，原因没查清。

### 戈尔贡 R1 实机（issue #81）· 12-16（Linux 盒子，部分）

构建：做法甲，scratch modinfo 由 `src/TSODCecilEmpire.civ6proj` 生成（63 个文件），神难度，Gawain 对白银 AI，两局。证据（不入库）在盒子 `~/Workspace/acceptance-cecil-81/r1/`。加载通过：Gameplay 外键校验过，`Modding.log` 里 `TsoDCE_IG_GorgonData`、`TsoDCE_IG_GorgonModalUI`、`TsoDCE_Gorgon.lua`、文本都已应用，`Lua.log` 有 "module initialized" 与 "Gorgon UI: ready"；前端 Config 有外键失败、Localization 有 UNIQUE 失败，没能归到戈尔贡。

**H7（接收能力读所在格属性）：部分通过。** 判据用 `SimulateAttackVersus`，在 GameCore_Tuner 里直接写格属性。
- 通过：空军 M1 +5（aMod 0→5）；友军防御 M2 +5（战士、剑士）；真戈尔贡相邻、脚本写出 AURA_M1 时攻城 +5（投石机 −17→−12）；只给塞西尔（对照组 P1 的双翼机、剑士、投石机、防守战士都不吃加成）。
- 不通过：M1 的「陆地非攻城单位 +5」没观察到，塞西尔剑士在 M1 光环格上攻守 aMod 都是 0。
- 没测到：空军 M1 回血 +10，双翼机在首都内损伤 60，M1、M2 各过一回合仍读 60，同期战士回血正常；要先查飞机在城里本来是否回血。
- 引擎事实：战斗强度修正读的格属性，攻守任一方所在格有标记就触发（光环放在敌方格上，塞西尔防守者也吃 +5）；tuner `InitUnit` 造的戈尔贡不自动触发光环，要等玩家回合开始或手动 `Refresh`；`PlaceUnit` 传送后移动力归 0。

**H10 冒烟：** 按钮 `ChangeParent` 进单位面板通过（扳手图标，提示「模块整备 / 更换戈尔贡平台装配的模块。整备耗尽全部剩余移动力。」，面板宽度正常）。**模态窗打开不通过：** 真鼠标点后 `IsHidden()==false`、父容器 `PartialScreens` 未隐藏、无报错，屏幕上没有变暗也没有窗口；开局第 1 回合、手动挪回自己 Context 都一样；样式名都在官方 `Civ6_Styles.xml`。布局与溢出截图因此没拿到。（试过从 tuner 对 `ContextPtr` SetHide 后游戏无响应，因果不确定，不算戈尔贡缺陷。）

**B 玩法（走 Gameplay 事件，不经模态窗）：**
- 通过：模块切换耗尽移动力（3→0）；境外冷却 3 回合（2→5），本国领土不设；光环写入随模块切换；在岗 +50% 与代耕账本当回合生效（M1→M3 同一调用内食物 10→11、产能 10.8→12.6，账本 FOOD=1、PRODUCTION=2；重复 Refresh 与过 2 回合不滚雪球）；战略空运每格每回合 +2（占位值）；奢侈品空运（丝绸预览、宜居度 2→3，切回同回合 3→2）；存读档后属性与产出不变。
- 部分：工程，模块 1 拒绝、模块 2 铁路与堡垒各成功（次数 2→0）、第三四次因次数拒绝，不随切模块或过回合重置；飞机跑道没单独测。信号基站只测到交战时 `M2_CITIES=0`。数值观察：城市级产能增量 1.8 对账本 2，没追查。
- 没测：种植园、AI 自动切换（盒子只有白银 AI）、信号基站正面项（`MakePeaceWith` 刚宣战不生效）、模块切换走 UI 按钮、H11、科技树卡片、旧版本存档、与 SilverTest 全组的兼容。

### 戈尔贡 R1b 实机复测（issue #81）· 12-16（Linux 盒子）

构建：做法甲，提交 36c09eb（模态窗改结构加布局日志）与 bdf5ba9（M1 陆地接收能力改类标签），神难度，Gawain 对白银，回合 1–12。证据（不入库）在盒子 `~/Workspace/acceptance-cecil-81/r1b/`。无 Runtime Error，无戈尔贡或模态窗相关错误。

**模态窗：通过。** 真鼠标点「模块整备」后出窗并变暗（背景像素 0.41 倍，与 Dim alpha 150 相符）。布局日志：屏幕 1440×900；Dim 1440×900；Window 950×710（settled 后 950×732）；Frame 900×660；CardStack 864×580；Card1–3 各 280×580；父链 Dim/Window → PartialScreens → InGame，没有隐藏的祖先。三张卡片的描述、预览、原因、按钮、工程三按钮都在卡内，没有溢出。真鼠标整备 1→2、2→3、3→1、1→2、2→3 五次均与 Lua.log 和单位属性对上；Esc 关闭、本回合结束自动关闭都通过。观察：切到模块 2 或首次造戈尔贡会弹历史时刻；科技或市政弹窗会盖在窗上；境外整备设 `COOLDOWN_UNTIL=当前+3`。

**M1 接收能力：部分通过。** 对照组 P1 的单位在任何组合都不吃加成。
- 守方：塞西尔剑士、弓、骑兵、骑士、侦察兵站在 AURA_M1 格上，dMod 比基线多 5（3→8）。
- 攻方：只有被攻击目标所在格有 AURA_M1 时才 +5（0→5）；攻方自己站在光环格、目标在外，aMod 仍为 0；两边都在光环内 +5 不叠加。结论：战斗强度修正读的是守方格的属性，不读攻方自己的格（R1 记的「读任一方所在格」因攻守两格都在光环里而没分出来）。只看了 `SimulateAttackVersus`，没做真实交战伤害对比。
- 投石机：真戈尔贡相邻时 −17→−12，只 +5，不因 M1 接收能力叠成 +10；只靠格属性时不变；戈尔贡相邻时守方也 +5。

**空军回血：基线不回血。** 首都内双翼机损伤 60，无光环，回合 2→8 全程 60；同条件战士首回合没动、之后每回合回 20；REBASE 到戈尔贡格再回首都，过两回合仍 60；AURA_M1 格内再过 2 回合也是 60。飞机来自 tuner `InitUnit` + `SetDamage`，「城里生产的飞机」没测成。结论：`ADJUST_HEAL_PER_TURN` 对飞机在这些条件下没有可见效果，原版飞机在这套条件下自身也不回血。

**B 玩法补测：**
- 飞机跑道：通过。模块 2 在无主地真点「飞机跑道」，`built AIRSTRIP at plot 345, charges left 1`，格上改良为跑道，次数 2→1（位置是传送的）；跑道上 REBASE 没成（飞机移动力 0）。
- 信号基站：通过。城邦 Bologna（玩家 0 已见面、未宣战）领土内：`cities 1`，首都金币 7→15、外交支持每回合 0→2，挪开恢复；大国在其领土内同样 +2、+8；无主格不报开放边界 0，写入 `TSOD_CE_GORGON_OB_2` 后 +2、+8（属性是手写模拟 UI 回传，不是真开放边界）。
- 种植园：通过。丝绸格建种植园后 Gameplay 与 UI 都是 1，预览「已拥有的奢侈品折算 +6 金币」，不进口副本；拆掉后预览变「空运奢侈品：丝绸」，Gameplay 读 0、UI 读 1，真交易界面的奢侈品分栏没有丝绸；种植园在时分栏有丝绸 1。
- 没测：M1 空军 +5 的真实交战伤害、新造飞机回血、跑道上 REBASE、真开放边界下的 UI 回传、H11 挂机、科技树卡片。

### 戈尔贡 R1c 实机复测（issue #81）· 12-16（Linux 盒子）

构建：做法甲，提交 07127e2（模块 1 接收能力 Inactive、无需求）加 6ce4f0a（脚本对光环内己方单位开关、飞机回血），神难度，两局。证据（不入库）在盒子 `~/Workspace/acceptance-cecil-81/r1c/`。无 Runtime Error，无戈尔贡相关错误。读数用 `SimulateAttackVersus`，对照组 P1 自带 +4 已扣除。

**模块 1 开关：通过。**
- 攻方在光环内、目标在外：剑士、弓、骑兵、侦察兵、双翼机 aMod=5（光环外 0）；守方在光环内 dMod 8，对照 7，差 5；两边都在光环内 aMod=5，不叠加；对照组 P1 的单位无加成。
- 投石机：不带 M1 标签，光环外 −17，相邻真戈尔贡时 −12，只 +5，不叠成 +10。
- 对账：真实移动走出光环 `ab 1→0、buff 1→0`（日志 `receivers on 2 units, 1 changed`）；`PlaceUnit` 传送进出光环自动对账（`UnitTeleported` 触发）；切到模块 2 或 3 时 ab、buff、aMod 全归 0（模块 2 守方 +5 是友军防御，不是残留），切回模块 1 恢复；戈尔贡被 `Kill` 后归 0，重新生成后恢复；存读档后 ab、buff、aMod 不变；`GetAbilityCount` 与 `TSOD_CE_GORGON_M1_BUFF` 在所有节点一致。
- 没测成：tuner 发的真实移动走回光环内那一步没有执行（`CanStartOperation` 为 true 但不动，原因没查），走回光环的对账只由传送覆盖；投石机在光环外移动的变化只看了基线。测试手段：切模块 3 前用 `SetProperty` 清零 `COOLDOWN_UNTIL` 绕过境外冷却。

**空军回血：通过。** 光环内双翼机损伤 60→50→40→30（读档后 20），日志每回合 `1 aircraft inside a module 1 aura healed 10 damage`；光环外同条件一直 60；每回合恰好减 10，没有叠加原生回血。没测：战士在光环内是否只回原生值、城里新造飞机。

**AI 自动切换与 H11：部分。** 局 2 在 tuner 里把 `PlayerConfigurations[1]` 设成塞西尔领袖凑成 AI 塞西尔，给 P1 加 FLIGHT 等科技，用 tuner 生成 2 台 P1 戈尔贡（AI 自己不会造），挂机回合 1→24：无错误、光环与接收账日志每回合正常、模块 1 保持，但 AI 始终没有触发模块切换（没有 `switched to module`、没有 `auto switch failed`）；搬进自己领土后 worked 0、unworked 0，farm 分数为 0，按阈值合理。AI 真切换的那一支没走到，要有足够产出、友军或外国城市的位置才能触发，没凑出来。

### 戈尔贡 R1d 实机收尾与 AI 切换修复（issue #81）· 12-22（Linux 盒子，[agy]）

构建：做法甲，`r1c/deployed-scratch`（随后只同步修复后的 `Scripts/TsoDCE_Gorgon.lua`），神难度，全组 `SilverTest`（含官方 DLC 与全部系列 mod，含 `TSODTalrondeEmpire` 及其 3 个探针），两局（Gawain 对 Victoria、Victoria 对 AI Gawain）。证据（不入库）在盒子 `~/Workspace/acceptance-cecil-81/r1d/`。

**静态与桩测试：全绿。** `run_tests.lua` 84/84、`gorgon_tests.lua` 908/908（修复后加回归断言 **909/909**）、`gorgon_ui_tests.lua` 155/155、`obelisk_ui_tests.lua` 80/80、`dawn_speech_tests.lua` 60/60；`validate_mod.py`、`loc_audit.py`、`modifier_lint.py`、`lua_lint.py` 均 0 错误。

**SilverTest 全组兼容：通过。** 全组同时加载无 Runtime Error、无 Syntax Error、无 Gameplay 外键错误；`Database.log` 除已知 `UNIQUE constraint failed: LocalizedText` 外无其他错误。

**真开放边界 UI 回传：通过。** 与 Victoria 真实发起并成交 30 回合开放边界交易（`DealManager.SendWorkingDeal` + `SetDuration(30)`，真鼠标点「成交」「再见」），无需手写属性：`hasOB=true`，UI `ReportBorders()` 自动回传写入 `TSOD_CE_GORGON_OB_1=1`，首都外交支持 0→**2**、金币 5→**13**（+8）。随后发起突袭宣战，`station cities` 立即归 0，外交支持 2→**0**，Gameplay 金币 13→**5**（UI 侧金币缓存未当场刷新，待下一帧/回合更新）。

**跑道 `REBASE`：通过。** 戈尔贡模块 2 在无主平地 `(39,7)` 真实建造 `IMPROVEMENT_AIRSTRIP`（工程次数 2→1）后移开戈尔贡，首都 `UNIT_BIPLANE`（移动力 6）经 `UNITOPERATION_REBASE` 成功转场至空跑道 `(39,7)`（`can=true`，落位后移动力 0），同步触发模块 1 接收能力重算。

**战士回血基线：通过。** 光环内己方领土受伤战士 60→45（回 15，原生值，未叠加 `AIR_HEAL` +10），光环外中立领土受伤战士 60→50（回 10，原生值）。

**科技树卡片（`TECH_FLIGHT` / `TECH_COMPUTERS`）：已截屏核对。**
- `TECH_COMPUTERS`（电脑）：干净，仅剩防洪堤与星标，无无人机/戈尔贡残留。
- `TECH_FLIGHT`（飞行）：城市队列 `CanProduce` 为 `balloon=false, gorgon=true, drone=false`；卡片上「戈尔贡平台」tooltip 完整正确（取代无人机、移动力 3、飞机容量 1、花费 280、维护费 2）。
- **视觉待办（交 `[Win] #83`）**：scratch 包无 `Platforms/Windows/BLPs/`，导致卡片上一个单位图标渲染为空绿圆；另卡片上仍同时出现 `UNIT_OBSERVATION_BALLOON`（观测气球）与四旋翼图标，Windows 烘焙包合入后需复核科技树图标。

**AI 自动切换真实 bug 定位与修复（已合入并实机全分支通过）：**
- **根因**：探针实测 `GameEvents.PlayerTurnStarted(1)` 触发时，AI 戈尔贡的 `GetMovesRemaining()` 仍为 **0**（`UnitMovementPointsRestored` 尚未执行）；随后 `GameEvents.PlayerTurnStartComplete(1)` 触发时移动力已恢复为 **3** 且 AI 尚未行动。因此原挂在 `PlayerTurnStarted` 上的 `AutoSwitch` 永远被 `SwitchBlock` 的 `'moves'` 拦住，真实对局里 AI 永远不会切换模块。
- **修复**：将 AI `AutoSwitch` 移至 `GameEvents.PlayerTurnStartComplete`（`Reconcile` 与 `HealAircraft` 仍留在 `PlayerTurnStarted`），并在 `gorgon_tests.lua` 补回归测试（`PlayerTurnStarted` 移动力 0 不切、`PlayerTurnStartComplete` 恢复为 3 后切换）。
- **实机复测（全 3 条切换分支通过，零报错）**：
  - **1 → 3**：固定在 P1 首都（4 格已改良在岗），回合 1→2 触发 `switched to module 3`，`worked 4`，本国领土 `COOLDOWN_UNTIL=0`。
  - **3 → 2**：固定在 P0 领土内 `(36,7)`（距首都 1 格、和平已见面），回合 2→3 触发 `switched to module 2`，`station cities 1, gold 8`，境外冷却 `COOLDOWN_UNTIL=5`。
  - **2 → 1**：固定在无主空地 `(9,3)`（旁有 1 名 P1 战士，M1 分数 3 领先 0），回合 3→4 触发 `switched to module 1`，`module 1 receivers on 1 units, 1 changed`，境外冷却 `COOLDOWN_UNTIL=6`。

测完已关闭 Civ6 并从 `~/Workspace/mods-cooked/TSODCecilEmpire` 原样还原 `$CIV6_USER_DIR/Mods/TSODCecilEmpire`（`diff -rq` 一致），未改动 `TSODTalronde*` 与 `Mods.sqlite`。

### 115号工程：尘世黎明号 实机验收（issue #82）· 12-22（Linux 盒子，[agy]）

构建：做法甲，`r1c/deployed-scratch` 覆盖 `#82` 最新 `Core/Scripts/UI/Texts`（零新增 `.civ6proj` 文件），神难度，`SilverTest` 全组（含 `TSODTalronde*` 与 3 个探针），Gawain 对 Victoria，一局 + 读档复测（`r82_reload_test.Civ6Save`，测完已删）。证据（不入库）在盒子 `~/Workspace/acceptance-cecil-82/`。离线 `db_load_test.py --prefix TSOD` 重放：44 条 `TsoDCE_Units.sql` + 43 条 `TsoDCE_GorgonAccounting.sql` 均 0 语句错误、0 新增外键错误（唯一提示为秘密结社模式专用的 `BUILDING_OLD_GOD_OBELISK`）。

**实机结果（全项通过）：**
- **解锁与一次性**：`TECH_ROCKETRY` 前 `CanProduce=false`；Victoria 研究 `TECH_ROCKETRY` 后仍 `CanProduce=false`（`PrereqTech=NULL` 不露头）；塞西尔研究 `TECH_ROCKETRY` 后 `CanProduce=true`；经真实 C++ `BuildQueue`（`CreateProject` 无 API，用 `CityManager.RequestOperation` 入队 + `bq:FinishProgress()`）完成后 `CanProduce=false`（`MaxPlayerInstances=1`）。
- **完成奖励与通知**：外交支持 `0→30`（`+30`），时代分 `28→33`（`+4` 项目 + 1 同期科技/时代分），`NotificationManager` 收到 `USER_DEFINED_5` 通知（`id=39`，标题「115号工程完成」，正文完整），`TSOD_CE_GORGON_DAWN=1`。
- **载机槽 `1→2`（变体乙）**：非城市格 `(42,13)` 戈尔贡上 `ABILITY_TSOD_CE_GORGON_DAWN_LINKED=1`，2 架双翼机（`327683`、`393220`）均成功 `UNITOPERATION_REBASE` 落到同一台戈尔贡上（地块显示 `2/2`），第 3 架（`917515`）`CanStartOperation(REBASE)=false`。
- **`R=2` 与 `100%` 代耕**：完成后 `unworked=1`，距首都 2 格的无人改良农田（`2 粮 1 产`）在 `R=1` 时未被扫描，完成后立刻 100% 记入首都市中心（`CC_FOOD=2, CC_PRODUCTION=1`）；模态窗模块 3 预览同步显示「100%计入所属城市」。
- **太空竞赛编队位（全城）**：4 座在役时 `c0_fleet=4, c2_fleet=4`；杀 2 座后降为 `2`；扩至 14 座时钳制为 `12`（`c0_fleet=12, c2_fleet=12`、`FLEET_LIST` 钳制 12 项）。回合 2→3 在 `FLEET=12`（`+60%`）下，首都 `PROJECT_LAUNCH_EARTH_SATELLITE` 进度 `5→13`（精确 `+8 = 5 × 1.6`）。
- **空军与攻城编队战斗力**：4 座时 `b1=b2=s1=+2, w1=0`（`SimulateAttackVersus` 双翼机 `aMod=7` 对战士 `aMod=5`）；降为 2 座后全降至 `+1`；14 座时钳制 `+6`（射石炮 `aMod=-6 = -17 + 5 攻城 + 6 编队`；双翼机 `b3` 缺石油 `aMod=-9 = +5 M1 + 6 编队 - 20 缺油`；战士 `aMod=5`）。新造第 3 架双翼机在 `GameCoreEventPublishComplete` 自动获得 `+2`。
- **破产解散容错**：回合 2 财政赤字解散 `G1`（连带 2 架载机坐标变为 `-9999,-9999`），脚本干净剔除（`active=13`、`FLEET_LIST` 无非法坐标），全程无 `reconcile failed`。
- **模态窗 `DawnBar` 截屏与缺陷修复**：首张截屏（`modal_dawn.png`）发现 `LOC_TSOD_CE_GORGON_DAWN_STATUS` 使用了 Civ6 本地化保留分隔符 `|`，导致 `115号工程 · 空天链路（4 / 12）` 之后的文字被截断。已改为中文 `·` / 英文 `-`（确认 `TsoDCE_GorgonTexts.sql` 再无 `|`）。读档重测截图（`modal_dawn_fixed4.png`）完整显示：`115号工程 · 空天链路（12 / 12） · 半径 R=2 · 代耕 100% · 载机槽 2 · 太空项目 +60% · 空军与攻城 +6 战斗力` 及 12 项在役编队列表（居中两行，无溢出/裁切）。
- **存读档复测**：从主菜单 `LoadGameMenu` 载入 `r82_reload_test.Civ6Save` 后 `dawn=1, active=13, c0_fleet=12, c2_fleet=12, fstr_b3=6, fstr_s1=6, fstr_w1=0, gSel_dawn=1, can_after=false, favor=30, eraScore=35`，地图上各戈尔贡显示 `0/2` 载机槽徽标，无重复叠加或报错。

**未测项**：多台 `R=2` 重叠在岗/代耕去重（桩测试已覆盖）、AI 塞西尔自主建造并完成 115 号工程、真实交战结算伤害、英文界面截屏、分城（`c2`）太空项目进度数值（已核实 `c2_fleet=12`）。

测完已关闭 Civ6，删掉本轮 `r82_reload_test.Civ6Save`（保留 talronde 存档与备份日志），并从 `~/Workspace/mods-cooked/TSODCecilEmpire` 原样还原 `$CIV6_USER_DIR/Mods/TSODCecilEmpire`（`diff -rq` 一致）。

### 戈尔贡模型与染色实机验收（issue #83）· 12-25（Linux 盒子，Steam 离线）

包：`cecil-gorgon-platform-model` 的烘焙包。染色这一项盒子不能烘焙，验证包是换了 `Units.artdef`、并把两张 `DiffuseTint` 贴图的 alpha 按新遮罩重写（颜色数据不变）。

| 看了什么 | 结果 |
|---|---|
| 比例、外观、移动、防空拦截（甲板转动、小机体起飞）、三个模块图标、115 号工程图标、`TECH_FLIGHT` 卡片图标 | 通过；没有弹道特效 |
| 死亡动画 | 看不到：支援单位不参战，敌军踩入和伤害打满都直接淡出 |
| 染色（原版载具支援单位的写法：按文化的载具迷彩） | 通过：塞西尔（欧洲文化）下半甲板偏墨绿，蛮族蓝灰；漆面底色深，差别淡。Lua 与数据库 0 报错 |

原版 9 种支援单位都写了 `Tint`。现代载具类按文化用 `Vehicle_*`（防空炮、机动防空、补给车队），无人机固定 `CV_Vehicle_Any`，车体都不用 `USE_CIV_COLOR`。正式包要在 Windows 重新烘焙。

### 戈尔贡模块整备界面文字与排版实机验收（issue #83）· 12-26

盒子，用当时源码生成的纯代码包（无美术），中文与英文各开一局，`UnitManager.InitUnit` 造平台后打开窗口。

- 三张卡片无“模块 N”标签、无圆点；按钮为“切换 / 当前装配”；第三模块名“后勤增产型”（Logistics and Harvest）；中英文都没有溢出或重叠。
- “切换”实际换模块：作战火控 → 后勤增产 → 防守基建，Lua 运行时错误 0，`Database.log` 里含 TSOD 的行 0。
- 停驻空中单位的回血发生在拥有者回合开始时，文字写“每回合回复10生命值”。
- 卡片固定高 580，中文最满一栏到按钮还空约 190 像素。
- `InitUnit` 刚造出的平台，预览全是“无”、底部规则句不显示，切换模块或刷新后正常；正常生产、购买出的平台是否一样没测。
- 没测：115 号工程状态栏与项目描述、单位描述悬浮提示与百科页、实际点工程按钮建造。

### 戈尔贡作战火控型、防守基建型范围改 2 格实机验收（issue #92）· 2027-01-01（Linux 盒子，Steam 离线）

包：v3 烘焙包，盖上 `6f02b22` 的 4 个文件（`Core/TsoDCE_Units.sql`、`Scripts/TsoDCE_Gorgon.lua`、两个文本 SQL）。单位多数用 `InitUnit` 摆放后调脚本的 `Refresh`；移动、攻击、购买、删除单位、模块切换按钮另走游戏内操作。战斗力用 `SimulateAttackVersus` 读数。

结论：2 格范围本身通过；下面两处不通过。

**距离对照（1 / 2 / 3 格）**

| 效果 | 1 格 | 2 格 | 3 格 |
|---|---|---|---|
| 模块 1 陆军 +5 | +5 | +5 | 0 |
| 模块 1 空军 +5 | +5 | +5 | 0 |
| 模块 1 攻城 +5（不叠成 +10） | +5 | +5 | 0 |
| 模块 1、2 攻城 +1 射程（火炮射程） | 3 | 3 | 2 |
| 模块 1 空军回血 +10（中立地，原生 10） | 回 20 | 回 20 | 回 10 |
| 模块 2 防御 +5 | +5 | +5 | 0 |
| 模块 2 回血 +35（中立地，原生 10） | 回 45 | 回 45 | 回 10 |
| 模块 2 移动后回血 | 回 45 | 回 45（攻击后） | 移动后不回 |
| 信号基站（城邦） | 覆盖，+2 支持 +8 金 | 同左 | 不覆盖 |
| 后勤增产攻城 +1 射程 | 有 | 无 | 无 |
| 后勤增产无人地块代耕，115 前 | 计 | 不计 | 不计 |
| 同上，`TSOD_CE_GORGON_DAWN=1`（直接写属性） | 计 | 计（100%） | 不计 |

- 两座平台重叠：+5、+35、+1 射程都只算一次。模块 1 的 +5 与模块 2 的防御 +5 是两项效果，同时覆盖时防守 +10。
- `CLASS_MEDIC`：挨着戈尔贡本身不多给 +20；另有医疗兵相邻时，官方 +20 与 +35 相加（回 65）。
- 真实移动进出 2 格、平台自身移动后，光环跟着更新。装备界面“切换”按钮换到模块 2 后立即生效。
- 装备界面三张卡片中文已看：模块 1、2 写 2 个单元格，后勤增产写 1 个单元格，无溢出。英文只核对源文件。
- `Database.log`、`Modding.log`、`Lua.log` 没有归到本 mod 的错误。

**不通过 1：攻城射程可叠成 +2。** 火炮旁边有观测单位（观测气球或戈尔贡），2 格处有模块 1 平台；删除相邻的观测单位后火炮射程 4，4 格处能下达远程攻击。原因是官方 `RECEIVE_RANGE_BONUS` 在观测单位消失后仍保留（无平台时也一样，射程停在 3），脚本按“身边没有观测单位”又给了 +1。过回合不消失，火炮移动一次后回到 3。观测单位改为移动离开时不出现。阵亡路径没测，测的是脚本移除和玩家删除。

**不通过 2（`6f02b22` 之前就有）：买来的第一座平台当回合不生效。** 场上没有其他戈尔贡时花金币购买：没有模块能力和光环，移动别的单位、移动平台自己都不变，到下一个回合开始才生效。脚本用 `GameEvents.UnitAddedToMap` 注册，实测没有触发。生产队列产出是否一样没测。

**v3 原包画面（改脚本之前）：** 平台贴图花屏（底色贴图缺失，另行处理）；后勤增产型出现时整屏爆面，切回作战火控后消失（原因另查）。

没测：在岗地块 +50% 的距离对照、停驻在平台上的飞机（用空地上的飞机测的）、大国开放边界下的基站、真实完成 115 号工程、存读档、AI。

测完已关游戏，Mods 与用户设置复原，本轮自动存档已删。

### 戈尔贡抬高、缺贴图与模块挂件方案实机（issue #92）· 2027-01-01（Linux 盒子，Steam 离线）

包：v3 烘焙包，补上缺的 4 张底色贴图。盒子不能烘焙：抬高用替身动画演示（把装着的 `SHARED_DATA/ANIMATION_GDR_*` 换成同大小、只移动 `GDR_Root` 的片段），模型文件没动。

**贴图花屏：** 原因是 v3 包缺 4 张 `*_DiffuseTint`，Windows、MacOS 两个目录和 modinfo 里都没有。放进 `Platforms/Windows/BLPs/SHARED_DATA/` 后平台和三种上层都正常。下次烘焙要确认这 4 个文件进了两个平台目录和 modinfo。

**爆面：** 补贴图后，用原 `Units.artdef` 在真单位上依次切到模块 1、2、3，没有复现。触发原因没有单独查证。

**抬高：**

| 做法 | 结果 |
|---|---|
| `UnitMovementTypes` 的 `FlyingHeight`（机器人、无人机的移动类型各改成 15，以及官方 `Biplane` 的 32） | 平台仍在地面 |
| 纯 artdef：隐形官方部件加多级 `V:` 子变体 | 能抬起来，但 `AttachmentVisibility` 只认直接挂在 Root 资产点位上的普通部件，三种上层会同时出现。不能用 |
| 几何本身抬高 | 采用。`export_v3.py` 的 `LOWEST` 45 → 245，即抬 20 模型单位、15 世界单位，机身中线约 28，和官方无人机持平 |

替身动画按 0、10、15、20、25 五档标定过，高度与数值成正比。下面是抬 20 模型单位、轻微浮动时的结果：

| 验收 | 结果 |
|---|---|
| 相邻格单位 | 人和旗标都看得清；西北格最近的一名士兵与盘沿略有重叠 |
| 同格单位 | 引擎同一格只显示最后选中的那个，平台和步兵不会同时出现；官方无人机也一样 |
| 选中圈、血条 | 不被挡 |
| 旗标 | 不被挡，反过来会挡住平台：近景盖住上层，默认镜头几乎盖住整座平台。见下条 |
| 移动 | 平台和上层一起滑行，不脱节 |
| 切换模块 | 当场生效，上层贴着甲板 |
| 同格轰炸机被选中 | 飞机停在地面格子中央，平台不显示；改选平台后飞机不显示。飞机是脚本放的，机位计数仍是 0/1，没有真正入库 |

Windows 要做的（`LOWEST`、`--hover`、`LAYOUT`、`paint_v3` 提亮与蓝色 tint 已合并到文末「方案甲明暗对齐与一次烘焙步骤」一节）：

1. 在 `models/gorgon-platform` 下跑 `blender -b --factory-startup --python-exit-code 1 --python tools/export_v3.py`。输出里 `Gorgon_Base` 的 `height` 最低值应是 245。
2. 跑 `python -X utf8 tools/pack_v3.py --hover --cook --install ../../src`。`--hover` 给待机和移动加约 1 模型单位的上下浮动；出错就去掉它再跑，平台照样在高处，只是不浮动。
3. 正常构建部署，确认 `Platforms/Windows` 和 `Platforms/MacOS` 的 `BLPs/SHARED_DATA` 都有 `TEXTURE_DiffuseTint_Gorgon_{Base,Combat,Support,Cargo}_BaseColor_Gorgon_{同名}_TintMask`，modinfo 也列了它们。

**旗标要一起抬（还没改）：** 官方 `Units_Presentation.UIFlagOffset` 只在镜头拉近时加高旗标，机器人用 20。在界面里给戈尔贡试了 15、25、30、40：25 时近景、中景露出整座平台，默认镜头露出大半；拉到最远时仍被旗标盖住。建议在 `TsoDCE_Units.sql` 加：

```sql
INSERT OR REPLACE INTO Units_Presentation (UnitType, UIFlagOffset) VALUES ('UNIT_TSOD_GORGON_PLATFORM', 25);
```

**用官方部件拼上层（纯文本）：** `units/units` 里的部件可以直接挂，不用烘焙。`Drone_A`、`AntiAir`、`ObservationBalloon`、`SupplyConvoy_A`、`HelicopterA` 试过能显示；无人机、气球、直升机自带待机动画。规则：

- 普通部件直接挂平台的点位，能跟着模块切换（用本模组的上层测的，没用官方部件测切换）；但三个点位都在原点，部件自己的 `Scale` 只管大小，位置改不了。
- 要挪位置得套 `V:`，就失去切换。所以选定的方案要么在 `pack_v3.py` 里给平台加带偏移的点位，要么把部件做进上层模型，都要在 Windows 重烘。
- `V:` 嵌套时，偏移是各级点位相加，只有最末一级会乘自己的缩放（前面各级缩放取 0.5、1、2 时结果相同）；部件大小 = 主缩放 × 末级缩放 × 部件 `Scale`。
- `GDR_Shield` 会放出橙色六边形力场，不能当支架。

没测：Windows 重烘后的真模型、`pack_v3.py --hover` 生成的浮动动画、真正入库的飞机、界面类模组下的旗标、阵亡动画（坠落幅度没跟着加大，按数值会停在半空；此前记录支援单位阵亡时动画不可见）。

测完已关游戏，Mods、用户设置和存档目录复原。

### 戈尔贡攻城射程修复复验（issue #92，`f3aa7c2`）· 2027-01-01（Linux 盒子，Steam 离线）

包：v3 烘焙包，盖上 `f3aa7c2` 的脚本、SQL、文本，补 4 张底色贴图。新开局，塞西尔。A1 不通过，按约定停下，后面的项没测。

启动：`Database.log` Gameplay 外键校验通过，没有指向本 mod 的错误；`Lua.log` 有 `module initialized`，没有 failed / traits of player。库里 `RANGE_BONUS_REQUIREMENTS`（`TEST_ALL`）两条需求都在，`REQ_TSOD_CE_GORGON_NOT_PLATFORM_CIV` 为 `Inverse`、参数 `TRAIT_UNIT_TSOD_GORGON_PLATFORM`；`Units_Presentation` 戈尔贡 `UIFlagOffset=25`。

**A1 不通过：退出原版观测加成的需求没有生效，射程仍可叠成 +2。** 场上没有戈尔贡，火炮用投石车（基础射程 2，无晋升，脚本生成），靶子是 3、4 格处的蛮族单位。

| 步骤 | 火炮射程 | 3 格 / 4 格可攻击 | `RANGE_BUFF` | 脚本射程能力计数 |
|---|---|---|---|---|
| 无观测单位 | 2 | 否 / 否 | 无 | 0 |
| 旁边放观测气球 | 4 | 是 / 是 | 1 | 1 |
| 玩家命令删除气球 | 3 | 是 / 否 | 0 | 0 |

火炮身上仍有 `ABILITY_RECEIVE_RANGE_BONUS`。气球在时是原版 +1 加脚本 +1；删除后脚本撤掉自己的，原版那份照旧残留。需求行已进库但没有挡住原版修正，原因没查。复现做了两遍（两门新生成的火炮，气球在时都是 4，删除后都是 3）。

没测：A2–A7、B（第一座平台当回合生效）、C 的默认镜头截图、D（停驻飞机）。

测完已关游戏，Mod、`UserOptions.txt`、`Mods.sqlite` 复原，本轮自动存档已删，用户目录哈希核对通过。

### 戈尔贡攻城射程不叠加实机（issue #92）· 2027-01-01（Linux 盒子，Steam 离线）

包：v3 烘焙包，盖上本次的脚本和 SQL。塞西尔新开局，投石车（基础射程 2，无晋升），靶子是 3、4 格处的蛮族单位。单位用脚本生成和删除，另走了一次玩家删除命令。结论：通过。

**根因：** 上一版用来让塞西尔退出原版加成的 `REQUIREMENT_PLAYER_HAS_CIVILIZATION_OR_LEADER_TRAIT`，主体是单位时从不成立，取反后恒真。探针给塞西尔和巴西的投石车各开一个只带单条需求的 +10 射程能力：

| 需求（取在修正的主体上） | 塞西尔 | 巴西 |
|---|---|---|
| 特性，不取反 | 不生效 | 不生效 |
| 特性，取反 | 生效 | 生效 |
| `REQUIREMENT_PLAYER_TYPE_MATCHES`，塞西尔 | 生效 | 不生效 |
| `REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES`，高文 | 生效 | 不生效 |

放在 `OwnerRequirementSetId` 上，特性需求同样不成立。改用 `REQUIREMENT_PLAYER_TYPE_MATCHES` 取反。

**塞西尔：**

| 步骤 | 射程 | 3 格 / 4 格可攻击 |
|---|---|---|
| 无观测单位 | 2 | 否 / 否 |
| 气球相邻，无平台 | 3 | 是 / 否 |
| 删除气球（脚本、玩家命令各一次） | 2，立即 | 否 / 否 |
| 气球相邻，模块 1 平台在 2 格 | 3 | 是 / 否 |
| 删除气球 | 3 | 是 / 否 |
| 气球自己走开、走回（平台在） | 3、3 | 是 / 否 |
| 气球自己走开、走回（无平台） | 2、3 | 没看（已开过火） |
| 投石车走出光环、走进光环 | 2、3 | 走进后 是 / 否 |
| 平台走开、走回、删除 | 2、3、2 | 没看（已开过火） |
| 两座模块 1 平台，再加气球；随后依次删掉一座平台和气球 | 一直 3 | 是 / 否 |
| 模块 2 平台在 2 格，气球相邻、删除 | 3、3 | 是 / 否 |
| 模块 3 平台在 2 格、相邻、删除 | 2、3、2 | 否、是、否 / 否 |
| 加射程晋升：光环内、平台删除后 | 4、3 | 晋升另算 |

- 真实开火：3 格处的蛮族受伤 33，4 格处的没受伤。
- 气球和平台都在时过回合仍是 3；删掉气球后过回合，光环内 3、光环外 2。
- 存档、读档：气球相邻的两门都是 3；删掉气球后，光环内 3、光环外 2。

**其他文明（两个主要文明、一个城邦、蛮族）：** 无气球 2，气球相邻 3，删除气球后停在 3，投石车移动一次后回到 2，和原版一样。原版里气球自己走开会立即回到 2（在巴西的投石车上量的）。

**测试与检查：** 桩世界改为按上表回答需求，旧 SQL 下 `gorgon_tests.lua` 有 31 项不通过，改后 1000 项全过，其余桩测试全过。`lua_lint`、`loc_audit` 0 错误。`modifier_lint` 有 1 条误报：`RANGE_BONUS_REQUIREMENTS` 不在本 mod 定义，它是官方的需求集，这里只是往里加一条；另有 1 条提示说 `CivilizationType` 不是已知参数，官方 `PLAYER_IS_MAYA` 用的就是它。

没测：观测单位阵亡、征召来的城邦攻城单位、AI 塞西尔、购买或生产出来的第一座平台、投石车以外的攻城单位、旧存档。

测完已关游戏，Mod、用户设置和存档目录复原，用户目录哈希核对通过。

### 第一座平台当回合生效、旗标、停驻飞机 · 2027-01-01（Linux 盒子，Steam 离线）

包：v3 烘焙包盖上分支 `cecil-gorgon-v3`（fbb76bc）的脚本和 SQL。塞西尔新开局，首都旁一门现代火炮（基础射程 2），全程停在第 1 回合。

**第一座平台当回合生效：通过。** 每条开始前场上没有戈尔贡，火炮 `M1_BUFF` 0 或空、射程 2，首都格 `AURA_M1` 0 或空。

| 来源 | 平台模块 1 能力 | 火炮 `M1_BUFF` / 射程 | 首都格 `AURA_M1` |
|---|---|---|---|
| 玩家命令金币购买（首都） | 有 | 1 / 3 | 1 |
| 生产队列，回合中途补满进度完成 | 有 | 1 / 3 | 1 |
| 玩家命令花 90 金币把观测气球升级 | 有 | 1 / 3 | 1 |

**旗标：通过。** 默认镜头下平台旗标在舰体上方，两者之间有空隙。

**停驻飞机（只记现象）：** 双翼机用玩家命令改换基地到平台，机位计数 1/1。点选平台时只见平台模型；点选该飞机后平台模型隐藏，原地显示飞机模型，单位面板是双翼机。航母上做同样操作（计数 1/2）现象相同：点选飞机后航母模型隐藏，显示飞机。

过程注意：开局后先用脚本删掉开拓者再建城，会当场判负；要先建城。

测完已关游戏，Mod、`UserOptions.txt`、`Mods.sqlite`、自动配置复原，本轮自动存档已删，用户目录哈希核对通过。

### 戈尔贡方案甲明暗对齐与“一次烘焙”步骤（issue #92）· 2027-01-02（Linux 盒子，Steam 离线）

包：v3 烘焙包（`handover-2026-12-27/TSODCecilEmpire`），盖上 `cecil-gorgon-v3` 最新脚本/SQL/文本，补 4 张 `DiffuseTint` 替身贴图。同一局存档 `i92_tint.Civ6Save` 上摆放塞西尔（P0）的作战火控/防守基建/后勤增产三座平台，以及印加（P1，南美文化）的作战火控平台，默认镜头和近景各拍图对比概念图（`preview-A.jpg`）。

**档位对比与选定：**

| 档位 | `paint_v3` 参数（涂装区 / 裸钢区） | `Units.artdef` tint | 实机结论 |
|---|---|---|---|
| 当前（无提亮） | 无 | 绿（`Vehicle_Woodland` 等） | 明显偏暗且呈橄榄绿，与概念图不符 |
| 当前 + 全蓝 | 无 | 36 项全改 `MaryannuChariotArcher` | 近景蓝色饱和但暗部偏沉（甲板灰 106–120，蓝 B 127）；默认镜头下偏暗不易读 |
| `T1` / `T2`（绿） | 见下（测在 `Units-blue` 下未命中的印加南美文化平台上） | `Vehicle_Jungle` | `T1` 明暗合理、`T2` 偏白，但仍为橄榄绿 |
| **`T1` + 全蓝（选定）** | **`PAINT=(2.7, 0.05)`、`BARE=(1.15, 0.35)`** | **36 项全改 `MaryannuChariotArcher`** | 最接近概念图（蓝 B 162–175 对概念 160–168，甲板灰 120–138 对概念 125–145），默认镜头清晰易读，未过曝、保留金属反差；印加平台同色无怪异 |
| `T2` + 蓝 | `PAINT=(3.2, 0.03)`、`BARE=(1.45, 0.15)` | `MaryannuChariotArcher` | 炮管顶面与装甲边偏白过曝，金属质感减弱 |

**文化 tint 发现：** `src/ArtDefs/Units.artdef` 的 `UnitAttachmentBins` 中 4 个戈尔贡部件各含 9 条文化项（共 36 条：`Any` 4 条 `Vehicle_Woodland`，其余 8 种文化用 `Vehicle_Desert` / `Vehicle_Mustard` / `Vehicle_Grey` / `Vehicle_Jungle` 各 8 条）。只改 `Any` 时印加（南美文化）仍显示绿色，已把这 36 条全部改为官方单一蓝色 `MaryannuChariotArcher`（RGB 88, 146, 218），XML 解析与实机验证通过。

**本轮已提交改动（分支 `cecil-gorgon-v3`）：** `models/gorgon-platform/tools/pack_v3.py` 接入新增的 `paint_v3.py`（`T1` 参数，不重烘贴图）；`src/ArtDefs/Units.artdef` 36 条戈尔贡 tint 改 `MaryannuChariotArcher`。

**Windows 一次烘焙完整步骤：**

1. 拉取最新 `cecil-gorgon-v3`（含 `export_v3.py` 的 `LAYOUT` 重排 + `LOWEST=245`、`pack_v3.py` + `paint_v3.py` 的 `T1` 提亮、`Units.artdef` 全蓝 tint、`Units_Presentation.UIFlagOffset=25`）。
2. 在 `mods/cecil-empire/models/gorgon-platform` 下运行 `blender -b --factory-startup --python-exit-code 1 --python tools/export_v3.py`。确认输出 `Gorgon_Base` 的 `height` 最低值为 `245`，且 `LAYOUT` 断言通过。贴图无需在 Blender 重烘。
3. 运行 `python -X utf8 tools/pack_v3.py --hover --cook --install ../../src`（自动调用 `paint_v3` 执行 `T1` 提亮与降金属度，并给待机/移动加约 1 模型单位浮动；若 `--hover` 报错则去掉它重跑，平台仍保持抬高）。
4. 在仓库根运行 `python vendor/civ6-modding-suite/scripts/make/build_mod.py mods/cecil-empire/src/TSODCecilEmpire.civ6proj` 正常构建部署。确认构建出的 `Artdefs/Units.artdef` 仍保留 36 处 `MaryannuChariotArcher`。
5. 确认 `Platforms/Windows/BLPs/SHARED_DATA/`、`Platforms/MacOS/BLPs/SHARED_DATA/` 与 `TSODCecilEmpire.modinfo` 都包含全部 4 张 `TEXTURE_DiffuseTint_Gorgon_{Base,Combat,Support,Cargo}_BaseColor_Gorgon_{同名}_TintMask`。

**烘焙后实机复核项：**

- 明暗与配色对照 `preview-A.jpg`（蓝色装甲边、亮银灰甲板、铜色卡扣，炮管顶面不过曝、保留金属质感）；再找另一个文化文明（如印加）确认同色不怪。
- 旗标 `UIFlagOffset=25` 在抬高（`LOWEST=245`）后的默认镜头与近景都不盖住舰体。
- `LAYOUT` 放大重排后的三套上层贴合甲板，作战火控型 3 架伴飞龙骑兵位置合适、不与邻格严重穿模，浮动和移动时不脱节。
- 真单位切换模块 1 → 2 → 3 → 1 无爆面。
- 顺便复核科技树单位图标（#81/#83 遗留）。

**盒子验证边界：** 盒子无 Blender 烘焙链/Civ6 SDK，本次用 `SHARED_DATA` 替身贴图与未抬高/未重排的 v3 旧几何验证明暗和 tint；正式几何（`LAYOUT` + `LOWEST=245`）、`--hover` 浮动动画、Windows Cooker 产出的 4 张 `DiffuseTint` 与 `BLP` 需在 Windows 烘焙后实机复核。

测完已关游戏，Mod、`UserOptions.txt`、`AppOptions.txt`、`Mods.sqlite`、`HallofFame.sqlite`、自动配置均已复原，本轮存档与自动存档已删，用户目录哈希核对通过。

### 戈尔贡补测：观测单位阵亡、征召城邦攻城单位（issue #92）· 2027-01-01（Linux 盒子，Steam 离线）

包：v3 烘焙包（`handover-2026-12-27/TSODCecilEmpire`）盖上 `fba1992` 的脚本、SQL、文本和 4 张底色替身贴图。塞西尔新开局，火炮（基础射程 2，无晋升），靶子是 3 格处的蛮族。结论：两组都通过，任何情况下总加成最多 +1。

**观测单位阵亡（蛮族勇士在蛮族回合里战斗打死，`UnitKilledInCombat` 有记录）：通过。**

| 场面 | 打死 | 之后射程 | 3 格可否下令远程攻击 |
|---|---|---|---|
| 只有相邻观测气球 | 气球 | 2 | 否 |
| 气球相邻，模块 1 平台在 2 格 | 气球 | 3 | 打死前测过为可；打死后射程仍为 3，没再单独下令检查 |
| 只有模块 1 平台在 2 格 | 平台 | 2 | 否 |
| 只有相邻模块 3 平台 | 平台 | 2 | 否 |

射程是当场更新的：日志里阵亡事件之后紧接着 `siege range on 0`，仍在蛮族回合内，不用等过回合。

**征召城邦攻城单位（宗主为塞西尔，界面命令 `LEVY_MILITARY`）：通过。** 征召会把单位重建（新 ID），城邦的观测气球也一起被征召过来。

- 征召前（城邦名下）：无观测 2；城邦气球相邻 3；气球删掉、火炮没动过时仍是 3（原版残留）。
- 征召当回合：只有塞西尔气球 3；只有模块 1 平台在 2 格 3；两者都有 3；都没有 2；原城邦气球相邻（征召后成了己方观测）3；带残留的那门回到 2。
- 征召后给无观测的火炮依次加气球、加平台、删气球、删平台：3、3、3、2。
- 下一回合下令检查：射程 3 的火炮可攻击 3 格处，射程 2 的不可以。
- 归还（挂过约 30 回合，征召计数到 29 后归还）：单位回到城邦名下，幸存可见的两门火炮射程 2、没有本模组能力残留（其中一门当时旁边仍有塞西尔气球）；再给这门旁边放城邦气球，射程 3，原版加成恢复正常。其余 4 门在归还后的城邦回合里消失（没有战斗记录，原因没查）。

没测：气球、平台被空军或远程攻击打死；投石车以及火炮以外的攻城单位；丢掉宗主国地位导致的提前归还。

测完已关游戏，Mod、用户设置、自动配置复原到基线，本轮自动存档和新生成的 `HallofFame.sqlite` 已删，用户目录哈希核对通过，选中的模组分组不变。

### 戈尔贡补测：后勤增产型距离对照（issue #92）· 2027-01-01（Linux 盒子，Steam 离线）

包：v3 烘焙包盖上 `d83d170` 的脚本、SQL、文本、UI 和 4 张底色替身贴图。塞西尔新开局，首都格放模块 3 平台；距离 1、2、3 各放一块在岗农场（UI 3 粮）、在岗矿山（UI 1 粮 4 产）、一个未改良战略资源（铁/硝石/煤）和奢侈品（丝绸/葡萄酒/钻石）。地形资源由调试端口布置，DAWN 直接写 `TSOD_CE_GORGON_DAWN`。

**结论：作用半径、资源空运、重叠去重通过；在岗 +50% 和代耕的数值不通过（少算改良产出）。**

| 项目 | 距离 1 | 距离 2 | 距离 3 |
|---|---|---|---|
| 在岗农场（无平台 3/0），115 前 | 4/0 | 3/0 | 3/0 |
| 在岗矿山（无平台 1/4），115 前 | 2/5 | 1/4 | 1/4 |
| 在岗农场，DAWN=1 | 4/0 | 4/0 | 3/0 |
| 在岗矿山，DAWN=1 | 2/5 | 2/5 | 1/4 |
| 按文本应得（农场 / 矿山） | 5/0 / 2/6 | 5/0 / 2/6（仅 DAWN=1） | 不加成 |
| 战略空运，115 前 | 铁每回合 +2 | 无 | 无 |
| 战略空运，DAWN=1 | 铁 +2 | 硝石 +2 | 无 |
| 奢侈品空运，115 前 | 丝绸 1 份 | 无 | 无 |
| 奢侈品空运，DAWN=1 | 丝绸 1 份 | 葡萄酒 1 份 | 无 |

城市总产出（粮/产/金）：无平台 16/14.4/5.4；模块 3、115 前 18/15.3/5.4；DAWN=1 为 20/18/6（含葡萄酒宜居度解除的产出减成）。

- **空运**：己方未改良地块与改为无主的地块结果相同；DAWN 回 0 后距离 2 的硝石账本与葡萄酒随即撤销。敌方领土上的资源没测。
- **重叠**：三座模块 3 平台（两座共享铁，两座共享距离 1 的农场、矿山和丝绸）：地块仍只 +1 份，铁仍每回合 +2，丝绸仍 1 份，不折成金币；第二座单独覆盖到的矿山和硝石正常计入。单位面板预览按单台计（脚本注释如此）。

**不通过：在岗 +50% 与代耕少算改良产出。** Gameplay 一侧 `Plot:GetYield` 只返回不含改良的产出，脚本用它做基数。

- 复现：己方距离 1 内有在岗农场（草原，UI 3 粮）和矿山（平原丘陵，UI 1 粮 4 产），平台切到模块 3。农场只 +1 粮（应 +2），矿山 +1 粮 +1 产（应 +1 粮 +2 产）；面板预览 `M3_FOOD=2, M3_PRODUCTION=1`，应为 3、2。
- 代耕同样：DAWN=1、人口 1，三块无人改良地（UI 合计 7 粮 4 产，代耕率 100%）只记入市中心 5 粮 2 产。
- 读数对照：同一格 Gameplay 读 2/0（农场）、1/2（矿山），UI 读 3/0、1/4。换成工人实建的改良、未动过地形的天然草原上实建农场、存档后重启游戏读档，结果都一样，不是脚本改地图造成的缓存。

没测：敌方领土资源、已拥有奢侈品改 +6 金币、真实完成 115 号工程。过程中有一次自然灾害掠夺距离 3 农场、一次蛮族打掉两座重叠测试平台，修复/重放后重读。两次游戏的 `Lua.log` 0 个 Runtime Error。测完关游戏，换回基线包，`userdir.sha256` 核对通过，HallofFame 与自动配置复原，本轮存档已删。

### 戈尔贡补测：旧存档、存读档、AI 塞西尔（issue #92）· 2027-01-02（Linux 盒子，Steam 离线）

包：新版 = v3 烘焙包（`handover-2026-12-27/TSODCecilEmpire`）加 4 张底色替身贴图，盖上 `7df2911` 的脚本、SQL、文本和 UI；旧版 = 同一包不盖新文件；基线 = 盒子上装着的没有戈尔贡脚本的包。单位和场面由调试端口布置。火炮基础射程 2；射程用 `GetRange` 读，并对 3、4 格处目标检查能否下令远程攻击。

**结论：旧存档载入与新版存读档通过，射程任何时候最多 +1；AI 塞西尔的切模块、射程、后勤结算正常。**

**旧版存档换新版读：通过。**

| 场面 | 旧版存档里 | 读进新版当场 |
|---|---|---|
| 火炮旁有观测气球 | 3 | 3 |
| 气球相邻，模块 1 平台在 2 格 | 3 | 3 |
| 气球删掉、火炮没动过（残留） | 3 | 2 |
| 模块 1 平台相邻 | 3 | 3 |
| 模块 1 平台在 2 格 | 2 | 3 |
| 模块 2 平台在 2 格 | 2 | 3 |
| 模块 3 平台相邻 | 3 | 3 |
| 相邻平台删掉、火炮没动过（残留） | 3 | 2 |
| 什么都没有 | 2 | 2 |

- 载入正常，`Lua.log` 0 个 Runtime Error。4 格处全部不可攻击。
- 单位身上仍记着官方 `ABILITY_RECEIVE_RANGE_BONUS`（计数 1），但对塞西尔不生效，没有 +2。
- 载入后依次移动火炮、删气球、过回合，射程没有超过 3；删光气球和平台后全部是 2。
- 平台模块与切换冷却保留；作战、基建光环从 1 格变为 2 格（2 格处的步兵读进来后得到模块 1 加成）。

**基线包存档换新版读：通过。** 基线里读数为 3、3、3（残留）、3、2、2、3、3（残留）、2；读进新版后 3、3、2、3、3、3、3、2、2。平台补为默认模块 1。之后移动、删气球、过回合、删平台的结果同上。载入 0 个 Runtime Error。

**新版存读档：通过。** 三座平台（模块 1、2、3）、单位射程与加成、地块上的账本属性、城市产出、资源与支持，重启游戏读档前后 27 行读数一致；过一回合后战略资源和支持照常累加。

**AI 塞西尔（玩家为图拉真，AI 高文，给飞行等科技、金币、平台、火炮、气球和农场）：通过。**

- AI 平台会自己切模块，日志里 19 次（作战 7、基建 2、后勤 10）。
- 射程与按规则推算值的对照 0 处不符（第 3–12 回合逐单位、第 32–40 回合逐回合、第 48 回合）；同一门火炮同时受平台和气球覆盖仍是 3。
- 后勤结算：在岗农场加成、铁每回合 +2、丝绸空运；基建型平台在城邦境内时每回合金币 +8、支持 +2。同一局里删光 AI 平台后账本归零（删除前后隔了几个回合，城市总产出不作逐项比较）。
- 这几十回合里 AI 没有直接生产或购买平台（首都 `CanProduce` 为真），但会把观测气球花金币升级成戈尔贡平台。
- 第 13–31 回合的逐回合监控缺失：监控脚本调用了 Gameplay 一侧没有的接口，产生 20 条 Runtime Error，来自测试脚本，不是模组。

没测：旧版和基线存档里已研发完成 115 号工程的情况；热座和联机；AI 的模块 1 加成在实战中的结算；AI 在更长对局里是否生产或购买平台。

测完已关游戏，换回基线包，本轮存档与自动存档已删，设置、`HallofFame.sqlite`、`Mods.sqlite`、自动配置按开测前备份还原，用户目录哈希核对通过。

### 戈尔贡补测：英文界面（issue #92）· 2027-01-02（Linux 盒子，Steam 离线）

包：4 张底色替身贴图的测试包，Core、Scripts、Texts、UI 与 `ddef197` 一致；`DisplayLanguage en_US`（只改 AppData 的 `AppOptions.txt`，测完改回简中）。高文开小对局，单位、属性、地形由调试端口布置。模块窗口没有用鼠标点开：在窗口自己的 Lua 状态里重跑安装版 `TsoDCE_GorgonModal.lua`（不调用 `Initialize`）后调用它的打开、切换、建造函数。证据在盒子 `_artifacts/civ6/i92-gorgon/keep/t8-*`。

**通过（没有 LOC 键、中文残留、溢出、截断或重叠）：**

- 单位面板名称、扳手按钮提示。
- 模块窗口三张卡片、切换与已装配按钮、规则行；提示「已装配」「没有移动力」「冷却 1 more turn / 3 more turns」「建造次数用完」「需要基建模块」「此格不能建造」；三个模块的预览行。外国城市那一行和超长资源列表是写 `PREVIEW` 属性造出来的，只查版面。
- 115 号工程状态栏：实有 12 座平台，两段文字完整。
- 生产面板的 Gorgon Platform、Project 115: Dawn of the Mortal World 条目与提示文本，金币购买列表；真实完成项目后的通知文本。
- 百科 Gorgon Platform 页（描述、三段历史、属性、造价）和 Rebecca Cecil 页。
- 战斗预览修正文字（读 `SimulateAttackVersus` 结果）：模块 1 对陆军和空军、模块 2 防御、平台攻城 +5、115 舰队 +2 与 +4（两行同名，合计 6）。
- 规则数值：模块 1、2 写 2 格，模块 3 写 1 格；火炮射程只 +1（3）；玻利瓦尔的火炮没有平台能力、射程 2，他的城不能造 115 号工程和平台。
- 53 个戈尔贡与 115 文本键逐个查询无缺键、无中文；`Lua.log` 0 个 Runtime Error。

**不通过：**

1. 115 工程完成后，后勤卡片仍写 "Within 1 tile" 和 "give 75% of their yields"，同一窗口的状态栏写 "Logistics range 2, Farming 100%"，预览行按 100% 计。平台能力提示里也同时有这段和 "Dawn Sky Link" 的 2 格说明。说明文字是固定的。
2. 平台能力提示带着官方观测能力的 "Grants +1 [Range] Range to Siege class units within 1 hex."，与模块说明的 2 tiles 不一致，读起来像另有一份 +1（实际射程只 +1）。复现：选中任一戈尔贡平台，看生命条提示里的能力列表。

**没测：** 鼠标悬停出来的提示框版面（盒子限制模拟输入，提示文字从控件读取）；「只能在自己的回合整备」（窗口在回合结束时关闭）。

测完已关游戏，换回基线包，设置、`HallofFame.sqlite`、`Mods.sqlite`、自动配置按开测前备份还原，本轮自动存档已删，用户目录哈希核对通过。

### 戈尔贡补测汇总（issue #92）· 2027-01-02（Linux 盒子，Steam 离线）

各项细节见上面几节。

| 项目 | 结果 |
|---|---|
| 观测单位阵亡 | 通过 |
| 城邦征召的攻城单位 | 通过，总加成最多 +1 |
| 后勤增产距离、资源空运、重叠去重 | 通过 |
| 后勤增产在岗 +50%、代耕的数值 | **不通过**，少算改良产出 |
| 旧存档、新版存读档、AI 塞西尔 | 通过 |
| 英文界面 | 两处不通过：115 完成后后勤说明仍写 1 格、75%；平台能力提示多一行官方的 "within 1 hex" |

待改的都在 `src/`，不涉及模型和贴图。塞西尔伟人相关的 3 个缺陷见 issue #94 的结论评论。

没测及原因：

- 观测单位被空军或远程打死；火炮以外的征召攻城单位；丢掉宗主地位导致的提前归还：本轮没布置。
- 后勤读数：敌方领土资源、已拥有奢侈品改 +6 金币、真实完成 115 号工程后的读数：本轮没布置，115 用写属性模拟。
- 已完成 115 号工程的旧存档、AI 模块 1 实战结算、更长对局里 AI 是否自己造平台：本轮没布置。
- 联机和热座：盒子只有一个客户端，热座对局不监听调试端口。
- 英文悬停提示框版面：盒子限制模拟输入。"Can only be refitted during its owner's turn."：模块窗在回合结束时关闭，没触发到。
- 重烘后的模型几何、浮动动画、烘焙贴图、科技树图标：要在 Windows 烘焙后看。
