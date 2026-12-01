"""Pack the v03 Oath Ring source materials into one 2048 Landmark atlas (BaseColor, Normal, Gloss).

python tools/oath_ring_textures.py <work dir> <source texture dir>

Reads <work>/mesh.npz and materials.json written by `oath_ring_model.py ... dump`. Writes
<work>/textures/TSOD_OathRing_{B,N,G}.png, atlas_uv.npz (new corner UVs) and atlas.json.
"""

from argparse import ArgumentParser
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


SIZE = 2048
PAD = 4
CELL = 4
OBJECTS = ('TSOD_OathRingTile', 'TSOD_OathRingMovie')
# Texel density weight per source material: emblems and the gate read first.
WEIGHT = {'TSOD_OathRing_ArchMat': 1.0, 'TSOD_OathRing_BannersMat': 1.5, 'TSOD_OathRing_ArchwayMat': 1.2,
          'TSOD_OathRing_ColumnMat': 1.2, 'TSOD_OathRing_ChairMat': .9, 'TSOD_OathRing_IvyMat': .9}
# Landmark has no emissive or metal slot in this mod: glow is screened into BaseColor.
EMISSION_MIX = .7


def load_material(spec, folder):
    def image(key, mode):
        name = spec.get(key)
        if not name:
            return None
        return np.asarray(Image.open(folder/f'{name}.png').convert(mode), dtype=np.float32)/255

    base = image('BaseColor', 'RGB')
    glow = image('Emission', 'RGB')
    if glow is not None:
        base = base + glow*min(1.0, EMISSION_MIX*spec['emission_strength'])*(1-base)
    normal = image('Normal', 'RGB')*2-1
    normal = np.array([0, 0, 1], np.float32) + (normal-np.array([0, 0, 1], np.float32))*spec['normal_strength']
    normal /= np.maximum(np.linalg.norm(normal, axis=-1, keepdims=True), 1e-6)
    gloss = 1-image('Roughness', 'L')
    maps = {'B': base, 'N': normal*.5+.5, 'G': gloss[..., None]}
    sizes = {v.shape[:2] for v in maps.values()}
    assert len(sizes) == 1, (spec, sizes)
    return maps


def label_mask(mask):
    """8-connected component labels of a boolean mask, using row runs and union-find."""
    parent = [0]

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    labels = np.zeros(mask.shape, np.int32)
    previous = []
    for y, row in enumerate(mask):
        edges = np.flatnonzero(np.diff(np.concatenate(([0], row.view(np.int8), [0]))))
        runs = []
        j = 0
        for start, stop in zip(edges[::2], edges[1::2]):
            current = 0
            while j < len(previous) and previous[j][1] < start:
                j += 1
            k = j
            while k < len(previous) and previous[k][0] <= stop:
                other = find(previous[k][2])
                if not current:
                    current = other
                elif other != current:
                    parent[other] = current
                k += 1
            if not current:
                current = len(parent)
                parent.append(current)
            runs.append((start, stop, current))
            labels[y, start:stop] = current
        previous = runs
    root = np.array([find(i) for i in range(len(parent))], np.int32)
    return root[labels]


def charts_of(uv, pos, width, height):
    """Group a material's triangles into charts of touching source texels."""
    pixels = np.stack((uv[..., 0]*width, (1-uv[..., 1])*height), -1)
    half = Image.new('L', (width//2, height//2))
    draw = ImageDraw.Draw(half)
    for tri in pixels/2:
        draw.polygon([tuple(p) for p in tri], fill=255, outline=255)
    labels = label_mask(np.asarray(half) > 0)
    parent = {}

    def find(a):
        parent.setdefault(a, a)
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    hw, hh = labels.shape[1], labels.shape[0]
    probes = np.concatenate((pixels, pixels.mean(1, keepdims=True)), 1)/2
    xs = np.clip(probes[..., 0].astype(int), 0, hw-1)
    ys = np.clip(probes[..., 1].astype(int), 0, hh-1)
    found = labels[ys, xs]
    owner = []
    for index, row in enumerate(found):
        hits = [int(v) for v in row if v]
        if not hits:
            # Degenerate UVs (single swatch lookups) may miss the raster entirely.
            hits = [-1-int(ys[index, 3])*hw-int(xs[index, 3])]
        first = find(hits[0])
        for other in hits[1:]:
            parent[find(other)] = first
        owner.append(hits[0])
    groups = {}
    for index, label in enumerate(owner):
        groups.setdefault(find(label), []).append(index)

    # World-space gradient of the source pixel coordinates gives texels per model unit.
    e = np.stack((pos[:, 1]-pos[:, 0], pos[:, 2]-pos[:, 0]), -1)
    d = np.stack((pixels[:, 1]-pixels[:, 0], pixels[:, 2]-pixels[:, 0]), -1)
    det = d[:, 0, 0]*d[:, 1, 1]-d[:, 0, 1]*d[:, 1, 0]
    good = np.abs(det) > 1e-3
    density = np.full((len(uv), 2), np.nan)
    inverse = np.linalg.inv(d[good])
    jacobian = e[good] @ inverse
    density[good] = 1/np.maximum(np.linalg.norm(jacobian, axis=1), 1e-9)
    area = np.linalg.norm(np.cross(e[..., 0], e[..., 1]), axis=1)/2

    charts = []
    for members in groups.values():
        members = np.array(members)
        low = pixels[members].reshape(-1, 2).min(0)
        high = pixels[members].reshape(-1, 2).max(0)
        box = (max(0.0, float(np.floor(low[0]))-1), max(0.0, float(np.floor(low[1]))-1),
               min(float(width), float(np.ceil(high[0]))+1), min(float(height), float(np.ceil(high[1]))+1))
        valid = members[good[members] & (area[members] > 0)]
        median = [None, None]
        for axis in range(2):
            if len(valid):
                order = valid[np.argsort(density[valid, axis])]
                weight = np.cumsum(area[order])
                median[axis] = float(density[order[np.searchsorted(weight, weight[-1]/2)], axis])
        charts.append({'members': members, 'box': box, 'density': median})
    return charts, pixels


def chart_size(chart, target):
    x0, y0, x1, y1 = chart['box']
    size = []
    for extent, density in zip((x1-x0, y1-y0), chart['density']):
        scale = .25 if density is None else min(1.0, target/density)
        size.append(max(4, int(np.ceil(extent*scale))))
    return size


def coverage(chart, pixels, size):
    """Texels of a resampled chart that its triangles touch, inside the padded tile."""
    w, h = size
    x0, y0, x1, y1 = chart['box']
    local = (pixels[chart['members']]-(x0, y0))*(w/(x1-x0), h/(y1-y0))
    cover = Image.new('L', (w*4, h*4))
    draw = ImageDraw.Draw(cover)
    for tri in local*4:
        draw.polygon([tuple(p) for p in tri], fill=255, outline=255)
    known = np.zeros((h+2*PAD, w+2*PAD), bool)
    known[PAD:PAD+h, PAD:PAD+w] = np.asarray(cover.resize((w, h), Image.Resampling.BOX)) > 0
    if not known.any():
        known[PAD:PAD+h, PAD:PAD+w] = True
    return local, known


def footprint(known):
    """The cells a chart owns: its texels plus the padding ring."""
    grown = np.asarray(Image.fromarray(known.astype(np.uint8)*255).filter(ImageFilter.MaxFilter(2*PAD+1))) > 0
    h, w = grown.shape
    block = np.zeros(((h+CELL-1)//CELL*CELL, (w+CELL-1)//CELL*CELL), bool)
    block[:h, :w] = grown
    return block.reshape(block.shape[0]//CELL, CELL, -1, CELL).any((1, 3))


def runs_of(cells):
    rows = []
    for row in cells:
        edges = np.flatnonzero(np.diff(np.concatenate(([0], row.view(np.int8), [0]))))
        rows.append([(int(a), int(b-a)) for a, b in zip(edges[::2], edges[1::2])])
    return rows


def pack(masks):
    """First fit of irregular cell masks, bottom to top; returns pixel positions or None."""
    cells = SIZE//CELL
    used = [0]*cells
    result = [None]*len(masks)
    order = sorted(range(len(masks)), key=lambda i: (-int(masks[i].sum()), -masks[i].shape[0], i))
    floor = {}
    for index in order:
        mask = masks[index]
        h, w = mask.shape
        if w > cells or h > cells:
            return None
        rows = runs_of(mask)
        legal = (1 << (cells-w+1))-1
        key = mask.tobytes(), mask.shape
        for y in range(floor.get(key, 0), cells-h+1):
            blocked = 0
            for dy, runs in enumerate(rows):
                line = used[y+dy]
                if not line:
                    continue
                for start, length in runs:
                    smear = line >> start
                    done = 1
                    while done < length:
                        step = min(done, length-done)
                        smear |= smear >> step
                        done += step
                    blocked |= smear
                if blocked & legal == legal:
                    break
            free = legal & ~blocked
            if free:
                x = (free & -free).bit_length()-1
                for dy, runs in enumerate(rows):
                    for start, length in runs:
                        used[y+dy] |= ((1 << length)-1) << (x+start)
                result[index] = (x*CELL, y*CELL)
                floor[key] = y
                break
        else:
            return None
    return result


def spread(values, known, steps):
    """Grow known texels into unknown ones so filtering never reaches foreign content."""
    values, known = values.copy(), known.copy()
    for _ in range(steps):
        if known.all():
            break
        total = np.zeros_like(values)
        count = np.zeros(known.shape, np.float32)
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)):
            mask = np.zeros_like(known)
            data = np.zeros_like(values)
            ys, yd = slice(max(0, -dy), known.shape[0]-max(0, dy)), slice(max(0, dy), known.shape[0]-max(0, -dy))
            xs, xd = slice(max(0, -dx), known.shape[1]-max(0, dx)), slice(max(0, dx), known.shape[1]-max(0, -dx))
            mask[yd, xd] = known[ys, xs]
            data[yd, xd] = values[ys, xs]
            total += data*mask[..., None]
            count += mask
        grow = ~known & (count > 0)
        values[grow] = total[grow]/count[grow, None]
        known |= grow
    if not known.all():
        values[~known] = values[known].mean(0)
    return values


def resample(source, box, size):
    channels = [np.asarray(Image.fromarray(source[..., i], 'F').resize(size, Image.Resampling.LANCZOS, box=box))
                for i in range(source.shape[-1])]
    return np.clip(np.stack(channels, -1), 0, 1)


def bilinear(image, uv):
    height, width = image.shape[:2]
    x = np.clip(uv[:, 0]*width-.5, 0, width-1.001)
    y = np.clip((1-uv[:, 1])*height-.5, 0, height-1.001)
    xi, yi = x.astype(int), y.astype(int)
    fx, fy = (x-xi)[:, None], (y-yi)[:, None]
    top = image[yi, xi]*(1-fx)+image[yi, xi+1]*fx
    bottom = image[yi+1, xi]*(1-fx)+image[yi+1, xi+1]*fx
    return top*(1-fy)+bottom*fy


def seam_check(mesh, materials, maps, new_uv, atlas):
    """Sample the same surface points in the source maps and the atlas, near edges as well."""
    barycentric = np.array(((1/3, 1/3, 1/3), (.9, .05, .05), (.05, .9, .05), (.05, .05, .9),
                            (.475, .475, .05), (.475, .05, .475), (.05, .475, .475)))
    result = {}
    for name in materials:
        source = maps[name]['B']
        error = []
        for obj in OBJECTS:
            names = list(mesh[obj+'_matnames'])
            if name not in names:
                continue
            chosen = mesh[obj+'_mat'] == names.index(name)
            old = mesh[obj+'_uv'][chosen].astype(float)
            new = new_uv[obj][chosen]
            for weights in barycentric:
                a = bilinear(source, np.einsum('j,ijk->ik', weights, old))
                b = bilinear(atlas['B'], np.einsum('j,ijk->ik', weights, new))
                error.append(np.abs(a-b).mean(1))
        error = np.concatenate(error)*255
        result[name] = {'samples': len(error), 'mean_abs_error_8bit': round(float(error.mean()), 2),
                        'p99': round(float(np.percentile(error, 99)), 1),
                        'over_40': round(float((error > 40).mean()), 5)}
    return result


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('work', type=Path)
    parser.add_argument('sources', type=Path)
    args = parser.parse_args()
    mesh = np.load(args.work/'mesh.npz')
    materials = json.loads((args.work/'materials.json').read_text(encoding='utf-8'))

    maps, charts, pixel_of, parts = {}, [], {}, {}
    for name in materials:
        uv, pos, origin = [], [], []
        for obj in OBJECTS:
            names = list(mesh[obj+'_matnames'])
            if name not in names:
                continue
            chosen = np.flatnonzero(mesh[obj+'_mat'] == names.index(name))
            uv.append(mesh[obj+'_uv'][chosen].astype(float))
            pos.append(mesh[obj+'_pos'][chosen].astype(float))
            origin.extend((obj, int(i)) for i in chosen)
        maps[name] = load_material(materials[name], args.sources)
        height, width = maps[name]['B'].shape[:2]
        found, pixels = charts_of(np.concatenate(uv), np.concatenate(pos), width, height)
        for chart in found:
            chart['material'] = name
        charts.extend(found)
        pixel_of[name], parts[name] = pixels, origin

    def layout(base):
        inner = [chart_size(c, base*WEIGHT[c['material']]) for c in charts]
        if sum((w+2*PAD)*(h+2*PAD) for w, h in inner) > 4*SIZE**2:
            return inner, None, None
        covered = [coverage(c, pixel_of[c['material']], s) for c, s in zip(charts, inner)]
        return inner, covered, pack([footprint(known) for _, known in covered])

    low, high = 40.0, 600.0
    best = layout(low)
    assert best[2] is not None, 'charts do not fit at the minimum density'
    while high/low > 1.02:
        middle = (low*high)**.5
        trial = layout(middle)
        if trial[2] is None:
            high = middle
        else:
            low, best = middle, trial
    sizes, covered, places = best

    atlas = {'B': np.zeros((SIZE, SIZE, 3), np.float32), 'N': np.zeros((SIZE, SIZE, 3), np.float32),
             'G': np.zeros((SIZE, SIZE, 1), np.float32)}
    atlas['B'][...] = np.array((.70, .64, .55), np.float32)
    atlas['N'][...] = np.array((.5, .5, 1), np.float32)
    atlas['G'][...] = .42
    owner = np.zeros((SIZE, SIZE), bool)
    new_uv = {obj: np.zeros_like(mesh[obj+'_uv'], dtype=np.float64) for obj in OBJECTS}
    for chart, (w, h), (local, known), (x, y) in zip(charts, sizes, covered, places):
        name = chart['material']
        cells = footprint(known)
        mine = np.repeat(np.repeat(cells, CELL, 0), CELL, 1)[:SIZE-y, :SIZE-x]
        ph, pw = mine.shape
        assert not (owner[y:y+ph, x:x+pw] & mine).any(), 'atlas charts overlap'
        owner[y:y+ph, x:x+pw] |= mine
        for kind in atlas:
            tile = np.zeros((h+2*PAD, w+2*PAD, atlas[kind].shape[-1]), np.float32)
            tile[PAD:PAD+h, PAD:PAD+w] = resample(maps[name][kind], chart['box'], (w, h))
            tile = spread(tile, known, 16)
            if kind == 'N':
                vector = tile*2-1
                vector /= np.maximum(np.linalg.norm(vector, axis=-1, keepdims=True), 1e-6)
                tile = vector*.5+.5
            full = np.zeros((ph, pw, atlas[kind].shape[-1]), np.float32)
            th, tw = min(ph, tile.shape[0]), min(pw, tile.shape[1])
            full[:th, :tw] = tile[:th, :tw]
            full[th:] = full[th-1:th]
            full[:, tw:] = full[:, tw-1:tw]
            atlas[kind][y:y+ph, x:x+pw][mine] = full[mine]
        moved = (local+(x+PAD, y+PAD))/SIZE
        moved[..., 1] = 1-moved[..., 1]
        for member, corners in zip(chart['members'], moved):
            obj, index = parts[name][member]
            new_uv[obj][index] = corners
        chart['atlas'] = (x+PAD, y+PAD, w, h)
        chart['area'] = int(mine.sum())

    out = args.work/'textures'
    out.mkdir(parents=True, exist_ok=True)
    for kind, data in atlas.items():
        image = np.rint(np.clip(data, 0, 1)*255).astype(np.uint8)
        Image.fromarray(image[..., 0] if kind == 'G' else image).save(out/f'TSOD_OathRing_{kind}.png')
    np.savez_compressed(args.work/'atlas_uv.npz', **new_uv)

    report = {'size': SIZE, 'padding': PAD, 'cell': CELL, 'base_density_px_per_unit': round(low, 1), 'charts': len(charts),
              'occupied_fraction': round(float(owner.mean()), 4), 'materials': {}}
    for name in materials:
        mine = [c for c in charts if c['material'] == name]
        shown = [[c['atlas'][2+a]/(c['box'][2+a]-c['box'][a])*c['density'][a] for a in range(2)]
                 for c in mine if c['density'][0] is not None]
        report['materials'][name] = {
            'charts': len(mine), 'triangles': len(parts[name]),
            'atlas_share': round(sum(c['area'] for c in mine)/SIZE**2, 4),
            'median_density_px_per_unit': np.round(np.median(shown, axis=0), 1).tolist()}
    for obj in OBJECTS:
        assert new_uv[obj].min() > 0 and new_uv[obj].max() < 1, obj
    report['sample_check_basecolor'] = seam_check(mesh, materials, maps, new_uv, atlas)
    (args.work/'atlas.json').write_text(json.dumps(report, indent=2)+'\n', encoding='utf-8')
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()
