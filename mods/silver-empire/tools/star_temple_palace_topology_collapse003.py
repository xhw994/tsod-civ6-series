"""Feature-protected collapse trial, with measurement instead of assumed locks."""
import bpy,bmesh,json,math,sys
import numpy as np
from pathlib import Path
from mathutils import Vector,kdtree
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render
COMP=ROOT/'models/star-temple/components/palace';OUT=COMP/'inspection/topology-study-v003'
assert not (OUT/'collapse-report.json').exists()
ob=bpy.data.objects['GEO-palace'];source=ob.data.copy();source.calc_loop_triangles()
bm=bmesh.new();bm.from_mesh(source);bm.verts.ensure_lookup_table();uv=bm.loops.layers.uv.active
protected={v.index for v in bm.verts if v.co.z>.23}
for e in bm.edges:
    hard=e.seam or not e.smooth or (e.is_manifold and e.calc_face_angle()>math.radians(30))
    if e.is_manifold:
        for v in e.verts:
            us=[next(l[uv].uv for l in f.loops if l.vert==v) for f in e.link_faces]
            if (us[0]-us[1]).length>1e-7:hard=True
    if hard:protected.update(v.index for v in e.verts)
bm.free();allowed=sorted(set(range(len(source.vertices)))-protected)
SV=[v.co.copy() for v in source.vertices];ST=[tuple(t.vertices) for t in source.loop_triangles]
SU=[[Vector((*source.uv_layers.active.data[l].uv,0)) for l in t.loops] for t in source.loop_triangles]
SB=BVHTree.FromPolygons(SV,ST,all_triangles=True)
base=next(n.image for m in source.materials for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image and 'basecolor' in n.image.name.lower())
w,h=base.size;px=np.empty(w*h*4,dtype=np.float32);base.pixels.foreach_get(px);px=px.reshape(h,w,4)
def color(uv):
    x=float(uv.x)%1*(w-1);y=float(uv.y)%1*(h-1);ix=int(x);iy=int(y);fx=x-ix;fy=y-iy
    return (px[iy,ix,:3]*(1-fx)+px[iy,min(ix+1,w-1),:3]*fx)*(1-fy)+(px[min(iy+1,h-1),ix,:3]*(1-fx)+px[min(iy+1,h-1),min(ix+1,w-1),:3]*fx)*fy
def measure(me):
    me.calc_loop_triangles();kd=kdtree.KDTree(len(me.vertices))
    for i,v in enumerate(me.vertices):kd.insert(v.co,i)
    kd.balance();motion=[kd.find(SV[i])[2] for i in protected]
    vs=[v.co.copy() for v in me.vertices];ts=[tuple(t.vertices) for t in me.loop_triangles];bvh=BVHTree.FromPolygons(vs,ts,all_triangles=True)
    dist=[];col=[]
    for t in me.loop_triangles:
        p=sum((vs[i] for i in t.vertices),Vector())/3
        uv=sum((Vector((*me.uv_layers.active.data[l].uv,0)) for l in t.loops),Vector())/3
        loc,n,idx,d=SB.find_nearest(p);a,b,c=[SV[i] for i in ST[idx]]
        srcuv=barycentric_transform(loc,a,b,c,*SU[idx]);dist.append(d);col.append(float(np.max(np.abs(color(srcuv)-color(uv)))))
    reverse=[bvh.find_nearest(sum((SV[i] for i in ids),Vector())/3)[3] for ids in ST]
    return {'protected_vertices':len(protected),'allowed_vertices':len(allowed),'protected_unchanged':sum(d<1e-7 for d in motion),'protected_distance_max':max(motion),
            'surface_distance_max':max(dist+reverse),'surface_distance_p99':float(np.percentile(dist+reverse,99)),
            'basecolor_delta_max':max(col),'basecolor_delta_p99':float(np.percentile(col,99)),'basecolor_delta_mean':float(np.mean(col))}
reports=[]
for label,invert in [('protected-collapse',False),('inverted-control',True)]:
    ob.data=source.copy()
    for g in list(ob.vertex_groups):ob.vertex_groups.remove(g)
    group=ob.vertex_groups.new(name='TOPO-allowed-cleanup');group.add(allowed,1,'REPLACE')
    mod=ob.modifiers.new('TOPO-guarded-collapse','DECIMATE');mod.decimate_type='COLLAPSE';mod.ratio=.90
    mod.vertex_group=group.name;mod.vertex_group_factor=1000;mod.invert_vertex_group=invert;mod.use_collapse_triangulate=True
    bpy.context.view_layer.objects.active=ob;ob.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    result={'label':label,'ratio':.9,'invert_group':invert,'audit':audit(ob),'comparison':measure(ob.data)};reports.append(result)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(label+'.blend')))
    render([ob],OUT,label+'-material',views=('top','upper'))
(OUT/'collapse-report.json').write_text(json.dumps({'protected_source_indices':sorted(protected),'trials':reports,'credits_used':0},indent=2),encoding='utf-8')
print('F03_COLLAPSE '+json.dumps([{'label':r['label'],'tris':r['audit']['tris'],'comparison':r['comparison']} for r in reports]))
