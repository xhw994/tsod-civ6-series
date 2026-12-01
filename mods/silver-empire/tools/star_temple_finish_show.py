import bpy,json
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[1];O=R/'models/star-temple/inspection/finish-v001'
assert not bpy.data.is_dirty,'Preserve new GUI edits before switching'
v=json.loads((O/'verification.json').read_text());assert v['passed']
bpy.ops.wm.open_mainfile(filepath=v['assembly'])
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   s=area.spaces.active;s.shading.type='MATERIAL';s.overlay.show_overlays=False;s.region_3d.view_location=(0,.04,.18);s.region_3d.view_distance=1.65;s.region_3d.view_perspective='ORTHO';s.region_3d.view_rotation=Vector((1.4,-2,1.45)).to_track_quat('Z','Y')
for o in bpy.context.scene.objects:o.select_set(False)
print('OPENED_VERIFIED_ASSEMBLY',bpy.data.filepath)
