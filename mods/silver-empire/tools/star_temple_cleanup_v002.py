import bpy,bmesh,sys,json,math
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
O=R/'models/star-temple/inspection/cleanup-v002';O.mkdir(parents=True,exist_ok=True)
assert not (O/'selection.json').exists()
ob=bpy.data.objects['GEO-palace'];source=ob.data.copy();source.calc_loop_triangles()
sv=[v.co.copy() for v in source.vertices];st=[list(t.vertices) for t in source.loop_triangles];tree=BVHTree.FromPolygons(sv,st,all_triangles=True)
def amin(vs):
 a,b,c=[v.co for v in vs];return min((b-a).angle(c-a,0),(a-b).angle(c-b,0),(a-c).angle(b-c,0))
def shape(me):
 me.calc_loop_triangles();vs=[v.co.copy() for v in me.vertices];ts=[list(t.vertices) for t in me.loop_triangles];bt=BVHTree.FromPolygons(vs,ts,all_triangles=True)
 ds=[tree.find_nearest(sum((vs[i] for i in ids),Vector())/3)[3] for ids in ts]
 ds += [bt.find_nearest(sum((sv[i] for i in ids),Vector())/3)[3] for ids in st]
 return {'max':max(ds),'p99':float(np.percentile(ds,99))}
trials=[];valid=[]
for ratio in (.96,.92,.88,.84,.80,.76,.74):
 ob.data=source.copy();bpy.context.view_layer.objects.active=ob
 for x in bpy.context.view_layer.objects:x.select_set(x==ob)
 md=ob.modifiers.new('coplanar-only','DECIMATE');md.decimate_type='DISSOLVE';md.angle_limit=math.radians(2);md.delimit={'NORMAL','MATERIAL','SEAM','SHARP','UV'};bpy.ops.object.modifier_apply(modifier=md.name)
 md=ob.modifiers.new('controlled-reduction','DECIMATE');md.ratio=ratio;md.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier=md.name)
 bm=bmesh.new();bm.from_mesh(ob.data);uv=bm.loops.layers.uv.active;flips=0
 for iteration in range(6):
  changed=0
  for e in list(bm.edges):
   if not e.is_valid or not e.is_manifold or e.seam or e.calc_face_angle()>math.radians(5):continue
   fs=list(e.link_faces)
   if any(len(f.verts)!=3 for f in fs):continue
   a,b=e.verts;c=next(v for v in fs[0].verts if v not in e.verts);d=next(v for v in fs[1].verts if v not in e.verts)
   if len({a,b,c,d})!=4 or any(x.other_vert(c)==d for x in c.link_edges):continue
   old=min(amin(f.verts) for f in fs);new=min(amin((c,d,a)),amin((d,c,b)))
   if old>math.radians(15) or new<old+math.radians(2):continue
   vals={};seam=False
   for f in fs:
    for l in f.loops:
     if l.vert in vals and (vals[l.vert]-l[uv].uv).length>1e-7:seam=True
     vals[l.vert]=l[uv].uv.copy()
   if seam:continue
   normal=(fs[0].normal+fs[1].normal).normalized();origin=a.co.copy();xx=(b.co-origin).normalized();yy=normal.cross(xx).normalized()
   if max((v.co-origin).dot(normal) for v in vals)-min((v.co-origin).dot(normal) for v in vals)>.0002:continue
   co={v:np.array([(v.co-origin).dot(xx),(v.co-origin).dot(yy)]) for v in vals}
   def orient(a,b,c):
    p=co[b]-co[a];q=co[c]-co[a];return p[0]*q[1]-p[1]*q[0]
   if orient(a,b,c)*orient(a,b,d)>=0 or orient(c,d,a)*orient(c,d,b)>=0:continue
   aa=np.array([[*co[v],1] for v in vals]);uu=np.array([tuple(vals[v]) for v in vals]);uv_err=np.max(np.linalg.norm(aa@np.linalg.lstsq(aa,uu,rcond=None)[0]-uu,axis=1))*2048
   if uv_err>1.5:continue
   result=bmesh.ops.rotate_edges(bm,edges=[e],use_ccw=False)
   for edge in result['edges']:
    for f in edge.link_faces:
     for l in f.loops:l[uv].uv=vals[l.vert]
     f.normal_update()
   changed+=1;flips+=1
  if not changed:break
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();ob.data.update()
 a=audit(ob);bad=sum(amin([ob.data.vertices[i] for i in t.vertices])<math.radians(5) for t in ob.data.loop_triangles);dist=shape(ob.data)
 ok=not a['boundary_edges'] and not a['nonmanifold_edges'] and not a['zero_area_faces'] and len(a['components'])==1 and bad<209 and dist['p99']<.00085 and dist['max']<.003
 row={'ratio':ratio,'audit':a,'skinny':bad,'edge_flips':flips,'surface_error':dist,'eligible':ok};trials.append(row)
 print('TRIAL',ratio,a['tris'],bad,flips,dist,ok,flush=True)
 if ok:valid.append((a['tris'],ob.data.copy(),row))
(O/'trials.json').write_text(json.dumps(trials,indent=2),encoding='utf-8')
assert valid,'No eligible result; source and previous scenes remain unchanged'
_,best,chosen=min(valid,key=lambda x:x[0]);ob.data=best
# Split normals only at actual major turns; do not subdivide or smooth vertex positions.
shading=[]
for name in ['GEO-hull','GEO-palace','GEO-engine-01']:
 o=bpy.data.objects[name];me=o.data
 for p in me.polygons:p.use_smooth=True
 me.set_sharp_from_angle(angle=math.radians(40 if name=='GEO-palace' else 45))
 shading.append({'name':name,'sharp_edges':sum(e.use_edge_sharp for e in me.edges)})
dest=R/'models/star-temple/blender/star-temple-assembly-wip-v008.blend';assert not dest.exists()
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(dest))
(O/'selection.json').write_text(json.dumps({'assembly':str(dest),'palace':chosen,'shading':shading,'credits':0},indent=2),encoding='utf-8')
allobs=[o for o in bpy.context.scene.objects if o.type=='MESH']
render(allobs,O,'assembly',views=('upper','bottom','side','top'))
for o in allobs:o.hide_render=o!=ob
render([ob],O,'palace',views=('upper','front'),neutral=False)
render([ob],O,'palace-neutral',views=('upper','front'),neutral=True)
print('CLEANUP_SELECTED',json.dumps({'assembly':str(dest),'palace_tris':chosen['audit']['tris'],'skinny':chosen['skinny']}),flush=True)
