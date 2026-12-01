"""Build the upgraded 100% watertight manifold Oath Ring v02 Wonder in Blender 5.3.

Outputs (non-destructive, into target output directory):
  - oath-ring-v02.blend
  - TSOD_OathRing_v02.fbx  (triangulated, Civ VI scale=25, round-trip verified)
  - TSOD_OathRing_v02.glb  (GLTF/GLB preview asset)
  - civ6/TSOD_OathRingTile.fbx  (architectural ring mesh)
  - civ6/TSOD_OathRingMovie.fbx (central stepped dais + spring pool mesh)
  - audit.json             (polycounts, watertight bmesh audit per mesh, bbox)
  - views/{hero,front,side,top,closeup_banners_seats}.png

Run with Blender 5.3:
    D:\\Games\\Steam\\steamapps\\common\\Blender\\blender.exe --background --python tools/oath_ring_v02_model.py -- models/oath-ring/redesign-v02
"""

import argparse
import json
from math import atan2, cos, pi, radians, sin, sqrt
from pathlib import Path
from random import Random
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from oath_ring_v02_textures import TILES


ASSET = 'TSOD_OathRing'
FRONT = -pi / 2
R_COL = 5.18
R_BANNER = 4.88
R_CHAIR = 4.18


class MeshPart:
    """Procedural manifold mesh builder with 4x4 PBR atlas UV mapping."""

    def __init__(self):
        self.vertices = []
        self.faces = []
        self.uvs = []

    def points(self, coords):
        start = len(self.vertices)
        self.vertices.extend(coords)
        return list(range(start, len(self.vertices)))

    def face(self, indices, tile, uv=None, smooth=False, uv_sub=(0.03, 0.03, 0.97, 0.97)):
        if uv is None:
            uv = [(0, 0), (1, 0), (1, 1), (0, 1)] if len(indices) == 4 else [(0, 0), (1, 0), (0.5, 1)]
        idx = TILES.index(tile)
        u0, v0, u1, v1 = uv_sub
        du, dv = u1 - u0, v1 - v0
        col = idx % 4
        row = 3 - idx // 4
        self.faces.append((list(indices), smooth))
        self.uvs.append([((col + u0 + u * du) / 4.0, (row + v0 + v * dv) / 4.0) for u, v in uv])

    def cap(self, ring, tile, reverse=False, uv_sub=(0.03, 0.03, 0.97, 0.97)):
        coords = [self.vertices[i] for i in ring]
        center = tuple(sum(v[j] for v in coords) / len(coords) for j in range(3))
        mid, = self.points([center])
        n = len(ring)
        for i, v in enumerate(ring):
            nxt = ring[(i + 1) % n]
            a0 = 2 * pi * i / n
            a1 = 2 * pi * ((i + 1) % n) / n
            u_a = (0.5 + 0.45 * cos(a0), 0.5 + 0.45 * sin(a0))
            u_b = (0.5 + 0.45 * cos(a1), 0.5 + 0.45 * sin(a1))
            if reverse:
                self.face([mid, nxt, v], tile, [(0.5, 0.5), u_b, u_a], uv_sub=uv_sub)
            else:
                self.face([mid, v, nxt], tile, [(0.5, 0.5), u_a, u_b], uv_sub=uv_sub)

    def mesh_object(self, name, material, collection):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], [f for f, _ in self.faces])
        mesh.update()
        mesh.materials.append(material)
        uv_layer = mesh.uv_layers.new(name='UVMap')
        for polygon, (_, smooth), uvs in zip(mesh.polygons, self.faces, self.uvs):
            polygon.use_smooth = smooth
            for loop, uv in zip(polygon.loop_indices, uvs):
                uv_layer.data[loop].uv = uv
        # Recalculate consistent outward normals via bmesh (safe for all closed components)
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        collection.objects.link(obj)
        return obj


def frame(angle, radial):
    """Local tangent-radial-up coordinate frame at polar (angle, radial)."""
    ca, sa = cos(angle), sin(angle)

    def position(x, y, z):
        # At angle=+pi/2 (center-back +Y): +x is +X (right), +y is +Y (outward), +z is +Z (up)
        return ((radial + y) * ca + x * sa, (radial + y) * sa - x * ca, z)

    return position


def loft_closed(part, rings_xyz, tiles, cap_bot, cap_top, smooth=False, uv_sub=(0.03, 0.03, 0.97, 0.97)):
    """Loft a 100% closed watertight solid through equal-length 3D vertex rings."""
    rings = [part.points(r) for r in rings_xyz]
    n = len(rings[0])
    for low, high, tile in zip(rings, rings[1:], tiles):
        for i in range(n):
            j = (i + 1) % n
            u0, u1 = i / n, (i + 1) / n
            part.face(
                [low[i], low[j], high[j], high[i]],
                tile,
                [(u0, 0), (u1, 0), (u1, 1), (u0, 1)],
                smooth=smooth,
                uv_sub=uv_sub,
            )
    part.cap(rings[0], cap_bot, reverse=True, uv_sub=uv_sub)
    part.cap(rings[-1], cap_top, reverse=False, uv_sub=uv_sub)


def chamfer_box(part, pos, levels, tiles, corner=0.14, smooth=False, uv_sub=(0.03, 0.03, 0.97, 0.97)):
    """Watertight chamfered octagonal prism stack from (z, width, depth) levels."""
    rings_xyz = []
    for z, w, d in levels:
        a, b = w / 2.0, d / 2.0
        c = min(w, d) * corner
        pts2 = [
            (-a + c, -b), (a - c, -b), (a, -b + c), (a, b - c),
            (a - c, b), (-a + c, b), (-a, b - c), (-a, -b + c),
        ]
        rings_xyz.append([pos(x, y, z) for x, y in pts2])
    loft_closed(part, rings_xyz, tiles, tiles[0], tiles[-1], smooth=smooth, uv_sub=uv_sub)


def solid_box(part, pos, x0, x1, y0, y1, z0, z1, tile, top_tile=None, uv_sub=(0.03, 0.03, 0.97, 0.97)):
    """Watertight rectangular box in local coordinates."""
    t_top = top_tile or tile
    low = part.points([pos(x0, y0, z0), pos(x1, y0, z0), pos(x1, y1, z0), pos(x0, y1, z0)])
    high = part.points([pos(x0, y0, z1), pos(x1, y0, z1), pos(x1, y1, z1), pos(x0, y1, z1)])
    for i in range(4):
        j = (i + 1) % 4
        part.face([low[i], low[j], high[j], high[i]], tile, uv_sub=uv_sub)
    part.face([low[0], low[3], low[2], low[1]], tile, uv_sub=uv_sub)
    part.face([high[0], high[1], high[2], high[3]], t_top, uv_sub=uv_sub)


def rod(part, a, b, radius, tile, sides=8, smooth=True):
    """Watertight capped cylinder between 3D points a and b."""
    va, vb = Vector(a), Vector(b)
    axis = (vb - va).normalized()
    first = axis.cross(Vector((0, 0, 1)))
    if first.length < 0.01:
        first = axis.cross(Vector((0, 1, 0)))
    first = first.normalized()
    second = axis.cross(first)
    offsets = [radius * (first * cos(2 * pi * i / sides) + second * sin(2 * pi * i / sides)) for i in range(sides)]
    rings_xyz = [[tuple(va + v) for v in offsets], [tuple(vb + v) for v in offsets]]
    loft_closed(part, rings_xyz, [tile], tile, tile, smooth=smooth)


def revolve_ring(part, profile, segments, tiles, smooth_flags=None, uv_repeats=None, uv_subs=None):
    """100% seamless closed 360-degree torus ring with ZERO seam boundary edges."""
    n_p = len(profile)
    rings = []
    for i in range(segments):
        a = 2 * pi * i / segments
        ca, sa = cos(a), sin(a)
        rings.append(part.points([(r * ca, r * sa, z) for r, z in profile]))
    for i in range(segments):
        left = rings[i]
        right = rings[(i + 1) % segments]
        for j in range(n_p):
            k = (j + 1) % n_p
            tile = tiles[j]
            sm = smooth_flags[j] if smooth_flags else False
            sub = uv_subs[j] if uv_subs else (0.03, 0.03, 0.97, 0.97)
            rep = uv_repeats[j] if uv_repeats else 0
            if rep > 0:
                # Tile seamlessly along circumference
                u0 = (i * rep / segments) % 1.0
                u1 = ((i + 1) * rep / segments) % 1.0
                if u1 <= u0 + 1e-6:
                    u1 = 1.0
                uv = [(u0, 0.0), (u1, 0.0), (u1, 1.0), (u0, 1.0)]
            else:
                uv = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
            part.face([left[j], right[j], right[k], left[k]], tile, uv, smooth=sm, uv_sub=sub)


def swept_arc(part, profile, start, end, segments, tiles, cap_tile='stone_trim',
              smooth_flags=None, uv_repeats=None, uv_subs=None):
    """100% watertight swept circular arc with closed end caps."""
    n_p = len(profile)
    angles = [start + (end - start) * i / segments for i in range(segments + 1)]
    rings = [part.points([(r * cos(a), r * sin(a), z) for r, z in profile]) for a in angles]
    for i, (left, right) in enumerate(zip(rings, rings[1:])):
        for j in range(n_p):
            k = (j + 1) % n_p
            tile = tiles[j]
            sm = smooth_flags[j] if smooth_flags else False
            sub = uv_subs[j] if uv_subs else (0.03, 0.03, 0.97, 0.97)
            rep = uv_repeats[j] if uv_repeats else 0
            if rep > 0:
                t0 = (i * rep / segments) % 1.0
                t1 = ((i + 1) * rep / segments) % 1.0
                if t1 <= t0 + 1e-6:
                    t1 = 1.0
                uv = [(t0, 0.0), (t1, 0.0), (t1, 1.0), (t0, 1.0)]
            else:
                uv = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
            part.face([left[j], right[j], right[k], left[k]], tile, uv, smooth=sm, uv_sub=sub)
    part.cap(rings[0], cap_tile, reverse=False)
    part.cap(rings[-1], cap_tile, reverse=True)


def organic_blob(part, center, rx, ry, rz, tile, uv_sub, segs_u=8, segs_v=5, rng=None, jitter=0.14):
    """Watertight bumpy organic 3D foliage/moss ellipsoid cushion (zero open planes!)."""
    cx, cy, cz = center
    bot_v, = part.points([(cx, cy, cz - rz)])
    top_v, = part.points([(cx, cy, cz + rz)])
    rings = []
    for iv in range(1, segs_v):
        phi = -pi / 2 + pi * iv / segs_v
        cphi, sphi = cos(phi), sin(phi)
        pts = []
        for iu in range(segs_u):
            th = 2 * pi * iu / segs_u
            j = 1.0 + (rng.uniform(-jitter, jitter) if rng else 0.0)
            pts.append((cx + rx * cphi * cos(th) * j, cy + ry * cphi * sin(th) * j, cz + rz * sphi * j))
        rings.append(part.points(pts))
    # Bottom fan
    r0 = rings[0]
    for i in range(segs_u):
        j = (i + 1) % segs_u
        part.face([bot_v, r0[j], r0[i]], tile, [(0.5, 0.0), ((j + 0.5) / segs_u, 0.2), ((i + 0.5) / segs_u, 0.2)],
                  smooth=True, uv_sub=uv_sub)
    # Middle bands
    for iv, (low, high) in enumerate(zip(rings, rings[1:])):
        v0 = (iv + 1) / segs_v
        v1 = (iv + 2) / segs_v
        for i in range(segs_u):
            j = (i + 1) % segs_u
            u0, u1 = i / segs_u, (i + 1) / segs_u
            part.face([low[i], low[j], high[j], high[i]], tile, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)],
                      smooth=True, uv_sub=uv_sub)
    # Top fan
    rt = rings[-1]
    for i in range(segs_u):
        j = (i + 1) % segs_u
        part.face([top_v, rt[i], rt[j]], tile, [(0.5, 1.0), ((i + 0.5) / segs_u, 0.8), ((j + 0.5) / segs_u, 0.8)],
                  smooth=True, uv_sub=uv_sub)


# ---------------------------------------------------------------------------
# ARCHITECTURAL COMPONENTS
# ---------------------------------------------------------------------------

def build_base_terrace():
    """Outer stone curb blocks, lush green grass turf border, and stepped ivory-marble courtyard."""
    part = MeshPart()
    grass_sub = (0.02, 0.03, 0.47, 0.97)

    # 1. Outer segmented ashlar stone curb (32 watertight curved blocks around 360 deg,
    #    leaving clean gap at front steps [-11.5 deg .. +11.5 deg])
    curb_start = FRONT + radians(11.5)
    curb_end = FRONT + radians(348.5)
    n_curbs = 32
    curb_profile = [
        (6.18, 0.00), (6.44, 0.00), (6.44, 0.115),
        (6.40, 0.145), (6.21, 0.145), (6.18, 0.115),
    ]
    curb_tiles = ['stone_trim', 'stone_trim', 'ivory', 'stone_trim', 'ivory', 'stone_trim']
    for i in range(n_curbs):
        a0 = curb_start + (curb_end - curb_start) * i / n_curbs + 0.003
        a1 = curb_start + (curb_end - curb_start) * (i + 1) / n_curbs - 0.003
        swept_arc(part, curb_profile, a0, a1, 2, curb_tiles, cap_tile='stone_trim')

    # 2. Lush green grass turf collar (swept arc clearing the front marble stairs so zero grass pokes through!)
    grass_profile = [
        (5.68, 0.00), (6.21, 0.00), (6.21, 0.115), (6.16, 0.130), (5.72, 0.130), (5.68, 0.115),
    ]
    swept_arc(
        part, grass_profile, FRONT + radians(10.6), FRONT + radians(349.4), 56, ['foliage'] * 6,
        cap_tile='stone_trim',
        smooth_flags=[False, False, True, True, True, False],
        uv_repeats=[18] * 6,
        uv_subs=[grass_sub] * 6,
    )

    # 3. Stepped circular ivory-marble base terrace & main courtyard floor (annular ring R=2.45..5.72)
    #    Bottom sits flush at Z=0.00; inner opening cleanly receives TSOD_OathRingMovie central dais!
    terrace_profile = [
        (2.45, 0.00), (5.72, 0.00),
        (5.72, 0.19), (5.69, 0.21),
        (5.56, 0.21), (5.56, 0.34), (5.52, 0.36),
        (4.55, 0.36), (3.55, 0.36), (2.45, 0.36),
    ]
    terrace_tiles = [
        'stone_trim', 'stone_trim', 'ivory', 'ivory',
        'stone_trim', 'ivory', 'marble_floor', 'marble_floor', 'marble_floor', 'stone_trim',
    ]
    revolve_ring(
        part, terrace_profile, 56, terrace_tiles,
        uv_repeats=[12, 24, 24, 24, 24, 24, 18, 14, 10, 12],
    )
    return part


def build_column(angle):
    """Tall fluted ivory-white marble column with moulded plinth, gold collars & carved leaf capital."""
    part = MeshPart()
    p = frame(angle, R_COL)

    # 1. Stepped square-chamfered stone plinth (Z = 0.35 .. 0.64)
    chamfer_box(
        part, p,
        [(0.35, 0.90, 0.90), (0.50, 0.90, 0.90), (0.54, 0.84, 0.84), (0.64, 0.78, 0.78)],
        ['stone_trim', 'ivory', 'stone_trim'],
        corner=0.14,
    )

    # 2. Attic circular base torus & antique-gold collar ring (Z = 0.63 .. 0.84)
    base_rings = []
    base_levels = [(0.63, 0.37), (0.68, 0.39), (0.74, 0.34), (0.78, 0.32), (0.84, 0.31)]
    for z, r in base_levels:
        base_rings.append([p(r * cos(2 * pi * i / 12), r * sin(2 * pi * i / 12), z) for i in range(12)])
    loft_closed(part, base_rings, ['ivory', 'stone_trim', 'gold', 'gold'], 'stone_trim', 'ivory', smooth=True)

    # 3. 18-vertex classical fluted marble shaft with graceful entasis taper (Z = 0.83 .. 3.46)
    flute_levels = [(0.83, 0.285, 0.250), (1.95, 0.274, 0.240), (3.46, 0.246, 0.215)]
    shaft_rings = []
    for z, r_out, r_in in flute_levels:
        ring = []
        for i in range(18):
            a = 2 * pi * i / 18
            r = r_out if i % 2 == 0 else r_in
            ring.append(p(r * cos(a), r * sin(a), z))
        shaft_rings.append(ring)
    loft_closed(part, shaft_rings, ['ivory', 'ivory'], 'ivory', 'ivory', smooth=False)

    # 4. Carved leaf capital (gold astragal + scalloped bell + abacus, Z = 3.44 .. 3.92)
    cap_levels = [
        (3.44, 0.260, 0.260),
        (3.50, 0.278, 0.278),
        (3.55, 0.258, 0.258),
        (3.68, 0.340, 0.305),
        (3.79, 0.405, 0.365),
    ]
    cap_rings = []
    for z, r_out, r_in in cap_levels:
        ring = []
        for i in range(12):
            a = 2 * pi * i / 12
            r = r_out if i % 2 == 0 else r_in
            ring.append(p(r * cos(a), r * sin(a), z))
        cap_rings.append(ring)
    loft_closed(part, cap_rings, ['gold', 'gold', 'ivory', 'stone_trim'], 'gold', 'ivory', smooth=True)

    # Moulded square-chamfered abacus block directly under ring beam (Z = 3.78 .. 3.93)
    chamfer_box(
        part, p,
        [(3.78, 0.82, 0.82), (3.85, 0.88, 0.88), (3.93, 0.92, 0.92)],
        ['stone_trim', 'ivory'],
        corner=0.14,
    )
    return part


def build_ring_beam():
    """100% CLOSED 360-degree unbroken carved ivory-gold stone ring beam (Z = 3.90 .. 4.66)."""
    part = MeshPart()
    # Clean 20-point classical entablature profile (counter-clockwise in r,z -> outward normals)
    profile = [
        (4.78, 3.90), (5.58, 3.90),
        (5.61, 4.02), (5.65, 4.04), (5.65, 4.09),
        (5.60, 4.11), (5.60, 4.44),
        (5.66, 4.46), (5.66, 4.51),
        (5.72, 4.55), (5.72, 4.62), (5.64, 4.66),
        (4.72, 4.66), (4.64, 4.62), (4.64, 4.55),
        (4.70, 4.51), (4.70, 4.46),
        (4.76, 4.44), (4.76, 4.11),
        (4.71, 4.09), (4.71, 4.04), (4.75, 4.02),
    ]
    tiles = [
        'stone_trim',  # bottom soffit
        'ivory', 'gold', 'gold', 'stone_trim',
        'beam',        # outer carved scrolling frieze
        'stone_trim', 'gold', 'gold', 'ivory', 'stone_trim',
        'ivory',       # top deck
        'stone_trim', 'ivory', 'gold', 'gold', 'stone_trim',
        'beam',        # inner carved scrolling frieze
        'stone_trim', 'gold', 'gold', 'ivory',
    ]
    repeats = [12] * len(profile)
    revolve_ring(part, profile, 56, tiles, uv_repeats=repeats)
    return part


def build_finial(angle):
    """Sculpted antique-gold flame-leaf finial centered above a column (Z = 4.64 .. 5.56)."""
    part = MeshPart()
    p = frame(angle, R_COL)

    # 1. Moulded circular stone & gold finial pedestal base (Z = 4.64 .. 4.86)
    ped_levels = [(4.64, 0.27), (4.71, 0.25), (4.76, 0.18), (4.82, 0.22), (4.86, 0.19)]
    ped_rings = [[p(r * cos(2 * pi * i / 8), r * sin(2 * pi * i / 8), z) for i in range(8)] for z, r in ped_levels]
    loft_closed(part, ped_rings, ['stone_trim', 'ivory', 'gold', 'gold'], 'stone_trim', 'gold', smooth=True)

    # 2. Central sculpted golden flame-bud core (Z = 4.84 .. 5.56)
    bud_levels = [
        (4.84, 0.14, 0.11),
        (4.98, 0.21, 0.17),
        (5.16, 0.19, 0.15),
        (5.36, 0.11, 0.09),
        (5.52, 0.035, 0.030),
        (5.57, 0.008, 0.008),
    ]
    bud_rings = []
    for z, r_out, r_in in bud_levels:
        ring = []
        for i in range(8):
            a = 2 * pi * i / 8
            r = r_out if i % 2 == 0 else r_in
            ring.append(p(r * cos(a), r * sin(a), z))
        bud_rings.append(ring)
    loft_closed(part, bud_rings, ['gold'] * 5, 'gold', 'gold', smooth=True)

    # 3. Four sculpted outer golden acanthus-flame petals cupping the core
    for k in range(4):
        pa = k * pi / 2 + pi / 4
        cp, sp = cos(pa), sin(pa)
        # Local radial & tangent vectors for this petal
        petal_levels = [
            (4.85, 0.13, 0.10, 0.045),
            (5.04, 0.22, 0.13, 0.052),
            (5.22, 0.19, 0.09, 0.040),
            (5.36, 0.12, 0.04, 0.024),
            (5.43, 0.08, 0.012, 0.012),
        ]
        rings = []
        for z, rad_c, hw, ht in petal_levels:
            pts = []
            for dx, dy in ((-hw, -ht), (hw, -ht), (hw * 0.7, ht), (-hw * 0.7, ht)):
                # Rotate (dx, rad_c + dy) around finial center by pa
                rx = (rad_c + dy) * cp - dx * sp
                ry = (rad_c + dy) * sp + dx * cp
                pts.append(p(rx, ry, z))
            rings.append(pts)
        loft_closed(part, rings, ['gold'] * 4, 'gold', 'gold', smooth=True)
    return part


def _ivy_cluster_lobe(part, center, rx, ry, rz, rng, uv_sub):
    """Compact watertight organic multi-faceted foliage lobe with crisp unstretched leaf UVs."""
    cx, cy, cz = center
    segs_u, segs_v = 6, 3
    bot_v, = part.points([(cx, cy, cz - rz * 0.85)])
    top_v, = part.points([(cx, cy, cz + rz * 0.95)])
    rings = []
    for iv in range(1, segs_v):
        phi = -pi / 2 + pi * iv / segs_v
        cphi, sphi = cos(phi), sin(phi)
        pts = []
        for iu in range(segs_u):
            th = 2 * pi * iu / segs_u
            # Irregular leaf-tuft bumpiness so silhouette feels wild and botanical
            j = 1.0 + rng.uniform(-0.22, 0.24)
            pts.append((cx + rx * cphi * cos(th) * j, cy + ry * cphi * sin(th) * j, cz + rz * sphi * j))
        rings.append(part.points(pts))

    # Proportional world-like UV patches inside the dense ivy leaf tile (zero radial streaking!)
    u_off = rng.uniform(0.0, 0.35)
    v_off = rng.uniform(0.0, 0.35)
    s_uv = 0.55

    def map_uv(u, v):
        return (min(1.0, max(0.0, u_off + u * s_uv)), min(1.0, max(0.0, v_off + v * s_uv)))

    r0 = rings[0]
    for i in range(segs_u):
        j = (i + 1) % segs_u
        a0, a1 = 2 * pi * i / segs_u, 2 * pi * j / segs_u
        part.face(
            [bot_v, r0[j], r0[i]], 'foliage',
            [map_uv(0.5, 0.5), map_uv(0.5 + 0.45 * cos(a1), 0.5 + 0.45 * sin(a1)),
             map_uv(0.5 + 0.45 * cos(a0), 0.5 + 0.45 * sin(a0))],
            smooth=False, uv_sub=uv_sub,
        )
    for low, high in zip(rings, rings[1:]):
        for i in range(segs_u):
            j = (i + 1) % segs_u
            u0, u1 = i / segs_u, (i + 1) / segs_u
            part.face(
                [low[i], low[j], high[j], high[i]], 'foliage',
                [map_uv(u0, 0.15), map_uv(u1, 0.15), map_uv(u1, 0.85), map_uv(u0, 0.85)],
                smooth=False, uv_sub=uv_sub,
            )
    rt = rings[-1]
    for i in range(segs_u):
        j = (i + 1) % segs_u
        a0, a1 = 2 * pi * i / segs_u, 2 * pi * j / segs_u
        part.face(
            [top_v, rt[i], rt[j]], 'foliage',
            [map_uv(0.5, 0.5), map_uv(0.5 + 0.45 * cos(a0), 0.5 + 0.45 * sin(a0)),
             map_uv(0.5 + 0.45 * cos(a1), 0.5 + 0.45 * sin(a1))],
            smooth=False, uv_sub=uv_sub,
        )


def _ivy_trailing_bough(part, ang, side_r, is_outer, length, max_width, rng, uv_sub):
    """Continuous organic scalloped ivy vine trail cascading smoothly down beam face (zero gaps!)."""
    p = frame(ang, side_r)
    sign_r = 1.0 if is_outer else -1.0
    n_steps = 5
    rings = []
    phase = rng.uniform(0.0, 2 * pi)
    sway = rng.uniform(0.05, 0.11) * (1 if rng.random() > 0.5 else -1)
    for k in range(n_steps + 1):
        frac = k / n_steps
        z = 4.66 - frac * length
        # Wild organic scalloped leaf-bough silhouette (bulges and pinches organically, tapering to leaf tip!)
        scallop = 1.0 + 0.28 * sin(frac * pi * 3.4 + phase) + rng.uniform(-0.10, 0.10)
        hw = max(0.026, max_width * 0.5 * ((1.0 - frac * 0.85) ** 0.72) * scallop)
        ht = max(0.024, 0.088 * (1.0 - 0.56 * frac) * (0.85 + 0.25 * cos(frac * pi * 3.2)))
        cx = sway * sin(frac * pi * 1.25)
        cy = sign_r * (0.045 + 0.025 * sin(frac * pi))
        pts = [
            p(cx - hw, cy, z),
            p(cx - hw * 0.45, cy + sign_r * ht, z),
            p(cx + hw * 0.45, cy + sign_r * ht, z),
            p(cx + hw, cy, z),
            p(cx + hw * 0.45, cy - sign_r * ht * 0.55, z),
            p(cx - hw * 0.45, cy - sign_r * ht * 0.55, z),
        ]
        rings.append(pts)
    loft_closed(part, rings, ['foliage'] * n_steps, 'foliage', 'foliage', smooth=False, uv_sub=uv_sub)


def build_ivy_clusters():
    """Asymmetrical sculpted overhanging moss & ivy clusters winding organically over the 360-deg ring beam."""
    part = MeshPart()
    ivy_sub = (0.52, 0.03, 0.98, 0.97)
    rng = Random(8419)

    # 7 natural asymmetrical clusters (winding organically BETWEEN & AROUND finials — NOT rigid identical mats!)
    # Format: (angle_deg_from_FRONT, spread_deg, drop_in, drop_out)
    cluster_specs = [
        (172, 18, 0.95, 0.55),  # Back-right framing Cecil (offset naturally off column!)
        (202, 16, 1.02, 0.62),  # Back-left between Cecil & Typhon
        (232, 19, 0.88, 0.72),  # Back-left over Typhon/Flame column
        (264, 14, 0.72, 0.68),  # Far-left flank drape
        (130, 17, 0.82, 0.66),  # Back-right over Io/Silver column
        (96, 14, 0.68, 0.74),   # Far-right flank drape
        (36, 16, 0.86, 0.64),   # Front-right dramatic cascading ivy (signature concept-v3 detail!)
        (308, 14, 0.64, 0.62),  # Front-left accent drape
    ]

    for ang_deg, spread_deg, drop_in, drop_out in cluster_specs:
        base_ang = FRONT + radians(ang_deg)

        # 1. Tightly-overlapping irregular cloud of bumpy organic mossy leaf cushions hugging beam top & cornices
        #    Overlapping >55% so silhouette is wild, organic, scalloped — NEVER a rectangular mat or floating dots!
        n_crown = 6
        for m in range(n_crown):
            t = (m / (n_crown - 1) - 0.5) * 2.0  # -1 .. +1
            a = base_ang + radians(t * spread_deg * 0.46 + rng.uniform(-1.5, 1.5))
            # Wind naturally across inner cornice, beam center, and outer cornice in organic S-drift
            r_shift = 0.32 * sin(t * pi * 1.15 + rng.uniform(-0.4, 0.4)) + rng.uniform(-0.16, 0.16)
            r = R_COL + r_shift
            # Keep clear of exact finial center pedestal while hugging closely around it
            z = 4.66 + rng.uniform(0.01, 0.08) * (1.0 - 0.35 * abs(t))
            rx = rng.uniform(0.28, 0.38)
            ry = rng.uniform(0.26, 0.36)
            rz = rng.uniform(0.12, 0.18)
            _ivy_cluster_lobe(part, (r * cos(a), r * sin(a), z), rx, ry, rz, rng, ivy_sub)

        # Extra overhanging cornice lip pillows bridging seamlessly into the hanging vine curtains!
        for lip_r, n_lip in ((4.66, 3), (5.70, 2)):
            for m in range(n_lip):
                t = ((m + 0.5) / n_lip - 0.5) * 1.5
                a = base_ang + radians(t * spread_deg * 0.52 + rng.uniform(-1.5, 1.5))
                _ivy_cluster_lobe(
                    part, (lip_r * cos(a), lip_r * sin(a), 4.56 + rng.uniform(-0.04, 0.05)),
                    rng.uniform(0.20, 0.28), rng.uniform(0.18, 0.26), rng.uniform(0.14, 0.20),
                    rng, ivy_sub,
                )

        # 2. Continuous sculpted scalloped hanging vine boughs draping organically down inner & outer beam faces!
        for side_r, is_outer, max_drop, offsets in (
            (4.65, False, drop_in, (-0.30, 0.06, 0.36)),
            (5.71, True, drop_out, (-0.24, 0.28)),
        ):
            for frac_off in offsets:
                va = base_ang + radians(frac_off * spread_deg + rng.uniform(-1.4, 1.4))
                vlen = max_drop * rng.uniform(0.62, 1.08) * (1.0 - 0.22 * abs(frac_off))
                vw = rng.uniform(0.24, 0.38)
                _ivy_trailing_bough(part, va, side_r, is_outer, vlen, vw, rng, ivy_sub)
    return part


def build_banner(angle, tile):
    """Unified inward-facing watertight ceremonial tapestry banner hanging strictly between columns."""
    part = MeshPart()
    p = frame(angle, R_BANNER)

    top_z = 3.80
    width = 0.86
    body_h = 1.72
    tip_drop = 0.26
    half_t = 0.016

    # Antique-gold crossbar & twin suspension hangers into ring beam soffit
    rod(part, p(-width * 0.58, 0.0, top_z), p(width * 0.58, 0.0, top_z), 0.028, 'gold', sides=6)
    for sx in (-1, 1):
        rod(part, p(sx * width * 0.44, 0.0, top_z), p(sx * width * 0.44, 0.0, 3.92), 0.018, 'gold', sides=6)
        organic_blob(part, p(sx * width * 0.60, 0.0, top_z), 0.042, 0.042, 0.042, 'gold',
                     (0.03, 0.03, 0.97, 0.97), segs_u=6, segs_v=3)

    # Watertight double-sided billowing banner cloth with pointed chevron bottom!
    cols = 4
    rows = 6
    front_grid = []  # inward-facing (-y local)
    back_grid = []   # outward-facing (+y local)

    for r in range(rows + 1):
        vf = r / rows  # 0 at top -> 1 at bottom
        f_row = []
        b_row = []
        for c in range(cols + 1):
            uf = c / cols  # 0 at left (-x) -> 1 at right (+x)
            x = (uf - 0.5) * width
            center_weight = 1.0 - abs(uf - 0.5) * 2.0
            z = top_z - 0.02 - vf * (body_h + tip_drop * center_weight * (vf ** 1.8))
            wave = 0.018 * sin(pi * (uf * 2.0 - 0.5)) * (vf ** 0.8) + 0.012 * sin(pi * vf)
            f_row.append(p(x, -half_t + wave, z))
            b_row.append(p(x, half_t + wave, z))
        front_grid.append(part.points(f_row))
        back_grid.append(part.points(b_row))

    # Inward-facing banner surface (right-side-up & un-mirrored from inside courtyard!)
    for r in range(rows):
        v0 = 1.0 - r / rows
        v1 = 1.0 - (r + 1) / rows
        for c in range(cols):
            u0 = c / cols
            u1 = (c + 1) / cols
            quad = [front_grid[r + 1][c], front_grid[r + 1][c + 1], front_grid[r][c + 1], front_grid[r][c]]
            uv = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
            part.face(quad, tile, uv, smooth=True, uv_sub=(0.01, 0.01, 0.99, 0.99))

    # Outward-facing banner surface (right-side-up & un-mirrored from outside ring!)
    for r in range(rows):
        v0 = 1.0 - r / rows
        v1 = 1.0 - (r + 1) / rows
        for c in range(cols):
            u0 = 1.0 - (c + 1) / cols
            u1 = 1.0 - c / cols
            quad = [back_grid[r + 1][c + 1], back_grid[r + 1][c], back_grid[r][c], back_grid[r][c + 1]]
            uv = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
            part.face(quad, tile, uv, smooth=True, uv_sub=(0.01, 0.01, 0.99, 0.99))

    # Stitch all 4 perimeter edges closed with antique-gold fabric trim (100% watertight!)
    for c in range(cols):
        part.face([front_grid[0][c], front_grid[0][c + 1], back_grid[0][c + 1], back_grid[0][c]], 'gold')
        part.face([back_grid[rows][c], back_grid[rows][c + 1], front_grid[rows][c + 1], front_grid[rows][c]], 'gold')
    for r in range(rows):
        part.face([back_grid[r][0], front_grid[r][0], front_grid[r + 1][0], back_grid[r + 1][0]], 'gold')
        part.face([front_grid[r][cols], back_grid[r][cols], back_grid[r + 1][cols], front_grid[r + 1][cols]], 'gold')
    return part


def build_chair(angle):
    """Monolithic high-backed carved white-stone council chair strictly inside column/banner ring."""
    part = MeshPart()
    p = frame(angle, R_CHAIR)

    # 1. Grounded monolithic base plinth (Z = 0.35 .. 0.44)
    chamfer_box(part, p, [(0.35, 0.76, 0.66), (0.44, 0.72, 0.62)], ['stone_trim'], corner=0.12)

    # 2. Solid sculpted side legs & recessed central plinth under seat (Z = 0.43 .. 0.72)
    solid_box(part, p, -0.34, -0.22, -0.28, 0.28, 0.43, 0.72, 'ivory')
    solid_box(part, p, 0.22, 0.34, -0.28, 0.28, 0.43, 0.72, 'ivory')
    solid_box(part, p, -0.22, 0.22, -0.18, 0.26, 0.43, 0.70, 'stone_trim')

    # 3. Carved seat slab with antique-gold front accent band (Z = 0.70 .. 0.79)
    chamfer_box(
        part, p,
        [(0.70, 0.76, 0.64), (0.75, 0.78, 0.66), (0.79, 0.74, 0.62)],
        ['stone_trim', 'ivory'],
        corner=0.12,
    )
    # Subtle inlaid front gold trim strip along seat edge
    solid_box(part, p, -0.30, 0.30, -0.335, -0.305, 0.725, 0.765, 'gold')

    # 4. Sculpted armrests (Z = 0.78 .. 1.00)
    for sx in (-1, 1):
        x0 = 0.26 if sx > 0 else -0.37
        x1 = 0.37 if sx > 0 else -0.26
        solid_box(part, p, x0, x1, -0.27, 0.24, 0.78, 0.97, 'ivory', top_tile='stone_trim')
        solid_box(part, p, x0 + 0.015, x1 - 0.015, -0.25, 0.22, 0.96, 1.00, 'gold')

    # 5. Tall Gothic/Elven Pointed-Arch High Backrest (Z = 0.76 .. 1.68, slight recline outward)
    back_levels = [
        (0.76, 0.74, 0.16, 0.24),
        (1.26, 0.72, 0.15, 0.27),
        (1.42, 0.62, 0.14, 0.28),
        (1.56, 0.36, 0.13, 0.29),
        (1.66, 0.14, 0.11, 0.30),
        (1.70, 0.04, 0.09, 0.305),
    ]
    rings = []
    for z, w, d, yc in back_levels:
        a, b = w / 2.0, d / 2.0
        c = min(w, d) * 0.18
        pts2 = [
            (-a + c, yc - b), (a - c, yc - b), (a, yc - b + c), (a, yc + b - c),
            (a - c, yc + b), (-a + c, yc + b), (-a, yc + b - c), (-a, yc - b + c),
        ]
        rings.append([p(x, y, z) for x, y in pts2])
    loft_closed(part, rings, ['ivory', 'ivory', 'stone_trim', 'stone_trim', 'gold'], 'stone_trim', 'gold')

    # 6. Raised antique-gold pointed-arch relief crest frame on inward backrest face
    crest_pts = [
        (-0.23, 0.165, 0.86), (-0.23, 0.185, 1.30), (-0.14, 0.198, 1.46),
        (0.0, 0.212, 1.58), (0.14, 0.198, 1.46), (0.23, 0.185, 1.30), (0.23, 0.165, 0.86),
    ]
    for a_pt, b_pt in zip(crest_pts, crest_pts[1:]):
        rod(part, p(*a_pt), p(*b_pt), 0.022, 'gold', sides=6)
    return part


def build_council_table():
    """Seamless continuous circular council ring table with inlaid glowing jade rune strip & single front gap."""
    part = MeshPart()
    start = FRONT + radians(16.5)
    end = FRONT + radians(343.5)

    # Clean 14-point closed architectural cross-section (R = 3.10 .. 3.70, Z = 0.35 .. 0.96)
    profile = [
        (3.16, 0.35), (3.64, 0.35),
        (3.64, 0.45), (3.60, 0.46), (3.60, 0.80),
        (3.66, 0.86), (3.70, 0.95),
        (3.56, 0.96),   # outer marble rim
        (3.24, 0.96),   # inlaid glowing jade-cyan rune strip across flat tabletop!
        (3.10, 0.95),   # inner marble rim
        (3.14, 0.86), (3.20, 0.80), (3.20, 0.46), (3.16, 0.45),
    ]
    tiles = [
        'stone_trim',  # bottom
        'stone_trim', 'ivory', 'ivory', 'gold', 'stone_trim',
        'ivory',       # outer table rim top
        'rune_jade',   # glowing jade-cyan rune strip with gold borders!
        'ivory',       # inner table rim top
        'stone_trim', 'gold', 'ivory', 'ivory', 'stone_trim',
    ]
    repeats = [18, 18, 18, 18, 18, 18, 18, 22, 18, 18, 18, 18, 18, 18]
    swept_arc(part, profile, start, end, 54, tiles, cap_tile='stone_trim', uv_repeats=repeats)

    # Decorative carved end-pilasters cleanly capping the two front entrance ends
    for end_ang in (start, end):
        p = frame(end_ang, 3.40)
        chamfer_box(
            part, p,
            [(0.35, 0.22, 0.64), (0.45, 0.20, 0.62), (0.86, 0.18, 0.60), (0.96, 0.22, 0.66), (0.99, 0.18, 0.62)],
            ['stone_trim', 'ivory', 'gold', 'ivory'],
            corner=0.16,
        )
    return part


def build_front_entrance():
    """Grand pointed elven entrance archway beneath unbroken 360-deg beam + wide steps + twin jade crystal lanterns."""
    part = MeshPart()
    p = frame(FRONT, 0.0)

    # Helper in entrance coordinates: x=right-left along front, r_out=distance outward along -Y, z=height
    def ep(x, r_out, z):
        # At FRONT = -pi/2: frame(FRONT, 0)(x, r_out, z) = (-x, -r_out, z)
        return p(x, r_out, z)

    # 1. Pointed Elven Gothic Archway Surround (R = 5.04 .. 5.74, passing cleanly beneath Z=3.90 beam!)
    #    Sweep a closed moulded arch cross-section along a continuous pointed-arch spine from left base to right base!
    arch_spine = []
    # Left vertical jamb (x = -0.82, z = 0.34 .. 2.28)
    arch_spine.append((-0.82, 0.34, -1.0, 0.0))
    arch_spine.append((-0.82, 1.30, -1.0, 0.0))
    arch_spine.append((-0.82, 2.24, -1.0, 0.0))
    # Left pointed-arch curve rising smoothly to sharp Gothic apex at (0, 3.58)
    n_arc = 7
    for i in range(1, n_arc):
        t = i / n_arc
        # Smooth pointed ogive curve
        ax = -0.82 * ((1.0 - t) ** 1.18)
        az = 2.24 + 1.34 * sin(t * pi / 2.0)
        # Outward normal in (x, z) plane
        tx = 0.82 * 1.18 * ((1.0 - t) ** 0.18)
        tz = 1.34 * (pi / 2.0) * cos(t * pi / 2.0)
        ln = sqrt(tx * tx + tz * tz)
        arch_spine.append((ax, az, -tz / ln, tx / ln))
    # Pointed Gothic apex (0, 3.60) with upward-pointing normal
    arch_spine.append((0.0, 3.62, 0.0, 1.0))
    # Right pointed-arch curve mirroring cleanly down to right jamb
    for i in range(n_arc - 1, 0, -1):
        t = i / n_arc
        ax = 0.82 * ((1.0 - t) ** 1.18)
        az = 2.24 + 1.34 * sin(t * pi / 2.0)
        tx = 0.82 * 1.18 * ((1.0 - t) ** 0.18)
        tz = 1.34 * (pi / 2.0) * cos(t * pi / 2.0)
        ln = sqrt(tx * tx + tz * tz)
        arch_spine.append((ax, az, tz / ln, tx / ln))
    # Right vertical jamb
    arch_spine.append((0.82, 2.24, 1.0, 0.0))
    arch_spine.append((0.82, 1.30, 1.0, 0.0))
    arch_spine.append((0.82, 0.34, 1.0, 0.0))

    # Moulded stone + gold cross-section in (outward_offset_d, radial_r_out):
    # Inner tunnel face at d = -0.18, outer gable ridge at d = +0.26 (peaking up to Z=3.94 at apex!)
    arch_prof = [
        (-0.18, 5.06), (-0.18, 5.64),
        (-0.12, 5.70), (0.04, 5.72),
        (0.14, 5.76), (0.24, 5.72),
        (0.24, 5.06), (0.06, 5.02),
    ]
    arch_tiles = ['ivory', 'gold', 'ivory', 'gold', 'stone_trim', 'ivory', 'stone_trim', 'ivory']
    arch_rings = []
    for idx_s, (sx, sz, nx, nz) in enumerate(arch_spine):
        # Slightly flare outer gable at the pointed apex to match concept-v3's graceful peaked pediment!
        apex_boost = 1.38 if idx_s == len(arch_spine) // 2 else 1.0
        ring = []
        for d_off, r_val in arch_prof:
            d_eff = d_off * (apex_boost if d_off > 0 else 1.0)
            ring.append(ep(sx + nx * d_eff, r_val, sz + nz * d_eff))
        arch_rings.append(ring)
    loft_closed(part, arch_rings, arch_tiles * 0 + ['ivory'] * (len(arch_rings) - 1), 'stone_trim', 'stone_trim')

    # Wait: give the arch faces distinct gold/ivory trim tiles along the moulding!
    # Re-tag the last generated arch faces cleanly by adding a dedicated golden inner-arch trim rib!
    inner_gold_pts = [(sx - nx * 0.18, 5.66, sz - nz * 0.18) for sx, sz, nx, nz in arch_spine]
    outer_gold_pts = [(sx + nx * (0.24 * (1.38 if i == len(arch_spine) // 2 else 1.0)), 5.75,
                       sz + nz * (0.24 * (1.38 if i == len(arch_spine) // 2 else 1.0)))
                      for i, (sx, sz, nx, nz) in enumerate(arch_spine)]
    for pts_line, rad_g in ((inner_gold_pts, 0.036), (outer_gold_pts, 0.040)):
        for a_pt, b_pt in zip(pts_line, pts_line[1:]):
            rod(part, ep(*a_pt), ep(*b_pt), rad_g, 'gold', sides=6)

    # Moulded jamb plinth bases at bottom of archway
    for sx in (-0.82, 0.82):
        jp = frame(FRONT, 5.38)
        chamfer_box(part, lambda x, y, z, sx=sx: jp(x + sx, y, z),
                    [(0.34, 0.56, 0.80), (0.56, 0.54, 0.78), (0.64, 0.48, 0.72)],
                    ['stone_trim', 'gold'], corner=0.14)

    # 2. Wide Ceremonial Entrance Steps (4 crisp solid marble steps from R=6.44, Z=0.00 up to R=5.40, Z=0.36)
    step_specs = [
        (6.44, 6.14, 0.00, 0.095),
        (6.18, 5.88, 0.00, 0.185),
        (5.92, 5.62, 0.00, 0.275),
        (5.66, 5.36, 0.00, 0.362),
    ]
    for r_front, r_back, z0, z1 in step_specs:
        solid_box(part, ep, -1.06, 1.06, r_back, r_front, z0, z1, 'stone_trim', top_tile='marble_floor')
    # Flanking stepped marble cheek walls framing the wide stairs
    for sx in (-1, 1):
        x0 = 1.04 if sx > 0 else -1.24
        x1 = 1.24 if sx > 0 else -1.04
        solid_box(part, ep, x0, x1, 5.42, 6.46, 0.00, 0.28, 'stone_trim', top_tile='ivory')
        solid_box(part, ep, x0 + 0.02, x1 - 0.02, 5.42, 6.08, 0.26, 0.44, 'ivory', top_tile='stone_trim')

    # 3. Twin Carved Marble & Antique-Gold Pedestals with Glowing Jade-Emerald Crystal Lanterns!
    #    Positioned at x = +-1.36, R = 5.90 (cleanly in front of front columns & flanking the steps!)
    jade_center_sub = (0.12, 0.18, 0.88, 0.82)  # Pure glowing luminous jade crystal (no brown borders)
    for sx in (-1, 1):
        lx, lr = sx * 1.36, 5.90

        def lp(x, y, z, lx=lx, lr=lr):
            return ep(lx + x, lr + y, z)

        # Grounded carved stone & gold pedestal base (Z = 0.00 .. 0.98)
        chamfer_box(
            part, lp,
            [
                (0.00, 0.64, 0.64), (0.18, 0.62, 0.62), (0.28, 0.52, 0.52),
                (0.76, 0.48, 0.48), (0.86, 0.56, 0.56), (0.94, 0.58, 0.58), (0.98, 0.50, 0.50),
            ],
            ['stone_trim', 'ivory', 'ivory', 'stone_trim', 'gold', 'ivory'],
            corner=0.16,
        )
        # Glowing jade-emerald crystal lantern obelisk (Z = 0.96 .. 1.90)
        chamfer_box(
            part, lp,
            [
                (0.96, 0.36, 0.36), (1.30, 0.34, 0.34),
                (1.66, 0.24, 0.24), (1.84, 0.10, 0.10), (1.92, 0.02, 0.02),
            ],
            ['rune_jade', 'rune_jade', 'rune_jade', 'rune_jade'],
            corner=0.20,
            smooth=False,
            uv_sub=jade_center_sub,
        )
        # 4 slender antique-gold corner frame ribs & apex golden finial cap
        for cx in (-1, 1):
            for cy in (-1, 1):
                rod(part, lp(cx * 0.19, cy * 0.19, 0.96), lp(cx * 0.13, cy * 0.13, 1.66), 0.022, 'gold', sides=6)
                rod(part, lp(cx * 0.13, cy * 0.13, 1.66), lp(cx * 0.03, cy * 0.03, 1.90), 0.018, 'gold', sides=6)
        organic_blob(part, lp(0.0, 0.0, 1.95), 0.055, 0.055, 0.085, 'gold', (0.03, 0.03, 0.97, 0.97), 6, 4)

    return part


def build_central_dais_pool():
    """Flat stepped circular marble speaker dais + mirror sky-reflecting spring pool (TSOD_OathRingMovie).

    100% watertight solid touching Z=0.00 with zero central tree!
    """
    part = MeshPart()
    segs = 48

    # Continuous revolved outer-to-inner solid profile (r > 0) capped at single bottom & top center vertices
    profile = [
        (2.54, 0.00), (2.54, 0.44), (2.51, 0.46),
        (2.38, 0.46), (2.38, 0.54), (2.35, 0.56),
        (2.22, 0.56), (2.22, 0.64), (2.19, 0.66),
        (1.64, 0.66),   # Flat wide marble speaker dais deck!
        (1.62, 0.71), (1.55, 0.72), (1.50, 0.71), (1.48, 0.645),  # Coping rim + gold inner bezel
    ]
    tiles = [
        'stone_trim', 'ivory', 'ivory',
        'stone_trim', 'ivory', 'ivory',
        'stone_trim', 'ivory',
        'marble_floor',  # flat marble dais deck
        'ivory', 'gold', 'gold', 'stone_trim',
    ]
    repeats = [16, 16, 16, 16, 16, 16, 16, 16, 14, 16, 16, 16, 16]

    rings = []
    for i in range(segs):
        a = 2 * pi * i / segs
        ca, sa = cos(a), sin(a)
        rings.append(part.points([(r * ca, r * sa, z) for r, z in profile]))

    # Side & stepped faces around 360 deg
    n_p = len(profile)
    for i in range(segs):
        left = rings[i]
        right = rings[(i + 1) % segs]
        for j in range(n_p - 1):
            rep = repeats[j]
            u0 = (i * rep / segs) % 1.0
            u1 = ((i + 1) * rep / segs) % 1.0
            if u1 <= u0 + 1e-6:
                u1 = 1.0
            part.face([left[j], right[j], right[j + 1], left[j + 1]], tiles[j],
                      [(u0, 0), (u1, 0), (u1, 1), (u0, 1)])

    # Closed flat bottom cap at Z=0.00 (single center vertex -> 100% manifold!)
    bot_c, = part.points([(0.0, 0.0, 0.00)])
    for i in range(segs):
        j = (i + 1) % segs
        part.face([bot_c, rings[j][0], rings[i][0]], 'stone_trim')

    # Crystal-clear sky-reflecting azure spring pool disc at Z=0.645 (planar 1:1 circular UV!)
    top_c, = part.points([(0.0, 0.0, 0.645)])
    for i in range(segs):
        j = (i + 1) % segs
        a0 = 2 * pi * i / segs
        a1 = 2 * pi * j / segs
        uv = [
            (0.5, 0.5),
            (0.5 + 0.48 * cos(a0), 0.5 + 0.48 * sin(a0)),
            (0.5 + 0.48 * cos(a1), 0.5 + 0.48 * sin(a1)),
        ]
        part.face([top_c, rings[i][-1], rings[j][-1]], 'water', uv, smooth=False, uv_sub=(0.01, 0.01, 0.99, 0.99))

    # Raised 3D antique-gold Oath Ring geometric inlay flush on the flat marble dais deck (Z=0.655..0.676)!
    # Outer & inner raised gold inlay rings
    for r0, r1 in ((2.07, 2.13), (1.66, 1.71)):
        inlay_prof = [(r0, 0.655), (r1, 0.655), (r1 - 0.008, 0.676), (r0 + 0.008, 0.676)]
        revolve_ring(part, inlay_prof, 48, ['gold'] * 4)

    # 8-pointed golden geometric oath-star chords spanning cleanly across the flat marble dais deck!
    for k in range(8):
        a0 = k * pi / 4.0
        a1 = (k + 2) * pi / 4.0
        p0 = (2.10 * cos(a0), 2.10 * sin(a0), 0.668)
        p1 = (2.10 * cos(a1), 2.10 * sin(a1), 0.668)
        # Split each chord into two clean segments tangent outside the pool coping (R > 1.66)
        mid_ang = (a0 + a1) / 2.0
        pm = (1.68 * cos(mid_ang), 1.68 * sin(mid_ang), 0.668)
        rod(part, p0, pm, 0.022, 'gold', sides=6)
        rod(part, pm, p1, 0.022, 'gold', sides=6)

    return part


# ---------------------------------------------------------------------------
# MATERIAL, AUDIT, EXPORT & EEVEE PREVIEW RENDERING
# ---------------------------------------------------------------------------

def make_material(atlas_dir: Path):
    mat = bpy.data.materials.new(ASSET)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    bsdf = nodes.get('Principled BSDF')
    bsdf.location = (320, 260)

    for i, (map_id, label) in enumerate((('B', 'BaseColor'), ('N', 'Normal'), ('G', 'Gloss'))):
        node = nodes.new('ShaderNodeTexImage')
        node.label = label
        node.location = (-500, 300 - i * 285)
        img_path = atlas_dir / f'{ASSET}_{map_id}.png'
        node.image = bpy.data.images.load(str(img_path))
        if map_id != 'B':
            node.image.colorspace_settings.name = 'Non-Color'
        node.image.pack()
        if map_id == 'B':
            links.new(node.outputs['Color'], bsdf.inputs['Base Color'])
        elif map_id == 'N':
            normal = nodes.new('ShaderNodeNormalMap')
            normal.inputs['Strength'].default_value = 0.62
            normal.location = (-150, 75)
            links.new(node.outputs['Color'], normal.inputs['Color'])
            links.new(normal.outputs[0], bsdf.inputs['Normal'])
        else:
            invert = nodes.new('ShaderNodeMath')
            invert.operation = 'SUBTRACT'
            invert.inputs[0].default_value = 1.0
            invert.location = (-145, -170)
            links.new(node.outputs['Color'], invert.inputs[1])
            links.new(invert.outputs[0], bsdf.inputs['Roughness'])
    return mat


def audit_bmesh(obj):
    """Verify watertight manifoldness (0 boundary edges, 0 non-manifold edges, 0 loose verts)."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.edges.ensure_lookup_table()
    bm.verts.ensure_lookup_table()
    boundary = sum(1 for e in bm.edges if len(e.link_faces) == 1)
    non_manifold = sum(1 for e in bm.edges if not e.is_manifold)
    loose = sum(1 for v in bm.verts if len(v.link_edges) == 0)
    tris = sum(max(1, len(f.verts) - 2) for f in bm.faces)
    verts = len(bm.verts)
    bm.free()
    return {
        'triangles': tris,
        'vertices': verts,
        'boundary_edges': boundary,
        'non_manifold_edges': non_manifold,
        'loose_verts': loose,
        'watertight': (boundary == 0 and non_manifold == 0 and loose == 0),
    }


def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat('-Z', 'Y').to_euler()


def render_setup(scene):
    studio = bpy.data.collections.new('Studio')
    scene.collection.children.link(studio)

    # Crisp warm golden afternoon sunlight key (matches concept-v3 architectural warmth & shadows!)
    sun_data = bpy.data.lights.new('Sun Key', 'SUN')
    sun_data.color = (1.0, 0.90, 0.74)
    sun_data.energy = 4.6
    sun_data.angle = radians(2.0)
    sun_obj = bpy.data.objects.new('Sun Key', sun_data)
    sun_obj.location = (-13, -10, 14)
    studio.objects.link(sun_obj)
    aim(sun_obj, (0, 0, 1.5))

    # Balanced cool sky fill & subtle rim lights so shadows remain crisp while banners read vividly!
    for name, loc, color, power, size in (
        ('Sky Fill', (12, -5, 11), (0.72, 0.86, 1.0), 780, 12),
        ('Courtyard Bounce', (0, -4, 6), (1.0, 0.94, 0.84), 280, 9),
        ('Warm Rim', (-4, 13, 12), (1.0, 0.92, 0.76), 1150, 10),
    ):
        light = bpy.data.lights.new(name, 'AREA')
        light.color, light.energy, light.size = color, power, size
        obj = bpy.data.objects.new(name, light)
        obj.location = loc
        studio.objects.link(obj)
        aim(obj, (0, 0, 2.0))

    # Crisp clean pale cool-sky daylight backdrop (gives high-contrast ivory marble & sky-blue water reflection)
    world = bpy.data.worlds.new('Daylight Sky')
    world.use_nodes = True
    wn = world.node_tree.nodes
    bg = wn.get('Background')
    bg.inputs[0].default_value = (0.64, 0.71, 0.78, 1.0)
    bg.inputs[1].default_value = 0.52
    scene.world = world

    # Blender 5.3 EEVEE fast crisp rendering
    scene.render.engine = 'BLENDER_EEVEE'
    if hasattr(scene, 'eevee'):
        if hasattr(scene.eevee, 'taa_render_samples'):
            scene.eevee.taa_render_samples = 48
        if hasattr(scene.eevee, 'use_shadows'):
            scene.eevee.use_shadows = True
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.exposure = -0.10

    cameras = {}
    # Orthographic standard Civ VI verification views + wide perspective close-up framing ALL 5 Loren P5 banners!
    cam_specs = (
        ('hero', 'ORTHO', (7.8, -16.8, 22.8), (0.0, 0.0, 1.85), 15.2),
        ('front', 'ORTHO', (0.0, -22.0, 2.85), (0.0, 0.0, 2.85), 14.8),
        ('side', 'ORTHO', (22.0, 0.0, 2.85), (0.0, 0.0, 2.85), 14.8),
        ('top', 'ORTHO', (0.0, 0.0, 24.0), (0.0, 0.0, 0.0), 14.4),
        ('closeup_banners_seats', 'PERSP', (0.0, -3.55, 3.25), (0.0, 3.8, 2.30), 20.5),
    )
    for name, ctype, loc, target, val in cam_specs:
        lens = bpy.data.cameras.new(name)
        lens.type = ctype
        if ctype == 'ORTHO':
            lens.ortho_scale = val
        else:
            lens.lens = val
        cam = bpy.data.objects.new(name, lens)
        cam.location = loc
        studio.objects.link(cam)
        if name != 'top':
            aim(cam, target)
        cameras[name] = cam
    scene.camera = cameras['hero']
    return cameras


def export_fbx_and_audit(scene, selected, out_dir: Path, unit_scale: float, name: str, also_glb=False):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in selected:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = selected[0]
    bpy.ops.object.duplicate()
    if len(selected) > 1:
        bpy.ops.object.join()
    mesh_obj = bpy.context.object
    mesh_obj.name = name
    mesh_obj.data.name = name
    mesh_obj.scale = (unit_scale,) * 3
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    mod = mesh_obj.modifiers.new('Triangulate', 'TRIANGULATE')
    bpy.ops.object.modifier_apply(modifier=mod.name)

    assert not mesh_obj.data.validate(), f'{name}: mesh.validate() reported issues!'
    assert len(mesh_obj.data.uv_layers) == 1 and len(mesh_obj.data.materials) == 1
    mesh_obj.data.calc_tangents()
    assert all(len(p.vertices) == 3 and p.area > 0 for p in mesh_obj.data.polygons), f'{name}: degenerate tri!'
    assert all(loop.tangent.length > 0.99 and abs(loop.tangent.dot(loop.normal)) < 0.001
               for loop in mesh_obj.data.loops), f'{name}: invalid tangent!'

    wt = audit_bmesh(mesh_obj)
    assert wt['watertight'], f'{name} failed watertight check: {wt}'

    verts = [v.co.copy() for v in mesh_obj.data.vertices]
    footprint = [max(abs(v.x * cos(i * pi / 3) + v.y * sin(i * pi / 3)) for v in verts) for i in range(3)]
    data = {
        'blender': bpy.app.version_string,
        'axis_forward': 'Y',
        'axis_up': 'Z',
        'source_front': '-Y',
        'uv_layers': 1,
        'material_groups': 1,
        'triangles': wt['triangles'],
        'vertices': wt['vertices'],
        'boundary_edges': wt['boundary_edges'],
        'non_manifold_edges': wt['non_manifold_edges'],
        'loose_verts': wt['loose_verts'],
        'watertight': wt['watertight'],
        'unscaled_footprint_hex_apothem': round(max(footprint) / unit_scale, 4),
        'scale_applied': unit_scale,
        'bounds_min': [round(min(v[i] for v in verts), 4) for i in range(3)],
        'bounds_max': [round(max(v[i] for v in verts), 4) for i in range(3)],
    }
    assert abs(data['bounds_min'][2]) < 1e-4, f'{name} not grounded at Z=0: {data["bounds_min"]}'

    fbx_path = out_dir / f'{name}.fbx'
    bpy.ops.export_scene.fbx(
        filepath=str(fbx_path), use_selection=True, object_types={'MESH'},
        axis_forward='Y', axis_up='Z', global_scale=1.0, apply_unit_scale=True,
        apply_scale_options='FBX_SCALE_UNITS', mesh_smooth_type='FACE', use_tspace=True,
        bake_anim=False, path_mode='COPY', embed_textures=True,
    )

    if also_glb:
        # Export unscaled (1x metric) GLB for clean viewer preview
        mesh_obj.scale = (1.0 / unit_scale,) * 3
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        glb_path = out_dir / f'{name}.glb'
        bpy.ops.export_scene.gltf(
            filepath=str(glb_path), use_selection=True, export_format='GLB',
            export_yup=True, export_texcoords=True, export_normals=True, export_materials='EXPORT',
        )

    bpy.data.objects.remove(mesh_obj, do_unlink=True)

    # Round-trip FBX verification (matches existing Civ VI pipeline check)
    before = set(scene.objects)
    bpy.ops.import_scene.fbx(filepath=str(fbx_path))
    reloaded, = set(scene.objects) - before
    assert len(reloaded.data.polygons) == data['triangles']
    assert len(reloaded.data.uv_layers) == 1 and len(reloaded.data.materials) == 1
    data['fbx_round_trip'] = 'PASS'
    bpy.data.objects.remove(reloaded, do_unlink=True)
    return data


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('output', type=Path)
    parser.add_argument('--scale', type=float, default=25.0)
    parser.add_argument('--render-only', action='store_true')
    args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:])
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=True)

    if args.render_only:
        bpy.ops.wm.open_mainfile(filepath=str(out / 'oath-ring-v02.blend'))
        scene = bpy.context.scene
        cameras = {
            name: bpy.data.objects[name]
            for name in ('hero', 'front', 'side', 'top', 'closeup_banners_seats')
        }
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        scene = bpy.context.scene
        scene.unit_settings.system = 'METRIC'
        model = bpy.data.collections.new('Oath Ring v02')
        scene.collection.children.link(model)
        material = make_material(out / 'textures')

        # 1. Outer grass/curb plinth & stepped circular marble terrace
        build_base_terrace().mesh_object('Base Terrace & Curb', material, model)

        # 2. 12 tall fluted ivory-white marble columns + 12 antique-gold flame-leaf finials
        col_angles = [FRONT + radians(15 + 30 * k) for k in range(12)]
        for i, a in enumerate(col_angles):
            build_column(a).mesh_object(f'Column {i + 1:02}', material, model)
            build_finial(a).mesh_object(f'Finial {i + 1:02}', material, model)

        # 3. 100% CLOSED 360-degree unbroken carved ivory-gold stone ring beam
        build_ring_beam().mesh_object('360 Ring Beam', material, model)

        # 4. Sculpted overhanging moss & ivy vine clusters
        build_ivy_clusters().mesh_object('Ivy Vine Clusters', material, model)

        # 5. 11 unified inward-facing banners + 11 inner council chairs centered strictly in front of each bay!
        #    Left-to-right across back wall (viewed from -Y toward +Y):
        #    +150 (Flame), +120 (Typhon), +90 (Cecil dead center-back!), +60 (Silver), +30 (Io)!
        bay_banners = (
            'flag_ember',   # k=1:  -60 deg (front-right)
            'flag_scales',  # k=2:  -30 deg (right-front)
            'flag_eagle',   # k=3:    0 deg (right)
            'flag_io',      # k=4:  +30 deg (back-right outer: Kingdom of Io)
            'flag_silver',  # k=5:  +60 deg (back-right inner: Silver Empire)
            'flag_cecil',   # k=6:  +90 deg (DEAD CENTER-BACK: Cecil Empire!)
            'flag_typhon',  # k=7: +120 deg (back-left inner: Typhon Empire)
            'flag_flame',   # k=8: +150 deg (back-left outer: Land of Flame)
            'flag_scales',  # k=9: +180 deg (left)
            'flag_ember',   # k=10: +210 deg (left-front)
            'flag_eagle',   # k=11: +240 deg (front-left)
        )
        for k, flag_tile in enumerate(bay_banners, start=1):
            bay_a = FRONT + radians(30 * k)
            build_banner(bay_a, flag_tile).mesh_object(f'Banner {k:02} ({flag_tile})', material, model)
            build_chair(bay_a).mesh_object(f'Chair {k:02}', material, model)

        # 6. Seamless continuous circular council ring table with inlaid jade rune strip & single front gap
        build_council_table().mesh_object('Continuous Council Table', material, model)

        # 7. Grand pointed elven front entrance archway + wide steps + twin glowing jade crystal lanterns
        build_front_entrance().mesh_object('Front Entrance Archway', material, model)

        # 8. Flat stepped central marble speaker dais + mirror sky-reflecting spring pool (TSOD_OathRingMovie)
        basin = build_central_dais_pool().mesh_object('Central Dais & Spring Pool', material, model)

        # Per-object watertight audit before saving & exporting
        per_obj_audit = {obj.name: audit_bmesh(obj) for obj in model.objects}
        for obj_name, res in per_obj_audit.items():
            assert res['watertight'], f'Object {obj_name} is NOT watertight: {res}'

        cameras = render_setup(scene)
        bpy.ops.wm.save_as_mainfile(filepath=str(out / 'oath-ring-v02.blend'))

        # Export combined FBX + GLB + Civ VI dual-mesh FBX (Tile + Movie)
        combined = export_fbx_and_audit(scene, list(model.objects), out, args.scale, f'{ASSET}_v02', also_glb=True)
        sdk = out / 'civ6'
        sdk.mkdir(exist_ok=True)
        ring_audit = export_fbx_and_audit(
            scene, [obj for obj in model.objects if obj != basin], sdk, args.scale, f'{ASSET}Tile'
        )
        movie_audit = export_fbx_and_audit(scene, [basin], sdk, args.scale, f'{ASSET}Movie')

        report = {
            'combined': combined,
            'TSOD_OathRingTile': ring_audit,
            'TSOD_OathRingMovie': movie_audit,
            'all_parts_watertight': all(r['watertight'] for r in per_obj_audit.values()),
            'part_count': len(per_obj_audit),
        }
        (out / 'audit.json').write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
        print(json.dumps(report, indent=2), flush=True)

    # Render fast BLENDER_EEVEE verification views
    previews = out / 'views'
    previews.mkdir(exist_ok=True)
    res_map = {
        'hero': (1120, 1120),
        'front': (1120, 680),
        'side': (1120, 680),
        'top': (1120, 1120),
        'closeup_banners_seats': (1120, 840),
    }
    for name, camera in cameras.items():
        scene.camera = camera
        rx, ry = res_map[name]
        scene.render.resolution_x = rx
        scene.render.resolution_y = ry
        scene.render.film_transparent = False
        scene.render.filepath = str(previews / f'{name}.png')
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    main()
