"""Deliver the measured 10% trial plus a small UV-safe planar edge cleanup."""
import bpy,bmesh,json,math,sys,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render
BASE=ROOT/'models/star-temple';COMP=BASE/'components/palace';STUDY=COMP/'inspection/topology-study-v003';OUT=COMP/'inspection/v003';OUT.mkdir(parents=True,exist_ok=True)
WORK=COMP/'blender/star-temple-palace-working-v003.blend';GLB=COMP/'exports/star-temple-palace-v003.glb';SOURCE=COMP/'blender/star-temple-palace-working-v002.blend'
assert not WORK.exists() and not GLB.exists()
ob=bpy.data.objects['GEO-palace'];trial=json.loads((STUDY/'collapse-report.json').read_text())['trials'][1]
assert audit(ob)['tris']==5516
bm=bmesh.new();bm.from_mesh(ob.data);bm.normal_update();uv=bm.loops.layers.uv.active
edges=[]
for e in bm.edges:
    if not e.is_manifold or e.seam or not e.smooth or e.calc_length()<1e-8:continue
    if max(v.co.z for v in e.verts)>.23 or e.calc_face_angle()>math.radians(.15):continue
    fs=e.link_faces;seam=False
    for v in e.verts:
        us=[next(l[uv].uv for l in f.loops if l.vert==v) for f in fs]
        if (us[0]-us[1]).length>1e-7:seam=True
    if seam:continue
    corner={l.vert:l[uv].uv.copy() for f in fs for l in f.loops}
    origin=e.verts[0].co;x=(e.verts[1].co-origin).normalized();n=(fs[0].normal+fs[1].normal).normalized();y=n.cross(x).normalized()
    a=np.asarray([[(v.co-origin).dot(x),(v.co-origin).dot(y),1] for v in corner]);b=np.asarray([tuple(u) for u in corner.values()])
    if np.max(np.linalg.norm(a@np.linalg.lstsq(a,b,rcond=None)[0]-b,axis=1))*2048<=.05:edges.append(e)
selected_edges=len(edges);bmesh.ops.dissolve_edges(bm,edges=edges,use_verts=True,use_face_split=False);bm.to_mesh(ob.data);bm.free();ob.data.update()
for g in list(ob.vertex_groups):ob.vertex_groups.remove(g)
ob.data.name='MESH-palace-topology-v003';after=audit(ob)
for k in ('boundary_edges','nonmanifold_edges','inconsistent_manifold_edges','zero_area_faces','loose_vertices','loose_edges'):assert after[k]==0,k
assert 5000<=after['tris']<=7500 and len(after['components'])==1
angles=[]
for t in ob.data.loop_triangles:
    a,b,c=[ob.data.vertices[i].co for i in t.vertices]
    angles.append(min(math.degrees((b-a).angle(c-a)),math.degrees((a-b).angle(c-b)),math.degrees((a-c).angle(b-c))))
quality={'skinny_triangles_under_5deg':sum(a<5 for a in angles),'edges':len(ob.data.edges),'quads':sum(len(p.vertices)==4 for p in ob.data.polygons),'ngons':sum(len(p.vertices)>4 for p in ob.data.polygons)}
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(WORK))
for x in bpy.context.scene.objects:x.select_set(x==ob)
bpy.context.view_layer.objects.active=ob
bpy.ops.export_scene.gltf(filepath=str(GLB),export_format='GLB',use_selection=True)
render([ob],OUT,'material',views=('top','front','side','upper'))
render([ob],OUT,'neutral',views=('top','upper'),neutral=True)
with bpy.data.libraries.load(str(SOURCE),link=False) as (src,dst):dst.objects=['GEO-palace']
old=dst.objects[0];bpy.context.scene.collection.objects.link(old);old.name='QC-v002-reference'
source_audit=audit(old)
def surface(ob):
    me=ob.data;me.calc_loop_triangles();vs=[v.co.copy() for v in me.vertices];tris=[tuple(t.vertices) for t in me.loop_triangles]
    return vs,tris,BVHTree.FromPolygons(vs,tris,all_triangles=True)
vs,ts,bvh=surface(ob);sv,st,sb=surface(old)
dist=[]
for verts,tris,tree in ((vs,ts,sb),(sv,st,bvh)):
    for ids in tris:
        p=sum((verts[i] for i in ids),Vector())/3;dist.append(tree.find_nearest(p)[3])
def wire(subject,prefix):
    mats=list(subject.data.materials);gray=bpy.data.materials.new('QC-gray');gray.use_nodes=True
    p=gray.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(.35,.35,.35,1);p.inputs['Roughness'].default_value=.75
    dark=bpy.data.materials.new('QC-wire');dark.use_nodes=True;p=dark.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(.008,.012,.015,1);p.inputs['Roughness'].default_value=.9
    subject.data.materials.clear();subject.data.materials.append(gray)
    cv=bpy.data.curves.new('QC-edges','CURVE');cv.dimensions='3D';cv.bevel_depth=.00014;cv.bevel_resolution=0;cv.materials.append(dark)
    for e in subject.data.edges:
        s=cv.splines.new('POLY');s.points.add(1)
        for point,vi in zip(s.points,e.vertices):point.co=(*subject.data.vertices[vi].co,1)
    line=bpy.data.objects.new('QC-edges',cv);bpy.context.scene.collection.objects.link(line)
    render([subject],OUT,prefix+'-wire',views=('top','upper'))
    render([subject],OUT,prefix+'-detail',views=('top',),scale=.24,target=(.10,-.10,.04))
    bpy.data.objects.remove(line,do_unlink=True);bpy.data.curves.remove(cv);subject.data.materials.clear()
    for m in mats:subject.data.materials.append(m)
    bpy.data.materials.remove(gray);bpy.data.materials.remove(dark)
ob.hide_render=True;old.hide_render=False;wire(old,'before')
old.hide_render=True;ob.hide_render=False;wire(ob,'after')
bpy.data.objects.remove(old,do_unlink=True)
with bpy.data.libraries.load(str(BASE/'blender/star-temple-hull-working-v02.blend'),link=False) as (src,dst):dst.objects=['GEO-hull']
hull=dst.objects[0];ref=bpy.data.collections.new('COL_Reference-Hull-v02-READONLY');bpy.context.scene.collection.children.link(ref);ref.objects.link(hull)
hull['readonly_reference']=True;ref['source_sha256']='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
spec=json.loads((BASE/'assembly-spec.json').read_text())['components']['F03'];ob.location=spec['mount_origin_world'];bpy.context.view_layer.update()
for n in range(1,1000):
    assembly=BASE/('blender/star-temple-assembly-wip-v%03d.blend'%n)
    if not assembly.exists():break
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(assembly))
render([ob,hull],OUT,'assembly-material',views=('top','side','upper'))
report={'status':'exported_pending_verification','source':str(SOURCE),'source_sha256':hashlib.sha256(SOURCE.read_bytes()).hexdigest(),'working_blend':str(WORK),'export_glb':str(GLB),'assembly_blend':str(assembly),
        'method':'Measured 0.90 collapse trial, then 0.15 degree planar dissolve limited to 0.05 pixel UV affine residual; tips above Z .23 untouched by dissolve.',
        'selected_trial':trial,'planar_edges_selected':selected_edges,'before':source_audit,'after':after,'quality':quality,
        'surface_comparison':{'samples':len(dist),'max_distance':max(dist),'p99_distance':float(np.percentile(dist,99))},
        'texture_policy':'Existing atlas and per-corner data retained; no UV unwrap/repack, no texture rebake. UV loop count/hash changes with topology and is not claimed unchanged.',
        'assembly_total_tris':after['tris']+4405,'additional_credits':0}
(OUT/'production-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F03_TOPOLOGY_FINISH '+json.dumps({'tris':after['tris'],'polygons':after['polygons'],'quality':quality,'assembly':str(assembly)}))
