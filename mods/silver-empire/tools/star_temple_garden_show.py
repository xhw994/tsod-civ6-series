import bpy,json
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[1];G=R/'models/star-temple/components/garden'
# Full receiving scene was archived before switching. Never discard a new dirty GUI state.
assert not bpy.data.is_dirty,'GUI has new unsaved changes; preserve before opening final assembly'
assert (G/'raw/candidate-001/geometry-received-scene.blend').exists()
v=json.loads((G/'inspection/v002/verification.json').read_text());assert v['passed']
path=R/'models/star-temple/blender/star-temple-assembly-wip-v010.blend'
bpy.ops.wm.open_mainfile(filepath=str(path));obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(obs)==9
points=[o.matrix_world@v.co for o in obs for v in o.data.vertices];lo=Vector([min(p[i] for p in points) for i in range(3)]);hi=Vector([max(p[i] for p in points) for i in range(3)])
for ob in obs:ob.select_set(False)
bpy.context.view_layer.objects.active=bpy.data.objects['GEO-garden']
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type!='VIEW_3D':continue
  s=area.spaces.active;s.shading.type='MATERIAL';s.overlay.show_overlays=False
  s.region_3d.view_location=(lo+hi)/2;s.region_3d.view_distance=1.7;s.region_3d.view_perspective='ORTHO';s.region_3d.view_rotation=Vector((1.4,-2,1.45)).to_track_quat('Z','Y')
print(json.dumps({'opened':str(path),'meshes':len(obs),'tris':v['assembly_tris'],'viewport_only':True}))
