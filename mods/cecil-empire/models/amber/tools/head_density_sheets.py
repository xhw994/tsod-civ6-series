"""Build consistent close-up sheets from the head density renders."""

import json
from pathlib import Path
import sys

from PIL import Image, ImageDraw

from make_review_sheets import label


def make_sheets(folder):
    counts = json.loads((folder / 'counts.json').read_text(encoding='utf-8'))
    order = [tag for tag in ('original', '64k', '32k', '16k', '8k', '4k', 'smart') if tag in counts]
    names = {'original': '高模', 'smart': 'Smart Mesh'}
    panels = (('front', (240, 300, 680, 731)), ('angle', (170, 240, 710, 768)),
              ('side', (46, 290, 590, 823)))
    width, height = 285, 284
    for mode, description in (('color', '贴图'), ('clay', '灰模')):
        canvas = Image.new('RGB', (22+width*len(order), 94+height*len(panels)), '#191c20')
        draw = ImageDraw.Draw(canvas)
        label(draw, f'琥珀头部 · {description} · 三角面数', (18, 17), 23, bold=True)
        for col, tag in enumerate(order):
            x = 11 + col * width
            caption = f'{names[tag]} · {counts[tag]:,}' if tag in names else f'{counts[tag]:,}'
            label(draw, caption, (x+width//2, 66), 20, anchor='mm')
            for row, (view, box) in enumerate(panels):
                y = 85 + row * height
                path = folder / f'{tag}-{view}-{mode}.png'
                tile = Image.open(path).convert('RGBA').crop(box).resize((width-8, height-8), Image.Resampling.LANCZOS)
                draw.rectangle((x, y, x+width-8, y+height-8), fill='#0b0d10')
                canvas.paste(tile, (x, y), tile)
        canvas.save(folder / f'amber-density-{mode}.jpg', quality=94, subsampling=0)


if __name__ == '__main__':
    make_sheets(Path(sys.argv[1]))
