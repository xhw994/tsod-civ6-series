"""Run as a DSH headless job: reopen the saved file, verify preservation, export GLB."""
import bpy
import bmesh
import hashlib
import json
import struct
from pathlib import Path

project = Path(__file__).resolve().parents[1]
root = project / 'models' / 'star-temple'
working = root / 'blender' / 'star-temple-hull-working-v01.blend'
destination = root / 'raw' / 'hull-received.glb'
bpy.ops.wm.open_mainfile(filepath=str(working))
meshes = [ob for ob in bpy.context.scene.objects if ob.type == 'MESH']
assert len(meshes) == 1 and meshes[0].name == 'GEO-hull'
ob = meshes[0]
mesh = ob.data
mesh.calc_loop_triangles()
h = hashlib.sha256()
for vertex in mesh.vertices:
    h.update(struct.pack('<3f', *vertex.co))
for polygon in mesh.polygons:
    h.update(struct.pack('<I', len(polygon.vertices)))
    for index in polygon.vertices:
        h.update(struct.pack('<I', index))
received = json.loads((root / 'inspection' / 'received-scene-inventory.json').read_text(encoding='utf-8'))
original = next(r for r in received['objects'] if r['name'] == 'futuristic landing pad 3d model')
assert h.hexdigest() == original['geometry_sha256']
assert len(mesh.vertices) == 2223 and len(mesh.loop_triangles) == 4405
assert len(mesh.uv_layers) == 1

used_images = []
for material in mesh.materials:
    if material and material.use_nodes:
        for node in material.node_tree.nodes:
            if node.type == 'TEX_IMAGE' and node.image:
                image = node.image
                assert image.packed_file and tuple(image.size) == (2048, 2048)
                used_images.append({'name': image.name, 'size': list(image.size), 'packed': True,
                                    'sha256': hashlib.sha256(bytes(image.packed_file.data)).hexdigest()})
bm = bmesh.new()
bm.from_mesh(mesh)
diagnostics = {'boundary_edges': sum(e.is_boundary for e in bm.edges),
               'non_manifold_edges': sum(not e.is_manifold for e in bm.edges),
               'loose_vertices': sum(not v.link_edges for v in bm.verts)}
bm.free()

export_report = {'status': 'not attempted'}
try:
    if destination.exists():
        raise RuntimeError('GLB already exists; refusing overwrite')
    props = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())
    required = {'filepath', 'export_format', 'use_selection'}
    assert required <= props, 'GLTF exporter missing required parameters'
    for obj in bpy.context.view_layer.objects:
        obj.select_set(obj == ob)
    bpy.context.view_layer.objects.active = ob
    result = bpy.ops.export_scene.gltf(filepath=str(destination), export_format='GLB', use_selection=True)
    assert 'FINISHED' in result and destination.is_file()
    data = destination.read_bytes()
    magic, version, length = struct.unpack_from('<III', data, 0)
    assert magic == 0x46546c67 and version == 2 and length == len(data)
    chunk_size, chunk_type = struct.unpack_from('<II', data, 12)
    assert chunk_type == 0x4e4f534a
    gltf = json.loads(data[20:20 + chunk_size].decode('utf-8'))
    triangles = sum(gltf['accessors'][prim['indices']]['count'] // 3
                    for m in gltf.get('meshes', []) for prim in m.get('primitives', [])
                    if prim.get('mode', 4) == 4)
    assert triangles == 4405
    assert gltf.get('images') and all('bufferView' in im for im in gltf['images'])
    export_report = {'status': 'passed', 'path': str(destination), 'bytes': len(data),
                     'sha256': hashlib.sha256(data).hexdigest(), 'triangles': triangles,
                     'embedded_images': len(gltf['images'])}
except Exception as exc:
    export_report = {'status': 'failed', 'error': str(exc)}

report = {'working_blend': str(working), 'reopened_headless': True,
          'mesh_name': ob.name, 'geometry_matches_received': True,
          'vertices': len(mesh.vertices), 'triangles': len(mesh.loop_triangles),
          'uv_layers': [uv.name for uv in mesh.uv_layers], 'used_images': used_images,
          'mesh_diagnostics_no_repairs': diagnostics, 'glb_export': export_report,
          'scope': 'recovery, portability and export only; no appearance or Civ6 compatibility approval'}
(root / 'inspection' / 'recovery-verification.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
print(json.dumps(report, ensure_ascii=False))
assert export_report['status'] == 'passed', export_report
