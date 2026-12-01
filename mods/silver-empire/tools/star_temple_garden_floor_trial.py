import bpy,bmesh,json,sys
from pathlib import Path
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
G=R/'models/star-temple/components/garden';O=G/'inspection/trial-floor';O.mkdir(parents=True,exist_ok=True);assert not (O/'garden-trial.blend').exists()
bpy.ops.wm.open_mainfile(filepath=str(G/'blender/star-temple-garden-working-v001.blend'));ob=next(o for o in bpy.context.scene.objects if o.type=='MESH');ob.name='GEO-garden'
bm=bmesh.new();bm.from_mesh(ob.data);todo=set(bm.verts);groups=[]
while todo:
 stack=[next(iter(todo))];vs=set()
 while stack:
  v=stack.pop()
  if v in vs:continue
  vs.add(v);todo.discard(v);stack.extend(e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs)
 groups.append(vs)
body=max(groups,key=len);moves=[]
for v in body:
 if .09<v.co.z<.106 and (v.co.x/.1347)**2+(v.co.y/.18)**2<.82:
  old=list(v.co);v.co.z=.092;moves.append({'from':old,'to':list(v.co)})
assert 3<len(moves)<150,len(moves)
bm.normal_update();bm.to_mesh(ob.data);bm.free();ob.data.update();a=audit(ob)
assert a['boundary_edges']==0 and a['zero_area_faces']==0
bpy.ops.wm.save_as_mainfile(filepath=str(O/'garden-trial.blend'));(O/'audit.json').write_text(json.dumps({'moves':moves,'audit':a},indent=2))
render([ob],O,'trial',views=('upper','top'))
print('FLOOR_TRIAL_DONE',len(moves),flush=True)
