import bpy,bmesh,sys,json,math
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
G=R/'models/star-temple/components/garden';O=G/'inspection/prepared-001';O.mkdir(parents=True,exist_ok=True)
assert not (O/'preparation.json').exists();ob=bpy.data.objects['GEO-garden'];before=audit(ob)
bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table();todo=set(bm.verts);removed=[]
while todo:
 stack=[next(iter(todo))];vs=set()
 while stack:
  v=stack.pop()
  if v in vs:continue
  vs.add(v);todo.discard(v);stack.extend(e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs)
 lo=[min(v.co[i] for v in vs) for i in range(3)];hi=[max(v.co[i] for v in vs) for i in range(3)]
 if lo[0]>.14 and hi[0]>.18:
  removed.append({'vertices':len(vs),'faces':len({f for v in vs for f in v.link_faces}),'bbox_min':lo,'bbox_max':hi,'reason':'overlapping separate docking fragments, including the sole three-face nonmanifold edge; replaced by one broad closed connector'})
  bmesh.ops.delete(bm,geom=list(vs),context='VERTS')
todo={e for e in bm.edges if e.is_boundary};caps=[];kept=[]
while todo:
 seed=next(iter(todo));stack=[seed];es=set()
 while stack:
  e=stack.pop()
  if e in es or e not in todo:continue
  es.add(e);todo.remove(e);stack.extend(x for v in e.verts for x in v.link_edges if x in todo)
 vs={v for e in es for v in e.verts};branched=any(sum(e in es for e in v.link_edges)!=2 for v in vs)
 co=np.array([tuple(v.co) for v in vs]);center=co.mean(axis=0);_,_,vh=np.linalg.svd(co-center);normal=vh[-1];err=float(np.max(np.abs((co-center)@normal)))
 adj={f for e in es for f in e.link_faces};wall_alignment=float(np.mean([abs(np.dot(tuple(f.normal),normal)) for f in adj]))
 horizontal=abs(normal[2])>.97;eligible=not branched and err<.0005 and (horizontal or wall_alignment<.65)
 rec={'edges':len(es),'planar_error':err,'horizontal':bool(horizontal),'adjacent_normal_alignment':wall_alignment,'centre':list(center)}
 if eligible:
  fs=bmesh.ops.holes_fill(bm,edges=list(es),sides=0)['faces'];bmesh.ops.triangulate(bm,faces=fs);caps.append(rec)
 else:kept.append(rec)
# A single solid connector replaces the fragmented original projecting joint.
new=bmesh.ops.create_cube(bm,size=1)['verts']
for v in new:v.co=Vector((.175+v.co.x*.035,v.co.y*.075,.078+v.co.z*.050))
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();ob.data.update()
# Docking end now faces -Y. Keep uniform scale so the pavilion and trees retain their proportions.
ob.data.transform(Matrix.Rotation(-math.pi/2,4,'Z'));ob.data.update();ob.data.set_sharp_from_angle(angle=math.radians(40))
for p in ob.data.polygons:p.use_smooth=True
bpy.context.view_layer.objects.active=ob;ob.select_set(True)
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.02);bpy.ops.object.mode_set(mode='OBJECT')
a=audit(ob);assert not a['zero_area_faces'] and not a['loose_vertices'] and a['nonmanifold_edges']==a['boundary_edges'] and not a['inconsistent_manifold_edges']
dest=O/'garden-prepared.blend';export=O/'garden-prepared-for-studio.glb';bpy.ops.wm.save_as_mainfile(filepath=str(dest));bpy.ops.export_scene.gltf(filepath=str(export),export_format='GLB',use_selection=True,export_cameras=False,export_lights=False)
info={'before':before,'after':a,'removed_docking_fragments':removed,'caps':caps,'preserved_boundary_regions':kept,'new_connector':'closed solid box, .035 x .075 x .050 before rotation','uv':'first UV via smart projection, no original UV existed','working':str(dest),'upload':str(export)}
(O/'preparation.json').write_text(json.dumps(info,indent=2),encoding='utf-8');render([ob],O,'prepared',views=('upper','top','bottom','front'),neutral=True)
print('GARDEN_PREPARED',json.dumps({'tris':a['tris'],'boundary':a['boundary_edges'],'nonmanifold':a['nonmanifold_edges'],'caps':len(caps),'kept':len(kept),'dimensions':a['dimensions']}),flush=True)
