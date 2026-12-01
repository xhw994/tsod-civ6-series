import bpy,bmesh,json,sys,math
import numpy as np
from pathlib import Path
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
O=R/'models/star-temple/inspection/cleanup-v001';ob=bpy.data.objects['GEO-palace'];source=ob.data.copy();trials=[];valid=[]
def angle(vs):
 a,b,c=[v.co for v in vs];return min((b-a).angle(c-a,0),(a-b).angle(c-b,0),(a-c).angle(b-c,0))
for ratio in (.82,.74):
 ob.data=source.copy();bpy.context.view_layer.objects.active=ob
 for o in bpy.context.view_layer.objects:o.select_set(o==ob)
 md=ob.modifiers.new('palace-reduction','DECIMATE');md.ratio=ratio;md.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier=md.name)
 bm=bmesh.new();bm.from_mesh(ob.data);uv=bm.loops.layers.uv.active;flips=0
 for iteration in range(4):
  changed=0
  for e in list(bm.edges):
   if not e.is_valid or not e.is_manifold or e.seam or not e.smooth or e.calc_face_angle()>math.radians(3):continue
   fs=list(e.link_faces)
   if any(len(f.verts)!=3 for f in fs):continue
   a,b=e.verts;c=next(v for v in fs[0].verts if v not in e.verts);d=next(v for v in fs[1].verts if v not in e.verts)
   if len({a,b,c,d})!=4 or any(x.other_vert(c)==d for x in c.link_edges):continue
   old=min(angle(f.verts) for f in fs);new=min(angle((c,d,a)),angle((d,c,b)))
   if old>math.radians(12) or new<old+math.radians(2):continue
   vals={};seam=False
   for f in fs:
    for l in f.loops:
     if l.vert in vals and (vals[l.vert]-l[uv].uv).length>1e-7:seam=True
     vals[l.vert]=l[uv].uv.copy()
   if seam:continue
   normal=(fs[0].normal+fs[1].normal).normalized();origin=a.co.copy();x=(b.co-origin).normalized();y=normal.cross(x).normalized()
   if max((v.co-origin).dot(normal) for v in vals)-min((v.co-origin).dot(normal) for v in vals)>.00015:continue
   co={v:np.array([(v.co-origin).dot(x),(v.co-origin).dot(y)]) for v in vals}
   def orient(a,b,c):
    p=co[b]-co[a];q=co[c]-co[a];return p[0]*q[1]-p[1]*q[0]
   if orient(a,b,c)*orient(a,b,d)>=0 or orient(c,d,a)*orient(c,d,b)>=0:continue
   aa=np.array([[*co[v],1] for v in vals]);uu=np.array([tuple(vals[v]) for v in vals]);err=np.max(np.linalg.norm(aa@np.linalg.lstsq(aa,uu,rcond=None)[0]-uu,axis=1))*2048
   if err>.5:continue
   r=bmesh.ops.rotate_edges(bm,edges=[e],use_ccw=False)
   for edge in r['edges']:
    for f in edge.link_faces:
     for l in f.loops:l[uv].uv=vals[l.vert]
     f.normal_update()
   changed+=1;flips+=1
  if not changed:break
 bad=sum(angle(f.verts)<math.radians(5) for f in bm.faces if len(f.verts)==3);bm.to_mesh(ob.data);bm.free();ob.data.update();a=audit(ob)
 item={'ratio':ratio,'audit':a,'skinny':bad,'flips':flips};trials.append(item)
 if not a['boundary_edges'] and not a['nonmanifold_edges'] and not a['zero_area_faces'] and bad<=209:valid.append((a['tris'],ob.data.copy(),item))
assert valid,'No palace candidate improved absolute skinny triangle count'
_,best,item=min(valid,key=lambda x:x[0]);ob.data=best
dest=R/'models/star-temple/blender/star-temple-assembly-wip-v008.blend';assert not dest.exists();bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(dest))
(O/'palace-refinement.json').write_text(json.dumps({'trials':trials,'selected':item,'assembly':str(dest)},indent=2),encoding='utf-8')
render([o for o in bpy.context.scene.objects if o.type=='MESH'],O,'refined',views=('upper','bottom'))
print('PALACE_CLEAN '+json.dumps({'tris':item['audit']['tris'],'skinny':item['skinny'],'flips':item['flips'],'assembly':str(dest)}))
