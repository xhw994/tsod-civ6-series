"""Read the live Blender scene; write a recovery inventory without editing it."""
import bpy
import hashlib
import json
import struct
from pathlib import Path
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
out = root / 'models' / 'star-temple' / 'inspection'
out.mkdir(parents=True, exist_ok=True)
objects = []
for ob in bpy.data.objects:
    row = {'name': ob.name, 'type': ob.type, 'location': list(ob.location),
           'scale': list(ob.scale), 'rotation_euler': list(ob.rotation_euler),
           'dimensions': list(ob.dimensions), 'hide_viewport': ob.hide_viewport,
           'hide_render': ob.hide_render}
    if ob.type == 'MESH':
        mesh = ob.data
        mesh.calc_loop_triangles()
        h = hashlib.sha256()
        for vert in mesh.vertices:
            h.update(struct.pack('<3f', *vert.co))
        for poly in mesh.polygons:
            h.update(struct.pack('<I', len(poly.vertices)))
            for index in poly.vertices:
                h.update(struct.pack('<I', index))
        row.update(mesh=mesh.name, vertices=len(mesh.vertices), edges=len(mesh.edges),
                   polygons=len(mesh.polygons), triangles=len(mesh.loop_triangles),
                   uv_layers=[uv.name for uv in mesh.uv_layers],
                   materials=[mat.name if mat else None for mat in mesh.materials],
                   geometry_sha256=h.hexdigest(),
                   bounds_world=[list(ob.matrix_world @ Vector(c)) for c in ob.bound_box])
    objects.append(row)
images = []
for image in bpy.data.images:
    path = bpy.path.abspath(image.filepath) if image.filepath else ''
    images.append({'name': image.name, 'source': image.source, 'size': list(image.size),
                   'filepath': image.filepath, 'absolute_path': path,
                   'packed': bool(image.packed_file),
                   'exists': Path(path).exists() if path else None})
report = {'blend_file': bpy.data.filepath, 'is_dirty': bpy.data.is_dirty,
          'blender_version': bpy.app.version_string, 'blender_executable': bpy.app.binary_path,
          'tempdir': bpy.app.tempdir, 'objects': objects, 'images': images,
          'materials': [m.name for m in bpy.data.materials]}
(out / 'received-scene-inventory.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
print(json.dumps(report, ensure_ascii=False))
