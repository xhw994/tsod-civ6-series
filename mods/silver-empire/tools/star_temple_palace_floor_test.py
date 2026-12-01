import bpy,bmesh,json,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render
BASE=ROOT/'models/star-temple/components/palace';OUT=BASE/'inspection/candidate-002'
n=json.loads((BASE/'raw/candidate-002/received-inventory.json').read_text())['new_objects'][0]['name']
for o in list(bpy.data.objects):
    if o.name!=n:bpy.data.objects.remove(o,do_unlink=True)
ob=bpy.data.objects[n];ob.name='GEO-palace'
me=ob.data;before=audit(ob)
floor={i for p in me.polygons if p.normal.z<-.9 and p.center.z<.02 for i in p.vertices}
move={i:me.vertices[i].co.z for i in floor}
for i in floor:me.vertices[i].co.z=0
me.update();bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free();me.update()
after=audit(ob)
assert after['zero_area_faces']==0 and after['boundary_edges']==0 and after['nonmanifold_edges']==0
assert after['tris']==before['tris']
info={'method':'Project only vertices of downward-facing underside faces with centre Z < .02 to bottom Z=0. No silhouette remesh or global weld.',
      'vertex_count':len(floor),'displacements':move,'max_source_displacement':max(move.values()),'before':before,'after':after}
(OUT/'floor-test-report.json').write_text(json.dumps(info,indent=2),encoding='utf-8')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'floor-test.blend'))
render([ob],OUT,'floor-test',views=('bottom','front'),neutral=True)
print('F03_FLOOR '+json.dumps({'moved':len(floor),'max_delta':max(move.values()),'tris':after['tris'],'boundary':after['boundary_edges']}))
