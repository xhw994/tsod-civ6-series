# BATCH-01-DEPLOY 集中实机候选部署

- 状态：等待整合候选、独立静态验收和空闲的 Civ6。执行角色为整合代理，调度记录候选和部署占用。
- 基线与候选：main@d82ad94，候选待 BATCH-01-INTEGRATE 回执提供目录、manifest 和文件清单哈希。
- 仓库与工作目录：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire。
- 必读：整合回执、同一候选的 QA 离线回执、civ6-modding build playbook。
- 写入白名单：C:/Users/xegna/Documents/My Games/Sid Meier's Civilization VI/Mods/TSODSilverEmpire；本单 evidence/ 和 receipt.md。其它 Mods、游戏文件、存档、Steam 设置和源码保持原样。目标路径逐级验证，确保单一稳定 GUID，先核验既有版本并备份到本单 evidence/。需要跨 workspace 写入时按 auto review 申请已明确的单一目标。无构建、发布、登录和费用。
- 完成条件：从已冻结的候选逐文件部署并复算哈希，确认 .modinfo、ArtDef、.dep、BLP 和脚本与候选一致，已有旧版留独立备份并记录恢复路径。留绝对部署路径、旧和新哈希、时间、清单与回滚步骤。若现有运行中的 Civ6 可能占用，保持原部署，回执明确阻塞。
- 回执：C:/Users/xegna/Documents/Workspace/TSODSilverEmpire/docs/dispatch/BATCH-01-DEPLOY/receipt.md。
