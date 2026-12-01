# tsod-civ6-series

《黎明之剑》（Sword of Dawnbreaker）系列的 Civ6 mod、系列文档和系列脚本。通用的 Civ6 做法在 submodule `vendor/civ6-modding-suite`。

默认分支是 `main`。从这里开始改；原来的 `TSOD*` 仓库保留，不再作为工作区。

```
mods/cecil-empire/          塞西尔帝国
mods/typhon-empire/         提丰帝国
mods/dream-city/            梦境之城
mods/silver-empire/         白银帝国
mods/sorin-giant-tree/      索林巨树
mods/cult-societies/        三大教派（设计稿）
docs/                       系列规范
tools/                      原著检索、专名检查、盒子脚本
library/                    素材库，图片和小说不进 Git
skills/tsod-civ6-series/    技能索引
vendor/civ6-modding-suite/  套件 submodule
```

给代理的说明在 `AGENTS.md`。`CLAUDE.md` 是指向它的符号链接。

```powershell
git clone --recurse-submodules https://github.com/xhw994/tsod-civ6-series.git
powershell -ExecutionPolicy Bypass -File install.ps1
```

素材库要单独放到克隆出来的 `library/`（本机原来的 `Civ6 modding\黎明之剑-素材`）。没有它，`novel_grep.py` 和出图脚本找不到小说和母图。
