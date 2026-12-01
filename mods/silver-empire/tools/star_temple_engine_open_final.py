"""Short GUI action: show the verified assembly without rewriting any delivered file."""
import bpy,json,hashlib
from pathlib import Path
from datetime import datetime,timezone
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1];COMP=ROOT/'models/star-temple/components/engine'
v=json.loads((COMP/'inspection/v001/verification.json').read_text(encoding='utf-8'));assert v['status']=='passed'
dest=Path(v['assembly']['file']);expected=v['delivery_sha256'][str(dest)]
assert hashlib.sha256(dest.read_bytes()).hexdigest()==expected
report={'before_file':bpy.data.filepath,'before_is_dirty':bpy.data.is_dirty,'preserved_unsaved':None}
if bpy.data.is_dirty:
    snap=COMP/'inspection/preflight'/('gui-before-delivery-'+datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%SZ')+'.blend')
    assert not snap.exists();bpy.ops.wm.save_as_mainfile(filepath=str(snap),copy=True);report['preserved_unsaved']=str(snap)
bpy.ops.wm.open_mainfile(filepath=str(dest))
for ob in bpy.context.view_layer.objects:ob.select_set(False)
bpy.context.view_layer.objects.active=bpy.data.objects['GEO-engine-01']
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type!='VIEW_3D':continue
        space=area.spaces.active;space.shading.type='MATERIAL';space.shading.use_scene_world=False;space.shading.use_scene_lights=False;space.overlay.show_overlays=False
        r=space.region_3d;r.view_location=Vector((0,0,.10));r.view_distance=1.55;r.view_perspective='ORTHO';r.view_rotation=(Vector((1.1,-1.45,-1.1))-Vector((0,0,.10))).to_track_quat('Z','Y')
report.update({'open':bpy.data.filepath,'objects':len(bpy.context.scene.objects),'engines':[o.name for o in bpy.context.scene.objects if o.name.startswith('GEO-engine-')],'delivered_file_sha256_unchanged':hashlib.sha256(dest.read_bytes()).hexdigest()==expected,'saved_after_view_change':False})
(COMP/'jobs/gui-final-state.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F04_GUI_FINAL '+json.dumps(report))
