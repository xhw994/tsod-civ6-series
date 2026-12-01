"""Render the sampled game run in close-up and measure animated mesh edges."""

import json
from pathlib import Path
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from inspect_amber import camera


def positions(mesh):
    vertex_data = np.empty(3*len(mesh.vertices), dtype=np.float32)
    mesh.vertices.foreach_get('co', vertex_data)
    return vertex_data.reshape((-1, 3))


def review(folder):
    folder.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    mesh = bpy.data.objects['GEO-Amber-Scout']
    rig = mesh.parent
    scene.camera = camera('Motion review', Vector((0,-.02,.84)), (.67,-1,.15), 1.65)
    scene.render.resolution_x = 680
    scene.render.resolution_y = 680
    edges = np.empty(len(mesh.data.edges)*2, dtype=np.int32)
    mesh.data.edges.foreach_get('vertices', edges)
    start, end = edges.reshape((-1,2)).T
    rest = positions(mesh.data)
    lengths = np.linalg.norm(rest[start]-rest[end],axis=1)
    resolved = lengths >= .004
    report = {}
    for name in ('UnitMedium_BreathingA', 'Scout_Run', 'Scout_AttackE', 'Scout_DeathB'):
        action = bpy.data.actions[name]
        rig.animation_data.action = action
        first,last = map(int,action.frame_range)
        highest = (0, None, None)
        for frame in range(first,last+1):
            scene.frame_set(frame)
            posed = positions(mesh.evaluated_get(bpy.context.evaluated_depsgraph_get()).data)
            moving = np.linalg.norm(posed[start]-posed[end],axis=1)
            ratios = np.divide(moving, lengths, out=np.zeros_like(lengths), where=resolved)
            worst = int(np.argmax(ratios))
            if ratios[worst] > highest[0]:
                highest = (float(ratios[worst]), frame, int(worst))
            if name == 'Scout_Run':
                scene.render.filepath = str(folder/f'run-{frame:03}.png')
                bpy.ops.render.render(write_still=True)
        ratio, frame, edge = highest
        report[name] = {'frames': last-first+1, 'max_edge_length_ratio': ratio, 'frame': frame,
                        'bind_edge_midpoint_m': ((rest[start[edge]]+rest[end[edge]])/2).tolist()}
    (folder/'edge-motion.json').write_text(json.dumps(report, indent=2))


if __name__ == '__main__':
    review(Path(sys.argv[-1]).resolve())
