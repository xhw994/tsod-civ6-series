import bpy,bmesh,json,sys
from pathlib import Path
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
G=R/'models/star-temple/components/garden';O=G/'inspection/trial-plate';O.mkdir(parents=True,exist_ok=True)
assert not (O/'garden-trial.blend').exists()
bpy.ops.wm.open_mainfile(filepath=str(G/'blender/star-temple-garden-working-v001.blend'))
ob=next(o for o in bpy.context.scene.objects if o.type=='MESH');ob.name='GEO-garden'
bm=bmesh.new();bm.from_mesh(ob.data);todo=set(bm.verts);groups=[]
while todo:
 stack=[next(iter(todo))];vs=set()
 while stack:
  v=stack.pop()
  if v in vs:continue
  vs.add(v);todo.discard(v);stack.extend(e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs)
 lo=min(v.co.z for v in vs);hi=max(v.co.z for v in vs)
 if len(vs)>60 and lo>.09 and hi<.10 and hi-lo<.003:groups.append(vs)
assert len(groups)==1
removed={'vertices':len(groups[0]),'faces':len({f for v in groups[0] for f in v.link_faces})}
bmesh.ops.delete(bm,geom=list(groups[0]),context='VERTS');bm.to_mesh(ob.data);bm.free();ob.data.update()
a=audit(ob);assert 1500<=a['tris']<=2500 and a['boundary_edges']==0
bpy.ops.wm.save_as_mainfile(filepath=str(O/'garden-trial.blend'))
(O/'audit.json').write_text(json.dumps({'removed':removed,'audit':a},indent=2))
render([ob],O,'trial',views=('upper','top'))
print('TRIAL_DONE',a['tris'],flush=True)
