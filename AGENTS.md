# 《黎明之剑》Civ6 系列

本仓库是系列 mod、系列文档和系列脚本的唯一工作区。通用 Civ6 做法在 `vendor/civ6-modding-suite`，不要抄进这里。

## 目录

```
AGENTS.md                      本文件。CLAUDE.md 是指向它的符号链接
skills/tsod-civ6-series/       技能索引，没有脚本。install.ps1 把它联接到 ~/.claude/skills
docs/                          系列规范。各 mod 自己的文档在 mods/<name>/docs/
tools/                         novel_grep.py、term_check.py、devbox_*（含 devbox_shot.sh）、harness/、paths.py
library/                       素材库（原「黎明之剑-素材」）。图片和小说不进 Git
reference/                     不另放一份。库的说明就是 library/README.md
vendor/civ6-modding-suite/     git submodule，钉住 suite 的一个提交
mods/cecil-empire/             原 TSODCecilEmpire，mainline
mods/typhon-empire/
mods/dream-city/               手写 .modinfo
mods/silver-empire/
mods/talronde-empire/          塔尔隆德，ModBuddy 工程，.civ6proj 由 tools/gen_civ6proj.py 生成
mods/sorin-giant-tree/         手写 .modinfo。已发布的奇观
mods/cult-societies/           设计稿，尚未做 mod
```

目录名是 kebab-case。mod 内部原来的 `src/`、`ArtSource/`、`.civ6proj`、`.modinfo` 不动。

## 两台机器

| | Windows 工作机 | Linux 盒子（SSH 别名 `claw`） |
|---|---|---|
| 仓库 | `$TSOD_WORKSPACE/tsod-civ6-series` | `$TSOD_WORKSPACE/tsod-civ6-series` |
| 做什么 | Blender、FGX、烘焙、MSBuild、工坊上传 | 脚本、SQL、文本、实机测试。远程测试优先 |
| 游戏与 SDK | `docs/local-resources.md` | `docs/devbox.md`，环境在 `~/.civ6env` |

路径用仓库内的相对路径。素材库和 suite 由 `tools/paths.py` 解析，顺序是环境变量、`library/`、`vendor/civ6-modding-suite`，最后才是旧的 `Civ6 modding\` 邻居目录。

```bash
python tools/paths.py
python tools/novel_grep.py 罗塞塔 --chapters
python tools/term_check.py          # 不带参数则检查 mods/ 下全部
python tools/check_release_sources.py
```

## 构建和校验

在仓库根运行。suite 不改。`--dry-run` 不写 Mods 目录。

```bash
SUITE=vendor/civ6-modding-suite
python $SUITE/scripts/make/build_mod.py mods/cecil-empire/src/TSODCecilEmpire.civ6proj
python $SUITE/scripts/make/build_mod.py mods/typhon-empire/src/TSODTyphonEmpire.civ6proj
python $SUITE/scripts/make/build_mod.py mods/silver-empire/src/TSODSilverEmpire.civ6proj
python $SUITE/scripts/make/build_mod.py mods/dream-city --deploy
python $SUITE/scripts/make/build_mod.py mods/sorin-giant-tree --deploy
```

梦境之城和索林必须带 `--deploy`。索林目录里另有 `ArtSource/*.civ6proj`，不带 `--deploy` 时 `build_mod.py` 会对它走 MSBuild，而不是按手写 `.modinfo` 直发。往游戏目录拷已发布的包时再加 `--files-only`，这样 `docs/`、README 和工具不会进 `Mods/`。

`validate_mod.py` 的参数是含 `.modinfo` 的目录。ModBuddy 三个 mod 的 `.modinfo` 是构建产物，在游戏 `Mods/<工程名>/` 里，不在 `src/`。

实机脚本与日志汇总入口：盒子的启动、日志、模组分组与裁窗截图统一走 `tools/devbox_{start,logs,shot}.sh` 和 `tools/devbox_modgroup.py`；跨 mod 共享测试 harness 与单用例入口在 `tools/harness/run_case.sh <mod> <case>`（内部复用 `tools/harness/common.sh`、`devbox_shot.sh` 与套件 `scripts/check/{tuner_client,log_triage,test_summary}.py`，默认带 `--wait 30` 适配 10 fps 盒子）。去重审计记录见 `docs/research/harness-dedup-audit.md`。

已发布的塞西尔和索林：搬家不改 GUID、不改 `.modinfo` 文件清单、不重新构建、不上传。工坊包以部署目录里的字节为准。

## 文档

系列规范在 `docs/`。一个 mod 的 test-log、windows-todo、master-plan、icon-prompts 在 `mods/<name>/docs/`。

旧文档里的 `Civ6 modding/黎明之剑-素材` 就是现在的 `library/`。test-log 里的旧路径是当时的记录，不要批量改写。

## 发售源文件

已进包的 DDS、FGX、BLP、SQL、文本在对应 `mods/<name>/` 里，这就是发布内容。

重新生成这些图所依赖的母图在 `library/`，清单是 `library/catalogue.csv` 里 `used_by` 非空的行。这两个索引文件进 Git，图片和小说不进。检查：`python tools/check_release_sources.py`。

索林奇观的 FBX、贴图源和旁白 wav 已经在 `mods/sorin-giant-tree/SourceArt/`，随 Git 走。

工作模型（白银 `models/`、塞西尔琥珀 `models/amber/`、烘焙中间件、`.sorin-build`）继续留在 Git 外。白银当前构建用的两套母本要留着，路径写在 `docs/release-sources.md`。琥珀模型没有进塞西尔版本 3。

## 分支

默认分支是 `main`。旁支只作归档，不并进工作区：`archive/cecil/wip-amber`、`archive/typhon/war-god-religion`、`archive/typhon/claude-affectionate-hopper`。

只以本仓库为准，原来的 `TSOD*` 独立仓库已下线。

## 技能

`skills/tsod-civ6-series/SKILL.md` 是索引。Windows：

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```

盒子用符号链接，目标是本仓库里的技能目录和 `vendor/civ6-modding-suite`。联接或符号链接才能让技能里的 `../../docs` 回到仓库。不要用 `install.ps1 -Copy`。
