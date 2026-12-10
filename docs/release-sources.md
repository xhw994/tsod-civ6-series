# 发售内容的源文件

发布到创意工坊的字节留在各 mod 目录里，随 Git 走。重新生成它们要用的母图留在本机的 `library/`，不进 Git。工作过程中的模型、烘焙中间件也不进 Git。

## 已经在 Git 里的

这些就是玩家拿到的文件，搬家不改它们。

| mod | 在仓库里的发布内容 | 也在 Git 里的重建源 |
|---|---|---|
| 塞西尔帝国（工坊 3251898146） | `mods/cecil-empire/src/` 的数据、文本、DDS | 母图在 `library/`，见目录 |
| 提丰帝国（工坊 3829307748） | `mods/typhon-empire/src/` | 同上 |
| 梦境之城（工坊 3795364293） | `mods/dream-city/` 的 `.modinfo`、DDS、文本 | `imgs/` 里的海报 |
| 索林巨树 | `mods/sorin-giant-tree/` 的 `.modinfo`、FGX、BLP、DDS、音频 | `SourceArt/` 的 FBX、PNG、wav。这是已发布奇观的模型源，继续跟踪 |
| 白银帝国（工坊 3853790478） | `mods/silver-empire/src/` 的游戏模型、贴图、文本 | 见下一节 |

GUID 和已发布 ID 不改。

## 在 `library/` 里、由目录点名的母图

`library/catalogue.csv` 的 `used_by` 列写了哪张图进了哪个 mod。`used_by` 非空的文件是发售母图，不要当废稿删。

```bash
python tools/check_release_sources.py
```

图片、小说正文不进 Git。`library/README.md` 和 `library/catalogue.csv` 进 Git，用来记住这些路径。

## 在 Git 外、但当前构建依赖的模型母本

白银的工作模型整树约 3.7GB，塞西尔琥珀工作文件约 1.4GB，其中有超过 100MB 的 glb。它们继续不进 Git，也不进 LFS。下面两套是白银当前提交进 `src/` 的模型的母本，删旧目录之前先留住：

| 用途 | 原目录 |
|---|---|
| 群星圣殿 P9B（已提交游戏模型和阵亡动作） | `TSODSilverEmpire/models/star-temple/redesign-v02/retopo10k-clean-p9b-tripo/` |
| 誓约石环 v03（已提交游戏模型） | `TSODSilverEmpire/models/oath-ring/redesign-v02/modular-v03/` |

这两套在 Windows 上另外拷了一份到 `library/release/silver/`，仍然被 ignore。盒子上的 `models/` 只供查阅，不是母本。

塞西尔琥珀（`TSODCecilEmpire/models/amber/`）没有进版本 3，不作为发售源保留进 `library/release/`。

索林 `.sorin-build/` 是构建中间件，不迁。
