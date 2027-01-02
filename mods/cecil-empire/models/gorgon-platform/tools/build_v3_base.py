"""Gorgon v3 chassis: game mesh (LOW) and detail mesh (HIGH) for baking, measured from refs/v3-concepts/gorgon_v3_base.png.

1 unit = 1000 px of the concept; forward = -Y, up = +Z, deck surface z = 0. The final scale is applied on export.
Run: blender -b --factory-startup --python-exit-code 1 --python tools/build_v3_base.py
"""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
PARTS = ROOT / "parts" / "v3"
RENDERS = ROOT / "renders" / "v3"
CONCEPT = ROOT / "refs" / "v3-concepts" / "gorgon_v3_base.png"

HULL = [(0.050, 0.0), (0.326, 0.0), (0.333, 0.017), (0.357, 0.010), (0.412, -0.036), (0.419, -0.044),
        (0.417, -0.056), (0.405, -0.060), (0.402, -0.072), (0.335, -0.125), (0.255, -0.166), (0.130, -0.190)]
CLAMPS = [math.radians(a) for a in range(0, 360, 60)]
THRUSTERS = [math.radians(22.5 + 45 * i) for i in range(8)]
SPIN = {"clamps": CLAMPS, "thrusters": [a - THRUSTERS[0] for a in THRUSTERS]}
PAD = (-0.207, -0.108, 0.088)            # x, y, radius of the rune landing pad
HALOS = [(-0.390, 0.108, 0.0065), (-0.460, 0.068, 0.0050)]
CYAN_SPOKES = [0, 60, 90, 120, 180, 240, 300]

PALETTE = {                              # base colour, metallic, roughness, emission strength
    "Steel": ((0.165, 0.180, 0.200), 0.55, 0.42, 0),
    "SteelLight": ((0.270, 0.285, 0.305), 0.50, 0.40, 0),
    "Dark": ((0.050, 0.057, 0.068), 0.60, 0.48, 0),
    "Brass": ((0.190, 0.118, 0.046), 0.60, 0.50, 0),
    "Cyan": ((0.075, 0.600, 0.900), 0.0, 0.25, 2.0),
    "Glass": ((0.090, 0.400, 0.470), 0.0, 0.20, 0.7),
    "GlassDim": ((0.030, 0.085, 0.100), 0.0, 0.15, 0.25),
    "Crystal": ((0.110, 0.560, 0.700), 0.0, 0.12, 1.1),
    "Stone": ((0.400, 0.390, 0.365), 0.02, 0.60, 0),
    "Bronze": ((0.105, 0.092, 0.078), 0.40, 0.46, 0),
    "Slate": ((0.050, 0.060, 0.078), 0.10, 0.55, 0),
    "RunePanel": ((0.060, 0.300, 0.380), 0.0, 0.30, 0.6),
    "Iron": ((0.082, 0.080, 0.080), 0.50, 0.50, 0),
    "Fire": ((0.900, 0.135, 0.012), 0.0, 0.40, 1.1),
    "Molten": ((1.000, 0.330, 0.040), 0.0, 0.40, 2.0),
    "Red": ((0.750, 0.030, 0.020), 0.0, 0.20, 1.6),
    "Dial": ((0.560, 0.520, 0.420), 0.0, 0.35, 0),
}
MATS = list(PALETTE)


def mottle(nt, coord, value):
    """Multiply a tone by fine blotches and sparse light scratches along two directions."""
    new, link = nt.nodes.new, nt.links.new
    for scale, lo, hi, a, b in (((55, 55, 55), 0.35, 0.65, 0.86, 1.10), ((14, 230, 60), 0.66, 0.74, 1.0, 1.40), ((210, 17, 60), 0.67, 0.75, 1.0, 1.35)):
        fit = new("ShaderNodeMapping")
        fit.inputs["Scale"].default_value = scale
        link(coord.outputs["Object"], fit.inputs["Vector"])
        noise = new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 1
        noise.inputs["Detail"].default_value = 2
        link(fit.outputs["Vector"], noise.inputs["Vector"])
        band = new("ShaderNodeMapRange")
        for key, v in (("From Min", lo), ("From Max", hi), ("To Min", a), ("To Max", b)):
            band.inputs[key].default_value = v
        link(noise.outputs["Fac"], band.inputs["Value"])
        mul = new("ShaderNodeMath")
        mul.operation = "MULTIPLY"
        link(value, mul.inputs[0])
        link(band.outputs["Result"], mul.inputs[1])
        value = mul.outputs[0]
    return value


def material(name):
    """Painted metal with worn edges and grime, or a plain emitter."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    color, metal, rough, glow = PALETTE[name]
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    if glow:
        bsdf.inputs["Emission Color"].default_value = (*color, 1)
        bsdf.inputs["Emission Strength"].default_value = glow
        return mat
    if len(nt.nodes) > 2:
        return mat
    new, link = nt.nodes.new, nt.links.new
    coord = new("ShaderNodeTexCoord")
    tone = new("ShaderNodeTexNoise")
    tone.inputs["Scale"].default_value = 9
    tone.inputs["Detail"].default_value = 6
    link(coord.outputs["Object"], tone.inputs["Vector"])
    tint = new("ShaderNodeAttribute")
    tint.attribute_name = "tint"
    mul = new("ShaderNodeMix")
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs["Factor"].default_value = 1
    mul.inputs["A"].default_value = (*color, 1)
    ramp = new("ShaderNodeMapRange")
    ramp.inputs["From Min"].default_value, ramp.inputs["From Max"].default_value = 0.3, 0.7
    ramp.inputs["To Min"].default_value, ramp.inputs["To Max"].default_value = 0.70, 1.16
    link(tone.outputs["Fac"], ramp.inputs["Value"])
    shade = new("ShaderNodeMath")
    shade.operation = "MULTIPLY"
    link(mottle(nt, coord, ramp.outputs["Result"]), shade.inputs[0])
    link(tint.outputs["Fac"], shade.inputs[1])
    link(shade.outputs[0], mul.inputs["B"])
    # worn edges per pixel; vertex pointiness would whiten whole faces of the coarse boxes and thin plates (Cycles only)
    geo = new("ShaderNodeNewGeometry")
    round_ = new("ShaderNodeBevel")
    round_.samples = 6
    round_.inputs["Radius"].default_value = 0.0020
    turn = new("ShaderNodeVectorMath")
    turn.operation = "DOT_PRODUCT"
    link(round_.outputs["Normal"], turn.inputs[0])
    link(geo.outputs["Normal"], turn.inputs[1])
    edge = new("ShaderNodeMapRange")
    edge.inputs["From Min"].default_value, edge.inputs["From Max"].default_value = 0.985, 0.88
    link(turn.outputs["Value"], edge.inputs["Value"])
    breakup = new("ShaderNodeMath")
    breakup.operation = "MULTIPLY"
    link(edge.outputs["Result"], breakup.inputs[0])
    link(ramp.outputs["Result"], breakup.inputs[1])
    worn = new("ShaderNodeMix")
    worn.data_type = "RGBA"
    link(breakup.outputs[0], worn.inputs["Factor"])
    link(mul.outputs["Result"], worn.inputs["A"])
    worn.inputs["B"].default_value = (*[min(1, c * 1.9 + 0.06) for c in color], 1)
    ao = new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.016
    grime = new("ShaderNodeMix")
    grime.data_type, grime.blend_type = "RGBA", "MULTIPLY"
    grime.inputs["Factor"].default_value = 0.85
    ink = new("ShaderNodeGamma")                             # hand-painted look: seams and contacts read as dark lines
    ink.inputs["Gamma"].default_value = 1.7
    link(ao.outputs["Color"], ink.inputs["Color"])
    link(worn.outputs["Result"], grime.inputs["A"])
    link(ink.outputs["Color"], grime.inputs["B"])
    link(grime.outputs["Result"], bsdf.inputs["Base Color"])
    return mat


class Part:
    """A bmesh with a per-face material index and tint."""

    def __init__(self, name):
        self.name, self.bm = name, bmesh.new()
        self.tint = self.bm.faces.layers.float.new("tint")
        self.sheet = self.bm.faces.layers.int.new("sheet")       # open plates keep the winding set in plate()

    def face(self, verts, mat, tint=1.0):
        f = self.bm.faces.new(verts)
        f.material_index, f[self.tint] = MATS.index(mat), tint
        return f

    def loft(self, rings, mat, closed=True, cap=True, tint=1.0, wrap=False):
        rows = [[self.bm.verts.new(p) for p in ring] for ring in rings]
        n = len(rows[0])
        for a, b in zip(rows, rows[1:] + ([rows[0]] if wrap else [])):
            for i in range(n if closed else n - 1):
                j = (i + 1) % n
                self.face((a[i], a[j], b[j], b[i]), mat, tint)
        if cap and not wrap:
            self.face(rows[0][::-1], mat, tint)
            self.face(rows[-1], mat, tint)

    def lathe(self, profile, segs, mat, xf=Matrix(), cap=True, tint=1.0, phase=0.0):
        self.loft([[xf @ Vector((r * math.cos(t), r * math.sin(t), z))
                    for t in (phase + 2 * math.pi * i / segs for i in range(segs))] for r, z in profile], mat, cap=cap, tint=tint)

    def ring(self, section, segs, mat, xf=Matrix(), tint=1.0):
        """Closed cross-section swept round the axis."""
        rows = [[self.bm.verts.new(xf @ Vector((r * math.cos(t), r * math.sin(t), z))) for r, z in section]
                for t in (2 * math.pi * i / segs for i in range(segs))]
        m = len(section)
        for i in range(segs):
            a, b = rows[i], rows[(i + 1) % segs]
            for k in range(m):
                self.face((a[k], b[k], b[(k + 1) % m], a[(k + 1) % m]), mat, tint)

    def slab(self, outline_rz, angle, offset, width, mat, bevel=0.0, tint=1.0):
        """Radial-plane outline extruded along the tangent."""
        rad = Vector((math.cos(angle), math.sin(angle), 0))
        tan = Vector((-math.sin(angle), math.cos(angle), 0))
        c = Vector((sum(p[0] for p in outline_rz), sum(p[1] for p in outline_rz))) / len(outline_rz)
        layers = [(-0.5, 0.0), (0.5, 0.0)] if not bevel else [(-0.5, 1), (-0.5 + bevel / width, 0), (0.5 - bevel / width, 0), (0.5, 1)]
        rings = []
        for t, inset in layers:
            ring = []
            for r, z in outline_rz:
                p = Vector((r, z))
                if inset:
                    p += (c - p).normalized() * bevel
                ring.append(rad * p.x + tan * (offset + t * width) + Vector((0, 0, p.y)))
            rings.append(ring)
        self.loft(rings, mat, tint=tint)

    def plate(self, surf, s0, s1, a0, a1, mat, gap=0.0016, bevel=0.0022, lift=0.0014, sink=0.003, tint=1.0, na=None):
        """Bevelled armour plate over a surface surf(s, angle) -> (point, normal)."""
        length = (surf(s1, a0)[0] - surf(s0, a0)[0]).length / (s1 - s0)      # model units per unit of s
        r = max(surf(s0, a0)[0].xy.length, 0.01)
        gs, ga = gap / length, gap / r
        bs, ba = bevel / length, bevel / r
        na = na or max(2, int((a1 - a0) / math.radians(3)))
        ss = [s0 + gs, s0 + gs + bs, s1 - gs - bs, s1 - gs]
        aa = [a0 + ga] + [a0 + ga + ba + (a1 - a0 - 2 * (ga + ba)) * i / na for i in range(na + 1)] + [a1 - ga]
        grid = []
        for i, s in enumerate(ss):
            row = []
            for j, a in enumerate(aa):
                p, n = surf(s, a)
                row.append(self.bm.verts.new(p + n * (-sink if i in (0, 3) or j in (0, len(aa) - 1) else lift)))
            grid.append(row)
        for i in range(3):
            for j in range(len(aa) - 1):
                f = self.face((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]), mat, tint)
                f[self.sheet] = 1
                f.normal_update()
                if f.normal.dot(surf((s0 + s1) / 2, (aa[j] + aa[j + 1]) / 2)[1]) < 0:
                    f.normal_flip()

    def rivet(self, p, n, r=0.0030, mat="Dark"):
        xf = Matrix.Translation(p) @ n.to_track_quat("Z", "Y").to_matrix().to_4x4()
        self.lathe([(r * 1.35, -0.001), (r * 1.35, 0.0006), (r, r * 0.45), (r * 0.45, r * 0.75)], 8, mat, xf, tint=1.6)

    def finish(self, col, smooth_deg=32, spin=(), xf=None, shift=()):
        """spin: extra copies rotated about Z (radians), then moved by shift (x, y, z per copy). They share this mesh, so also its texture space."""
        bm = self.bm
        bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if not f[self.sheet]])
        if xf:
            bm.transform(xf)
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < math.radians(smooth_deg)
        me = bpy.data.meshes.new(self.name)
        for m in MATS:
            me.materials.append(material(m))
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(self.name, me)
        col.objects.link(ob)
        ob["spin"] = list(spin) or [0.0]
        ob["shift"] = [float(v) for v in shift] or [0.0] * 3 * len(ob["spin"])
        return ob


def add_copies(objs, col):
    """Linked duplicates for the repeated parts (kept out of the bake sources)."""
    out = []
    for ob in objs:
        for k, a in enumerate(list(ob["spin"])[1:], 1):
            c = ob.copy()
            c.rotation_euler.z = a
            c.location = list(ob["shift"])[3 * k:3 * k + 3]
            col.objects.link(c)
            out.append(c)
    return out


def deck(s, a):
    return Vector((s * math.cos(a), s * math.sin(a), 0)), Vector((0, 0, 1))


def cone(r0, z0, r1, z1):
    """Conical band from (r0, z0) to (r1, z1); the normal points away from the axis or up."""
    d = Vector((r1 - r0, z1 - z0)).normalized()
    nr, nz = -d.y, d.x

    def surf(s, a):
        r, z = r0 + (r1 - r0) * s, z0 + (z1 - z0) * s
        return Vector((r * math.cos(a), r * math.sin(a), z)), Vector((nr * math.cos(a), nr * math.sin(a), nz))
    return surf


def thruster_matrix(a):
    out = Vector((math.cos(a), math.sin(a), 0))
    axis = (out * 0.80 + Vector((0, 0, -0.60))).normalized()
    return Matrix.Translation(out * 0.312 + Vector((0, 0, -0.140))) @ axis.to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Diagonal((1.22, 1.22, 1.0, 1.0))


CLAMP_OUT = [(0.318, -0.010), (0.318, 0.024), (0.327, 0.033), (0.396, 0.032), (0.456, -0.006), (0.462, -0.045),
             (0.452, -0.092), (0.428, -0.108), (0.396, -0.108), (0.380, -0.088)]
CLAMP_IN = [(0.324, -0.010), (0.324, 0.021), (0.331, 0.027), (0.393, 0.026), (0.449, -0.009), (0.454, -0.045),
            (0.445, -0.087), (0.424, -0.100), (0.398, -0.100), (0.384, -0.085)]


def spike(part, grow=0.0):
    def octa(r, z, squash=1.0):
        return [Vector((r * math.cos(math.pi / 8 + i * math.pi / 4), r * squash * math.sin(math.pi / 8 + i * math.pi / 4), z)) for i in range(8)]
    g = grow
    part.loft([octa(0.040 + g, -0.180), octa(0.058 + g, -0.195), octa(0.034 + g, -0.410), octa(0.017 + g, -0.530), octa(0.0012, -0.580)], "Dark", tint=1.7)
    part.loft([octa(0.066 + g, -0.180), octa(0.084 + g, -0.192), octa(0.074 + g, -0.255), octa(0.056 + g, -0.325), octa(0.044 + g, -0.328)], "Dark", tint=1.25)


def build_low(col):
    hull = Part("LOW-hull")
    hull.lathe(HULL, 64, "Steel")
    low = [hull]
    clamps = Part("LOW-clamps")
    for a in CLAMPS[:1]:
        clamps.slab(CLAMP_IN, a, 0, 0.046, "Steel")
        for side in (-1, 1):
            clamps.slab(CLAMP_OUT, a, side * 0.0305, 0.017, "Brass")
    low.append(clamps)
    pods = Part("LOW-thrusters")
    for a in THRUSTERS[:1]:
        m = thruster_matrix(a)
        pods.lathe([(0.050, -0.020), (0.050, 0.010), (0.038, 0.016)], 12, "Brass", m)
        pods.lathe([(0.036, 0.0), (0.036, 0.046), (0.040, 0.050), (0.040, 0.066), (0.033, 0.066), (0.029, 0.050)], 12, "Dark", m, cap=False)
        pods.lathe([(0.030, 0.046), (0.030, 0.052)], 12, "Cyan", m)
    low.append(pods)
    fittings = Part("LOW-fittings")
    fittings.ring([(0.112, -0.004), (0.112, 0.008), (0.100, 0.012), (0.094, 0.030), (0.086, 0.036), (0.066, 0.036), (0.062, 0.030), (0.062, -0.004)], 32, "Brass")
    x, y, r = PAD
    fittings.lathe([(r, -0.004), (r, 0.005), (r - 0.007, 0.008)], 32, "Dark", Matrix.Translation((x, y, 0)), tint=1.6)
    spike(fittings)
    low.append(fittings)
    halo = Part("LOW-halo")
    for z, big, small in HALOS:
        halo.ring([(big + small * math.cos(t), z + small * math.sin(t)) for t in (math.pi * k / 3 for k in range(6))], 40, "Cyan")
    low.append(halo)
    return [p.finish(col, spin=SPIN.get(p.name.split("-")[1], ())) for p in low]


def build_high(col):
    core = Part("HIGH-core")
    core.lathe([(max(r - 0.0015, 0.05), z - 0.0030 * (r < 0.40) - 0.0012 * (r >= 0.40)) if z > -0.06 else (r - 0.0015, z + 0.0020) for r, z in HULL], 128, "Dark")
    plates = Part("HIGH-plates")
    tau = 2 * math.pi

    def tone(i, k):
        return 0.90 + 0.24 * (((i * 7 + k * 5) * 37 % 11) / 10)

    def corner_rivets(surf, s0, s1, a0, a1, r=0.0028):
        rad = max(surf(s0, a0)[0].xy.length, 0.01)
        length = (surf(s1, a0)[0] - surf(s0, a0)[0]).length / (s1 - s0)
        for s in (s0 + 0.009 / length, s1 - 0.009 / length):
            for a in (a0 + 0.010 / rad, a1 - 0.010 / rad):
                p, n = surf(s, a)
                plates.rivet(p + n * 0.0014, n, r)

    # Deck: light inner ring, darker outer ring split by the cyan spokes
    for i in range(16):
        a0 = tau * i / 16 + math.pi / 16
        plates.plate(deck, 0.113, 0.2245, a0, a0 + tau / 16, "SteelLight", tint=tone(i, 1))
        corner_rivets(deck, 0.118, 0.2245, a0, a0 + tau / 16)
    spokes = sorted(CYAN_SPOKES + [270])
    for i, d in enumerate(spokes):
        d1 = spokes[(i + 1) % len(spokes)] + (360 if i + 1 == len(spokes) else 0)
        a0, a1 = math.radians(d), math.radians(d1)
        pad0 = 0.014 if d in CYAN_SPOKES else 0.0
        pad1 = 0.014 if d1 % 360 in CYAN_SPOKES else 0.0
        a0, a1 = a0 + pad0, a1 - pad1
        parts = 2 if d1 - d >= 60 else 1
        for k in range(parts):
            b0, b1 = a0 + (a1 - a0) * k / parts, a0 + (a1 - a0) * (k + 1) / parts
            plates.plate(deck, 0.2275, 0.312, b0, b1, "Steel", tint=tone(i, k))
            corner_rivets(deck, 0.2275, 0.312, b0, b1)
    for d in CYAN_SPOKES:
        a = math.radians(d)
        plates.plate(deck, 0.232, 0.309, a - 0.012, a + 0.012, "Cyan", gap=0, bevel=0.001, lift=0.0002, na=2)
    for d in range(0, 360, 60):
        plates.plate(deck, 0.3155, 0.3215, math.radians(d + 11), math.radians(d + 49), "Cyan", gap=0, bevel=0.001, lift=0.0004)
    # Rim: inner wall, crest, sloped armour, belly
    wall, crest = cone(0.3262, 0.0005, 0.3328, 0.0165), cone(0.3335, 0.0168, 0.3565, 0.0102)
    slope, belly1, belly2 = cone(0.3575, 0.0096, 0.4115, -0.0355), cone(0.401, -0.0728, 0.336, -0.1242), cone(0.334, -0.1255, 0.256, -0.1655)
    for i in range(24):
        a0 = tau * i / 24
        a1 = a0 + tau / 24
        plates.plate(slope, 0, 1, a0, a1, "SteelLight" if i % 3 else "Steel", tint=tone(i, 3))
        corner_rivets(slope, 0, 1, a0, a1, 0.0032)
        plates.plate(wall, 0, 1, a0, a1, "Steel", tint=tone(i, 4) * 0.85, bevel=0.0015)
    for i in range(12):
        a0 = tau * i / 12
        plates.plate(crest, 0, 1, a0, a0 + tau / 12, "Steel", tint=1.15, bevel=0.0015)
        plates.plate(belly1, 0, 1, a0, a0 + tau / 12, "Steel", tint=tone(i, 6) * 0.62)
        plates.plate(belly2, 0, 0.42, a0, a0 + tau / 12, "Brass", tint=0.8)
        plates.plate(belly2, 0.42, 1, a0, a0 + tau / 12, "Steel", tint=tone(i, 7) * 0.62)
        corner_rivets(belly2, 0.42, 1, a0, a0 + tau / 12)

    clamps = Part("HIGH-clamps")
    for a in CLAMPS[:1]:
        clamps.slab(CLAMP_IN, a, 0, 0.0455, "Steel", bevel=0.002, tint=0.95)
        for side in (-1, 1):
            clamps.slab(CLAMP_OUT, a, side * 0.0305, 0.0165, "Brass", bevel=0.0022)
            tan = Vector((-math.sin(a), math.cos(a), 0)) * side
            rad = Vector((math.cos(a), math.sin(a), 0))
            clamps.rivet(rad * 0.434 + Vector((0, 0, -0.072)) + tan * 0.0388, tan, 0.0085, "Brass")
            for r, z in ((0.336, 0.020), (0.393, 0.018), (0.442, -0.020), (0.425, -0.096)):
                clamps.rivet(rad * r + Vector((0, 0, z)) + tan * 0.0388, tan, 0.0026)
    pods = Part("HIGH-thrusters")
    for a in THRUSTERS[:1]:
        m = thruster_matrix(a)
        pods.lathe([(0.0495, -0.020), (0.050, 0.007), (0.0475, 0.0105), (0.038, 0.0165)], 48, "Brass", m)
        pods.lathe([(0.0355, 0.0), (0.0355, 0.045), (0.0385, 0.049), (0.0405, 0.052), (0.0405, 0.063), (0.0385, 0.0665), (0.0345, 0.0665),
                    (0.0325, 0.0645), (0.029, 0.050)], 48, "Steel", m, cap=False, tint=0.7)
        pods.lathe([(0.0300, 0.046), (0.0300, 0.0522)], 48, "Cyan", m)
        for k in range(8):
            t = tau * k / 8
            spin = m @ Matrix.Rotation(t, 4, "Z")
            pods.loft([[spin @ Vector((x, y, z)) for x, y in ((0.030, -0.004), (0.0385, -0.004), (0.0385, 0.004), (0.030, 0.004))] for z in (0.012, 0.046)], "Brass")
    fittings = Part("HIGH-fittings")
    fittings.ring([(0.112, -0.004), (0.112, 0.006), (0.110, 0.008), (0.101, 0.0105), (0.099, 0.013), (0.0945, 0.028), (0.092, 0.031), (0.086, 0.0355),
                   (0.084, 0.0365), (0.068, 0.0365), (0.0655, 0.036), (0.0625, 0.033), (0.062, 0.030), (0.062, -0.004)], 128, "Brass")
    for k in range(8):
        a = tau * k / 8 + math.pi / 8
        fittings.slab([(0.092, 0.004), (0.092, 0.024), (0.100, 0.022), (0.1105, 0.010), (0.1105, 0.004)], a, 0, 0.018, "Brass", bevel=0.0012, tint=1.2)
        fittings.rivet(Vector((0.075 * math.cos(a), 0.075 * math.sin(a), 0.0366)), Vector((0, 0, 1)), 0.0024)
    x, y, r = PAD
    at = Matrix.Translation((x, y, 0))
    fittings.lathe([(r, -0.004), (r, 0.0035), (r - 0.0015, 0.005), (r - 0.007, 0.008), (r - 0.012, 0.0083), (r - 0.0135, 0.0070)], 96, "Steel", at, tint=0.8)

    def glyph(p0, p1, w=0.0022):
        d = (p1 - p0).normalized()
        n = Vector((-d.y, d.x, 0)) * w / 2
        fittings.loft([[p + n, p - n, p - n + Vector((0, 0, 0.0022)), p + n + Vector((0, 0, 0.0022))] for p in (p0, p1)], "Cyan")
    base = Vector((x, y, 0.0060))
    for rr in (0.034, 0.053):
        fittings.ring([(rr - 0.0011, 0.0060), (rr + 0.0011, 0.0060), (rr + 0.0011, 0.0082), (rr - 0.0011, 0.0082)], 64, "Cyan", at)

    def polar(rad, deg):
        return base + Vector((rad * math.cos(math.radians(deg)), rad * math.sin(math.radians(deg)), 0))
    for k in range(8):
        d = 45 * k + 90
        glyph(polar(0.034, d), polar(0.053, d))
        glyph(polar(0.053, d - 14), polar(0.070, d))
        glyph(polar(0.070, d), polar(0.053, d + 14))
        glyph(polar(0.058, d + 22.5 - 9), polar(0.058, d + 22.5 + 9), 0.003)
    spike(fittings, 0.0002)
    halo = Part("HIGH-halo")
    for z, big, small in HALOS:
        halo.ring([(big + small * math.cos(t), z + small * math.sin(t)) for t in (math.pi * k / 6 for k in range(12))], 96, "Cyan")
    return [p.finish(col, spin=SPIN.get(p.name.split("-")[1], ())) for p in (core, plates, clamps, pods, fittings, halo)]


def audit(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    r = {"tris": sum(len(f.verts) - 2 for f in bm.faces), "open": sum(len(e.link_faces) == 1 for e in bm.edges),
         "nonmanifold": sum(len(e.link_faces) > 2 for e in bm.edges)}
    bm.free()
    return r


def studio(res=1024):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("studio")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.79, 0.81, 0.84, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sc.world = world
    for rot, power in (((40, 0, -35), 3.0), ((60, 0, 120), 1.2), ((160, 0, 0), 0.6)):
        lamp = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        lamp.data.energy, lamp.data.angle = power, 0.3
        lamp.rotation_euler = [math.radians(v) for v in rot]
        sc.collection.objects.link(lamp)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def aim(cam, elev, azim=-90, dist=5.0, target=(0, 0, -0.17), lens=165):
    e, a = math.radians(elev), math.radians(azim)
    d = Vector((math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)))
    cam.location = Vector(target) + d * dist
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens


def save_and_preview(name, build_low, build_high, views):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PARTS.mkdir(parents=True, exist_ok=True)
    RENDERS.mkdir(parents=True, exist_ok=True)
    sc = bpy.context.scene
    cols = {}
    for kind, build in (("LOW", build_low), ("HIGH", build_high)):
        col = cols[kind] = bpy.data.collections.new(kind)
        sc.collection.children.link(col)
        obs = build(col)
        for ob in obs:
            print("AUDIT", ob.name, audit(ob), "x", len(ob["spin"]))
        extra = cols[kind + "_COPIES"] = bpy.data.collections.new(kind + "_COPIES")
        sc.collection.children.link(extra)
        add_copies(obs, extra)
    bpy.ops.wm.save_as_mainfile(filepath=str(PARTS / f"{name}.blend"))
    cam = studio()
    for show, elev, view in views:
        for key, col in cols.items():
            col.hide_render = not key.startswith(show)
        aim(cam, elev)
        sc.render.filepath = str(RENDERS / f"{name}_{show.lower()}_{view}.png")
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    save_and_preview("base", build_low, build_high,
                     (("HIGH", 27, "concept"), ("LOW", 27, "concept"), ("HIGH", 45, "game"), ("HIGH", -25, "under")))
