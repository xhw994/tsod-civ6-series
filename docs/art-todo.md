# 出图待办：塔尔隆德与塞西尔

这里列两个 mod 要重绘的图、改用官方图标的图和素材体积。每张图的规格与提示词在 [`mods/talronde-empire/docs/icon-prompts.md`](../mods/talronde-empire/docs/icon-prompts.md)。

- **谁画**：Antigravity CLI（`agy`），模型 `gemini-helium-high`，用它的 `image-generator` 子代理（Nano Banana）逐张生成，不用代码绘图替代。每张图单独跑一个进程。出图有自己的额度，一轮约 8–10 张，用完报 429 并写明多久后重置（约 5 小时一轮），`agy usage` 里看不出来；等它重置再发下一批。
- **谁加工**：验收后的源图放进 `library/模组/塔尔隆德帝国/图标源图/`，跑 `python -X utf8 mods/talronde-empire/tools/bake_icons.py <文件名里的字>` 出贴图，再跑 `mods/talronde-empire/tools/setup_talronde_art.py` 更新登记。
- **状态**：`待画` → `待验收` → `已进包`；`已画，暂不进包` 指玩法数据或烘焙还没做。

## 1. 要重绘的图（20 张，都是塔尔隆德）

### 第一批

| # | 源图 | 用在哪 | 状态 |
|---|---|---|---|
| 1 | 秘银宝库历史时刻 | 首建秘银宝库 | 已进包 |
| 2 | 极限竞技场历史时刻 | 首建极限竞技场 | 已进包 |
| 3 | 纯血巨龙历史时刻 | 首次获得纯血巨龙 | 已进包 |
| 4 | 成年礼开始历史时刻 | 成年礼开始 | 已进包 |
| 5 | 成年礼结束历史时刻 | 成年礼结束 | 已进包 |
| 6 | 秘银龙使单位肖像 | 单位面板、战斗预览 | 已进包 |
| 7 | 秘银龙使单位图标 | 单位旗帜，最小 22 px | 已进包 |

### 第二批

| # | 源图 | 用在哪 | 状态 |
|---|---|---|---|
| 8 | 纯血巨龙单位图标 | 单位旗帜；错乱之龙三阶段与蓝龙梅丽塔共用 | 已进包 |
| 9 | 元素畸变单位图标 | 单位旗帜 | 已进包 |
| 10 | 元素畸变单位肖像 | 战斗预览里的敌方肖像 | 已进包 |
| 11 | 成年礼项目 | 城市生产列表、项目完成提示 | 已进包 |
| 12 | 人龙切换按钮 | 单位面板，38 px | 已进包 |
| 13 | 蛋认领按钮 | 单位面板，38 px | 已进包 |
| 14 | 秘银宝库区域图案 | 区域图标，六边形底由脚本画 | 已进包；要重画（22 px 下龙头糊成一团，只剩外圈可认） |

### 第三批

| # | 源图 | 用在哪 | 等哪个任务 | 状态 |
|---|---|---|---|---|
| 15 | 梅丽塔单位肖像 | 英雄面板 | #80 | 已画，暂不进包 |
| 16 | 蓝龙梅丽塔肖像 | 英雄面板 | #80 | 已画，暂不进包 |
| 17 | 梅丽塔单位图标 | 单位旗帜 | #80 | 已画，暂不进包 |
| 18 | 第三颗辅助心脏 | 巨作（遗物） | #80 | 已画，暂不进包 |
| 19 | 恶龙与骑士 | 巨作（遗物） | #80 | 已画，暂不进包 |
| 20 | 守护者之盾遗物 | 巨作（遗物） | #84 | 已画，暂不进包 |

## 2. 改用官方图标（不画、不占包）

### 塔尔隆德

登记在 [`tools/setup_talronde_art.py`](../mods/talronde-empire/tools/setup_talronde_art.py) 的 `BORROWED`、`BORROWED_HEROES` 与 `MELITA_STAND_INS`，由它写进 `Icons/*.sql`。

| 用途 | 官方图标 | 为什么合适 |
|---|---|---|
| 自动分配龙蛋 | `ICON_UNITCOMMAND_AUTOMATE` | 官方「自动」按钮，含义相同 |
| 注入增效剂 | `ICON_UNITOPERATION_SCIENTIST_ACTION` | 画的是试管药剂 |
| 开设秘银分部 | `ICON_UNITOPERATION_MERCHANT_ACTION` | 画的是切割宝石，和大商人同类行动 |
| 赫拉戈尔升空项目 | `ICON_PROJECT_LAUNCH_EXOPLANET_EXPEDITION` | 火箭离开星球 |
| 失控神卫（图标、肖像） | `ICON_UNIT_GIANT_DEATH_ROBOT`、`_PORTRAIT` | 失控的铁偶守卫就是巨型机械 |
| 错乱之龙三阶段（图标、迷雾、肖像） | 本 mod 的纯血巨龙 | 同一种龙，旗色区分敌我 |
| 成年礼开始的通知 | `ICON_ATLAS_NOTIFICATIONS` 89 | 红色的蛮族警告，提示怪潮来袭 |
| 成年礼结束的通知 | `ICON_ATLAS_EXPANSION1_NOTIFICATIONS` 0 | 金色卷轴，历史时刻的通知 |
| 神圣祭典信条（#78 登记） | `ICON_BELIEF_GODDESS_OF_FESTIVALS` | 官方的节庆女神 |
| 神圣祭典项目（#78 登记） | `ICON_PROJECT_BREAD_AND_CIRCUSES` | 设计上就是「面包与马戏」一类的项目 |
| 梅丽塔委托（#79 登记） | `ICON_UNITCOMMAND_GRANT_ENVOY` | 派出使者 |
| 梅丽塔心脏过载（#79 登记） | `ICON_UNITCOMMAND_RESTORE_UNIT_MOVES` | 恢复移动力的英雄技能，巴比伦包，英雄模式下必有 |
| 梅丽塔切形态（#79 登记） | 本 mod 的人龙切换按钮 | 同一个动作 |
| 蓝龙梅丽塔单位图标（#79 登记） | 本 mod 的纯血巨龙 | 22 px 下两种龙形分不出来 |
| 梅丽塔单位图标与肖像（#80 烘焙前） | `ICON_UNIT_HERO_HIMIKO`、`_PORTRAIT` | 女性远程英雄，巴比伦包 |
| 蓝龙梅丽塔肖像（#80 烘焙前） | 本 mod 的纯血巨龙肖像 | 同一种龙 |
| 两件遗物图标（#80 烘焙前） | `ICON_GREATWORK_HERO_SYMBOL_HIMIKO`、`_EPIC_HIMIKO`（各带 `_FOW`） | 同一类巨作 |
| 英雄清单的 105 头像（#80 烘焙前） | 贴图 `Heroes105_Himiko` | 同一尺寸的官方头像 |
| 梅丽塔召唤资格资源 | `ICON_UNIT_HERO_HIMIKO` | 与单位图标同一张 |
| 梅丽塔召唤项目 | `ICON_ATLAS_BABYLON_PROJECTS` 0 | 官方英雄召唤项目的图 |

### 塞西尔

| 用途 | 官方图标 | 为什么合适 |
|---|---|---|
| 戈尔贡模块整备 | `ICON_UNITOPERATION_REPAIR` | 官方维修 |
| 作战火控模块 | `ICON_UNITOPERATION_RANGE_ATTACK` | 远程攻击 |
| 防守基建模块 | `ICON_UNITOPERATION_HEAL` | 治疗与支援 |
| 后勤增产模块 | `ICON_UNITOPERATION_HARVEST_RESOURCE` | 收获资源 |
| 115 号工程 | `ICON_PROJECT_LAUNCH_EARTH_SATELLITE` | 发射升空 |

## 3. 保留不动

三位领袖的立绘、头像与背景，国徽，极限竞技场建筑图标，纯血巨龙肖像，账本按钮图标（5 KB），梅丽塔英雄横幅（取自素材库原画）。

## 4. 只留一份的大图

- 领袖背景：开局、载入、外交共用 `LEADER_TSOD_TALRONDE_<领袖>_BACKGROUND`，每张在包里占 8.3 MB。只有恩雅的载入画面另有一张。
- 蓝龙梅丽塔模型：除底色外都用纯血巨龙的贴图；#80 烘焙前模型不进包，龙形挂纯血巨龙模型并染蓝。
- 蓝龙梅丽塔要有她自己的专属染色（在 Windows 上做，随 #80 烘焙）；龙形模型偏小（现 `Scale` 0.50）。
- 梅丽塔人形没有自己的 3D 模型，借官方女性伟大商人（中世纪款）并染紫。

## 5. 体积

构建后的塔尔隆德 134 MB（Windows 与 MacOS 各一份贴图包），其中一个平台：

| 包 | 大小 | 内容 |
|---|---|---|
| `TsoDTL_Leaders` | 41.9 MB | 三位领袖的背景、立绘、头像 |
| `TsoDTL_LeaderFallbacks` | 13.5 MB | 外交画面的平面立绘 |
| `TsoDTL_Icons` | 4.0 MB | 图标、肖像、按钮 |
| `TsoDTL_Moments` | 2.0 MB | 五张历史时刻 |
| `units/tsod_talronde_dragon` | 0.6 MB | 纯血巨龙模型 |

再省就要动领袖图的尺寸或外交平面立绘。

## 6. 玩法数据做好以后要打开的开关

| 任务 | 做什么 |
|---|---|
| #78 神圣祭典 | 在 `BORROWED` 加上信条与项目两行 |
| #80 梅丽塔烘焙 | `READY["MELITA"] = True`，`tools/pack_game_dragons.py` 的 `TsoDTL_Units` 加回 `TSOD_MelitaDragon` |
| #84 守护者之盾 | `READY["GUARDIAN_SHIELD"] = True` |
