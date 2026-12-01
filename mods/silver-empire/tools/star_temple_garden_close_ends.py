import bpy,bmesh,json,sys,math
from pathlib import Path
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
G=R/'models/star-temple/components/garden';O=G/'inspection/prepared-002';O.mkdir(parents=True,exist_ok=True);assert not (O/'preparation.json').exists();ob=bpy.data.objects['GEO-garden']
bm=bmesh.new();bm.from_mesh(ob.data);todo={e for e in bm.edges if e.is_boundary};caps=[]
while todo:
 seed=next(iter(todo));stack=[seed];es=set()
 while stack:
  e=stack.pop()
  if e in es or e not in todo:continue
  es.add(e);todo.remove(e);stack.extend(x for v in e.verts for x in v.link_edges if x in todo)
 vs={v for e in es for v in e.verts};assert all(sum(e in es for e in v.link_edges)==2 for v in vs)
 zmin=min(v.co.z for v in vs);zmax=max(v.co.z for v in vs)
 # Regions were inspected in upper/bottom views and recorded in prepared-001:
 # underside ribs terminate below deck; upper rings are pavilion roof/ceiling interfaces.
 assert zmax<.105 or (.119<zmin and zmax<.138), (zmin,zmax)
 fs=bmesh.ops.holes_fill(bm,edges=list(es),sides=0)['faces'];bmesh.ops.triangulate(bm,faces=fs);caps.append({'edges':len(es),'zmin':zmin,'zmax':zmax,'role':'underside/outer-rib termination' if zmax<.105 else 'pavilion roof/ceiling end surface'})
# Tessellation can leave a non-planar rib-end polygon unfilled. Cap those residual
# simple loops with a local fan; the original outline and all source vertices stay fixed.
left={e for e in bm.edges if e.is_boundary}
while left:
 stack=[next(iter(left))];es=set()
 while stack:
  e=stack.pop()
  if e in es or e not in left:continue
  es.add(e);left.remove(e);stack.extend(x for v in e.verts for x in v.link_edges if x in left)
 vs={v for e in es for v in e.verts};assert len(es)<=16 and all(sum(e in es for e in v.link_edges)==2 for v in vs)
 center=sum((v.co for v in vs),__import__('mathutils').Vector())/len(vs);cv=bm.verts.new(center)
 for e in es:bm.faces.new((e.verts[0],e.verts[1],cv))
 caps.append({'edges':len(es),'role':'local triangle-fan cap for residual non-planar rib end'})
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();ob.data.update();ob.data.set_sharp_from_angle(angle=math.radians(40))
bpy.context.view_layer.objects.active=ob;ob.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.02);bpy.ops.object.mode_set(mode='OBJECT')
a=audit(ob)
(O/'closure-audit.json').write_text(json.dumps(a,indent=2),encoding='utf-8')
print('CLOSURE_AUDIT',json.dumps({k:a[k] for k in ['tris','boundary_edges','nonmanifold_edges','zero_area_faces','inconsistent_manifold_edges']}),flush=True)
assert not a['boundary_edges'] and not a['nonmanifold_edges'] and not a['zero_area_faces'] and not a['inconsistent_manifold_edges'];assert 1500<=a['tris']<=2500
dest=O/'garden-prepared.blend';export=O/'garden-prepared-for-studio.glb';bpy.ops.wm.save_as_mainfile(filepath=str(dest));bpy.ops.export_scene.gltf(filepath=str(export),export_format='GLB',use_selection=True,export_cameras=False,export_lights=False)
(O/'preparation.json').write_text(json.dumps({'audit':a,'additional_caps':caps,'working':str(dest),'upload':str(export),'credits':0,'intentional_components':'separate opaque vegetation, pavilion and overlapping shell/docking solids; spatial support checked during assembly'},indent=2),encoding='utf-8');render([ob],O,'prepared',views=('upper','bottom','side','top'),neutral=True)
print('GARDEN_CLOSED',json.dumps({'tris':a['tris'],'components':len(a['components']),'boundary':a['boundary_edges'],'extra_caps':len(caps)}),flush=True)
