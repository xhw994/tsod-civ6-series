# 本机资源（换机器只改变量，不改仓库）

其它文档写相对路径，或写下面这些变量名。Linux 盒子见 [devbox.md](devbox.md)。Git Bash 和 Linux 用 `$NAME`，cmd 用 `%NAME%`，PowerShell 用 `$env:NAME`。

## 不用新加的

| 变量 | 含义 |
|---|---|
| `$HOME` | 用户目录。Windows 的 cmd 默认没有它，设成和 `%USERPROFILE%` 相同的值。PowerShell 的 `$HOME`、Git Bash 的 `$HOME` 已经是这个目录 |
| `$USER` | 用户名。Git Bash / Linux 已有 `$USER`。Windows 已有 `%USERNAME%`；要让 `$USER` 在 cmd 里也能用，把用户变量 `USER` 设成 `%USERNAME%` |
| `$WINDIR` | Windows 目录。系统已有 |
| `$LOCALAPPDATA` | `AppData\Local`。系统已有 |

路径用 `$HOME`，不要把 `$USER` 拼进目录。仓库里不写用户名。

## Steam

不设游戏目录。`tools/paths.py` 先拿 Steam 安装目录（里面有 `steamapps`），再读 `steamapps/libraryfolders.vdf` 和每个库里的 `appmanifest_<AppID>.acf`，用里面的 `installdir` 推出具体文件夹。

Windows 从注册表 `HKCU\Software\Valve\Steam` 的 `SteamPath` 拿。没有这个键再设 `STEAM_DIR`。Linux 再试 `~/.steam/steam`、`~/.steam/root`、`~/.local/share/Steam`。盒子上的 `~/.civ6env` 仍可覆盖。

| 什么 | AppID | 覆盖变量 |
|---|---|---|
| 游戏 | 289070 | `CIV6_GAME_DIR` |
| SDK | 404350 | `CIV6_SDK_DIR` |
| SDK Assets | 597260 | `CIV6_SDK_ASSETS` |
| Blender | 365670，文件是该目录下的 `blender.exe` | `BLENDER` |
| 工坊 | 游戏所在库的 `steamapps/workshop/content/289070` | `CIV6_WORKSHOP_DIR` |

已经设过 `CIV6_GAME_DIR` 的话删掉。它还在时会盖住上面的推导。

## 可以不设的

| 变量 | 不设时 |
|---|---|
| `TSOD_WORKSPACE` | `$HOME/Documents/Workspace` 存在就用它，否则 `$HOME/Workspace` |
| `CIV6_USER_DIR` | `$HOME/Documents/My Games/Sid Meier's Civilization VI`。`Mods/`、`Saves/` 在这里 |
| `CIV6_LOGS_DIR` | `$LOCALAPPDATA/Firaxis Games/Sid Meier's Civilization VI/Logs`。当前脚本不读它；盒子上写在 `~/.civ6env` |

工坊上传器在 SDK 目录的 `ModUploader/Firaxis.SteamWorkshop.exe`。调试库是 `$LOCALAPPDATA/Firaxis Games/Sid Meier's Civilization VI/Cache/DebugGameplay.sqlite`。

## 仓库里的相对路径

| 什么 | 路径 |
|---|---|
| 系列仓库 | 仓库根 |
| 素材库 | `library/`。不在时设 `TSOD_LIBRARY` |
| 套件 | `vendor/civ6-modding-suite/`。不在时设 `CIV6_MODDING` |
| 各 mod | `mods/cecil-empire`、`typhon-empire`、`dream-city`、`silver-empire`、`talronde-empire`、`sorin-giant-tree`、`cult-societies` |
| 旧的独立仓库 | 已下线，只以本仓库为准。删某台机器上剩下的 `TSOD*` 目录前，先对照 `release-sources.md` 里的模型母本 |

定位逻辑在 `tools/paths.py`。

```bash
python tools/paths.py
python tools/term_check.py
python tools/novel_grep.py 罗塞塔 --chapters
```

部署目录名仍是工程名（`TSODCecilEmpire`、`TSODTyphonEmpire`、`TSODSilverEmpire`、`TSODTalrondeEmpire`、`DreamCity`、`TSODSorinGiantTree`），不是 kebab 目录名。

套件自己的本机资源在 suite 的 `knowledge-base/local-resources.md`。
