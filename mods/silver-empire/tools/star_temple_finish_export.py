import bpy,bmesh,json,sys,math
from pathlib import Path
from mathutils import Matrix,Vector
from mathutils.bvhtree import BVHTree
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
B=R/'models/star-temple';O=B/'inspection/finish-v001';dest=B/'blender/star-temple-assembly-wip-v012.blend';assert not dest.exists()
bpy.ops.wm.open_mainfile(filepath=str(B/'blender/star-temple-assembly-wip-v011.blend'))
ob=bpy.data.objects['GEO-hull'];bm=bmesh.new();bm.from_mesh(ob.data);todo={e for e in bm.edges if e.is_boundary};patches=[]
while todo:
 stack=[next(iter(todo))];es=set()
 while stack:
  e=stack.pop()
  if e in es:continue
  es.add(e);todo.discard(e);stack.extend(x for v in e.verts for x in v.link_edges if x in todo)
 vs={v for e in es for v in e.verts};assert len(es) in (7,17) and all(sum(e in es for e in v.link_edges)==2 for v in vs)
 assert max(max(v.co[i] for v in vs)-min(v.co[i] for v in vs) for i in range(3))<.04
 center=bm.verts.new(sum((v.co for v in vs),Vector())/len(vs))
 fs=[bm.faces.new((e.verts[0],e.verts[1],center)) for e in es];uv=bm.loops.layers.uv.active
 for f in fs:
  f.smooth=True
  for l in f.loops:l[uv].uv=(.4,.23)
 patches.append({'edges':len(es),'faces':len(fs)})
assert len(patches)==4
loose=[e for e in bm.edges if not e.link_faces];assert len(loose)<=4
bmesh.ops.delete(bm,geom=loose,context='EDGES')
isolated=[v for v in bm.verts if not v.link_edges]
if isolated:bmesh.ops.delete(bm,geom=isolated,context='VERTS')
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();ob.data.update();a=audit(ob);print('PATCH_AUDIT',json.dumps({k:a[k] for k in ('tris','boundary_edges','nonmanifold_edges','zero_area_faces')}),flush=True);assert a['boundary_edges']==a['nonmanifold_edges']==a['zero_area_faces']==0
ob.data.calc_loop_triangles();tree=BVHTree.FromPolygons([v.co for v in ob.data.vertices],[list(t.vertices) for t in ob.data.loop_triangles],all_triangles=True);mounts=[]
for e in [o for o in bpy.context.scene.objects if o.name.startswith('GEO-engine-')]:
 hit,n,i,d=tree.ray_cast(Vector((e.location.x,e.location.y,-1)),Vector((0,0,1)));assert hit
 old=e.location.z;e.location.z=hit.z+.002;mounts.append({'name':e.name,'old_z':old,'new_z':e.location.z,'mount_surface_z':hit.z,'engagement':.002})
for o in bpy.context.scene.objects:o.hide_render=False
bpy.context.view_layer.update();bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(dest));rows=[]
for slug,name,version in [('hull','GEO-hull','v04'),('garden','GEO-garden','v003'),('palace','GEO-palace','v006'),('engine','GEO-engine-01','v003')]:
 bpy.ops.wm.open_mainfile(filepath=str(dest));ob=bpy.data.objects[name]
 for o in list(bpy.data.objects):
  if o!=ob:bpy.data.objects.remove(o,do_unlink=True)
 ob.matrix_world=Matrix.Identity(4);ob.name='GEO-'+slug;ob.select_set(True);bpy.context.view_layer.objects.active=ob
 folder=B if slug=='hull' else B/'components'/slug;save=folder/'blender'/('star-temple-'+slug+'-working-'+version+'.blend');exp=folder/'exports'/('star-temple-'+slug+'-'+version+'.glb');assert not save.exists() and not exp.exists()
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(save));bpy.ops.export_scene.gltf(filepath=str(exp),export_format='GLB',use_selection=True,export_cameras=False,export_lights=False)
 rows.append({'slug':slug,'version':version,'working':str(save),'export':str(exp),'audit':audit(ob)})
report={'assembly':str(dest),'parts':rows,'engine_mounts':mounts,'hull_local_patches':patches,'credits':0};(O/'exports.json').write_text(json.dumps(report,indent=2))
bpy.ops.wm.open_mainfile(filepath=str(dest));render([o for o in bpy.context.scene.objects if o.type=='MESH'],O,'selected',views=('upper','side','bottom'))
print('FINISH_EXPORTED',flush=True)
