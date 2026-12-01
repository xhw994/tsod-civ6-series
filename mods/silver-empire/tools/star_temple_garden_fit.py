import bpy,bmesh,json,sys,math
from pathlib import Path
from mathutils import Vector,Matrix
from mathutils.bvhtree import BVHTree
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render,bounds
G=R/'models/star-temple/components/garden';O=G/'inspection/fit-001';O.mkdir(parents=True,exist_ok=True);assert not (O/'fit.json').exists()
with bpy.data.libraries.load(str(G/'inspection/prepared-003/garden-prepared.blend'),link=False) as (a,b):b.objects=['GEO-garden']
ob=b.objects[0];bpy.context.scene.collection.objects.link(ob);ob.matrix_world=Matrix.Identity(4);ob.location=(0,.402,.122);bpy.context.view_layer.update()
bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table();todo=set(bm.verts);groups=[];trees=[]
while todo:
 stack=[next(iter(todo))];vs=set()
 while stack:
  v=stack.pop()
  if v in vs:continue
  vs.add(v);todo.discard(v);stack.extend(e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs)
 fs={f for v in vs for f in v.link_faces};ids={v:i for i,v in enumerate(vs)};pts=[v.co.copy() for v in vs];polys=[[ids[v] for v in f.verts] for f in fs]
 vol=sum(f.verts[0].co.dot(f.verts[1].co.cross(f.verts[2].co))/6 for f in fs)
 groups.append({'index':len(groups),'vertices':len(vs),'triangles':len(fs),'points':pts,'volume':vol,'bbox_min':[min(v.co[i] for v in vs) for i in range(3)],'bbox_max':[max(v.co[i] for v in vs) for i in range(3)]});trees.append(BVHTree.FromPolygons(pts,polys,all_triangles=True))
bm.free();edges=[]
for i,g in enumerate(groups):
 for j in range(i):
  h=groups[j]
  gapbox=math.sqrt(sum(max(g['bbox_min'][k]-h['bbox_max'][k],h['bbox_min'][k]-g['bbox_max'][k],0)**2 for k in range(3)))
  if gapbox>.0015:continue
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
def tree(o):
 o.data.calc_loop_triangles();return BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],[list(t.vertices) for t in o.data.loop_triangles],all_triangles=True)
gt=tree(ob);palace=bpy.data.objects['GEO-palace'];hull=bpy.data.objects['GEO-hull'];intersections={o.name:len(gt.overlap(tree(o))) for o in bpy.context.scene.objects if o.type=='MESH' and o!=ob}
report={'garden':audit(ob),'component_support':{'root':root,'groups':groups,'edges':edges,'all_reachable':len(seen)==len(groups),'unsupported':[i for i in range(len(groups)) if i not in seen],'tolerance':.0015},'intersections':intersections,'mount_matrix':[list(r) for r in ob.matrix_world],'whitelist':'lower garden shell intentionally buried into hull raised end; docking projection may engage palace mounting edge','interface_revision':'preserve candidate proportions: footprint X .26936, Y .3825; docking end -Y, centre Y .402; lower shell embedded to align garden deck with palace access level'}
(O/'fit.json').write_text(json.dumps(report,indent=2),encoding='utf-8');bpy.ops.wm.save_as_mainfile(filepath=str(O/'assembly-fit.blend'))
render([o for o in bpy.context.scene.objects if o.type=='MESH'],O,'assembly',views=('upper','side','top'))
print('GARDEN_FIT',json.dumps({'supported':len(seen),'components':len(groups),'intersections':intersections}),flush=True)
