# 白银帝国：待办清单

对应代码提交 `5968de6` 起（v2.0 重构，看板 #38–#44）与本轮 Windows 补全构建。第一部分要在 Windows 做（封面、发布）；第二部分是盒子上还能测或做的。

## 〇、v2.0 重构留给 Windows 的事（已于本轮完成并同步到盒子，待盒子进游戏复验）

已在 Windows 端重跑 `python tools/gen_civ6proj.py`（79 个内容文件，含 `Core/TsoDSE_Ranger.sql`、`Texts/TsoDSE_Text_Ranger.sql`、`Scripts/TsoDSE_Ranger.lua`、`Scripts/TsoDSE_Covenant.lua` 与 19 项游侠新贴图），完整 MSBuild + AssetCooker 构建通过（`ArtDefs` 0 项 `TB_ERROR`，`restore_cooked --check` 0 项待处理），并覆盖同步到盒子 `mods-cooked/TSODSilverEmpire` 和游戏 `Mods/TSODSilverEmpire`。（另：`#35` 石环描边与 `#31` 立绘/前景已在 `1e777c4` 合入，旧草稿分支 `wip/silver-12-02-drafts` 已删除。）

| 项 | 现状与处理 | 卡片 |
|---|---|---|
| 工程与依赖 | **已完成**。已重新生成 `.civ6proj` 并完整构建；`TsoDSE_CivTrait.sql` 改用私有 `MODIFIER_TSOD_SILVER_PLAYER_ADJUST_FEATURE_UNLOCK`（`EFFECT_ADJUST_FEATURE_PREREQ`），已从 `gen_civ6proj.py` 与 `.modinfo` 移除越南与忽必烈包依赖（`A3F42CD4-6C3E-4F5A-BC81-BE29E0C0B87C`）及旧版 `RestoreAncestralGroveArt` 钩子。**待盒子实机看**：先祖林地圣地宿主地标/战略视图、神秘主义提前植树在不装越南包时是否生效 | #39 |
| 林海游侠单位图标、肖像 | **已完成**。已出图并加工 22/32/38/50/80/256 单位图标、`_FOW` 及 38/50/70/95/200/256 肖像，登记进 `TsoDSE_Icons_Content.sql` 与 `TsoDSE_UITextures.xlp`（烘焙入 `TsoDSE_UITextures.blp`），移除弓箭手图标别名；规格已写入 `icon-prompts.md`（㉑ ㉒）。**待盒子实机看** | #40 |
| 林海游侠地图模型 | **已完成（占位）**。已在 `Units.artdef` 登记 `UNIT_TSOD_SILVER_RANGER`（复用官方弓箭手构件占位）。**待盒子实机看** | #40 |
| 林海游侠首次出场历史时刻图 | **已完成**。已出图加工 `MOMENT_UNIT_TSOD_SILVER_RANGER`（模板 10）并在 `TsoDSE_Ranger.sql` 登记 `MomentIllustrations`（`icon-prompts.md` ㉓）。**待盒子实机看** | #40 |
| 静谧花园奇观模型与弹窗 | **已完成（自建 3D 奇观模型 + 战略视图 + 原著语录）**。已由 Blender 5.3 参数化建模并烘焙 2K PBR+AO 图集（`tools/serene_garden_model.py` + `tools/serene_garden_civ6.py`），转制并烘焙 `TSOD_SereneGardenTile`（椭圆浮空舰体花坛+12 株柏树+船首对接舱口）、`TSOD_SereneGardenMovie`（中央六向尖拱白石亭+翡翠金肋穹顶与尖顶）及 `TSOD_SereneGardenStrategic` 战略视图四态精灵，已在 `Buildings.artdef`、`WonderMovie.artdef`、`StrategicView.artdef`、`TSODSilverEmpire.Art.xml` 中替换空中花园占位；`LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_QUOTE` 为原著第 1310 章逐字原句。**待盒子实机看**：奇观地块显示、战略视图与完工影片弹窗 | #43 |
| 静谧花园图标 | **已完成**。沿用 `ICON_BUILDING_TSOD_SILVER_SERENE_GARDEN`；旧项目图标 `ICON_PROJECT_TSOD_SILVER_SETTLE_GARDEN` 暂留包内 | #43 |
| 群星圣殿坠毁特效 | 沿用 `TSOD_SILVER_TEMPLE_CRASH` 特效；**待盒子实机看** 1 格脚本爆炸视觉与“掠夺改良、道路、区域”是否协调 | #42 |

## 一、Windows 上要做的（按顺序）

| 顺序 | 事项 | 现状 | 要做什么 |
|---|---|---|---|
| 0 | 同步 | — | 白银与套件仓库 `git pull` |
| 1 | 工坊封面和文案 | 封面三张已用 `#48` 净边立绘重出至 `art/generated/`：方图 `TSODSilverEmpire_cover_square.jpg`（303 KB，上传器预览用）、横版 `_wide.jpg`（599 KB）、`_banner.jpg`（453 KB）。README / 简介由盒子起草 | 确认封面定稿；README / 简介按系列版式 |
| 2 | 发布 | 未发布 | 盒子复验过后干净检出构建、上传创意工坊。上传前要明确点头 |
| — | 先祖林地、监视塔地图模型 | 官方占位 | 首版保留占位 |

#58：两个隐藏资源的资源类 SQL 改成了 artifact 类（`TsoDSE_Ranger.sql`、`TsoDSE_Compat_Heroes.sql`），下次构建带上即可，没有新增文件；Windows 现装的旧包在交易界面仍会列出这两个资源。

#62（静谧花园 pedia 缺图）：缺的是内部载体建筑 `BUILDING_TSOD_SILVER_GARDEN_RIGHT`（“静谧花园记录”，静谧花园的前置建筑）的图标 `ICON_BUILDING_TSOD_SILVER_GARDEN_RIGHT`，pedia 右栏“要求”里显示“?”；出一套图标并登记，或用 `IconAliases` 借静谧花园图标。详见 issue #62。

#63（自然之神 pedia 图标没摆正）：`ICON_ATLAS_TSOD_SILVER_RELIGION_270` 贴图里线稿比画布中心偏上约 39.5 像素（14.6%），水平居中；把线稿垂直居中重出 270 贴图，其余尺寸不动。详见 issue #63。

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
| 载入旁白（#32、#64） | 语音库 `TsoDSE_Speech.bnk`、`TsoDSEBanks.ini` 和 `UI/TsoDSE_DawnSpeech.lua` 变了（没有新文件），要先在 Windows 重新构建并同步。盒子已用录音核对英文、简体中文、繁体中文三种音频语言与读档的时间轴（原版时代句、停约 1 秒、女皇旁白，两段不重叠，点“开始游戏”后停）；还要用户听一遍音量与听感，并用一种别的音频语言确认只有时代句。`Lua.log` 有 `TsoDSE_DawnSpeech: narration started era=… lang=… event=…` |

圣殿 `45920ee` 构建已通过第三十轮实机复验（[test-log](test-log.md)）：能显示、有贴图、`Renderer.log` 无报错、远程攻击和阵亡动画正常、肖像正常。还没看的：

| 项 | 看什么 |
|---|---|
| 圣殿移动、转向、近战受击 | 移动与转向时舰体不晃、不漂出格子；被近战攻击时的受击动作（清单见 [圣殿交接](handoff-star-temple-modeling.md)） |
| 圣殿战争迷雾图标 | 图集查得到；游戏界面里没有位置看到它，只能在 Windows 的工具里核对 |

### 等决定

| 项 | 内容 |
|---|---|
| AI 白银的文化强度 | 按神难度标准暂不压（Dylan 11-30 16:45）。v2.0 去魅力化后同类局第 101 回合白银文化 210/回合，同局另外两家 109 和 49（test-log 第三十二轮，单局）。等 Dylan 看数据 |
| 正式账本界面 | 账本入口在官方「报告列表」帝国栏（只给白银玩家），点开是账本窗口（先祖林地、监视塔、神圣盟约）；盒子 12-09 实机通过（#60，test-log 第四十四轮）。新增 3 个文件，`.civ6proj` 已重生成，Windows 拉取后 `python tools/gen_civ6proj.py --check` 再构建 |
| AI 白银不种树 | 查过：数据里没有能让 AI 倾向种树的偏好写法，按决定不写 Lua |

### 等 Windows 的东西到了再做

| 项 | 依赖 |
|---|---|
| 订阅版验收 | 第一部分第 2 步 |

### 英雄模式联动（#45 #46 #47，盒子第四十一轮已目测美术；剩下的见下）

- **工程重建与同步（已完成）**：已重跑 `tools/gen_civ6proj.py`（85 个内容文件，含 `Compat/TsoDSE_Compat_Heroes.{sql,lua}`、`Icons/TsoDSE_Icons_Heroes.sql`、`Texts/TsoDSE_Text_Heroes.sql`、`UI/HeroesPopup_TsoDSE.lua` 与路线 X 的 `UI/UnitFlagManager_TsoDSE.lua`，全部挂 `criteria="TsoDSE_HeroesMode"`），完整 MSBuild + AssetCooker 构建通过（`ArtDefs` 0 项 `TB_ERROR`/`BLP_ERROR`/`ASSET_ERROR`，`restore_cooked --check` 0 项待处理），并同步至 `claw` 供最终实机视觉验收。
- **#47 召唤资格（要重新构建）**：只改了已有文件（`Compat/TsoDSE_Compat_Heroes.{sql,lua}`、`Icons/TsoDSE_Icons_Heroes.sql`、`Texts/TsoDSE_Text_Heroes.sql`），不用重跑 `gen_civ6proj`，构建一次把新脚本和数据打进包即可。发包前在 Windows 上开一局白银 + 塞西尔，确认双方开局就有「已发现英雄」。
- **三形态模型（盒子已目测）**：已在 `ArtDefs/Units.artdef` 登记三形态单位模型并烘焙：形态 1 `UNIT_TSOD_SILVER_HERO_SOLDRIN` 使用自定义成员 `TSOD_Hero_Soldrin`（金发假发弓手），形态 2 `UNIT_TSOD_SILVER_SOLDRINA` 复用 `Spy_Medieval_Female`，形态 3 `UNIT_TSOD_SILVER_DELIN` 复用基础版 `WarriorMonk`（光头武僧）。第四十一轮目测：三个模型都加载，形态 2 是兜帽女间谍、形态 3 是拄杖武僧（颜色随文明）。战斗动画没看。
- **三套单位图标/肖像与英雄弹窗（盒子已目测）**：三形态各自的单位图标（22/32/38/50/80/256 及 `_FOW`）与肖像（38/50/70/95/200/256）、伟人/英雄列表图标 `Heroes105_Soldrin` 及英雄发现/退场弹窗横幅 `Heroes_Soldrin` / `Heroes_Soldrin_Expired`（共 65 张新贴图）均已登记进 `Icons/TsoDSE_Icons_Heroes.sql`、`UI/HeroesPopup_TsoDSE.lua` 与 `XLPs/TsoDSE_UITextures.xlp`，并烘焙入 `TsoDSE_UITextures.blp`（移除全部占位别名）。第四十一轮目测：单位面板三套肖像、旗帜图标、「已发现英雄」弹窗横幅都对；退场弹窗横幅和英雄列表图标没看到。
- **双遗物图标（《绝笔》已目测）**：《精制金发假发》（`ICON_GREATWORK_HERO_SYMBOL_TSOD_SILVER_SOLDRIN`）与《高文·塞西尔绝笔》（`ICON_GREATWORK_HERO_EPIC_TSOD_SILVER_SOLDRIN`）的 45/64/256 及 `_FOW_256` 图标已制作并登记进 `TsoDSE_Icons_Heroes.sql` 与 `TsoDSE_UITextures.xlp`。第四十一轮：《高文·塞西尔绝笔》在巨作界面显示正常；《精制金发假发》要挖遗址才出现，还没看到。

### 第四十二轮之后 Windows 美术与 #50 收口（2026-12-08 已完成构建并待盒子实机看）

| 项 | 内容 |
|---|---|
| 古代制造站（#50） | 已改为「古代制造站 / Ancient Fabricator」、`TECH_MASONRY` 砌砖解锁、显式 GS 伐木场数值、补批量生产尤里卡兼容、建造者面板替代原版伐木场；双时代官方拼装模型 `TSOD_Fabricator_Ancient` / `TSOD_Fabricator_Modern`（`TSOD_Fabricator.xlp` + `Landmarks.artdef` + `Improvements.artdef`，保留树林/雨林）；专属改良图标 `ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_{38,50,80,256}` 已更新为贴合拼装模型造型的第二版（白石凯旋门 + 双拱形温室 + 淡蓝晶球 + 四角立柱），历史时刻图已补齐 |
| 索尔德林专用按钮图标（#54） | 已制作并登记 6 枚专用动作图标（三形态切换 + 风之祝福/酒馆套话/冬日冷风），`UI/TsoDSE_Actions.lua` 随形态与目标动态切换 |
| 贝尔塞提娅立绘抠图与头像居中（#48 #49） | `tools/portrait_recut.py` 清理发梢与发缝暗斑；`tools/make_art.py` 调整 `ICON_HEAD = (412, -19, 760, 329)` 使头部居中进圆框，重出全部立绘与头像贴图 |
| 先祖林地白色圣地配色（#51） | `tools/make_art.py district` 按官方圣地冷白银配色重出 7 档常规及 `_FOW` 贴图；核对 `District.sql`/`Districts.artdef` 零保护区绿色残留 |
| 自然之神星座线稿与缩小（#55） | `tools/make_art.py religion` 保持 22/50 实心白剪影，100/270 改为细线星座+顶点光点+四角星芒并缩小上移避让标题字 |

### 盒子做不了

- 多人联机和同步：要两台机器、两个 Steam 账号（盒子和 Windows 现在是同一账号，不能同时开）。
