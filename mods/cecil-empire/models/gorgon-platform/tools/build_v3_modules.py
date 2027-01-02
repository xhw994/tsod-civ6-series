"""Gorgon v3 module parts simple enough to model exactly: rune arc plates (support), crane, crates and ingots (cargo).

Measured from refs/v3-concepts/gorgon_v3_{support,cargo}.png in the same units and axes as build_v3_base.py.
Library only: build_v3_tripo.py assembles the modules.
"""
import math

from mathutils import Matrix, Vector

from build_v3_base import Part

PANEL_R, PANEL_Z = 0.3385, (0.012, 0.074)
CRANE = Matrix.Translation((0.258, 0.0, 0.0))
SLEW_Z = 0.128
BOOM_FOOT, BOOM_TIP = Vector((-0.012, 0, 0.150)), Vector((-0.112, 0, 0.318))
LANTERN = Vector((BOOM_TIP.x, 0, 0.140))
CRATES = [(-0.262, 0.105, 0.0, 0.082, 0.054, 0.052, 20), (-0.190, 0.168, 0.0, 0.070, 0.054, 0.050, 12),
          (-0.128, 0.222, 0.0, 0.084, 0.060, 0.056, 8), (-0.128, 0.222, 0.056, 0.078, 0.056, 0.052, 14)]
INGOTS = [(-0.205, 0.062, 0), (-0.186, 0.070, 0), (-0.167, 0.078, 0), (-0.196, 0.066, 1), (-0.177, 0.074, 1), (-0.186, 0.070, 2)]


def box(part, xf, size, mat, bevel=0.0, tint=1.0):
    """Box with its base centre at the origin of xf."""
    x, y, z = size[0] / 2, size[1] / 2, size[2]

    def rect(dx, h):
        return [xf @ Vector((sx * (x - dx), sy * (y - dx), h)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    part.loft([rect(bevel, 0), rect(0, bevel), rect(0, z - bevel), rect(bevel, z)] if bevel else [rect(0, 0), rect(0, z)], mat, tint=tint)


def bar(part, a, b, w, mat, sides=4, tint=1.0):
    d = b - a
    m = Matrix.Translation(a) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    part.lathe([(w / 2, 0), (w / 2, d.length)], sides, mat, m, tint=tint, phase=math.pi / sides)


def lattice(part, a, b, w0, w1, bays, chord, brace, side=Vector((0, 1, 0))):
    """Four-chord truss with zigzag braces on every side."""
    axis = (b - a).normalized()
    u = side.normalized()
    v = axis.cross(u).normalized()

    def node(k, su, sv):
        t = k / bays
        w = (w0 + (w1 - w0) * t) / 2
        return a + (b - a) * t + u * su * w + v * sv * w
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for c in corners:
        bar(part, node(0, *c), node(bays, *c), chord, "Dark", tint=1.7)
    for k in range(bays):
        for i in range(4):
            p, q = corners[i], corners[(i + 1) % 4]
            if k % 2:
                p, q = q, p
            bar(part, node(k, *p), node(k + 1, *q), brace, "Dark", tint=1.5)


def crane(detail):
    p = Part("HIGH-crane" if detail else "LOW-crane")
    bev = 0.0012 if detail else 0.0
    n = 32 if detail else 12

    def octo(profile, mat, tint=1.0):
        p.lathe(profile, 8, mat, CRANE, tint=tint, phase=math.pi / 8)
    octo([(0.047, -0.003), (0.047, 0.010), (0.044, 0.013), (0.036, 0.013)], "Steel", 0.75)
    octo([(0.034, 0.010), (0.034, 0.020), (0.029, 0.036), (0.022, 0.038)], "Dark", 1.6)
    for k in range(4):
        box(p, CRANE @ Matrix.Rotation(math.pi / 4 + k * math.pi / 2, 4, "Z") @ Matrix.Translation((0.032, 0, 0.010)), (0.018, 0.013, 0.022), "Steel", bev, 0.8)
    at = CRANE.translation
    lattice(p, at + Vector((0, 0, 0.034)), at + Vector((0, 0, SLEW_Z - 0.004)), 0.044, 0.038, 3, 0.0090, 0.0058)
    octo([(0.022, SLEW_Z - 0.008), (0.029, SLEW_Z - 0.004), (0.029, SLEW_Z + 0.003), (0.024, SLEW_Z + 0.007)], "Brass")
    for sy in (-1, 1):
        box(p, CRANE @ Matrix.Translation((-0.004, sy * 0.017, SLEW_Z + 0.004)), (0.036, 0.008, 0.038), "Steel", bev, 0.8)
    box(p, CRANE @ Matrix.Translation((0.024, 0, SLEW_Z + 0.004)), (0.036, 0.026, 0.012), "Dark", bev, 1.6)
    box(p, CRANE @ Matrix.Translation((0.047, 0, SLEW_Z + 0.002)), (0.032, 0.042, 0.032), "Steel", bev * 1.6, 0.7)
    lattice(p, at + BOOM_FOOT, at + BOOM_TIP, 0.032, 0.017, 5, 0.0080, 0.0050)
    mast = at + Vector((0.022, 0, 0.196))
    for sy in (-1, 1):
        bar(p, at + Vector((0.008, sy * 0.013, SLEW_Z + 0.012)), mast + Vector((0, sy * 0.004, 0)), 0.0085, "Dark", tint=1.6)
        bar(p, mast + Vector((0, sy * 0.004, 0)), at + BOOM_TIP + Vector((0.003, sy * 0.006, 0.006)), 0.0036, "Dark", 3)
        bar(p, mast + Vector((0, sy * 0.004, 0)), at + Vector((0.052, sy * 0.012, SLEW_Z + 0.030)), 0.0036, "Dark", 3)
    turn = Matrix.Rotation(math.pi / 2, 4, "X")
    for c, r, w in ((BOOM_TIP, 0.0145, 0.018), (BOOM_FOOT, 0.0170, 0.044)):
        prof = [(r - 0.002, -w / 2), (r, -w / 2 + 0.002), (r, w / 2 - 0.002), (r - 0.002, w / 2)]
        p.lathe(prof, n, "Steel", Matrix.Translation(at + c) @ turn, tint=0.8)
        if detail:
            p.lathe([(r * 0.5, -w / 2 - 0.002), (r * 0.5, w / 2 + 0.002)], n, "Brass", Matrix.Translation(at + c) @ turn)
    hang = at + LANTERN
    for sy in (-1, 1):
        bar(p, at + BOOM_TIP + Vector((-0.008, sy * 0.005, 0)), hang + Vector((0, sy * 0.004, 0.052)), 0.0036, "Dark", 3)
    m = Matrix.Translation(hang)
    p.lathe([(0.006, 0.040), (0.009, 0.044), (0.009, 0.054), (0.005, 0.058)], n // 2, "Brass", m)
    hexa = dict(segs=6, phase=math.pi / 6)
    p.lathe([(0.006, -0.036), (0.018, -0.022), (0.018, 0.020), (0.006, 0.036)], mat="Cyan", xf=m, **hexa)
    for z in (-0.024, 0.018):
        p.lathe([(0.0195, z), (0.0215, z + 0.0015), (0.0215, z + 0.0050), (0.0195, z + 0.0065)], mat="Brass", xf=m, **hexa)
    for k in range(6):
        a = math.pi / 6 + k * math.pi / 3
        d = Vector((math.cos(a), math.sin(a), 0))
        bar(p, hang + d * 0.0195 + Vector((0, 0, -0.024)), hang + d * 0.0195 + Vector((0, 0, 0.024)), 0.0032, "Brass")
        bar(p, hang + d * 0.0195 + Vector((0, 0, 0.022)), hang + d * 0.005 + Vector((0, 0, 0.042)), 0.0030, "Brass")
    if detail:
        for k in range(8):
            a = k * math.pi / 4
            p.rivet(at + Vector((0.0415 * math.cos(a), 0.0415 * math.sin(a), 0.013)), Vector((0, 0, 1)), 0.0020)
    return p


def crates(detail):
    p = Part("HIGH-crates" if detail else "LOW-crates")
    for x, y, z, w, d, h, turn in CRATES:
        m = Matrix.Translation((x, y, z - 0.001)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
        box(p, m, (w, d, h), "Dark", 0.0015 if detail else 0.0, 1.8)
        for sx in (-1, 1):                                    # brass straps are real geometry: they carry the silhouette
            box(p, m @ Matrix.Translation((sx * w * 0.30, 0, 0.0005)), (0.007, d + 0.004, h + 0.0015), "Brass", 0.0008 if detail else 0.0)
        if not detail:
            continue
        for sy in (-1, 1):
            for zz in (0.004, h - 0.009):
                box(p, m @ Matrix.Translation((0, sy * d / 2, zz)), (w - 0.001, 0.0022, 0.005), "Steel", 0.0006, 0.9)
            for k in range(4):
                box(p, m @ Matrix.Translation(((k - 1.5) * w * 0.12, sy * d / 2, 0.012)), (0.0022, 0.0016, h - 0.024), "Steel", 0.0004, 0.7)
            box(p, m @ Matrix.Translation((0, sy * d / 2, h * 0.52)), (0.012, 0.0036, 0.009), "Brass", 0.0008, 1.2)
        for sx in (-1, 1):
            for zz in (0.004, h - 0.009):
                box(p, m @ Matrix.Translation((sx * w / 2, 0, zz)), (0.0022, d - 0.001, 0.005), "Steel", 0.0006, 0.9)
        for sx in (-1, 1):                                    # brass corner caps
            for sy in (-1, 1):
                for zz in (0.0, h - 0.0125):
                    box(p, m @ Matrix.Translation((sx * (w / 2 - 0.0055), sy * (d / 2 - 0.0055), zz)), (0.0145, 0.0145, 0.0135), "Brass", 0.0012, 1.1)
        for k in range(3):
            box(p, m @ Matrix.Translation(((k - 1) * w * 0.15, 0, h - 0.0008)), (0.0024, d - 0.012, 0.0018), "Steel", 0.0004, 0.8)
    for i, (x, y, level) in enumerate(INGOTS):
        m = Matrix.Translation((x, y, level * 0.0115 - 0.0005)) @ Matrix.Rotation(math.radians(22 - 90), 4, "Z")
        L, W, H, s = 0.044, 0.0175, 0.0122, 0.0035
        rows = [[m @ Vector((sx * (L / 2 - k), sy * (W / 2 - k), z)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for k, z in ((0, 0), (s, H))]
        p.loft(rows, "Steel" if i % 3 else "Brass", tint=1.35)
    return p


def panels(detail):
    """One 60 degree bay: hard-light rune plate between two brass posts. The other five are copies."""
    p = Part("HIGH-panels" if detail else "LOW-panels")
    half = math.radians(21)
    mid = math.radians(90)
    z0, z1 = PANEL_Z
    steps = 24 if detail else 12

    def at(t, z, r=PANEL_R):
        a = mid + t
        return Vector((r * math.cos(a), r * math.sin(a), z))
    p.loft([[at(t, z0, PANEL_R - 0.002), at(t, z0, PANEL_R + 0.002), at(t, z1, PANEL_R + 0.002), at(t, z1, PANEL_R - 0.002)]
            for t in (-half + 2 * half * i / steps for i in range(steps + 1))], "RunePanel")
    for s in (-1, 1):
        a = mid + s * (half + 0.006)
        m = Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((PANEL_R, 0, 0.004))
        box(p, m, (0.013, 0.010, z1 + 0.002), "Brass", 0.0015 if detail else 0.0)
        box(p, m, (0.019, 0.016, 0.016), "Dark", 0.0015 if detail else 0.0, 1.6)
    if not detail:
        return p
    zc = (z0 + z1) / 2

    def stroke(pts, w=0.0022, closed=False):
        """Polyline of (angle, z) on both faces of the plate."""
        pts = list(pts) + ([pts[0]] if closed else [])
        for face in (-1, 1):
            for (t0, h0), (t1, h1) in zip(pts, pts[1:]):
                n = max(1, int(abs(t1 - t0) / 0.05))
                for k in range(n):
                    a = (t0 + (t1 - t0) * k / n, h0 + (h1 - h0) * k / n)
                    b = (t0 + (t1 - t0) * (k + 1) / n, h0 + (h1 - h0) * (k + 1) / n)
                    d = Vector(((b[0] - a[0]) * PANEL_R, b[1] - a[1])).normalized()
                    o = Vector((-d.y / PANEL_R, d.x)) * w / 2
                    e = Vector((d.x / PANEL_R, d.y)) * w * 0.4
                    r0, r1 = PANEL_R + face * 0.0018, PANEL_R + face * 0.0030
                    p.loft([[at(q[0] + s * e.x + u * o.x, q[1] + s * e.y + u * o.y, r) for u, r in ((-1, r0), (1, r0), (1, r1), (-1, r1))]
                            for q, s in ((a, -1), (b, 1))], "Cyan")
    for z in (z0 + 0.003, z1 - 0.003):
        stroke([(-half + 0.01, z), (half - 0.01, z)], 0.0026)

    def ring(t, r, n):
        stroke([(t + r * math.cos(2 * math.pi * i / n) / PANEL_R, zc + r * math.sin(2 * math.pi * i / n)) for i in range(n)], closed=True)
    ring(0, 0.017, 16)
    ring(0, 0.009, 8)
    for s in (-1, 1):
        ring(s * 0.150, 0.013, 6)
        ring(s * 0.285, 0.013, 4)
        stroke([(s * 0.052, zc), (s * 0.110, zc)])
        stroke([(s * 0.190, zc), (s * 0.245, zc)])
        stroke([(s * 0.070, zc + 0.016), (s * 0.095, zc + 0.016), (s * 0.120, zc + 0.022), (s * 0.200, zc + 0.022)])
        stroke([(s * 0.070, zc - 0.016), (s * 0.095, zc - 0.016), (s * 0.120, zc - 0.022), (s * 0.200, zc - 0.022)])
    return p
