import bpy,sys,json,hashlib,math
from pathlib import Path
from mathutils.bvhtree import BVHTree
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
O=R/'models/star-temple/inspection/cleanup-v003';data=json.loads((O/'exports.json').read_text());rows=[]
for p in data['parts']:
 bpy.ops.wm.open_mainfile(filepath=p['working']);obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(obs)==1
 a=audit(obs[0]);assert a['tris']==p['audit']['tris'] and a['uv_layers']==p['audit']['uv_layers']
 assert not a['zero_area_faces'] and not a['loose_vertices']
 # Hull v02 and the selected hull derivative both contain one inherited winding inconsistency.
 assert a['inconsistent_manifold_edges']==(1 if p['slug']=='hull' else 0)
 assert a['boundary_edges']==(49 if p['slug']=='hull' else 0)
 for mat in a['materials']:
  assert len(mat['image_nodes'])>=3 and all(n['packed'] and min(n['size'])>0 for n in mat['image_nodes'])
 for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
 bpy.ops.import_scene.gltf(filepath=p['export']);obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(obs)==1
 b=audit(obs[0]);assert b['tris']==a['tris'];dim_error=max(abs(x-y) for x,y in zip(a['dimensions'],b['dimensions']));assert dim_error<1e-6
 assert len(b['materials'])==1 and all(n['packed'] for m in b['materials'] for n in m['image_nodes'])
 rows.append({'slug':p['slug'],'working':a,'roundtrip':b,'dimension_error':dim_error,'passed':True})
bpy.ops.wm.open_mainfile(filepath=data['assembly']);obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(obs)==8
es=[o for o in obs if o.name.startswith('GEO-engine-')];assert len(es)==6 and len({o.data.as_pointer() for o in es})==1
aa=[audit(o) for o in obs];trees={}
for o in obs:
 o.data.calc_loop_triangles();trees[o.name]=BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],[list(t.vertices) for t in o.data.loop_triangles],all_triangles=True)
tests=[]
for i,a in enumerate(obs):
 for b in obs[i+1:]:
  if 'GEO-hull' in (a.name,b.name):continue
  hits=len(trees[a.name].overlap(trees[b.name]));tests.append({'a':a.name,'b':b.name,'triangle_intersections':hits});assert hits==0
source=R/'models/star-temple/blender/star-temple-hull-working-v02.blend';sha=hashlib.sha256(source.read_bytes()).hexdigest();assert sha=='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
report={'passed':True,'parts':rows,'assembly_audits':aa,'assembly_tris':sum(a['tris'] for a in aa),'engine_shared_meshes':1,'interference_tests':tests,'overlap_whitelist':'intentional palace mounting and engine rear engagement with hull, retained transforms','hull_source_sha256':sha,'credits':0}
(O/'verification.json').write_text(json.dumps(report,indent=2),encoding='utf-8');render(obs,O,'verified',views=('upper','bottom'))
print('CLEANUP_VERIFIED',report['assembly_tris'],flush=True)
