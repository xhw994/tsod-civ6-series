"""Amber's clothes and gear as clean low-poly pieces over the rebuilt body.

Only what stands off the body is modelled: cowl, coat tails, belts,
pouches, vials, dagger, pauldron, glove cuffs, boot cuffs, knee pad and heels.
Everything tight (top, shorts, gloves, boots, skin) is painted on the body by
amber_texture.py. Pieces are laid out in the high-poly's own pose, sampled from
its outer surface, then taken to the bind pose with the same skin matrices as
the body. Positions are in metres in that source pose: -Y front, +X her left.
"""

import math

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

AXIS_Y = .035  # the torso's front-to-back centre


def smooth(value, low, high):
    t = max(0.0, min(1.0, (value - low) / (high - low)))
    return t * t * (3 - 2 * t)


def heading(degrees):
    """Horizontal direction; 0 is her front, positive turns toward her left."""
    angle = math.radians(degrees)
    return Vector((math.sin(angle), -math.cos(angle), 0))


class Source:
    """Queries against the high-poly and the body, both in the source pose."""

    def __init__(self, high_tree, body_tree, body_points, body_rows):
        self.high, self.body = high_tree, body_tree
        self.rows = body_rows
        self.points = body_points
        self.near = KDTree(len(body_points))
        for index, point in enumerate(body_points):
            self.near.insert(point, index)
        self.near.balance()

    def outer(self, centre, direction, far=.4):
        """Distance from centre to the outermost high-poly surface along direction."""
        hit = self.high.ray_cast(centre + direction * far, -direction, far)[0]
        return None if hit is None else (hit - centre).dot(direction)

    def skin(self, centre, direction, far=.4):
        """Distance from centre to the body's outermost surface along direction."""
        hit = self.body.ray_cast(centre + direction * far, -direction, far)[0]
        return 0.0 if hit is None else (hit - centre).dot(direction)

    def within(self, tree, centre, direction, far=.2):
        """Distance from a point inside a limb to the first surface along direction."""
        hit = tree.ray_cast(centre, direction, far)[0]
        return None if hit is None else (hit - centre).dot(direction)

    def borrowed(self, point):
        """The weights of the closest body vertex."""
        return self.rows[self.near.find(point)[1]]


def median_filter(grid, closed):
    """Remove spikes from a rows x columns grid of radii."""
    result = []
    for r, row in enumerate(grid):
        line = []
        for c, value in enumerate(row):
            around = []
            for dr in (-1, 0, 1):
                for dc in (-1, 0, 1):
                    rr, cc = r + dr, c + dc
                    if closed:
                        cc %= len(row)
                    if 0 <= rr < len(grid) and 0 <= cc < len(row):
                        around.append(grid[rr][cc])
            around.sort()
            line.append(around[len(around) // 2])
        result.append(line)
    return result


def grid_mesh(name, rows, closed=False, thickness=0.0):
    """A quad grid from rows of points; optionally closed around and given thickness."""
    points = [p for row in rows for p in row]
    width = len(rows[0])
    faces = []
    for r in range(len(rows) - 1):
        for c in range(width if closed else width - 1):
            a, b = r * width + c, r * width + (c + 1) % width
            faces.append((a, b, b + width, a + width))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    if thickness:
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        extruded = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=thickness)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
    return mesh


def outward(mesh, centre):
    """Flip all faces if most of them look toward the centre."""
    mesh.update()
    score = sum(1 if (p.center - centre).dot(p.normal) > 0 else -1 for p in mesh.polygons)
    if score < 0:
        mesh.flip_normals()


def box_mesh(name, centre, right, out, size, bevel):
    up = Vector((0, 0, 1))
    right, out = right.normalized(), out.normalized()
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, verts=bm.verts, vec=size)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect='EDGES')
    frame = Matrix((right, out, up)).transposed().to_4x4()
    bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation(centre) @ frame)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    return mesh


def tube_mesh(name, start, end, radius_start, radius_end, sides=8):
    bm = bmesh.new()
    axis = end - start
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=radius_start, radius2=radius_end,
                          depth=axis.length)
    turn = Vector((0, 0, 1)).rotation_difference(axis).to_matrix().to_4x4()
    bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation((start + end) / 2) @ turn)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    return mesh


# --- cloth ------------------------------------------------------------------

def cowl(source):
    """The scarf's hanging parts: a V in front and a tail behind (the wrap is cowl_wrap)."""
    pieces = []

    def drape(name, front, top, tip, half, rows_count, columns_count):
        sign = Vector((0, -1, 0)) if front else Vector((0, 1, 0))
        grid = []
        for r in range(rows_count):
            t = r / (rows_count - 1)
            z = top + (tip - top) * t
            width = half * (1 - t) ** (.85 if front else .6) + .004
            row = []
            for c in range(columns_count):
                x = width * (2 * c / (columns_count - 1) - 1)
                hit = source.outer(Vector((x, AXIS_Y, z)), sign, .3)
                reach = hit if hit is not None else .1
                row.append(Vector((x, AXIS_Y + sign.y * (reach + .005), z)))
            grid.append(row)
        for r in range(rows_count):  # smooth the depth so the cloth hangs evenly
            ys = [p.y for p in grid[r]]
            for c, p in enumerate(grid[r]):
                p.y = (ys[max(0, c - 1)] + 2 * ys[c] + ys[min(columns_count - 1, c + 1)]) / 4
        mesh = grid_mesh(name, grid, thickness=.004)
        return name, mesh

    pieces.append(drape('CowlFront', True, 1.350, 1.272, .082, 5, 9))
    pieces.append(drape('CowlBack', False, 1.375, 1.165, .090, 8, 7))

    def weights(p):
        up = smooth(p.z, 1.33, 1.42)
        if p.z < 1.24:
            down = smooth(p.z, 1.14, 1.24)
            return {'Ribcage': .4 + .6 * down, 'Spine1': .6 - .6 * down}
        return {'Ribcage': 1 - .65 * up, 'Neck': .65 * up}

    return [(name, mesh, weights) for name, mesh in pieces]


def coat_tails(source):
    """The tattered skirt behind and at the sides, open in front."""
    columns, rows_count = 37, 9
    top = 1.005
    angles = [58 + (360 - 116) * c / (columns - 1) for c in range(columns)]
    hems, tracks = [], []
    for degrees in angles:
        d = heading(degrees)
        track, lowest, gap, z = [], top, 0, top
        while z > .45 and gap < .045:
            centre = Vector((0, AXIS_Y, z))
            hit = source.outer(centre, d, .42)
            cloth = hit is not None and (z > .86 or hit > source.skin(centre, d, .42) + .018)
            if cloth:
                track.append((z, hit))
                lowest, gap = z, 0
            else:
                gap += .01
            z -= .01
        hems.append(lowest)
        tracks.append(track)
    # Keep the ragged outline but no needles.
    smoothed = [sorted(hems[max(0, c - 1):c + 2])[len(hems[max(0, c - 1):c + 2]) // 2] for c in range(columns)]
    hems = [min(.74, (h + 2 * s) / 3) for h, s in zip(hems, smoothed)]
    hems = [max(h, .60) if a > 180 else h for h, a in zip(hems, angles)]  # no long tail on her right
    radii = []
    for r in range(rows_count):
        t = r / (rows_count - 1)
        line = []
        for c, track in enumerate(tracks):
            z = top + (hems[c] - top) * t
            near = [radius for height, radius in track if abs(height - z) < .03]
            fallback = track[-1][1] if track else .15
            radius = sorted(near)[len(near) // 2] if near else fallback
            d = heading(angles[c])
            # Stand clear of the hips: the body is fuller than the source here.
            clear = max(source.skin(Vector((0, AXIS_Y, z + dz)), d, .42) for dz in (-.03, 0, .03))
            radius = max(radius, clear + .016)
            if angles[c] > 180:  # her right side falls close to the leg instead of standing out
                side = smooth(angles[c], 180, 225)
                hips = source.skin(Vector((0, AXIS_Y, .88)), d, .42)
                close = max(clear + .014, min(radius, hips + .018))
                radius = radius + (close - radius) * side
            line.append(radius)
        radii.append(line)
    radii = median_filter(median_filter(radii, False), False)
    for c, degrees in enumerate(angles):  # over the boot tops, after the smoothing
        cuff = source.skin(Vector((0, AXIS_Y, .788)), heading(degrees), .42) + .036
        for r in range(rows_count):
            if abs(top + (hems[c] - top) * r / (rows_count - 1) - .788) < .048:
                radii[r][c] = max(radii[r][c], cuff)
    rows = []
    for r in range(rows_count):
        t = r / (rows_count - 1)
        row = []
        for c, degrees in enumerate(angles):
            z = top + (hems[c] - top) * t
            if r == rows_count - 1:
                z += (.026, -.012, .010, -.006, .022, -.018, .004, -.010)[c % 8]  # torn edge
            pleat = .010 * math.sin(math.radians(degrees) * 9) * smooth(t, .05, .6)
            row.append(Vector((0, AXIS_Y, z)) + heading(degrees) * (radii[r][c] + .002 + pleat))
        rows.append(row)
    mesh = grid_mesh('CoatTails', rows, thickness=.004)

    def weights(p):
        share = .72 * (1 - smooth(p.z, .66, .96))
        left = smooth(p.x, -.09, .09)
        return {'Pelvis': 1 - share, 'LLeg': share * left, 'RLeg': share * (1 - left)}

    return [('CoatTails', mesh, weights)]


# --- belts and gear ---------------------------------------------------------

def belts(source):
    pieces = []
    for name, z, height, tilt in (('BeltUnder', 1.183, .030, 0), ('BeltWaist', 1.104, .028, .012),
                                  ('BeltHip', 1.032, .042, .018)):
        columns = 28
        line = []
        for c in range(columns):
            d = heading(360 * c / columns)
            centre = Vector((0, AXIS_Y, z - tilt * max(0, -d.x)))
            body = source.skin(centre, d, .3)
            hit = source.outer(centre, d, .3)
            # Pouches and the dagger stick out much further than the strap.
            line.append(min(max(hit or body, body + .003), body + .022))
        line = median_filter([line], True)[0]
        rows = []
        for offset in (-height / 2, height / 2):
            row = []
            for c, radius in enumerate(line):
                d = heading(360 * c / columns)
                row.append(Vector((0, AXIS_Y, z + offset - tilt * max(0, -d.x))) + d * (radius + .003))
            rows.append(row)
        pieces.append((name, grid_mesh(name, rows, closed=True, thickness=.005), source.borrowed))
    return pieces


def rigid(bone):
    return lambda point: {bone: 1.0}


def pouches(source):
    pieces = []

    def placed(name, degrees, z, width, height, depth, bone, centre_x=0.0, out=0.0):
        d = heading(degrees)
        centre = Vector((centre_x, AXIS_Y, z))
        reach = source.outer(centre, d, .35) or .13
        middle = centre + d * (reach - depth / 2 + .004 + out)
        right = Vector((-d.y, d.x, 0))
        pieces.append((name, box_mesh(name, middle, right, d, (width, depth, height), .007), rigid(bone)))
        # The flap over the top.
        flap = middle + Vector((0, 0, height * .31)) + d * .004
        pieces.append((name + 'Flap', box_mesh(name + 'Flap', flap, right, d,
                                               (width * 1.04, depth, height * .40), .005), rigid(bone)))
        return middle, right, d

    placed('PouchFrontLeft', 50, 1.010, .058, .095, .036, 'Pelvis')
    placed('PouchBackLeft', 147, 1.000, .055, .092, .034, 'Pelvis')
    placed('PouchBackRight', -122, .990, .052, .115, .032, 'Pelvis')
    placed('PouchFrontRight', -60, 1.005, .062, .095, .036, 'Pelvis')
    placed('PouchThigh', -88, .862, .060, .118, .034, 'RLeg', centre_x=-.09, out=.020)

    # Three glass vials in a holder on her left hip.
    for index, degrees in enumerate((80, 93, 106)):
        d = heading(degrees)
        reach = source.outer(Vector((0, AXIS_Y, 1.022)), d, .35) or .16
        at = Vector((0, AXIS_Y, 0)) + d * (reach - .006)
        pieces.append((f'Vial{index}', tube_mesh(f'Vial{index}', at + Vector((0, 0, .985)),
                                                  at + Vector((0, 0, 1.058)), .0105, .0105), rigid('Pelvis')))
        pieces.append((f'VialCap{index}', tube_mesh(f'VialCap{index}', at + Vector((0, 0, 1.058)),
                                                     at + Vector((0, 0, 1.072)), .0085, .0085, 6),
                       rigid('Pelvis')))
    return pieces


def dagger(source):
    """Worn at the back of her left hip, grip pointing up and out."""
    pommel, guard, tip = Vector((.205, .055, 1.184)), Vector((.146, .062, 1.126)), Vector((.062, .105, 1.046))
    grip = (pommel - guard).normalized()
    side = grip.cross(Vector((0, 1, 0))).normalized()
    hold = rigid('Spine1')
    return [
        ('DaggerGrip', tube_mesh('DaggerGrip', guard, pommel, .0135, .0125), hold),
        ('DaggerPommel', tube_mesh('DaggerPommel', pommel, pommel + grip * .016, .018, .014), hold),
        ('DaggerGuard', tube_mesh('DaggerGuard', guard - side * .030, guard + side * .030, .0085, .0085, 6), hold),
        ('DaggerSheath', tube_mesh('DaggerSheath', guard, tip, .019, .009), hold),
    ]


# --- limbs ------------------------------------------------------------------

def sleeve(source, name, start, end, spans, columns=16, arc=(0, 360), far=.12, lift=.003,
           thickness=.004, flare=None, extra=None, taper=None):
    """Rings around a limb segment, following the high-poly; spans are fractions of the segment."""
    axis = (end - start).normalized()
    up = Vector((0, 0, 1)) if abs(axis.z) < .8 else Vector((0, -1, 0))
    u = (up - axis * up.dot(axis)).normalized()
    v = axis.cross(u)
    closed = arc[1] - arc[0] >= 360
    angles = [math.radians(arc[0] + (arc[1] - arc[0]) * c / (columns if closed else columns - 1))
              for c in range(columns)]
    grid = []
    for t in spans:
        centre = start.lerp(end, t)
        line = []
        for angle in angles:
            d = u * math.cos(angle) + v * math.sin(angle)
            body = source.within(source.body, centre, d) or .04
            hit = source.within(source.high, centre, d)
            line.append(min(max(hit or body, body + .003), min(far, body + .020)))
        grid.append(line)
    grid = median_filter(grid, closed)
    rows = []
    for i, t in enumerate(spans):
        centre = start.lerp(end, t)
        widen = flare[i] if flare else 0
        narrow = taper[i] if taper else 1
        turned = [a * narrow for a in angles]
        rows.append([centre + (u * math.cos(a) + v * math.sin(a)) * (grid[i][c] + lift + widen)
                     for c, a in enumerate(turned)])
    mesh = grid_mesh(name, rows, closed=closed, thickness=thickness)
    return name, mesh, extra or source.borrowed


def limb_pieces(source, joint):
    pieces = []
    for side in 'LR':
        elbow, wrist = joint[side + 'Forearm'], joint[side + 'Hand']
        pieces.append(sleeve(source, side + 'Gauntlet', elbow, wrist, (.80, .88, .97, 1.04), far=.075,
                             flare=(0, .003, .008, .011)))
        hip, knee = joint[side + 'Leg'], joint[side + 'Shin']
        # The boot's turned top, just above its upper strap.
        spans = tuple((hip.z - z) / (hip.z - knee.z) for z in (.800, .789, .777))
        # Front and sides only: behind, the coat covers it and it would poke through.
        pieces.append(sleeve(source, side + 'BootTop', hip, knee, spans, columns=13, arc=(-115, 115), far=.12, lift=.011,
                             flare=(.006, .005, .002)))
    arm, elbow = joint['LArm'], joint['LForearm']
    pieces.append(sleeve(source, 'Pauldron', arm, elbow, (-.05, .07, .19, .30, .37), columns=11,
                         arc=(-120, 120), far=.095, lift=.008, thickness=.006,
                         flare=(0, .006, .005, .003, 0), taper=(.8, 1, .85, .55, .15)))
    # Knee guard on her left boot.
    knee, hip, foot = joint['LShin'], joint['LLeg'], joint['LFoot']
    grid = []
    for r, z in enumerate((knee.z + .125, knee.z + .075, knee.z + .015, knee.z - .035)):
        centre = hip.lerp(knee, (hip.z - z) / (hip.z - knee.z)) if z > knee.z else knee.lerp(foot, (knee.z - z) / (knee.z - foot.z))
        half = (38, 48, 44, 26)[r]
        row = []
        for c in range(7):
            d = heading(-half + 2 * half * c / 6)
            body = source.within(source.body, centre, d) or .05
            hit = source.within(source.high, centre, d) or body
            row.append(centre + d * (min(max(hit, body), body + .018) + .007))
        grid.append(row)
    pieces.append(('KneeGuard', grid_mesh('KneeGuard', grid, thickness=.005), source.borrowed))
    return pieces


def cowl_wrap():
    """The scarf wound up the neck to the chin, laid straight onto the bound body.

    Rings in bind-pose metres: height, half width, half depth, centre y, how much
    lower the front sits than the back, and the weights that carry the ring.
    """
    rings = ((1.322, .090, .080, -.058, .022, {'Ribcage': 1.0}),
             (1.350, .070, .066, -.060, .020, {'Ribcage': .6, 'Neck': .4}),
             (1.367, .054, .055, -.064, .017, {'Neck': .6, 'Ribcage': .4}),
             (1.386, .060, .061, -.066, .018, {'Neck': .85, 'Ribcage': .15}),
             (1.402, .046, .049, -.070, .018, {'Neck': .85, 'Head': .15}),
             (1.420, .043, .047, -.071, .018, {'Neck': .55, 'Head': .45}),
             (1.430, .041, .045, -.072, .022, {'Neck': .25, 'Head': .75}))
    columns = 24
    rows, weights = [], []
    for index, (z, half, depth, y, tilt, row_weights) in enumerate(rings):
        row = []
        for c in range(columns):
            angle = math.tau * c / columns  # 0 at the throat
            crease = 1 + .035 * math.sin(3 * angle + 2.1 * index)  # uneven folds
            row.append(Vector((half * crease * math.sin(angle), y - depth * crease * math.cos(angle),
                               z - tilt * math.cos(angle))))
        rows.append(row)
        weights += [row_weights] * columns
    last = rings[-1]
    rows.append([Vector((p.x * .86, last[3] + (p.y - last[3]) * .86, p.z - .004)) for p in rows[-1]])
    weights += weights[-columns:]
    mesh = grid_mesh('Cowl', rows, closed=True, thickness=.0035)
    # Thickening duplicates the vertices in order, so the weights repeat.
    return [('Cowl', mesh, weights * 2)]


def thigh_straps(body_tree, points):
    """The band round her right thigh and the two garter straps on her left.

    They lie on the skin, so they are laid straight onto the bound body: bind
    pose positions in, no trip through the source pose. points are the body's.
    """
    # Above the crotch the legs are one mass, so the band runs round the front,
    # outer side and back of her right thigh and stops at the inner side.
    z_band, columns = .836, 15
    centre = Vector((-.082, -.062, z_band))
    rows = []
    for dz in (.010, -.010):
        row = []
        for c in range(columns):
            d = heading(30 - 240 * c / (columns - 1))  # from inner front, round outward, to inner back
            at = centre + Vector((0, 0, dz))
            hit = body_tree.ray_cast(at + d * .16, -d, .16)[0]  # short: her hand hangs further out
            reach = (hit - at).dot(d) if hit else .085
            row.append(at + d * (reach + .0055))
        rows.append(row)
    pieces = [('ThighBand', grid_mesh('ThighBand', rows, thickness=.003))]

    def front_of(x, z):
        hit = body_tree.ray_cast(Vector((x, -1, z)), Vector((0, 1, 0)), 2)[0]
        return hit.y if hit else -.14

    for index, x in enumerate((.088, .124)):
        heights = (.935, .912, .889, .866, .843, .822)
        grid = [[Vector((x + dx, min(front_of(x + dx, z), front_of(x, z)) - .0045, z)) for dx in (-.0085, .0085)]
                for z in heights]
        pieces.append((f'Garter{index}', grid_mesh(f'Garter{index}', grid, thickness=.003)))
        low = Vector((x, front_of(x, heights[-1]) - .009, heights[-1] - .010))
        pieces.append((f'GarterTip{index}', box_mesh(f'GarterTip{index}', low, Vector((1, 0, 0)),
                                                     Vector((0, -1, 0)), (.027, .008, .028), .006)))
    return pieces


def heels(source, joint):
    pieces = []
    for side in 'LR':
        foot = joint[side + 'Foot']
        top = Vector((foot.x, foot.y + .030, .052))
        base = Vector((foot.x, foot.y + .040, .001))
        pieces.append((side + 'Heel', tube_mesh(side + 'Heel', base, top, .0115, .022), rigid(side + 'Foot')))
    return pieces


def pieces(source, joint):
    """Every piece as (name, mesh in the source pose, weight function)."""
    return (cowl(source) + coat_tails(source) + belts(source) + pouches(source)
            + dagger(source) + limb_pieces(source, joint) + heels(source, joint))
