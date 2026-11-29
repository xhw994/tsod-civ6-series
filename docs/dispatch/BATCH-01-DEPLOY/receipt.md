# BATCH-01-DEPLOY 部署回执

Codex 整合代理 `/root/integrate`。候选来源为 [BATCH-01-INTEGRATE](../BATCH-01-INTEGRATE/receipt.md)，独立离线 QA 已通过同一候选。宿主检查无 Civ6 游戏进程，部署完成于 `2026-11-09T08:34:50.4577758Z`。

| 项目 | 路径与身份 |
|---|---|
| 实际目录 | `C:/Users/xegna/Documents/My Games/Sid Meier's Civilization VI/Mods/TSODSilverEmpire` |
| 冻结候选 | `C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/BATCH-01-INTEGRATE/evidence/build/Mods/TSODSilverEmpire` |
| Mod GUID / version | `ee886c1e-b449-4f75-8fd6-c130914b33d6` / `1` |
| 已部署 manifest SHA-256 | `d9d2da2b22147ef4b321d25ff4b885acef7bbbd26c107d393d05fb2f3e52dc78` |
| 已部署 DEP SHA-256 | `c6988d0ec384253f2fea93af88bdb0b918e179f05e29e81f4396b2ac0c0c120b` |
| 候选文件清单 SHA-256 | [candidate.sha256](../BATCH-01-INTEGRATE/evidence/candidate.sha256) `66373f7140ebc12b663583dab12ce2978cd7629afd743c5c96800623b29dc9fa` |
| 旧版完整备份 | `C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/BATCH-01-DEPLOY/evidence/backup`，33 文件 |
| 旧 manifest SHA-256 | `c4ca5e34a6e8b03a153b1a250c1fe034458be5c4aa911a374dc1e5a7c3a16ccf` |
| 备份文件清单 SHA-256 | [backup.sha256](evidence/backup.sha256) `685915b18d430c62cf6f8ebb96462016b64332e5072e5508316fce6a69d061f6` |

核对唯一部署路径、两份 manifest 的相同 GUID、旧版清单为新候选清单的子集后，逐文件复制并复算旧版备份。再次确认无 Civ6 游戏进程并验证写入前部署仍等于旧版。复用 30 个相同文件，只写 35 个有变化或新增的文件，最后覆盖 manifest。没有移动或删除文件。部署目录与候选的 65 文件双向逐项 SHA-256 一致，完成后独立只读复算 65 个部署文件和 33 个备份文件，均相符。已部署 Commands SHA-256 为 `6ef651af3a26af8be24c6314f72e79577855865cd5b31cb3d247fc8636f926ee`。见 [部署日志](evidence/deploy.log) 和 [受控脚本](evidence/deploy.ps1)。

回退时先退出 Civ6，并核对这两份文件清单及唯一目标目录。按清单对比，只撤回新清单相对备份清单的 32 个新增路径，逐文件从备份恢复旧版 33 个文件，旧 manifest 最后写入。复算目录应与备份清单双向一致且 manifest 为上述旧哈希。回退步骤没有执行。

没有启动游戏或改动其它 Mods、Steam 设置、存档、源码或 Git index。实机状态沿用独立 QA 回执。
