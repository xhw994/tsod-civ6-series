import bpy,json,sys
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,bounds,render
BASE=ROOT/'models/star-temple';COMP=BASE/'components/palace';RAW=COMP/'raw/candidate-002';OUT=COMP/'inspection/candidate-002'
OUT.mkdir(parents=True,exist_ok=True)
assert not (OUT/'geometry-report.json').exists()
names=[x['name'] for x in json.loads((RAW/'received-inventory.json').read_text())['new_objects']]
for o in list(bpy.data.objects):
    if o.name not in names:bpy.data.objects.remove(o,do_unlink=True)
obs=[bpy.data.objects[n] for n in names if bpy.data.objects[n].type=='MESH']
assert len(obs)==1
ob=obs[0];ob.name='GEO-palace'
report={'raw':audit(ob),'notes':['Geometry only; Studio generated no textures.']}
render([ob],OUT,'neutral',neutral=True)
spec=json.loads((BASE/'assembly-spec.json').read_text())['components']['F03']
lo,hi=bounds(ob);dims=Vector(hi)-Vector(lo)
s=min(spec['target_xyz'][i]/dims[i] for i in range(3))
# Bake reversible normalization into a mesh copy; raw file remains untouched.
center=Vector(((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]))
mw=ob.matrix_world.copy()
for v in ob.data.vertices:v.co=(mw@v.co-center)*s
ob.matrix_world.identity();ob.location=spec['mount_origin_world']
report['assembly_palace']=audit(ob);report['uniform_fit_scale']=s
with bpy.data.libraries.load(str(BASE/'blender/star-temple-hull-working-v02.blend'),link=False) as (src,dst):
    dst.objects=['GEO-hull']
hull=dst.objects[0];bpy.context.scene.collection.objects.link(hull)
report['hull_reference']=audit(hull)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'geometry-fit.blend'))
render([ob,hull],OUT,'assembly-neutral',views=('top','front','side','upper'),neutral=True)
(OUT/'geometry-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F03_INSPECT '+json.dumps({'tris':report['raw']['tris'],'boundaries':report['raw']['boundary_edges'],'components':len(report['raw']['components']),'dimensions':report['assembly_palace']['dimensions']}))

