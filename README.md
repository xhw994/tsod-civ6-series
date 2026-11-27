# tsod-civ6-series

《黎明之剑》（Sword of Dawnbreaker）系列《文明6》mod 的技能：系列知识与作者的工作规矩。
它建立在 `civ6-modding` 技能套件之上，通用的 Civ6 做法都交给套件，这里只放本系列特有的内容。

## 内容

```
skills/tsod-civ6-series/
├─ SKILL.md                    入口：铁律、路由表、新 mod 开工清单
├─ references/
│  ├─ series-map.md            各 mod 的 GUID、前缀、联动
│  ├─ writing.md               原著考据、效果文本、台词、专名对照、命名
│  ├─ art.md                   素材库、出图规格、各 mod 的美术工具
│  ├─ workflow.md              文档套件、分包统筹、提交、实测
│  ├─ release.md               三份 README、封面、发布清单
│  ├─ devbox.md                Linux 盒子上的开发和实测环境
│  └─ local-resources.md       本机路径（换机器只改这一份）
└─ scripts/
   ├─ novel_grep.py            查原著并给出处（卷、章、标题、行）
   └─ term_check.py            跨 mod 检查专名中英写法是否一致
```

## 安装

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1            # 目录联接到 ~/.claude/skills
powershell -ExecutionPolicy Bypass -File install.ps1 -SkillDir <别的技能目录>
powershell -ExecutionPolicy Bypass -File install.ps1 -Uninstall
```

`civ6-modding` 套件要装进同一个技能目录（用它自己的 `install.ps1`）。

## 校验

```bash
PYTHONUTF8=1 python <技能目录>/skill-forge/scripts/validate_skill.py skills/tsod-civ6-series
```
