"""Finalize F04 records only after the independent verification JSON says passed."""
import json,hashlib
from pathlib import Path
from datetime import datetime,timezone
from PIL import Image,ImageOps,ImageDraw,ImageFont


def _load_paths():
    import sys
    from pathlib import Path
    here = Path(__file__).resolve()
    for parent in here.parents:
        if (parent / "AGENTS.md").is_file() and (parent / "tools" / "paths.py").is_file():
            tool = str(parent / "tools")
            if tool not in sys.path:
                sys.path.insert(0, tool)
            import paths
            return paths
    raise SystemExit("series repo not found")


paths = _load_paths()

ROOT=Path(__file__).resolve().parents[1];BASE=ROOT/'models/star-temple';COMP=BASE/'components/engine';OUT=COMP/'inspection/v001'
v=json.loads((OUT/'verification.json').read_text(encoding='utf-8'));assert v['status']=='passed'
p=json.loads((OUT/'production-report.json').read_text(encoding='utf-8'));m=json.loads((COMP/'manifest.json').read_text(encoding='utf-8-sig'))
def sha(path):return hashlib.sha256(Path(path).read_bytes()).hexdigest()
def link(path):return '../'+Path(path).relative_to(ROOT).as_posix()

# A review layout of unchanged render/screenshot evidence; original images remain separate.
canvas=Image.new('RGB',(1760,860),(42,47,54));draw=ImageDraw.Draw(canvas)
font_path=paths.win_font("segoeui.ttf");big=ImageFont.truetype(font_path,34);small=ImageFont.truetype(font_path,22)
draw.text((28,18),'F04 engine v001 | 636 tris | 6 shared copies: 3,816 tris',font=big,fill=(237,240,243))
panels=[(OUT/'part-upper.png',(20,85,800,700),'Final component'),(OUT/'assembly-bottom.png',(840,85,610,700),'Six-instance assembly'),(COMP/'inspection/preflight/studio-pbr-completed.jpg',(1470,85,270,700),'Studio export receipt')]
for path,(x,y,w,h),label in panels:
    im=ImageOps.contain(Image.open(path).convert('RGB'),(w,h))
    canvas.paste(im,(x+(w-im.width)//2,y+(h-im.height)//2))
    draw.text((x,y+h+12),label,font=small,fill=(215,224,232))
overview=OUT/'delivery-overview.png';canvas.save(overview)

min_clear=min(c['core_min_clearance'] for c in v['assembly']['mount_contacts'])
embeds=[c['centre_embed'] for c in v['assembly']['mount_contacts']]
report=ROOT/'docs/star-temple-engine-v001.md'
assert not report.exists(), 'Report exists; update deliberately instead of rerunning'
text=f'''# 群星圣殿 F04 · 单个反重力引擎 v001

2026-10-29。候选 001 已完成 Studio 几何生成、2K 贴图与 PBR、Blender 定向修整、六件装配，以及全新无头进程的重开和 GLB 再导入验证。本轮候选可交付，未将它标成用户已确认的美术成稿。

## 文件与预览

- [单件工作文件]({link(p['working_blend'])})；一个 `GEO-engine`，使用中的四张 2K 图片已打包。
- [便携 GLB]({link(p['export_glb'])})；仅单个引擎，一个材质、三张内嵌图片，无船体、灯或相机。
- [六件装配 v006]({link(p['assembly_blend'])})；沿用只读船体 v02 和默认主殿 v002。
- [独立源图与本地衍生图](../models/star-temple/components/engine/textures/v001/)；[原始 Studio PBR GLB](../models/star-temple/components/engine/raw/candidate-001/pbr001/studio-pbr001.glb)。
- [组件 manifest](../models/star-temple/components/engine/manifest.json)、[生产测量](../models/star-temple/components/engine/inspection/v001/production-report.json)、[独立验证](../models/star-temple/components/engine/inspection/v001/verification.json)。

![交付总览](../models/star-temple/components/engine/inspection/v001/delivery-overview.png)

| 参考 | 最佳单件 |
|---|---|
| ![单件参考](../art/star-temple/star-temple-engine-v1.png) | ![工作版](../models/star-temple/components/engine/inspection/v001/part-upper.png) |

[顶面](../models/star-temple/components/engine/inspection/v001/part-top.png) · [背面安装面](../models/star-temple/components/engine/inspection/v001/part-bottom.png) · [侧面](../models/star-temple/components/engine/inspection/v001/part-side.png) · [中性几何](../models/star-temple/components/engine/inspection/geometry-v001/prepared-top.png)

![六件底视](../models/star-temple/components/engine/inspection/v001/assembly-bottom.png)
![独立重开的下斜视](../models/star-temple/components/engine/inspection/v001/assembly-lower.png)

## 实测与接口

| 项目 | 结果 |
|---|---|
| 单件 | 320 顶点，636 tris，1 材质，1 UV |
| 目标范围 | 500–650 tris；合格 |
| 六件 | 3,816 tris，共用一个源网格和材质 |
| 当前船体 + 主殿 + 六件引擎 | 14,351 tris；F05 尚未制作 |
| 单件 XYZ | 0.159999996 × 0.159999996 × 0.044787515 |
| 单件开边 / 非流形 / 零面积面 / 孤立点 / 松散边 | 全部 0 |
| 连通体与法线 | 单一闭合体，流形边方向一致，有符号体积为正 |
| 零面积 UV 三角形 | {v['uv_zero_area_triangles']} |
| 原点与方向 | 背部平面中心为原点；本地 XY 为圆面，+Z 从安装面指向蓝色圆心 |
| 装配方向 | 绕 X 翻转 π，正面朝世界 −Z；已独立核验 |
| 蓝色圆心最小外露间隙 | {min_clear:.9f} 个归一化单位 |
| 背面中心嵌入量 | {min(embeds):.9f}–{max(embeds):.9f}，逐件按实测曲面求得 |
| 引擎之间最小包围盒间隙 | {p['minimum_envelope_gap']:.9f} |

两列三排中心为 X=±0.15，Y=−0.20、−0.03、0.15。各件后壳嵌入已有鼓包，保留圆心外露，避免叠出另一整套舱体；背部与船体的相交列入安装白名单。15 对引擎之间的三角形相交均为 0，六件与主殿均不相交。安装矩阵、逐点射线间隙和接触范围保存在生产与验证 JSON 中。

这些是船体归一化相对单位，未定义真实米制尺寸，也没有套用毫米公差。仍未确认哪一个 Y 端为船头。

## 定向修整与材质

Studio P2.0 首轮为 596 tris，没有 UV。边界追踪得到一个 38 边背盖开口和两处各 4 边的支撑细缝。分别补面增加 40 tris，没有删除原始面或顶点，没有全局焊接或细分。原始接收场景和源 GLB 均保留。

在几何定型后首次展开 UV，再正常上传到 Studio，并启用 `Use Original UV`。返回模型经 636 个三角形逐面对应后恢复到项目原点与朝向；最大位置匹配误差约 0.000003261，使用返回模型实际 UV 配合其贴图。

首轮 2K 图已保留三根粗支撑、灰色凹槽和浅蓝不透明圆心。PBR 返回的三张真实图片是 BaseColor JPEG、Normal JPEG 和合并 Roughness/Metallic PNG，均为 2048×2048；空 Normal 节点没有被当作贴图。原始 PBR 的镜面亮斑和凹凸过强，因此最佳版保留原图，并在 Blender 做如下可复查处理：

- Normal 强度 0.25。
- Roughness 下限 0.62，Metallic 乘以 0.18；从真实 Studio RM 的 G/B 通道生成独立 PNG，未再调用纹理生成。
- Alpha 固定为 1，自发光强度为 0；没有透明能量片、火焰、烟或实体光环。

[原始 PBR 对照](../models/star-temple/components/engine/inspection/pbr001/material-upper.png) · [精修后](../models/star-temple/components/engine/inspection/v001/part-upper.png) · [源图记录](../models/star-temple/components/engine/textures/v001/source/engine-rm-studio.png)

首次装配检查因导入对象沿用四元数旋转模式，Euler 翻面没有生效而被间隙断言拦下。后续显式设为 XYZ 模式，并按每件实际前表面的射线限值计算安装高度；未为此重生几何或消费 credits。失败回执与修正后的测量均已保留。

## Studio credits 台账

| 操作 | 可见费用 | 余额变化 |
|---|---:|---:|
| Smart Mesh P2.0，Triangle，目标 600，数量 1 | 100 | 2,885 → 2,785 |
| 2K Texture，Remove Lighting 开，单件图，Style None | 10 | 2,785 → 2,775 |
| PBR 后处理 | 5 | 2,775 → 2,770 |
| 合计 | **115** | 最后核实余额 **2,770** |

几何 1/3、贴图 1/2、其它付费后处理 1/2；本轮剩余上限为几何 2 次、贴图 1 次、其它付费 1 次，达标后未继续花费。未购买、充值或使用另行计费 API。

几何资产 ID：`9825b045-e6b7-458b-91c0-4488e31f7f50`。整理后上传、贴图与 PBR 所在资产页 ID：`faaa1863-fc74-48c7-92c5-836350f3742d`；网页未提供独立的后处理子任务 ID，manifest 已区分这一点。

本轮只用用户随后明确允许的内置浏览器 DOM 操作 Studio；Blender 始终使用 DSH HTTP/MCP。已尝试安装中的 Tripo Blender DCC Bridge，日志确认收到 Studio 1.1.0 握手后立即断开，未确认原因，也未宣称桥接收到模型。按原提示词允许的回退路径正常导出下载，再通过 DSH 导入。没有向 DCC 端口发送生成命令，也没有在无头进程另开接收服务。

![Studio 导出记录](../models/star-temple/components/engine/inspection/preflight/studio-pbr-completed.jpg)

## 独立验证与限制

新 headless 进程重开单件 .blend，再导入交付 GLB：636 tris、单网格、单材质、3 张内嵌 2K 图，Alpha OPAQUE、Normal scale=0.25，无外部 URI。各轴尺寸最大误差小于 1e−6；原点、变换和朝向一致。GLB 的 UV/法线接缝会拆分顶点，仅在一次性诊断副本上以 1e−8 合并完全同位置点，得到 320 顶点、636 tris、0 开边；未修改交付 GLB。

[同机位 GLB 再导入顶视](../models/star-temple/components/engine/inspection/v001/roundtrip-top.png) · [再导入工作快照](../models/star-temple/components/engine/inspection/v001/roundtrip-import.blend)。装配重开后，六件仍共享一个网格，船体与默认主殿的几何指纹、UV 和源文件均匹配。

船体源文件 SHA-256 仍为 `{v['hull_source_sha256_after']}`。其已知 49 条开边原样保留，不计作本引擎的缺陷。本轮没有处理 F05，没有完成 Civ6 宿主骨架、CN6/FGX 或实机适配。
'''
report.write_text(text,encoding='utf-8')
m['status']='verified';m['acceptance']='verified_candidate_delivered_not_user_art_approval';m['best_candidate']='candidate-001';m['best_version']='v001';m['best_candidate_user_approved']=False
m['updated_utc']=datetime.now(timezone.utc).isoformat();m['candidates'][0]['status']='selected_verified'
m['candidates'][0]['texture']['pbr']['status']='inspected_and_tuned';m['candidates'][0]['texture']['status']='inspected'
m['budget']['ledger'][2]['id_kind']='Studio asset page ID; no separate postprocessing job ID exposed by UI'
m['budget']['ledger'][1]['id_kind']='Studio asset page ID; no separate postprocessing job ID exposed by UI'
m['exports']=[{'file':p['export_glb'],'sha256':v['delivery_sha256'][p['export_glb']],'status':'verified','tris':636,'embedded_images':3,'external_uris':0}]
m['deliveries']={'working_blend':p['working_blend'],'portable_glb':p['export_glb'],'assembly_blend':p['assembly_blend'],'report':str(report),'preview':str(overview),'textures':str(COMP/'textures/v001')}
m['verification']={'status':'passed','report':'inspection/v001/verification.json','sha256':sha(OUT/'verification.json'),'part_tris':636,'six_engine_tris':3816,'assembly_total_tris':14351,'min_core_clearance':min_clear,'hull_unchanged':True}
m['hull_sha256_after']=v['hull_source_sha256_after'];m['delivery_sha256']=v['delivery_sha256']
m['delivery_sha256'][str(report)]=sha(report);m['delivery_sha256'][str(overview)]=sha(overview)
m['known_issues']=['Installed DCC Bridge receives handshake then immediately closes; standard Studio export fallback used.','Hull reference retains its pre-existing 49 boundary edges; new F04 part has zero.','Normalized relative units only; Civ6 conversion and in-game verification are outside this task.']
jobs={}
for receipt in sorted((COMP/'jobs').glob('*wait.json')):
    try:r=json.loads(receipt.read_text(encoding='utf-8-sig'))
    except (ValueError,OSError):continue
    if not isinstance(r,dict) or not isinstance(r.get('job'),dict):continue
    j=r['job'];err='Traceback' in (j.get('stderrTail') or '')
    jobs[j['id']]={'id':j['id'],'status':'script_failed' if err else j['status'],'process_exit_code':j.get('exitCode'),'receipt':receipt.relative_to(COMP).as_posix(),'script_failed_despite_exit_zero':err and j.get('exitCode')==0}
m['jobs']=list(jobs.values())
m['state_history']=['submitted: Studio P2.0 geometry','running: geometry task 9825b045','received: raw geometry archived','inspected: 596 tris, three boundary loops, no UV','selected: local cap/UV preparation, 636 closed tris','received: 2K Texture and PBR returned asset faaa1863','inspected: material comparison and local response tuning','exported: standalone v001 and six-instance assembly v006','verified: fresh-process reopen, GLB roundtrip, source fingerprints and interference tests']
(COMP/'manifest.json').write_text(json.dumps(m,ensure_ascii=False,indent=2),encoding='utf-8')
(OUT/'delivery-sha256.json').write_text(json.dumps(m['delivery_sha256'],indent=2),encoding='utf-8')
spec_path=BASE/'assembly-spec.json';spec=json.loads(spec_path.read_text(encoding='utf-8-sig'));spec['components']['F04']['status']='verified_candidate';spec['components']['F04']['verification']='components/engine/inspection/v001/verification.json';spec_path.write_text(json.dumps(spec,ensure_ascii=False,indent=2),encoding='utf-8')
note='**F04 最新实物进度（2026-10-29）**：单件引擎 v001 已完成 Studio 生成、2K 贴图/PBR、Blender 接口整理、六件装配和独立 GLB 验证。636 tris/件，六件共用网格合计 3,816 tris，当前装配 14,351 tris；累计 115 Studio credits，最后核实余额 2,770。交付与限制见 [F04 v001 报告](star-temple-engine-v001.md) 和组件 manifest。船体 v02 与默认主殿 v002 未改；F05 仍待制作。后文历史记录中 F04 未制作的描述已过时。\n\n'
for name in ('model-specs.md','handoff-star-temple-modeling.md'):
    path=ROOT/'docs'/name;old=path.read_text(encoding='utf-8-sig')
    assert '**F04 最新实物进度（2026-10-29）**' not in old
    first,rest=old.split('\n',1);path.write_text(first+'\n\n'+note+rest.lstrip('\n'),encoding='utf-8')
print(json.dumps({'manifest':str(COMP/'manifest.json'),'report':str(report),'preview':str(overview),'status':'verified','credits_used':115,'balance':2770},ensure_ascii=False))
