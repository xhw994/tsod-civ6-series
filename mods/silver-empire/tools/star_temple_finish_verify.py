import bpy,json,sys,hashlib,struct,math
from pathlib import Path
from mathutils.bvhtree import BVHTree
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
B=R/'models/star-temple';O=B/'inspection/finish-v001';data=json.loads((O/'exports.json').read_text());rows=[]
assert not (O/'verification.json').exists()
for p in data['parts']:
 bpy.ops.wm.open_mainfile(filepath=p['working']);obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(obs)==1;a=audit(obs[0]);assert a['tris']==p['audit']['tris']
 assert all(a[k]==0 for k in ('boundary_edges','nonmanifold_edges','inconsistent_manifold_edges','zero_area_faces','loose_vertices','loose_edges'))
 assert a['signed_volume_local']>0
 assert all(math.isfinite(c) for uv in obs[0].data.uv_layers for l in uv.data for c in l.uv)
 for m in a['materials']:assert all(n['packed'] and n['size']==[2048,2048] for n in m['image_nodes'])
 blob=Path(p['export']).read_bytes();length,typ=struct.unpack_from('<II',blob,12);doc=json.loads(blob[20:20+length]);assert len(doc['meshes'])==1 and all('uri' not in x for x in doc['buffers']) and all('bufferView' in x and 'uri' not in x for x in doc['images'])
 for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
 bpy.ops.import_scene.gltf(filepath=p['export']);obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(obs)==1;b=audit(obs[0]);error=max(abs(x-y) for x,y in zip(a['dimensions'],b['dimensions']));assert b['tris']==a['tris'] and error<1e-6
 rows.append({'slug':p['slug'],'working':a,'roundtrip':b,'dimension_error':error,'embedded_images':len(doc['images']),'external_dependencies':False,'files':{s:hashlib.sha256(Path(p[s]).read_bytes()).hexdigest() for s in ('working','export')}})
bpy.ops.wm.open_mainfile(filepath=data['assembly']);obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(obs)==9
engines=[o for o in obs if o.name.startswith('GEO-engine-')];assert len(engines)==6 and len({o.data.as_pointer() for o in engines})==1
trees={}
for o in obs:
 o.data.calc_loop_triangles();trees[o.name]=BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],[list(t.vertices) for t in o.data.loop_triangles],all_triangles=True)
tests=[]
for i,a in enumerate(obs):
 for b in obs[i+1:]:
  hits=len(trees[a.name].overlap(trees[b.name]));allowed='GEO-hull' in (a.name,b.name);tests.append({'a':a.name,'b':b.name,'triangle_pairs':hits,'intentional_hull_engagement':allowed});assert allowed or hits==0
h=hashlib.sha256((B/'blender/star-temple-hull-working-v02.blend').read_bytes()).hexdigest();assert h=='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
report={'passed':True,'parts':rows,'assembly':data['assembly'],'assembly_tris':sum(audit(o)['tris'] for o in obs),'intersections':tests,'engine_shared_meshes':1,'hull_source_sha256':h,'credits':0}
(O/'verification.json').write_text(json.dumps(report,indent=2));render(obs,O,'verified',views=('upper','side','bottom'));print('FINISH_VERIFIED',report['assembly_tris'],flush=True)
