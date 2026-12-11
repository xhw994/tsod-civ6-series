# 实机测试记录

每轮进游戏测试后由统筹方（设计会话）补一条，写清：哪个构建、测了什么、结果、证据（Lua.log 原文行）、据此做的改动。
用户只管测和反馈，记录由我们维护；以后遇到「以前是不是生效过」这类问题，先查这里和 git 历史，不问用户。

日志位置：`%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VI\Logs\Lua.log`（每次启动游戏覆盖，测完要及时读）。

---

## 用户已定的规则与决定（按时间）

| 日期 | 决定 |
|---|---|
| 10-19 | 领袖能力只有一个名字「凡人的韧性」，不用子名称（何不用之、黄昏宫殿只能作百科里的原作地名 / 概念）。 |
| 10-19 | 效果文本不用第二人称，不写介绍性文字（介绍放百科）。 |
| 10-21 | 湮灭之创使用后不加外交惩罚（只保留原生核武自带的外交后果）。 |
| 10-21 | 每个包本地提交，不推送；推送等用户说。 |
| 10-21 | 编队规则：军团（2 个合成）只有战场再生；军队（3 个合成）有湮灭之创和战场再生；库存 = 军队数；军团不能放。 |
| 10-21 | 删除 F6：别的单位发射别的武器，不让战斗法师代死（轰炸机本来就没有湮灭之创按钮）。 |
| 10-21 | 删除梦境之城联动里的「法师塔城市宜居度 +1」。 |
| 10-21 | 黑暗时代的「各 2 个」要做到，不能写成未生效。 |
| 10-23 | 美术用 `images/` 的设定图：国徽照「提丰地图和国徽」横幅上的四分盾与互换色皇冠。 |
| 10-23 | `images/法师塔.jpg` 是塞西尔的法师塔：外交背景不用它；法师塔历史时刻用户同意截取塔身借用。领袖头像以头部居中、不加红边（其他领袖都没有）。立绘要近身裁切，人物占满画面。 |
| 10-23 | 临时借官方图标的几项（战斗法师图标与肖像、法师塔、燃石酸化工厂、去神圣化）由用户按 `docs/icon-prompts.md` 的提示词去生图，每种一张，我负责缩放与登记。 |
| 10-24 | 用户交来 5 张图，全部采用；法师塔图案偏单薄，按「放大」处理（塔尖伸进六边形顶角），不满意再重做。 |
| 10-24 | 战斗法师单位图标第一版（竖杖顶圆环）在旗帜上像棒棒糖 / 魔法少女变身杖，换设计：横向、带攻击感，方案见 `docs/icon-prompts.md` ①（推荐铁拳握闪电）。其余图标通过。 |
| 10-24 | 邪教徒模型实测全是近战动作，改为：单位条目照投石兵（4 人、远程），成员用审判官的法袍兜帽法杖、文明色，动作沿用审判官本来就用的投石兵远程动作。 |
| 10-24 | 新图标采用「铁拳握闪电」。战斗法师模型原为野蛮人（缺 Units.artdef），改用秘密结社「邪教徒」模型（用户的「邪术士」即此，埃塞俄比亚包），战斗方式照弩手。法师塔原来要建大学才出现炼金术会所模型，改为任何时代、区域一建成就是它。 |
| 10-23 | 罗塞塔外交台词按原著改写（`docs/dialogue-draft.md`），除「被玩家消灭」那句保留原稿外全部采用。 |
| 10-25 | 外交政策卡（WP15）取消；领袖多情绪立绘与外交场景不做；战神教（WP14）现在做；发布文案照塞西尔的三份 README；联机不实测，只做静态检查（随机数、本地玩家、遍历顺序等）。 |
| 10-25 | 忠诚度透镜照塞西尔手写 `.ast` / `.mtl` / 贴图，不用 AssetEditor。 |
| 10-28 | 发布前检查后：去神圣化不加「没有转化」的提示（文明有溢出机制，没必要）；战神教要自己的标志（用户说的「官方」指原作；游戏官方的自定义宗教图标只有 12 个动物），按原作线索写了出图规格 `docs/icon-prompts.md` ⑥，交图前仍借狮子；埃塞俄比亚包是硬依赖，确认；AI 对湮灭之创没有额外倾向（只有官方的 `UNITTYPE_NUCLEAR`），不改。 |
| 10-28 | 文明百科「概念」是玩法介绍，不是 lore（用户在塞西尔实测时定）：撤掉「提丰帝国：人物 / 地点」两组（提交 `b21d417`，删 `Core/TsoDTE_Pedia.sql` 和 `TsoDTE_Text_Pedia.sql` 里概念页的三段；领袖、单位、区域、建筑的历史与外交台词不动）。已 `--clean` 重建部署，未进游戏。 |
| 10-28 | **首次发布**：工坊条目 3829307748（上传后用户订阅）。下载到 `workshop/content/289070/3829307748` 的 71 个文件与本地部署、与 `efbd50e` 重新构建的结果逐字节相同（只有 `.modinfo` 里的构建时间不同）。`<Homepage>` 与 `README.md` 的链接已回填（`6e75cf0`），下次上传生效。 |

---

## 黑暗时代「各 2 个」的来龙去脉（据 git 与日志整理）

| 构建范围 | 实现 | 证据 |
|---|---|---|
| `7909c2f`–`afc6a6f`（10-17 至 10-19） | SQL：普通时代 1+1 与黑暗时代额外 1+1，都是 `MODIFIER_PLAYER_GRANT_RANDOM_*_BOOST_ON_NEW_ERA`（`src/Core/TsoDTE_LeaderTrait.sql`，`git show a37faaa^:src/Core/TsoDTE_LeaderTrait.sql`） | 第一轮实测：普通时代「过两个时代都没给」。当轮有没有进入过黑暗时代，没有记录。 |
| `a37faaa`–`cd5dc44`（10-20 至 10-21） | Lua：`GameEras:HasDarkAge` 判黑暗时代 | 10-21 两次实机 Lua.log 都是 `HasDarkAge callable in Gameplay: false` 与 `[dark age check: HasDarkAge is not available in Gameplay]`，即这段时间的构建只会给 1+1。 |
| `f1e6d60` 起（10-21） | Lua 读玩家属性 `TSOD_TYPHON_DARK_AGE`，由领袖特性上的修正 `TSOD_TYPHON_DARK_AGE_PROBE`（`MODIFIER_PLAYER_ADJUST_PROPERTY` + 官方需求集 `PLAYER_HAS_DARK_AGE`）在黑暗时代写入；读到就补 1+1，每时代一次 | 未实测。要看的日志见 test-plan §12.6。 |

---

## 第一轮（I1，阶段 1 数据）· 约 10-19

- 构建：`afc6a6f` 之前的阶段 1 版本。
- 结果：见 `test-plan-I1.md` 开头「第一轮实测结果」表（法师塔远程需城墙、弹道学远程未涨、新时代 SQL 修正不给、燃石矿山 +2 没生效、议程性别等）。
- 据此改动：`a37faaa`（云端会话）、`8386569`、`f406c4b`。

## 第二轮（阶段 1 复测）· 10-20 晚

- 构建：`78535c0` 前后。
- 用户反馈：「测试都没问题了」，另改领袖能力文本两处（`78535c0`）。
- 缺口：这一轮具体测了哪些项、有没有进入黑暗时代，当时**没有记录**。

## 阶段 2 第一轮 · 10-21 下午（读旧存档）

- 构建：`6490b6f`（WP13、WP16、WP17、WP18）。读的是 WP16 / WP18 之前的存档。
- 结果：
  - 三个合成的军队有回血、能发湮灭之创，但发完不死；军团和军队各给了一发，能发两次。
  - 去神圣化项目看不到；高文对罗塞塔的态度修正看不到（读旧存档，特性修正不会补挂）。
  - 进入新时代的尤里卡、鼓舞没有任何提示。
- Lua.log 证据：`Battle mage reconcile: player 0 stock 0 -> 1`、`1 -> 2`（施放后又 `1 -> 2`）；没有任何施放开始的日志；`[dark age check: HasDarkAge is not available in Gameplay]`。
- 据此：第二批改动 `9f33c92`–`cd5dc44`（统筹会话）。

## 阶段 2 第二轮 · 10-21 傍晚（新开局）

- 构建：`cd5dc44`。
- 结果：
  1. 湮灭之创每回合都补；2. 军队施放后没死；3. 通知都不出现；4. 击杀通知用了已否定的名字「何不用之」；5. 文档把黑暗时代写成未生效。
- Lua.log 证据（17:59）：只有 `strike end: player 0 unit 262147 still in list=true killed again=0` 与随后的 `stock 0 -> 1`，**没有任何 `strike:` 开头的行**——Gameplay 收不到 `UnitOperationStarted`，杀单位的代码从没执行；`UnitOperationDeactivated` 能收到，且此时库存已被引擎扣成 0。
- 据此：整批回滚 `f6fdd60`，重做 `5193d7a`、`9932d31`–`a391c2a`（设计会话）：
  - 阵亡改在 `UnitOperationDeactivated` 里做（判据：军队状态的战斗法师 + 库存少于军队数），施放过的单位标 `TSOD_TYPHON_SCAR_SPENT`，不再补弹；
  - 通知改用官方剧本的 `NotificationTypes.USER_DEFINED_1..5`；
  - 黑暗时代改用属性探测（见上表）；
  - 通知摘要统一用「凡人的韧性」。

## 阶段 2 第三轮 · 10-22（用户玩塞西尔，罗塞塔是 AI 玩家 1）

- 构建：`a391c2a`。
- 用户反馈：
  1. 神权理事会的目标下拉框列的是地貌（截图：「雨林」），选不了宗教，游戏崩溃。
  2. 玩塞西尔时，市政「大众传媒」的解锁图标里也显示「去神圣化」项目（悬停说明完整）；但塞西尔确实造不了。只对了一半。
  3. 希望罗塞塔作为对手时多用原著台词，要一份前后对照表。
  - 本轮没有测战斗法师施放、黑暗时代。
- Lua.log 证据（10-22 23:28）：
  - `Battle mage module initialized (notification types -1636606976, 125439418, 1887255852)`：USER_DEFINED 类型取到了。
  - `Runtime Error: bad argument #1 to 'tostring' (value expected)` 于 `TsoDTE_LeaderTrait.lua:489`（`InitTsoDTELeaderTrait` 里加载时那行诊断打印）：`GetProperty` 读不到属性时返回的是「无值」而不是 nil，直接塞给 `tostring()` 会报错。事件注册在它之前，所以功能仍在跑：`New era boost: player 1 entered ERA_CLASSICAL, boosted TECH_CELESTIAL_NAVIGATION, CIVIC_DEFENSIVE_TACTICS`（AI 罗塞塔进入古典时代，1+1 生效）。LuaJIT 桩里 GetProperty 返回显式 nil，所以没测出来。
  - 没有本 mod 的数据库错误。

## 阶段 2 第四轮 · 待测

- 构建：本轮修复后的构建（下面这次提交）。必须新开局。
- 本轮改动：
  - 神权理事会：目标列表改由 `Scripts/TsoDTE_Congress.lua` 的 `WC_Validate_TsoDTE_TheocraticCouncil` 提供（已创立宗教）；没有宗教时不进候选。原因见 `Core/TsoDTE_Congress.sql` 文件头。
  - 去神圣化：去掉 `PrereqCivic`，「大众传媒」改为解锁修正的需求，非提丰的市政树不再显示。
  - 领袖能力加载时那行诊断打印的 `tostring` 崩溃修好；LuaJIT 桩改成 GetProperty 读不到时返回「无值」，以后能抓到同类问题。
- 要看：test-plan §12.0–§12.3、§12.6，以及美术第一批 §12.7（10-23 加入：国徽、领袖图标、立绘、背景、历史时刻；特色单位 / 区域 / 建筑 / 项目暂借官方图标）。
- 结果：用户这一轮反馈的都是美术（见下一节）；§12.0–§12.3、§12.6 的功能项没有回报结果，仍算待测，并入第五轮。

## 美术与模型 · 10-23 至 10-24（实机看图）

- 10-23，`0cd5295`：领袖头像没以头部居中；`images/法师塔.jpg` 是塞西尔的塔。→ `5f91a1d`。
- 10-23，`5f91a1d`：立绘要切得更近身；领袖图标去掉红边；法师塔历史时刻可借塞西尔的塔身。→ `db21603`。
- 10-24，`5e7098a`（用户交的 5 张图）：都可以，法师塔图案偏单薄（按放大处理）。游戏内看：其余图标没问题，战斗法师图标在旗帜上像棒棒糖 / 变身杖，要换设计；战斗法师模型是野蛮人（缺 `Units.artdef`）；法师塔要建大学才出现炼金术会所模型。→ `bf45157`（铁拳握闪电图标、邪教徒模型、塔从一开始就有）。
- 10-24，`bf45157`：邪教徒模型全是近战动作。→ `6cb7e85`（审判官法袍 + 投石兵远程动作）。
- 10-24，`6cb7e85`：**战斗法师模型通过**——攻击是雷击特效，用户满意。新图标、法师塔开局模型这次没单独说，仍列在第五轮里看。

## 阶段 2 第五轮 · 待测

- 构建：本次提交（燃石酸化工厂模型、文化外观）。必须新开局（特性修正只在开局挂上）。
- 本轮改动：
  - 燃石酸化工厂原来在工业区里没有模型：补 `ArtDefs/Buildings.artdef` 与 `Landmarks.artdef` 的工业区条目，照官方日本电子工厂（同样替换工厂）的做法登记，模型用标准工厂 `DIS_PRD_Factory`。由 `tools/make_building_artdef.py` 生成。
  - 原来没有 `Civilizations.artdef` / `Cultures.artdef`，提丰没有城市建筑风格、单位外观文化和文明音频条目。现照德国登记：城市风格 `AncientEarth`、`ModernGlass`，单位外观 `European`，音频 `Germany`。由 `tools/make_culture_artdef.py` 生成。
  - 构建后 7 个 artdef 都没有 `TB_ERROR`、没有被清空的引用；`validate_mod` 0 错误。
- 要看：test-plan §12.9（本轮新增），以及第四轮未回报的 §12.0–§12.3、§12.6、§12.8 里的新图标与法师塔开局模型。

## 联机静态检查 · 10-25（不实测）

- 安全：没有 `math.random` / `os.time` / `os.clock`；没有 `Game.GetLocalPlayer` 和 `ExposedMembers`；UI 脚本只读不写；`pairs` 不决定状态；`IsHuman` 只管通知；领袖能力挑科技 / 市政用回合、玩家、时代算出的整数下标，各端一致。
- 已修：战斗法师回血挂在 `Events.PlayerTurnActivated` 上，读档或重连时同一回合会再触发，多回 10 血（单机也能读档刷血）。改为每个编队按回合记一笔（单位属性 `TSOD_TYPHON_REGEN_TURN`），桩测试加了同回合重复触发的用例。
- 未验证（只有联机才看得出，暂不改）：状态改动挂在 `Events.*` 上（`PlayerTurnActivated`、`UnitKilledInCombat`、`UnitFormCorps` / `UnitFormArmy`、`UnitOperationDeactivated`、`CityProjectCompleted`），官方 Gameplay 脚本只用 `GameEvents.*`。若其中某个只在本机派发，联机会不同步。可行的改法：`GameEvents.PlayerTurnStarted`、`GameEvents.OnCombatOccurred`（击杀）；编队与施放没有对应的 GameEvents。

## 忠诚度透镜与注释清理 · 10-25（待测）

- 忠诚度透镜：照塞西尔手写 `Assets/*.ast`、`Materials/*.mtl`、`ArtDefs/Overlay.artdef`、`XLPs/TsoDTE_UILensAsset.xlp`；贴图由 `tools/make_loyalty_overlay.py` 从国徽生成（512 白色国徽加暗色光晕、128 白色国徽）。
- 注释清理：41 个文件只动注释（逐文件去注释比对一致），值得留的设计依据移到 `docs/notes.md`；桩测试 41 → 42 全过。
- 要看：test-plan §12.11。

## WP14 战神教 · 10-25（待测）

- 构建：分支 `war-god-religion-1aa74f` 已合进 `main`（与忠诚度透镜合并：两份 `Overlay.artdef` 取并集），合并后构建并部署到 Mods 目录；9 个 artdef 无 `TB_ERROR`、无被清空的引用，`validate_mod` 0 错误，桩测试 42 全过。必须新开局（开局选项只在开局时读）。
- 本轮新增：可选宗教「战神教」`RELIGION_TSOD_WAR_GOD`，开局选项「启用战神教」（高级设置，默认开）；宗教色铁灰；百科 4 段。图标、透镜、历史时刻暂借官方「自定义宗教 4」的狮子，美术提示词见 `docs/icon-prompts.md` ⑥⑦。
- 静态与构建（都过）：
  - `db_load_test`：语句错误 0，新增外键违例 0（跳过塞西尔联动动作：前缀 `TSOD` 会连塞西尔 mod 自己的行一起清掉，造成 1 条与本轮无关的假违例）。宗教、时刻插图入库，`FavoredReligions` 里没有它。
  - 配置库、本地化库（游戏缓存副本）、图标库、颜色库（用游戏自带的建表 SQL 新建）：开局参数、14 行文本、图标别名、宗教色都写入成功，外键干净。
  - `loc_audit` 通过（中英各 237 个 tag）；`lua_lint` 0 错误；WP14 的 SQL 全部能转成 XML；`modifier_lint` 0 错误；`validate_mod` 0 错误。
  - 构建：`TsoDTE_UILensReligion`、`TsoDTE_StrategicViewReligion` 两个包都烘焙出 BLP，透镜贴图进了 `SHARED_DATA`（与塞西尔的忠诚度透镜相同）；9 个 artdef 没有 `TB_ERROR`，源文件与产物的引用逐个比对 0 处被改。
  - 发现：输出目录路径太长（超过 260 字符）时，cooker 不报错但大部分 BLP 和 `.dep` 都不生成，`build_mod.py` 照样报成功。第一次构建到临时目录就是这样，改到短路径后正常。
- 要看：test-plan §12.10（开关开、关各一局；需实证 R1–R4）。
- 10-28 核对：分支 `war-god-religion-1aa74f` 已全部进 `main`（`ada3b33`，加一条只有文档的收尾合并）；重建与已部署的版本逐文件一致，`db_load_test` 0 错 0 外键，9 个 artdef 无 `TB_ERROR`。开局开关已在 `7494cdb` 去掉（上面「开局选项」一句已过时），百科现为 5 段。**仍未实测。**

## 历史时刻改成官方样式、忠诚度压力图标缩到官方大小 · 10-27（待测）

- 用户在时间线卡片里的对比图上选的：历史时刻用「墨线速写」（四个方案：不改 / 单色印相 / 墨线速写 / 保留原色）；压力图标的徽记缩到 44 px。
- 依据：
  - 官方 288 张 456×332 的 `Moment*.dds`：不透明处亮度约 53–196，深棕到暖黄单色，四边渐隐成透明；画风是墨线稿。直接调成单色时，燃石酸化工厂的雨夜和战斗法师（玛蒂尔达）会糊成一团深棕，所以先转成铅笔 / 墨线速写再上色。
  - 边缘：把 25 个历史时刻 PS 模板逐个和官方的平均透明度比，挑最接近的 6 个，每张时刻用一个：法师塔 12、燃石酸化工厂 15、战斗法师 6（塞西尔用 11、13、7）。
  - 官方 85 张 `Loyalty_Pressure_*.dds`：徽记长边中位数 43 px（36–54）；提丰原来 76 px。
- 改动（提交 `f87250c`）：
  - `tools/make_art.py`：三张时刻裁切不变，加上速写、色带与模板边。模板在技能目录 `civ6-modding/assets/templates/moment/`（不入库），工具从那里读。
  - `tools/make_loyalty_overlay.py`：`PRESSURE_EMBLEM = 44`（原来 76）；Overlay 512 不变。
- 重跑：其余贴图和 XLP 逐字节不变；变的只有 3 张时刻和压力图标。出的图与用户看过的预览逐像素相同。
- 构建：`f87250c`，`--clean` 重建部署；5 个 BLP 都重新烘焙，artdef 没有 `TB_ERROR`。

### 要看

1. 时间线（历史时刻）：建法师塔、燃石酸化工厂、训练战斗法师时的插图是棕黄色线稿，四边渐隐，和官方的几张摆在一起不突兀。
2. 忠诚度透镜（test-plan §12.11 第 1 条）：压力箭头上的白色小国徽比以前小，和其他文明的差不多大。若在地图上小得看不清，告诉我。

## 战神教自己的美术 · 10-28（待测）

- 用户按 `docs/icon-prompts.md` ⑥ 方案 A 出了标志（空盔与铁灰圣火），按 ⑦ 出了历史时刻（提锤巨人剪影），都放在素材库 `模组/提丰帝国/图标源图/`。
- `tools/make_religion_art.py --icons`：宗教图标 22 / 50 / 100 实心、270 细线；3D 透镜 512（细线加光晕）、压力箭头与 2D 战略视图 128（实心）；历史时刻 166×122 棕色印章。巨人剪影在默认 80 px 框里糊，印章里的人物改为 116 px（只对专门的时刻图；没有时刻图时仍用标志、80 px）。
- 注册从官方狮子换成自己的：`Icons/TsoDTE_Icons_Religion.sql` 用图集 `ICON_ATLAS_TSOD_TYPHON_RELIGION`，时刻插图用 `MOMENT_RELIGION_TSOD_WAR_GOD`。
- 构建：artdef 无 `TB_ERROR`，`db_load_test` 0 错 0 外键，`validate_mod` 0 错，桩测试 45 全过。
- 要看：test-plan §13 第 4 步。

## 载入旁白 · 10-28（待测）

- 用户反馈：罗塞塔载入时没有官方通用旁白（塞西尔有）。
- 原因：`Core/TsoDTE_Leader.sql` 的 `LoadingInfo` 写了 `PlayDawnOfManAudio = 0`（WP1 时为「不触发官方旁白」而设，标着需实证）；官方 `LoadScreen.lua` 第 351–382 行在这个值为 0 时整段不播。塞西尔是 1，自定义领袖播的是通用旁白。
- 用户决定：整个 mod 不加入语音，删掉语音相关的设置。去掉了这一列（表默认值是 1），载入时照官方默认播通用旁白。
- 其余 `Audio` 条目（`Civilizations.artdef` 的德国音频、区域与建筑的音效）是音乐与音效，不是语音，未动。
- 要看：test-plan §13 第 1b 步。

## 发布前冒烟测试 · 10-28 晚（用户实测，test-plan §13）

- 构建：`f8215ea`（含战神教自己的美术、载入旁白修复）。用了作弊菜单与「[测试] 提丰 · 世界议会快速开会」。
- 用户结论：下面 4 条要改，**其他都没问题**（§13 其余各步通过）。
  1. 战神教图标在宗教选择界面是一块灰色实心，难看。官方这一排都是**细线勾勒加星光点缀**（截图：三角眼、衔尾蛇、面具、蛇杖、树、玫瑰、螺旋、原子……），UI 用宗教色给白色线稿上色。→ 重新出图规格（线稿版）。
  2. 战斗法师造出来和选中时的音效是投石兵的，要换成更强的单位，比如审判官。
  3. 去神圣化的说明去掉开头的前置需求（「需要“法师塔”区域与“大众传媒”市政。」）。
  4. 战神教创立的历史时刻里，巨人印章缩小 15%。
- Lua.log 证据（10-28 19:25）：
  - 神权理事会：`congress pool narrowed to 2 resolution(s), theocratic council true` 后 `Theocratic council: 1 religion target(s) for player 0`，没有崩溃。**崩溃修复确认。**
  - 黑暗时代：`Dark age bonus: player 0 in ERA_CLASSICAL [property 1], boosted TECH_CELESTIAL_NAVIGATION`。**属性探测第一次实测生效**（`TSOD_TYPHON_DARK_AGE_PROBE` 写入、Lua 读到 1）。新时代与黑暗时代两行都只给了科技、没给市政：这局用作弊解锁了大量市政，多半是没有可给的鼓舞了；正常对局再看。
  - 去神圣化：两次完成，信仰值 10252 → 5126 → 2563；读回的研究进度是 `0 -> 0`（期望 +5126）。作弊攒的信仰远超当时科技的花费，科技多半当场完成、进度归零；超出部分按用户说的有溢出机制，不改。
  - 战斗法师：`Battle mage reconcile: player 0 stock 0 -> 1`（组成军队得一发）。这份日志里没有施放、回血、击杀尤里卡的行（Lua.log 每次启动游戏覆盖，用户可能在更早一次启动里测的），按用户结论记为通过。
  - Database.log、Modding.log 没有本 mod 的报错。
- 据此改动（10-28 晚）：
  1. 战神教图标：官方宗教图集 22、50 是实心，100（创立宗教的选择界面）和 270 是细线勾勒加星光；我们的 100 原来是实心，被宗教色染成一块灰。`tools/make_religion_art.py` 改为 100、270 用线稿；线稿源图 `战神教标志-线稿.png` 交来前先用实心头盔自动描边。出图规格见 `docs/icon-prompts.md` ⑥b。
  2. 战斗法师音效：`tools/make_unit_artdef.py` 把单位的 Audio 换成官方审判官的（`XrefName = Inquisitor`），造出与选中时的声音随之改变。**要看**：攻击时还有没有声音（审判官的音效库不一定有远程攻击音）；没有的话退回弩手 `Crossbowmen`。
  3. 去神圣化说明去掉前置需求那一句（中英）。
  4. 战神教历史时刻的巨人印章从 116 px 缩到 99 px（−15%）。

## 战神教图标改成官方线稿样式 · 10-28 晚（待测）

- 用户问星光是不是游戏随机生成的：查官方贴图 `Religion_Custom4.dds` 逐像素看，线条是半亮灰（约 164），线上几处纯白亮点、右上角四角星芒都画在贴图里；游戏用宗教色乘上去。圆框背景里的散点属于界面本身（我们的框里也有）。
- 改动：`tools/make_religion_art.py` 照这个规律给线稿加星光（`constellation()`：灰线、外轮廓八个方向的极点里七个点亮点、东北那个放四角星芒）；线宽调到和官方狮子一样细。100、270 图标和 3D 透镜都用它；有用户线稿 `战神教标志-线稿.png` 时照样加。
- 宗教色从铁灰 118,128,140 调亮成钢灰 170,180,192（用户选的），选择框里上色后与官方金色图标亮度相当。
- 要看：创立宗教的选择框里，战神教是细线头盔加星芒、钢灰色，不再是灰块；地图上的宗教颜色也变亮了。

## 英文专名对齐官方英译本 · 11-24（静态检查，未进游戏）

- 依据：官方英译本 `Sword_of_Dawnbreaker_Ch1-1319.txt`（对照表 `黎明之剑-素材/小说/英文版/译名对照.md`）。只改玩家看得到的英文字符串（Texts SQL、两份 README），标识符、文件名、SQL 注释和 Lua 日志不动；中文不动。
- 人名、地名：Andesha→Andresha、Orandel→Orlandeau、Ordenan→Aldernon、Winterwolf Keep→Winterwolf Fortress、Tarenkins→Talenkins、Tassos Isle→Tasos Island、Port Mobius→Mobius Port；公民与城名里 Hadiren→Hadrian、Hemil→Hemir、Bomel→Bomai、Clermont→Clement、Morglock→Mogrolok、Gina→Jinna、Dulur→Dule、Bertomund→Betromond、Morey→Mori。
- 郡：原文一律 County（仅滨海郡写作 Coastal Shire），所以 Shire 改 County，Enkihawk→Enqihok、Dusson→Du Song、Duvosson→Duwoson、Angray→Anglais、Butterfield→Batfield。原文没出现的郡名（黑山、金沙、哈玛尔、兰尼亚、西斯、沙夫伦德、南海、图兰、维托）保留原拼写，只换 County。
- 城名里原文有对应的：Holmark→Hall Mak（21 处）、Dart→Darte（8）、Cornelian→Connellian（3）、Pinewood Town→Pine Forest Town、Platinphis→Platinum Feis、Colmanroni→Colemanrony（原文另有 Kellman Ronnie 两处）。其余城名原文里没有，保留。
- 词汇：Burnstone Acidification Works→Pyrostone Acid Plant（7 处，Pyrostone 33 处）；Dust of Plenty→Fertility Dust（7）；grey crystal→Ash Crystal；Annihilation Scar→Annihilation Seed（25）；Theocratic Council→Authority Council（118）；Eye of God→Eye of the God（60）；Twilight Palace→Dusk Palace；Black Iron Throne→Iron Throne；Church of the God of War→War God Church，God of War→War God（561 对 86）；Kel→Kehr（22）；Avenue of Cheers→Pathway of Cheering；House of Augustus→Augustus Clan（98）；Imperial Artificers' Guild→Imperial Construction Association（24）；Obsidian Guard→Obsidian Imperial Guard；Winter God-Hunt→God Hunt Campaign；legion-class→legion-level（17）；Your Imperial Majesty→Your Majesty；Empire of the Extraordinary→Empire of Transcendents；magitech→magic-guided。
- 取舍：战斗法师 Combat Mage 25 处、Battle Mage 7 处（集中在第 901–1100 章），取多数。去神圣化原文 De-sanctification 3 处（第 1085 章正是提丰这一政策）、Deconsecration 1 处（第 498 章，指圣光教会），取 De-sanctification。保留 Typhonian（原文用过 1 次）、Cecilians（3 次）。「Rosetta the Great」「scholar advisors」原文没有对应写法，保留。
- 构建：`build_mod.py` 构建成功；`validate_mod` 0 错，`loc_audit` 通过（中英各 200 个 tag），`modifier_lint` 0 错，`lua_lint` 0 错，LuaJIT 桩测试 45 通过。
- `db_load_test`：语句错误 8、外键违例 3，改名前后输出逐字相同（游戏缓存库里只有本体规则集的表，缺 `MomentIllustrations` 等风云变幻的表），与本轮无关。
- 中文「冬日猎神」改回原著写法「冬堡猎神」（原著没有「冬日猎神」；第 1101 章写作「冬堡猎神之类的事件」），涉及两个 Texts 文件与 docs；英文仍是 God Hunt Campaign。

## 版本 2 上传前准备 · 11-24（静态检查，未进游戏）

- `build_mod.py ... --clean` 构建并部署到 `Mods\TSODTyphonEmpire\`（71 个文件，73 MB），`.modinfo` 里 `version="2"`、`<Homepage>` 已填；部署目录里没有 `.psd`、`.civ6proj`、压缩包、日志、`.md`、`.py`。
- `validate_mod` 0 错 0 提示，`loc_audit` 通过（中英各 200 个 tag），`modifier_lint` 0 错，`lua_lint` 0 错，LuaJIT 桩测试 45 通过。`db_load_test` 语句错误 8、外键违例 3，与改名前相同（缓存库只有本体规则集的表）。
- `README_EN.md` 5789 字符，小于工坊的 8000 限制；非 ASCII 只有 `↑` 与「远瞳」，工坊简介到网页端整段粘贴。
- 预览图：`art/generated/TSODTyphonEmpire_cover.jpg`，1024×1024，264 KB，上传器里要手动选。
- 更新说明（上传器里填纯 ASCII）：`Version 2. Misc text and art updates.`；网页端中文：杂项文本与图片更新。

## 载入语音（issue #67）· 12-10（Windows，用户试听通过）

- 做法照白银（套件卡 `domains/audio/cases/dawn-narration-after-era.md`）：`LoadingInfo.PlayDawnOfManAudio` 为 0；`UI/TsoDTE_DawnSpeech` 在载入时放原版时代句，停约 1 秒后放罗塞塔的语音，点“开始游戏”时停。语音库由套件 `quote_bank.py --spec tools/dawn_speech_bank.json --out src` 生成到 `src/Platforms/{Windows,MacOS}/Audio/`（`TsoDTE_Speech.bnk`，事件 `Play_TSOD_TYPHON_DAWN_SPEECH`）。
- 语音念载入画面介绍词。ElevenLabs Eleven v4，稳定度 0.85、相似度 0.75：中文 Adrian - Chinese Mandarin Narration，27.7 秒；英文 Darren - Clean, Natural and Engaging，29.7 秒；各取第 1 条。只调增益到中文 -32.2、英文 -30.4 LUFS，母带在 `SourceAudio/`。其余音频语言只放时代句。
- 离线检查：临时目录构建通过，`validate_mod`、`loc_audit`、`modifier_lint`、`lua_lint` 0 错；桩测试 `dawn_speech_tests` 60/60，原有桩测试照过；数据库加载测试结果与改动前一致。
- 实机：用户用罗塞塔开局试听认可。`Lua.log`：`TsoDTE_DawnSpeech: narration started era=ANCIENT lang=Chinese(Taiwan) event=Play_TSOD_TYPHON_DAWN_SPEECH_CHINESE_TAIWAN_ANCIENT`，没有 Lua 报错。
- 没进游戏听过：英文音频语言。
