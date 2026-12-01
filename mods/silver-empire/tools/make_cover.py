"""Workshop covers: Empress, Sacred Stars Temple and Oath Ring in the series title layout.

python -X utf8 tools/make_cover.py [--layout wide|banner|square] [--queen calm|smile] [--out FILE]

wide   1920x1080, plate at the lower left, small top title above it (default)
banner 1920x950, black band over the top 130 px for a collection page, no top title
square 1024x1024 uploader preview: close-up of the Empress, the temple upper right and the ring behind her
All inputs come from the art library. The temple is the one painted into the loading background; the ring is
tools/render_cover_ring.py's render of the ring model. Output goes to art/generated/ (not shipped in the mod).
"""
import argparse
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(p / "tools") for p in ROOT.parents if (p / "AGENTS.md").is_file()][:1]
import paths
LIBRARY = paths.library()
SILVER = LIBRARY / '模组' / '白银帝国'
BACKGROUND = SILVER / '图标源图' / '载入画面背景.png'
RING = SILVER / '加工图' / '誓约石环-v03-封面渲染.png'
QUEEN = {'calm': SILVER / '加工图' / '贝尔塞提娅-立绘-平静-透明底.png',
         'smile': SILVER / '加工图' / '贝尔塞提娅-立绘-微笑-透明底.png'}

LAYOUTS = {
    # canvas, plate box, title mid lines, black band height, top title
    # ring: width and bottom as fractions of the art; queen: scale and head top
    'wide': dict(size=(1920, 1080), plate=(48, 720, 948, 1032), mid=(806, 950), band=0, top_title=True,
                 ring=(0.42, 0.94), queen=(1.025, 66)),
    'banner': dict(size=(1920, 950), plate=(48, 600, 948, 910), mid=(686, 830), band=130, top_title=False,
                   ring=(0.31, 0.985), queen=(0.74, 6)),
    # crop_left is a fraction of the spare background width; face_x is the face column on the canvas
    'square': dict(size=(1024, 1024), plate=(52, 676, 972, 984), mid=(762, 906), band=0, top_title=True,
                   ring=(0.47, 700), queen=(1.42, 48), crop_left=0.84, face_x=372),
}
GOLD = (228, 182, 78)
TOP_TITLE, TOP_FONT, TOP_SIZE, TOP_TRACK, TOP_Y = 'Sword of Dawnbreaker', r'C:\Windows\Fonts\segoeuil.ttf', 32, 0.50, 24
TEXT_CN, TEXT_EN = '黎明之剑：白银帝国', 'SoD: Silver Empire'
FONT_CN, FONT_EN = r'C:\Windows\Fonts\simkai.ttf', r'C:\Windows\Fonts\Candara.ttf'
SIZE_CN, SIZE_EN, TRACK_CN, TRACK_EN = 76, 68, 0.06, 0.02
FACE_X = 640            # face centre column in the 1122x1402 portrait


def shade(img, mask, color=(0, 0, 0)):
    return Image.composite(Image.new('RGB', img.size, color), img, mask)


def ramp(size, horizontal, start, end, peak):
    """Mask that falls from peak at `start` to zero at `end` along one axis."""
    length = size[0] if horizontal else size[1]
    line = Image.new('L', (length, 1))
    line.putdata([round(peak * max(0.0, min(1.0, (end - i) / (end - start)))) for i in range(length)])
    if horizontal:
        return line.resize(size)
    return line.rotate(-90, expand=True).resize(size)


def place_ring(art, box_width, right, bottom):
    ring = Image.open(RING).convert('RGBA')
    ring = ring.crop(ring.getchannel('A').getbbox())
    height = round(ring.height * box_width / ring.width)
    ring = ring.resize((box_width, height), Image.LANCZOS)
    # Warm the render towards the painted morning light.
    rgb, alpha = ring.convert('RGB'), ring.getchannel('A')
    rgb = ImageChops.multiply(rgb, Image.new('RGB', rgb.size, (255, 246, 226)))
    rgb = ImageEnhance.Color(rgb).enhance(1.08)
    ring = rgb.convert('RGBA')
    ring.putalpha(alpha)
    x, y = right - box_width, bottom - height
    # Ground shadow so the ring sits on the land instead of floating over it.
    shadow = Image.new('L', art.size, 0)
    ImageDraw.Draw(shadow).ellipse((x - 36, y + height * 0.40, x + box_width + 36, bottom + 40), fill=165)
    art = shade(art, shadow.filter(ImageFilter.GaussianBlur(34)), (18, 26, 16))
    art.paste(ring, (x, y), ring)
    return art


def place_queen(art, queen, scale, face_x, top):
    img = Image.open(queen).convert('RGBA')
    img = img.resize((round(img.width * scale), round(img.height * scale)), Image.LANCZOS)
    x = round(face_x - FACE_X * scale)
    layer = Image.new('RGBA', art.size, (0, 0, 0, 0))
    layer.paste(img, (x, top), img)
    # A soft dark halo separates her pale hair and dress from the white city behind.
    halo = layer.getchannel('A').filter(ImageFilter.GaussianBlur(30)).point(lambda v: v * 120 // 255)
    art = shade(art, halo, (22, 36, 30))
    art.paste(layer, (0, 0), layer)
    return art


def foreground_trees(art, plain):
    """Paint the background's lower right trees back over the ring so it sits behind them."""
    w, h = art.size
    mask = Image.new('L', art.size, 0)
    outline = [(1.0, 0.70), (0.955, 0.745), (0.935, 0.83), (0.905, 0.89), (0.86, 0.93), (0.835, 0.98), (0.82, 1.0), (1.0, 1.0)]
    ImageDraw.Draw(mask).polygon([(round(x * w), round(y * h)) for x, y in outline], fill=255)
    return Image.composite(plain, art, mask.filter(ImageFilter.GaussianBlur(7)))


def compose(width, height, queen, cfg):
    bg = Image.open(BACKGROUND).convert('RGB')
    scale = max(width / bg.width, height / bg.height)
    bg = bg.resize((round(bg.width * scale), round(bg.height * scale)), Image.LANCZOS)
    left = round((bg.width - width) * 0.5)
    art = plain = bg.crop((left, 0, left + width, height))
    # Push the city back: it is the stage, the three subjects are in front of it.
    city = art.filter(ImageFilter.GaussianBlur(1.6))
    city = ImageEnhance.Brightness(city).enhance(0.86)
    art = Image.composite(city, art, ramp(art.size, True, width * 0.38, width * 0.55, 255))
    ring_width, ring_bottom = cfg['ring']
    art = place_ring(art, round(width * ring_width), round(width * 0.968), round(height * ring_bottom))
    art = foreground_trees(art, plain)
    scale, top = cfg['queen']
    art = place_queen(art, queen, scale, width * 0.285, top)
    return art


def compose_square(width, height, queen, cfg):
    bg = Image.open(BACKGROUND).convert('RGB')
    scale = max(width / bg.width, height / bg.height)
    bg = bg.resize((round(bg.width * scale), round(bg.height * scale)), Image.LANCZOS)
    left = round((bg.width - width) * cfg['crop_left'])
    art = bg.crop((left, 0, left + width, height))
    art = ImageEnhance.Brightness(art.filter(ImageFilter.GaussianBlur(1.2))).enhance(0.9)
    ring_width, ring_bottom = cfg['ring']
    art = place_ring(art, round(width * ring_width), width - 14, ring_bottom)
    queen_scale, top = cfg['queen']
    return place_queen(art, queen, queen_scale, cfg['face_x'], top)


def plate_mask(size, box, spread=0, offset=(0, 0)):
    m = Image.new('L', size, 0)
    left, top, right, bottom = box
    ImageDraw.Draw(m).rectangle((left - spread + offset[0], top - spread + offset[1],
                                 right + spread + offset[0], bottom + spread + offset[1]), fill=255)
    return m


def draw_plate(img, box):
    """Drop shadow, outer glow, black face and gold stroke (series plate)."""
    offset = (round(-5 * math.cos(math.radians(30))), round(5 * math.sin(math.radians(30))))
    shadow = plate_mask(img.size, box, 2, offset).filter(ImageFilter.GaussianBlur(19)).point(lambda v: v // 2)
    img = shade(img, shadow)
    glow_mask = plate_mask(img.size, box, 5).filter(ImageFilter.GaussianBlur(7)).point(lambda v: v // 2)
    img = ImageChops.lighter(img, Image.composite(Image.new('RGB', img.size, GOLD),
                                                  Image.new('RGB', img.size, (0, 0, 0)), glow_mask))
    ImageDraw.Draw(img).rectangle(box, fill=(9, 9, 11), outline=GOLD, width=3)
    return img


def draw_tracked(d, cx, text, font, track, fill, mid_y=None, top_y=None, stroke=1):
    extra = font.size * track
    widths = [d.textlength(ch, font=font) for ch in text]
    ink = d.textbbox((0, 0), text, font=font)
    y = top_y - ink[1] if top_y is not None else mid_y - (ink[1] + ink[3]) / 2.0
    x = cx - (sum(widths) + extra * (len(text) - 1)) / 2.0
    for ch, w in zip(text, widths):
        d.text((x, y), ch, font=font, fill=fill, stroke_width=stroke, stroke_fill=fill)
        x += w + extra


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--layout', choices=sorted(LAYOUTS), default='wide')
    ap.add_argument('--queen', choices=sorted(QUEEN), default='smile')
    ap.add_argument('--out')
    a = ap.parse_args()
    cfg = LAYOUTS[a.layout]
    (width, height), band, box = cfg['size'], cfg['band'], cfg['plate']
    build = compose_square if a.layout == 'square' else compose
    art = build(width, height - band, QUEEN[a.queen], cfg)
    img = Image.new('RGB', (width, height), (0, 0, 0))
    img.paste(art, (0, band))
    cx = (box[0] + box[2]) // 2
    if cfg['top_title']:
        img = shade(img, ramp(img.size, False, 0, 120, 150))
    img = draw_plate(img, box)
    d = ImageDraw.Draw(img)
    if cfg['top_title']:
        draw_tracked(d, cx, TOP_TITLE, ImageFont.truetype(TOP_FONT, TOP_SIZE), TOP_TRACK,
                     (255, 255, 255), top_y=TOP_Y, stroke=0)
    draw_tracked(d, cx, TEXT_CN, ImageFont.truetype(FONT_CN, SIZE_CN), TRACK_CN, GOLD, mid_y=cfg['mid'][0])
    draw_tracked(d, cx, TEXT_EN, ImageFont.truetype(FONT_EN, SIZE_EN), TRACK_EN, GOLD, mid_y=cfg['mid'][1])
    out = Path(a.out) if a.out else ROOT / 'art' / 'generated' / f'TSODSilverEmpire_cover_{a.layout}.jpg'
    out.parent.mkdir(parents=True, exist_ok=True)
    for quality in (92, 88, 84):        # the uploader takes previews under 1 MB
        img.save(out, 'JPEG', quality=quality, subsampling=0, optimize=True)
        if out.stat().st_size < 1_000_000:
            break
    print(f'wrote {out} ({img.width}x{img.height}, {out.stat().st_size // 1024} KB, quality {quality})')


if __name__ == '__main__':
    main()
