# 发布：三份 README、封面、清单

上传器的硬性要求、ASCII 问题、Committing Changes、版本号与 GUID 的规矩在 `civ6-modding/domains/publish/index.md`；本文件写本系列的版式与清单。上传器与日志在本机的位置见 `local-resources.md`。

## 1. 三份文案（照塞西尔）

| 文件 | 给谁 | 格式 |
|---|---|---|
| `README_CN.md` | 工坊中文简介 | Steam BBCode |
| `README_EN.md` | 工坊英文简介（主版本，工坊是全球页面） | Steam BBCode，**小于 8000 字符** |
| `README.md` | GitHub | Markdown |

梦境之城是早期 mod，叫 `WORKSHOP_CN.md` / `WORKSHOP_EN.md`，版式相同。

### BBCode 骨架（中文；英文对应标题在括号里）

```
[h1]↑如果喜欢本mod请帮我点点大拇指，这对我真的很重要[/h1]      (Please give me a thumb up if you like this MOD. This means a lot!)
[b]本 MOD 添加了来自网络小说《黎明之剑》里的<国名>文明，以及<领袖的身份与名字>。[/b]

[hr][/hr]
[code]
[h1]文明：<国名>[/h1]                       (Civilization: …)
[h2]文明能力：<名>[/h2]                     (Unique ability: …)
<与游戏内效果文本一致>
[h2]特色单位：<名>[/h2]                     (Unique unit: …)
[h2]特色区域 / 特色建筑：<名>[/h2]          (Unique district / Unique building: …)
[/code]

[hr][/hr]
[code]  其它内容（城市项目、世界议会决议、独特伟人……）各一个 [h2]  [/code]

[hr][/hr]
[code]
[h1]领袖：<名>[/h1]                         (Leader: …)
[h2]能力：<名>[/h2]                         (Leader's Ability: …)
[h2]议程：<名>[/h2]                         (Agenda: …)
[h2]推荐游玩方式[/h2]                       (Recommended Playstyle)
tldr：<胜利方式>
<一段打法>
[/code]

[hr][/hr]
[h1]MOD 兼容性[/h1]                         (Compatibility)
规则集与 DLC 要求；与其它系列 mod 同开时的联动；替换了哪个 UI 脚本、怎么与别的 mod 接力；
「如果有问题，请附上 MOD 列表以及 Database.log、Lua.log 文件反馈。」

[h1]素材来源[/h1]                           (Source)
[h1]致谢[/h1]                               (Special Thanks)
```

- 第三方 mod 的小兼容修复不写进三份 README 和工坊简介。
- 每节的效果文字照游戏内文本（同样不用第二人称），数值与数据一致；改了数据要回来改 README。
- 「素材来源」写法：模型沿用游戏本体与哪个 DLC 的官方素材；国徽、立绘、背景、历史时刻插图来自小说作者远瞳的 B 站动态与《黎明之剑》官方设定图；部分图标由 AI（写明工具）生成后加工；「如有侵权请联系删除。」
- 「致谢」：Hemmelfort、711403691 QQ 群、Sukritact 的教程、工具与知识库；提供技术参考的 mod（接力兼容的 UI mod 写进这里，不写进代码注释）；civilopedia 与 Civilization Fandom；用到的 AI。照上一个 mod 的句子改。
- 工坊里的系列 mod 互相提一句（「与塞西尔帝国同时启用后……」）。

### GitHub README 骨架（照提丰 `README.md`）

`# <Name> — Civilization VI Mod` → 引言一句（*Sword of Dawnbreaker (黎明之剑)*）→ 徽章（Steam Workshop、Civ VI 规则集、Lua）→ `## Overview` → `## Civilization Features`（能力用要点，特色项用 Attribute | Value 表）→ 领袖、议程 → `## Recommended Victory Paths` → `## Installation`（Workshop / Manual / Requirements）→ `## Compatibility` → `## Credits`（表）→ `## License`（同人、非商业）→ `## Feedback & Contributing` → 指向中文 README。
英文专名照 `ids.md` §6（塞西尔的 GitHub README 还写着 Gavin，应为 Gawain）。

## 2. 封面

- 1024×1024 JPEG，小于 1 MB。工坊主预览只显示约 268×268，标题要大到缩小后还看得清。
- 版式统一：顶上一行 `Sword of Dawnbreaker`（细体、大字距），下三分之一一块黑色标题牌加金色细边，两行金字：`黎明之剑：<国名>`（楷体）与 `SoD: <Name>`（Candara）。
- 脚本：复制梦境之城 `tools/make_cover.py`（标题牌参数在文件里：方框 `(52, 676, 972, 984)`、填充 `(9, 9, 11)`、3px 描边、外发光与投影），把主体换成素材库里的插画裁方，改标题和配色。
- 预览图是上传器里单独选的文件，不必放进 mod；塞西尔把 jpg 登记成了工程内容，新 mod 推荐不放（订阅者下载小一点）。
- 人物立绘的方图要**切近**：人物上身（肩到肩，含披风）占图宽 60% 以上，脸和手里的东西都能在标题牌之上看清；头顶留出顶上标题的位置。提丰的坑（10-30）：原来的裁切里罗塞塔只占宽度 30%，缩略图上看不清脸。`make_cover.py --crop` 要正方形。

### 系列合集（工坊 3830009835，10-30 重建）

- 三个 mod 放进一个「能共用的物品」类合集，页面上有「全部订阅」；类型选 Mod，标签选 Gathering Storm、Civilizations、Leaders，不勾 Base Game。
- **合集的图标只能在创建时上传**，建好后编辑页传不上去（出现「上传文件时出现错误」）。所以先备好图再建；要换图只能重建合集，重建后链接变了，三个 mod 的简介与 README 里的链接都要换。
- 合集有两张图：方图（缩略图，1024×1024，同 mod 封面版式）和合集页横幅。Steam 把合集页图按约 2:1 顶对齐显示，**顶部约 15% 被标题栏盖住、底部超出会被裁**，所以横幅用 `make_cover.py --layout banner`（1920×950：上方留黑带，标题牌在左下）。素材在素材库 `模组/系列合集/`。
- 简介框只有一个，写成中英双语（英文在前）；三个 mod 的链接、各自的 DLC 要求、塞西尔与提丰同开时的联动写进去。每个 mod 的工坊简介和 GitHub README 开头放合集链接。

## 3. 发布清单（`docs/release-checklist.md`）

照提丰 / 塞西尔两份，按节写；每节写证据来源，查不到的放最后一节「没能确定的」，不猜：

0. **身份**：GUID、工坊条目号、`<Homepage>`、`ModVersion`（每次发布加一）。
1. **更新会影响老玩家的地方**（只对更新）：规则集、依赖变化、存档影响 → 写进更新说明。
2. **封面**（§2）与**截图**：1920×1080，主要几张用英文界面拍，补两张中文；新开局、只开相关 mod；按「场景 | 要拍到什么 | 备注」列 8–10 张。
3. **标题与标签**：英文 `SoD: <Name>`（上传器里填），中文 `黎明之剑：<国名>`（网页端补）。标签按内容勾；只支持风云变幻就**不勾 Base Game**。
4. **简介**：数英文字数。英文简介写成纯 ASCII（开头不放 `↑`，作者名写 Yuantong），新条目首次上传时整段粘进上传器，更新版本时在网页端改；非 ASCII 字符经上传器会乱码。传完在网页端核对换行、结尾是否完整和 BBCode，再添中文。
5. **上传前**：`--clean` 构建并部署 → 对部署目录跑四条静态检查 → `db_load_test.py`（前缀见 `series-map.md` §3）→ `luajit tests/run_tests.lua` → 清掉 test-log 里的「待测」→ 英文校对已应用 → 依赖齐全、`<Files>` 里没有开发文件 → Steam 客户端切英文。
   - 部署目录里只留 mod 用的文件：两个文明 mod 走 `.civ6proj` 构建，只会部署工程登记的内容；梦境之城是手写 `.modinfo` 直发，仓库里有 README、`imgs/`、`tools/`，上传前用 `build_mod.py <目录> --files-only`（10-29 实测 39 个文件 2.3 MB → 24 个 0.6 MB）。
6. **上传与上传后**：新建或 `Upload a New Version`；传完核对页面的文件大小与部署目录字节数一致（`.modinfo` 选错会把别的 mod 传进这个条目）。条目可能被 Steam 自动内容检查暂时隐藏（白银两次，约 7 小时和 1 小时），期间网页保存报错误 15、上传报 `AccessDenied`，等解除后再操作；网页端改中英标题简介、传截图；DLC 依赖工坊不能设为前置条目，写进简介；加入《黎明之剑》系列合集；新条目记下 ID 回填 `<Homepage>` 与 README 链接，再传一个版本。更新说明中英各一段，照往年格式。
7. **可选**：繁体中文（`zh_Hant_HK`，简体自动转换后人工过专名）；不挡发布。

**GitHub 提交后直接推送；上传工坊要用户明说才做。**
