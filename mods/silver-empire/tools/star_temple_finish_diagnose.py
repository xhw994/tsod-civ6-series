import bpy,json,sys,math
from pathlib import Path
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
B=R/'models/star-temple';O=B/'inspection/finish-v001';O.mkdir(parents=True,exist_ok=True)
assert not (O/'mesh-inventory.json').exists()
bpy.ops.wm.open_mainfile(filepath=str(B/'blender/star-temple-assembly-wip-v010.blend'))
records={}
for name in ('GEO-hull','GEO-garden','GEO-palace'):
 ob=bpy.data.objects[name];ob.data.calc_loop_triangles()
 records[name]={'audit':audit(ob),'vertices':[list(v.co) for v in ob.data.vertices],'triangles':[list(t.vertices) for t in ob.data.loop_triangles],'materials':[]}
 for mat in ob.data.materials:
  if mat and mat.use_nodes:
   records[name]['materials'].append({'name':mat.name,'nodes':[{'name':n.name,'type':n.type,'image':n.image.name if n.type=='TEX_IMAGE' and n.image else None} for n in mat.node_tree.nodes]})
(O/'mesh-inventory.json').write_text(json.dumps(records,indent=2))
for name,label in [('GEO-hull','hull-before'),('GEO-garden','garden-before')]:
 ob=bpy.data.objects[name]
 for o in bpy.context.scene.objects:o.hide_render=o!=ob
 render([ob],O,label,views=('side','upper'),neutral=True)
 render([ob],O,label+'-material',views=('side',))
print('FINISH_DIAGNOSED',flush=True)
