"""Paint the shared Oath Ring Landmark atlas. Run with standard Python and Pillow."""

from math import cos, sin
from pathlib import Path
import sys

SIZE = 512
TILES = (
    'ivory', 'shadow', 'gold', 'jade',
    'leaf', 'water', 'foliage', 'stone_trim',
    'forest_flag', 'blue_flag', 'red_flag', 'violet_flag',
    'ochre_flag', 'ivory_flag', 'crest', 'beam',
)


def make_atlas(output):
    import numpy as np
    from PIL import Image, ImageDraw, ImageFilter

    output.mkdir(parents=True, exist_ok=True)
    x, y = np.meshgrid(np.linspace(0, 1, SIZE), np.linspace(0, 1, SIZE))
    rng = np.random.default_rng(76)
    noise = np.asarray(Image.fromarray(rng.integers(0, 255, (15, 15), dtype=np.uint8))
                       .resize((SIZE, SIZE), Image.Resampling.BICUBIC)) / 255.0 - 0.5
    fine = rng.normal(0, 1, (SIZE, SIZE))
    atlas = {kind: Image.new('RGB', (SIZE * 4, SIZE * 4)) for kind in ('B', 'N', 'G')}

    def paint(rgb, value, relief, gloss):
        color = np.broadcast_to(np.asarray(rgb, dtype=float), (SIZE, SIZE, 3)).copy()
        color += np.broadcast_to(value, x.shape)[..., None]
        height = np.broadcast_to(relief, x.shape).astype(float).copy()
        return Image.fromarray(np.uint8(color.clip(0, 255))), height, gloss

    def smooth_mask(draw_lines):
        mask = Image.new('L', (SIZE, SIZE))
        draw_lines(ImageDraw.Draw(mask))
        return mask

    def illuminate(image, mask, core, halo=(80, 154, 84), radius=13):
        wash = mask.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: min(255, v * 2))
        image.paste(halo, mask=wash)
        image.paste(core, mask=mask)

    stone_veins = np.exp(-np.abs(np.sin(2 * np.pi * (1.7 * x + 1.15 * y + .19 * np.sin(8*y) + .12*noise))) * 15)
    for index, tile in enumerate(TILES):
        if tile in {'ivory', 'shadow', 'stone_trim', 'beam'}:
            rgb = {'ivory': (223, 213, 182), 'shadow': (170, 155, 121),
                   'stone_trim': (237, 224, 190), 'beam': (220, 209, 181)}[tile]
            image, height, gloss = paint(rgb, 14*noise + 1.7*fine - 9*stone_veins,
                                         0.8*noise + .10*fine - .20*stone_veins, .19)
            if tile == 'beam':
                d = ImageDraw.Draw(image)
                d.rectangle((0, 124, SIZE, 388), fill=(159, 146, 112))
                d.rectangle((0, 146, SIZE, 366), fill=(39, 81, 66))
                d.rectangle((0, 145, SIZE, 155), fill=(201, 153, 81))
                d.rectangle((0, 354, SIZE, 364), fill=(231, 188, 105))
                for cx in range(64, 512, 128):
                    d.polygon(((cx-48, 250), (cx, 210), (cx+48, 250), (cx, 290)), outline=(143, 171, 113), width=5)
                    d.line((cx-38, 250, cx+38, 250), fill=(211, 170, 92), width=4)
                    d.ellipse((cx-7, 243, cx+7, 257), fill=(237, 224, 141))
        elif tile == 'gold':
            image, height, gloss = paint((193, 141, 61), 13*noise + 1.2*fine + 14*np.cos(2*np.pi*y), .25*noise, .56)
        elif tile == 'foliage':
            rib = np.exp(-((x-.25)*38)**2) * .62
            veins = .14*np.exp(-np.abs(np.sin(34*y + 42*np.abs(x-.25))) * 13)
            image, height, gloss = paint((93, 137, 52), 42*(.5-y) + 16*noise + 14*rib + 12*veins + 2*fine,
                                         .5*rib + veins + .13*noise, .27)
            canopy = Image.new('RGB', (SIZE//2, SIZE), (45, 73, 30))
            relief = Image.new('L', canopy.size, 44)
            brush = ImageDraw.Draw(canopy)
            relief_brush = ImageDraw.Draw(relief)
            leaf_rng = np.random.default_rng(449)
            for _ in range(385):
                cx = leaf_rng.uniform(-15,SIZE/2+15)
                cy = leaf_rng.uniform(-15,SIZE+15)
                angle = leaf_rng.uniform(0,6.283)
                length = leaf_rng.uniform(10,27)
                shade = leaf_rng.integers(0,45).item()
                ax,ay = cos(angle),sin(angle)
                points = [(cx+length*(s*ax-t*ay),cy+length*(s*ay+t*ax))
                          for s,t in ((-1,0),(-.35,-.34),(.33,-.32),(1,0),(.28,.31),(-.42,.27))]
                brush.polygon(points, fill=(61+shade,97+shade,35+shade//2))
                brush.line((points[0],(cx+.59*length*ax,cy+.59*length*ay)),
                           fill=(84+shade,115+shade,48+shade//2),width=1)
                relief_brush.polygon(points,fill=78+2*shade)
            image.paste(canopy,(SIZE//2,0))
            height[:,SIZE//2:] = np.asarray(relief.filter(ImageFilter.GaussianBlur(1.2)))/180
        elif tile in {'jade', 'leaf', 'crest'}:
            image, height, gloss = paint((24, 77, 59), 27*noise + 16*(1-y) + 2*fine, .8*noise, .43)
            if tile in {'leaf', 'crest'}:
                def botanical(d):
                    d.line([(256, 454), (248, 350), (265, 223), (256, 67)], fill=255, width=12)
                    for offset, spread in ((0, 116), (71, 97), (137, 74)):
                        for sign in (-1, 1):
                            a = (253, 362-offset)
                            b = (256+sign*spread, 257-offset)
                            d.line([a, (256+sign*spread*.57, 326-offset), b], fill=255, width=8)
                            d.polygon([b, (b[0]-sign*12, b[1]+32), (b[0]-sign*41, b[1]+47),
                                       (b[0]-sign*30, b[1]+15)], fill=225)
                    d.polygon([(256, 60), (232, 112), (256, 152), (280, 112)], fill=244)
                marks = smooth_mask(botanical)
                illuminate(image, marks, (244, 240, 162), (113, 192, 84), 18)
                height += np.asarray(marks.filter(ImageFilter.GaussianBlur(2))) / 320
        elif tile == 'water':
            radius = np.sqrt((x-.5)**2 + (y-.5)**2)
            waves = np.sin(175*x + 63*y + 8*np.sin(37*y) + 11*noise) * np.cos(89*y-26*x+10*noise)
            caustic = np.maximum(0, waves-.63)**2 * 87
            image, height, gloss = paint((28, 116, 111), 57*(.48-radius) + 28*noise + caustic,
                                         .40*waves + .4*noise, .60)
            draw = ImageDraw.Draw(image)
            for radius_pixels, color in ((196, (74, 146, 125)), (183, (68, 139, 119)), (42, (101, 164, 129))):
                draw.ellipse((256-radius_pixels, 256-radius_pixels, 256+radius_pixels, 256+radius_pixels), outline=color, width=3)
        else:
            flag_palette = ((35, 94, 73), (39, 78, 109), (112, 48, 54), (73, 59, 99), (153, 102, 47), (198, 186, 149))
            art = index-8
            fold = 10*np.cos(2*np.pi*(3.3*x + .1*y)) + 9*noise + 2*fine
            weave = .25*np.sin(x*900)*np.cos(y*970)
            image, height, gloss = paint(flag_palette[art], fold, .35*np.cos(2*np.pi*3.3*x)+weave, .13)
            d = ImageDraw.Draw(image)
            trim = (218, 176, 104) if art != 5 else (57, 104, 84)
            for px in (51, 460):
                d.line((px, 0, px, 512), fill=trim, width=8)
            d.polygon([(256, 112), (365, 234), (256, 366), (147, 234)], outline=trim, width=10)
            # Fictional heraldry based on paired leaves and circles.
            for side in (-1, 1):
                d.polygon([(256, 312), (256+side*(72+4*art), 220), (256+side*34, 201-art*6),
                           (256, 249)], fill=trim)
            d.ellipse((239, 153, 273, 186), fill=trim)
            d.line((65, 413, 447, 413), fill=trim, width=6)

        grad_y, grad_x = np.gradient(height)
        normal = np.stack((-grad_x*.95, grad_y*.95, np.ones_like(grad_x)), -1)
        normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
        normal = Image.fromarray(np.uint8(np.rint((normal*.5 + .5)*255)))
        gloss_value = np.uint8(np.clip((gloss + .025*noise) * 255, 0, 255))
        gloss_map = Image.fromarray(gloss_value).convert('RGB')
        anchor = (index % 4 * SIZE, index // 4 * SIZE)
        for kind, tile_image in (('B', image), ('N', normal), ('G', gloss_map)):
            atlas[kind].paste(tile_image, anchor)

    for kind, image in atlas.items():
        stem = output / f'TSOD_OathRing_{kind}'
        image.save(stem.with_suffix('.png'))
        image.save(stem.with_suffix('.tga'))


if __name__ == '__main__':
    make_atlas(Path(sys.argv[1]))
