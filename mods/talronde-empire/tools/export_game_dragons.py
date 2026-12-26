"""Export LOD0/LOD1/LOD2 GLBs + Civ6 CN6 rigid geometry for TSOD_TalrondeDragon & TSOD_MelitaDragon
from pureblood_dragon.blend & melita_dragon.blend.

Run:
  blender -b --factory-startup --python mods/talronde-empire/tools/export_game_dragons.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import bpy
from mathutils import Vector

REPO = Path(__file__).resolve().parents[3]
MOD = REPO / "mods" / "talronde-empire"
MODEL_DIR = MOD / "models" / "pureblood-dragon"
WORK_DIR = MODEL_DIR / "work"
EXPORT_CIV6 = MODEL_DIR / "export" / "civ6"
EXPORT_LOD = MODEL_DIR / "export" / "lod"
HOST_CN6 = REPO / "mods" / "silver-empire" / "models" / "star-temple" / "toolchain" / "host" / "host-gdr.cn6"

EXPORT_CIV6.mkdir(parents=True, exist_ok=True)
EXPORT_LOD.mkdir(parents=True, exist_ok=True)


def orient(v: Vector) -> Vector:
    """Map Talronde model frame (+Y forward snout, +X right, +Z up) -> Civ6 host frame (+X forward, +Y port/starboard, +Z up).
    Det(M) = +1 proper rotation so face winding stays outward!
    """
    return Vector((v.y, -v.x, v.z))


def parse_host_skeleton(cn6_path: Path):
    lines = cn6_path.read_text(encoding="utf-8").splitlines()
    skel_lines = []
    bone_idx = None
    in_skel = False
    for line in lines:
        if line.startswith("meshes:"):
            break
        if line.strip() == "skeleton":
            in_skel = True
        if in_skel:
            skel_lines.append(line)
            if '"GDR_Root"' in line:
                bone_idx = int(line.split()[0])
    assert bone_idx is not None, "Host bone GDR_Root not found"
    return skel_lines, bone_idx


def join_and_triangulate(objs, joined_name: str):
    bpy.ops.object.select_all(action="DESELECT")
    copies = []
    for o in objs:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        bpy.context.view_layer.objects.active = c
        c.select_set(True)
        # Apply Subsurf / Bevel cleanly before join
        for m in list(c.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
        c.select_set(False)
        copies.append(c)
    bpy.ops.object.select_all(action="DESELECT")
    for c in copies:
        c.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = joined_name
    tri = joined.modifiers.new("Triangulate", "TRIANGULATE")
    tri.keep_custom_normals = True
    bpy.ops.object.modifier_apply(modifier=tri.name)
    return joined


def fallback_tangent(n: Vector) -> Vector:
    ref = Vector((0.0, 0.0, 1.0)) if abs(n.z) < 0.9 else Vector((1.0, 0.0, 0.0))
    return n.cross(ref).normalized()


def mesh_to_cn6(mesh_obj, mesh_name: str, mat_name: str, scale_host: float, dz_hover: float, bone_idx: int):
    me = mesh_obj.data
    uv_layer = me.uv_layers.active
    assert uv_layer is not None, f"Missing UV layer on {mesh_obj.name}"
    me.calc_tangents(uvmap=uv_layer.name)
    uv_data = uv_layer.data

    tail = f" {bone_idx}" + " 0" * 7 + " 255" + " 0" * 7
    verts = []
    vert_map = {}
    tris = []
    fallback_corners = 0

    for tri in me.loop_triangles:
        tri_indices = []
        for li in tri.loops:
            lp = me.loops[li]
            co = orient(mesh_obj.matrix_world @ me.vertices[lp.vertex_index].co) * scale_host
            co.z += dz_hover
            nrm = orient((mesh_obj.matrix_world.to_3x3() @ lp.normal).normalized())
            nrm = nrm.normalized() if nrm.length > 1e-8 else Vector((0.0, 0.0, 1.0))
            if lp.tangent.length > 1e-6:
                tan = orient(lp.tangent).normalized()
                raw_bin = lp.bitangent_sign * lp.normal.cross(lp.tangent)
                binrm = orient(raw_bin).normalized() if raw_bin.length > 1e-6 else nrm.cross(tan).normalized()
            else:
                fallback_corners += 1
                tan = fallback_tangent(nrm)
                binrm = nrm.cross(tan).normalized()

            uv = uv_data[li].uv
            u = float(uv[0])
            v = 1.0 - float(uv[1])

            key = (
                round(co.x, 5), round(co.y, 5), round(co.z, 5),
                round(nrm.x, 4), round(nrm.y, 4), round(nrm.z, 4),
                round(tan.x, 4), round(tan.y, 4), round(tan.z, 4),
                round(u, 5), round(v, 5),
            )
            idx = vert_map.get(key)
            if idx is None:
                idx = len(verts)
                vert_map[key] = idx
                verts.append(
                    f"{co.x:.8f} {co.y:.8f} {co.z:.8f} "
                    f"{nrm.x:.8f} {nrm.y:.8f} {nrm.z:.8f} "
                    f"{tan.x:.8f} {tan.y:.8f} {tan.z:.8f} "
                    f"{binrm.x:.8f} {binrm.y:.8f} {binrm.z:.8f} "
                    f"{u:.8f} {v:.8f} {u:.8f} {v:.8f} {u:.8f} {v:.8f}"
                    f"{tail}"
                )
            tri_indices.append(idx)
        tris.append(f"{tri_indices[0]} {tri_indices[1]} {tri_indices[2]} 0")

    me.free_tangents()
    assert len(verts) < 65536, f"Vertex count {len(verts)} exceeds 16-bit Granny index limit in {mesh_name}"
    block = [f'mesh:"{mesh_name}"', "materials", f'"{mat_name}"', "vertices"] + verts + ["triangles"] + tris
    meta = {"mesh": mesh_name, "material": mat_name, "triangles": len(tris), "vertices": len(verts), "fallback": fallback_corners}
    return block, meta


def export_variant(blend_file: Path, tag: str, mesh_name: str, mat_name: str, cn6_name: str, length_host: float = 340.0, hover_host: float = 2.0):
    bpy.ops.wm.open_mainfile(filepath=str(blend_file))
    objs = sorted([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: o.name)
    assert objs, f"No mesh objects in {blend_file}"

    # Export & verify LOD0/1/2 GLBs cleanly
    lod_stats = []
    for lod_idx, ratio in enumerate((1.0, 0.50, 0.22)):
        out_glb = EXPORT_LOD / f"{tag}-lod{lod_idx}.glb"
        bpy.ops.object.select_all(action="DESELECT")
        temp = []
        for o in objs:
            c = o.copy()
            c.data = o.data.copy()
            bpy.context.scene.collection.objects.link(c)
            bpy.context.view_layer.objects.active = c
            c.select_set(True)
            for m in list(c.modifiers):
                bpy.ops.object.modifier_apply(modifier=m.name)
            if ratio < 0.999:
                dec = c.modifiers.new("Dec", "DECIMATE")
                dec.ratio = ratio
                dec.use_collapse_triangulate = True
                bpy.ops.object.modifier_apply(modifier=dec.name)
            c.select_set(False)
            temp.append(c)
        bpy.ops.object.select_all(action="DESELECT")
        for c in temp:
            c.select_set(True)
        bpy.context.view_layer.objects.active = temp[0]
        bpy.ops.export_scene.gltf(filepath=str(out_glb), use_selection=True, export_format="GLB", export_materials="EXPORT", export_yup=True)
        tris = sum(sum(max(1, len(p.vertices) - 2) for p in c.data.polygons) for c in temp)
        for c in temp:
            bpy.data.objects.remove(c, do_unlink=True)
        lod_stats.append({"lod": lod_idx, "file": out_glb.name, "tris": tris, "bytes": out_glb.stat().st_size})

    # Compute Civ6 scale & write CN6
    bpy.ops.wm.open_mainfile(filepath=str(blend_file))
    objs = sorted([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: o.name)
    joined = join_and_triangulate(objs, mesh_name)

    all_x = [orient(joined.matrix_world @ v.co).x for v in joined.data.vertices]
    scale_host = length_host / max(1e-4, max(all_x) - min(all_x))
    zmin = min(orient(joined.matrix_world @ v.co).z * scale_host for v in joined.data.vertices)
    dz_hover = hover_host - zmin

    skel_lines, bone_idx = parse_host_skeleton(HOST_CN6)
    block, meta = mesh_to_cn6(joined, mesh_name, mat_name, scale_host, dz_hover, bone_idx)

    cn6_path = EXPORT_CIV6 / cn6_name
    cn6_lines = [f"// {tag}, rigid unit geometry on GDR_Root"] + skel_lines + ["meshes:1"] + block + ["end"]
    cn6_path.write_text("\n".join(cn6_lines) + "\n", encoding="utf-8")

    # Verify GLB reimports cleanly
    for item in lod_stats:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(EXPORT_LOD / item["file"]))
        re_tris = sum(sum(max(1, len(p.vertices) - 2) for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
        assert re_tris == item["tris"], (item, re_tris)
        item["reimported_tris"] = re_tris

    return {"tag": tag, "cn6": cn6_path.name, "scale": round(scale_host, 4), "meta": meta, "lods": lod_stats}


def main():
    meta_pure = export_variant(WORK_DIR / "pureblood_dragon.blend", "talronde-dragon", "TalrondeDragon_Body", "TalrondeDragon_Main", "talronde-dragon.cn6", length_host=340.0, hover_host=2.0)
    meta_mel = export_variant(WORK_DIR / "melita_dragon.blend", "melita-dragon", "MelitaDragon_Body", "MelitaDragon_Main", "melita-dragon.cn6", length_host=300.0, hover_host=2.0)
    out = EXPORT_CIV6 / "export-report.json"
    out.write_text(json.dumps({"pureblood": meta_pure, "melita": meta_mel}, indent=2), encoding="utf-8")
    print(json.dumps({"pureblood": meta_pure, "melita": meta_mel}, indent=2))


if __name__ == "__main__":
    main()
