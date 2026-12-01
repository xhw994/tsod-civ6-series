"""Short GUI action: load the finished numbered file without discarding edits."""
import bpy
import json
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/'models/star-temple/blender/star-temple-hull-working-v02.blend'
assert Path(bpy.data.filepath).resolve()==DEST.resolve()
if bpy.data.is_dirty:
    from datetime import datetime
    snap=ROOT/'models/star-temple/inspection/v02'/('gui-before-reopen-'+datetime.now().strftime('%Y%m%d-%H%M%S')+'.blend')
    assert not snap.exists()
    bpy.ops.wm.save_as_mainfile(filepath=str(snap),copy=True)
    print(json.dumps({'preserved_unsaved_gui_state':str(snap)}))
report=json.loads((ROOT/'models/star-temple/inspection/v02/final-verification.json').read_text(encoding='utf-8'))
assert report['status']=='passed'
bpy.ops.wm.open_mainfile(filepath=str(DEST))
ob=bpy.data.objects['GEO-hull']
for o in bpy.context.view_layer.objects:o.select_set(False)
bpy.context.view_layer.objects.active=ob
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.shading.type='MATERIAL'
            area.spaces.active.shading.use_scene_world=False
            area.spaces.active.shading.use_scene_lights=False
            area.spaces.active.overlay.show_overlays=False
            r=area.spaces.active.region_3d
            r.view_location=Vector((0,0,0.10));r.view_distance=1.5;r.view_perspective='ORTHO'
            r.view_rotation=(Vector((1.1,-1.45,1.35))-Vector((0,0,0.10))).to_track_quat('Z','Y')
bpy.ops.wm.save_as_mainfile(filepath=str(DEST))
print(json.dumps({'open':bpy.data.filepath,'material':ob.data.materials[0].name,'verified':True}))
