"""Gorgon v3: repair the Tripo meshes against the concepts and give them bakeable materials and detail.

sanctuary: the best quadrant of the Tripo plinth is repeated four times. Drum, dome and spire are rebuilt as one of eight bays,
           because Tripo dropped the spire cone, the glazing and part of a wall.
cannon:    Tripo mesh kept as is, split by component into materials; barrel raised six degrees, muzzle forward (-Y).
launcher, rider: Tripo meshes, reduced for the game and baked from the full version.
foundry:   broken right tank replaced by a mirrored left one, rear gable closed, stray triangle removed.
Run: blender -b --factory-startup --python-exit-code 1 --python tools/build_v3_tripo.py -- support|combat|cargo
"""
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_v3_base as base  # noqa: E402
from build_v3_base import MATS, Part  # noqa: E402
from build_v3_modules import bar, box, crane, crates, panels  # noqa: E402

SOURCE = base.ROOT / "parts" / "v3-tripo"
SANCTUARY_XF = Matrix.Scale(0.44, 4)
CANNON_XF = Matrix.Translation((0, 0, 0.026)) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Scale(0.50, 4) @ Matrix.Translation((-0.187, 0, 0))
UP = Vector((0, 0, 1))
FRONT = math.radians(270)
BAY = math.radians(22.5)                      # half a bay


def load(name):
    """Tripo GLB as a welded bmesh in its own units, plus its connected components (largest first)."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE / f"{name}_p1.glb"))
    bm = bmesh.new()
    for ob in set(bpy.data.objects) - before:
        if ob.type == "MESH":
            me = ob.data.copy()
            me.transform(ob.matrix_world)
            bm.from_mesh(me)
        bpy.data.objects.remove(ob)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    lay = bm.faces.layers.int.new("comp")          # before any face is referenced: adding a layer invalidates them
    seen, comps = set(), []
    for v in bm.verts:
        if v in seen:
            continue
        seen.add(v)
        stack, faces = [v], set()
        while stack:
            for f in stack.pop().link_faces:
                faces.add(f)
                for w in f.verts:
                    if w not in seen:
                        seen.add(w)
                        stack.append(w)
        comps.append(list(faces))
    comps.sort(key=len, reverse=True)
    for i, c in enumerate(comps):
        for f in c:
            f[lay] = i
    return bm, comps


SKY = [Vector(d).normalized() for d in ((0, 0, 1), (1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1), (1, 1, 1), (-1, 1, 1), (1, -1, 1), (-1, -1, 1),
                                       (1, 0, .2), (-1, 0, .2), (0, 1, .2), (0, -1, .2), (1, 1, .2), (-1, 1, .2), (1, -1, .2), (-1, -1, .2))]


def orient(bm, name):
    """Tripo winding is unreliable and the game culls back faces: turn every patch towards the side that sees the sky.

    Sheets visible from both sides also get a reversed copy, set back slightly.
    """
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    tree = BVHTree.FromBMesh(bm)

    def sky(c, n):
        return sum(1 for d in SKY if n.dot(d) > 0.05 and not tree.ray_cast(c + n * 2e-4, d)[0]) / len(SKY)
    lit = {f: (sky(f.calc_center_median(), f.normal), sky(f.calc_center_median(), -f.normal)) for f in bm.faces}
    seen, turned, doubled = set(), 0, []
    for seed in list(bm.faces):
        if seed in seen:
            continue
        seen.add(seed)
        patch, stack = [], [seed]
        while stack:
            f = stack.pop()
            patch.append(f)
            for e in f.edges:
                if len(e.link_faces) == 2 and e.is_contiguous:
                    for g in e.link_faces:
                        if g not in seen:
                            seen.add(g)
                            stack.append(g)
        vote = sum((lit[f][0] - lit[f][1]) * f.calc_area() for f in patch)
        if vote < 0:
            turned += len(patch)
            bmesh.ops.reverse_faces(bm, faces=patch)
        doubled += [f for f in patch if lit[f][0 if vote < 0 else 1] > 0.12]
    bm.normal_update()
    if doubled:
        size = max((v.co.length for v in bm.verts))
        new = [g for g in bmesh.ops.duplicate(bm, geom=doubled)["geom"] if isinstance(g, bmesh.types.BMFace)]
        bmesh.ops.reverse_faces(bm, faces=new)
        bm.normal_update()
        for v in {v for f in new for v in f.verts}:
            v.co += v.normal * size * 0.0015
    print("ORIENT", name, "turned", turned, "doubled", len(doubled), "of", len(seen))


def take(part, faces, mat_of):
    """Copy faces into a Part, keeping the source winding."""
    vmap = {}
    for f in faces:
        vs = [vmap.get(v) or vmap.setdefault(v, part.bm.verts.new(v.co)) for v in f.verts]
        mat, tint = mat_of(f)
        part.face(vs, mat, tint)[part.sheet] = 1


def ray(a):
    return Vector((math.cos(a), math.sin(a), 0))


def wedge(part, profile, n, mat, a0=FRONT - BAY, a1=FRONT + BAY, tint=1.0):
    """Sector of a surface of revolution; profile runs upwards, faces look outwards."""
    rows = [[part.bm.verts.new(ray(a0 + (a1 - a0) * i / n) * r + UP * z) for i in range(n + 1)] for r, z in profile]
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            part.face((a[i], a[i + 1], b[i + 1], b[i]), mat, tint)[part.sheet] = 1


class Frame:
    """Local plane on a wall: u to the side, v up, n outwards."""

    def __init__(self, o, n, v=UP):
        self.o, self.n = o, n.normalized()
        self.u = v.cross(self.n).normalized()
        self.v = self.n.cross(self.u)

    def __call__(self, u, v, d=0.0):
        return self.o + self.u * u + self.v * v + self.n * d


def arch(w, h, down=0.0):
    """Pointed arch outline, base at v=-down."""
    spring = h - w * 0.8
    pts = [(-w / 2, -down), (w / 2, -down), (w / 2, spring)]
    pts += [(w / 2 * (1 - k / 4) ** 0.75, spring + (h - spring) * math.sin(k / 4 * math.pi / 2)) for k in (1, 2, 3)]
    return pts + [(0, h)] + [(-u, v) for u, v in pts[:1:-1]]


def lancet(part, at, w, h, glass="Glass", frame="Bronze", rim=0.004, proud=0.005, mullion=True, tint=1.0):
    outer, inner = arch(w + 2 * rim, h + rim * 1.5, rim), arch(w, h)
    part.loft([[at(u, v, d) for u, v in ol] for ol, d in ((outer, -0.004), (outer, proud), (inner, proud), (inner, -0.004))], frame, wrap=True, tint=tint)
    part.loft([[at(u, v, d) for u, v in inner] for d in (-0.004, proud * 0.25)], glass)
    if mullion:
        bar(part, at(0, 0, proud * 0.4), at(0, h * 0.97, proud * 0.4), rim * 0.7, frame, tint=tint)


# ---------------------------------------------------------------- sanctuary
DOME = [(0.268, 0.478), (0.248, 0.492), (0.205, 0.506), (0.150, 0.517), (0.108, 0.524)]
WALL = [(0.240, 0.0), (0.240, 0.325), (0.262, 0.345), (0.278, 0.352), (0.278, 0.366), (0.268, 0.370), (0.268, 0.455), (0.284, 0.462), (0.284, 0.474), (0.268, 0.478)]
FOOT = [(0.108, 0.524), (0.104, 0.536), (0.084, 0.540), (0.080, 0.556), (0.064, 0.558)]
LANTERN = [(0.064, 0.558), (0.064, 0.690), (0.074, 0.696), (0.074, 0.706), (0.063, 0.710)]
CONE = [(0.063, 0.710), (0.013, 0.915)]
FINIAL = [(0.013, 0.915), (0.020, 0.922), (0.020, 0.930), (0.009, 0.936), (0.013, 0.948), (0.006, 0.958), (0.0012, 1.010)]


def corner(r, z, a=FRONT - BAY):
    return ray(a) * r + UP * z


def pinnacle(part, foot, w, body, tip, mat, a=FRONT - BAY):
    m = Matrix.Translation(foot) @ Matrix.Rotation(a, 4, "Z")
    box(part, m, (w, w, body), mat)
    part.lathe([(w * 0.86, body - 0.001), (w * 0.86, body + w * 0.25), (w * 0.10, body + tip)], 4, mat, m, phase=math.pi / 4)


def bay(detail):
    p = Part("HIGH-bay" if detail else "LOW-bay")
    n = 6 if detail else 3
    wedge(p, WALL[:2], n, "Stone")
    wedge(p, WALL[1:], n, "Bronze", tint=1.1)
    # aisle behind the plinth: closes gaps in the Tripo walls and roofs
    wedge(p, [(0.356, 0.0), (0.356, 0.104)], n, "Stone")
    wedge(p, [(0.356, 0.104), (0.238, 0.150)], n, "Slate")
    wedge(p, [(r - 0.003, z - 0.002) for r, z in DOME] if detail else DOME, n, "Glass" if detail else "Bronze")
    wedge(p, FOOT, n, "Bronze", tint=0.9)
    wedge(p, LANTERN, 1, "Bronze")
    wedge(p, [(r - 0.003 * (z < 0.9), z) for r, z in CONE] if detail else CONE, 1, "Glass" if detail else "Bronze")
    wedge(p, FINIAL, 2 if detail else 1, "Bronze", tint=1.5)
    # corner members shared by both meshes: they make the silhouette
    box(p, Matrix.Translation(corner(0.274, 0.340)) @ Matrix.Rotation(FRONT - BAY, 4, "Z"), (0.030, 0.024, 0.142), "Bronze", 0.002 if detail else 0, 1.35)
    pinnacle(p, corner(0.274, 0.478), 0.013, 0.022, 0.066, "Bronze")
    pinnacle(p, corner(0.064, 0.536), 0.018, 0.180, 0.056, "Bronze")
    pinnacle(p, corner(0.122, 0.508), 0.018, 0.104, 0.062, "Bronze")
    bar(p, corner(0.118, 0.596), corner(0.066, 0.640), 0.012, "Bronze")
    bar(p, corner(0.064, 0.706), corner(0.0135, 0.916), 0.0065, "Bronze", tint=1.2)
    if not detail:
        return p
    for k in range(6):                          # clerestory
        a = FRONT + BAY * 0.86 * (k - 2.5) / 3
        lancet(p, Frame(ray(a) * 0.2675 + UP * 0.378, ray(a)), 0.0215, 0.068, rim=0.0032, mullion=False, tint=1.4)
    for z in (0.3735, 0.4515):
        wedge(p, [(0.268, z - 0.003), (0.2725, z - 0.002), (0.2725, z + 0.002), (0.268, z + 0.003)], n, "Bronze", tint=1.7)
    for k in range(-2, 3):                      # dome glazing bars
        a = FRONT + BAY * k * 0.4
        for (r0, z0), (r1, z1) in zip(DOME, DOME[1:]):
            bar(p, ray(a) * r0 + UP * z0, ray(a) * r1 + UP * z1, 0.0072, "Bronze", tint=1.7)
    for (r, z) in DOME[1:4]:
        for i in range(n):
            a, b = (FRONT - BAY + 2 * BAY * j / n for j in (i, i + 1))
            bar(p, ray(a) * r + UP * z, ray(b) * r + UP * z, 0.0072, "Bronze", tint=1.7)
    for (r0, z0), (r1, z1) in zip(DOME, DOME[1:]):
        bar(p, corner(r0, z0 + 0.001), corner(r1, z1 + 0.001), 0.018, "Bronze", tint=1.3)
    flat = math.cos(BAY)
    lancet(p, Frame(ray(FRONT) * 0.064 * flat + UP * 0.574, ray(FRONT)), 0.026, 0.104, rim=0.004, tint=1.3)
    for h in (0.03, 0.06):
        bar(p, ray(FRONT) * (0.064 * flat + 0.002) + UP * (0.574 + h) + Vector((-0.013, 0, 0)), ray(FRONT) * (0.064 * flat + 0.002) + UP * (0.574 + h) + Vector((0.013, 0, 0)), 0.0026, "Bronze", tint=1.3)
    (r0, z0), (r1, z1) = CONE
    for t in (0.22, 0.44, 0.64, 0.82):
        r, z = r0 + (r1 - r0) * t, z0 + (z1 - z0) * t
        bar(p, corner(r, z), corner(r, z, FRONT + BAY), 0.0042, "Bronze", tint=1.3)
    bar(p, ray(FRONT) * r0 * flat + UP * z0, ray(FRONT) * r1 * flat + UP * z1, 0.0036, "Bronze", tint=1.3)
    for a in (-9, 9):                           # two storeys of windows behind the buttresses
        b = FRONT + math.radians(a)
        for z in (0.165, 0.245):
            lancet(p, Frame(ray(b) * 0.2385 + UP * z, ray(b)), 0.030, 0.056, "GlassDim", "Stone", rim=0.005, tint=0.8)
    wedge(p, [(0.240, 0.231), (0.2455, 0.233), (0.2455, 0.238), (0.240, 0.240)], n, "Brass", tint=0.9)
    return p


def plinth(detail):
    """Quadrant of the Tripo plinth, turned so that its centre faces -Y."""
    p = Part("HIGH-plinth" if detail else "LOW-plinth")
    bm, comps = load("sanctuary")
    drop = [f for c in comps for f in c if max(v.co.z for g in c for v in g.verts) > 0.525 or min(v.co.z for g in c for v in g.verts) > 0.33]
    bmesh.ops.delete(bm, geom=drop, context="FACES")
    bm.transform(Matrix.Rotation(math.pi / 4, 4, "Z"))
    # cap plane and the two diagonal cuts
    for no, co in ((UP, UP * 0.322), (ray(FRONT + 3 * math.pi / 4), Vector()), (ray(FRONT - 3 * math.pi / 4), Vector())):
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no, clear_outer=True)
    # the drum wall is rebuilt in bay()
    core = [f for f in bm.faces if all(v.co.xy.length < 0.250 for v in f.verts)]
    bmesh.ops.delete(bm, geom=core, context="FACES")
    # judge visibility with the rebuilt core and the neighbouring quadrants in place
    orient_plinth(bm)

    def paint(f):
        c, n = f.calc_center_median(), f.normal
        r = c.xy.length
        if c.z < 0.020:
            return "Bronze", 1.0
        if r > 0.335 and c.z > 0.168 and abs(n.z) < 0.6 and f.calc_area() < 0.0016:
            return "Brass", 0.95
        if n.z > 0.30:
            return ("Brass", 1.0) if r > 0.362 or f.calc_area() < 0.00025 else ("Slate", 1.0)
        return "Stone", 1.0
    take(p, bm.faces, paint)
    if detail:
        tree = BVHTree.FromBMesh(bm)
        for a in (-17.0, -12.5, -8.0, 8.0, 12.5, 17.0):
            b = FRONT + math.radians(a)
            hit = tree.ray_cast(ray(b) * 0.6 + UP * 0.070, -ray(b), 0.4)
            if hit[0] and hit[1].normalized().dot(ray(b)) > 0.85:
                q = Vector((hit[1].x, hit[1].y, 0))
                lancet(p, Frame(Vector((hit[0].x, hit[0].y, 0.036)), q), 0.0165, 0.056, "GlassDim", "Stone", rim=0.004, mullion=False, tint=0.8)
    bm.free()
    return p


def orient_plinth(bm):
    """orient() on the quadrant while its three neighbours and the rebuilt drum block the view."""
    keep = bm.faces.layers.int.new("keep")
    for f in bm.faces:
        f[keep] = 1
    own = bm.faces[:]
    for k in (1, 2, 3):
        new = bmesh.ops.duplicate(bm, geom=own)["geom"]
        bmesh.ops.rotate(bm, verts=[g for g in new if isinstance(g, bmesh.types.BMVert)], cent=(0, 0, 0), matrix=Matrix.Rotation(k * math.pi / 2, 3, "Z"))
        for f in new:
            if isinstance(f, bmesh.types.BMFace):
                f[keep] = 0
    drum = Part("tmp")
    drum.lathe([(0.352, 0.0), (0.352, 0.104), (0.240, 0.150), (0.240, 0.325), (0.278, 0.352), (0.278, 0.460), (0.1, 0.52)], 48, "Stone")
    me = bpy.data.meshes.new("tmp")
    drum.bm.to_mesh(me)
    drum.bm.free()
    bm.from_mesh(me)                             # joins with keep = 0
    orient(bm, "plinth")
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not f[keep]], context="FACES")


def door(detail):
    """Portal under each gable (four copies on the diagonals)."""
    p = Part("HIGH-door" if detail else "LOW-door")
    a = FRONT - math.pi / 4
    at = Frame(ray(a) * 0.372 + UP * 0.004, ray(a))
    if not detail:
        p.loft([[at(u, v, d) for u, v in arch(0.104, 0.236)] for d in (-0.045, 0.008)], "Brass")
        return p
    lancet(p, at, 0.088, 0.225, "Slate", "Brass", rim=0.008, proud=0.008, tint=1.05)
    for s in (-1, 1):
        for v in (0.018, 0.066, 0.114):
            p.loft([[at(s * 0.0225 + x, v + y, d) for x, y in ((-0.014, 0), (0.014, 0), (0.014, 0.038), (-0.014, 0.038))] for d in (0.001, 0.0045)], "Bronze", tint=1.5)
    p.loft([[at(0.014 * math.cos(t), 0.176 + 0.014 * math.sin(t), d) for t in (k * math.pi / 6 for k in range(12))] for d in (0.001, 0.0055)], "Brass")
    return p


WING = [(0.330, 0.715), (0.336, 0.560), (0.366, 0.520), (0.366, 0.425), (0.328, 0.385), (0.322, 0.270), (0.404, 0.400), (0.410, 0.470), (0.356, 0.705)]


def wing(detail):
    p = Part("HIGH-wing" if detail else "LOW-wing")
    p.slab(WING, 0.0, 0, 0.046, "Steel", 0.004 if detail else 0, 0.8)
    box(p, Matrix.Translation((0.318, 0, 0.402)), (0.110, 0.030, 0.034), "Bronze", 0.003 if detail else 0, 1.2)
    if detail:
        for s in (-1, 1):
            for quad in ([(0.341, 0.578), (0.362, 0.568), (0.355, 0.650), (0.340, 0.660)], [(0.374, 0.420), (0.398, 0.420), (0.400, 0.466), (0.374, 0.480)]):
                cr, cz = (sum(q[i] for q in quad) / 4 for i in (0, 1))
                for grow, d, mat in ((1.18, 0.0245, "Dark"), (1.0, 0.0255, "Glass")):
                    p.loft([[Vector((cr + (r - cr) * grow, s * y, cz + (z - cz) * grow)) for r, z in quad] for y in (0.018, d)], mat)
                lo, hi = min(q[1] for q in quad), max(q[1] for q in quad)
                for k in range(1, 6):
                    z = lo + (hi - lo) * k / 6
                    bar(p, Vector((cr - 0.013, s * 0.0255, z)), Vector((cr + 0.013, s * 0.0255, z)), 0.0026, "Dark")
    return p


# ---------------------------------------------------------------- cannon
SHELL, BREECH, CRYSTAL, TURRET, BELLOWS = 2, 1, 24, 0, 3
TANKS = (5, 6, 7, 8)
MOUNTS = (38, 39, 40, 41, 43, 44, 52, 55)
FIXED = {TURRET, BELLOWS, *TANKS, 11, 12, 13, 14, 22, 23, 25, 28, 30, 31, 32, 33, 34, 35, 36, 37, *MOUNTS}
RAISE = Matrix.Translation((0.187, 0, 0.240)) @ Matrix.Rotation(math.radians(6), 4, "Y") @ Matrix.Translation((-0.187, 0, -0.240))


def cannon(detail):
    p = Part("HIGH-cannon" if detail else "LOW-cannon")
    bm, comps = load("cannon")
    orient(bm, "cannon")
    lay = bm.faces.layers.int["comp"]
    comps = [[] for _ in comps]
    for f in bm.faces:
        comps[f[lay]].append(f)
    index = {f: i for i, c in enumerate(comps) for f in c}
    tree = BVHTree.FromBMesh(bm)
    if detail:                                  # painted bands: cut the shell so the strips have clean borders
        for x in (-0.165, -0.150, 0.045, 0.062):
            geom = [g for g in bm.faces if g[lay] == SHELL]
            geom += list({e for f in geom for e in f.edges}) + list({v for f in geom for v in f.verts})
            bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(x, 0, 0), plane_no=(1, 0, 0))
        index = {f: f[lay] for f in bm.faces}

    def paint(f):
        i, c, n = index[f], f.calc_center_median(), f.normal
        if i == CRYSTAL:
            return "Crystal", 1.0
        if i in MOUNTS or i in (11, 12):
            return "Brass", 1.0
        if i == SHELL:
            inward = n.dot(Vector((0, c.y, c.z - 0.31))) < 0
            if inward:
                return "Dark", 1.4
            if -0.165 < c.x < -0.150 or 0.045 < c.x < 0.062:
                return "Dark", 1.7
            return "SteelLight", 1.0
        if i in (4, 9):
            return "Steel", 0.8
        if i in TANKS:
            return "Steel", 1.1
        return "Dark", 1.7 if i in (TURRET, BREECH) else 1.3
    take(p, bm.faces, paint)
    extra = []
    if detail:
        def slit(x, zs, s, w, h, lean):
            """Glowing slot where the side of the barrel or breech faces outwards most, within the height range zs."""
            hits = [tree.ray_cast(Vector((x, s * 0.4, zs[0] + (zs[1] - zs[0]) * k / 24)), Vector((0, -s, 0)), 0.5) for k in range(25)]
            hits = [q for q in hits if q[0]]
            if not hits:
                raise SystemExit(f"no surface for slit at {x}, {zs}")
            best = max(abs(q[1].y) for q in hits)
            hits = [q for q in hits if abs(q[1].y) > best - 0.08]
            hit = hits[len(hits) // 2]
            nrm = hit[1] if hit[1].y * s > 0 else -hit[1]
            at = Frame(hit[0], nrm)
            lean *= at.u.x                      # keep both sides leaning the same way along the barrel
            quad = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2 + lean, h / 2), (-w / 2 + lean, h / 2)]
            for g, d, mat in ((1.35, 0.0015, "Dark"), (1.0, 0.0024, "Cyan")):
                extra.append(([[at(u * g, v * g, q) for u, v in quad] for q in (-0.003, d)], mat))
        for s in (-1, 1):
            for k in range(3):
                slit(-0.335 + 0.030 * k, (0.315, 0.400), s, 0.010, 0.022, 0.010)
                slit(-0.335 + 0.030 * k, (0.200, 0.280), s, 0.010, 0.012, 0.006)
            slit(0.245, (0.300, 0.312), s, 0.030, 0.007, 0)
            slit(0.385, (0.300, 0.312), s, 0.026, 0.007, 0)
    # raise everything that is not bolted to the turret
    order = [index[f] for f in bm.faces]
    p.bm.faces.ensure_lookup_table()
    moving = {v for k, i in enumerate(order) if i not in FIXED for v in p.bm.faces[k].verts}
    for rings, mat in extra:
        start = len(p.bm.verts)
        p.loft(rings, mat)
        p.bm.verts.ensure_lookup_table()
        moving.update(p.bm.verts[start:])
    for v in moving:
        v.co = RAISE @ v.co
    if detail:                                  # lit gauges on the four capacitors
        for i in TANKS:
            pts = [v.co for f in comps_faces(p, order, i) for v in f.verts]
            lo, hi = min(pts, key=lambda q: q.z), max(pts, key=lambda q: q.z)
            axis = (Vector((hi.x - lo.x, 0, hi.z - lo.z))).normalized()
            mid = sum(pts, Vector()) / len(pts)
            s = 1 if mid.y > 0 else -1
            hit = BVHTree.FromBMesh(p.bm).ray_cast(Vector((mid.x, s * 0.3, mid.z)), Vector((0, -s, 0)), 0.3)
            if hit[0]:
                a, b = hit[0] - axis * 0.026, hit[0] + axis * 0.026
                bar(p, a, b, 0.0075, "Cyan", 6)
    bm.free()
    if not detail:
        cull(p, "cannon")
    return p


def comps_faces(part, order, i):
    part.bm.faces.ensure_lookup_table()
    return [part.bm.faces[k] for k, j in enumerate(order) if j == i]


def cull(part, name):
    """Drop faces that nothing above the horizon can see: the game camera never goes lower."""
    bm = part.bm
    bm.normal_update()
    tree = BVHTree.FromBMesh(bm)
    dirs = [Vector((math.cos(a), math.sin(a), h)).normalized() for h in (0.02, 0.35, 1.0, 2.5) for a in (k * math.pi / 8 for k in range(16))] + [UP]

    def seen(f):
        c = f.calc_center_median()
        pts = [c] + [c.lerp(v.co, t) for v in f.verts for t in (0.5, 0.92)]
        return any(f.normal.dot(d) > 0.01 and not tree.ray_cast(q + f.normal * 2e-4, d)[0] for q in pts for d in dirs)
    gone = [f for f in bm.faces if not seen(f)]
    print("CULL", name, len(gone), "of", len(bm.faces))
    bmesh.ops.delete(bm, geom=gone, context="FACES")


def simplify(part, tris):
    """Edge-collapse to a triangle budget; the full mesh stays in HIGH and is baked back."""
    bmesh.ops.triangulate(part.bm, faces=part.bm.faces)
    me = bpy.data.meshes.new("tmp")
    part.bm.to_mesh(me)
    ob = bpy.data.objects.new("tmp", me)
    bpy.context.scene.collection.objects.link(ob)
    ob.modifiers.new("d", "DECIMATE").ratio = min(1.0, tris / len(me.polygons))
    out = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    print("SIMPLIFY", part.name, len(me.polygons), "->", len(out.polygons))
    part.bm.clear()
    part.bm.from_mesh(out)
    part.tint = part.bm.faces.layers.float["tint"]
    part.sheet = part.bm.faces.layers.int["sheet"]
    for f in part.bm.faces:
        f[part.sheet] = 1
    bpy.data.objects.remove(ob)


def span(faces):
    pts = [v.co for f in faces for v in f.verts]
    return Vector(map(min, zip(*pts))), Vector(map(max, zip(*pts)))


# ---------------------------------------------------------------- foundry
FOUNDRY_XF = Matrix.Rotation(math.radians(32), 4, "Z") @ Matrix.Scale(0.355, 4) @ Matrix.Translation((0.066, -0.045, 0))
MIRROR_X = -0.1295                                   # x -> MIRROR_X - x swaps the two sides
LEFT_TANK = {3, 27, 29, 38, 40, 70, 75, 76, 77, 78, 79, 80, 81, 20, 74}
BAD_FOUNDRY = {120, 2, 41, 46, 49, 69, 88, 89, 90, 91, 92, 93, 97, 98, 99, 103, 9, 54}      # stray triangle; oversized right tank with a stretched pipe
FOUNDRY_IRON = {4, 5, 12, 13, 14, 15, 16, 28, 30, 31, 33, 36, 37, 43, 48, 50, 55, 56, 58, 59, 60, 70, 76, 77, 78, 102, 104, 105, *range(106, 117), 119}
CHIMNEYS = ((0, -0.070, -0.0515, 0.050), (1, -0.070, 0.1735, 0.055))


def foundry(detail):
    p = Part("HIGH-foundry" if detail else "LOW-foundry")
    bm, _ = load("foundry")
    lay = bm.faces.layers.int["comp"]
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[lay] in BAD_FOUNDRY], context="FACES")
    new = bmesh.ops.duplicate(bm, geom=[f for f in bm.faces if f[lay] in LEFT_TANK])["geom"]
    for v in new:
        if isinstance(v, bmesh.types.BMVert):
            v.co.x = MIRROR_X - v.co.x
    bmesh.ops.reverse_faces(bm, faces=[f for f in new if isinstance(f, bmesh.types.BMFace)])
    orient(bm, "foundry")

    def paint(f):
        i, c, n = f[lay], f.calc_center_median(), f.normal
        if i in (32, 118, 117):
            return "Fire", 1.0
        if i == 17:
            return "Cyan", 1.0
        if i == 16 and n.dot(Vector((-0.066 - c.x, 0, 0.15 - c.z)).normalized()) > 0.6:
            return "Fire", 1.0
        if i in (0, 1):
            return "Iron", 1.25
        if i == 3:
            return "Steel", 0.62
        if i == 5:
            return "Iron", 0.85 if n.z > 0.35 else 1.0
        if i in FOUNDRY_IRON:
            return "Iron", 1.15
        return "Brass", 1.0
    take(p, bm.faces, paint)
    # Tripo left the rear gable open
    wall = [(-0.254, 0.0), (0.122, 0.0), (0.122, 0.432), (-0.066, 0.535), (-0.254, 0.432)]
    p.loft([[Vector((x, y, z)) for x, z in wall] for y in (0.275, 0.200)], "Iron", tint=1.0)
    p.lathe([(0.080, 0.070), (0.080, 0.094)], 24 if detail else 12, "Molten", Matrix.Translation((-0.0655, -0.213, 0)))
    for i, x, y, r in CHIMNEYS:                       # brass hoops
        for z in (0.655, 0.800, 0.925):
            p.ring([(r - 0.004, z - 0.013), (r + 0.007, z - 0.013), (r + 0.007, z + 0.013), (r - 0.004, z + 0.013)], 24 if detail else 10, "Brass", Matrix.Translation((x, y, 0)))
    if not detail:
        cull(p, "foundry")
        bm.free()
        return p
    back = Vector((0, 1, 0))
    for x, z, w, h in ((-0.066, 0.130, 0.090, 0.260), (-0.180, 0.130, 0.055, 0.180), (0.048, 0.130, 0.055, 0.180)):
        lancet(p, Frame(Vector((x, 0.275, z)), back), w, h, "Fire", "Iron", rim=0.012, proud=0.010, tint=1.4)
        for t in (0.3, 0.6):
            bar(p, Vector((x - w / 2, 0.281, z + h * t)), Vector((x + w / 2, 0.281, z + h * t)), 0.007, "Iron")
    for z in (0.108, 0.418):
        box(p, Matrix.Translation((-0.066, 0.275, z)), (0.376, 0.012, 0.014), "Brass")
    for x in (-0.357, MIRROR_X + 0.357):              # riveted hoops on both pressure tanks
        for z in (0.105, 0.265):
            p.ring([(0.080, z - 0.009), (0.0865, z - 0.007), (0.0865, z + 0.007), (0.080, z + 0.009)], 32, "Brass", Matrix.Translation((x, 0.0715, 0)))
    for x in (0.0665, -0.1995):
        p.lathe([(0.0190, -0.001), (0.0190, 0.0012)], 20, "Dial", Matrix.Translation((x, -0.1670, 0.3425)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    for k in range(-3, 4):                            # louvre over the furnace
        x, top = -0.0685 + k * 0.0140, 0.505 - abs(k) * 0.019
        bar(p, Vector((x, -0.1845, 0.415)), Vector((x, -0.1845, top)), 0.0060, "Dark", tint=0.7)
    for s in (-1, 1):                                 # side walls: pilaster strips and a sill
        x = -0.066 + s * 0.1935
        for z in (0.110, 0.400):
            box(p, Matrix.Translation((x, 0.045, z)), (0.010, 0.330, 0.014), "Brass")
        for y in (-0.06, 0.18):
            box(p, Matrix.Translation((x, y, 0.110)), (0.010, 0.016, 0.290), "Iron", tint=1.5)
    bm.free()
    return p


# ---------------------------------------------------------------- missile launcher
LAUNCHERS = ((0.245, 0.045, 25.0), (-0.245, 0.045, -25.0))      # x, y, heading away from -Y in degrees
LAUNCH_AXIS = Vector((0, -0.906, 0.424)).normalized()


def launcher_matrix(x, y, turn):
    return Matrix.Translation((x, y, -0.002)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(0.115, 4)


def launcher(detail):
    p = Part("HIGH-launcher" if detail else "LOW-launcher")
    bm, _ = load("launcher")
    orient(bm, "launcher")
    lay = bm.faces.layers.int["comp"]

    def paint(f):
        i, c, n = f[lay], f.calc_center_median(), f.normal
        s, face = c.dot(LAUNCH_AXIS), n.dot(LAUNCH_AXIS)
        if i == 0:
            if face > 0.8 and s < 0.66:
                return "Dark", 1.0
            if face < -0.8:
                return "Dark", 1.6
            return ("Brass", 1.05) if s > 0.545 or s < 0.005 else ("Steel", 1.0)
        if 17 <= i <= 24:
            return "Dark", 2.4
        if i in (2, 4, 5, 11, 12, 27, 30, 31):
            return "Brass", 1.0
        if i in (25, 26, 28, 29):
            return "SteelLight", 0.9
        return "Dark", 1.9
    take(p, bm.faces, paint)
    if detail:
        across = LAUNCH_AXIS.cross(Vector((1, 0, 0))).normalized()
        for i in range(17, 25):                       # collar round every tube
            lo, hi = span([f for f in bm.faces if f[lay] == i])
            c = (lo + hi) / 2
            c += LAUNCH_AXIS * (0.640 - c.dot(LAUNCH_AXIS))
            m = Matrix.Translation(c) @ LAUNCH_AXIS.to_track_quat("Z", "Y").to_matrix().to_4x4()
            p.ring([(0.064, -0.01), (0.074, -0.01), (0.074, 0.012), (0.064, 0.012)], 20, "Steel", m, 0.8)
        tree = BVHTree.FromBMesh(bm)
        for sx in (-1, 1):                            # status light behind the front frame
            q = LAUNCH_AXIS * 0.515 + across * (0.62 if across.z > 0 else -0.62)
            hit = tree.ray_cast(Vector((sx, q.y, q.z)), Vector((-sx, 0, 0)))[0]
            if hit:
                bar(p, hit - across * 0.05, hit + across * 0.05, 0.030, "Cyan")
    else:
        cull(p, "launcher")
        simplify(p, 1500)
    bm.free()
    return p


# ---------------------------------------------------------------- dragon rider
RIDER_XF = Matrix.Translation((base.PAD[0], base.PAD[1], 0.004)) @ Matrix.Rotation(math.radians(-25), 4, "Z") @ Matrix.Scale(0.172, 4)


def rider(detail):
    p = Part("HIGH-rider" if detail else "LOW-rider")
    bm, _ = load("rider")
    orient(bm, "rider")
    lay = bm.faces.layers.int["comp"]

    def paint(f):
        i, c = f[lay], f.calc_center_median()
        if i in (9, 12):
            return "Red", 1.0
        if i == 3 or (i == 0 and abs(c.x) < 0.045 and -0.262 < c.y < -0.11 and 0.29 < c.z < 0.385 and f.normal.z < 0.93):
            return "Glass", 1.0
        if i in (4, 5):
            return "Steel", 0.60
        if i == 0:
            return ("Steel", 0.72) if c.z > 0.285 else ("Dark", 1.5)
        return "Dark", 1.7
    take(p, bm.faces, paint)
    if not detail:
        cull(p, "rider")
        simplify(p, 2400)
        bm.free()
        return p
    tree = BVHTree.FromBMesh(bm)

    def drop(x, y):
        return tree.ray_cast(Vector((x, y, 0.30)), Vector((0, 0, -1)))[0]

    def stroke(pts, w=0.013):
        for a, b in zip(pts, pts[1:]):
            a, b = Vector(a), Vector(b)
            d = (b - a).normalized()
            o = Vector((-d.y, d.x)) * w / 2
            quad = [drop(*q) for q in (a - d * w * 0.3 - o, b + d * w * 0.3 - o, b + d * w * 0.3 + o, a - d * w * 0.3 + o)]
            if all(quad):
                p.face([p.bm.verts.new(q + UP * 0.0025) for q in quad], "Cyan")[p.sheet] = 1
    for s in (-1, 1):
        cx, cy = s * 0.412, -0.075
        for r, n in ((0.060, 20), (0.044, 16)):
            stroke([(cx + r * math.cos(2 * math.pi * k / n), cy + r * math.sin(2 * math.pi * k / n)) for k in range(n + 1)], 0.010)
        stroke([(cx + 0.044 * math.cos(a), cy + 0.044 * math.sin(a)) for a in (math.pi / 2 + k * 2 * math.pi / 3 for k in range(4))], 0.009)
        for x, y in ((s * 0.365, 0.120), (s * 0.350, -0.270)):
            stroke([(x - 0.030, y - 0.030), (x + 0.030, y + 0.030), (x + 0.004, y + 0.034)])
            stroke([(x + 0.030, y + 0.030), (x + 0.034, y + 0.004)])
    for x, y in ((0.190, -0.140), (-0.086, 0.100)):   # the two sensor eyes Tripo fused into the hull
        hit = tree.ray_cast(Vector((x, y, 0.6)), Vector((0, 0, -1)))
        p.rivet(hit[0], hit[1], 0.013, "Red")
    bm.free()
    return p


CRANE_XF = Matrix.Translation((0.262, -0.045, 0)) @ Matrix.Rotation(math.radians(20), 4, "Z") @ Matrix.Translation((-0.258, 0, 0))
QUARTERS = [k * math.pi / 2 for k in range(4)]
FIRST, SECOND = (launcher_matrix(*v) for v in LAUNCHERS)
SWING = math.radians(LAUNCHERS[1][2] - LAUNCHERS[0][2])
MOVE = SECOND.translation - Matrix.Rotation(SWING, 3, "Z") @ FIRST.translation
BUILD = {                                            # builder, copies about Z, placement, shift per copy
    "support": [(bay, [k * math.pi / 4 for k in range(8)], SANCTUARY_XF, ()), (plinth, QUARTERS, SANCTUARY_XF, ()), (door, QUARTERS, SANCTUARY_XF, ()),
                (wing, [0, math.pi], SANCTUARY_XF, ()), (panels, [k * math.pi / 3 for k in range(6)], None, ())],
    "combat": [(cannon, (), CANNON_XF, ()), (launcher, [0, SWING], FIRST, (0, 0, 0, *MOVE)), (rider, (), RIDER_XF, ())],
    "cargo": [(foundry, (), FOUNDRY_XF, ()), (crane, (), CRANE_XF, ()), (crates, (), None, ())],
}

if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1]
    parts = BUILD[which]

    def make(detail):
        return lambda col: [f(detail).finish(col, spin=spin, xf=xf, shift=shift) for f, spin, xf, shift in parts]
    base.save_and_preview(which, make(False), make(True), (("HIGH", 27, "concept"), ("LOW", 27, "concept"), ("HIGH", 45, "game")))
