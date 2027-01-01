"""Export the baked v3 parts as rigid Civ6 geometry on GDR_Root: one CN6 for the platform and one per module.

All four share scale and origin, so a module lands on the deck when its attachment point sits at the skeleton root.
Run: blender -b --factory-startup --python-exit-code 1 --python tools/export_v3.py
"""
import json
import sys
from pathlib import Path

import bpy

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


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    skeleton, bone = rigid.parse_host_skeleton(spec.TOOLCHAIN / "host" / "host-gdr.cn6")
    scale = LENGTH / HULL_LENGTH
    report = {"scale": scale, "meshes": {}}
    lift = None
    for name, mesh in MESHES.items():
        bpy.ops.wm.open_mainfile(filepath=str(base.PARTS / f"{name}_baked.blend"))
        bpy.context.view_layer.update()
        obs = [o for c in ("LOW", "LOW_COPIES") for o in bpy.data.collections[c].objects]
        for c in ("LOW", "LOW_COPIES"):
            bpy.data.collections[c].hide_viewport = False
        for o in obs:                           # bake the placement of copies into their own mesh
            o.data = o.data.copy()
            o.data.transform(o.matrix_world)
            o.matrix_world.identity()
        joined = rigid.join_part_group(obs, mesh)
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
    report["lift"] = lift
    (OUT / "export.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print("EXPORTED", json.dumps(report))


main()
