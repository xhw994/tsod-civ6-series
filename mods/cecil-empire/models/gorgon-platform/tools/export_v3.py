"""Export the baked v3 parts as rigid Civ6 geometry on GDR_Root: one CN6 for the platform and one per module.

All four share scale and origin, so a module lands on the deck when its attachment point sits at the skeleton root.
The parts are baked where build_v3_tripo.py put them; LAYOUT enlarges and rearranges them here, so no texture is baked again.
Run: blender -b --factory-startup --python-exit-code 1 --python tools/export_v3.py
"""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_v3_base as base  # noqa: E402
import export_game_gorgon as rigid  # noqa: E402
import spec  # noqa: E402

OUT = spec.ROOT / "game-v3" / "civ6"
MESHES = {"base": "Gorgon_Base", "support": "Gorgon_Support", "combat": "Gorgon_Combat", "cargo": "Gorgon_Cargo"}
LENGTH = 245.0                                  # host units: hull length along the heading
LOWEST = 245.0                                  # ground clearance of the keel tip: hull at the height of the official drone, clear of neighbours
HULL_LENGTH = 0.840
TINT_RADIUS = 0.336                             # the deck inside the rim keeps its own steel colour
DECK = LENGTH / HULL_LENGTH / 10                # layout unit: 10 host units, one mesh unit of the cooked package
TO_DECK = Matrix.Rotation(math.pi / 2, 4, "Z")  # rigid.orient as a matrix: x along the heading, z from the deck plate
CHURCH = [((0, 0), 1.3, (0, 0, 0), 0, 0)]
LAYOUT = {                                      # module part: [(its anchor as baked, scale, new position, yaw, nose-up pitch)]
    "cannon": [((0, 0), 1.5, (-1.2, 0, 0), 0, 3)],
    "launcher": [((-1.31, 7.15), 1.5, (-6.4, 6.6, 0), 0, 0), ((-1.31, -7.15), 1.5, (-6.4, -6.6, 0), 0, 0)],
    "rider": [((3.15, -6.04), 1.55, (5.5, 15.5, 5.5), -25, 0), ((3.15, -6.04), 1.55, (7.5, -15.5, 7.5), -25, 0),
              ((3.15, -6.04), 1.3, (-15, -5, 10), -25, 0)],      # escorts in the air
    "bay": CHURCH, "plinth": CHURCH, "door": CHURCH,
    "wing": [((0, 4.7), 1.5, (0, 6.55, 0), 0, 0), ((0, -4.7), 1.5, (0, -6.55, 0), 0, 0)],      # 0.5 inward of a plain x1.5, so the brackets reach the wall
    "panels": [((0, 0), 1.15, (0, 0, 0.4), 0, 0)],
    "foundry": [((0, 0), 1.25, (0, 0, 0), 0, 0)],
    "crane": [((1.3, 7.6), 1.45, (5.2, 7.2, 0), -115, 0)],
    "crates": [((-4.9, -5.6), 1.5, (-5.6, -5.8, 0), 0, 0), ((-4.9, -5.6), 1.15, (4.6, -7.6, 0), 85, 0)],
}


def placements(ob, used):
    """World matrices for a module part: every LAYOUT entry at the anchor nearest to it, so each copy of a pair finds its own."""
    part = ob.name.split("-", 1)[1].split(".")[0]
    mid = TO_DECK @ ob.matrix_world @ (sum((Vector(c) for c in ob.bound_box), Vector()) / 8) * DECK
    far = [(mid.xy - Vector(e[0])).length for e in LAYOUT[part]]
    out = []
    for i, (anchor, size, at, yaw, pitch) in enumerate(LAYOUT[part]):
        if far[i] < min(far) + 1e-3:
            used.add((part, i))
            turn = Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(-math.radians(pitch), 4, "Y")
            move = Matrix.Translation(Vector(at) / DECK) @ turn @ Matrix.Scale(size, 4) @ Matrix.Translation(-Vector((*anchor, 0)) / DECK)
            out.append(TO_DECK.inverted() @ move @ TO_DECK @ ob.matrix_world)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    skeleton, bone = rigid.parse_host_skeleton(spec.TOOLCHAIN / "host" / "host-gdr.cn6")
    scale = LENGTH / HULL_LENGTH
    report = {"scale": scale, "meshes": {}}
    lift, used = None, set()
    for name, mesh in MESHES.items():
        bpy.ops.wm.open_mainfile(filepath=str(base.PARTS / f"{name}_baked.blend"))
        bpy.context.view_layer.update()
        obs = [o for c in ("LOW", "LOW_COPIES") for o in bpy.data.collections[c].objects]
        for c in ("LOW", "LOW_COPIES"):
            bpy.data.collections[c].hide_viewport = False
        placed = []
        for o in obs:                           # bake every placement into a mesh of its own
            for world in [o.matrix_world.copy()] if name == "base" else placements(o, used):
                c = o.copy()
                c.data = o.data.copy()
                c.data.transform(world)
                c.matrix_world = Matrix()
                placed.append(c)
        joined = rigid.join_part_group(placed, mesh)
        zs = [v.co.z for v in joined.data.vertices]
        if lift is None:                        # set by the platform, reused by the modules
            lift = LOWEST - min(zs) * scale
        block, meta = rigid.mesh_to_cn6(joined, mesh, scale, lift, bone)
        meta["height"] = [round(min(zs) * scale + lift, 1), round(max(zs) * scale + lift, 1)]
        lines = [f"// {mesh}, rigid on {spec.ASSEMBLY_SPEC['host_bone']}"] + skeleton + ["meshes:1"] + block + ["end"]
        (OUT / f"{mesh}.cn6").write_text("\n".join(lines) + "\n", encoding="utf-8")
        report["meshes"][mesh] = meta
        if name == "base":
            uv = joined.data.uv_layers.active.data
            rim = [[list(uv[i].uv) for i in p.loop_indices] for p in joined.data.polygons if not (p.center.xy.length < TINT_RADIUS and p.normal.z > 0.5)]
            (OUT / "tint-rim-uv.json").write_text(json.dumps(rim), encoding="utf-8")
    assert len(used) == sum(map(len, LAYOUT.values())), ("LAYOUT entries without a part", used)
    report["lift"] = lift
    (OUT / "export.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print("EXPORTED", json.dumps(report))


main()
