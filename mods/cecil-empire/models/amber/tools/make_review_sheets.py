"""Compare matching cameras and normalize the turnaround by figure height."""

import json
from pathlib import Path
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont


def _load_paths():
    import sys
    from pathlib import Path
    here = Path(__file__).resolve()
    for parent in here.parents:
        if (parent / "AGENTS.md").is_file() and (parent / "tools" / "paths.py").is_file():
            tool = str(parent / "tools")
            if tool not in sys.path:
                sys.path.insert(0, tool)
            import paths
            return paths
    raise SystemExit("series repo not found")


paths = _load_paths()



FONT = paths.win_font("msyh.ttc")
FONT_BOLD = paths.win_font("msyhbd.ttc")
INK = '#e1e3e3'
MUTED = '#a9b5b9'
CARD = '#111517'
BACKGROUND = '#1a2124'
REFERENCE = {
    'front': 'ChatGPT Image Jun 2, 2026, 06_43_55 PM.png',
    'left': 'ChatGPT Image Jun 2, 2026, 06_43_50 PM.png',
    'back': 'ChatGPT Image Jun 2, 2026, 06_43_58 PM.png',
}


def paste_center(sheet, image, left, top, width, height):
    rgba = image.convert('RGBA')
    rgba.thumbnail((width, height), Image.Resampling.LANCZOS)
    sheet.paste(rgba, (left + (width - rgba.width) // 2, top + (height - rgba.height) // 2), rgba)


def crop_reference(path):
    image = Image.open(path).convert('RGB')
    pixels = np.asarray(image).max(axis=2)
    _, components, stats, _ = cv2.connectedComponentsWithStats((pixels > 8).astype(np.uint8))
    main = 1 + np.argmax(stats[1:, 4])
    mask = Image.fromarray(((components == main) * 255).astype(np.uint8))
    image.putalpha(mask)
    return image.crop(mask.getbbox())


def crop_render(path):
    image = Image.open(path).convert('RGBA')
    opaque = image.getchannel('A').point(lambda x: 255 if x > 127 else 0)
    return image.crop(opaque.getbbox())


def label(draw, text, point, size, bold=False, color=INK, anchor='la'):
    draw.text(point, text, font=ImageFont.truetype(FONT_BOLD if bold else FONT, size), fill=color, anchor=anchor)


def face_sheet(ref_root, review):
    canvas = Image.new('RGB', (1472, 596), BACKGROUND)
    draw = ImageDraw.Draw(canvas)
    label(draw, '琥珀 · 脸部还原', (32, 20), 34, bold=True)
    columns = [
        ('正面参考', Image.open(ref_root / REFERENCE['front']).crop((414, 178, 624, 388))),
        ('Tripo 初模', Image.open(review / 'high-face.png').crop((142, 143, 756, 757))),
        ('Blender 修整', Image.open(review / 'face.png').crop((142, 143, 756, 757))),
    ]
    for index, (title, image) in enumerate(columns):
        left = 32 + 474 * index
        draw.rectangle((left, 80, left + 458, 537), fill='#050505')
        paste_center(canvas, image.resize((458, 458), Image.Resampling.LANCZOS), left, 80, 458, 458)
        label(draw, title, (left + 229, 551), 22, color=MUTED, anchor='ma')
    canvas.save(review / 'amber-face-comparison.jpg', quality=95, subsampling=0)


def turnaround_sheet(ref_root, review):
    canvas = Image.new('RGB', (1360, 1008), BACKGROUND)
    draw = ImageDraw.Draw(canvas)
    label(draw, '琥珀 · 三视图对照', (26, 18), 32, bold=True)
    dimensions = {}
    for index, (key, title) in enumerate((('front', '正面'), ('left', '左侧'), ('back', '背面'))):
        left = 26 + 442 * index
        label(draw, title, (left + 212, 70), 23, anchor='ma')
        ref = crop_reference(ref_root / REFERENCE[key])
        model = crop_render(review / f'{key}.png')
        dimensions[key] = {
            'reference_width_over_height': round(ref.width / ref.height, 4),
            'blender_width_over_height': round(model.width / model.height, 4),
        }
        for row, (subtitle, image) in enumerate((('参考', ref), ('Blender', model))):
            top = 108 + 438 * row
            draw.rectangle((left, top, left + 426, top + 422), fill=CARD)
            label(draw, subtitle, (left + 13, top + 12), 17, color=MUTED)
            scale = 397 / image.height
            image = image.resize((round(image.width * scale), 397), Image.Resampling.LANCZOS)
            paste_center(canvas, image, left, top + 12, 426, 397)
    canvas.save(review / 'amber-turnaround-comparison.jpg', quality=94, subsampling=0)
    (review / 'silhouette-ratios.json').write_text(json.dumps(dimensions, indent=2), encoding='utf-8')


def tripo_head_sheet(folder):
    canvas = Image.new('RGB', (1500, 1084), BACKGROUND)
    draw = ImageDraw.Draw(canvas)
    for index, (view, title) in enumerate((('front', '正面'), ('left', '左侧'), ('back', '背面'))):
        x = 20 + index * 492
        label(draw, title, (x+238, 28), 28, anchor='mm')
        inputs = ((folder / f'amber-head-{view}.png', '三视图参考'),
                  (folder / f'review/polished-{view}.png', 'Tripo 独立头部 · Blender 修整'))
        for row, (path, caption) in enumerate(inputs):
            y = 57 + row * 509
            draw.rectangle((x, y, x+476, y+470), fill='#08090a')
            paste_center(canvas, crop_render(path), x+15, y+17, 446, 436)
            label(draw, caption, (x+238, y+488), 18, color=MUTED, anchor='mm')
    canvas.save(folder / 'amber-head-comparison.jpg', quality=95, subsampling=0)


if __name__ == '__main__':
    if sys.argv[1] == '--tripo-head':
        tripo_head_sheet(Path(sys.argv[2]))
    else:
        reference_dir, review_dir = (Path(arg) for arg in sys.argv[1:])
        face_sheet(reference_dir, review_dir)
        turnaround_sheet(reference_dir, review_dir)
