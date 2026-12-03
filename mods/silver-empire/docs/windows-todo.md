# 白银帝国：待办清单

对应代码提交 `5968de6`（v2.0 重构，看板 #38–#44）。第一部分要在 Windows 做（出图、发布）；第二部分是盒子上还能测或做的。

## 〇、v2.0 重构留给 Windows 的事（盒子不做美术，也不重新生成包）

先拉主分支，再 `python tools/gen_civ6proj.py` 重新生成工程（新增文件已按约定登记：`Core/TsoDSE_Ranger.sql`、`Texts/TsoDSE_Text_Ranger.sql`、`Scripts/TsoDSE_Ranger.lua`、`Scripts/TsoDSE_Covenant.lua`），构建后拷到盒子 `mods-cooked` 和游戏 `Mods`。盒子上的试验包是 12-02 的 45920ee 包加本轮源码文件拼出来的，没有 Windows 构建验证过。

| 项 | 要做什么 | 卡片 |
|---|---|---|
| 工程与依赖 | 重新生成工程；`Districts.artdef` 里先祖林地的宿主已从保护区（越南包）改到圣地（`DISTRICT_HOLY_SITE`、`HolySite`、`HolySite_Pillaged`、`HolySite_UnderConstruction`）：构建后看地标、战略视图是否正常；确认文明能力里 `MODIFIER_PLAYER_ADJUST_FEATURE_UNLOCK`（神秘主义提前植树）是否还要求越南与忽必烈包，不要就去掉这条依赖 | #39 |
| 林海游侠单位图标、肖像 | 现在借官方弓箭手图标（`ICON_UNIT_TSOD_SILVER_RANGER` 别名到 `ICON_UNIT_ARCHER`）。要出 22/32/38/50/80/256 图标和肖像、`_FOW`；出图规格写进 `icon-prompts.md`；原著称呼“高阶游侠” | #40 |
| 林海游侠地图模型 | 现在没有专属模型（`Units.artdef` 没有登记）。可以先用官方弓箭手或游侠的构件登记 `UnitArtDef`，再按需做专属模型；游侠是弓箭手加侦察兵的混合体，银发在受伤时的外观可以后做 | #40 |
| 林海游侠首次出场历史时刻图 | 没有登记 `MomentIllustrations`，用默认页；要图的话补 `MOMENT_UNIT_TSOD_SILVER_RANGER` | #40 |
| 静谧花园奇观模型与弹窗 | 现在是真奇观（`BUILDING_TSOD_SILVER_SERENE_GARDEN`）但没有地图模型和完工影片：`Landmarks.artdef` 和 `WonderMovie.artdef` 要登记；原型可复用官方园林或奇观构件，再按需做专属模型。奇观语录 `LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_QUOTE` 是原创句子，要不要换成原著原句由 Dylan 定 | #43 |
| 静谧花园图标 | 沿用 `ICON_BUILDING_TSOD_SILVER_SERENE_GARDEN`；原有项目图标 `ICON_PROJECT_TSOD_SILVER_SETTLE_GARDEN` 不再有引用，可以保留在包里，也可以删 | #43 |
| 群星圣殿坠毁特效 | 脚本里仍然用 `TSOD_SILVER_TEMPLE_CRASH` 特效；确认爆炸范围 1 格的视觉和新的“掠夺改良、道路、区域”一致 | #42 |

## 一、Windows 上要做的（按顺序）

| 顺序 | 事项 | 现状 | 要做什么 |
|---|---|---|---|
| 0 | 同步 | — | 白银与套件仓库 `git pull` |
| 1 | 工坊封面和文案 | 封面三张在 `art/generated/`：方图 `TSODSilverEmpire_cover_square.jpg`（上传器预览用）、横版 `_wide.jpg`、`_banner.jpg`，未定。README / 简介由盒子起草 | 看封面定稿；README / 简介按系列版式 |
| 2 | 发布 | 未发布 | 盒子复验过后干净检出构建、上传创意工坊。上传前要明确点头 |
| — | 先祖林地、监视塔地图模型 | 官方占位 | 首版保留占位 |

石环的 6 张 `_FOW` 贴图在 `TsoDSE_UITextures.xlp` 和 `src/Textures/` 里保留，没有图标引用。⑪ 派生的宗教透镜和战略视图符号首版可不做。

## 二、盒子上还能测或做的

### 现在就能做

`1e777c4` 与 `87cfa2e` 构建（[test-log](test-log.md)）只做了离线检查，要进游戏看：

| 项 | 看什么 |
|---|---|
| 开局设置立绘（#30） | “选择文明”列表左侧的女皇立绘：躯干居中，没有被切掉的脸或手 |
| 载入画面前景（#31） | 头发左侧不再有竖直切边，裙摆完整；人物不压住左侧文字横幅的字 |
| 领袖头像（#29） | 选文明列表、顶栏、外交界面的小头像：脸在圆框正中 |
| 外交立绘三态（#31） | 平静、微笑、愤怒：头发边缘没有暗边或灰晕，脸部没有接缝 |
| 石环图标描边（#35） | 生产列表、百科、奇观完工弹窗里的图标有深色描边，小尺寸也看得见 |
| 载入旁白（#32） | 以贝尔塞提娅开新局和读档：`Lua.log` 有 `TsoDSE_DawnSpeech: narration started`，且在进入游戏之前；点“开始游戏”后旁白停。有没有声音、音量是否与原版相近要用户听（英文与简体中文音频语言各一次） |

圣殿 `45920ee` 构建已通过第三十轮实机复验（[test-log](test-log.md)）：能显示、有贴图、`Renderer.log` 无报错、远程攻击和阵亡动画正常、肖像正常。还没看的：

| 项 | 看什么 |
|---|---|
| 圣殿移动、转向、近战受击 | 移动与转向时舰体不晃、不漂出格子；被近战攻击时的受击动作（清单见 [圣殿交接](handoff-star-temple-modeling.md)） |
| 圣殿战争迷雾图标 | 图集查得到；游戏界面里没有位置看到它，只能在 Windows 的工具里核对 |

### 等决定

| 项 | 内容 |
|---|---|
| AI 白银的文化强度 | 按神难度标准暂不压（Dylan 11-30 16:45）。v2.0 去魅力化后同类局第 101 回合白银文化 210/回合，同局另外两家 109 和 49（test-log 第三十二轮，单局）。等 Dylan 看数据 |
| 正式账本界面 | 账本按钮和面板已删，数值只写日志。Dylan 自己玩过后再定要不要做 |
| AI 白银不种树 | 查过：数据里没有能让 AI 倾向种树的偏好写法，按决定不写 Lua |

### 等 Windows 的东西到了再做

| 项 | 依赖 |
|---|---|
| 订阅版验收 | 第一部分第 2 步 |

### 盒子做不了

- 多人联机和同步：要两台机器、两个 Steam 账号（盒子和 Windows 现在是同一账号，不能同时开）。
