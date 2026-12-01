"""Local edge cleanup trials on v002 copies; no Studio calls or source saves."""
import bpy,bmesh,json,sys,math,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render
COMP=ROOT/'models/star-temple/components/palace';OUT=COMP/'inspection/topology-study-v003';OUT.mkdir(parents=True,exist_ok=True)
assert not (OUT/'study-report.json').exists(), 'Read existing trial instead of overwriting'
ob=bpy.data.objects['GEO-palace'];source=ob.data.copy();source.calc_loop_triangles()

def surface_samples(me):
    me.calc_loop_triangles();uv=me.uv_layers.active.data
    vs=[v.co.copy() for v in me.vertices];ts=[tuple(t.vertices) for t in me.loop_triangles]
    uvs=[[Vector((uv[l].uv.x,uv[l].uv.y,0)) for l in t.loops] for t in me.loop_triangles]
    return vs,ts,uvs,BVHTree.FromPolygons(vs,ts,all_triangles=True)
SV,ST,SU,SB=surface_samples(source)
def compare(me):
    vs,ts,uvs,bvh=surface_samples(me);ds=[];uvd=[]
    for ids,uv in zip(ts,uvs):
        corners=[vs[i] for i in ids]
        for weights in ((1/3,1/3,1/3),(.6,.2,.2),(.2,.6,.2),(.2,.2,.6)):
            p=sum((v*w for v,w in zip(corners,weights)),Vector())
            want=sum((u*w for u,w in zip(uv,weights)),Vector())
            loc,n,idx,dist=SB.find_nearest(p)
            if idx is None:continue
            a,b,c=[SV[i] for i in ST[idx]]
            got=barycentric_transform(loc,a,b,c,*SU[idx])
            ds.append(dist);uvd.append((got-want).length*2048)
    reverse=[]
    for ids in ST:
        p=sum((SV[i] for i in ids),Vector())/3
        reverse.append(bvh.find_nearest(p)[3])
    return {'max_surface_distance':max(ds+reverse),'rms_surface_distance':float(np.sqrt(np.mean(np.square(ds)))),
            'uv_error_px_max':max(uvd),'uv_error_px_p99':float(np.percentile(uvd,99)),
            'samples':len(ds)+len(reverse)}

def edge_uv_affine(e,layer):
    fs=e.link_faces
    for v in e.verts:
        u=[next(l[layer].uv for l in f.loops if l.vert==v) for f in fs]
        if (u[0]-u[1]).length>1e-7:return None
    corners={}
    for f in fs:
        for l in f.loops:corners[l.vert]=l[layer].uv.copy()
    origin=e.verts[0].co;axis=(e.verts[1].co-origin).normalized();normal=(fs[0].normal+fs[1].normal).normalized();axis2=normal.cross(axis).normalized()
    pts=[];uvs=[]
    for v,u in corners.items():
        d=v.co-origin;pts.append([d.dot(axis),d.dot(axis2),1]);uvs.append(tuple(u))
    a=np.asarray(pts);b=np.asarray(uvs);fit=np.linalg.lstsq(a,b,rcond=None)[0]
    return float(np.max(np.linalg.norm(a@fit-b,axis=1))*2048)

def wire(prefix):
    orig=list(ob.data.materials)
    gray=bpy.data.materials.new('QC-gray');gray.use_nodes=True
    bs=gray.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.35,.35,.35,1);bs.inputs['Roughness'].default_value=.75
    dark=bpy.data.materials.new('QC-wire');dark.use_nodes=True
    bs=dark.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.008,.012,.015,1);bs.inputs['Roughness'].default_value=.9
    ob.data.materials.clear();ob.data.materials.append(gray)
    curve=bpy.data.curves.new('QC-topology-edges','CURVE');curve.dimensions='3D';curve.bevel_depth=.00014;curve.bevel_resolution=0;curve.resolution_u=1;curve.materials.append(dark)
    for e in ob.data.edges:
        sp=curve.splines.new('POLY');sp.points.add(1)
        for p,vi in zip(sp.points,e.vertices):p.co=(*ob.data.vertices[vi].co,1)
    line=bpy.data.objects.new('QC-topology-edges',curve);bpy.context.scene.collection.objects.link(line)
    render([ob],OUT,prefix+'-wire',views=('top','upper'))
    bpy.data.objects.remove(line,do_unlink=True);bpy.data.curves.remove(curve)
    ob.data.materials.clear()
    for m in orig:ob.data.materials.append(m)
    bpy.data.materials.remove(gray);bpy.data.materials.remove(dark)

before=audit(ob)
bm=bmesh.new();bm.from_mesh(source);angles=[math.degrees(e.calc_face_angle()) for e in bm.edges if e.is_manifold]
stats={'edges':len(bm.edges),'face_angle_below_degrees':{str(t):sum(a<t for a in angles) for t in (.05,.25,.5,1,2,5,15)},'min_triangle_angle_degrees':[]}
for t in source.loop_triangles:
    a,b,c=[source.vertices[i].co for i in t.vertices]
    if min((b-a).length,(c-b).length,(a-c).length)>1e-10:
        stats['min_triangle_angle_degrees'].append(min(math.degrees((b-a).angle(c-a)),math.degrees((a-b).angle(c-b)),math.degrees((a-c).angle(b-c))))
stats['skinny_triangles_under_5deg']=sum(a<5 for a in stats.pop('min_triangle_angle_degrees'))
bm.free();wire('before')
trials=[]
for label,angle,uvlimit in [('conservative',.5,.25),('moderate',1.5,.5)]:
    me=source.copy();ob.data=me
    bm=bmesh.new();bm.from_mesh(me);bm.normal_update();layer=bm.loops.layers.uv.active
    candidates=[];errors=[]
    for e in bm.edges:
        if not e.is_manifold or e.seam or not e.smooth or e.calc_length()<1e-8:continue
        if max(v.co.z for v in e.verts)>.23:continue
        if math.degrees(e.calc_face_angle())>angle:continue
        err=edge_uv_affine(e,layer)
        if err is not None and err<=uvlimit:candidates.append(e);errors.append(err)
    bmesh.ops.dissolve_edges(bm,edges=candidates,use_verts=True,use_face_split=False)
    bm.to_mesh(me);bm.free();me.update();bpy.context.view_layer.update()
    result={'label':label,'normal_angle_limit_degrees':angle,'uv_affine_limit_px':uvlimit,'selected_edges':len(candidates),'audit':audit(ob),'comparison':compare(me)}
    trials.append(result)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(label+'.blend')))
    wire(label)
    render([ob],OUT,label+'-material',views=('top','upper'))
ob.data=source
report={'source_blend':str(COMP/'blender/star-temple-palace-working-v002.blend'),'source_sha256':hashlib.sha256((COMP/'blender/star-temple-palace-working-v002.blend').read_bytes()).hexdigest(),'before':before,'statistics':stats,'trials':trials,'credits_used':0}
(OUT/'study-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F03_TOPOLOGY_STUDY '+json.dumps([{'label':t['label'],'polygons':t['audit']['polygons'],'tris':t['audit']['tris'],'edges':t['selected_edges'],'uv_px_p99':t['comparison']['uv_error_px_p99'],'surface_error':t['comparison']['max_surface_distance']} for t in trials]))
