路径不写用户名和盘符。`$HOME` 是用户目录（Windows 的 cmd 没有的话，设成和 `%USERPROFILE%` 相同）。`$USER` 是用户名（Git Bash / Linux 已有；Windows 用 `%USERNAME%`，或把用户变量 `USER` 设成同一个名字）。`$TSOD_WORKSPACE` 是这些目录的父目录。游戏用 `$CIV6_GAME_DIR`，SDK 用 `$CIV6_SDK_DIR`，用户数据用 `$CIV6_USER_DIR`。

# 本机资源（换机器只改这一份）

技能正文与其它参考文档只写不随机器变的东西；本机的路径都在这里。用之前先确认路径还在。下面是 Windows 工作机的路径；Linux 盒子的目录和游戏路径见 [devbox.md](devbox.md)。

## 工作区

| 什么 | 位置 |
|---|---|
| 工作区根 | `$TSOD_WORKSPACE/` |
| 塞西尔帝国仓库 | `$TSOD_WORKSPACE/TSODCecilEmpire/` |
| 提丰帝国仓库 | `$TSOD_WORKSPACE/TSODTyphonEmpire/`（另有 worktree 在 `.claude/worktrees/`） |
| 梦境之城仓库 | `$TSOD_WORKSPACE/TSODDreamCity/` |
| 白银帝国仓库（分支 `main`，`docs/` 不入库） | `$TSOD_WORKSPACE/TSODSilverEmpire/`；独立方案与对照稿在它的 `docs/master-plan-独立版.md`、`docs/对比与建议.md` |
| 素材库 | `$TSOD_WORKSPACE/Civ6 modding/黎明之剑-素材/` |
| 小说全文 | 素材库的 `小说/`（六卷 txt + epub + `名字.md`） |
| 本技能仓库 | `$TSOD_WORKSPACE/Civ6 modding/tsod-civ6-series/` |
| 通用技能套件仓库 | `$TSOD_WORKSPACE/Civ6 modding/civ6-modding-suite/` |

GitHub 远端都在 `xhw994/<仓库名>`。白银、索林、两个技能仓库是私有的，其余公开。提交后直接推送。

脚本找素材库的顺序：`--library` 参数 → 环境变量 `TSOD_LIBRARY` → 从脚本真实位置往上找第一个含 `黎明之剑-素材` 的文件夹（本技能仓库与素材库同在 `Civ6 modding\` 下，联接安装也能找到）。换机器时素材库不在旁边，就设 `TSOD_LIBRARY`。

跨 mod 术语检查的整条命令（本机）：

```bash
python scripts/term_check.py "$TSOD_WORKSPACE/TSODCecilEmpire" "$TSOD_WORKSPACE/TSODTyphonEmpire" "$TSOD_WORKSPACE/TSODDreamCity" "$TSOD_WORKSPACE/TSODSilverEmpire"
```

## 游戏与 SDK

| 什么 | 位置 |
|---|---|
| 游戏安装目录（`tools/make_*_artdef.py` 的参数） | `$CIV6_GAME_DIR/` |
| SDK | `$CIV6_SDK_DIR/` |
| 工坊上传器 | SDK 的 `ModUploader\Firaxis.SteamWorkshop.exe` |
| 上传器日志（只留最近两次上传） | SDK 的 `ModUploader\SteamUploader.log` |
| Mods 目录（部署目标） | `$CIV6_USER_DIR/Mods/`（现有 `TSODCecilEmpire`、`TSODTyphonEmpire`、`DreamCity`、测试开关 `TSODTyphonCongressTest`） |
| 游戏日志 | `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VI\Logs\`（`Lua.log`、`Database.log`、`Modding.log`、`ArtDef.log`；每次启动游戏覆盖） |
| 缓存库（`db_load_test.py` 的底座） | `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VI\Cache\DebugGameplay.sqlite` |

套件自己的本机资源（PS 模板、官方参考图、辅助工具）在 `civ6-modding` 技能的 `knowledge-base/local-resources.md`。
