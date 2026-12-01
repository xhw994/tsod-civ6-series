import bpy,bmesh,sys,math,json
from pathlib import Path
from mathutils import Matrix,Vector
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
G=R/'models/star-temple/components/garden';O=G/'inspection/candidate-001';O.mkdir(parents=True,exist_ok=True)
ob=next(o for o in bpy.data.objects if o.name.startswith('tripo_node_'))
for o in list(bpy.data.objects):
 if o!=ob:bpy.data.objects.remove(o,do_unlink=True)
ob.data.transform(ob.matrix_world);ob.matrix_world=Matrix.Identity(4);ob.data.transform(Matrix.Rotation(math.pi/2,4,'Z'));ob.name='GEO-garden'
lo=Vector([min(v.co[i] for v in ob.data.vertices) for i in range(3)]);hi=Vector([max(v.co[i] for v in ob.data.vertices) for i in range(3)]);center=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z));factor=.38/(hi.x-lo.x)
for v in ob.data.vertices:v.co=(v.co-center)*factor
ob.data.update();bpy.context.view_layer.update()
bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table();bm.edges.ensure_lookup_table();todo={e for e in bm.edges if e.is_boundary};groups=[]
while todo:
 seed=next(iter(todo));stack=[seed];es=set()
 while stack:
  e=stack.pop()
  if e in es or e not in todo:continue
  es.add(e);todo.remove(e);stack.extend(x for v in e.verts for x in v.link_edges if x in todo)
 vs={v for e in es for v in e.verts};lo=[min(v.co[i] for v in vs) for i in range(3)];hi=[max(v.co[i] for v in vs) for i in range(3)]
 groups.append({'edges':len(es),'branched':any(sum(x in es for x in v.link_edges)!=2 for v in vs),'vertices':[v.index for v in vs],'bbox_min':lo,'bbox_max':hi,'dimensions':[hi[i]-lo[i] for i in range(3)]})
bm.free();info={'audit':audit(ob),'boundary_groups':groups,'transform':{'rotate_z':math.pi/2,'scale_uniform':factor,'origin':'bottom bbox centre'},'reference':'art/star-temple/serenity-garden-module-v1.png'}
(O/'geometry-audit.json').write_text(json.dumps(info,indent=2),encoding='utf-8');dest=O/'garden-normalized-source.blend';assert not dest.exists();bpy.ops.wm.save_as_mainfile(filepath=str(dest))
render([ob],O,'geometry',views=('upper','top','bottom','side','front'),neutral=True)
print('GARDEN_INSPECTED',json.dumps({'tris':info['audit']['tris'],'components':len(info['audit']['components']),'boundary_groups':len(groups)}),flush=True)
