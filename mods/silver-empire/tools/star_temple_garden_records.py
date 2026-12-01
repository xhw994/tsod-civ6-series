"""Finalize records only after independent F05 verification succeeds."""
import json,hashlib,datetime
from pathlib import Path
R=Path(__file__).resolve().parents[1];G=R/'models/star-temple/components/garden';O=G/'inspection/v002'
v=json.loads((O/'verification.json').read_text());assert v['passed']
now=datetime.datetime.now(datetime.timezone.utc).isoformat();m=json.loads((G/'manifest.json').read_text())
m['status']='verified';m['updated_utc']=now;m['best_version']='v002';m['best_candidate']='candidate-001'
m['browser']='Authorized main Edge and in-app browser DOM only; IAB used for file upload/download; no desktop control'
for x in m['credits']['ledger']:x['status']='completed'
m['credits']['completion_evidence']='inspection/preflight/studio-pbr-completed.jpg'
c=m['candidates'][0];c['status']='verified';c['options']['texture']='2K, original UV, Remove Lighting, style None; PBR completed'
c['pbr']={'asset_id':'900ded6e-3351-40bf-a654-3d18f56b6190','page':'https://studio.tripo3d.ai/workspace/texture-pbr/900ded6e-3351-40bf-a654-3d18f56b6190','file':'raw/candidate-001/pbr001/garden-studio-pbr.glb','sha256':hashlib.sha256((G/'raw/candidate-001/pbr001/garden-studio-pbr.glb').read_bytes()).hexdigest(),'report':'inspection/v001/material-report.json','status':'completed'}
m['delivery']={'working':str(G/'blender/star-temple-garden-working-v002.blend'),'export':str(G/'exports/star-temple-garden-v002.glb'),'assembly':str(R/'models/star-temple/blender/star-temple-assembly-wip-v010.blend'),'textures':str(G/'textures/v001'),'report':str(R/'docs/star-temple-garden-v002.md'),'verification':str(O/'verification.json'),'files':v['files'],'tris':v['working']['tris'],'dimensions':v['working']['dimensions'],'components':len(v['component_support']['groups']),'assembly_tris':v['assembly_tris'],'verified_utc':now}
m['stages']=[{'stage':s,'status':'completed'} for s in ('submitted','running','received','inspected','selected','exported','verified')]
m['failed_or_rejected']=[{'stage':'material-001 assembly append','reason':'Studio source occupied GEO-garden name; canonical object received suffix .001. Standalone file/export preserved. Fixed with explicit rename in v002; no repeat paid action.'},{'stage':'trial-plate','reason':'Deleting the whole flower-bed overlay removed the green-white divisions and retained the slit; rejected.'}]
m['limitations']=['Irregular low-poly triangle mesh; simplified pavilion and conical trees; some generated texture detail and local waviness remain.','Garden contains overlapping closed structural subcomponents, not boolean-unified topology.','Hull derivative retains 49 source boundary edges and one source winding inconsistency; original v02 SHA unchanged.','DCC transfer did not complete; normal Studio GLB download imported through DSH instead.','No Civ6 host skeleton, CN6/FGX, atlas/LOD or in-game validation.']
specp=R/'models/star-temple/assembly-spec.json';spec=json.loads(specp.read_text());f=spec['components']['F05'];f['status']='verified_candidate_v002';f['actual_dimensions_xyz']=v['working']['dimensions'];f['actual_tris']=v['working']['tris'];f['verification']=str(O/'verification.json');m['interface']=f
spec['latest_verified_assembly']=str(R/'models/star-temple/blender/star-temple-assembly-wip-v010.blend');spec['latest_verified_assembly_tris']=v['assembly_tris']
specp.write_text(json.dumps(spec,ensure_ascii=False,indent=2),encoding='utf-8');(G/'manifest.json').write_text(json.dumps(m,ensure_ascii=False,indent=2),encoding='utf-8')
notice='**最新实物进度（2026-10-30）**：已根据用户要求完成既有部件减面/局部找平，并完成 F05 花园 v002 的 Studio 生成、2K Texture/PBR、接口修整、装配及独立重开/GLB 验证。当前单件 tris：船体清理副本 3,259，主殿 v005 4,388，引擎 v002 492×6，花园 v002 1,832；整舰 v010 合计 **12,431 tris**。F05 用 115 credits，最后核实余额 2,655。当前装配为 `models/star-temple/blender/star-temple-assembly-wip-v010.blend`，详见 [F05 v002 报告](star-temple-garden-v002.md)、[清理报告](star-temple-cleanup-v003.md) 与组件 manifest。船体源 v02 未变；后文旧的“F05 待制作”和旧默认版本属于历史记录。候选尚未由用户作美术定稿确认，也未完成 Civ6 实机适配。\n\n'
for name in ('handoff-star-temple-modeling.md','model-specs.md'):
 p=R/'docs'/name;s=p.read_text(encoding='utf-8');first,rest=s.split('\n',1)
 if notice not in s:p.write_text(first+'\n\n'+notice+rest.lstrip('\n'),encoding='utf-8')
report=R/'docs/star-temple-garden-v002.md';s=report.read_text(encoding='utf-8');s=s.replace('最终独立验证结果以组件 `inspection/v002/verification.json` 为准。','独立验证已通过，结果见组件 `inspection/v002/verification.json`。')
s+='\n实际验证：尺寸往返误差 '+format(v['dimension_error'],'.9g')+'；36 个结构连通块全部通过支撑联系检查；花园对主殿/六引擎交叉为 0；花园与船体下壳有意嵌合的三角对数 '+str(v['garden_intersections']['GEO-hull'])+'。GLB 单网格、单材质、三张内嵌 2K 图，无外部依赖。文件 SHA-256 见 manifest 与 verification.json。\n'
report.write_text(s,encoding='utf-8');print('GARDEN_RECORDS_VERIFIED',m['delivery']['tris'],v['assembly_tris'])
