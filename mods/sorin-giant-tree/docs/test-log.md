# 索林巨树独立奇观：开发状态

本目录包含当前本地测试版。完工模型和完工运镜已在 Windows DX12 版游戏中验证。

**`.sorin-build/`（2026-11-18 从上一级工作区移进本目录）**：构建中间产物、对照实验、旧版备份、参考图，约 1.2 GB、3,494 个文件。不在 `.modinfo` 的 `<Files>` 里，所以不会随 mod 发布；本目录也不是 git 仓库，它不进 git。部署到游戏时必须带 `--files-only`（`build_mod.py <本目录> --deploy --files-only`），否则会把它整个复制进游戏的 Mods。以后若给本目录建 git，应先把 `.sorin-build/` 写进 `.gitignore`。

## 玩法草案

- 神秘主义（Mysticism，远古时代市政）解锁，生产力成本 290，草原或平原平地；世界唯一。
- 目标：巨树所在城每片树林 +4 食物（2026-11-24 由 +2 改）；己方各城市中，树林对相邻地块的魅力贡献额外 +1；两格内己方单位额外恢复 20 生命值。
- 现行 SQL 见 `Core/TsoDST_Buildings.sql`。住房加成已于 2026-11-18 取消，做法已写成 civ6-modding 套件的两张知识卡（`domains/modifier/cases/housing-half-amount.md`、`housing-count-threshold.md`），实验文件移到了本目录的 `.sorin-build/housing-experiments/`，下文关于树林住房的记录仅作历史。
- 与白银帝国的联动（AI 倾向建造本奇观）写在白银帝国仓库的 `src/Compat/TsoDSE_Compat_Sorin.sql`，本模组不带任何白银帝国数据。
- 数值已定为最终（用户 2026-11-21：成本 290、树林 +2 食物、治疗 +20 都不再调）。治疗效果的修正作用域、原地和边界、战斗后及移动后的刷新、是否只作用于拥有者单位都必须通过游戏验证，不可仅依据 SQL 通过断言生效。
- 专属图标由巨树模型渲染。普通图标包含六种尺寸，战争迷雾图标按原版奇观规格使用 38 像素。
- `ArtSource/TSODSorinGiantTree.civ6proj` 是独立的美术构建工程。施工树苗和完工巨树使用各自的 FGX 和显示状态，完工运镜复用巨石阵的镜头轨道。
- 官方 SDK 已生成 `TSODSorinGiantTree.dep`、两份 ArtDef 和 Windows/macOS 的 WonderMovie BLP。游戏包由根目录 `.modinfo` 的 `UpdateArt` 加载。待检查模型尺寸、材质、施工切换、完工弹窗和重播。
- Windows DX12 启动日志已确认载入本模组的 `.dep` 和 `TsoDST_SorinWonder.blp`。这次检查覆盖美术包加载，地图渲染和镜头尚待对局验证。
- 2026-11-15 在风云变幻的德国第 35 回合存档副本中验证了 5 倍尺寸版。亚琛开工时地图出现施工树苗，测试用生产加速触发完工弹窗。完工模型替换成功，重播镜头能看到完整树冠。叶片偏暗且有明显网纹，生产列表和完工弹窗仍显示旧图标。
- 同一存档和地块复测横向 7 倍、纵向 8 倍的哑光版。施工和完工状态均可见，完工近景完整拍到树冠和底座，上一版的网纹在叶片、树干和底座上已不可见。此次同时移除了法线和光泽贴图，未单独测试两者。完工镜头下树冠仍偏暗，弹窗仍显示旧图标。
- 2026-11-16 重启游戏后，用 `Sorin Art Check - Completed` 在亚琛实测无草地底座的完工模型。根间可见原地形，阴影直接落在地块上，近景未见明显悬空。切除底座时也裁掉了与其相连的部分细根末端。无底座模型目前部署在本地 Mods，工程根目录保留带底座版供对照。

## 完成情况

- 基于本机原版数据建立玩法、简中和英文文本、modinfo。
- 所有数据通过结构检查；在用户的风云变幻 DebugGameplay.sqlite 副本运行 SQL，11 条语句无错误、无新增外键错误。
- Blender 导出 5 万三角面的 SourceArt/SUOLIN_GREAT_TREE.fbx 和三张 2048 贴图；贴图转换与材质映射尚未验证。
- 独立启动 AssetEditor.exe 未出现可操作窗口；SDK 文档要求从打开的 ModBuddy 工程启动，且自定义安装路径需要配置 Assets Path。未声称启动失败的具体原因。

## 请技能维护者补充的知识

1. 在 Windows + Steam 自定义安装路径下，从零建立可烘焙奇观的 .civ6proj 与 .Art.xml，设置 SDK 和 Assets Path，成功从 ModBuddy 启动 Asset Editor 的经过验证步骤。
2. Blender 导出 FBX 的坐标、单位、根节点、材质、贴图及法线/roughness 转换约束；以 TileBase 类型导入 FBX、创建 .fgx/.geo/.ast/.mtl 和纹理的可复现步骤；如何检验尺寸和法线。SDK Warrior 示例只证明了 Unit 类别的 FBX 导入，不能直接证明奇观 TileBase 完整链。
3. 将自定义 TileBase 连接到新世界奇观的 Buildings/Landmarks ArtDef、XLP、Art.xml、.dep/.blp 和 ModInfo 的最小示例，以及烘焙、战略视图、建造完成动画/无动画回退、迷雾与损毁状态和无自定义动画时的处理。
4. 可复用的可验证离线检查及实际游戏检查：地块显示、尺寸、贴图、建筑状态、治疗范围与单位所属、读档、其他模组兼容、日志。
5. 以树林地貌（包括被改良但仍保留树林的地块）逐格向所属城市添加 0.5 住房的有效做法，精度/舍入规则、地块归属和易手、砍伐、重植、载入的更新机制；请提供能实机验证的 SQL 或同步 Lua 例子。
6. 当城市拥有 BUILDING_GROVE 时，仅使该城市树林地块自身 +1 魅力的实现。区分给树林地块自身加魅力与提高树林对相邻地块的魅力贡献；不能用 `EFFECT_ADJUST_FEATURE_APPEAL_MODIFIER` 未经验证地当成前者。处理古树林被掠夺、修复、城市易手、DLC 不存在的情形。

参考 SDK 自带 Examples/Example Art Mod/Documentation/WarriorMod.md；现有技能 domains/model3d/geometry-instance.md 和 tilebase-link.md 覆盖资源关系但不覆盖上述完整从 FBX 到奇观的流程。

## 首轮实机测试（风云变幻，2026-11-10）

- 实验模组在现有约 92 个启用模组的环境下正常载入；使用作弊菜单完成奇观，城市列表可见奇观，未接入定制地图模型。
- 巴比伦一块拥有的草原树林在建成前为 2 食物、建成后为 4 食物，证实该地块获得 +2 食物；城市产出显示并非即时刷新，因此地块提示是本次对照依据。其他城市、交易地块和砍伐重植仍须测试。
- 建成前后城市住房均为 16；购买第二片树林后仍为 16，住房明细中来自大人物为 0。此实验结果不支持当前 0.5 住房方案，但尚未区分小数被截断、地块到所属城市的修饰器链失效、刷新等原因。`住房整数-诊断.sql`（现在 `.sorin-build/housing-experiments/`） 将同一候选链调整为每块树林 +1，以便隔离链路与小数精度；它不是正式玩法，尚未部署或测试。
- 测试文明随机到巴比伦，其特性使完成保护区时自动获得古树林。目标树林魅力从建保护区前的 3 变为建成后的 5，但该过程同时改变保护区和建筑，不能将变化归因于实验修饰器。应换其他文明，并在同一地块比较：建保护区后、建古树林前、建古树林后；同时比较非树林地块，排查效果误作用整个城市。
- 治疗半径、额外恢复数值、单位归属尚未实测。

## 第二轮实机测试（2026-11-11）

- 使用马其顿、风云变幻，启用索林巨树测试包及另外三个模组。FireTuner 布置两片属于首都的树林，建成巨树前住房为 4，建成后为 5。移除一片树林后住房立即变为 4，重新布置后立即恢复 5。
- 这验证了当前整数门槛链在该场景下的加载、计数和动态刷新。它仍未实现与农场半住房精确合并，暂留在实验包。
- 保护区调试放置在紧邻市中心的地块时返回 false，古树林魅力对照尚未完成。治疗距离与移动后的恢复仍待验证。
- 本次新局没有导入 3D 模型，使用默认占位显示。

## 树林住房候选方案测试

- Lua 逐城统计三环内的树林。五个原生城市住房修饰器提供 1、2、4、8、16 点住房，由市中心地块的属性按需开启或撤回。结果等于树林数除以 2 向下取整。
- 风云变幻实测，索林巨树建成后，两片第三环树林增加 1 点住房。读档保留增益。移除一片第三环树林后归零，增加第四环树林仍为零，恢复第三环树林后回到 1。另以 3、4、5、6、14、16、30、32、34、36 作为计数输入检查了住房权重。
- 未改良树林可以把整数住房修饰器挂回所属城市。大人物、建筑、巨作、改良设施四种住房修饰器的整数对照均生效，各自叠加两次 `0.5` 的结果均为零。
- 纯 SQL 版在城市地块集合上加入了实测通过的距离筛选，现为默认实现。Lua 与 SQL 的混合方案保存在 `.sorin-build/housing-experiments/` 的 `住房混合版.lua` 和 `住房混合版.sql` 中。
- 城市易手和其他规则集尚未实机覆盖。

## 树冠材质实机对照（2026-11-16）

- 采用已确认的无草地底座完工模型。两张 2048 贴图分别控制树冠颜色和光泽，参考 SDK 的原版雨林光泽贴图。材质脚本 `make_tree_material.py` 可从原始颜色图重复生成。
- 工程和本地安装包通过结构校验。完整重启 DX12 后加载 `Sorin Art Check - Completed`，地图近景确认新版树冠可见。向光叶片有较亮的黄绿色，部分背光叶片仍比附近原版雨林偏蓝，树冠明暗反差也更硬。

## 材质回归后的处理

- 用户在游戏中确认树冠光泽试验恢复了电路线条。工作区和本地安装包均恢复到已确认的无底座哑光 BLP，两个包通过结构校验。测试游戏仍需完整重启以重新加载 BLP。
- 原版雨林使用 `Tree_Jungle_Base.mtl`，绑定 BaseColor、Normal、Gloss。风云变幻的伊基尔使用 `NWON_IkKil_Foliage.mtl`，另绑定 AO 和 Opacity。两者均为 Landmark，使用与各自网格 UV 配套的贴图。
- Deliverator 记录过 DDS 格式或材质贴图槽缺失导致数字噪点的案例。树冠试验的 Normal 槽为空，现有证据还不足以确定此次噪点来自材质输入还是网格。
- Poly Haven Island Tree 03 的 2K 叶片及枝干贴图已按官方 API 校验和下载到本目录的 `.sorin-build/material-reference/island_tree_03`。原始模型约 208 万三角面。这套 CC0 图作为移植素材使用，需要为索林的网格调整 UV 或烘焙，尚未接入游戏。

参考：[Deliverator 换材质教程](https://forums.civfanatics.com/threads/tutorial-re-texturing-3d-assets.622243/) · [Island Tree 03](https://polyhaven.com/a/island_tree_03) · [Blender 烘焙手册](https://docs.blender.org/manual/en/latest/render/cycles/baking.html)

## 均匀光泽实机对照

- 基于无草地底座的哑光包，只给 SORIN_Tree 材质添加均匀 Gloss。采用原版 Tree_Jungle_G 的 512×512 单通道 R8 DDS 和 mip 链，所有像素均为 82/255。编译后确认颜色共享资源和基线逐字节一致。
- DX12 完整启动后载入 Sorin Art Check - Completed，拉近地图观察。叶冠、树皮和根部仍有明显的三角面明暗色块。均匀贴图本身没有可投射的空间图案，当前结果优先指向检查 FGX 导出的法线、平滑和材质高光响应。
- 本地 Mod 暂装此对照包供查看，工程仍使用哑光基线。对照构建保存在本目录的 .sorin-build/flat-gloss-r8。

## 原版雨林网格与索林 FGX 对照

- 本机 SDK 的 Jungle_PalmA.fgx 有 145 三角面、143 顶点记录，带 Position / Normal / Tangent / Binormal / UV。索林送入 SDK 的 FBX 有 44,174 个面且全为平滑，含自定义角点法线。导出的 FGX 保留 44,174 三角面，但有 116,214 顶点记录和约 39,402 个位置，只带 Position / Normal / UV。
- 以近似等位置配对恰好连接两个面的边，且两个面几何法线夹角小于 30 度。记录两端角点法线差的较大值。原版样本在 137 条共享顶点边上没有大于 20 度的跳变，另有 5 条拆点边带较大的法线跳变。索林在 28,095 条满足条件的拆点边中有 24,026 条大于 20 度。
- SDK 的伊基尔灌木使用 TileBase / LandmarkModel。米纳克希神庙完工镜头在 WonderMovieModel 上直接使用 Tree_Jungle_Base。已读取资产绑定，伊基尔的 FGX 顶点数据尚未成功解码。
- 对照文件位于本目录的 .sorin-build/stock-normals。下一轮应保持原色和 R8 均匀光泽，将明确保留角点法线及切线基的 FGX 与当前 FGX 放到同一存档同一机位比较。可试 Deliverator 的 CivNexus6 / CN6 导出。

## 重导完工模型的 UV 和顶点法线

- 用 CivNexus6 读回旧 FGX，并在 Blender 的无底座 FBX 上配对了全部 44,174 个三角面。坐标均能匹配，旧 FGX 的 UV 与源网格角点的 UV 距离中位数约为 0.49。
- CivNexus6 直接写出的 FGX 能读回数据，但官方 AssetCooker 处理该文件时崩溃。改用配对出的 UV 和法线重建全三角 FBX，按读回测得的轴向修正法线后，用官方 SDK 重新生成可打包的 FGX。
- 官方 FGX 读回为 45,532 个顶点记录和 44,174 个三角面。全部有效顶点的位置和 UV 通过匹配校验。与 Blender 配对法线的角误差中位数为 0 度、第 99 百分位约为 0.021 度。颜色和 R8 均匀光泽共享资源与对照包字节相同。
- 本目录的 .sorin-build/cn6-smooth 保留此次转换及验证过程。原色与均匀光泽测试版已安装到本机 Mods 目录。
- DX12 重启后在 Sorin Art Check - Completed 同一地块检视。树冠恢复连贯的黄绿色与阴影过渡，树皮和根部的原有颜色重新可辨。近景没有看到上一轮大面积三角明暗断裂。该次对照留在验证机位，随后将通过验收的模型同步到了工程基线。

## 保护地球解锁与地块产出复测

- 游戏数据库确认索林巨树的解锁改为现代市政「保护地球」，原工业时代科技「科学理论」已从解锁条件移除。实机生产列表显示更新后的奇观描述。
- 在亚琛第 35 回合从未建成的存档重新建造。完工后，同一片平原树林的地块提示从 1 食物变为 16，生产力维持 2。购入第二片草原丘陵树林后，其地块提示显示 17 食物。食物通过各城市的树林地块产出修正器发放。
- 亚琛拥有一片树林时住房上限为 6。购入第二片树林并重新打开城市面板后，上限为 7。此版保留三环内的实际计数，简化了中英文描述。
- 治疗已接入但本轮未取得回合前后生命值对照。古树林魅力仍仅在实验 SQL 中，既有巴比伦测试没有分离保护区和古树林的作用。

## 本城树林食物与古树林魅力

- 食物沿用城市挂接地块产出修正器，并用 `REQUIREMENT_CITY_HAS_BUILDING` 只在巨树所在城市挂接。树林归属和地貌由引擎的城市地块集合和地貌条件判定。
- 古树林奖励沿用原版生物圈的 `MODIFIER_PLAYER_CITIES_ADJUST_FEATURE_APPEAL_MODIFIER`，地貌改为树林，城市条件设为具有 `BUILDING_GROVE`。该建筑不可用时，SQL 跳过魅力修正器的奇观挂载。
- 本体和风云变幻的游戏数据库副本均通过 SQL 回放，无新增外键错误。已确认古树林存在时挂接魅力修正器，缺少该建筑时跳过这条挂接。实机验证需要用两座同一玩家的城市对照树林产出，并在保护区完工后、古树林完工前后读取同一片树林的相邻格魅力。

## 2026-11-18 调整

- 解锁市政由保护地球改为神秘主义（古树林的解锁市政也是它）。建筑没有自己的时代字段，时代随解锁市政走，神秘主义属远古时代，因此奇观现属远古时代。造价 1060 降到 290（与同一市政的神谕所相同，远古奇观造价 180 到 290 中的最高档）。奇观完工的历史时刻（本时代奇观 4 分、往期奇观 3 分）也随这个时代计算。
- 魅力效果不再要求城市拥有古树林：修正器 `SORIN_GROVE_FOREST_APPEAL` 改名 `SORIN_FOREST_APPEAL`，去掉古树林条件和 `BUILDING_GROVE` 存在性判断，对拥有者的所有城市生效。越南和忽必烈包不再是该效果的前提。
- 取消树林住房：移除 `SorinHousingData` 动作及 36 组 `SORIN_THRESHOLD_*` 修正器与条件。旧版存档中已挂上的这些修正器不再有定义，开新局测试。
- 白银帝国联动最初写在本模组里（动作 `SorinSilverEmpireCompat`），后改为写在白银帝国仓库：它的 `src/Compat/TsoDSE_Compat_Sorin.sql` 往自己的 `TSOD_SILVER_BELSETIA_BUILDINGS` 清单加一条本奇观（Favored 1、Value 0），条件为 `ModInUse` 本模组 GUID 加 `RULESET_EXPANSION_2`，LoadOrder 17100。本模组因此不带任何白银帝国数据，`.modinfo` 里也没有联动动作。该联动按用户决定未测。
- 图标登记修正：`Icons/TsoDST_BuildingIcons.sql` 里原先每个 `Filename` 都没有 `.dds` 扩展名，而图标是散装 DDS，按 civ6-modding 套件的散装 DDS 约定须带 `.dds`（梦境之城的写法即如此）。同时登记的尺寸收回到官方奇观图集的 32、38、50、64、128、256 加迷雾 38，与 `Textures/` 和 `.modinfo` 里已导入的 7 个文件一致。工作区原先登记的 19 个尺寸里有 12 个没有导入，已作废。
- 静态检查：`.modinfo` 结构校验通过；在风云变幻缓存库副本回放，语句错误 0，新增外键违例 0；结果表中奇观的 `PrereqCivic` 为 `CIVIC_MYSTICISM`，市政时代为 `ERA_ANCIENT`，三项修正器挂接正确，白银帝国清单与条目写入成功。
- 待实机：新开局，同时启用本模组与白银帝国，确认 (1) 神秘主义后可造，且生产列表、完工弹窗、城市面板显示专属图标；(2) 树林魅力在没有古树林的城市也生效；(3) 只装本模组时，`Modding.log` 里没有任何联动动作。

## 2026-11-18 第二批调整与素材缺口

- 造价 290，作者署名改为系列统一的 `Brus Gwyn Fuchkyo`。住房实验文件移到 `.sorin-build/housing-experiments/`，做法写进了 civ6-modding 套件的两张知识卡。
- 工坊封面：`tools/make_cover.py` 照提丰版式出 1024×1024 JPEG（321 KB），主体是素材库《索林巨树-三维概念图-v1.png》抠去灰底后放在暗绿森林背景上，输出在 `.sorin-build/cover/TSODSorinGiantTree_cover.jpg`，不随 mod 发布。
- 劫掠外观：`.ast` 里每个网格已有原版同款的 `Worked`、`Unworked`、`Construction`、`Unbuilt`、`Ruined` 五个状态条目，树冠和支架的 `Ruined` 条目 `Visible` 为真，但 `BurnMaterial` 为空；原版奇观该处填 `DefaultBurnMaterial`。可行做法见对话汇报：先填 `DefaultBurnMaterial`，不够再给 `Ruined` 条目换一份换色的材质。均未实机。
- 战略视图：现在借用巨石阵。原版每座奇观有 `Wonders_<名>_{Visible,Revealed}` 加 `UnderConstruction`、`Pillaged` 共六张 256×256 手绘风精灵图，需要自己的一套。
- 旁白：`Buildings.QuoteAudio` 填 Wwise 事件名，`WonderBuiltPopup.lua` 会播放；需要 Wwise 2015.1.9 打语音库，用 `UpdateAudio` 登记。
- 百科历史段落文本仍没有。

## 2026-11-18 劫掠外观（第一步：原版烧灼材质）

- `ArtSource/Assets/TsoDST_SorinWonder.ast` 中 `SORIN_GREAT_TREE` 的 `Ruined` 条目，`BurnMaterial` 由空改为 `DefaultBurnMaterial`。原版巨石阵、阿罕布拉的可见网格也只在 `Ruined` 条目上填这个名字，其余四个状态留空，所以只改这一处。施工树苗和木支架在 `Ruined` 下本就不可见，未动。
- 用套件的 `build_mod.py` 以官方 `Civ6.targets` 烘焙（输出到临时用户目录 `.sorin-build/pillage/user`，不碰游戏 Mods），结果：两个平台的 `TsoDST_SorinWonder.blp` 各增大 2,560 字节（7,936,000 到 7,938,560），`Buildings.artdef`、`WonderMovie.artdef`、`.dep` 与原文件逐字节一致，另新增共享贴图 `TEXTURE_Burn_BaseColor`、`TEXTURE_Burn_G`（各 44,032 字节，每平台一份）。
- 已把两个 BLP 和四个共享贴图装进本目录的 `Platforms/`，并登记到 `.modinfo` 的 `<Files>`；`validate_mod.py` 0 错误。旧 BLP 备份在 `.sorin-build/pillage/backup/`（含改前的 `.ast`）。
- `ArtSource/TSODSorinGiantTree.civ6proj` 里残留的作者 `Sorin Wonder Project` 已改为 `Brus Gwyn Fuchkyo`（只影响美术工程生成的临时 modinfo，发布用的根 `.modinfo` 早已是统一署名）。
- **未实机**：本机游戏 Mods 里的副本还是旧包。需要同步后完整重启，在新局或存档里让巨树所在地块被掠夺，从普通镜头看树冠是否出现焦黑斑块。如果效果太弱，第二步是给 `Ruined` 条目单独挂一份偏枯黄灰的换色材质，用 `make_tree_material.py` 同款脚本从现有颜色图生成，尚未做。
- 通用做法已写成套件卡 `domains/model3d/wonder-pillaged-look.md`（账本 model3d-037 到 039）。
- 已同步到本机 `Mods/TSODSorinGiantTree`（`build_mod.py --deploy --files-only`，29 个文件逐一与工作区一致，旧的 11-17 版备份在 `.sorin-build/pillage/deployed-before/`；部署版原先还落后于本轮的玩法 SQL、图标、文本和 modinfo）。
- 同步后启动游戏到主菜单，读日志（`AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Logs`）：Modding.log 显示检测到时间戳变化并重新加载本模组，前端载入了 `TsoDST_BuildingTexts.sql` 和 `TsoDST_BuildingIcons.sql`，加载了 `TSODSorinGiantTree.dep`；ArtDef.log 显示 `TsoDST_SorinWonder.blp` 作为 WonderMovie 库的一员被载入，日志中没有与本模组相关的错误。32 条 `LocalizedText - Failed loading XML` 来自原版和官方 DLC，不是本模组。
- **仍未看到**：对局内的玩法 SQL 载入、专属图标显示、劫掠后的树冠。桌面控制工具无法取得游戏窗口的权限（游戏不在其可申请的应用列表里），没能自动进局。劫掠怎么触发也还没有确认的办法：`Base` 的 Lua 里没有劫掠建筑的设置函数，世界编辑器的"已劫掠"开关只用于放置区域，不用于奇观。
- **奇观能不能被劫掠，没有定论**（2026-11-18 查）。游戏文件里：`DISTRICT_WONDER` 的 `PlunderType` 是 `NO_PLUNDER`、数额 0；`Buildings_XP2.Pillage="false"` 只写给了防洪堤和 Dar-e Mehr；地块提示和城市界面对奇观建筑也读 `IsPillaged`；原版每座奇观都带"已劫掠"战略视图精灵。能否由单位直接劫掠奇观地块，这些都不能定，规则在引擎里。社区侧：2020 年 CivFanatics 的《Expanded concepts: pillaging》说目前只有建筑、区域、改良设施能被劫掠，并建议把奇观加进去；2016 到 2018 年的《Captured (and pillaged) Wonder Repair Issue(s)》里，玩家在核打击城市后报告奇观处于需要修复的状态。倾向的结论：普通单位劫掠不了奇观，劫掠（废墟）外观主要出现在被核武器打击之类的少数情形。因此劫掠外观不再值得继续投入，这一步停在原版烧灼材质；也不要把"派兵去掠夺巨树"当成测试办法。
- 用户确认自己玩时从没见过奇观地块被劫掠，劫掠外观与劫掠战略视图都不再做；战略视图的劫掠条目将复用完工图。

## 2026-11-18 施工画面调查与战略视图规格

- **原版奇观的施工画面不是各做一套模型。** SDK 文档《Wonder Movie Buildups》：完工动画（`REVEAL_A`）是把完工的低模切成零件，用可见性（少量位移与缩放）关键帧一块块"砌"出来，配脚手架、木架、地面贴花，脚手架在完工时拆除。原版巨石阵 `.ast` 里只有两个模型实例（本体、贴花）；时间线只有声音和特效触发（`REVEAL_A` 94 个，`CONSTRUCTION_A` 只有 28 个施工灰尘特效）。另有共用的木料堆、金属堆、工字钢堆施工素材（`WON_*Pile_Movie_*`）。
- 艺术定义里的 `MinVisualProgress`、`MaxVisualProgress`、`UnitHiddenThreshold`（本模组为 9、86、37）在 SDK 文档里没有说明，推测是把生产进度映射到施工画面，没验证。
- 本模组现状：施工状态显示树苗加六根木架（`SORIN_ConstructionTree` 与 `Cube*`，静态，无动画）；完工动画只借用巨石阵的相机动画，对树本身没有动画。
- **"树一点点长出来"的做法与代价**：SDK 的 `Autodesk_FBXInterface` 有 `GetAnimations` 与 `ExportAnimation`（与现在用来导几何的 `ExportGeometry` 同一个类），所以技术上可走。但要把巨树切成若干零件、在 Blender 里给每个零件做缩放或可见性关键帧、导出动画 FGX、写 `.anm`、接到 `.ast` 的绑定上、重烘焙，而且每一轮都得进游戏看（桌面控制工具进不了游戏窗口）。判断：成本高、风险高、收益主要是完工那几秒，且原著里树是一下子拔起来的；暂不做，保留现状。
- **战略视图**：`docs/icon-prompts.md` 写了出图规格，只要用户生成 2 张（巨树本体、可选的施工徽章），其余 4 张精灵由脚本派生。参考图在 `.sorin-build/strategic-view/refs/`。原版 256×256 精灵：主体宽约 155 到 190 像素，右下有透明度约 0.32 的黑影；"已探索"版是同图亮度映射成赭黄单色（五座原版奇观实测亮度相关 0.87 到 0.97）；施工版是在中央叠一个石锤金盘徽章。
- **战略视图源图验收（2026-11-18）**：用户交了 `战略视图-巨树.jpg` 和 `战略视图-施工徽章.jpg`（2048×2048 JPEG），已复制进素材库 `索林巨树/`。背景纯品红（角落 RGB 252,1,253，噪声 ±2），无文字、阴影、光晕，树上没有粉色。巨树主体宽 81.5%（规格 72%），底边在 82.6%，水平中心 52.6%；缩到 256 仍读出宽圆顶、一圈支柱、深色主干。徽章是金盘加蓝灰石锤，主体占 87.5%。结论：两张都可用，不必重出。处理时要做的：缩到规格尺寸并留出阴影位、去品红渗色、用树内深色补上树冠缝隙里透出的品红（约 6,000 像素）、外轮廓补一圈约 2 像素的深色描边（原图描边缩到 256 后只有约 1 像素）、提亮提饱和（比原版暗一档）、抹掉一片叶团上画出的"眼睛"圆点（另有一处符文画成了笑脸，256 下看不出）、徽章缩到约 32%。以后请存 PNG，JPEG 在边缘有品红渗色。预览合成在 `.sorin-build/strategic-view/check/`。

## 2026-11-19 战略视图精灵（已接入，未进游戏看）

- **脚本**：`tools/make_strategic_view.py`，读 `.sorin-build/strategic-view/src/` 下那两张 JPEG（原件在用户下载目录和素材库 `索林巨树/`），写 4 张 256×256 精灵到 `ArtSource/Textures/`（DDS 用原版巨石阵精灵的文件头，RGBA8、9 级 mip，349,652 字节，与原版逐字节同大小；另有同名 `.tex`，类 `StrategicView_Sprite`）。预览合成在 `.sorin-build/strategic-view/out/preview.png`，旁边放了原版神谕所的三张对照。`--no-install` 只出预览。
- **处理**：抠品红（距离阈值，去掉小于 200 像素的杂点）；树冠缝隙里的 6,705 个封闭品红像素用树内深色补上；边缘内侧 7 像素的品红渗色整体换成深色，边缘再收 2 像素，缩放后再清一遍"红蓝同时高于绿"的杂点（树上没有粉色，缩放后残留为 0）；抹掉叶团上那个"眼睛"圆点（源图坐标 936,1147）；提亮（gamma 0.88）、饱和度 ×1.15；预乘透明度缩放到宽 186 像素（72%+），底边在 205（80%），水平中心 47%；外轮廓补约 2 像素深色描边；右下阴影是轮廓向右剪切并压扁后的黑影，透明度 0.32。
- **已探索版**：可见版的亮度映射到赭黄色带（取巨石阵、空中花园、神谕所、大图书馆四座原版奇观各 8 档亮度的均值，端点约 RGB(63,52,15) 到 (216,175,104)），阴影保留。
- **施工版**：可见版加徽章。量过五座原版奇观，施工徽章的外框都是 82×64 像素（占 256 的 32%×25%），所以徽章缩到宽 64 像素（25%，我们的是正圆，不是原版的斜视椭圆，同宽会显得更大），居于树高 52% 处。
- **接入**：`ArtSource/XLPs/TsoDST_SorinStrategic.xlp`（4 条）；`ArtSource/ArtDefs/StrategicView.artdef`（从原版巨石阵的 3 个 `BuildingEntries` 元素和 3 个 `Buildings` 元素复制改名为 `SorinGreatTree`、`_UnderConstruction`、`_Pillaged`，劫掠条目指向完工精灵）；`Buildings.artdef` 的三条 `XrefName` 由 Stonehenge 改成 `SorinGreatTree*`；`.Art.xml` 里 `StrategicView_Sprite` 消费者加 `StrategicView.artdef`，`StrategicView_Sprite` 库加包名 `TsoDST_SorinStrategic`。
- **烘焙与部署**：用 `build_mod.py <ArtSource/*.civ6proj> --to .sorin-build/strategic-view/user` 烘焙，日志列出 `StrategicView.artdef` 与 `TsoDST_SorinStrategic`，BLP 每平台 388,096 字节；`.dep` 新增 `StrategicView.artdef` 依赖和 `TsoDST_SorinStrategic.blp` 包依赖；`WonderMovie.artdef` 和两个旧 BLP 与原文件逐字节一致。把烘焙出的 `ArtDefs/Buildings.artdef`、`ArtDefs/StrategicView.artdef`、`.dep`、两平台的 `TsoDST_SorinStrategic.blp` 复制进本目录，`.modinfo` `Files` 增加 3 项（共 31 项），`validate_mod.py` 0 错误；`build_mod.py --deploy --files-only` 部署，游戏 Mods 里 32 个文件（含 `.modinfo`）与本目录逐一一致。旧版 `Buildings.artdef`、`.dep`、`.modinfo` 备份在 `.sorin-build/strategic-view/backup/`。
- **烘焙顺带产出了 `TsoDST_SorinIcons.blp`**（图标 XLP，每平台 413,696 字节），没进 `.modinfo`，因为图标仍走 `ImportFiles` 的 DDS。
- **未验证**：进游戏把地图拉到最远，看完工、施工中、迷雾里的三种状态；施工徽章的位置与大小（原版徽章居于主体中心略偏右约 12 像素）；`StrategicView.artdef` 只挂在 `StrategicView_Sprite` 一个消费者下（原版挂了六个），若地图拉远后仍显示空白，先查 `ArtDef.log` 有没有找不到条目的报错，再试给 `StrategicView_Properties` 也加上。我没法驱动游戏窗口，所以这一步要用户看。
- **实机反馈与修正（2026-11-19）**：用户进游戏看，施工中状态的树偏在六边形的左下角（图在 `.sorin-build/strategic-view/out/ingame-3x.png` 的放大版里）。量截图：六边形宽约 705（3 倍图像素），精灵画布 256 像素对应约 812，即 **画布约 1.15 个六边形宽，画布中心落在六边形中心**，与 `PositionSet 1_Center`、`PlacementRule Centered` 的意思一致；树的包围框中心原本在 (119,141)（我按底边 80% 摆的，又留了右侧阴影位），所以偏左下。改成包围框居中：宽 179、x 39–217（中心 128）、y 65–187（中心 126），与原版巨石阵（x 51–206、y 65–190）同位；树宽从 72% 降到 69%（占六边形约 78%，原版 70% 到 85%）；阴影剪切从 0.28 降到 0.22，避免右侧被画布裁掉；徽章居于树框中心。只有两平台的 `TsoDST_SorinStrategic.blp` 变了（仍是 388,096 字节），其余文件逐字节不变，已重新部署。施工中的状态是用户自己的奇观正在建，别人的奇观不好比对，所以位置只量了这一张。**用户进游戏复看，确认位置没问题（2026-11-19）**，所看是施工中状态；已探索（迷雾）状态的赭黄色实机外观还没单独确认。
- **知识卡**：套件新增 `domains/model3d/wonder-strategic-sprite.md`（台账 model3d-040 到 042），`index.md` 加了一行，`wonder-art-link.md` 第 5 步加了链接；`lint_notes`、`check_ledger model3d`、`build_index --notes` 都通过。

## 2026-11-19 验收结论、百科历史文本、旁白音频调查

- **用户验收**：图标实机检查通过；劫掠外观按用户决定视为通过（实验方式与已验证的原版做法相同，没有实机，用户从没见过奇观被劫掠，不再查）；战略视图位置已确认。
- **英文名**：联网搜了两轮（英文小说名、"Sorin Giant Tree" 译名），没有找到任何公开的《黎明之剑》英文译本里这棵树的译名；萌娘百科把本书叫 Sword of Daybreak，没有收这棵树。按用户决定不再追。现状 NAME 为 `Sorin Giant Tree`，类型 ID 沿用 `BUILDING_SORIN_GREAT_TREE`；描述里原先写成 "the Great Tree" 的一处已改成 "the Sorin Giant Tree"，与 NAME 一致。
- **百科历史文本（已写入，未实机）**：`LOC_PEDIA_WONDERS_PAGE_BUILDING_SORIN_GREAT_TREE_CHAPTER_HISTORY_PARA_1` 与 `_PARA_2`，中英各两段，放在两份 `Texts/*/TsoDST_BuildingTexts.sql` 末尾，格式照白银帝国誓约石环的百科（同一个 `LOC_PEDIA_WONDERS_PAGE_<建筑类型>_CHAPTER_HISTORY_PARA_n` 约定，套件卡 `civilopedia-chapter-keys.md` 说明按 `_PARA_1`、`_PARA_2` 顺序读到第一个缺号为止）。英文放进 `BaseGameText`，中文放进 `LocalizedText`，与本模组原有文本的写法一致；已用内存 SQLite 回放，10 行无语法错误，已部署。
  - 出处：卷3 第0708章《平原上的树》（树的外观与规模、从万物终亡会的巢穴裂隙中破土、几天内长成、树冠覆盖约三分之二平原与三分之一索林堡上空、士兵伤口愈合异常快）；第0712章《植物》（贝尔提拉·奥古斯都与巨树融为一体，"她变成了索林巨树"，整片区域像被不间断的治疗术笼罩）；第0743章《索林树下》（根系层的地下宫殿、树干层、树冠层、树顶层的划分，德鲁伊研究所，东平原冬天里这里仍是春天）；第0744章《未曾想过的路》（"自然奇迹"之称，"不会有第二株索林巨树"）；第0868章《神秘信号》、第0827章《春季的风》（魔能方尖碑在树冠顶端）；第0760章（东圣灵平原主枢纽）。全部是依据原著的改写，没有逐字引句。
  - **新用的英文专名，待用户点头后登记**（本模组没有 `ids.md`，表里和另外四个模组的文本里都没有）：贝尔提拉·奥古斯都 `Bertila Augustus`（姓照已有的 `Rosetta Augustus`）；索林堡 `Sorinhold`（按提丰 ids §7.1「X堡 → Xhold」）；万物终亡会 `World-Ender Society`（直译）；教长 `high priest`；晶簇灾难 `the crystal calamity`（描述性，不是专名）；德鲁伊研究所 `Druid institute`；自然奇迹 `Miracle of Nature`。沿用的已有译法：`Holy Spirit Plain`、`mana-net`、`Mana Obelisk`、`Cecil Empire`。
- **奇观旁白**：`Buildings.QuoteAudio` 在原版填的是 Wwise 事件名，如 `Play_PYRAMIDS_QUOTE`；事件在 `Base/Platforms/Windows/audio/<语言>/Speech_Localized.bnk`（Wwise 库版本 113）里，一个事件对应一个流式音频文件 `<ID>.wem`，单声道 48 kHz，英文和中文各有一套文件。我写了解析脚本（解析 HIRC：事件→动作→声音→文件 ID），解出 Stonehenge、Pyramids、Oracle、Colossus、Petra、Colosseum 六座奇观的英文和中文文件与文本，对照表在 `.sorin-build/audio/wonder-quotes.md`（含时长估算，英文 4.6 到 13.6 秒、中文 5.6 到 18.4 秒）。原版奇观旁白是 **一句名人名言加署名**，署名在 `[NEWLINE]` 之后。
  - **解码（已完成）**：`.wem` 是 Wwise Vorbis（格式标记 0xFFFF），ffmpeg 不能解。用户同意后下载了 vgmstream-cli r2168（`vgmstream-win64.zip`，GitHub 官方发布页，4,574,355 字节，与预期一致），解压在会话临时目录里，不在本奇观目录内。六座奇观的英文和中文共 12 个文件已导出为 WAV（单声道 48 kHz 16 位），放在 `.sorin-build/audio/vanilla-quotes/<奇观>_<en|zh>.wav`。实测时长：英文 4.6 到 13.5 秒，中文 5.5 到 18.2 秒；峰值只有约 0.22 到 0.43（游戏里由总线增益补），英文首尾几乎没有空白，中文首尾各留 0.6 到 0.9 秒（Pyramids 中文尾部 1.3 秒）。这些是原版的音频，只作配音参考，不随模组发布。
  - **现有 `QUOTE` 与原版体例的差距**：`LOC_BUILDING_SORIN_GREAT_TREE_QUOTE` 现为无署名的“在焦土之上，生命再度生长。”（英文 “Life grows again upon the scorched earth.”），原版和白银誓约石环都是"引语加署名"。要做旁白音频，应先把这句改成依据原著、署名角色的引语（候选来自第0744章贝尔提拉的话：不会有第二株索林巨树……），再生成语音。这一条待用户定。
  - **引语已定并写入（用户 2026-11-19 同意用这句）**：`LOC_BUILDING_SORIN_GREAT_TREE_QUOTE` 现为“不会有第二株索林巨树了，至少我不知道如何重现这个过程。”`[NEWLINE]`——贝尔提拉·奥古斯都；英文 “There will not be a second Sorin Giant Tree. At least, I do not know how to repeat the process.”`[NEWLINE]`– Bertila Augustus（署名格式照原版和白银誓约石环）。中英各一行，内存 SQLite 回放无语法错误，已部署并与工作区逐字节一致，没进游戏看。英文是我译的，`Bertila Augustus` 仍待登记。百科第二段末句是同一句话的转述，没有重复原句。下面是核对记录：
  - **候选引语已逐字核对**（`novel_grep.py "不会有第二" `命中卷3 第0744章《未曾想过的路》11355行）：原句是贝尔提拉对诺里斯说的“诺里斯先生，不会有第二株索林巨树了，至少我不知道如何重现这个过程。”去掉称呼后可作引语：“不会有第二株索林巨树了，至少我不知道如何重现这个过程。”——贝尔提拉·奥古斯都。中文念出来约 5 到 6 秒，落在原版 4.6 到 13.5 秒的范围内，接近 Pyramids。英文需另译，译名待定（`Bertila Augustus`）。
  - **做语音库的路线（调查结论，未动手）**：套件的音频笔记（`domains/audio/*`）都以 Wwise 创作工具为前提，本机没有 Wwise 2015.1.9。官方 DLC 的做法：`UpdateAudio` 登记 `Banks.ini`，ini 里把本地化语音库放在 `[InGame]` 或 `[Global]`，库文件放在 `audio/<语言>/` 子目录（Babylon 的 `Chinese(PRC)/XP3_DLC4_Speech_Localized.bnk`、Australia 的 `DLC03_Speech_Localized.bnk` 都是这样）。我已能解析 Wwise 库（HIRC：事件→动作→声音→媒体），打算不用 Wwise，直接克隆原版 `Play_*_QUOTE` 的事件/动作/声音对象，换上新的事件 ID（名称的 FNV-1 哈希）和声音 ID，把配音以内嵌媒体写进库里。**风险**：模组文件映射是否保留 `Chinese(PRC)/` 子目录、手写库能否被游戏接受，都只有进游戏才能确认，所以先用占位音搭一版给用户试，配音好了再换。
  - **给 ElevenLabs 配音的要求**：中英各一条，任何常见格式（MP3 或 WAV）都行，我这边用 ffmpeg 转成单声道 48 kHz，并把响度压到和原版一致（原版 RMS 约 0.02 到 0.03，峰值约 0.22 到 0.43）；前后尽量不留空白，每条建议 5 到 8 秒。署名（“——贝尔提拉·奥古斯都”）要不要念出来由用户定：原版音频里有没有念署名我没有核实（只按时长看，中文金字塔那条像只念了名言），我这边都能接。
  - **配音方向（用户 2026-11-19 更正）**：旁白要用游戏原版的男声，而且原版中文和英文是两个不同的男声，所以不能用声音库里随便一个声音，要分别克隆。我已把原版六条旁白按语言拼成两份参考音频（响度归一，单声道 44.1 kHz，英文 58 秒、中文 65 秒），放在 `.sorin-build/audio/clone-ref/vanilla_narrator_<en|zh>.wav`（不入模组）。判断是否念署名：按时长看原版只念名言，不念署名，所以我们也只配名言。
  - **ElevenLabs 进度**：账号在“Dylan's Workspace”的 Creator 计划，剩余约 28,900 点额度。误用声音库的 Danyu Zhao 生成过两条中文候选，作废，约花 54 点。已在 Instant Voice Clone 里上传英文参考，名字填了“Civ6 Wonder Narrator EN (ref)”；“我拥有这些声音样本的权利”那条勾选由用户自己勾选并保存了（我没有替他勾）。克隆自动识别出的口音是约克郡、男声、中年。**结果：用不了**——ElevenLabs 要求克隆声音必须由声音本人当场朗读验证（Verify Voice），否则生成时直接拒绝（没有扣额度）。这是平台防止冒用他人声音的保护，我没有去绕过；账号里留下了这条未验证的克隆，可由用户自行删除。所以“原版旁白男声克隆”在 ElevenLabs 上走不通，只能改用声音库里相近风格的男声。
  - **库声音试做（2026-11-19，待用户试听选定）**：在 ElevenLabs 文本转语音里用 Eleven v4 模型，稳定度拉到偏稳，各出一组两条候选，约 6 秒和 5 秒，剩余额度约 28,780。英文：`Darren - Clean, Natural and Engaging`（英国、中年、男声，叙述风格，和原版同为约克郡口音）。中文：`Haoran - Deep, Calm and Steady`（普通话，低沉沉稳）。都只能凭描述挑，音色是否合适要用户听。候选在 ElevenLabs 的 History 页里，还没下载。
  - **第二轮（用户指定声音，要朗读腔调、激昂一点）**：中文改用用户挑的 `Jason Chen - Deep, Magnetic and Calm` 和 `Ethan Zhang - Deep, Seductive and Smooth`，各出两条；文本前加音频标签 `[passionate, declamatory]`（标签在页面里显示为紫色，没有被念出来的迹象，约 4 秒多），稳定度从偏稳调到约 30%（偏 Creative）以增加起伏。英文也按同样做法用 Darren 重出了一组带标签的两条。History 里现在共有：Danyu Zhao（作废）、Haoran、Darren（无标签）、Jason Chen、Ethan Zhang、Darren（带标签）。剩余额度约 28,500。同一句话反复出了几组，额度花得很少（每组约 27 到 53 点）。
  - **译名核对**：用户说提丰模组有人名译法。查了提丰仓库的 `docs/ids.md` §6、源码和 git 历史，没有“贝尔提拉”或“Bertila”，只有 `罗塞塔·奥古斯都 = Rosetta Augustus`、`奥古斯都家族 = House of Augustus`，所以 `Bertila Augustus` 里只有姓氏有依据，名字 `Bertila` 是我按音译拟的。
  - **第三轮（用户决定）**：带标签的 Jason Chen、Ethan Zhang 和带标签的 Darren 都不要，“还是之前 Haoran 和 Darren 版比较好，同样的语调，声音拉长一些（模拟朗读）”。v4 的界面里没有语速选项（效果只有 Filter、Noise、Space、Distance），所以不重新生成，而是把已经认可的两条下载下来后放慢。
  - **产物**（均在 `.sorin-build/audio/elevenlabs/`，不入模组）：原始下载 `zh_haoran_raw.wav`（5.80 秒）和 `en_darren_raw.wav`（6.43 秒），ElevenLabs 的 WAV 48 kHz 单声道，文件名里带 `s85_sim75_v4`（稳定度 85、相似度 75、模型 v4）。用 ffmpeg 的 rubberband 放慢并保持音高，再把响度对齐原版旁白（英文 -30.4 LUFS、中文 -32.2 LUFS，峰值不超过原版水平）：`zh_haoran_t85.wav` 6.82 秒、`zh_haoran_t75.wav` 7.73 秒、`en_darren_t85.wav` 7.56 秒、`en_darren_t75.wav` 8.57 秒（t85 是原速的 85%，t75 是 75%）。首尾空白很短（0.05 到 0.25 秒），原版中文首尾各有 0.6 到 0.9 秒，需要时再补。
  - **下载只拿到两条**：History 里原本是每种两条候选，我点了四次下载，只落地了一条中文和一条英文（Chrome 下载目录里只有这两个文件），够用，没有再追另外两条。生成脚本：会话临时目录里的 `stretch_quote.py`（没有放进项目）。
  - **第四轮（用户 2026-11-19 选 85%，“试试 85”）：语音库已生成并部署，未进游戏验证**。
    - **做法（不用 Wwise）**：`tools/make_quote_bank.py` 从游戏自己的 `Speech_Localized.bnk` 里克隆 `Play_PYRAMIDS_QUOTE` 那条链——事件、动作、声音、往上四层 Actor-Mixer（沿用原版的总线覆盖和增益参数，所以进游戏后的音量路径与原版旁白相同）——全部换成新 ID（名字取 FNV 哈希），把原版“流式 Vorbis”换成嵌在库里的 PCM（编码插件 `0x00010001`，媒体是 48 kHz 单声道 16 位 WAV）。每种语言一个库：`Platforms/Windows/Audio/English(US)/TsoDST_Speech_Localized.bnk`（用 `en_darren_t85.wav`，726 KB）、`Platforms/Windows/Audio/Chinese(PRC)/TsoDST_Speech_Localized.bnk`（用 `zh_haoran_t85.wav`，655 KB），再加 `TsoDSTBanks.ini`（照官方 `DLC03Banks.ini` 的 ASCII、CRLF、分节注释，库放在 `[Global]`）。库头的语言 ID 沿用原版（英文 12、中文 4）。
    - **接线**：`Core/TsoDST_Buildings.sql` 的 `Buildings` 行加了 `QuoteAudio = 'Play_SORIN_GREAT_TREE_QUOTE'`（事件 ID `0xa6d8cc79`）；`.modinfo` 的 `InGameActions` 加了 `UpdateAudio` 动作 `SorinQuoteAudio`（LoadOrder 100），`Files` 加了这三个文件。`validate_mod.py` 0 错误 0 提示，已部署，三个音频文件和改过的两个文件与工作区逐字节一致。生成时用自己的解析器回读检查过：ID 无重复、引用都解得开、混音链能走到根、媒体偏移在 DATA 里。克隆对象与原版对象逐字节对比，只有预期的字段不同（编码、流类型、媒体 ID 和大小、父对象 ID）。改动前的 `.modinfo` 和 `Buildings.sql` 备份在 `.sorin-build/audio/backup/`。
    - **只有进游戏才能确认的**：(1) 游戏收不收手写的库和 PCM 媒体；(2) 模组的 `UpdateAudio` 会不会按 `English(US)/`、`Chinese(PRC)/` 子目录找本地化库；(3) 播放音量是否和原版旁白一致。游戏日志在 `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VI\Logs\`，`Modding.log` 会列出 `SorinQuoteAudio (UpdateAudio)`，音频报错看 `Engine.log`。验证后再把这套做法写成套件的音频知识卡（现在没写，因为没实测过）。
    - **首次试听：没声音（2026-11-19 晚）**。读日志：`Modding.log` 显示 `SorinQuoteAudio (UpdateAudio)` 已应用，三个库文件和 ini 都被“Loading”；缓存的玩法库里 `Buildings.QuoteAudio` 正确是 `Play_SORIN_GREAT_TREE_QUOTE`；游戏对音频库加载和事件播放没有任何日志，所以无法从日志判断库有没有加载成功。**找到一个明确原因**：用户的 `AppOptions.txt` 里 `AudioLanguage Chinese(Taiwan)`（显示语言是 `zh_Hans_CN`，音频语言可以不同），而我只做了 `Chinese(PRC)` 和 `English(US)` 两个文件夹，游戏去找 `Chinese(Taiwan)/TsoDST_Speech_Localized.bnk` 找不到。已补做 `Chinese(Taiwan)` 的库（中文声音，库头语言 ID 5，沿用该语言的原版库头），并加进 `.modinfo` 的 `UpdateAudio` 和 `Files`，已重新部署、校验 0 错误、与工作区一致。**待用户重试**。如果补了台湾库还是没声音，下一步是做对照实验排除“手写库不被接受”：给一个不分语言的库（放在 `Audio/` 根目录、库头语言 ID 0）配一个临时事件名，看模组库本身能不能响。
    - **补了台湾库后仍然没声音（2026-11-19 晚）→ 做对照库**。用户给了教程仓库 `dwughjsd/Civ6_Modding_Textbook`（第 11 章《音频》和 `Project/final/Feline_JasperKitty` 的可用示例）。对照后发现我的做法和一个确认能出声的模组有三处不同：(1) 示例的 `FelineBanks.ini` 把音乐库和语音库**都放在 `[InGame]`**，空的 `[Global]`；我放在了 `[Global]`，而模组的 `UpdateAudio` 是对局内才应用的，`[Global]` 很可能在游戏启动时已经加载过了，轮不到模组的库；(2) 示例的语音库是**不分语言**的（`Language="SFX"`），放在 `Platforms/Windows/Audio/` 根目录，库里嵌着语音（`IncludedMemoryFiles`）；我是放进语言子文件夹的本地化库；(3) 示例的 `UpdateAudio` 动作**只列了 ini**，库和 wem 只是工程内容，列在 `.modinfo` 的 `Files` 里；我把库文件也列进了 `UpdateAudio`。示例的语音库混音链里 `id88602518` 就是 `0x0547F796`，正是我克隆的那条链的根，所以链本身的思路没问题。
    - **新的对照布局（已部署，待用户重试）**：`tools/make_quote_bank.py` 现在出两种库。(a) `Platforms/Windows/Audio/TsoDST_Speech.bnk`：不分语言，库头用原版 `Wonders.bnk` 的语言 0 库头，声音的“语言特定”位清零，英文 Darren，事件 `Play_SORIN_GREAT_TREE_QUOTE`，也就是索林巨树的 `QuoteAudio`；(b) 三个语言文件夹里的 `TsoDST_Speech_Localized.bnk`：事件换成 `Play_SORIN_GREAT_TREE_QUOTE_LOC`，对象 ID 与 (a) 错开。`TsoDSTBanks.ini` 两个库都放 `[InGame]`；`UpdateAudio` 只列 ini。为了一次重启就分清哪条路通，临时加了 `Core/TsoDST_AudioTest.sql`（动作 `SorinAudioTest`）：把巨石阵百科页的 `QuoteAudio` 临时指到 `_LOC` 事件。判读：索林巨树页听到英文男声 = 不分语言的库通了；巨石阵页听到中文男声（音频语言是台湾中文）= 语言库也通了；都没有 = 库格式本身有问题。**测完必须撤掉 `SorinAudioTest` 和 `TsoDST_AudioTest.sql`，否则会改掉原版巨石阵的旁白。**
    - **对照库测试也没声音（2026-11-20 凌晨）：索林页（不分语言库）和巨石阵页（语言库）都没声音**。日志里模组动作都应用了（`SorinQuoteAudio (UpdateAudio)` 只加载 ini，`SorinAudioTest`），游戏仍然没有任何音频日志。**读了本机创意工坊里几个确认能出声的模组**，结构很有参考价值：(1) 三个 Wwise 做的奇观模组（Wat Arun、Borobudur、Notre-Dame，作者 Sukritact）和 Klee、Narai 等领袖模组，**`UpdateAudio` 都只列 ini，ini 的 `[InGame]` 列库，库和 wem 放在 `Audio/` 根目录**——和我现在的布局一致，所以布局大概不是问题；(2) 它们的库头是 24 或 32 字节、**语言 0、工程 ID 0**（我之前用的是原版 `Wonders.bnk` 的 28 字节库头，工程 ID 4）；(3) 已确认能出声的语音库 `Mondstadt_Speech.bnk`（Klee 领袖语音）里：声音嵌在库里（流类型 0），**编码是 Wwise ADPCM（`0x00020001`，波形格式标记 2），不是 PCM**，混音链是 4 个 Actor-Mixer（叶子是模组自己的，上面三个沿用原版领袖语音链的 ID `0x194b8c6b`、`0x32ee248f`、根 `0x0547f796`）；(4) Wat Arun 的奇观音乐库里没有混音节点，声音直接用 `OverrideBusId` 指向一个总线，总线对象在库里重新声明；(5) Wat Arun 等奇观模组的 `QuoteAudio` 是 NULL，奇观音乐不是引语，所以没有现成的“奇观引语”创意工坊例子，只有领袖引语（Klee 的 `MOST_KL_MISC_PEP_TALK_A`，Pedia 里同样用 `AddQuote`）。现有库里没有任何已知能出声的 PCM 嵌入先例，PCM 是最大的嫌疑。
    - **新的四页对照测试（已部署，待用户重启试）**：`Core/TsoDST_AudioTest.sql` 把四个百科页指到四条路——索林巨树页：`MOST_KL_MISC_PEP_TALK_A`，用的是**原样复制进来的 `Mondstadt_Speech.bnk`**（Klee 领袖语音库，2.9 MB，仅本地测试，测完删除），测管线（路径、ini、`[InGame]`、嵌入语音）本身；巨石阵页：`Play_SORIN_TEST_VANILLA_MEDIA`，我的手写库结构 + 原版 `Wonders.bnk` 里最小的嵌入 ADPCM 媒体（139 KB），测手写库结构；神谕页：`Play_SORIN_GREAT_TREE_QUOTE`，手写结构 + 真旁白的 PCM，测 PCM；金字塔页：不动，测百科页在这台机器上到底会不会放音频。所有手写库现在都用工作坊模组的 32 字节库头（语言 0、工程 ID 0）。语言库已从部署里撤掉（脚本用 `--language-banks` 才会生成）。判读：金字塔无声 → 问题在百科/音频设置，不在我们；Klee 有声而巨石阵无声 → 手写结构有问题；巨石阵有声而神谕无声 → PCM 不行，需要自己编 Wwise ADPCM；神谕有声 → 之前失败多半是库头或 ini，旁白已通。**测完必须撤掉 `SorinAudioTest`、`TsoDST_AudioTest.sql`、`TsoDST_Test.bnk` 和 `Mondstadt_Speech.bnk`。**
    - **四页测试结果（用户 2026-11-20）**：索林巨树页播出了 Klee 的英文语音，所以管线本身成立（路径、`UpdateAudio` 只列 ini、`[InGame]`、`Audio/` 根目录的库、嵌入式语音）；巨石阵页听到“一个音效从左声道到右声道”，那正是原版 `Wonders.bnk` 里最小的嵌入媒体（44.1 kHz 立体声、2.8 秒的扫音），说明**手写的库结构被游戏接受并播放**；神谕页静音，所以**嵌入的 PCM 媒体游戏不播**（没有再追原因，工坊里所有能出声的模组都是 ADPCM，没有 PCM 先例）。金字塔页用户没提。结论：把旁白编成 Wwise 自己的 ADPCM。
    - **Wwise ADPCM 格式（拿 vgmstream 对着 Klee 的媒体逆出来，Python 解码器对 94,336 个样本与 vgmstream 逐样本一致，最大差 0）**：RIFF 里 `fmt ` 24 字节（tag 2、单声道、48 kHz、平均字节率 27000、块长 36、4 位、cbSize 6、有效位 0、声道掩码 4），然后 `JUNK` 4 字节，再 `data`。每块 36 字节：4 字节头（s16 预测值、u16 步长索引）加 32 字节半字节（低半字节在先）。**输出是头里的预测值加前 63 个半字节解出的样本，一块 64 个，第 64 个半字节不输出**；用标准 IMA 步长表，差值公式是 `((2*n+1)*step)>>3`，不是移位累加的写法（那样差几个单位，对不上）；头里的步长索引块与块之间不连续，编码器可以自由选。
    - **编码器**：`tools/make_quote_bank.py` 的 `encode_block`，每块对 89 个起始索引向量化试编码，取平方误差最小的，整句约 19 秒。往返（编码后用 vgmstream 解码）对源的信噪比 33.1 dB，峰值 8231 到 8322；长度补到 64 的整数倍（362,944 个样本，7.56 秒）；vgmstream 认作 `Audiokinetic Wwise 4-bit IMA ADPCM`、单声道 48 kHz。库里取出的媒体（ID 504106962，204,220 字节）解码结果与单独编码的逐字节一致。
    - **测试件已撤掉，真旁白改走 ADPCM（已部署，待用户重启试）**：`SorinAudioTest` 动作、`Core/TsoDST_AudioTest.sql`、`TsoDST_Test.bnk`、第三方的 `Mondstadt_Speech.bnk` 都从工作区和本机 Mods 里删了，巨石阵和神谕的原版旁白恢复；索林巨树页现在播自己的 `Play_SORIN_GREAT_TREE_QUOTE`（Darren 英文 85%，ADPCM，库 204,662 字节），部署 34 个文件，`validate_mod.py` 0 错误 0 提示，库、ini、`.modinfo` 与部署版逐字节一致。含 PCM 构造、对照库、语言库的旧脚本和测试件备份在 `.sorin-build/audio/backup/`（`make_quote_bank.controls.py` 等）。现在的脚本只出一个不分语言的英文库，**中文语音和按语言切换还没做**。进游戏才能确认的：旁白出声、音量与原版旁白相近。
    - **ADPCM 版本在游戏里有声（用户 2026-11-20）**：索林巨树百科页播出英文旁白，管线、手写库结构、ADPCM 编码都得到验证；用户觉得“略有失真感”。**先以为是编码的问题（量出来有噪声，但真正的原因是下一条的拉长，用户听不出 48 kHz ADPCM 本身的问题）**：48 kHz 编码后对源信噪比 33.1 dB，误差是平的白噪声（约 120 dB，从低频一直铺到 24 kHz），源在 10 到 16 kHz 只有 12 dB 信噪比，16 kHz 以上本来是空的却被噪声占满；安静段（均方根 53）信噪比只有 27 dB，响的段 40 dB。4 位 IMA 每个样本固定 4 位，噪声大小跟步长走，所以听着像带包络的颗粒/沙沙声，不是削波（峰值 8231，没有接近满幅）。
    - **能改进的是过采样，不是编码器的小手段**：实验（3 秒片段，均为贪心编码）48 kHz 28.5 dB，96 kHz 38.1 dB，144 kHz 43.0 dB，192 kHz 45.7 dB；整句实测 48 kHz 33.1、96 kHz 42.9、192 kHz 52.4 dB。原理：信号越过采样，相邻样本差越小，IMA 的步长随之变小，噪声功率下降，而噪声带宽拉宽后落在可听频段内的部分更少。**编码器的小改进收益很小**：宽度 8 的束搜索只好 0.6 dB，宽度 32 好 0.7 dB；以信号谱为权的噪声整形（LPC 阶数 8、γ 0.7 到 0.97）反而让信噪比从 29 掉到 11 到 21 dB（4 位量化器的单样本误差有上限，做不出那么大的整形误差），低阶弱整形也几乎没有收益，所以没有采用。实验脚本在会话临时目录（`enc_beam.py`），没有放进项目。
    - **（已撤销，没有进游戏试）临时测试**：`make_quote_bank.py --test-rates 96000 192000` 多出两个库，同一句话以 96 kHz（408,790 字节）和 192 kHz（817,030 字节）存储；`wem` 的 `fmt` 采样率和平均字节率相应改（`rate*36/64`）。`Core/TsoDST_AudioTest.sql`（动作 `SorinAudioTest`，临时）把巨石阵页指到 `Play_SORIN_TEST_96K`、神谕页指到 `Play_SORIN_TEST_192K`；索林巨树页仍是已确认出声的 48 kHz。vgmstream 能读 96 和 192 kHz 的库（解码回 48 kHz 后信噪比 42.9 和 52.4 dB）。**不知道游戏的音频引擎肯不肯播这两个采样率**，所以放在别的页上试，索林页保持可用。听感对照样本在 `.sorin-build/audio/ab/`（A 原稿，B 48 kHz，C 96 kHz，D 192 kHz，均已解码回 48 kHz）。测完：留下最好的采样率作为索林页的 `QuoteAudio`，撤掉 `SorinAudioTest`、`TsoDST_AudioTest.sql` 和两个测试库及它们的 `Files` 条目。
    - **失真的真正原因：是我把 ElevenLabs 出的音频用 rubberband 拉长了（用户 2026-11-20 指出）**。用户听 A/B 样本后说 48 kHz 的 ADPCM 其实听不出问题，毛病在源：A（原稿）本身就是拉长过的 `t85`。所以改成**在 ElevenLabs 里原生生成更长的一版，不再后期拉伸**，96/192 kHz 测试页、临时 SQL 和测试库全部撤掉（`.modinfo`、工作区、本机 Mods 都清了，巨石阵和神谕的原版旁白已恢复）。
    - **新的原生录音（2026-11-20，用户指定“同样规格更长”）**：ElevenLabs 文本转语音，Eleven v4，同样的稳定度 85、相似度 75（文件名带 `s85_sim75_v4`），声音同前（英文 `Darren - Clean, Natural and Engaging`，中文 `Haoran - Deep, Calm and Steady`），WAV 48 kHz 单声道。v4 没有语速选项，所以在文本前加音频标签 `[slowly]`，在分句处加省略号来拉长；标签不会被念出来。每组花约 100 点额度（剩约 28,380）。注意界面坑：页面上留着上一轮的稳定度 30%，要先拉回 85；音色要在 Settings 的 Voice 里点 “Use”（点行只会试听）；输出格式的 WAV 选项在这个计划里是灰的，要从 History 条目的下载菜单选 WAV 48 kHz；连续下载同一条菜单有时第一下不落地，需重试。
    - **产物**（`.sorin-build/audio/elevenlabs/`，不入模组）：`en_darren_native_raw.wav` 7.71 秒（原始，-20.8 LUFS）；`zh_haoran_native_a_raw.wav` 6.27 秒（文本 `[slowly] 不会有第二株索林巨树了……至少我不知道如何重现这个过程。`）；`zh_haoran_native_b_raw.wav` 7.08 秒（文本 `[slowly] 不会有第二株索林巨树了……至少，我不知道……如何重现这个过程。`，多一个停顿）。只做增益、不再拉伸，对齐原版旁白响度：`en_darren_native.wav`（-9.7 dB，-30.4 LUFS，峰值 -12.2 dBFS）、`zh_haoran_native_a.wav`（-10.5 dB，-32.2 LUFS）、`zh_haoran_native_b.wav`（-8.6 dB，-32.2 LUFS）。旧的拉伸版（`*_t85`、`*_t75`）留着对照。**英文版已编进库部署**（库 208,582 字节，vgmstream 读回 7.707 秒；`validate_mod.py` 0 错误；工作区与部署版逐字节一致），索林巨树页的 `QuoteAudio` 就是它。中文两版还没进游戏（现在只有一个不分语言的英文库，中文版和按语言切换没做），等用户在 a / b 里选一个。
    - **用户验收（2026-11-20）：英文版没有问题；中文用浩然的 Native a（6.27 秒）**。原生录音这一版证实了：手写库 + 嵌入 ADPCM 在游戏里出声、不再有失真。
    - **中文怎么放进去：按语言流式（用户 2026-11-21 实测：巨石阵页的测试件在 `Chinese(Taiwan)` 下播出中文索林语音，已转正）**。查过：官方 `.modinfo` 里没有按界面语言触发的条件（只有 `RuleSetInUse`、`ModInUse`、`GameCoreInUse`、`ConfigurationValueMatches`），所以没法用条件动作让不同语言走不同事件。改走原版自己的做法：一个事件，声音设成“语言特定”（源位 bit 0）、流式（流类型 1，库里不放媒体），游戏按当前音频语言去 `<语言文件夹>/<媒体 ID>.wem` 找文件。`make_quote_bank.py` 生成 `TsoDST_Speech.bnk`（只有 410 字节，BKHD + HIRC）和 11 个语言文件夹里的 `376955421.wem`：`Chinese(PRC)`、`Chinese(Taiwan)` 放中文浩然 a（169,372 字节），其余 9 个（英、法、德、意、日、韩、波、俄、西）放英文 Darren（208,144 字节）。事件就是 `Play_SORIN_GREAT_TREE_QUOTE`（测试时叫 `_LANG`，转正后改回原名，`Buildings.QuoteAudio` 不用动）。vgmstream 读回：台湾中文 6.271 秒、英文 7.707 秒。
    - **测试与转正（2026-11-21）**：测试时索林页仍是嵌入英文版，巨石阵页临时指到 `_LANG` 事件；用户的音频语言是 `Chinese(Taiwan)`，听到的是中文索林语音，所以游戏确实按当前音频语言去模组的语言文件夹取流式文件。随后撤掉了嵌入的英文库（`--localized` 开关、嵌入 ADPCM 分支）、`TsoDST_Speech_Lang.bnk`、`Core/TsoDST_AudioTest.sql` 和 `SorinAudioTest` 动作，巨石阵恢复原版旁白；脚本只出一个库加 11 个语言 wem；部署 45 个文件，`validate_mod.py` 0 错误 0 提示，本机 Mods 里 `Audio/` 与工作区逐字节一致，部署版语音读回时长对（中文 6.271、英文 7.707）。**实测只覆盖了 `Chinese(Taiwan)`**；英文和其余语言走的是同一条查找路径，但没有在对应音频语言下听过。
    - **套件知识卡的缺口（教程第 11 章对照）**：(1) `register-music-bank.md` 的示例把音乐库放 `[Global]`，来自官方 DLC 的做法；对模组而言，示例工程把音乐和语音库都放 `[InGame]`，卡里没有说明两者的区别；(2) 同一张卡写“`UpdateAudio` 列 ini 加 ini 点名的每个库”，示例工程只列 ini；(3) 没有“按语言流式”的做法（同一个事件，`<语言文件夹>/<媒体 ID>.wem` 放各语言的语音，实测在台湾中文下可用）；(4) 没有时间线编辑器里给动画挂音频事件、动画时长略长于语音的做法（与奇观无关，领袖模组要用）。**已写卡（2026-11-21，套件本地提交 `fc194de`，未推送）**：`domains/audio/cases/` 五张，只写成功做法——`wonder-quote-registration`（`UpdateAudio` 只列 ini、ini 的 `[InGame]`、库放 `Audio/` 根目录、`QuoteAudio` 指向事件，同时覆盖 (1)(2)）、`quote-event-clone`（克隆 `Play_PYRAMIDS_QUOTE` 的事件链、FNV-1 ID、HIRC 对象改写表）、`ima-adpcm-media`（Wwise IMA ADPCM 容器、块结构、编码器、嵌入变体）、`language-folder-media`（对应 (3)，按语言流式）、`narration-source-prep`（原生长度出稿、48 kHz 单声道、响度对齐原版）；台账 `audio-049` 到 `audio-067`，卡的状态 `verified-ingame`（用户 2026-11-21 定：实机听到就算实测；日志里没有库加载或播放的行，所以证据条目写成 `<日期> playtest: <听到的内容>`，不引日志原文；读官方文件得出的台账行记 `verified-official`）。为让 `domains/audio` 不超过 20 项，把两张退出提示音卡搬到 `domains/audio/playback/`。(4) 的时间线挂音频还没做，等领袖模组实测。
    - **语言覆盖**：11 个音频语言文件夹各有一份语音（中文两个放中文，其余九个放英文），没有语言会无声；每份 169 到 208 KB（单声道 48 kHz ADPCM），整个旁白约 2 MB。
- **提交**：两个有我改动的仓库已在本地提交，没有推送——套件仓库 `07df03d`（四张奇观相关知识卡、两张住房案例卡、台账与索引行），白银帝国仓库 `93981f5`（索林联动：`src/Compat/TsoDSE_Compat_Sorin.sql`、`.civ6proj`、`tools/gen_civ6proj.py`）。白银仓库里其余未跟踪的 `tools/*` 和技能仓库、塞西尔仓库里的未提交改动不是我这边改的，没有动。本奇观目录不是 git 仓库，所以它的改动没有地方可提交。


## 2026-11-21 图标泛白调查（未进游戏，没动模组文件）

- **现象**：用户觉得游戏里的图标泛白，而模型贴图是饱和的绿。
- **量化**：`SUOLIN_Texture_0.png` 里叶片像素饱和度 0.64、明度 0.42；`SourceArt/SORIN_WonderIcon.png` 里的叶片饱和度 0.31、明度 0.68，已经只剩一半饱和度。七个 DDS 与这张 PNG 的颜色一致（叶片 RGB 约 161,172,124，缩放前后只差 1 到 3），所以问题不在 DDS 转换，也不在压缩（DDS 是无压缩 RGBA8），而在渲染这一步。
- **原因（已复现）**：`prepare_wonder_art.py` 用 `read_factory_settings` 之后没有设置视图变换，Blender 5.3 的出厂默认是 AgX，AgX 会把高亮压向白、同时去饱和；再加上两盏面光（1100 和 750 乘以尺寸平方）偏亮，叶片都落在高亮段。无头 Blender 用同样设置重渲，叶片统计与现有 PNG 逐项一致（161,172,124、饱和度 0.31、明度 0.68）。改成 Standard 且灯光不变会过曝发黄（叶片 184,199,112）；Standard 加灯光降到 30% 后叶片 122,144,64、饱和度 0.53、明度 0.56，接近贴图的绿。
- **候选**：`.sorin-build/icon-fix/`：`render_icon.py`（无头 Blender，Standard、灯光 ×0.3、64 采样）、`build_icons.py`（按 alpha 外接框加 12 像素边距裁正方形，预乘 alpha 缩放，复用现有 DDS 文件头；迷雾图标 38 用现有一对图拟合的亮度到赭黄色带映射）、`Textures/` 下 7 个新 DDS、对照图 `compare_old_new.png`。`prepare_wonder_art.py` 和模组里的 `Textures/` 都没动，等用户看过再替换。
- **迷雾图标**：现有 `FOW_38` 与 `38` 的亮度相关系数 1.000，是后者的亮度映射，所以主图一变迷雾图要跟着重做。

## 还差什么（2026-11-21）

1. 用户定：候选图标是否替换（替换后我改 `prepare_wonder_art.py`、换 7 个 DDS、重新部署）；英文专名（`Bertila Augustus`、`Sorinhold`、`World-Ender Society`、`high priest`、`Druid institute`、`Miracle of Nature`）是否登记；本目录是否 `git init`（排除 `.sorin-build/`、`docs/`）；套件和白银仓库的本地提交是否推送。
2. 要进游戏看：玩法效果（神秘主义解锁、城内树林 +2 食物、树林对相邻地块魅力 +1、两格内 +20 治疗，README 也写着待实机）；与白银帝国的联动和只装本模组时的日志；百科历史两段；迷雾状态的战略视图颜色；旁白在 `Chinese(PRC)`、`English(US)` 和一种其他语言下的表现；数值平衡。
3. 我能做：图标替换；三份 README 补旁白说明（中文音频语言播中文，其余播英文，语音为 AI 合成）并确认封面是否定稿；专名登记后建小表；清理 `.sorin-build` 与账号里的未验证克隆（用户删）；macOS 目前只带了 Windows 的音频文件，要么补要么在 README 写明；发布前校验（上传和推送要用户明说）。

## 2026-11-21 晚：用户定下的事和已做的事

- **用户的决定**：候选图标可以替换；英文专名不用登记；迷雾状态不再测（没法替别人的视角）；旁白只要英文是默认，不必测其他语言，中文台湾和中文大陆放中文、其余放英文；数值定为最终（290、+2 食物、+20 治疗）；套件和白银帝国仓库不推送，白银仓库我不碰；README 有就行、不用写旁白；清理 `.sorin-build`；macOS 补音频；把这些经验写进套件。
- **本目录已是 git 仓库**（`main`，`.gitattributes` 写了 `* -text`，因为音频 ini 要保住 CR LF，SDK 工具写的 `.tex`、`.mtl`、`.geo` 也是 CR LF；`.gitignore` 排除 `.sorin-build/`、`docs/`、`__pycache__/`、`*.blend1`、`ArtSource/cooker.log`）。提交均在本地，没有推送：`08a0671` 导入现状（164 个文件），`76e47c4` 图标重渲，`2ec5e69` macOS 音频与脚本切换，`28ce7e9` 战略视图源图入库。`开发状态.md` 也入库（只有 `docs/` 不入）。
- **图标已替换并部署**：`SourceArt/SORIN_WonderIcon.png` 用 Standard 视图变换、灯光 30% 重渲，叶片饱和度 0.53（旧图 0.31，贴图 0.64）；`tools/make_icons.py` 按 alpha 外接框加 12 像素边距裁方图，预乘 alpha 缩放出六个 DDS（沿用现有文件头）；`prepare_wonder_art.py` 的渲染设置同步改了。**迷雾图标改了做法**：原版 `ICON_ATLAS_WONDERS_FOW` 读的就是 `Wonders38`（与普通图集同一个文件，11 个官方迷雾图集里有 8 个这样），所以 `ICON_ATLAS_BUILDING_SORIN_GREAT_TREE_FOW` 现在指向普通的 38 像素文件，单独的赭黄色 `FOW_38.dds` 和它在 `.modinfo` 里的三处登记已删。部署后 8 个相关文件与工作区逐字节一致，`validate_mod.py` 0 错误。图标在游戏里的新外观还没人看过。
- **macOS 音频**：官方 Australia DLC 的 `UpdateAudio` 只列 `Platforms/Windows/Audio`，它的 `Platforms/MacOS/Audio` 只有一个 README 占位；工坊里 7 个带音频的模组也都只列 Windows 路径；教程第 11 章只讲 Windows。没有哪里说 Mac 怎么处理，所以照 BLP 的做法在 `Platforms/MacOS/Audio/` 放了同样的 ini、库和 11 个语言文件（13 个文件登记进 `Files`），动作仍只列 Windows 的 ini：Mac 若按当前平台映射路径就读到这份，若按字面路径就读 Windows 那份，两种情况都不会比原来差。**没有 Mac 可测。**
- **音频脚本换成套件版**：`tools/quote_bank.json` 驱动套件的 `scripts/make/quote_bank.py`（库里可放多个事件），输出与原先部署的 Windows 音频树逐字节一致；旁白母带放进 `SourceAudio/`（`SORIN_Quote_EN.wav`、`SORIN_Quote_ZH.wav`），原来的 `tools/make_quote_bank.py` 删了（git 历史里还在）。
- **清理 `.sorin-build`**：1.26 GB 降到 20 MB。送进回收站的：各种材质与地块实验（`cn6-smooth`、`canopy-…`、`matte-…`、`no-turf-…`、`flat-gloss-r8`、`material-reference`、`stock-normals`、`pillage`）、旧安装副本 `Install`、旧美术工程副本 `ArtSource`、`fbx`、`fgx`、音频里的试听与参考（`ab`、`check`、`clone-ref`、`vanilla-quotes`）、战略视图烘焙输出 `strategic-view/user`。保留：`audio/elevenlabs`（原始配音）、`audio/backup`、`icon-fix`、`cover`、`strategic-view` 的参考与预览、`housing-experiments`。战略视图的两张源图先挪进了 `SourceArt/StrategicView/`，`tools/make_strategic_view.py` 改读那里。
- **套件和技能（本地提交，未推送）**：套件 `6c15d2c`——`scripts/make/quote_bank.py`、图标渲染色彩卡、奇观迷雾图标卡、"源码管理先行"卡、奇观清单卡（台账 `art-144` 到 `art-150`、`plan-079` 到 `plan-083`）；技能仓库 `dcb7874`——铁律 13（每个 mod 目录是 git 仓库）。技能仓库里还有别处留下的未提交改动，我没碰。
- **还差**：README 三份在，但 `README.md` 第 26 行、`README_CN.md` 第 19 行、`README_EN.md` 第 19 行还写着"本城食物、树林魅力、治疗仍待实机验证"，用户说已测，是否删掉这半句待定；新图标进游戏看一眼（看过后把套件的图标渲染卡改成 `verified-ingame`）；ElevenLabs 账号里未验证的克隆由用户自己删；发布与推送等用户明说。

## 2026-11-22：旁白只留英文和中文，测其他语言的回退

- 用户要求：其他语言文件夹里的英文旁白删掉，用游戏里的语言切换进游戏，看多语言时发生什么。
- 已做：`tools/quote_bank.json` 的 `voices` 只列 English(US)、Chinese(PRC)、Chinese(Taiwan)，去掉 `fallback_voice`；套件 `quote_bank.py` 现在对没有声音的语言不写文件。Windows 和 MacOS 各剩 3 个语言文件夹，`.modinfo` 里 16 条 wem 登记已删，已部署。
- 待实测：音频语言设成法语、德语、意大利语、日语、韩语、波兰语、俄语、西班牙语时，打开索林巨树的百科页，听到的是英文、沉默还是别的；繁体中文是否读到自己的中文文件。
- 结果出来后：回退成立就把“引擎会回退到 English(US)”写进套件语言文件夹卡；不成立就把英文放回九个文件夹（改 `voices` 加 `fallback_voice: "en"` 再跑脚本）。
- 结果（用户 2026-11-22 实测）：音频语言设成日语，日语文件夹里没有文件，百科页没有声音。`AppOptions.txt` 里 `EnableFallback 1` 当时是开着的，所以串流旁白不会回退到 English(US)。
- 决定（用户）：其他语言静音可以接受，不再给它们补英文。现状就是最终状态：英语、简体中文、繁体中文有声音，其余语言静音。

## 2026-11-22：系列英文名改为 Sword of Dawnbreaker，专名照英文译本核对

- 用户发现英文译本（Atlas Studios）叫 Sword of Dawnbreaker。标识符不变（GUID、`TSOD` / `TsoDST_` 前缀、文件名、类型 ID），可见的名字都改。译本正文里没有 "Dawnbreaker" 这个词，只有作者的话里五处写 "Sword of Dawn"；新名字的依据是译本的书名和文件名，不是正文。
- 英文原文已按中文六卷的卷界切成六份，放在素材库 `小说/英文版/`，对章方法和译名表写在该文件夹的 `README.md`。英文块号比中文章号大 1（从中文第 227 章起）。
- 已改：`.modinfo` 英文名 `[Sword of Dawnbreaker (TSOD)] Sorin Giant Tree Wonder` 和简介；三份 README；封面脚本顶行 `Sword of Dawnbreaker`（封面已重做，在 `.sorin-build/cover/`，未上传）。
- 英文专名按译本改正（`Texts/en_US/TsoDST_BuildingTexts.sql`）：`Bertila Augustus` → `Beltira Augustus`；`Sorinhold` → `Sorinburg`；`World-Ender Society` → `Oblivion Association`；`high priest` → `Preceptor`；`the crystal calamity` → `the Crystal Cluster disaster`；`Druid institute` → `Druid Research Institute`；`Mana Obelisk` / `mana-net hub` → `Magic Obelisk` / `Magic Net hub`；`the Miracle of Nature` → `a miracle of nature`。`Sorin Giant Tree`、`Holy Spirit Plain`、`Cecil Empire` 与译本一致。
- 引语的英文没有改：旁白音频念的就是这句（“…how to repeat the process.”），译本原句是 “…how to recreate this process.”，意思相同；改了措辞要重做配音。署名里的名字已随上面改成 `Beltira Augustus`，旁白不念署名，音频不受影响。
- 用户定（2026-11-22，改过一次）：封面和英文标题的前缀不用全称，跟系列其他 mod 统一成缩写 `SoD`（提丰、梦境之城的封面脚本已是 `SoD: <Name>`，提丰的游戏内名字是 `[Sword of Dawnbreaker (SoD)] …`）；语音不改（引语措辞差别太小）。已做：`.modinfo` 名字改为 `[Sword of Dawnbreaker (SoD)] Sorin Giant Tree Wonder`；封面顶行小字 `Sword of Dawnbreaker` 保留，标题牌英文行改为 `SoD: Sorin Giant Tree`；封面在 `.sorin-build/cover/`，没上传。工坊英文标题上传时填 `SoD: Sorin Giant Tree`。标识符 `TSOD` / `TsoDST_` 前缀不变；中文名《黎明之剑》不变。

## 2026-11-24：本城树林食物 +2 改为 +4

- 用户实测觉得 +2 太少，改为 +4，仍然只作用于巨树所在城市（`SORIN_HOST_CITY_FOREST_FOOD` 挂在拥有者的城市上、条件是城市有这座建筑；只改了 `SORIN_FOREST_FOOD` 的 `Amount`）。
- 改动：`Core/TsoDST_Buildings.sql`、两份 `TsoDST_BuildingTexts.sql` 的描述、三份 README、本文件第 10 行。更早的记录（第 13 行“数值已定为最终”、巴比伦树林对照、2026-11-21 的决定）是当时的事实，没有改。其余数值（成本 290、魅力 +1、治疗 +20）不变。
- 状态：已过数据库加载测试并部署，没进游戏看。

## 2026-11-24：为上 GitHub 清理仓库

- 开发状态（本文件）移进 `docs/`（已被忽略，不入库）。
- 根目录只留 README ×3、`.modinfo`、`.dep`（`.modinfo` 的 `UpdateArt` 直接引用它）、`.gitignore`、`.gitattributes` 和各内容文件夹；`prepare_fbx.py`、`prepare_wonder_art.py`、`scale_wonder_fbx.py`、`export_wonder_fgx.ps1` 挪进 `tools/`，脚本里的根路径改成上一级。
- 取消跟踪（文件没删，原样搬到 `.sorin-build/stale/`，59 个，114 MB）：没有任何材质、XLP、`.modinfo` 引用的 `SORIN_Normal` / `SORIN_Gloss` / `SORIN_CanopyColor` / `SORIN_CanopyGloss` 及其 `.tex`，旧的图标包 `TsoDST_SorinIcons.xlp` 与 `ArtSource/Textures/ICON_*`，以及 `.modinfo` 没列的五个旧烘焙贴图（两个平台各五份）。`make_tree_material.py` 是已放弃的树冠贴图实验（与现行 `SORIN_Tree.mtl` 对不上），搬到 `.sorin-build/experiments/`。
- 仓库历史也重写过：上面这些文件和开发状态从所有提交里去掉了；重写前的完整备份是 `.sorin-build/backup/before-gh-cleanup.bundle`（80 MB，不在仓库里）。重写前后 HEAD 的文件树完全一致。
- 重跑过 `tools/` 里的图标、封面、战略视图脚本和套件 `quote_bank.py`，输出与已入库文件逐字节相同；`scale_wonder_fbx.py` 在新位置能跑通（这条原本还写了“与已烘焙的 `.geo` 对不上”，11-25 查过，结论见下一节）。

## 2026-11-25：核对已入库的完工树几何

- 结论：已入库的树，几何就是 `scale_wonder_fbx.py --no-turf`（沿平面切开）加 SDK 的 FBX 导出器的结果，没有另一套去草皮流程。
- 45,512 是 Blender 里把切口四边形拆成两个三角形后的数。切开后的 FBX 有 42,836 个三角形加 1,338 个四边形，共 44,174 个多边形；SDK 对四边形只留一个三角形，所以 FGX 和 `.geo` 都是 44,174。先在 Blender 里三角化再进 SDK，得到 45,512。
- 用 CivNexus6 命令行把三份 FGX 导成文本比较（顶点位置去重按 5 位小数）：

| FGX | 三角形 | 顶点记录 | 不同位置 | 最低点 |
|---|---|---|---|---|
| 已入库 | 44,174 | 45,532 | 39,150 | 0，2,835 个顶点在切平面上 |
| 现脚本 + SDK 导出器 | 44,174 | 116,214 | 39,150 | 0 |
| 删整面写法 + SDK 导出器 | 44,174 | 42,449 | 37,969 | −0.1075，1,659 个顶点在地面以下 |

- 已入库与现脚本的差别只在顶点记录：116,214 对 45,532，来自 11 月 17 日的 CivNexus6 配对 UV 与法线后重建 FBX 再导出。那一步的脚本在被清掉的 `.sorin-build/cn6-smooth` 里，`tools/` 没有。
- 试过把去草皮改成“删掉整面在切线以下的面”：根部在近景里留下零星草皮碎片，用户看后否决，脚本已还原，没提交。
- 副作用：已入库的树比完整切口少 1,338 个三角形（每个切口四边形的另一半）。游戏里近景没看出问题，没处理。

## 2026-11-29：后期科技值（化学），Linux 盒子实机

- 起因：工坊评论 xiaomao（11-27）提到贝尔提拉后来造出伺服脑，希望加科技；作者回复“XX 时代/科技之后给科技的词条不难”。
- 节点定为**化学**（`TECH_CHEMISTRY`，现代时代）。依据：卷5 第1057章，索林地区成为塞西尔帝国的生物技术中心，有三大生化实验室；Civ6 没有生物学科技，化学最近，且解锁研究实验室。备选：电脑（贴伺服脑，卷5 第1093章，原子时代，只改一个 `TechnologyType` 和文本）；卫生设备（偏医疗，和科技值不贴）。
- 效果：研究化学后，本城树林单元格再 +2 科技值（数值是我定的，可调）。实现：`SORIN_HOST_CITY_FOREST_SCIENCE` 挂城市，内层 `SORIN_FOREST_SCIENCE` 的地块条件为树林加 `REQUIREMENT_PLAYER_HAS_TECHNOLOGY`。中英描述、README ×3、`.modinfo` 简介已更新。提交 `81936bc`，已推送。**工坊还是 11-25 的版本，没上传。**
- 静态检查：`validate_mod`、`loc_audit`、`modifier_lint`（只扫入库文件）、`lua_lint` 通过；`db_load_test` 语句错误 0、新增外键违例 0。
- 实机（盒子，风云变幻，图拉真）：
  - 建成后、化学前：树林食物 2→6，科技值 0。
  - 发化学科技：本城树林科技值 0→2（立即）；市中心和第二座城的树林为 0。过回合后城市科技明细出现“+6 来自开发过的单元格”。
  - 砍树归零，重种恢复；拆奇观归零；先有化学再建巨树立即 +2；读档保持；百科页中文描述和图标正常。
  - 魅力：过回合后树林与市中心魅力上升（建成当回合不刷新）。
  - **旧版存档里已经建好的巨树拿不到新效果**（只挂原来 4 个修正，过回合也一样）；同一旧档里重建后 6 个修正全挂上。更新说明里要写明。要不要用 Lua 给旧档补挂，待定。
  - `Database.log` 无索林相关报错（只有别处的 `LocalizedText` 唯一键重复）。治疗效果这次没测。英文描述没在游戏里看。
  - 测试存档和自动存档已删，`TutorialLevel` 已改回 1。
- 套件卡：`domains/modifier/cases/city-feature-yield-after-tech.md`（台账 modifier-102、103），套件提交 `085f876`，已推送。“旧档里已建建筑拿不到新 `BuildingModifiers`”属踩坑卡，按约定先问用户，没写。

## 2026-11-29：找丢失的 UV/法线配对脚本

- **没找回。** 查过：git 历史（含清理前的 bundle）、`.sorin-build`、全部仓库与套件、整个 home 目录、盒子上的会话记录。只在 11-22 的列目录输出里见到文件名：`cn6-smooth/export_arrays.py`、`make_compatible_fbx.py`、`fbx-arrays.npz`、`control.cn6`、`control.fgx`。11-17 那次工作的会话记录不在盒子上。
- 还有希望的地方：Windows 回收站（11-22 是送进回收站的）；11-17 做这步的代理在 Windows 上的会话记录。
- 套件 `model3d/fgx-shading-checks.md` 有文字做法，可照它重写。
- 流程、能否在盒子跑、缺口和验收数字写在 `tools/README.md`（入库）。
- 不受影响的部分：改材质、`.ast`、ArtDef 后重新烘焙直接读已入库的 `.fgx`。

## 2026-11-29（第二轮）：节点改为电脑，重写配对脚本

用户 4:10、4:12 的决定：节点改「电脑」（覆盖上一节的化学）；不给旧存档补效果，更新说明里提一句；踩坑卡先不写；回收站已清空，原版脚本找不回，重写；Blender 用盒子上的 Steam 版 5.3。

### 后期科技值改为电脑

- `TECH_COMPUTERS`（原子时代）。依据：卷5 第1093章的伺服脑，第1393章“合成脑是索林巨树培育出来的生物计算单位”。效果仍是本城树林 +2 科技值。
- 百科新增 `..._HISTORY_PARA_3`（中英）：生物技术中心、合成脑、伺服脑、生化工厂。依据卷5 第1057、1093章、1301章，改写，无逐字引句。英文用译本写法 `biotechnological center`、`synthetic brain`、`servo brain`。**这段是我顺手加的，不想要就删。**
- 旧存档说明写进 README ×3；工坊更新说明草稿在 `WORKSHOP_UPDATE.md`（入库）。提交 `a5056bd`。工坊未上传。
- 实机（风云变幻，图拉真）：研究前 0；只发化学仍是 0；发电脑后本城三块树林 +2，对照格和另一座城为 0；过回合城市明细 +7（树林 6，礁石自带 1）；百科页中文正常。静态检查和数据库回放通过。测试存档已删，`TutorialLevel` 已改回。

### 配对脚本重写（提交 `10bdc71`）

- `tools/export_arrays.py`、`make_compatible_fbx.py`、`check_fgx.py`、`fgx_to_cn6.cs` / `.sh`；用法、验收步骤和判定标准在 `tools/README.md`。
- 盒子能读 `.fgx` 了：塞西尔工作区的 CivNexus6 在 Proton 的 Wine 下跑（小加载器绕开启动函数），缓存和前缀在 `~/.cache/fgx_to_cn6`。
- 自检：重建 FBX 的预测结果对已发布树 PASS（44,174 面；记录 44,659 对 45,532）；树苗标定与真实转换结果一致（48,503 对 48,502）；两个反向样例按预期 FAIL。
- **未验证**：重建 FBX 经 SDK 转换这一步（只能 Windows），以及之后的 `.geo` 计数修改、烘焙、进游戏。
- 顺带发现（未修）：已发布的施工树苗法线方向错，六根木架每根只有 6 个三角面（应 12 个）。只从数据确认，没在游戏里看。
- 套件 `model3d/fgx-shading-checks.md` 补了实测的转换规则和 Linux 读法（台账 model3d-049、050）。

## 2026-11-29（第三轮）：修施工状态模型；发现它在地图上看不到

用户 13:51 的决定：百科合成脑段落保留；修已发布的施工状态模型（树苗法线、六根木架 6→12 面），盒子能做的做完，Windows 步骤写进 `tools/README.md` 和 Windows 待办。

- 脚本支持一个 FBX 多网格：节点变换烘进顶点，`--split-quads` 把四边形拆成两个三角面。完工树的结果不变（记录 44,659）。
- 自检：7 个施工网格的预测结果对源数据 PASS（树苗 50,000 面、记录 48,508；木架各 12 面、24 条，等于 `.geo` 现值）；已发布版对源数据 FAIL；树苗标定仍一致。**SDK 转换没跑过。**
- 直出流程在四边形上的错法已逐角证实（木架）：每面只出一个三角形，UV 按固定 3 角步长读。
- **施工模型在地图上看不到**（盒子，风云变幻，DX12，图拉真）：正常开工、进度 100 / 232 / 235（共 290）、过回合、读档，画的都是完工树（与 Blender 渲染对照：宽扁树冠、无草皮底座、无木架）；同一局里金字塔 100/220 正常显示半成品。证据图在 `.sorin-build/construction-check/`。原因未定（推测完工动画时间线缺可见性关键帧）。11-15 记录的“开工时出现施工树苗”与此矛盾。
- 另：`CreateIncompleteBuilding` 放出的画面也是完工树，不能当施工外观的测试办法；用 `tools/construction_view*.lua`。
- 提交 `59b2ed4`，已推送；`docs/windows-todo.md` 开始入库（`docs/` 其余仍忽略）。系列技能 `devbox.md` §6 加了一行。测试存档已删，`TutorialLevel` 已改回，游戏已关。
- **待用户定**：要不要让施工模型显示出来（需要 Windows 上做时间线动画，工作量没评估），还是保持现状。

## 2026-11-30：旁白换女声，施工模型在 Windows 转换烘焙

- 旁白改女声（用户定：贝尔提拉是女性，推翻 11-19 的“用男声”）。ElevenLabs Eleven v4，稳定度 85、相似度 75，WAV 48 kHz：中文 `Hua Feng`，英文 `Lauren B - Romantic, Polished & Calm`。
- 文本不带任何语速标签，标点同游戏内引语。试过 `[slowly]`、`[quickly]`、`[very fast]`；用户要的提速只有加速标签做得到，听感不对，定用无标签版的第一条（a）。去掉 `[slowly]` 本身几乎不改变时长。
- 母带：`SourceAudio/SORIN_Quote_ZH.wav` 5.80 秒、`_EN.wav` 6.85 秒；只做增益，响度对齐原来的两条（-32.2 / -30.4 LUFS）。原始四条在 `.sorin-build/audio/elevenlabs/*huafeng*`、`*laurenb*`；男声母带备份在 `.sorin-build/audio/backup/male-narration/`。
- 施工模型：SDK 转换三条验收 `PASS`（树苗 48,503 条记录，木架各 24，完工树 43,548）；只替换了施工模型，新旧 BLP 的差异只来自它们（提交 `134ba4a`）。
- Windows 实机：进度 100/290 时画的是完工树。测试局的自动存档已从备份还原。
- 待用户实测：见本次交给用户的测试清单。

## 2026-11-30：用户实测结果与决定

- 实测通过：本城树林 +4 食物；新图标（生产列表、城市面板、完工弹窗）；研究电脑后本城树林加科技值、别的城不加（测时 +2）；完工树树冠、树干、树根无黑面或断裂；中英文女声旁白。
- 改动：后期科技值 +2 改 **+6**（电脑已是大后期，+2 太低）。+6 未进游戏看。
- 决定：施工中看不到树苗，不做树苗状态，保持现状。

## 2026-12-09：巨树地块的森林能不能保住（#66，盒子实测）

- 环境：Linux 盒子，只装本 mod，罗马，Lua 走调试端口。证据在盒子的 `~/Workspace/probe-1209-sorin-forest/`，套件卡 `domains/content/districts/wonder-keeps-feature.md`。
- 官方奇观放在森林或雨林地块上，落成后地貌保留，过两回合还在：玛哈菩提寺（森林）、奇琴伊察（雨林）、大图书馆（森林，无 `Building_ValidFeatures` 行）。奇观用 `CreateIncompleteBuilding(…,100)` 造，没走生产队列和放置界面。
- 巨树落成在无地貌草原：`TsoDST_SorinForest.lua` 的 `turned into Woods` 日志出现，地貌变森林，过一回合、存档读档后仍是森林。界面有弹窗时落成事件推迟，不关弹窗一分钟后还没跑。
- 去掉森林后（`SetFeatureType(-1)`）回合内不会回来，读档时脚本补回；奇观和区域不受影响。
- 建造者在巨树地块和玛哈菩提地块上的「移除森林」检查为 false，普通森林地块（有采矿术）为 true。
- 奇观地块的地块产出为 0/0/0，森林在也一样。巨树的本城森林食物和科技修正读不到这块地；巨树自己那块地的食物是否生效，本轮没有判定。
- 没测：火山、冰类随机事件对奇观地块的作用；生产队列加放置界面完成巨树时引擎是否先拿走地貌；与白银同局时两份脚本一起跑。
- 方案和待 Dylan 选择的项见 #66，没有改代码。
