# 发布清单：白银帝国（首次发布）

> **状态：未发布。** 没有 Dylan 明确点头不上传（#8）。
> 版式照 [系列发布规范](../../../docs/release.md)；上传器的硬性要求与已知现象见套件 `domains/publish/index.md`。
> 文案文件：`README_EN.md`（工坊英文简介）、`README_CN.md`（工坊中文简介）、`README.md`（GitHub），都在 mod 根目录。

## 0. 身份（发布后永远不改）

| 项 | 值 |
|---|---|
| Mod GUID | `ee886c1e-b449-4f75-8fd6-c130914b33d6` |
| ProjectGuid | `a4269b48-43b7-4815-af9e-06d961171d13` |
| 工坊条目 | 还没有（新建条目后回填） |
| `<Homepage>` | 空（拿到条目号后回填） |
| `ModVersion` | 1 |
| 依赖 | 风云变幻、迭起兴衰 |
| 作者 | `Brus Gwyn Fuchkyo`（`.civ6proj` 的 `<Authors>`） |

## 1. 封面

三张在 `art/generated/`（不进 Git），`tools/make_cover.py` 生成。

| 文件 | 尺寸 / 大小 | 用在哪 |
|---|---|---|
| `TSODSilverEmpire_cover_square.jpg` | 1024×1024，377 KB | 上传器的预览图 |
| `TSODSilverEmpire_cover_wide.jpg` | 1920×1080，696 KB | 工坊页面图集 |
| `TSODSilverEmpire_cover_banner.jpg` | 1920×950，542 KB | 系列合集横幅备用 |

- [ ] Dylan 定稿（#7）

## 2. 截图（1920×1080，新开局，只开系列 mod）

主要几张用英文界面，补两张中文。另有中英各 4 张图文展示卡（`tools/make_workshop_cards.py`，输出到 `art/generated/workshop/`），传图集时与截图一起用。

| # | 场景 | 要拍到什么 | 语言 |
|---|---|---|---|
| 1 | 选择文明 | 女皇立绘、文明能力与特色项说明 | 英 |
| 2 | 载入画面 | 女皇前景与王城背景 | 英 |
| 3 | 王城周边 | 建在树林上的先祖林地与区域、古代制造站 | 英 |
| 4 | 监视塔 | 境外的监视塔和林海游侠 | 英 |
| 5 | 群星圣殿 | 地图上的圣殿，单位面板带「群星的落幕」按钮 | 英 |
| 6 | 外交画面 | 女皇立绘与台词 | 英 |
| 7 | 誓约石环 | 完工弹窗或地图上的石环 | 英 |
| 8 | 静谧花园 | 完工弹窗 | 英 |
| 9 | 文明百科 | 白银文明页 | 中 |
| 10 | 白银账本 | 报告列表里的账本窗口 | 中 |

- [ ] 拍齐

## 3. 标题与标签

| 项 | 填什么 |
|---|---|
| 英文标题（上传器） | `SoD: Silver Empire` |
| 中文标题（网页端） | `黎明之剑：白银帝国` |
| 标签 | Mod、Gathering Storm、Civilizations、Leaders；不勾 Base Game |

游戏内模组列表的标题是 `[Sword of Dawnbreaker] Silver Empire Civilization` / `《黎明之剑》白银帝国文明`（`tools/gen_civ6proj.py` 的 `MOD_TEXT`）。

## 4. 简介

| 项 | 值 |
|---|---|
| 英文字符数 | 6834（上限 8000） |
| 英文里的非 ASCII 字符 | 开头的 `↑` 和作者名「远瞳」 |

上传器只收 ASCII：上传时简介先填一句纯英文，传完到网页端整段粘 `README_EN.md`，再添中文标题和 `README_CN.md`。

- [x] 中文简介 Dylan 已改定
- [ ] Dylan 过目英文简介

## 5. 上传前

| 步 | 做什么 |
|---|---|
| 1 | 从干净的提交构建：`build_mod.py mods/silver-empire/src/TSODSilverEmpire.civ6proj --clean` |
| 2 | 对部署目录跑 `validate_mod`、`loc_audit`、`modifier_lint`、`lua_lint`、`restore_cooked --check` |
| 3 | `db_load_test.py --prefix TSOD_SILVER --prefix TsoDSE --prefix BELSETIA --prefix SOLDRIN`（`SOLDRIN` 用来清掉本机缓存里英雄模式对局留下的行） |
| 4 | `tests/*.lua` 用 LuaJIT 全跑；`wp9_ai_tests` 缺 `GetRouteType` 桩，是已知的测试问题 |
| 5 | 盒子用这份包新开一局验收，下面「验收时一起看」的项都看掉 |
| 6 | Steam 客户端切英文 |

验收时一起看：

- [ ] 开局设置立绘、载入前景、领袖头像、外交三种表情、誓约石环图标描边（见 [windows-todo](windows-todo.md) 第二部分）
- [ ] 静谧花园百科页右栏的前置建筑图标（#62）
- [ ] 载入旁白的音量与听感（Dylan 听）
- [ ] 上传前修 #63（自然之神信仰百科图标偏上），或决定带着发

2026-12-09 在提交 `a1840ee` 上试跑过第 1–4 步：204 个文件、192 MB，没有开发文件混进包；静态检查 0 错误（`modifier_lint` 有 1 条动态语句没查到）；数据库载入 0 语句错误、0 新增外键违例；Lua 测试除第 4 步那一组外全过。

## 6. 上传与上传后

1. 上传器新建条目，选方图封面，标题填英文。
2. 网页端：贴中英标题和简介，传截图，设为公开。DLC 依赖写在简介里（工坊不能把 DLC 设为前置条目）。
3. 把条目加进系列合集 3830009835，合集简介补上白银。
4. 记下条目号，回填 `<Homepage>`、`README.md` 的 Installation 与徽章，再传一个版本。
5. 订阅版装到盒子上验收一遍。
6. 塞西尔与索林的简介下次更新时提一句同开白银的联动。

## 7. 可选（不挡发布）

- 繁体中文简介与文本人工过一遍专名。
- 缩包：界面贴图占大头，Windows 与 macOS 各一份。

## 没能确定的

- 多人联机、热座没测过，工程却声明支持。发布前测一次，或在 `.civ6proj` 里改成不支持。
- AI 玩白银的文化偏强（单局第 101 回合 210 / 回合，同局另两家 109 和 49），决定是暂不压。
- macOS 的包没有在 macOS 上验证过。
