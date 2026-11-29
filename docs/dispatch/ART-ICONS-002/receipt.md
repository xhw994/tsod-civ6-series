# ART-ICONS-002 执行回执

2026-11-10。基线 `main@1ce608c`，开工时工作树干净（除 `tools/` 下的未跟踪脚本）。9 个图标、1 张外交背景已加工并登记，临时构建与静态检查通过。没有部署，没有提交，没有动 `docs/icon-prompts.md`，`C:/Users/xegna/Downloads/` 里的文件原样保留。可复现脚本在 `evidence/`：`make_icons.py`（贴图与登记 SQL）、`erase_star.py`（⑨ 抹星）、`verify_icons.py`（离线核对）。

## 一、图标明细

素材库根 `C:/Users/xegna/Documents/Workspace/Civ6 modding/黎明之剑-素材/`，下表源文件均在 `模组/白银帝国/图标源图/`。命令都是 `python -X utf8 <suite>/scripts/make/art_pipeline.py icon <类型> <源图> <图标名> … --out src/Textures --preview art/generated/preview --sql <临时文件>`，下列只写类型与附加参数。每个 .dds 配一个 .tex（类 `UserInterface`，`PF_R8G8B8A8_UNORM`，无 mip，DDS 字节数 = 128 + 4·边长²）。

| 编号 | 源文件 | 类型与附加参数 | 图标名 | 尺寸（.dds + .tex 各一份） |
|---|---|---|---|---|
| ② | 群星圣殿单位图标.png | `unit`（白底剪影，默认） | `ICON_UNIT_TSOD_SILVER_STAR_TEMPLE` | 22、32、38、50、80、256；`_FOW_` 同 6 个 |
| ③ | 群星圣殿肖像.png | `unitportrait`（品红底，默认抠图） | `ICON_UNIT_TSOD_SILVER_STAR_TEMPLE_PORTRAIT` | 38、50、70、95、200、256；无 FOW |
| ④ | 先祖林地区域图案.png | `district --hex 31,90,68`（黑底，默认） | `ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE` | 22、32、38、50、80、128、256；`_FOW_` 同 7 个 |
| ⑤ | 改造深层动力舱项目.png | `project`（黑底，银色底，默认） | `ICON_PROJECT_TSOD_SILVER_REFIT_TEMPLE` | 30、32、38、50、70、80、256；无 FOW |
| ⑥ | 安置静谧花园项目.png | `project` | `ICON_PROJECT_TSOD_SILVER_SETTLE_GARDEN` | 同 ⑤ |
| ⑦ | 静谧花园建筑.png | `building`（品红底，默认） | `ICON_BUILDING_TSOD_SILVER_QUIET_GARDEN` | 32、38、50、80、128、256；`_FOW_` 同 6 个 |
| ⑩ | 誓约石环奇观.png（黑底 1254² 版） | `building --key black` | `ICON_BUILDING_TSOD_SILVER_OATH_RING` | 同 ⑦，含 `_FOW_` |
| ⑧ | 监视塔改良图标.png | `building --key black --no-fow --sizes 38,50,80,256` | `ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER` | 38、50、80、256 |
| ⑨ | 群星的落幕动作图标.png（已抹星） | `building --key black --no-fow --sizes 38,50,80,256` | `ICON_UNITOPERATION_TSOD_SILVER_CRASH` | 38、50、80、256 |

合计 78 个 .dds + 78 个 .tex，放在 `src/Textures/`。预览拼图（256 母版、`_FOW` 母版、最小四个尺寸）在 `art/generated/preview/<图标名>_preview.png`，该目录被 git 忽略。

### ⑧ ⑨ 为什么走 `building` 类型

- 官方改良与单位动作图标同在一个图集：`Base/Assets/UI/Icons/Icons_UnitActions.xml` 的 `ICON_ATLAS_UNIT_ACTIONS`，IconSize 38/50/80/256，`ICON_IMPROVEMENT_FORT` 是第 12 格，`ICON_UNITOPERATION_WMD_STRIKE` 是第 62 格；没有 `_FOW` 图集（`Base/Assets/UI/Icons/Icons_UnitActions.xml` 里没有 `_FOW` 行）。`icon_spec.py` 的 `improvement`、`unitaction` 两行也是 38/50/80/256。
- 官方格子是透明底的单个灰蓝图案，几乎占满整格（`art_pipeline.py ref ICON_IMPROVEMENT_FORT --size 256` 得 x 7–255），没有六边形。脚本没有 `improvement`、`unitaction` 类型；`building` 类型的做法正好是抠底后按 0.94 居中缩放、不画六边形，再配 `--no-fow --sizes 38,50,80,256`，所以直接用它，不另写代码。图集名由脚本得 `ICON_ATLAS_IMPROVEMENT_TSOD_SILVER_WATCHTOWER`、`ICON_ATLAS_UNITOPERATION_TSOD_SILVER_CRASH`，每张 1×1。
- 登记不需要 XML：`Improvements.Icon`、`UnitOperations.Icon` 存的都是 `IconDefinitions.Name`（`Base/Assets/Gameplay/Data/Improvements.xml` 的 `Icon="ICON_IMPROVEMENT_FORT"`，`UnitOperations.xml` 的 `Icon="ICON_UNITOPERATION_WMD_STRIKE"`）。工程里 `Core/TsoDSE_Watchtower.sql` 已把 `ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER` 写进 `Improvements.Icon`；`UI/TsoDSE_Actions.lua` 用 `IconManager:FindIconAtlas(名, 38)` 取按钮图（38 在登记范围内）。建造监视塔的动作与改良共用 ⑧ 的图标名，没有另出。

### ③ 的抠图

源图四角不是纯品红：(241,11,240)、(246,17,243)、(236,32,235)、(241,29,237)，内部背景约 (252,3,252)。脚本默认背景估计 (252,25,251)。我另写了一个按边缘连通域 + 实测背景色（252,3,251）的抠图，与默认抠图在 1024 母版上对照边缘（浅色底与深色底各一）：三者的边缘无可见差异，默认抠图的 alpha>8 包围盒（27,115,997,872）与实测背景色的结果一致，角点没有残留色点。因此 ③ 与 ⑦ 都直接用脚本默认抠图，没有预处理。

## 二、⑩ 选了哪一版

选黑底 1254² 版（`誓约石环：翡翠树印祭坛.png`），存为 `图标源图/誓约石环奇观.png`；品红底 1024² 版存为 `加工图/备选-誓约石环-品红底.png`。

两版各出了一份预览。同一 1024 母版上，统计距透明边 6 像素以内的实心像素：

| 版本 | 边缘带像素 | 亮度<70 的像素占比 | 边缘带平均亮度 |
|---|---|---|---|
| 黑底 1254² | 27185 | 37.5% | 109.3 |
| 品红底 1024² | 28103 | 43.6% | 97.6 |

品红版石柱顶部确有一圈较宽的深褐阴影晕，抠完仍在；黑底版只剩一条窄的暖色辉光边，放在蓝灰底上也更薄。两版画面一致，所以取边缘更干净的黑底版，也是任务书的默认倾向。两版的岩石底座本身都有深色，边缘带里的暗像素不全是晕。

## 三、⑨ 抹星

原图 `坠落星环要塞.png`（1254²）顶部的四角星是亮度>100 的独立连通域，包围盒 x 577–679、y 73–296；左右两段圆环端点所在连通域分别止于 x 574 与 x 681。用连通域而不是 x 575–690、y 60–300 的矩形，因为矩形会切到右侧圆环端点（x 681 起）：

1. 星的连通域作掩码。在只受星光晕影响的区域（y 20–180、x 500–760，去掉星本身）上，用星掩码的 σ=2/4/8/16/32 五层高斯模糊做非负最小二乘，分通道拟合光晕。
2. 整图减去拟合出的星光晕；星核与其 7×7 椭圆膨胀范围置 `#000000`。
3. 星周围 15×15 椭圆范围内、且不在圆环端点 31×31 膨胀范围内的残余亮点（尖端的两个小亮点）置黑。
4. 圆环保留，开口留在原位；两端的光晕保留。

结果存为 `图标源图/群星的落幕动作图标.png`，原始版本没有另存。放大四倍对比度检查，星核处为纯黑，星的光晕处只剩亮度低于约 10 的残影，低于脚本黑底抠图的阈值 28，抠完是透明。`evidence/erase_star.py` 复现该文件逐字节一致。

## 四、⑭ 外交背景

`python -X utf8 art_pipeline.py texture 外交场景背景.png LEADER_TSOD_BELSETIA_MORNINGSTAR_DIPLOMACY_BACKGROUND --crop 0,30,1672,910 --size 1920x1010 --out src/Textures`

1672×941 居中裁成 1672×880（上 30、下 31），按 `ImageOps.fit` 放大成 1920×1010。输出 `.dds` 7,756,928 字节、`.tex` 1,586 字节，类 `UserInterface`，`PF_R8G8B8A8_UNORM`，无 mip，不透明。上一批的做法是 `ImageOps.fit(背景图, (1920,1010))` 再 `emit`（`WP10-12-ART-001/evidence/derive_wp10_12.py` 第 68 行），格式一致。贴图名与尺寸不变，`Core/TsoDSE_Leader.sql` 里的 `DiplomacyInfo.BackgroundImage` 无需改。

## 五、登记

- `src/Icons/TsoDSE_Icons_Content.sql`（新）：9 个图标共 13 组 IconTextureAtlases + IconDefinitions（④ 区域、② 单位、⑦ ⑩ 建筑各带一组 `_FOW`），写法与 `TsoDSE_Icons_Civilization.sql` 相同，注释为英文。
- `src/Icons/TsoDSE_Icons_Aliases.sql`：8 行全部有了真图，整个文件删除；别名表不再有行。`verify_icons.py` 核对这 8 个名字都有 `IconDefinitions`。
- `src/XLPs/TsoDSE_UITextures.xlp`：用 `art_pipeline.py xlp src/Textures --prefix TsoDSE` 重新生成，26 条增至 104 条，只有新增行，没有删改；`TsoDSE_LeaderFallbacks.xlp` 重新生成后逐字节不变。**这个文件不在任务书的可改清单里，但没有它新贴图不会进 UITexture 包（包内条目靠 XLP 列出），所以改了，请验收时知悉。**
- `src/TSODSilverEmpire.civ6proj`：`python -X utf8 tools/gen_civ6proj.py` 重生成，`--check` 返回 up to date。与上一版的差别只有 Content 一行（`Icons\TsoDSE_Icons_Aliases.sql` 换成 `Icons\TsoDSE_Icons_Content.sql`）和两个动作块里的 `<File>`。`TsoDSE_IG_Icons`（局内）与 `TsoDSE_FE_Icons`（前端）两个 `UpdateIcons` 动作都列了 `Icons/TsoDSE_Icons_Civilization.sql` 与 `Icons/TsoDSE_Icons_Content.sql`；构建出的 `.modinfo` 第 71、148 行是这两处，第 238 行是文件清单。
- `Art.xml`、ArtDefs 没动。

## 六、构建与检查

构建：`python -B -X utf8 <suite>/scripts/make/build_mod.py C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/src/TSODSilverEmpire.civ6proj --to <scratchpad>/build`，cwd 为 `src`，退出码 0，输出落在临时目录 `…/scratchpad/build/Mods/TSODSilverEmpire`，未带 `--to` 的部署没有跑；真实 `Mods\TSODSilverEmpire` 的修改时间仍是 11-09。结果：`TsoDSE_UITextures.blp` 29,597,696 字节（上一批 27,194,880），Windows、MacOS 各一份；78 个新贴图名与外交背景名都出现在该 BLP；`Districts.artdef` SHA-256 `327c3439…fc4398f` 与源码一致；构建日志无 error。证据：`evidence/build.log`。

检查都在这份临时副本上跑（db_load_test 对工程文件跑），原始结尾如下：

```
validate_mod:      0 个错误，0 个提示。
                   结构校验通过。仍需进游戏看 Database.log / Modding.log 才能确认生效。
loc_audit:         定义了 209 个 tag，引用了 218 个
                   语言覆盖: zh_Hans_CN×209, en_US×209
                   本地化检查通过。
modifier_lint xp2: 0 个错误，2 个提示，0 条语句未检查。（提示为原版的 PLAYER_DECLARED_FRIEND、PLAYER_FRIEND_DENOUNCED，与上一批相同）
lua_lint:          0 个错误，26 个提示（同类只显示一次）。（与上一批相同，属联机同步类提示）
db_load_test:      通过：语句错误 0 条，新增外键违例 0 条。
                   （--prefix TSOD_SILVER --prefix BELSETIA_MORNINGSTAR，清掉旧行 785，基线外键违例 0）
verify_icons:      atlas files checked: 91  consistent: 91
                   UI textures: 104  XLP entries: 104  difference: []
                   RESULT: pass
```

`db_load_test` 只执行 UpdateDatabase 的 SQL，不含图标。图标 SQL 用 `verify_icons.py` 在官方 `Base/Assets/Database/IconManager.sql` 的空库上回放（含 Civilization.sql 与 Content.sql）：外键违例 0；99 个图集行、15 个图标定义；13 组图标的尺寸集合与类型规格逐项一致；91 个图集文件（含上一批的 13 个文明图标）的 DDS 尺寸、像素格式 `0x41` RGBA、`.tex` 宽高、类、名字与 `m_RelativePath` 全部一致；`src/Textures` 里没有未被图集引用的 `ICON_` 贴图；UI 类贴图 104 张与 XLP 条目 104 条一一对应。完整输出见 `evidence/verification.log`，其余日志在 `evidence/` 同目录。重跑 `make_icons.py` 后 215 个文件（贴图与 SQL）哈希与第一次逐一相同。

## 七、没解决的问题与需要知道的事

1. **`UpdateIcons` 加载 `.sql` 尚无官方先例**：官方 DLC 的 `.modinfo` 里 `UpdateIcons` 共 365 个文件，全是 `.xml`、0 个 `.sql`（`D:/Games/Steam/steamapps/common/Sid Meier's Civilization VI/DLC/*/*.modinfo`）。工程从上一批就用 `.sql`，依据是提丰先例，`docs/test-log.md` 已把它列为待实机确认。本批的改良与单位动作图标走同一条路，没有改用 XML，因为文档没有要求，也没有官方证据显示 SQL 不可行。实机若不显示，需整体改成 `IconTextureAtlases`/`IconDefinitions` 的 XML。
2. 以上全是离线与构建证据，游戏里还没有看到任何一个新图标、也没验证 `_FOW` 图集在迷雾里的显示。
3. 黑底抠图（④ ⑤ ⑥ ⑧ ⑨ ⑩）按亮度≤28 泛洪去底，高于 28 的辉光像素保留为不透明的暗色像素。深色底（游戏面板）上看不出，浅色底上会有一圈暗色边；这是脚本既有行为，没有改脚本。
4. ⑨ 是金色发光样式，不是提示词里写的「银灰金属」，也没有官方改良与动作图标那圈深色描边；验收记录里已认可金色样式，只在此说明。
5. 以下文档与脚本不在可改范围，未动：`docs/ids.md` 的第 71、103 行（§8 临时图标名一行）仍写这些图标暂用官方图标别名，需改成已有真图；`UI/TsoDSE_Actions.lua` 里的 `TOWER_ICONS`、`CRASH_ICONS` 仍带官方图标作备用，不影响新图标优先。
6. 静谧花园建筑的源图左端有一小团橙褐辉光（源图自带），抠完在深色底上是一小片暖色，不影响小尺寸。
