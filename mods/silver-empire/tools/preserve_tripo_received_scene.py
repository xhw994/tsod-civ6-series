"""Preserve the complete received scene and exact packed image bytes first."""
import bpy
import hashlib
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1] / 'models/star-temple'
raw = root / 'raw'
textures = raw / 'textures'
for folder in (raw, textures, root / 'blender', root / 'inspection'):
    folder.mkdir(parents=True, exist_ok=True)
archive = raw / 'tripo-received-scene.blend'
if archive.exists():
    raise RuntimeError('Archive already exists; refusing to overwrite')
received = [ob for ob in bpy.data.objects if ob.type == 'MESH' and ob.name.startswith('futuristic landing pad 3d model')]
if len(received) != 2:
    raise RuntimeError('Unexpected received scene; abort before save')

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(archive))

images = []
for index, image in enumerate([im for im in bpy.data.images if im.packed_file and im.name.startswith('futuristic_landing_pad_3d_model')]):
    data = bytes(image.packed_file.data)
    ext = '.jpg' if data.startswith(b'\xff\xd8') else '.png' if data.startswith(b'\x89PNG') else '.bin'
    target = textures / ('hull-basecolor-received' + ('' if index == 0 else '-duplicate') + ext)
    if target.exists():
        raise RuntimeError('Texture backup already exists')
    target.write_bytes(data)
    images.append({'image_name': image.name, 'saved_path': str(target), 'bytes': len(data),
                   'sha256': hashlib.sha256(data).hexdigest(), 'packed_in_archive': True})
report = {'archive': str(archive), 'archive_bytes': archive.stat().st_size,
          'objects_preserved': [ob.name for ob in bpy.data.objects], 'images': images,
          'note': 'Complete scene preserved before cleanup. Source bridge FBX was temporary, not found on disk.'}
(root / 'inspection' / 'preservation-report.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
print(json.dumps(report, ensure_ascii=False))
