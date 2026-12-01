import bpy,bmesh,json,sys,math
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
B=R/'models/star-temple';O=B/'inspection/finish-v001/shape-trial';O.mkdir(parents=True,exist_ok=True);assert not (O/'shape.blend').exists()
bpy.ops.wm.open_mainfile(filepath=str(B/'blender/star-temple-assembly-wip-v010.blend'))
def components(bm):
 todo=set(bm.verts);groups=[]
 while todo:
  stack=[next(iter(todo))];vs=set()
  while stack:
   v=stack.pop()
   if v in vs:continue
   vs.add(v);todo.discard(v);stack.extend(e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs)
  groups.append(vs)
 return groups
reports={}
for name,cut,rings in [('GEO-hull',.135,[(1.0,.129),(.988,.112),(.958,.093),(.90,.077),(.73,.061),(.36,.057)]),('GEO-garden',.081,[(1.0,.077),(.988,.066),(.955,.050),(.88,.033),(.65,.020),(.30,.017)])]:
 ob=bpy.data.objects[name];bm=bmesh.new();bm.from_mesh(ob.data);bm.normal_update();groups=components(bm);body=max(groups,key=len);removed=[]
 if name=='GEO-garden':
  for vs in groups:
   if vs==body:continue
   lo=min(v.co.z for v in vs);hi=max(v.co.z for v in vs);cy=sum(v.co.y for v in vs)/len(vs)
   if lo<.09 and hi<=.106 and cy>-.17:
    removed.append({'vertices':len(vs),'z':[lo,hi]});bmesh.ops.delete(bm,geom=list(vs),context='VERTS')
 bodyfs={f for v in body for f in v.link_faces};bodyes={e for v in body for e in v.link_edges}
 bmesh.ops.bisect_plane(bm,geom=list(body|bodyfs|bodyes),dist=1e-7,plane_co=(0,0,cut),plane_no=(0,0,1),clear_inner=True,clear_outer=False)
 bm.normal_update();es={e for e in bm.edges if e.is_boundary and all(abs(v.co.z-cut)<1e-6 for v in e.verts)};loops=[]
 while es:
  edge=next(iter(es));first=edge.verts[0];v=first;loop=[]
  while True:
   loop.append(v);candidates=[e for e in v.link_edges if e in es]
   if not candidates:break
   e=candidates[0];es.remove(e);v=e.other_vert(v)
   if v==first:break
  loops.append(loop)
 def area(loop):return abs(sum(a.co.x*b.co.y-b.co.x*a.co.y for a,b in zip(loop,loop[1:]+loop[:1]))/2)
 loop=max(loops,key=area);n=len(loop);assert n>15
 coords=[v.co.copy() for v in loop]
 # Arc-length filtering avoids pulling widely spaced cut vertices toward dense clusters.
 import numpy as np
 arr=np.array([list(p) for p in coords]);lengths=np.linalg.norm(np.roll(arr,-1,axis=0)-arr,axis=1);arc=np.r_[0,np.cumsum(lengths)];total=arc[-1]
 ts=np.arange(512)*total/512;uniform=np.stack([np.interp(ts,arc,np.r_[arr[:,j],arr[0,j]]) for j in range(3)],axis=1)
 for _ in range(35):uniform=uniform*.6+(np.roll(uniform,1,axis=0)+np.roll(uniform,-1,axis=0))*.2
 smooth=[Vector([float(np.interp(t,np.r_[ts,total],np.r_[uniform[:,j],uniform[0,j]])) for j in range(3)]) for t in arc[:-1]]
 maxmove=max((a-b).length for a,b in zip(coords,smooth));assert maxmove<.025,maxmove
 for v,p in zip(loop,smooth):v.co=p;v.co.z=cut
 # Keep original top/deck UV. New lower strips receive a separate chart later.
 layer=bm.faces.layers.int.get('finish_new_shell') or bm.faces.layers.int.new('finish_new_shell')
 old=loop;cx=sum(p.x for p in smooth)/n;cy=sum(p.y for p in smooth)/n
 for scale,z in rings:
  new=[bm.verts.new((cx+(p.x-cx)*scale,cy+(p.y-cy)*scale,z)) for p in smooth]
  for i in range(n):
   f=bm.faces.new((old[i],old[(i+1)%n],new[(i+1)%n],new[i]));f[layer]=1
  old=new
 center=bm.verts.new((cx,cy,rings[-1][1]))
 for i in range(n):f=bm.faces.new((old[i],old[(i+1)%n],center));f[layer]=1
 loop_report=[{'vertices':len(l),'area':area(l)} for l in loops]
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();ob.data.update()
 for p in ob.data.polygons:p.use_smooth=True
 ob.data.set_sharp_from_angle(angle=math.radians(38))
 reports[name]={'cut_plane':cut,'cut_loops':loop_report,'selected_boundary_vertices':n,'max_boundary_shift':maxmove,'removed_garden_ribs':removed,'audit':audit(ob)}
 # Upper boundary audit must not increase source defects.
 assert reports[name]['audit']['zero_area_faces']==0
for o in bpy.context.scene.objects:o.hide_render=False
bpy.ops.wm.save_as_mainfile(filepath=str(O/'shape.blend'));(O/'shape-report.json').write_text(json.dumps(reports,indent=2))
for name,label in [('GEO-hull','hull'),('GEO-garden','garden')]:
 ob=bpy.data.objects[name]
 for o in bpy.context.scene.objects:o.hide_render=o!=ob
 render([ob],O,label,views=('side','upper'),neutral=True)
print('SHAPE_TRIAL_COMPLETE',flush=True)
