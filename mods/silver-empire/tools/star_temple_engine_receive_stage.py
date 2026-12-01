"""Short DSH GUI reception/archive; stage and paths come from reviewed request JSON."""
import bpy,json,hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
COMP=ROOT/'models/star-temple/components/engine'
cfg=json.loads((COMP/'jobs/receive-request.json').read_text(encoding='utf-8-sig'))
stage=cfg['stage'];src=Path(cfg['source']);out=COMP/'raw/candidate-001'/stage
save=out/'received-scene.blend';out.mkdir(parents=True,exist_ok=True)
assert not save.exists(), 'Read existing preserved stage instead of duplicate import'
before=set(bpy.data.objects)
before_state={'file':bpy.data.filepath,'is_dirty':bpy.data.is_dirty,'objects':[o.name for o in before]}
bpy.ops.import_scene.gltf(filepath=str(src))
new=[o for o in bpy.data.objects if o not in before]
assert sum(o.type=='MESH' for o in new)==1
col=bpy.data.collections.new('COL_F04_STUDIO_'+stage.upper());bpy.context.scene.collection.children.link(col)
for i,o in enumerate(new):
    for c in list(o.users_collection):c.objects.unlink(o)
    col.objects.link(o)
    o.name=('GEO-engine-studio-' if o.type=='MESH' else 'NODE-engine-studio-')+stage+'-'+str(i)
    o['component']='F04';o['stage']=stage
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(save))
report={'stage':stage,'source':str(src),'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'transport':'Studio standard GLB export + DSH import; DCC handshake immediately closed','before':before_state,'added':[{'name':o.name,'type':o.type,'dimensions':list(o.dimensions)} for o in new],'preserved_before':[o.name for o in before],'saved_scene':str(save)}
(out/'receive-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F04_RECEIVE_STAGE '+json.dumps(report))
