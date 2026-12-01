"""Pack the approved face artwork, neutral sides, and hair into the unit atlas."""

from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


FACE_BOX = (441, 224, 582, 362)
FACE_TILE = (3092, 28, 972, 940)
HAIR_TILE = (3092, 1024, 972, 476)
SKIN_TILE = (3092, 1550, 972, 476)
BODY_SCALE = .75
ATLAS_SIZE = 4096


def rgba_mask(size, polygon, blur):
    mask = Image.new('L', size)
    ImageDraw.Draw(mask).polygon(polygon, fill=255)
    return mask.filter(ImageFilter.GaussianBlur(blur))


def head_atlas(front, old_albedo, output):
    atlas = Image.new('RGB', (ATLAS_SIZE, ATLAS_SIZE), (38, 37, 34))
    body = Image.open(old_albedo).convert('RGB').resize((3072, 3072), Image.Resampling.LANCZOS)
    atlas.paste(body, (0, 0))

    reference = Image.open(front).convert('RGB')
    face = reference.crop(FACE_BOX)
    x0, y0, _, _ = FACE_BOX
    face_outline = [(490, 238), (514, 238), (525, 251), (531, 268), (541, 273), (550, 281),
                    (557, 293), (554, 311), (550, 323), (544, 332), (532, 341), (515, 349),
                    (495, 347), (484, 340), (475, 331), (472, 321), (470, 309), (470, 282),
                    (475, 270), (482, 260), (484, 253)]
    mask = rgba_mask(face.size, [(x - x0, y - y0) for x, y in face_outline], 2.2)
    backing = Image.new('RGB', face.size, (207, 174, 156))
    backing.paste(face, mask=mask)
    _, _, w, h = FACE_TILE
    atlas.paste(backing.resize((w, h), Image.Resampling.BICUBIC), FACE_TILE[:2])

    # Subtle longitudinal variations are aligned to the direction of each lock.
    _, _, w, h = HAIR_TILE
    cross, along = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    ribbons = (.53 * np.sin(2 * np.pi * (8 * cross + .12 * np.sin(7 * along)))
               + .26 * np.sin(2 * np.pi * (23 * cross + .22 * along))
               + .11 * np.sin(2 * np.pi * (91 * cross + .32 * along)))
    satin = (.60 + .20 * np.cos(2 * np.pi * 4 * cross)) * (4.0 + 17 * np.exp(-((along - .40 - cross * .10) / .25)**2))
    gray = 17 + 11.8 * ribbons + satin + 2.7 * np.cos(2 * np.pi * (49 * cross + .16 * along))
    hair = np.stack((gray * 1.13, gray * 1.07, gray * .90), axis=2)
    atlas.paste(Image.fromarray(hair.astype(np.uint8)), HAIR_TILE[:2])

    _, _, w, h = SKIN_TILE
    u, v = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    rose = np.exp(-((u - .44) / .33)**2 - ((v - .53) / .31)**2)
    ear = np.stack([213 - 33*rose, 169 - 49*rose, 145 - 41*rose], axis=2).astype(np.uint8)
    atlas.paste(Image.fromarray(ear), SKIN_TILE[:2])
    draw = ImageDraw.Draw(atlas)
    draw.rectangle((3120, 2140, 3350, 2350), fill=(30, 61, 64))
    draw.rectangle((3390, 2140, 3520, 2350), fill=(43, 30, 24))
    atlas.save(output)


if __name__ == '__main__':
    head_atlas(*(Path(arg) for arg in sys.argv[1:]))
