import bpy,bmesh,sys,json,math,hashlib
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
O=R/'models/star-temple/inspection/cleanup-v001';O.mkdir(parents=True,exist_ok=True)
assert not (O/'trials.json').exists()
results=[]
for name,slug in [('GEO-hull','hull'),('GEO-palace','palace'),('GEO-engine-01','engine')]:
 ob=bpy.data.objects[name];src=ob.data.copy();src.calc_loop_triangles();span=max(ob.dimensions)
 sv=[v.co.copy() for v in src.vertices];st=[list(t.vertices) for t in src.loop_triangles];tree=BVHTree.FromPolygons(sv,st,all_triangles=True)
 def skinny(me):
  me.calc_loop_triangles();bad=0
  for t in me.loop_triangles:
   a,b,c=[me.vertices[i].co for i in t.vertices]
   if min((b-a).angle(c-a,0),(a-b).angle(c-b,0),(a-c).angle(b-c,0))<math.radians(5):bad+=1
  return bad
 def shape(me):
  me.calc_loop_triangles();vs=[v.co.copy() for v in me.vertices];ts=[list(t.vertices) for t in me.loop_triangles];bt=BVHTree.FromPolygons(vs,ts,all_triangles=True)
  ds=[tree.find_nearest(sum((vs[i] for i in ids),Vector())/3)[3] for ids in ts]
  ds += [bt.find_nearest(sum((sv[i] for i in ids),Vector())/3)[3] for ids in st]
  return {'max':max(ds),'p99':float(np.percentile(ds,99))}
 ob.data=src.copy();base=audit(ob);bs=skinny(src);trials=[];valid=[(base['tris'],src.copy(),{'ratio':1,'audit':base,'skinny_under_5_degrees':bs,'surface_error':{'max':0,'p99':0},'eligible':True,'baseline':True})]
 for ratio in (.9,.82,.74):
  ob.data=src.copy();bpy.context.view_layer.objects.active=ob
  for x in bpy.context.view_layer.objects:x.select_set(x==ob)
  if slug!='hull':
   md=ob.modifiers.new('cleanup-coplanar','DECIMATE');md.decimate_type='DISSOLVE';md.angle_limit=math.radians(2);md.delimit={'NORMAL','MATERIAL','SEAM','SHARP','UV'}
   bpy.ops.object.modifier_apply(modifier=md.name)
  if ratio<1:
   md=ob.modifiers.new('cleanup-redundant-triangles','DECIMATE');md.decimate_type='COLLAPSE';md.ratio=ratio;md.use_collapse_triangulate=True
   if slug=='hull':
    bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table();protected={v.index for e in bm.edges if e.is_boundary for v in e.verts};bm.free()
    for g in list(ob.vertex_groups):ob.vertex_groups.remove(g)
    vg=ob.vertex_groups.new(name='cleanup-interior');vg.add([v.index for v in ob.data.vertices if v.index not in protected],1,'REPLACE');md.vertex_group=vg.name;md.vertex_group_factor=1000
   bpy.ops.object.modifier_apply(modifier=md.name)
  a=audit(ob);q=skinny(ob.data);d=shape(ob.data)
  ok=a['boundary_edges']==base['boundary_edges'] and a['nonmanifold_edges']==base['nonmanifold_edges'] and not a['zero_area_faces'] and not a['loose_vertices'] and len(a['components'])==len(base['components']) and d['p99']<span*.0015 and d['max']<span*.006 and q/max(a['tris'],1)<=bs/base['tris']*1.15+.002
  item={'ratio':ratio,'audit':a,'skinny_under_5_degrees':q,'surface_error':d,'eligible':ok};trials.append(item)
  if ok:valid.append((a['tris'],ob.data.copy(),item))
 (O/(slug+'-trials.json')).write_text(json.dumps(trials,indent=2),encoding='utf-8')
 _,best,chosen=min(valid,key=lambda x:x[0]);ob.data=best
 # Keep every engine instance linked to the selected source mesh.
 if slug=='engine':
  for e in bpy.context.scene.objects:
   if e.name.startswith('GEO-engine-'):e.data=best
 results.append({'slug':slug,'before':base,'before_skinny':bs,'trials':trials,'selected':chosen})
 # Preserve one selected object library for inspection; assembly is the main scene deliverable.
 bpy.data.libraries.write(str(O/(slug+'-selected-library.blend')),{ob},fake_user=True,compress=True)
assembly=R/'models/star-temple/blender/star-temple-assembly-wip-v007.blend';assert not assembly.exists()
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(assembly))
(O/'trials.json').write_text(json.dumps({'assembly':str(assembly),'parts':results,'credits':0},indent=2),encoding='utf-8')
render([o for o in bpy.context.scene.objects if o.type=='MESH'],O,'assembly',views=('upper','bottom'))
print('CLEANUP '+json.dumps([{'part':r['slug'],'before':r['before']['tris'],'after':r['selected']['audit']['tris'],'skinny_before':r['before_skinny'],'skinny_after':r['selected']['skinny_under_5_degrees']} for r in results]))
