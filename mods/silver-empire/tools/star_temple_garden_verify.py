import bpy,bmesh,json,sys,hashlib,struct,math
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
G=R/'models/star-temple/components/garden';O=G/'inspection/v002';save=G/'blender/star-temple-garden-working-v002.blend';exp=G/'exports/star-temple-garden-v002.glb';assembly=R/'models/star-temple/blender/star-temple-assembly-wip-v010.blend'
assert not (O/'verification.json').exists()
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def meshes():return [o for o in bpy.context.scene.objects if o.type=='MESH']
def check_shader(ob):
 assert len(ob.data.materials)==1
 mat=ob.data.materials[0];p=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
 assert not p.inputs['Alpha'].is_linked and p.inputs['Alpha'].default_value==1
 assert p.inputs['Emission Strength'].default_value==0
 ims=[n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and any(s.is_linked for s in n.outputs)]
 assert len(ims)>=3 and all(im and im.packed_file and list(im.size)==[2048,2048] for im in ims)
 return {'opaque':True,'emission':0,'used_images':[im.name for im in ims]}
def tree(o):
 o.data.calc_loop_triangles();return BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],[list(t.vertices) for t in o.data.loop_triangles],all_triangles=True)
bpy.ops.wm.open_mainfile(filepath=str(save));obs=meshes();assert len(obs)==1 and obs[0].name=='GEO-garden';ob=obs[0];a=audit(ob);shader=check_shader(ob)
assert a['tris']==1832 and 1500<=a['tris']<=2500
assert not any(a[k] for k in ('boundary_edges','nonmanifold_edges','inconsistent_manifold_edges','zero_area_faces','loose_vertices','loose_edges'))
assert all(math.isfinite(c) for uv in ob.data.uv_layers for l in uv.data for c in l.uv)
bm=bmesh.new();bm.from_mesh(ob.data);todo=set(bm.verts);groups=[];trees=[]
while todo:
 stack=[next(iter(todo))];vs=set()
 while stack:
  v=stack.pop()
  if v in vs:continue
  vs.add(v);todo.discard(v);stack.extend(e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs)
 fs={f for v in vs for f in v.link_faces};ids={v:i for i,v in enumerate(vs)};pts=[v.co.copy() for v in vs];polys=[[ids[v] for v in f.verts] for f in fs]
 vol=sum(f.verts[0].co.dot(f.verts[1].co.cross(f.verts[2].co))/6 for f in fs);assert vol>0,vol
 groups.append({'index':len(groups),'vertices':len(vs),'triangles':len(fs),'points':pts,'volume':vol,'bbox_min':[min(v.co[i] for v in vs) for i in range(3)],'bbox_max':[max(v.co[i] for v in vs) for i in range(3)]});trees.append(BVHTree.FromPolygons(pts,polys,all_triangles=True))
bm.free();edges=[]
for i,g in enumerate(groups):
 for j in range(i):
  h=groups[j];boxgap=math.sqrt(sum(max(g['bbox_min'][k]-h['bbox_max'][k],h['bbox_min'][k]-g['bbox_max'][k],0)**2 for k in range(3)))
  if boxgap>.0015:continue
  overlap=bool(trees[i].overlap(trees[j]));gap=0 if overlap else min([trees[j].find_nearest(p)[3] for p in g['points']]+[trees[i].find_nearest(p)[3] for p in h['points']])
  if gap<=.0015:edges.append({'a':i,'b':j,'surface_gap':gap,'overlap':overlap})
root=max(range(len(groups)),key=lambda i:groups[i]['triangles']);seen={root};stack=[root]
while stack:
 i=stack.pop()
 for e in edges:
  if i in (e['a'],e['b']):
   j=e['b'] if i==e['a'] else e['a']
   if j not in seen:seen.add(j);stack.append(j)
for g in groups:del g['points']
support={'root':root,'groups':groups,'edges':edges,'all_reachable':len(seen)==len(groups),'unsupported':[i for i in range(len(groups)) if i not in seen],'tolerance':.0015}
(O/'support-check.json').write_text(json.dumps(support,indent=2));assert support['all_reachable'],support['unsupported']
render(obs,O,'working-verified',views=('upper',))
blob=exp.read_bytes();magic,version,length=struct.unpack_from('<III',blob);assert magic==0x46546c67 and version==2 and length==len(blob)
jlen,jtype=struct.unpack_from('<II',blob,12);assert jtype==0x4e4f534a;doc=json.loads(blob[20:20+jlen]);assert all('uri' not in b for b in doc['buffers']) and all('bufferView' in im and 'uri' not in im for im in doc['images'])
assert len(doc['meshes'])==1 and len(doc['materials'])==1 and len(doc['images'])==3
assert doc['materials'][0].get('alphaMode','OPAQUE')=='OPAQUE'
assert len(doc.get('cameras',[]))==0
for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
bpy.ops.import_scene.gltf(filepath=str(exp));obs=meshes();assert len(obs)==1;b=audit(obs[0]);assert b['tris']==a['tris'];dim_error=max(abs(x-y) for x,y in zip(a['dimensions'],b['dimensions']));assert dim_error<1e-6;roundtrip_shader=check_shader(obs[0])
render(obs,O,'glb-verified',views=('upper',))
bpy.ops.wm.open_mainfile(filepath=str(assembly));obs=meshes();assert len(obs)==9 and len({o.data.as_pointer() for o in obs})==4
es=[o for o in obs if o.name.startswith('GEO-engine-')];assert len(es)==6 and len({o.data.as_pointer() for o in es})==1
aa=[audit(o) for o in obs];assert sum(x['tris'] for x in aa)==12431
garden=bpy.data.objects['GEO-garden'];gt=tree(garden);intersections={o.name:len(gt.overlap(tree(o))) for o in obs if o!=garden};assert all(n==0 for k,n in intersections.items() if k!='GEO-hull')
source=R/'models/star-temple/blender/star-temple-hull-working-v02.blend';h=sha(source);assert h=='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
report={'passed':True,'working':a,'working_shader':shader,'roundtrip':b,'roundtrip_shader':roundtrip_shader,'dimension_error':dim_error,'component_support':support,'glb':{'bytes':len(blob),'meshes':1,'materials':1,'embedded_images':3,'external_dependencies':False},'assembly_audits':aa,'assembly_tris':sum(x['tris'] for x in aa),'engine_shared_meshes':1,'garden_intersections':intersections,'whitelist':'intentional lower garden shell embedding into hull raised end; closed overlapping structural subcomponents retained within garden','hull_source_sha256':h,'files':{str(p):{'bytes':p.stat().st_size,'sha256':sha(p)} for p in (save,exp,assembly)}}
(O/'verification.json').write_text(json.dumps(report,indent=2));render(obs,O,'verified-assembly',views=('upper','bottom'))
print('GARDEN_VERIFIED',report['assembly_tris'],flush=True)
