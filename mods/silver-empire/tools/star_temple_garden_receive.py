import bpy,json,sys
from pathlib import Path
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit
O=R/'models/star-temple/components/garden/raw/candidate-001';dest=O/'geometry-received-scene.blend'
assert not dest.exists()
before={o.name for o in bpy.data.objects};bpy.ops.import_scene.gltf(filepath=str(O/'garden-studio-geometry.glb'));added=[o for o in bpy.data.objects if o.name not in before]
assert added and sum(o.type=='MESH' for o in added)>0
col=bpy.data.collections.new('COL_F05_received_geometry');bpy.context.scene.collection.children.link(col)
for o in added:
 for c in list(o.users_collection):c.objects.unlink(o)
 col.objects.link(o)
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(dest),copy=True)
info={'before':sorted(before),'added':[o.name for o in added],'meshes':[audit(o) for o in added if o.type=='MESH'],'source':'normal Studio GLB download; DCC send menu could not be activated reliably; no DCC import claimed'}
(O/'received-audit.json').write_text(json.dumps(info,indent=2),encoding='utf-8');print(json.dumps({'added':info['added'],'meshes':[{'name':x['name'],'tris':x['tris'],'dimensions':x['dimensions'],'boundary':x['boundary_edges'],'components':len(x['components']),'uv':list(x['uv_layers'])} for x in info['meshes']]}))
