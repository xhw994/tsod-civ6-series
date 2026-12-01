import bpy,bmesh,json,sys
from pathlib import Path
from mathutils.bvhtree import BVHTree
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import render
G=R/'models/star-temple/components/garden';O=G/'inspection/local-diagnosis';O.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(G/'blender/star-temple-garden-working-v001.blend'));ob=next(o for o in bpy.context.scene.objects if o.type=='MESH');me=ob.data;me.calc_loop_triangles()
tree=BVHTree.FromPolygons([v.co for v in me.vertices],[list(t.vertices) for t in me.loop_triangles],all_triangles=True)
hits=[]
for i,j in tree.overlap(tree):
 if i>=j or set(me.loop_triangles[i].vertices)&set(me.loop_triangles[j].vertices):continue
 hits.append({'triangles':[i,j],'points':[[list(me.vertices[k].co) for k in me.loop_triangles[t].vertices] for t in (i,j)]})
(O/'intersections.json').write_text(json.dumps(hits,indent=2))
render([ob],O,'neutral',views=('upper','top'),neutral=True)
print('DIAGNOSED',len(hits),flush=True)
