# BATCH-01-INTEGRATE 整合回执

2026-11-09。Codex 原生整合代理 `/root/integrate`。源码基线 `main@d82ad94c069eb19ae8a31141ccc58bacece1a319`，候选为本轮工作树生成的隔离包。主工程可复现，已通过整合侧离线门槛，交独立 QA。

## 候选身份

| 项目 | 值 |
|---|---|
| 候选目录 | `C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/BATCH-01-INTEGRATE/evidence/build/Mods/TSODSilverEmpire` |
| Mod GUID / version | `ee886c1e-b449-4f75-8fd6-c130914b33d6` / `1` |
| Project GUID | `a4269b48-43b7-4815-af9e-06d961171d13` |
| `TSODSilverEmpire.modinfo` SHA-256 | `d9d2da2b22147ef4b321d25ff4b885acef7bbbd26c107d393d05fb2f3e52dc78` |
| `TSODSilverEmpire.dep` SHA-256 | `c6988d0ec384253f2fea93af88bdb0b918e179f05e29e81f4396b2ac0c0c120b` |
| [65 文件 SHA-256 清单](evidence/candidate.sha256)自身 SHA-256 | `66373f7140ebc12b663583dab12ce2978cd7629afd743c5c96800623b29dc9fa` |
| 坠毁 AI 与双语文本 | Commands `6ef651af3a26af8be24c6314f72e79577855865cd5b31cb3d247fc8636f926ee`，外交 `92051e6ca78ba5299139e516136f79c22fcd2d01e7f53cc06c687d0d99390df3`，百科 `d317bd33107cf0dbc57e3a8ec14f1012633ac37ef0f3b64d61f90c931c2944d5` |

`evidence/pre/Mods/TSODSilverEmpire` 为较早的预检副本，只用于独立验证 SDK 和装包步骤。用本表身份识别本轮正式候选。

## 工程登记

- `tools/gen_civ6proj.py` 生成 53 个 Content 项。议程/原生 AI 在 WP1 类型和其他 Core 内容之后按 LoadOrder 16110 载入。宗教配置 SQL 仅 FE UpdateDatabase，开关及宗教文本均注册 FE/IG UpdateText。宗教数据、颜色、图标独立使用 `TsoDSE_AmornReligion`，即 XP2 且 Game/TSOD_SILVER_AMORN_RELIGION 值为 1，避开通用动作。
- 最终版对白和百科各一次登记至 IG UpdateText。新增 `src/Core/TsoDSE_Leader_Pedia.sql`，按官方 `01_GameplaySchema.sql:1912–1917` 登记 LeaderQuotes 与双语引语，不使用音频。正式候选的 SQL 副本已跑到此行。加载说明仍用官方按 LeaderType 取 LOC 的默认分支，待实机。
- 白银私有文明及领袖图集 FE/IG 均登记，两个旧越南图标别名移除。两个 WP7 独立 UI 上下文按官方 Babylon `Heroes_Files_MODE` 的例子，将同名 XML 与 Lua 均加入现有顺序的 `ImportFiles`，`AddUserInterfaces` 仍各只加载 XML。该登记修复的上下文和建塔按钮待实机。
- Art.xml 顶层改为 `TSODSilverEmpire`，使 SDK 实产 .dep 与 manifest 的两个 UpdateArt 同名。按执行回执补 ArtDef 消费者，清除预留但不存在的自有 ArtDef 与包路由，保持三个已产私有 BLP。没有复制 SDK 或第三方 Art 源入候选。WP11 原版外部引用继续走原版依赖。
- SDK 无越南包 pantry，会在 cook 清除先祖林地借用的保护区地标路径并置换战略视图。在生成器中用工程专用 `RestoreAncestralGroveArt` 的 `AfterTargets="Build"`，仅在 SDK 输出目标内 .dep 和 Districts 文件在位时，用已核对的源码原字节恢复这一文件。最终包的 `Districts.artdef` SHA-256 `327c343920f48cffb06597b2b279dd61b7d2b14e5aa69a7b962df5f19fc4398f` 与源码一致，DEP、七份 ArtDef、六份 BLP 与四份忠诚度共享纹理全实际生成。
- `docs/ids.md` 已登记宗教开关、议程、原生 AI、图集、外交/百科、Art 及 `TSOD_SILVER_CRASH_TXN_TURN`。Commands 对外接口沿用 WP7 三项，AI 评估仅脚本内部。

## 复现及结果

1. 仓库根运行 `python -B tools/gen_civ6proj.py` 和 `python -B tools/gen_civ6proj.py --check`，后者返回 up to date。按 SDK 的相对 Art.xml 行为，从实际 `src` 目录运行 `python -B -X utf8 <civ6-modding>/scripts/make/build_mod.py <绝对 TSODSilverEmpire.civ6proj> --to <本单 evidence/build>`。受限启动器在执行单已复现 9020，正式候选在本机 SDK 权限构建，未写真实 Mods。见 [build.log](evidence/build.log)。
2. `python -B docs/dispatch/BATCH-01-INTEGRATE/evidence/check_candidate.py` 核对 DEP 路由、实际艺术文件、FE/IG 动作唯一性、配置隔离、两个上下文和源码哈希，并产清单。七份 ArtDef 解析通过，无 TB_ERROR 或 _MissingArt。见 [candidate.log](evidence/candidate.log)。
3. `validate_mod` 0 错误、0 提示。20 个 ArtDef、BLP、XLP 和共享纹理等由 .dep 间接使用，工具列为参考。 `loc_audit` 识别 209 个项目 LOC，简中、英文均 209。XP2 `modifier_lint` 0 错、2 提示，提示是游戏原版的 `PLAYER_DECLARED_FRIEND` 与 `PLAYER_FRIEND_DENOUNCED`。 `lua_lint` 0 错、26 提示，归于 ExposedMembers 与本地事件的联机范围，须实机检查同步。见 [结构](evidence/validate.log)、[本地化](evidence/loc-audit.log)、[修正](evidence/modifier-lint.log)、[Lua](evidence/lua-lint.log)。
4. 从仓库根用 `luajit tests/<文件>` 重跑五套：run_tests 80、wp6_wp8 74、wp7_ui 28、wp7_wp4 104、wp9_ai 28，通过 314，失败 0。UI 桩的 fallback stack 和 Lua 日志属于桩情景。
5. 对实际候选用 `db_load_test.py <候选目录> --cache "C:/Users/xegna/AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Cache/DebugGameplay.sqlite" --prefix TSOD_SILVER --prefix TsoDSE --prefix TSOD_BELSETIA`，启用组 12 个 SQL，附 `--skip TsoDSE_AmornReligion` 的停用组 11 个，两组 0 SQL 错、0 新 FK。将临时目录指向本单 `evidence/sqltmp`，原缓存只读。见 [开启](evidence/sql-on.log) 和 [关闭](evidence/sql-off.log)。
6. 复跑 WP9-DATA 的分库模拟，三组 GS 开/关、标准规则集开启的宗教、时刻、颜色、alias 数量分别 1/0/0，前端配置与双语通过。复跑对白核对，41 模板、68 外交/百科 tag、双语与引语副本通过。这些是配置和 SQL 形状验证，游戏实际判断 criteria 与模板待 QA。见 [配置及颜色/图标](evidence/config-colors-icons.log)、[对白](evidence/dialogue-supplement.log)。

## 待集中实机

- 风云变幻、迭起兴衰、越南与忽必烈包，先白银单开。对照两端 UpdateArt 实际加载同一 .dep；进图、过回合、读档，读取两个 UI context 和 Lua 初始化日志。测试国徽、肖像、中性外交立绘、加载文字与忠诚度透镜，并核对先祖林地三种状态、要塞、GDR 占位和巨石阵占位。
- 同候选开关各一场，核对配置、局内宗教列表/图标/颜色/时刻和 Modding.log。外交测试初见、问候、代表团/使馆、议程友好与谴责，双方语言分别检查百科引语与加载文字。高文定向问候尚无已证实按对手派发链。
- T06 核对真实按钮链和行动力。T10–T13/T15/T16 核对 AI 确定性、执行限界、坠毁回合锁、只触发一次花园/战吼及多环境同步。AI-002 不在外交不确定、友伤或中立波及时执行，阈值为本轮保守策略。最终行为待引擎验证。
- 群星圣殿整舰 v012、微笑动态切换、宗教专用正式图标及 3D 透镜不在本候选。地图当前为已交回执中的官方占位。所有实机依赖与 `verified-ingame` 提升均待新局及日期日志。

整合单未部署、未启动游戏、未写 Git index。
