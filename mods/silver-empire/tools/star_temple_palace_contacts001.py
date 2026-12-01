"""Physical contact graph of separate architectural shells; read-only."""
import bpy,bmesh,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parents[1] / 'models/star-temple/components/palace'
ob=next(o for o in bpy.data.objects if o.type=='MESH' and o.name!='Cube')
bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table();bm.faces.ensure_lookup_table()
todo=set(bm.verts);groups=[]
while todo:
    stack=[min(todo,key=lambda v:v.index)];vs=set()
    while stack:
        v=stack.pop()
        if v in vs:continue
        vs.add(v);todo.discard(v);stack.extend(e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs)
    fs={f for v in vs for f in v.link_faces}
    verts=sorted(vs,key=lambda v:v.index);idx={v:i for i,v in enumerate(verts)}
    co=[v.co.copy() for v in verts];faces=[[idx[v] for v in f.verts] for f in fs]
    groups.append({'vs':co,'fs':faces,'lo':[min(v[i] for v in co) for i in range(3)],'hi':[max(v[i] for v in co) for i in range(3)],'vindices':[v.index for v in verts]})
trees=[BVHTree.FromPolygons(g['vs'],g['fs'],epsilon=1e-7) for g in groups]
parent=list(range(len(groups)))
def find(x):
    while parent[x]!=x:parent[x]=parent[parent[x]];x=parent[x]
    return x
def union(a,b):parent[find(a)]=find(b)
links=[]
for i,a in enumerate(groups):
    for j in range(i):
        b=groups[j]
        if any(a['lo'][k]>b['hi'][k]+.001 or b['lo'][k]>a['hi'][k]+.001 for k in range(3)):continue
        overlaps=trees[i].overlap(trees[j])
        if overlaps:union(i,j);links.append({'a':i,'b':j,'intersection_triangle_pairs':len(overlaps)});continue
        dist=min((trees[j].find_nearest(v)[3] for v in a['vs']),default=1e9)
        dist=min(dist,min((trees[i].find_nearest(v)[3] for v in b['vs']),default=1e9))
        if dist<=.001:union(i,j);links.append({'a':i,'b':j,'nearest_distance':dist})
clusters={}
for i in range(len(groups)):clusters.setdefault(find(i),[]).append(i)
result={'objects_source':ob.name,'shells':len(groups),'contact_tolerance':.001,'normal_caveat':'Intersections and unsigned nearest distance only; does not infer inside/outside from unreliable normals.',
        'clusters':sorted(clusters.values(),key=len,reverse=True),'links':links,
        'groups':[{'id':i,'vertices':len(g['vs']),'bbox_min':g['lo'],'bbox_max':g['hi'],'vertex_indices':g['vindices']} for i,g in enumerate(groups)]}
bm.free();out=ROOT/'inspection/candidate-001/contact-report.json';out.write_text(json.dumps(result,indent=2),encoding='utf-8')
print('F03_CONTACTS '+json.dumps({'shells':len(groups),'physical_clusters':len(clusters),'cluster_sizes':sorted([len(c) for c in clusters.values()],reverse=True)}))
