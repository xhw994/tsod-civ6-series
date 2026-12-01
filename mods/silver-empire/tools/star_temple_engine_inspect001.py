"""Independent raw geometry inspection and neutral fixed views."""
import bpy,json,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render
COMP=ROOT/'models/star-temple/components/engine'
OUT=COMP/'inspection/candidate-001'
OUT.mkdir(parents=True,exist_ok=True)
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and o.get('component')=='F04']
assert meshes
for o in bpy.context.scene.objects:o.hide_render=o not in meshes
data={'objects':[audit(o) for o in meshes],'mesh_count':len(meshes),'tris':sum(len(o.data.loop_triangles) for o in meshes),'images':[{'name':im.name,'size':list(im.size),'packed':bool(im.packed_file)} for im in bpy.data.images if im.type=='IMAGE']}
(OUT/'raw-geometry-audit.json').write_text(json.dumps(data,indent=2),encoding='utf-8')
render(meshes,OUT,'geometry',views=('front','side','top','bottom','upper'),neutral=True)
print('F04_INSPECT '+json.dumps({'mesh_count':len(meshes),'tris':data['tris'],'out':str(OUT)}))
