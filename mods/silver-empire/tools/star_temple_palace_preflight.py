"""F03 read-only hull analysis, interface draft, and separate assembly copy.

Run only as a DSH headless job. Never saves the source hull file.
"""
import bpy
import bmesh
import json
import hashlib
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / 'models/star-temple'
COMP = BASE / 'components/palace'
OUT = COMP / 'inspection/preflight'
OUT.mkdir(parents=True, exist_ok=True)
SOURCE = BASE / 'blender/star-temple-hull-working-v02.blend'
EXPECTED = 'd7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest() == EXPECTED
assert Path(bpy.data.filepath).resolve() == SOURCE.resolve()
assert not (OUT / 'hull-interface-measurements.json').exists(), 'Preflight already exists; inspect it instead of overwriting.'
ob = bpy.data.objects['GEO-hull']
me = ob.data
me.calc_loop_triangles()
world = [ob.matrix_world @ v.co for v in me.vertices]
lo = [min(v[i] for v in world) for i in range(3)]
hi = [max(v[i] for v in world) for i in range(3)]
bm = bmesh.new(); bm.from_mesh(me)
report = {
    'source': str(SOURCE), 'source_sha256': EXPECTED,
    'objects': [o.name for o in bpy.context.scene.objects],
    'hull': {'bbox_min': lo, 'bbox_max': hi, 'dimensions': list(ob.dimensions),
             'triangles': len(me.loop_triangles), 'vertices': len(me.vertices),
             'boundary_edges': sum(e.is_boundary for e in bm.edges),
             'matrix_world': [list(r) for r in ob.matrix_world]},
    'deck_samples': [],
}
bm.free()
inv = ob.matrix_world.inverted()
for x in [-0.25, -0.20, -0.10, 0, 0.10, 0.20, 0.25]:
    for y in [-0.32, -0.24, -0.12, 0, 0.12, 0.24, 0.32]:
        hit, point, normal, face = ob.ray_cast(inv @ Vector((x, y, 2)), (inv.to_3x3() @ Vector((0, 0, -1))).normalized())
        if hit:
            p = ob.matrix_world @ point
            n = (ob.matrix_world.to_3x3().inverted().transposed() @ normal).normalized()
            report['deck_samples'].append({'x':x,'y':y,'z':p.z,'normal':list(n),'face':face})
(OUT / 'hull-interface-measurements.json').write_text(json.dumps(report, indent=2), encoding='utf-8')

# Broad central deck, keeping both endcaps available for future modules.
# World direction labels intentionally stay neutral; bow/stern is not established.
mount_samples = [p['z'] for p in report['deck_samples'] if abs(p['x']) <= .20 and abs(p['y']) <= .24]
deck_z = sorted(mount_samples)[len(mount_samples)//2]
spec = {
    'schema_version': 1, 'units': 'hull-normalized, no physical metre scale assigned',
    'hull_source': str(SOURCE), 'hull_sha256': EXPECTED,
    'axes': {'X':'width', 'Y':'length', 'Z':'up', 'bow_stern':'undetermined; do not assign +Y as bow'},
    'components': {'F03': {
        'slug':'palace', 'triangles':{'target':6500,'min':5000,'max':7500},
        'envelope_max_xyz':[0.48,0.56,0.55],
        'target_xyz':[0.46,0.50,0.47],
        'mount_origin_world':[0,0,deck_z-0.003],
        'mount_normal_world':[0,0,1],
        'mounting_plane_z':deck_z,
        'hidden_embed':0.003,
        'local_origin':'bottom centre of flat mounting footprint',
        'local_axes':{'X':'width','Y':'depth, paired with hull Y','Z':'spire up'},
        'rotation_z_radians':0,
        'footprint_max_xy':[0.48,0.56],
        'hidden_bottom_flatness_max':0.001,
        'source_reference':'art/star-temple/star-temple-palace-v1.png',
        'basis':[
            'Hull v02 actual dimensions and deck ray samples; central broad deck selected.',
            'Concept places palace centrally with open deck at both longitudinal ends.',
            'Reference is perspective, so envelope is a reversible relative design judgement, not metric metrology.',
            'Palace four smaller towers and main spire must fit without overhanging hull sidewalls.',
            'No generated palace geometry exists yet; final footprint/contact require candidate verification.'
        ],
        'status':'interface_frozen_pending_candidate_fit'
    }}
}
spec_path = BASE / 'assembly-spec.json'
if spec_path.exists():
    spec = json.loads(spec_path.read_text(encoding='utf-8'))
else:
    spec_path.write_text(json.dumps(spec, ensure_ascii=False, indent=2), encoding='utf-8')

# Independent assembly file; no mesh/material/UV edits to the reference hull.
ref = bpy.data.collections.new('COL_Reference-Hull-v02-READONLY')
bpy.context.scene.collection.children.link(ref)
for col in list(ob.users_collection): col.objects.unlink(ob)
ref.objects.link(ob)
ref['source_sha256'] = EXPECTED
ref['do_not_modify'] = True
mount = bpy.data.objects.new('IFACE-F03-palace-mount', None)
bpy.context.scene.collection.objects.link(mount)
mount.location = spec['components']['F03']['mount_origin_world']
mount.empty_display_type = 'ARROWS'; mount.empty_display_size = .08
mount['spec_path'] = str(spec_path)
mount['status'] = 'Empty interface marker, not a palace mesh'
for n in range(1,1000):
    assembly = BASE / ('blender/star-temple-assembly-wip-v%03d.blend' % n)
    if not assembly.exists(): break
else: raise RuntimeError('No free assembly version')
bpy.ops.wm.save_as_mainfile(filepath=str(assembly))
report['assembly_file'] = str(assembly)
report['spec_file'] = str(spec_path)
(OUT / 'preflight-result.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest() == EXPECTED
print('F03_PREFLIGHT ' + json.dumps({'assembly':str(assembly),'spec':str(spec_path),'deck_z':deck_z,'hull_tris':len(me.loop_triangles)}))
