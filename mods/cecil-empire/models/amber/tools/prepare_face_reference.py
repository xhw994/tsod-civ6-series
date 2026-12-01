"""Register the approved front-view face to the Blender face camera."""

from pathlib import Path
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter


CAMERA_SIZE = (880, 880)
LEFT_ARC = [(316, 534), (326, 542), (339, 547), (351, 546), (366, 540),
            (378, 532), (388, 522), (394, 512), (397, 500)]
RIGHT_ARC = [(473, 499), (478, 511), (489, 524), (502, 536), (516, 545),
             (530, 548), (543, 546), (555, 539), (565, 530), (574, 518), (580, 505)]
VISIBLE_SKIN = [(381, 362), (448, 353), (459, 376), (479, 426), (493, 452),
                (521, 466), (566, 477), (580, 499), (565, 538), (554, 567),
                (535, 602), (509, 629), (478, 646), (445, 652), (408, 644),
                (377, 630), (354, 607), (340, 582), (326, 554), (310, 533),
                (323, 513), (339, 499), (350, 478), (360, 449), (371, 409)]


def polygon_mask(points):
    mask = Image.new('L', CAMERA_SIZE)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    return mask


def register_face(reference, unlit, output):
    image = Image.open(reference).convert('RGB')
    base = Image.open(unlit).convert('RGBA')
    if image.size != (1024, 1536) or base.size != CAMERA_SIZE:
        raise ValueError('Expected the 1024x1536 turnaround and 880x880 CAM-face render.')
    output.mkdir(parents=True, exist_ok=True)

    # Anchors: iris centers, nose tip, mouth corners and the chin in both views.
    ref = np.float32([(488, 292), (533, 291), (511, 314), (500, 325),
                      (527, 325), (514, 347), (505, 246)])
    model = np.float32([(360, 483), (509, 484), (437, 554), (400, 600),
                        (480, 596), (449, 651), (423, 367)])
    design = np.column_stack([ref, np.ones(len(ref))])
    transform = np.linalg.lstsq(design, model, rcond=None)[0].T
    projected = cv2.warpAffine(np.asarray(image), transform, CAMERA_SIZE, flags=cv2.INTER_CUBIC)

    # Keep the Blender model's hairline and silhouette. The facial features come
    # from the original turnaround, fading into the existing atlas at the edge.
    area = np.asarray(polygon_mask(VISIBLE_SKIN).filter(ImageFilter.GaussianBlur(8)), dtype=np.float32) / 255
    skin = projected.astype(np.float32) / 255
    skin_like = np.clip((skin[:, :, 0] - .34) / .18, 0, 1)
    features = polygon_mask([(342, 437), (391, 424), (420, 446), (437, 465),
                             (461, 448), (506, 431), (554, 462), (564, 491),
                             (553, 516), (477, 523), (445, 510), (410, 518),
                             (350, 515), (327, 494)])
    details = np.asarray(features.filter(ImageFilter.GaussianBlur(5)), dtype=np.float32) / 255

    shape = Image.new('L', CAMERA_SIZE)
    draw = ImageDraw.Draw(shape)
    draw.line(LEFT_ARC, fill=255, width=19, joint='curve')
    draw.line(RIGHT_ARC, fill=255, width=21, joint='curve')
    soft_shape = shape.filter(ImageFilter.GaussianBlur(3))
    surface_mask = Image.new('L', CAMERA_SIZE)
    surface_draw = ImageDraw.Draw(surface_mask)
    surface_draw.line(LEFT_ARC, fill=255, width=37, joint='curve')
    surface_draw.line(RIGHT_ARC, fill=255, width=36, joint='curve')
    surface_mask = surface_mask.filter(ImageFilter.GaussianBlur(4))
    surface_mask.save(output / 'face-shape-mask.png')
    inpainted = cv2.inpaint(np.asarray(base.convert('RGB')), np.asarray(shape), 7, cv2.INPAINT_TELEA)
    mask = np.maximum(area * np.maximum(skin_like, details), np.asarray(soft_shape) / 255)
    rgb_alpha = np.clip(skin_like + details, 0, 1)[:, :, None]
    rgb = (projected * rgb_alpha + inpainted * (1 - rgb_alpha)).astype(np.uint8)
    patch = Image.fromarray(rgb)
    patch.putalpha(Image.fromarray(np.round(mask * 255).astype(np.uint8)))
    patch.save(output / 'face-reference-patch.png')
    base.alpha_composite(patch)
    base.save(output / 'face-registration-check.png')


if __name__ == '__main__':
    register_face(*(Path(arg) for arg in sys.argv[1:]))
