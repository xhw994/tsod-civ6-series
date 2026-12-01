"""Improve skinny triangles by constrained diagonal flips, then deliver v004."""
import bpy,bmesh,json,math,sys
import numpy as np
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
COMP=ROOT/'models/star-temple/components/palace';OUT=COMP/'inspection/v004';OUT.mkdir(parents=True,exist_ok=True)
assert not (OUT/'flip-report.json').exists()
ob=bpy.data.objects['GEO-palace'];bm=bmesh.new();bm.from_mesh(ob.data);bm.normal_update();layer=bm.loops.layers.uv.active
def angles(vs):
    a,b,c=[v.co for v in vs]
    return [math.degrees((b-a).angle(c-a)),math.degrees((a-b).angle(c-b)),math.degrees((a-c).angle(b-c))]
def bad_count():return sum(min(angles(f.verts))<5 for f in bm.faces if len(f.verts)==3)
before_bad=bad_count();flips=[]
for pass_id in range(3):
    candidates=sorted([e for e in bm.edges if e.is_manifold and all(len(f.verts)==3 for f in e.link_faces)],key=lambda e:min(min(angles(f.verts)) for f in e.link_faces))
    changed=0
    for edge in candidates:
        if not edge.is_valid or not edge.is_manifold or edge.seam or not edge.smooth:continue
        fs=list(edge.link_faces)
        if not all(len(f.verts)==3 for f in fs) or edge.calc_face_angle()>math.radians(3):continue
        a,b=list(edge.verts);c=next(v for v in fs[0].verts if v not in edge.verts);d=next(v for v in fs[1].verts if v not in edge.verts)
        if len({a,b,c,d})!=4 or max(v.co.z for v in (a,b,c,d))>.23:continue
        if any(e.other_vert(c)==d for e in c.link_edges):continue
        old=[min(angles(f.verts)) for f in fs];new=[min(angles((c,d,a))),min(angles((d,c,b)))]
        if min(old)>12 or min(new)<min(old)+2 or sum(x<5 for x in new)>sum(x<5 for x in old):continue
        uvs={};seam=False
        for f in fs:
            for loop in f.loops:
                if loop.vert in uvs and (uvs[loop.vert]-loop[layer].uv).length>1e-7:seam=True
                uvs[loop.vert]=loop[layer].uv.copy()
        if seam:continue
        n=(fs[0].normal+fs[1].normal).normalized();origin=a.co;x=(b.co-origin).normalized();y=n.cross(x).normalized()
        heights=[(v.co-origin).dot(n) for v in (a,b,c,d)]
        if max(heights)-min(heights)>.00015:continue
        coords={v:np.array([(v.co-origin).dot(x),(v.co-origin).dot(y)]) for v in (a,b,c,d)}
        def orient(p,q,r):
            v=coords[q]-coords[p];w=coords[r]-coords[p];return v[0]*w[1]-v[1]*w[0]
        if orient(a,b,c)*orient(a,b,d)>=0 or orient(c,d,a)*orient(c,d,b)>=0:continue
        aa=np.asarray([[*coords[v],1] for v in (a,b,c,d)]);uu=np.asarray([tuple(uvs[v]) for v in (a,b,c,d)])
        uv_error=float(np.max(np.linalg.norm(aa@np.linalg.lstsq(aa,uu,rcond=None)[0]-uu,axis=1))*2048)
        if uv_error>.5:continue
        result=bmesh.ops.rotate_edges(bm,edges=[edge],use_ccw=False)
        if not result['edges']:continue
        for newedge in result['edges']:
            for f in newedge.link_faces:
                for loop in f.loops:loop[layer].uv=uvs[loop.vert]
                f.normal_update()
        flips.append({'pass':pass_id,'old_min_angles':old,'new_min_angles':new,'uv_affine_error_px':uv_error});changed+=1
    bm.normal_update()
    if changed==0:break
after_bad=bad_count();assert after_bad<=before_bad
bm.to_mesh(ob.data);bm.free();ob.data.update()
flip_report={'source_version':'v003 decimation trial','skinny_triangles_before':before_bad,'skinny_triangles_after':after_bad,'flips':flips,'vertices_moved':0,'constraints':{'face_angle_degrees':3,'height_deviation_max':.00015,'uv_affine_error_px':.5,'spire_z_protection':.23}}
(OUT/'flip-report.json').write_text(json.dumps(flip_report,indent=2),encoding='utf-8')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'after-flips-before-delivery.blend'))
code=(ROOT/'tools/star_temple_palace_topology_finish003.py').read_text(encoding='utf-8')
code=code.replace('inspection/v003','inspection/v004').replace('working-v003.blend','working-v004.blend').replace('palace-v003.glb','palace-v004.glb')
exec(compile(code,str(ROOT/'tools/star_temple_palace_topology_finish003.py')+' [v004 paths]','exec'),globals())
report['diagonal_flip_refinement']=flip_report
(OUT/'production-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F03_FLIPS '+json.dumps({'flips':len(flips),'skinny_before':before_bad,'skinny_after':after_bad}))
