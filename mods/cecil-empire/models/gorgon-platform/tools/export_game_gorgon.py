"""Export LOD0/LOD1/LOD2 GLBs + Civ6 CN6 rigid geometry from work/gorgon_final.blend.

Run:
  blender -b --factory-startup --python tools/export_game_gorgon.py
"""
import json
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import spec

EXPORT_CIV6 = spec.EXPORT_DIR / "civ6"
EXPORT_LOD = spec.EXPORT_DIR / "lod"
EXPORT_CIV6.mkdir(parents=True, exist_ok=True)
EXPORT_LOD.mkdir(parents=True, exist_ok=True)


def orient(v: Vector) -> Vector:
    """Map assembly frame (-Y forward, +X starboard, +Z up) -> Civ6 host frame (+X forward, +Y port/starboard, +Z up)."""
    return Vector((-v.y, v.x, v.z))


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
            if f'"{spec.ASSEMBLY_SPEC["host_bone"]}"' in line:
                bone_idx = int(line.split()[0])
    assert bone_idx is not None, f"Host bone {spec.ASSEMBLY_SPEC['host_bone']} not found"
    return skel_lines, bone_idx


def export_lods(objs):
    levels = []
    for lod_idx, ratio in enumerate((1.0, 0.45, 0.16)):
        out_glb = EXPORT_LOD / f"gorgon-v2-lod{lod_idx}.glb"
        bpy.ops.object.select_all(action="DESELECT")
        temp_objs = []
        tri_by_obj = {}
        for o in objs:
            c = o.copy()
            c.data = o.data.copy()
            bpy.context.scene.collection.objects.link(c)
            if ratio < 0.999:
                dec = c.modifiers.new("LODDec", "DECIMATE")
                dec.ratio = ratio
                dec.use_collapse_triangulate = True
                bpy.context.view_layer.objects.active = c
                c.select_set(True)
                bpy.ops.object.modifier_apply(modifier=dec.name)
                c.select_set(False)
                c.data.validate(clean_customdata=False)
            tri_by_obj[o.name] = sum(max(1, len(p.vertices) - 2) for p in c.data.polygons)
            temp_objs.append(c)

        bpy.ops.object.select_all(action="DESELECT")
        for c in temp_objs:
            c.select_set(True)
        bpy.context.view_layer.objects.active = temp_objs[0]
        bpy.ops.export_scene.gltf(
            filepath=str(out_glb),
            use_selection=True,
            export_format="GLB",
            export_materials="EXPORT",
            export_yup=True,
        )
        for c in temp_objs:
            bpy.data.objects.remove(c, do_unlink=True)

        levels.append({
            "lod": lod_idx,
            "ratio": ratio,
            "file": out_glb.name,
            "triangles": sum(tri_by_obj.values()),
            "objects": tri_by_obj,
            "bytes": out_glb.stat().st_size,
        })

    # Clean reimport verification in isolated factory scene
    for item in levels:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(EXPORT_LOD / item["file"]))
        re_tris = sum(sum(max(1, len(p.vertices) - 2) for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
        item["reimported_triangles"] = re_tris
        assert re_tris == item["triangles"], (item["file"], re_tris, item["triangles"])
        print(f"LOD{item['lod']} VERIFIED: {item['file']} -> {re_tris} tris ({item['bytes']} bytes)")
    return levels


def join_part_group(objs, joined_name: str):
    bpy.ops.object.select_all(action="DESELECT")
    copies = []
    for o in objs:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        c.select_set(True)
        copies.append(c)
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


def mesh_to_cn6(mesh_obj, mat_name: str, scale_host: float, dz_hover: float, bone_idx: int):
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
            co = orient(me.vertices[lp.vertex_index].co) * scale_host
            co.z += dz_hover
            nrm = orient(lp.normal)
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
                round(co.x, 6), round(co.y, 6), round(co.z, 6),
                round(nrm.x, 5), round(nrm.y, 5), round(nrm.z, 5),
                round(tan.x, 5), round(tan.y, 5), round(tan.z, 5),
                round(u, 6), round(v, 6),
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
    assert len(verts) < 65536, f"Vertex count {len(verts)} exceeds 16-bit Granny index limit in {mesh_obj.name}"
    block = [f'mesh:"{mesh_obj.name}"', "materials", f'"{mat_name}"', "vertices"] + verts + ["triangles"] + tris
    meta = {
        "material": mat_name,
        "triangles": len(tris),
        "vertices": len(verts),
        "tangent_fallback_corners": fallback_corners,
    }
    return block, meta


def main():
    final_blend = spec.WORK_DIR / "gorgon_final.blend"
    assert final_blend.exists(), f"Missing {final_blend}"

    bpy.ops.wm.open_mainfile(filepath=str(final_blend))
    col = bpy.data.collections["Gorgon Platform LOD0"]
    objs = sorted(col.objects, key=lambda o: o.name)
    assert len(objs) == 10, [o.name for o in objs]

    # Compute exact host scale & hover shift from frozen CIV6_SPEC
    disc_obj = bpy.data.objects["GEO-gorgon_disc_chassis"]
    disc_x = [orient(v.co).x for v in disc_obj.data.vertices]
    scale_host = spec.CIV6_SPEC["length_host"] / (max(disc_x) - min(disc_x))

    all_coords = [orient(v.co) * scale_host for o in objs for v in o.data.vertices]
    zmin_raw = min(c.z for c in all_coords)
    dz_hover = spec.CIV6_SPEC["hover_host"] - zmin_raw
    bbox_host = [
        [round(min(c.x for c in all_coords), 4), round(max(c.x for c in all_coords), 4)],
        [round(min(c.y for c in all_coords), 4), round(max(c.y for c in all_coords), 4)],
        [round(min(c.z + dz_hover for c in all_coords), 4), round(max(c.z + dz_hover for c in all_coords), 4)],
    ]

    skel_lines, bone_idx = parse_host_skeleton(spec.TOOLCHAIN / "host" / "host-gdr.cn6")
    hull_objs = [o for o in objs if not o.name.startswith("GEO-dr_")]
    swarm_objs = [o for o in objs if o.name.startswith("GEO-dr_")]

    hull_joined = join_part_group(hull_objs, "Gorgon_Hull")
    swarm_joined = join_part_group(swarm_objs, "Gorgon_Swarm")

    hull_block, hull_meta = mesh_to_cn6(hull_joined, "Gorgon_Main", scale_host, dz_hover, bone_idx)
    swarm_block, swarm_meta = mesh_to_cn6(swarm_joined, "Gorgon_DragonRider", scale_host, dz_hover, bone_idx)

    bpy.data.objects.remove(hull_joined, do_unlink=True)
    bpy.data.objects.remove(swarm_joined, do_unlink=True)

    cn6_out = EXPORT_CIV6 / "gorgon-v2.cn6"
    cn6_lines = ["// Gorgon Platform V2, rigid unit geometry on GDR_Root"] + skel_lines + ["meshes:2"] + hull_block + swarm_block + ["end"]
    cn6_out.write_text("\n".join(cn6_lines) + "\n", encoding="utf-8")

    # Also export GLB LODs and verify reimport (reloads final_blend inside)
    levels = export_lods(objs)

    source_meta = {
        "source_blend": str(final_blend.relative_to(spec.REPO).as_posix()),
        "bone": spec.ASSEMBLY_SPEC["host_bone"],
        "bone_index": bone_idx,
        "host_bones": sum(1 for ln in skel_lines[1:] if ln.strip()),
        "scale": round(scale_host, 6),
        "length_host_units": spec.CIV6_SPEC["length_host"],
        "hover_host_units": spec.CIV6_SPEC["hover_host"],
        "bbox_host": bbox_host,
        "meshes": {"Gorgon_Hull": hull_meta, "Gorgon_Swarm": swarm_meta},
        "levels": levels,
    }
    (EXPORT_CIV6 / "cn6-source.json").write_text(json.dumps(source_meta, indent=2), encoding="utf-8")
    print("EXPORTED CN6:", cn6_out, json.dumps({"bbox_host": bbox_host, "meshes": source_meta["meshes"]}, indent=2))


if __name__ == "__main__":
    main()
