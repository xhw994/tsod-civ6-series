# 发布清单：塞西尔帝国 版本 3

> **状态：版本 3 已上传。** 11-30 盒子从工坊下载版本 3（11-30 01:08 上传）与 `mainline` 比对相同，见 `test-log.md`。 版本 3 只发名字更新，不带琥珀 3D 模型。上传包是提交 `f026fe3` 的内容（11-29 构建），装在 `Mods\TSODCecilEmpire`，发布前检查全部通过。重新构建从 `f026fe3` 的干净检出做（它之后的提交只加了模型脚本，`src/` 完全相同）；Windows 工作区里留着没提交的模型改动，**不要从工作区构建**。
> 条目：<https://steamcommunity.com/sharedfiles/filedetails/?id=3251898146>，这次是「上传新版本」。上一次上传：版本 2，2026-10-28。

## 0. 身份（永远不改）

| 项 | 值 |
|---|---|
| Mod GUID | `4883e185-c2d7-4031-aae3-b67e4e885a24` |
| 工坊条目 | 3251898146 |
| `ModVersion` | **3**（提交 `f026fe3`） |
| 依赖 | 风云变幻、迭起兴衰、越南和忽必烈包、埃塞俄比亚包 |

## 1. 版本 3 里有什么

- **英文专名改成官方英译本的写法**（`d65b72e`）：Magic Obelisk、Heidi、Philem、Wright Aiviken、Soniel、Sherlin、Anzu Kingdom、Authority Council、Great Shepherd 等；高文的领袖能力英文名改成 Sword of Dawnbreaker。只改英文显示文本，不改标识符，**存档不受影响，不用开新档**。
- **系列标题改成 Sword of Dawnbreaker（SoD）**（`ec42456`，提丰会话）：模组标题、简介、README、封面。
- **不带琥珀 3D 模型**：`wip/amber` 分支和 Windows 工作区的模型改动都不进版本 3。更新说明里不提模型。

## 2. 发布前检查（11-29，提交 `f026fe3`；检查用的干净检出 `3d3e46b` 与它的 `src/` 相同）

| 项 | 结果 |
|---|---|
| 构建 | `--clean` 通过；`.modinfo` 里 `version="3"`；包 87 MB、58 个文件；没有琥珀模型文件；封面与 `src\TSODCecilEmpire.jpg` 一致 |
| `validate_mod` | 0 错误 0 提示 |
| `loc_audit` | 通过（232 个键，中英各 232） |
| `modifier_lint` | 0 错误（33 条提示、6 条语句未检查，都是老的） |
| `lua_lint` | 0 错误；1 条提示是隐退按钮的自定义事件，预期内 |
| Lua 桩测试 | 54 项全过 |
| 数据库加载测试 | 0 语句错误、0 外键违例。底座是从 Linux 盒子拷来的风云变幻缓存（本机缓存是本体规则集，直接跑会报假错误；用 `--cache` 指定拷来的那份） |
| 实机测试：名字 | 11-27 通过：G1–G5、F2（Linux 盒子，英文）。这份干净包没有单独进游戏开过 |

## 3. 构建（要上传的包）

装着的就是要上传的包。要重新构建时，从干净的提交构建，不碰工作区（工作区里的改动不会被打进包）：

```
git -C <塞西尔仓库> archive f026fe3 | tar -x -C <空目录>
python <civ6-modding 技能目录>/scripts/make/build_mod.py <空目录>/src/TSODCecilEmpire.civ6proj --clean
```

这会把包装进 `Documents\My Games\Sid Meier's Civilization VI\Mods\TSODCecilEmpire\`，上传器读的就是这个文件夹。构建完对它跑一遍 `validate_mod`。

## 4. 上传

1. Steam 客户端**切成英文**（上传器不支持非 ASCII）。
2. 启动 `D:\Games\Steam\steamapps\common\Sid Meier's Civilization VI SDK\ModUploader\Firaxis.SteamWorkshop.exe`。
3. 列表里选中塞西尔帝国那一项（条目 3251898146）→ `Upload a New Version`，选 `Mods\TSODCecilEmpire\TSODCecilEmpire.modinfo`。
4. **预览图：这次要选。** 封面在系列标题改版里重做了，选 `src\TSODCecilEmpire.jpg`；不选的话工坊页面还是旧封面。
5. 更新说明先填一句纯 ASCII：`Version 3. English names follow the official translation. No new game needed.`
6. 卡在 `Committing Changes` 是已知现象：工坊页面「更新于」变成刚才，就是成功了。

## 5. 上传后（网页端）

1. **改动说明**换成：

   ```
   Version 3
   - English names and terms now follow the official English translation of the novel (Magic Obelisk, Heidi Cecil, Philem, Wright Aiviken, Soniel, Sherlin, Authority Council...). Gawain's ability is now called Sword of Dawnbreaker.
   - The series is now titled Sword of Dawnbreaker (SoD).
   - Text only: existing saves keep working.
   ```

   ```
   版本 3
   - 英文名字与术语改成官方英译本的写法（Magic Obelisk、Heidi Cecil、Philem、Wright Aiviken、Soniel、Sherlin、Authority Council 等）；高文的领袖能力英文名改为 Sword of Dawnbreaker。
   - 系列英文标题改为 Sword of Dawnbreaker（简称 SoD）。
   - 只改文本，旧存档照常可用。
   ```

2. **简介**：英文粘 `README_EN.md`，切到简体中文粘 `README_CN.md`（BBCode）。英文简介里的人名、建筑名变了，所以要重新粘。字数仍在 8000 以内。
3. 标题：工坊页面标题按系列统一的写法改（提丰会话负责系列标题），上传器改不了，在网页端改。
4. 标签：确认没有 `Base Game`。
5. 评论区可以贴更新说明；订阅的玩家会在游戏里看到名字变化。
6. 下载校验：Steam 的本机记录里现在没有这个条目，先订阅，再比对 `steamapps\workshop\content\289070\3251898146` 和 `Mods\TSODCecilEmpire`。那个文件夹里只剩一个停用的旧清单 `TSODCecilEmpire.modinfo.disabled-local-amber-test`（版本 2，做模型测试时改的名，另有备份），订阅下载后可以删。

## 6. 推送

`mainline` 与远端一致（`3d3e46b`），没有待推送的提交。
