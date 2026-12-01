"""Create a single-hull working file from the already preserved received scene."""
import bpy
import json
from pathlib import Path
from mathutils import Vector

root = Path(__file__).resolve().parents[1] / 'models/star-temple'
archive = root / 'raw' / 'tripo-received-scene.blend'
target = root / 'blender' / 'star-temple-hull-working-v01.blend'
if not archive.exists() or target.exists():
    raise RuntimeError('Require existing archive and a new working path')
hull = bpy.data.objects.get('futuristic landing pad 3d model')
if hull is None or hull.type != 'MESH':
    raise RuntimeError('Expected imported hull not found')

# This cleanup affects the new working file only. The complete scene is archived.
removed = []
for ob in list(bpy.data.objects):
    if ob != hull:
        removed.append(ob.name)
        bpy.data.objects.remove(ob, do_unlink=True)
geo = bpy.data.collections.new('COL_Geo')
bpy.context.scene.collection.children.link(geo)
for collection in list(hull.users_collection):
    collection.objects.unlink(hull)
geo.objects.link(hull)
hull.name = 'GEO-hull'
hull.select_set(True)
bpy.context.view_layer.objects.active = hull

# Keep the received image pixels, material nodes, geometry, UVs and transforms.
for mat in hull.data.materials:
    if mat and mat.use_nodes:
        for node in mat.node_tree.nodes:
            if node.type == 'TEX_IMAGE' and node.image:
                node.image.filepath = '//../raw/textures/hull-basecolor-received.jpg'

center = sum((hull.matrix_world @ Vector(c) for c in hull.bound_box), Vector()) / 8
view_pos = center + Vector((1.4, -1.8, 1.6))
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == 'VIEW_3D':
            space = area.spaces.active
            space.clip_start = 0.001
            space.clip_end = 1000
            space.shading.type = 'MATERIAL'
            space.shading.use_scene_world = False
            space.shading.use_scene_lights = False
            space.region_3d.view_location = center
            space.region_3d.view_distance = 1.8
            space.region_3d.view_rotation = (view_pos - center).to_track_quat('Z', 'Y')
            space.region_3d.view_perspective = 'ORTHO'

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(target))
hull.data.calc_loop_triangles()
materials = []
for mat in hull.data.materials:
    if mat and mat.use_nodes:
        materials.append({'name': mat.name,
                          'nodes': [{'name': n.name, 'type': n.type,
                                     'image': n.image.name if n.type == 'TEX_IMAGE' and n.image else None}
                                    for n in mat.node_tree.nodes]})
report = {'working_blend': str(target), 'bytes': target.stat().st_size,
          'archive': str(archive), 'object': hull.name,
          'removed_from_working_only': removed,
          'vertices': len(hull.data.vertices), 'triangles': len(hull.data.loop_triangles),
          'uv_layers': [uv.name for uv in hull.data.uv_layers],
          'dimensions_xyz': list(hull.dimensions),
          'axis_note': 'X width, Y length, Z height; received normalized units unchanged',
          'materials': materials, 'geometry_uv_texture_pixels_changed': False}
(root / 'inspection' / 'working-copy-report.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
print(json.dumps(report, ensure_ascii=False))
