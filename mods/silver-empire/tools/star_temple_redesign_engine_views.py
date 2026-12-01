"""Render exact reuse references for the existing F04 mesh without saving the scene."""
import json
import sys
from pathlib import Path

import bpy

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT / 'tools'))
from star_temple_palace_common import audit, render

OUT = PROJECT / 'art/star-temple/base-redesign-v01/part-views-v01/F04-existing-engine'
objects = [obj for obj in bpy.context.scene.objects if obj.type == 'MESH']
assert len(objects) == 1 and objects[0].name.startswith('GEO-engine')
stats = audit(objects[0])
assert stats['tris'] == 492 and stats['boundary_edges'] == 0
render(objects, OUT, 'F04', views=('top', 'side', 'bottom'), scale=0.225)
print('HEADLESS ' + json.dumps({'triangles': stats['tris'], 'dimensions': stats['dimensions'], 'views': 3}))
