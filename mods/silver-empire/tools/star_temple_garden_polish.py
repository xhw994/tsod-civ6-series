import bpy,bmesh,json,sys,math
from pathlib import Path
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
O=R/'models/star-temple/components/garden/inspection/prepared-003';O.mkdir(parents=True,exist_ok=True);assert not (O/'preparation.json').exists();ob=bpy.data.objects['GEO-garden']
bm=bmesh.new();bm.from_mesh(ob.data);todo=set(bm.verts);changes=[]
while todo:
 stack=[next(iter(todo))];vs=set()
 while stack:
  v=stack.pop()
  if v in vs:continue
  vs.add(v);todo.discard(v);stack.extend(e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs)
 lo=[min(v.co[i] for v in vs) for i in range(3)];hi=[max(v.co[i] for v in vs) for i in range(3)]
 if len(vs)==8 and abs((hi[0]-lo[0])-.075)<1e-5 and hi[1]<-.15:
  edges={e for v in vs for e in v.link_edges};bmesh.ops.bevel(bm,geom=list(edges),offset=.003,segments=1,affect='EDGES');changes.append({'role':'docking connector','bevel':.003,'segments':1})
 elif .09<lo[2] and hi[2]<.10 and hi[2]-lo[2]<.003 and len(vs)>60:
  for v in vs:v.co.z+=.0008
  changes.append({'role':'thin garden pathway/bed plate','z_shift':.0008,'reason':'separate capped underside from coplanar main deck to avoid z fighting'})
bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3]);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();ob.data.update();ob.data.set_sharp_from_angle(angle=math.radians(45))
bpy.context.view_layer.objects.active=ob;ob.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.02);bpy.ops.object.mode_set(mode='OBJECT')
a=audit(ob);assert not a['boundary_edges'] and not a['nonmanifold_edges'] and not a['zero_area_faces'];dest=O/'garden-prepared.blend';export=O/'garden-prepared-for-studio.glb';bpy.ops.wm.save_as_mainfile(filepath=str(dest));bpy.ops.export_scene.gltf(filepath=str(export),export_format='GLB',use_selection=True,export_cameras=False,export_lights=False)
(O/'preparation.json').write_text(json.dumps({'audit':a,'changes':changes,'working':str(dest),'upload':str(export)},indent=2),encoding='utf-8');render([ob],O,'prepared',views=('upper','top','bottom'),neutral=True);print('GARDEN_POLISHED',a['tris'],changes,flush=True)
