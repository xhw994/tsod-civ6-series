"""Read-only F04 interface measurements; run in a clean DSH background job."""
import bpy, json, hashlib, sys
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'models/star-temple'
OUT=BASE/'components/engine/inspection/preflight'
sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit
SOURCE=BASE/'blender/star-temple-hull-working-v02.blend'
EXPECTED='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==EXPECTED
assert Path(bpy.data.filepath).resolve()==SOURCE.resolve()
assert not (OUT/'hull-bottom-measurements.json').exists(), 'Read existing evidence instead of overwriting'
o=bpy.data.objects['GEO-hull'];inv=o.matrix_world.inverted()
samples=[]
for x in [-.24,-.21,-.18,-.15,-.12,-.09,-.06,0,.06,.09,.12,.15,.18,.21,.24]:
    for yi in range(-40,41,2):
        y=yi/100
        hit,p,n,f=o.ray_cast(inv@Vector((x,y,-1)),(inv.to_3x3()@Vector((0,0,1))).normalized())
        if hit:
            p=o.matrix_world@p
            n=(o.matrix_world.to_3x3().inverted().transposed()@n).normalized()
            samples.append({'x':x,'y':y,'z':p.z,'normal':list(n),'face':f})
report={'hull_source':str(SOURCE),'sha256':EXPECTED,'hull':audit(o),'bottom_ray_samples':samples,'input_sha256':hashlib.sha256((ROOT/'art/star-temple/star-temple-engine-v1.png').read_bytes()).hexdigest()}
OUT.mkdir(parents=True,exist_ok=True)
(OUT/'hull-bottom-measurements.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==EXPECTED
print('F04_PROBE '+json.dumps({'hull_tris':report['hull']['tris'],'bbox_min':report['hull']['bbox_min'],'bbox_max':report['hull']['bbox_max'],'samples':len(samples)}))
