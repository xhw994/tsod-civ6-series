"""Diagnose exact coincident open seam vertices, preserving raw and existing UVs."""
import bpy,bmesh,json,sys
from pathlib import Path
from mathutils import kdtree
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit
COMP=ROOT/'models/star-temple/components/palace';OUT=COMP/'inspection/candidate-001'
raw=json.loads((COMP/'raw/candidate-001/received-inventory.json').read_text())
names=[o['name'] for o in raw['new_objects']]
for ob in list(bpy.data.objects):
    if ob.name not in names:bpy.data.objects.remove(ob,do_unlink=True)
ob=bpy.data.objects[names[0]];ob.name='GEO-palace'
before=audit(ob)
bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table()
boundary={v for e in bm.edges if e.is_boundary for v in e.verts}
kd=kdtree.KDTree(len(boundary));bv=sorted(boundary,key=lambda v:v.index)
for i,v in enumerate(bv):kd.insert(v.co,i)
kd.balance();targetmap={};pairs=[]
for i,v in enumerate(bv):
    for co,j,dist in kd.find_range(v.co,0.0000005):
        if j>=i:continue
        target=bv[j]
        while target in targetmap:target=targetmap[target]
        if v is target:continue
        targetmap[v]=target;pairs.append([v.index,target.index,dist]);break
bmesh.ops.weld_verts(bm,targetmap=targetmap)
bm.to_mesh(ob.data);bm.free();ob.data.update()
after=audit(ob)
result={'threshold':0.0000005,'method':'Only coincident open boundary vertices; no broad distance weld, no hole filling or remesh.',
        'pairs':pairs,'before':before,'after':after}
(OUT/'exact-seam-diagnostic.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'exact-seam-test.blend'))
print('F03_SEAMS '+json.dumps({'pairs':len(pairs),'before_boundary':before['boundary_edges'],'after_boundary':after['boundary_edges'],'after_nonmanifold':after['nonmanifold_edges'],'tris':after['tris'],'components':len(after['components'])}))
