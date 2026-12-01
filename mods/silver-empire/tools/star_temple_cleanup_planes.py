import bpy,bmesh,json,sys,math
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render,bounds
O=R/'models/star-temple/inspection/cleanup-v003';O.mkdir(parents=True,exist_ok=True)
assert not (O/'plane-adjustments.json').exists()
ob=bpy.data.objects['GEO-palace'];bm=bmesh.new();bm.from_mesh(ob.data);bm.normal_update()
todo={f for f in bm.faces if f.normal.z>math.cos(math.radians(12))};patches=[]
while todo:
 seed=next(iter(todo));stack=[seed];group=set()
 while stack:
  f=stack.pop()
  if f in group or f not in todo:continue
  group.add(f);todo.remove(f)
  stack.extend(g for e in f.edges for g in e.link_faces if g in todo and abs(g.calc_center_median().z-seed.calc_center_median().z)<.0015)
 vs={v for f in group for v in f.verts};area=sum(f.calc_area() for f in group)
 lo=[min(v.co[i] for v in vs) for i in range(3)];hi=[max(v.co[i] for v in vs) for i in range(3)]
 z=sum(f.calc_center_median().z*f.calc_area() for f in group)/max(area,1e-20)
 move=max(abs(v.co.z-z) for v in vs)
 if len(group)>=3 and area>.00012 and max(hi[0]-lo[0],hi[1]-lo[1])>.025 and .00001<move<.0008:
  for v in vs:v.co.z=z
  patches.append({'faces':len(group),'vertices':len(vs),'area':area,'z':z,'max_displacement':move,'bbox_min':lo,'bbox_max':hi})
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();ob.data.update();ob.data.set_sharp_from_angle(angle=math.radians(40))
result={'palace_planar_patches':patches,'palace_audit':audit(ob),'credits':0}
assert not result['palace_audit']['zero_area_faces'] and not result['palace_audit']['nonmanifold_edges']
hull=bpy.data.objects['GEO-hull'];hull.data.calc_loop_triangles();bt=BVHTree.FromPolygons([hull.matrix_world@v.co for v in hull.data.vertices],[list(t.vertices) for t in hull.data.loop_triangles],all_triangles=True)
samples=[]
for y in (.24,.28,.32,.36,.40,.44,.48):
 row=[]
 for x in (-.22,-.18,-.14,-.1,-.05,0,.05,.1,.14,.18,.22):
  p,n,i,d=bt.ray_cast(Vector((x,y,1)),Vector((0,0,-1)))
  row.append({'x':x,'z':p.z if p else None})
 samples.append({'y':y,'hits':row})
result['garden_interface_hull_samples']=samples
dest=R/'models/star-temple/blender/star-temple-assembly-wip-v009.blend';assert not dest.exists();bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(dest))
result['assembly']=str(dest);(O/'plane-adjustments.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
allobs=[o for o in bpy.context.scene.objects if o.type=='MESH'];render(allobs,O,'assembly',views=('upper','top'))
for o in allobs:o.hide_render=o!=ob
render([ob],O,'palace',views=('upper','front'))
print('PLANE_ADJUSTMENTS',json.dumps({'patches':len(patches),'max_displacement':max((p['max_displacement'] for p in patches),default=0),'tris':result['palace_audit']['tris']}),flush=True)
