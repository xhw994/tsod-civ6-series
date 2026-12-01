"""Re-import each GLB and check its scene against the saved assembly audit."""
import hashlib
import json
import struct
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[1] / 'models/star-temple'
OUT = ROOT / 'inspection/acceptance-v013'
redesign = Path(bpy.data.filepath).stem.endswith('v017')
if redesign:
    OUT = ROOT / 'redesign-v01/assembly-v017'
audit = json.loads((OUT / 'assembly-audit.json').read_text(encoding='utf-8'))
counts = []
for entry in audit['levels']:
    path = (OUT if redesign else ROOT / 'exports') / entry['glb']
    blob = path.read_bytes()
    sha = hashlib.sha256(blob).hexdigest()
    if redesign:
        length, marker = struct.unpack_from('<II', blob, 12)
        assert marker == 0x4E4F534A
        gltf = json.loads(blob[20:20 + length])
        assert gltf['images'] and all('bufferView' in image and 'uri' not in image for image in gltf['images'])
    else:
        assert sha == entry['sha256']
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    objs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    assert len(objs) == (entry['objects'] if redesign else 9)
    if not redesign:
        assert len({o.data for o in objs}) == 4
    counted = {}
    visible_points = []
    for obj in objs:
        mesh = obj.data
        mesh.calc_loop_triangles()
        counted[obj.name] = len(mesh.loop_triangles)
        visible_points.extend(obj.matrix_world @ v.co for v in mesh.vertices)
        if not redesign:
            assert len(mesh.materials) == 1 and mesh.uv_layers.active
        for mat in mesh.materials:
            assert all(n.image and n.image.packed_file for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE')
    assert counted == entry['per_object'], counted
    envelope = [[f(v[axis] for v in visible_points) for axis in range(3)] for f in (min, max)]
    record = {'level': entry['level'], 'triangles': sum(counted.values())}
    if redesign:
        assert len({obj.data for obj in objs if obj.name.startswith('GEO-engine-')}) == 1
        record.update(sha256=sha, embedded_images=len(gltf['images']), envelope=envelope)
    else:
        error = max(abs(a - b) for pair, baseline in zip(envelope, entry['envelope']) for a, b in zip(pair, baseline))
        assert error < 1e-6, (entry['level'], error)
        record['max_envelope_error'] = error
    counts.append(record)
(OUT / 'glb-roundtrip.json').write_text(json.dumps(counts, indent=2), encoding='utf-8')
print('HEADLESS ' + json.dumps({'round_trips': counts}))
