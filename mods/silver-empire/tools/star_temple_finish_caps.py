import bpy,bmesh,json,sys
from pathlib import Path
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit
B=R/'models/star-temple';O=B/'inspection/finish-v001';assert not (O/'capped-shape.blend').exists()
bpy.ops.wm.open_mainfile(filepath=str(O/'shape-trial/shape.blend'));report={}
for name,cut in [('GEO-hull',.135),('GEO-garden',.081)]:
 ob=bpy.data.objects[name];bm=bmesh.new();bm.from_mesh(ob.data);todo={e for e in bm.edges if e.is_boundary};regions=[]
 while todo:
  stack=[next(iter(todo))];es=set()
  while stack:
   e=stack.pop()
   if e in es:continue
   es.add(e);todo.discard(e);stack.extend(x for v in e.verts for x in v.link_edges if x in todo)
  vs={v for e in es for v in e.verts};record={'edges':len(es),'vertices':len(vs),'bbox_min':[min(v.co[i] for v in vs) for i in range(3)],'bbox_max':[max(v.co[i] for v in vs) for i in range(3)],'closed':all(sum(e in es for e in v.link_edges)==2 for v in vs),'capped':False}
  if record['closed'] and all(abs(v.co.z-cut)<1e-6 for v in vs):
   fs=bmesh.ops.triangle_fill(bm,edges=list(es),use_beauty=True)['geom'];record['capped']=True;record['new_faces']=sum(isinstance(f,bmesh.types.BMFace) for f in fs)
  regions.append(record)
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();ob.data.update();a=audit(ob);assert a['zero_area_faces']==0
 if name=='GEO-garden':assert a['boundary_edges']==0 and a['nonmanifold_edges']==0
 report[name]={'regions':regions,'audit':a}
(O/'caps-report.json').write_text(json.dumps(report,indent=2));bpy.ops.wm.save_as_mainfile(filepath=str(O/'capped-shape.blend'));print('CAPS_DONE',flush=True)
