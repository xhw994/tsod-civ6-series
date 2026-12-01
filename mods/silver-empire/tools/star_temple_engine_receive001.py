"""Short GUI import and complete scene preservation. Never delete pre-existing objects."""
import bpy,json,hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
RAW=ROOT/'models/star-temple/components/engine/raw/candidate-001'
SRC=RAW/'studio-geometry-9825b045.glb'
SAVE=RAW/'geometry-received-scene.blend'
assert not SAVE.exists(), 'Already received; recover existing snapshot instead'
before=set(bpy.data.objects)
before_state={'filepath':bpy.data.filepath,'is_dirty':bpy.data.is_dirty,'objects':[o.name for o in before]}
bpy.ops.import_scene.gltf(filepath=str(SRC))
new=[o for o in bpy.data.objects if o not in before]
col=bpy.data.collections.new('COL_F04_RAW_CANDIDATE_001_GEOMETRY')
bpy.context.scene.collection.children.link(col)
for i,o in enumerate(new):
    for c in list(o.users_collection): c.objects.unlink(o)
    col.objects.link(o)
    o.name=('GEO-engine-raw001-' if o.type=='MESH' else 'RAW-engine-node001-')+str(i)
    o['component']='F04';o['candidate']='candidate-001'
report={'source':str(SRC),'source_sha256':hashlib.sha256(SRC.read_bytes()).hexdigest(),'transport':'Studio normal GLB export; webpage DCC connection failed while local single receiver was running','before':before_state,'added_objects':[{'name':o.name,'type':o.type,'dimensions':list(o.dimensions)} for o in new],'preserved_preexisting':[o.name for o in before]}
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(SAVE))
report['saved_scene']=str(SAVE)
(RAW/'receive-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F04_RECEIVED '+json.dumps(report))
