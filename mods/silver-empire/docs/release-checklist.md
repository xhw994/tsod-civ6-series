# 发布清单：白银帝国（首次发布）

> **已公开发布**：工坊条目 <https://steamcommunity.com/sharedfiles/filedetails/?id=3853790478>，线上是版本 2（2026-12-10 02:45）。
> **版本 3 待上传**：英雄模式下兼容“工人劳动力查看助手”（Better Builder Charges Tracking），盒子实机验证通过（[test-log](test-log.md) 第四十八轮）。没有 Dylan 明确点头不上传（#8）。
> 版式照 [系列发布规范](../../../docs/release.md)；上传器的硬性要求与已知现象见套件 `domains/publish/index.md`。
> 文案文件：`README_EN.md`（工坊英文简介）、`README_CN.md`（工坊中文简介）、`README.md`（GitHub），都在 mod 根目录。

## 0. 身份（发布后永远不改）

| 项 | 值 |
|---|---|
| Mod GUID | `ee886c1e-b449-4f75-8fd6-c130914b33d6` |
| ProjectGuid | `a4269b48-43b7-4815-af9e-06d961171d13` |
| 工坊条目 | 3853790478 |
| `<Homepage>` | 工坊条目页 |
| `ModVersion` | 3 |
| 依赖 | 风云变幻、迭起兴衰 |
| 作者 | `Brus Gwyn Fuchkyo`（`.civ6proj` 的 `<Authors>`） |

## 1. 封面

三张在 `art/generated/`（不进 Git），`tools/make_cover.py` 生成。

| 文件 | 尺寸 / 大小 | 用在哪 |
|---|---|---|
| `TSODSilverEmpire_cover_square.jpg` | 1024×1024，371 KB | 上传器的预览图 |
| `TSODSilverEmpire_cover_wide.jpg` | 1920×1080，688 KB | 工坊页面图集 |
| `TSODSilverEmpire_cover_banner.jpg` | 1920×950，543 KB | 系列合集横幅备用 |

- [x] Dylan 定稿（#7）

## 2. 截图（1920×1080，新开局，只开系列 mod）

主要几张用英文界面，补两张中文。另有中英各 4 张图文展示卡（`tools/make_workshop_cards.py`，输出到 `art/generated/workshop/`），传图集时与截图一起用。

| # | 场景 | 要拍到什么 | 语言 | 素材 |
|---|---|---|---|---|
| 1 | 选择文明 | 女皇立绘、文明能力与特色项说明 | 英 | `01_选择文明_en` |
| 2 | 载入画面 | 女皇前景与王城背景 | 英 | `02_载入画面_en`（开始按钮压住两行特色项，见 §5） |
| 3 | 王城周边 | 建在树林上的先祖林地与区域、古代制造站 | 英 | Windows 的 Steam 截图（中文界面） |
| 4 | 监视塔 | 境外的监视塔和林海游侠 | 英 | `04_监视塔_en` |
| 5 | 群星圣殿 | 地图上的圣殿，单位面板带「群星的落幕」按钮 | 英 | `05_群星圣殿_en` |
| 6 | 外交画面 | 女皇立绘与台词 | 英 | `06_外交_en` |
| 7 | 誓约石环 | 完工弹窗或地图上的石环 | 英 | `07_誓约石环_en` |
| 8 | 静谧花园 | 完工弹窗 | 英 | `08_静谧花园_en` |
| 9 | 文明百科 | 白银文明页 | 中 | Windows 的 Steam 截图 |
| 10 | 白银账本 | 报告列表里的账本窗口 | 中 | `10_白银账本_en` |
| 11 | 历史时刻 | 静谧花园的时刻插画（备选） | 英 | `11_历史时刻_en` |

素材名对应 `art/generated/release/`（不进 Git，1920×1080 JPG）。

- [x] Dylan 挑图定稿（网页图集 9 项）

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
| 英文字符数 | 6987（上限 8000） |
| 英文里的非 ASCII 字符 | 无 |

网页端的中英简介与 `README_CN.md`、`README_EN.md` 逐行一致。上传新版本不改简介，要改在网页端贴。

- [x] 中文简介 Dylan 已改定
- [x] 英文简介已上网页

## 5. 上传前

| 步 | 做什么 |
|---|---|
| 1 | 从干净的提交构建：`build_mod.py mods/silver-empire/src/TSODSilverEmpire.civ6proj --clean` |
| 2 | 对部署目录跑 `validate_mod`、`loc_audit`、`modifier_lint`、`lua_lint`、`restore_cooked --check` |
| 3 | `db_load_test.py --prefix TSOD_SILVER --prefix TsoDSE --prefix BELSETIA --prefix SOLDRIN`。底座要是开过英雄模式的风云变幻对局缓存：本体规则集的缓存缺资料片的表，没开英雄模式的缓存会报英雄联动文件的外键 |
| 4 | `tests/*.lua` 用 LuaJIT 全跑；`wp9_ai_tests` 缺 `GetRouteType` 桩，是已知的测试问题 |
| 5 | 盒子用这份包新开一局验收，下面「验收时一起看」的项都看掉 |
| 6 | Steam 客户端切英文 |

验收时一起看：

- [x] 开局设置立绘、载入前景、领袖头像、外交三种表情、誓约石环图标
- [x] 静谧花园百科页右栏的前置建筑图标（#62）
- [x] 自然之神信仰百科图标居中（#63）
- [ ] 载入旁白的音量与听感（Dylan 听）
- [x] 英文界面 1920×1080 的载入画面里，开始按钮压住「先祖林地」「监视塔」两行：带着发（Dylan 定）

2026-12-09 至 12-10 在 `81e67a9` 的包上跑过第 1–5 步（[test-log](test-log.md) 第四十七轮）：204 个文件、192 MB，没有开发文件混进包；静态检查 0 错误（`modifier_lint` 有 1 条动态语句没查到）；数据库载入 0 语句错误；Lua 测试除第 4 步那一组外全过；盒子单人、英雄模式、热座各开局，白银脚本 0 报错。

## 6. 版本 3

1. ✅ 实机验证（2026-12-25，[test-log](test-log.md) 第四十八轮）：风云变幻开英雄模式，开启白银与工人劳动力查看助手，建造者旗帜旁有次数，停放的索尔德林没有旗帜。
2. 上传器里选中白银帝国那一项（条目 3853790478）→ `Upload a New Version`，选 `Mods\TSODSilverEmpire\TSODSilverEmpire.modinfo`。
3. 网页端中英简介的兼容性段写明兼容工人劳动力查看助手，`README_CN.md`、`README_EN.md` 同步改。
4. 系列合集 3830009835 已含白银。合集英文简介里的书名写的是 The Sword of Dawn，应为 Sword of Dawnbreaker。
5. 塞西尔与索林的简介下次更新时提一句同开白银的联动。

## 7. 可选（不挡发布）

- 繁体中文简介与文本人工过一遍专名。
- 缩包：界面贴图占大头，Windows 与 macOS 各一份。

## 没能确定的

- 联网和局域网多人没测过（盒子和 Windows 是同一个 Steam 账号），工程声明支持。热座走过一整轮没有报错。
- AI 玩白银的文化偏强（单局第 101 回合 210 / 回合，同局另两家 109 和 49），决定是暂不压。
- macOS 的包没有在 macOS 上验证过。
