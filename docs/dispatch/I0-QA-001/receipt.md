# I0-QA-001 独立验收回执

2026-11-08（America/Vancouver）。执行者为 Codex 原生独立验收代理 i0_qa，桌面预检使用 computer-use。工作单阶段为阻塞。

## 候选与桌面

- 通过：在 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire 执行 `git rev-parse HEAD`，得到 `d82ad94c069eb19ae8a31141ccc58bacece1a319`。
- 通过：对 C:/Users/xegna/Documents/My Games/Sid Meier's Civilization VI/Mods/TSODSilverEmpire/TSODSilverEmpire.modinfo 执行 `Get-FileHash -Algorithm SHA256`，得到 `C4CA5E34A6E8B03A153B1A250C1FE034458BE5C4AA911A374DC1E5A7C3A16CCF`，与工作单一致。INV-001 已逐文件核对 32 项部署内容。
- 通过（文件预检）：D:/Games/Steam/steamapps/common/Sid Meier's Civilization VI/DLC/ 下可读 Expansion1、Expansion2、KublaiKhan_Vietnam。实际游戏版本、语言、DLC 和启用模组待新局记录。
- 阻塞：`sky.list_apps()` 返回桌面上已有 Steam 游戏窗口 Phantom Blade Zero，也有 Steam 客户端窗口。普通沙箱 `Get-Process` 未列出它们。为保留现有游戏，止于枚举窗口。Civ6 未启动，游戏与原模组启用设置无操作。

## 逐项结果

| 项目 | 结果 | 现场证据 |
|---|---|---|
| 选择贝尔塞提娅、进入地图、结束首回合 | 未测 | 桌面占用，尚无本局存档或截图 |
| T06 中立空地显示建造监视塔按钮 | 未测 | 未进入新局 |
| 点击按钮后命令到 Gameplay | 未测 | 无本次运行日志 |
| 同一地块生成监视塔并消耗一次建造机会 | 未测 | 无本次运行日志 |
| T06 本国、开放边界、交战等其余场景 | 未测 | 留待后续单 |

## 日志与续跑

- 预检快照位于 C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/I0-QA-001/evidence/preflight/，含 Database.log、Modding.log、Lua.log、UserInterface.log、ArtDef.log。原件目录为 C:/Users/xegna/AppData/Local/Firaxis Games/Sid Meier's Civilization VI/Logs/。
- 五份快照的修改时间均为 2026-10-29 02:13–02:14（America/Vancouver），早于本候选部署。用 `rg -n -i 'TSODSilverEmpire|TsoDSE|TSOD_SILVER|ee886c1e|Belsetia'` 查五份快照，无匹配。重新比较原件与快照 SHA-256，五份一致。仅用作测试前对照。
- 桌面空闲后续跑 I0-QA-001。若用户手动测试，在 Civ6 附加内容中仅启用白银社区模组，保留风云变幻、迭起兴衰与越南和忽必烈包。用风云变幻新开贝尔塞提娅，过一回合，训练或选择侦察兵，移到有行动力的合法中立空地并点击“建造监视塔”。记录是否有按钮、是否出现改良、建造机会是否归零。已有地图模型待接入，地图外观和地块改良状态分别取证。保存测试局，给出存档名和测试时间，先保留日志再重启游戏。验收代理随后对齐同场五份日志和存档回填本回执。
