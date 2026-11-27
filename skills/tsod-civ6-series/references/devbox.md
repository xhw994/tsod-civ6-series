# 在 Linux 盒子上开发和实测

系列 mod 的开发和实机测试在一台装 Steam 版《文明 VI》的 Linux 小主机上进行。Windows 工作机只负责需要 SDK 的事：烘焙美术、生成 `.modinfo`、模型转换。

## 1. 接手顺序

1. 本页。
2. 套件仓库的 `maintenance/handoff/linux-box.md`：套件脚本在 Linux 上的限制和套件自己的待测项。
3. 要做的 mod 仓库里的 `docs/`（不进 Git，已单独拷到盒子）：测试记录 `test-log.md`；白银另有 `handoff-star-temple-modeling.md`、`handoff-oath-ring.md`；塞西尔的琥珀模型看 `amber-model.md`。

## 2. 目录

盒子的 `~/Workspace/` 与 Windows 的 `Workspace\` 同名同结构，仓库之间的相对路径可用。

| 内容 | 盒子路径 | 来源 |
|---|---|---|
| 五个 mod 仓库 | `~/Workspace/TSOD{Cecil,Typhon,Silver}Empire`、`TSODDreamCity`、`TSODSorinGiantTree` | `github.com/xhw994/<仓库名>` |
| 通用套件、系列技能 | `~/Workspace/Civ6 modding/civ6-modding-suite`、`tsod-civ6-series` | 同上 |
| 素材库（含小说原文） | `~/Workspace/Civ6 modding/黎明之剑-素材` | 从 Windows 直接拷，不进 Git |
| 各仓库的 `docs/`、`art/` | 在各仓库目录下 | 从 Windows 直接拷 |
| Windows 构建好的 mod 包 | `~/Workspace/mods-cooked/<mod>` | 从 Windows 的 `Mods` 目录拷 |
| 技能链接 | `~/.claude/skills/civ6-modding`、`tsod-civ6-series` | 指向上面两个仓库 |
| 记忆 | `~/.claude/projects/-home-xegnal-Workspace-Civ6-modding/memory` | 会话从 `~/Workspace/Civ6 modding` 打开时读到。里面的 Windows 路径和操作按本页换算 |

白银、索林、套件、系列技能是私有仓库；塞西尔、提丰、梦境之城是公开仓库。

## 3. 游戏：用 Proton

测试用 Proton 跑 Windows 版，与 Windows 工作机同一版本（1.0.12.74 (1331792)）。盒子上装着原生 Linux 版（1.0.12.9），需要切换一次：

1. Steam → 库 → 文明 VI → 属性 → 兼容性 → 强制使用 Proton，等下载完成。
2. 启动一次，进主菜单后退出。
3. 在 `Startup.log` 核对 `Game Version`。

切换后的位置（首次启动后核对）：

```bash
STEAM="$HOME/.steam/debian-installation/steamapps"
export CIV6_GAME_DIR="$STEAM/common/Sid Meier's Civilization VI"
PFX="$STEAM/compatdata/289070/pfx/drive_c/users/steamuser"
export CIV6_USER_DIR="$PFX/Documents/My Games/Sid Meier's Civilization VI"
export CIV6_LOGS_DIR="$PFX/AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Logs"
```

`~/.local/share/aspyr-media/` 是原生版的用户目录，Proton 版不读它。

## 4. 一次性设置

1. `gh auth login`，`git config --global user.name` 和 `user.email`。
2. `sudo apt install gh luajit`（桩测试用 `luajit`）。
3. 游戏关闭时把 `AppOptions.txt` 的 `EnableTuner` 设为 1。
4. 游戏关闭时把 `~/Workspace/mods-cooked/` 下的五个目录复制进 `$CIV6_USER_DIR/Mods/`。
5. 在 Enhanced Mod Manager 里建分组 `SilverTest`：五个系列 mod、Advanced Cheat Menu (Light)（工坊 1528155583）、Enhanced Mod Manager（1601259406），加游戏自带 DLC。兼容测试另加 BuilderLagFix（2024939221）。这些工坊项目盒子已订阅。

## 5. 日常流程

**只改脚本、SQL、XML、文本**：在盒子上改仓库，关游戏（或回主菜单后读档），把改过的文件盖进游戏里的 mod 目录：

```bash
rsync -rc --existing --exclude 'ArtDefs/' --exclude 'Artdefs/' ~/Workspace/TSODSilverEmpire/src/ "$CIV6_USER_DIR/Mods/TSODSilverEmpire/"
```

`--existing` 只更新包里已有的文件。ArtDef 排除在外，因为包里的是烘焙后的版本。梦境之城和索林巨树没有 `src/`，源目录是仓库根。

**新增或删除文件、改工程清单、改美术和模型**：在 Windows 上 `git pull`，用套件的 `build_mod.py` 构建，把新包拷到盒子的 `mods-cooked/` 和游戏 `Mods/`。游戏运行时不改 `Mods/`。

**取证**：调试端口发 Lua（套件 `scripts/check/tuner_client.py`）加读日志。端口 4318 在 Proton 下是否可用、盒子上怎么截图看画面，都还没验证；SSH 会话里没有 computer use。

**提交**：做完就提交，只提交本轮改的文件。推送要用户明说。

## 6. 现在要测的

| mod | 项 |
|---|---|
| 白银 | 多人联机和 AI 同步 |
| 白银 | 群星圣殿：死亡动作、远景与迷雾；外形和离地高度等用户确认 |
| 白银 | 群星圣殿挂了直升机的无视地形移动能力（`17ba9ff`），保不保留等用户定 |
| 白银 | 静谧花园的显示建筑在城被占后消失，与设计“随城易主”不符，未改 |
| 白银 | 誓约石环外观：完工态、完工弹窗镜头、施工占位、迷雾与战略视图、掠夺与修复 |
| 塞西尔 | 琥珀单位模型进游戏验收。装好的包里含它；源文件在分支 `wip/amber`，验收通过后并入 `mainline` |

其余 mod 的状态看各自的 `docs/test-log.md`。

塞西尔的 Windows 工作区留着与 `wip/amber` 相同的未提交改动。分支并入 `mainline` 后，Windows 端丢弃这些改动再拉取。

## 7. 只在 Windows 上的东西

- 模型工作文件（各仓库的 `models/`，塞西尔的脚本部分在 Git 里）、烘焙用的 SDK、改过的 CivNexus6。
- 白银 `docs/dispatch/` 里的构建包和日志（回执 `.md` 已带过来）。
- 早期一次性建模脚本、游戏存档、临时测试 mod。
