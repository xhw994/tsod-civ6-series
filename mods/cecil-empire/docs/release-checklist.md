# 发布清单：塞西尔帝国 版本 4

> **状态：未构建、未上传。** 说明文字已备好；“一城一碑”12-08 在盒子上实机通过（修复后复测，见 `test-log.md` 12-08），尚未构建进发布包。Windows 的 `Mods\TSODCecilEmpire` 装的是 12-07 从 `7ae2766` 构建的测试版：文件内容比现在的 `src/` 旧（没有“一城一碑”和 12-08 的修复），清单里是 `version="3"`，不能当版本 4 上传。
> 条目：<https://steamcommunity.com/sharedfiles/filedetails/?id=3251898146>，这次是「上传新版本」。上一次上传：版本 3，2026-11-30（提交 `f026fe3`）。

## 0. 身份（永远不改）

| 项 | 值 |
|---|---|
| Mod GUID | `4883e185-c2d7-4031-aae3-b67e4e885a24` |
| 工坊条目 | 3251898146 |
| `ModVersion` | **4** |
| 依赖 | 风云变幻、迭起兴衰、越南和忽必烈包、埃塞俄比亚包 |

## 1. 版本 4 里有什么（相对版本 3）

- **魔能方尖碑补上纪念碑的产出**：+1 文化、每回合 +1 忠诚度、忠诚度满时再 +1 文化（`b4f6bf0`）。
- **城市项目「改建魔能方尖碑」**：把城里的纪念碑换成方尖碑，40 生产力，需要数学（`b4f6bf0`）。
- **电力翻倍按方尖碑自己的基础产出算**（`3e9f8cd`）：版本 3 研究电力后方尖碑有 1 文化（来自纪念碑那条翻倍），版本 4 是 2。对玩家来说没有变少，改动说明里不单列。
- **秘密结社**：新项目「改建旧神方尖碑」，虚空吟唱者能换回魔能方尖碑；该模式下纪念碑改建项目也能得到魔能方尖碑（`00f411c`，issue #57）。
- **一城一碑**：有魔能方尖碑的城不能再造旧神方尖碑（排队的撤下，买下的拆掉并退回实际付的金币或信仰）；造出魔能方尖碑时拆掉纪念碑。
- **不带琥珀 3D 模型**（在 `wip/amber`）。更新说明里不提模型。

旧存档：能读，+1 基础文化立即生效；忠诚度满时的 +1 文化和改建项目要开新档。

## 2. 发布前检查

| 项 | 状态 |
|---|---|
| 构建 | 待做（见第 3 节），清单里要是 `version="4"` |
| `validate_mod`、`loc_audit`、`modifier_lint`、`lua_lint`、桩测试、数据库加载测试 | 12-07 在 `00f411c` 上全部 0 错（盒子）；12-08 加“一城一碑”并修完验收问题后，在临时副本上重跑 `validate_mod`、`loc_audit`、`modifier_lint`、`lua_lint` 0 错，桩测试 `run_tests` 84/84、`obelisk_ui_tests` 80/80；对构建出的包要全部再跑一遍 |
| 实机：文化值、纪念碑改建、电力翻倍 | 11-30 通过（盒子） |
| 实机：旧神方尖碑改建、不开秘密结社 | 12-07 通过（盒子，简中） |
| 实机：一城一碑 | 12-08 通过（盒子，简中）：第一轮 `dcda139` 三处失败（队列连删、回合拆旧神方尖碑毁遗物、信仰购买按金币退），修复后复测队列 A1–A8、并存 B1–B5、购买 C1–C4、回归 R1–R4 全过；A4 的“删除卡住”是模拟的 |
| 没测 | Windows 构建出的包没进游戏开过；改建项目的英文界面；联机；AI 塞西尔做改建项目（AI 没有界面脚本，碑里的巨作会丢）；引擎拒绝移动某些巨作时的表现；被掠夺的旧神方尖碑；读档时仍有未落地的移动请求 |

## 3. 构建（要上传的包）

上传器读的是 `Mods\TSODCecilEmpire`。游戏开着时不要构建到那里。从干净的提交构建，工作区里没提交的改动不进包：

```
git -C <系列仓库> archive <发布提交>:mods/cecil-empire | tar -x -C <空目录>
python <civ6-modding 技能目录>/scripts/make/build_mod.py <空目录>/src/TSODCecilEmpire.civ6proj --clean
```

构建完对 `Mods\TSODCecilEmpire` 跑 `validate_mod`，把发布提交号记在本文件开头。

## 4. 上传

1. Steam 客户端**切成英文**（上传器不支持非 ASCII）。
2. 启动 `$CIV6_SDK_DIR\ModUploader\Firaxis.SteamWorkshop.exe`。
3. 列表里选中塞西尔帝国那一项（条目 3251898146）→ `Upload a New Version`，选 `Mods\TSODCecilEmpire\TSODCecilEmpire.modinfo`。
4. 预览图不用选，封面与版本 3 相同。
5. 更新说明先填一句纯 ASCII：`Version 4. Magic Obelisk gains Monument culture and loyalty, plus conversion projects (including Secret Societies).`
6. 卡在 `Committing Changes` 是已知现象：工坊页面「更新于」变成刚才，就是成功了。

## 5. 上传后（网页端）

1. **改动说明**换成：

   ```
   Version 4
   - The Magic Obelisk now also gives what the Monument gives: +1 Culture, +1 Loyalty per turn, and +1 more Culture at maximum Loyalty.
   - New city project "Convert to Magic Obelisk": replaces a Monument with a Magic Obelisk (requires Mathematics). A city no longer keeps both.
   - Secret Societies mode: after joining the Voidsingers, the new city project "Convert the Old God Obelisk" brings the Magic Obelisk back. A Great Work inside moves to another empty slot first; with no empty slot, the project is taken off the queue. The conversion is one-way: the city gives up the Old God Obelisk's Faith, Great Work slot and Dark Summoning, and cannot build it again.
   - Old saves still load, but a new game is needed to get everything in this update.
   ```

   ```
   版本 4
   - 魔能方尖碑补上纪念碑的产出：+1文化值、每回合+1忠诚度，忠诚度已满时额外+1文化值。
   - 新增城市项目“改建魔能方尖碑”：把纪念碑换成魔能方尖碑（需要数学）。一座城不再同时拥有两者。
   - 秘密结社模式：加入虚空吟唱者后，可以用新的城市项目“改建旧神方尖碑”换回魔能方尖碑。碑里的巨作会先移到其他空槽，没有空槽时项目撤下。改建是单向的：该城失去旧神方尖碑的信仰值、巨作槽和“黑暗召唤”，也不能再造旧神方尖碑。
   - 旧存档能读，但要开新档才能用到本次全部改动。
   ```

2. **简介**：英文粘 `README_EN.md`，切到简体中文粘 `README_CN.md`（BBCode，各 8000 字以内）。两份都加了方尖碑和秘密结社的说明。英文版 7982 字符，贴完看结尾是否完整。
3. 回复工坊里问文化值和虚空吟唱者的两条评论。
4. 下载校验：订阅后比对 `steamapps\workshop\content\289070\3251898146` 和 `Mods\TSODCecilEmpire`。
5. 在 issue #57 留言并关闭。
