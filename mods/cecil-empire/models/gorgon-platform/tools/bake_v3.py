"""Bake parts/v3/<name>.blend: the HIGH collection onto the LOW one, part by part (LOW-x takes HIGH-x; LOW-hull takes core + plates).

Writes textures/v3/<name>_{BaseColor,Metallic,Roughness,Normal,Emission,AO}.png and parts/v3/<name>_baked.blend, then renders previews.
Run: blender -b --factory-startup --python-exit-code 1 --python tools/bake_v3.py -- base [size]
"""
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_v3_base as base  # noqa: E402

ROOT = base.ROOT
TEX = ROOT / "textures" / "v3"
HULL_SOURCES = {"hull": ("core", "plates")}
CAGE = {"base": (0.010, 0.030)}                  # extrusion, ray length; modules are finer and nearly coincide with their detail mesh
CAGE_MODULE = (0.0045, 0.012)
TIGHT = (0.0003, 0.002)                          # second pass for walls thinner than the cage


def texel_weight(ob, f):
    """The game camera looks down at 42-48 degrees: spend texels on what it sees."""
    if ob.name.endswith("halo"):
        return 0.08
    if ob.name.endswith("hull"):
        return 0.6 if f.calc_center_median().z < -0.055 else 1.5
    if ob.name.endswith("panels"):
        return 0.6
    if ob.name.endswith("bay"):
        return 1.7 if f.calc_center_median().z > 0.15 else 1.0
    return 1.15 if f.normal.z > -0.3 else 0.7


def visible_faces(objs):
    """Per base object, the set of face indices that any viewer above the horizon can see."""
    verts, polys = [], []
    for o in objs:
        n = len(verts)
        verts += [o.matrix_world @ v.co for v in o.data.vertices]
        polys += [[n + i for i in p.vertices] for p in o.data.polygons]
    tree = BVHTree.FromPolygons(verts, polys)
    dirs = [Vector(d).normalized() for h in (0.15, 0.8) for d in ((1, 0, h), (-1, 0, h), (0, 1, h), (0, -1, h), (1, 1, h), (-1, 1, h), (1, -1, h), (-1, -1, h))] + [Vector((0, 0, 1))]
    out = {}
    for o in objs:
        if o.name.split("-")[1].count("."):
            continue
        seen = out[o.name] = set()
        for p in o.data.polygons:
            vs = [o.data.vertices[i].co for i in p.vertices]
            pts = [p.center] + [p.center.lerp(v, 0.8) for v in vs]
            if any(p.normal.dot(d) > 0.02 and not tree.ray_cast(q + p.normal * 2e-4, d)[0] for q in pts for d in dirs):
                seen.add(p.index)
    return out


def weight_islands(ob, seen):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    uv = bm.loops.layers.uv.active
    seen = set()
    for seed in bm.faces:
        if seed in seen:
            continue
        seen.add(seed)
        island, stack = [], [seed]
        while stack:
            f = stack.pop()
            island.append(f)
            for lp in f.loops:
                other = lp.link_loop_radial_next
                g = other.face
                if g not in seen and (lp[uv].uv - other.link_loop_next[uv].uv).length < 1e-6 and (lp.link_loop_next[uv].uv - other[uv].uv).length < 1e-6:
                    seen.add(g)
                    stack.append(g)
        area = sum(f.calc_area() for f in island) or 1
        w = sum(texel_weight(ob, f) * (1 if f.index in seen else 0.25) * f.calc_area() for f in island) / area
        for f in island:
            for lp in f.loops:
                lp[uv].uv *= w
    bm.to_mesh(ob.data)
    bm.free()


def select(objs, active):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = active


def unwrap(lows, copies):
    for o in lows:
        select([o], o)
        o.modifiers.new("tri", "TRIANGULATE").keep_custom_normals = True
        bpy.ops.object.modifier_apply(modifier="tri")
        if not o.data.uv_layers:
            o.data.uv_layers.new(name="UVMap")
    select(lows, lows[0])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.05, island_margin=0.003, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    tmp = base.add_copies(lows, copies)
    bpy.context.view_layer.update()
    seen = visible_faces(lows + tmp)
    for o in lows:
        print("HIDDEN", o.name, len(o.data.polygons) - len(seen[o.name]), "of", len(o.data.polygons))
        weight_islands(o, seen[o.name])
    for c in tmp:
        bpy.data.objects.remove(c)
    select(lows, lows[0])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=0.0065, rotate=True, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")


def rewire(mats, packed):
    """Route the materials through an emission shader; returns the undo list.

    packed=False: base colour. packed=True: R metallic, G roughness, B glow, so three maps cost one bake.
    """
    undo = []
    for m in mats:
        nt = m.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        em = nt.nodes.new("ShaderNodeEmission")
        src = bsdf.inputs["Base Color"]
        if packed:
            em.inputs["Color"].default_value = (bsdf.inputs["Metallic"].default_value, bsdf.inputs["Roughness"].default_value,
                                                bsdf.inputs["Emission Strength"].default_value / 3, 1)
        elif src.is_linked:
            nt.links.new(src.links[0].from_socket, em.inputs["Color"])
        else:
            em.inputs["Color"].default_value = src.default_value
        nt.links.new(em.outputs[0], out.inputs["Surface"])
        undo.append((nt, bsdf, out, em))
    return undo


def restore(undo):
    for nt, bsdf, out, em in undo:
        nt.nodes.remove(em)
        nt.links.new(bsdf.outputs[0], out.inputs["Surface"])


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    name, size = args[0], int(args[1]) if len(args) > 1 else 2048
    TEX.mkdir(parents=True, exist_ok=True)
    cage = CAGE.get(name, CAGE_MODULE)
    bpy.ops.wm.open_mainfile(filepath=str(base.PARTS / f"{name}.blend"))
    sc = bpy.context.scene
    lows, highs = list(bpy.data.collections["LOW"].objects), list(bpy.data.collections["HIGH"].objects)
    copies = bpy.data.collections["LOW_COPIES"]
    for c in list(copies.objects):
        bpy.data.objects.remove(c)
    # repeated parts overlap their neighbours (ribs, frames), so the copies on both sides take part in the bake
    neighbours = []
    for o in list(bpy.data.collections["HIGH_COPIES"].objects):
        turn = o.rotation_euler.z % 6.28318530718
        first = min(o2.rotation_euler.z % 6.28318530718 for o2 in bpy.data.collections["HIGH_COPIES"].objects if o2.data is o.data)
        if min(turn, 6.28318530718 - turn) < first * 1.01:
            neighbours.append(o)
        else:
            bpy.data.objects.remove(o)
    unwrap(lows, copies)
    base.add_copies(lows, copies)
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = kind
            prefs.get_devices()
            if any(d.type == kind for d in prefs.devices):
                for d in prefs.devices:
                    d.use = d.type == kind
                sc.cycles.device = "GPU"
                break
        except TypeError:
            continue
    print("DEVICE", sc.cycles.device)

    target = bpy.data.materials.new("target")
    target.use_nodes = True
    slot = target.node_tree.nodes.new("ShaderNodeTexImage")
    target.node_tree.nodes.active = slot
    high_mats = list({m for o in highs for m in o.data.materials})
    for o in lows:
        o.data.materials.clear()
        o.data.materials.append(target)
        o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons))

    def bake(kind, tag, srgb, samples, detail=True, reach=cage, **kw):
        img = bpy.data.images.new(f"{name}_{tag}", size, size, alpha=False)
        img.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
        img.generated_color = (0.5, 0.5, 1, 1) if tag == "Normal" else (1, 1, 1, 1) if tag == "AO" else (0, 0, 0, 1)
        slot.image = img
        sc.cycles.samples = samples
        for o in highs + neighbours:
            o.hide_render = not detail
        copies.hide_render = detail
        for low in lows:
            for o in lows:
                o.hide_render = detail and o is not low
            key = low.name.split("-", 1)[1]
            src = [o for o in highs + neighbours if o.name.split("-", 1)[1].split(".")[0] in HULL_SOURCES.get(key, (key,))]
            assert src or not detail, low.name
            select(src + [low] if detail else [low], low)
            bpy.ops.object.bake(type=kind, use_selected_to_active=detail, cage_extrusion=reach[0], max_ray_distance=reach[1],
                                margin=max(2, size * 6 // 2048), use_clear=False, **kw)
        img.filepath_raw = str(TEX / f"{name}_{tag}.png")
        img.file_format = "PNG"
        img.save()
        print("BAKED", tag)
        return img

    images = {}

    def patch_thin_walls():
        """Where the ray started behind a thin wall it hit the far side: take those texels from a tight second bake."""
        first = {t: pixels(i).copy() for t, i in images.items()}
        bad = first["Normal"][:, 2] < 0.45
        for tag, packed in (("BaseColor", False), ("Packed", True)):
            undo = rewire(high_mats, packed)
            img = bake("EMIT", tag + "2", not packed, 16 if not packed else 8, reach=TIGHT)
            restore(undo)
            first[tag][bad] = pixels(img)[bad]
        near = pixels(bake("NORMAL", "Normal2", False, 8, reach=TIGHT))
        good = bad & (near[:, 2] >= 0.45)
        first["Normal"][good] = near[good]
        first["Normal"][bad & ~good] = (0.5, 0.5, 1, 1)
        for tag, img in images.items():
            img.pixels.foreach_set(first[tag].ravel())
            img.save()
            (TEX / f"{name}_{tag}2.png").unlink()
        print("THIN_WALL_PCT", round(float(bad.mean() * 100), 2), "left flat", round(float((bad & ~good).mean() * 100), 2))

    def pixels(img):
        px = np.empty(size * size * 4, np.float32)
        img.pixels.foreach_get(px)
        return px.reshape(-1, 4)
    for tag, packed, samples in (("BaseColor", False, 32), ("Packed", True, 8)):
        undo = rewire(high_mats, packed)
        images[tag] = bake("EMIT", tag, not packed, samples)
        restore(undo)
    images["Normal"] = bake("NORMAL", "Normal", False, 8)
    if name not in CAGE:
        patch_thin_walls()
    images["AO"] = bake("AO", "AO", False, 64, detail=False)

    def write(tag, rgb, srgb):
        img = bpy.data.images.new(f"{name}_{tag}", size, size, alpha=False)
        img.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
        img.pixels.foreach_set(np.column_stack((rgb, np.ones(len(rgb), np.float32))).astype(np.float32).ravel())
        img.filepath_raw, img.file_format = str(TEX / f"{name}_{tag}.png"), "PNG"
        img.save()
        images[tag] = img
    pk = pixels(images.pop("Packed"))
    write("Metallic", pk[:, [0, 0, 0]], False)
    write("Roughness", pk[:, [1, 1, 1]], False)
    write("Emission", pixels(images["BaseColor"])[:, :3] * pk[:, [2]] ** (1 / 2.2), True)      # stored values are display-encoded
    (TEX / f"{name}_Packed.png").unlink()
    nz = pixels(images["Normal"])[:, 2]
    print("NORMAL_FLIPPED_PCT", round(float((nz < 0.45).mean() * 100), 3))

    nt = target.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    nt.nodes.remove(slot)

    def tex(tag):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = images[tag]
        return n.outputs["Color"]
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs["Factor"].default_value = 0.7
    nt.links.new(tex("BaseColor"), mix.inputs["A"])
    nt.links.new(tex("AO"), mix.inputs["B"])
    nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    nt.links.new(tex("Metallic"), bsdf.inputs["Metallic"])
    nt.links.new(tex("Roughness"), bsdf.inputs["Roughness"])
    nt.links.new(tex("Emission"), bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 3.0      # the packed glow is strength / 3
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tex("Normal"), nm.inputs["Color"])
    nt.links.new(nm.outputs[0], bsdf.inputs["Normal"])
    target.name = f"Gorgon_{name}"
    copies.hide_render = False
    for o in lows:
        o.hide_render = False
    for o in highs + neighbours:
        o.hide_render = True
    bpy.ops.wm.save_as_mainfile(filepath=str(base.PARTS / f"{name}_baked.blend"))
    cam = base.studio()
    for elev, view in ((27, "concept"), (45, "game")):
        base.aim(cam, elev)
        sc.render.filepath = str(base.RENDERS / f"{name}_baked_{view}.png")
        bpy.ops.render.render(write_still=True)
    print("DONE", name, sum(len(o.data.polygons) * len(o["spin"]) for o in lows), "tris")


main()
