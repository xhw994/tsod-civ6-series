# WP10-12-ART-001 执行回执

2026-11-08（America/Vancouver）。Codex 原生执行代理 /root/art_2d。基线 main@d82ad94c069eb19ae8a31141ccc58bacece1a319。工作目录 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire。源码交付完成，隔离 SDK cook 与离线校验通过，集中实机验收待办。独立验收以整合后的新候选为准。

## 交付

- WP10 A01 从选定的白银国徽黑剪影制作可着色白色透明图。文明 13 个尺寸为 22、30、32、36、44、45、48、50、64、80、128、200、256，ID ICON_CIVILIZATION_TSOD_SILVER_EMPIRE，私有图集 ICON_ATLAS_CIVILIZATION_TSOD_SILVER_EMPIRE。每尺寸一个 1×1 DDS/TEX，保留原轮廓。
- WP12 A02/A03 中性和头像。贝尔塞提娅选人/载入立绘均为 712×1024，近身裁切。外交中性保留素材整个宽度，825×1024，Leader_Fallback 带 mip，FallbackLeaders.artdef 给 LEADER_TSOD_BELSETIA_MORNINGSTAR 登记 DEFAULT。头像头部居中、无描边圈，尺寸 32、45、48、50、55、64、80、256，ID ICON_LEADER_TSOD_BELSETIA_MORNINGSTAR，私有图集 ICON_ATLAS_LEADER_TSOD_BELSETIA_MORNINGSTAR。
- WP12 A04/A05 从已选的《正在飞过森林上空的尘世黎明号》裁取森林和飞船画面，裁切止于源图标题上方，选人和加载背景 1920×960，外交背景 1920×1010。保留原图与设定身份。登记使用现有 Config/LoadingInfo/DiplomacyInfo 的 5 个贴图名，见 TsoDSE_UITextures.xlp。中性外交使用 FALLBACK_NEUTRAL_LEADER_TSOD_BELSETIA_MORNINGSTAR。
- A20 以同一白银国徽制作忠诚度警告 LOYALTY_OVERLAY_TSOD_SILVER_EMPIRE（512×512）及压力图记 LOYALTY_PRESSURE_TSOD_SILVER_EMPIRE（128×128）。官方 America 的 HexModelGeo/PipModelGeo 与参数保留，替换 LensMaterial 和 UILensOverlayTexture，使用独立 .ast/.mtl。Overlay.artdef 只添加白银两条绑定，合并后其他文明条目保留。
- 68 个交付源文件的绝对基准目录为本工作目录。逐路径、字节数与 SHA-256 见 [candidate-sha256.tsv](evidence/candidate-sha256.tsv)，清单 SHA-256 为 1965FF6438A015BEC2961E782BB0949AF21052E17183691E0566958E51847ED9。已逐文件与隔离 cook 输入对比。资产总览见 [asset-preview.png](evidence/asset-preview.png)。派生操作保留在 evidence，源素材只读。

## 整合要求

- 在 src/Icons/TsoDSE_Icons_Aliases.sql 中撤下白银文明和贝尔塞提娅两项越南别名。保留其他临时别名。两端 UpdateIcons 加载 Icons/TsoDSE_Icons_Civilization.sql，且两端 UpdateArt 加载同一 TSODSilverEmpire.dep。
- 将 Art.xml 顶层 ID/name 改成 TSODSilverEmpire，GUID 不变。若保留原带空格的显示名，SDK 会输出 TSOD Silver Empire Civilization.dep，而 .modinfo 两个 UpdateArt 都引用 TSODSilverEmpire.dep。本单隔离副本已实际复现并修正。
- Art.xml 的 UI consumer 依赖 UITexture/TsoDSE_UITextures，LeaderFallback consumer 加载 FallbackLeaders.artdef 并依赖 LeaderFallback/TsoDSE_LeaderFallbacks，Overlay/RangeArrows/UILensAsset consumers 加载 Overlay.artdef，UILensAsset 库登记 TsoDSE_UILensAsset。去掉不存在的 ArtDef 和 XLP 包引用，包括没有实际产物的 TsoDSE_UILensReligion、TsoDSE_StrategicViewReligion。
- 原工程生成器可发现本单 2 个 ArtDefs、3 个 XLPs 和 1 个 Icons SQL。Textures/Assets/Materials 是 pantry 输入，隔离 SDK 实测无需给这些资产单独添 Content 行。打包时保留 Platforms 各自 BLPs/SHARED_DATA 下 2 个忠诚度贴图。
- SDK 构建命令在 .civ6proj 所在的 src 作 cwd。运行 python -B -X utf8 <civ6-modding>/scripts/make/build_mod.py <绝对 .civ6proj> --to <隔离游戏用户目录>。本宿主需正常权限运行 cooker。构建要按实际 .dep、BLP、SHARED_DATA 和 cooked ArtDef 检查，MSBuild 状态本身无法发现被 IgnoreExitCode 忽略的失败。

## 离线自测

- [验证日志](evidence/verification.log) 对官方 Base/Assets/Database/IconManager.sql 空库回放本单 SQL。外键通过，21 个 atlas 行、2 个 IconDefinitions、所有 Filename 与 XLP 名一致。29 对 DDS/TEX 的尺寸、DDS 头和 mip count 一致。国徽非透明像素全白。3 个 XLP 含 29 项，共 26 个 UITexture、1 个 LeaderFallback、2 个 UILensAsset。核对 A20 AST→MTL→TEX 引用。
- [独立副本 SDK cook 日志](evidence/qa/msbuild-final-cook.log) 6 次 XLP success。实际输出 TSODSilverEmpire.dep 14,304 bytes，SHA-256 38EEFC2E77A67FBAA709428FBEBB5FB02782D47C56E4FCF40A3FCCA340ECF836。Windows 与 MacOS 各 3 个 BLP，UI 27,194,880 bytes、Fallback 4,539,904 bytes、UILens 93,696 bytes，另各有 2 个共享忠诚度纹理。验证 manifest 两端路径存在，cooked ArtDefs 的包与条目均解析到自己的 XLP。隔离 .modinfo SHA-256 5296A9B3BDC4B834C582F1E840AD394EAF9C038E1F4374BCBF6CD5FC51CBADE0。
- validate_mod.py 对隔离产物返回 0 错误、0 提示。restore_cooked.py --check 返回 0 项待处理。实机日志尚无。沙箱启动 cooker 失败为 Win32 DLL 重定位/9020，正常权限的隔离目录复测已解决。真实 Mods、共享 .civ6proj/.Art.xml、Git index 无本代理写入。

## 待测及证据分级

1. A01/A03。风云变幻的领袖选择、开局加载和局内旗帜/排行榜里看白银国徽和头像。国徽应由玩家配色上色，头像不显示越南或默认图。检查 FrontEnd 和 InGame 两端的同候选 Modding.log 及 UI 日志。
2. A02/A04/A05。人类选白银确认选人和载入使用各自的前景、背景；另局选其它文明、安排 AI 贝尔塞提娅，初次接触打开外交，核对中性人物、森林背景、无 Cleopatra/Roosevelt fallback 或 DataError。变更分辨率复核裁切。
3. A20。Expansion1 的 Overlay.artdef 定义 LoyaltyLensArrows 和 LoyaltyWarning_CIVILIZATION_AMERICA，SDK Shared pantry 同名模型分别引用 HexModelGeo/PipModelGeo，属官方证据。技能 domains/art/illustrations/loyalty-binding-chain.md 的自定义绑定步骤目前仍是 verified-3rdparty。本单只能补 SDK cook 证据。集中验收时安排邻近白银与其它文明城，打开忠诚度透镜检查白银输出的压力箭头/标记，再让受外国人口压力的白银城进入低忠诚，核对警告徽记与其他文明不受影响。留截图、同场 ArtDef.log 和对应触发日志，实际通过再按精确场景提 verified-ingame。
4. A22 微笑。隔离 DDS/TEX 已做，见 [unbound-happy](evidence/unbound-happy/)。Base/DLC 官方静态 FallbackLeaders.artdef 只有 DEFAULT 动画图绑定。DiplomacyActionView.lua 有 HAPPY_IDLE/NEUTRAL_IDLE/UNHAPPY_IDLE 队列，尚无证据表明它为静态立绘选择另一个贴图。本单未将微笑包进工程。后续最小探针是在单独候选上观察外交开心态的回调和静态贴图切换，证实可以安全切换再接入。
5. 技能 domains/build/cooker/check-staged-output.md 的打包核查为 verified-3rdparty。用本单的离线日志只补构建证据，保留原标级。运行机制和未获源图的其他 WP10 项目继续保持待测/待素材。
