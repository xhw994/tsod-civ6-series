"""Short GUI step: verify the intended open scene and save a new working file."""
import bpy
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'models/star-temple/blender/star-temple-hull-working-v02.blend'
assert Path(bpy.data.filepath).resolve() == (DEST.parent / 'star-temple-hull-working-v01.blend').resolve(), bpy.data.filepath
assert not DEST.exists(), 'Refusing to overwrite an existing numbered version'
assert bpy.data.objects.get('GEO-hull') is not None
assert [o.name for o in bpy.context.scene.objects if o.type == 'MESH'] == ['GEO-hull']
print(json.dumps({'source': bpy.data.filepath, 'unsaved_changes': bpy.data.is_dirty,
                  'object': 'GEO-hull', 'new_version': str(DEST)}))
bpy.ops.wm.save_as_mainfile(filepath=str(DEST))
