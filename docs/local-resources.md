# 本机资源（换机器只改这一份）

技能正文和其它文档写相对路径。本文件只记随机器变的绝对路径。Linux 盒子见 [devbox.md](devbox.md)。

## 仓库

| 什么 | Windows |
|---|---|
| 系列仓库 | `C:\Users\xegna\Documents\Workspace\tsod-civ6-series\` |
| 素材库 | 仓库里的 `library\`（原 `Civ6 modding\黎明之剑-素材`）。不在时设 `TSOD_LIBRARY` |
| 套件 | 仓库里的 `vendor\civ6-modding-suite\`。不在时设 `CIV6_MODDING` |
| 各 mod | `mods\cecil-empire`、`typhon-empire`、`dream-city`、`silver-empire`、`sorin-giant-tree`、`cult-societies` |

定位逻辑在 `tools/paths.py`。旧的独立目录 `Workspace\TSOD*` 还在，只作未跟踪工作文件的原处，不再当仓库用。

```bash
python tools/paths.py
python tools/term_check.py
python tools/novel_grep.py 罗塞塔 --chapters
```

## 游戏与 SDK（Windows）

| 什么 | 位置 |
|---|---|
| 游戏 | `D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI\` |
| SDK | `D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI SDK\` |
| 工坊上传器 | SDK 的 `ModUploader\Firaxis.SteamWorkshop.exe` |
| 上传器日志 | SDK 的 `ModUploader\SteamUploader.log` |
| Blender | `D:\Games\Steam\steamapps\common\Blender\blender.exe` |
| Mods 目录 | `C:\Users\xegna\Documents\My Games\Sid Meier's Civilization VI\Mods\` |
| 游戏日志 | `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VI\Logs\` |
| 缓存库 | `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VI\Cache\DebugGameplay.sqlite` |

部署目录名仍是工程名（`TSODCecilEmpire`、`TSODTyphonEmpire`、`TSODSilverEmpire`、`DreamCity`、`TSODSorinGiantTree`），不是 kebab 目录名。

套件自己的本机资源在 suite 的 `knowledge-base/local-resources.md`。
