"""Transparent render of the Oath Ring model for the Workshop cover (Blender script; the .blend is never saved).

blender --factory-startup --disable-autoexec -b models/oath-ring/redesign-v02/modular-v03/oath-ring-v03-final.blend \
        -P tools/render_cover_ring.py -- OUT.png
"""
import math
import sys

import bpy
from mathutils import Vector

AZIMUTH, ELEVATION = 14.0, 24.0   # degrees: the archway front, slightly off axis
SIZE = (1800, 1100)
PARTS = ('TSOD_OathRingTile', 'TSOD_OathRingMovie')   # the ring and its centre pool

out = sys.argv[sys.argv.index('--') + 1]
sc = bpy.context.scene
for obj in sc.objects:
    obj.hide_render = obj.name not in PARTS
parts = [sc.objects[n] for n in PARTS]

ring = parts[0]
center = sum((ring.matrix_world @ Vector(c) for c in ring.bound_box), Vector()) / 8.0
a, e = math.radians(AZIMUTH), math.radians(ELEVATION)
direction = Vector((math.cos(e) * math.sin(a), -math.cos(e) * math.cos(a), math.sin(e)))

cam_data = bpy.data.cameras.new('CoverCam')
cam_data.lens = 70
cam = bpy.data.objects.new('CoverCam', cam_data)
sc.collection.objects.link(cam)
cam.location = center + direction * 40.0
cam.rotation_euler = (-direction).to_track_quat('-Z', 'Y').to_euler()
sc.camera = cam

sc.render.resolution_x, sc.render.resolution_y = SIZE
sc.render.resolution_percentage = 100
bpy.context.view_layer.update()
coords = [c for obj in parts for v in obj.data.vertices for c in obj.matrix_world @ v.co]
location, _scale = cam.camera_fit_coords(bpy.context.evaluated_depsgraph_get(), coords)
cam.location = location + direction * 1.8   # margin

sun_data = bpy.data.lights.new('Sun', 'SUN')
sun_data.energy = 3.2
sun_data.color = (1.0, 0.93, 0.80)
sun_data.angle = math.radians(2.0)
sun = bpy.data.objects.new('Sun', sun_data)
sc.collection.objects.link(sun)
sun.rotation_euler = (math.radians(48), math.radians(8), math.radians(AZIMUTH + 38))

world = bpy.data.worlds.new('Ambient')
world.use_nodes = True
background = next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND')
background.inputs['Color'].default_value = (0.55, 0.68, 0.85, 1.0)
background.inputs['Strength'].default_value = 0.75
sc.world = world

sc.render.film_transparent = True
sc.eevee.taa_render_samples = 96
sc.render.image_settings.file_format = 'PNG'
sc.render.image_settings.color_mode = 'RGBA'
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
print('RENDERED', out)
