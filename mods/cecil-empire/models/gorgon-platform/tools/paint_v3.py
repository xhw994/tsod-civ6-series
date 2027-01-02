"""Bring the baked steel up to the brightness of official vehicle textures, whose painted panels are light and almost not metallic.

The game multiplies base colour by the tint and takes metalness off the diffuse light; the baked v3 steel came out three to six times too dark.
"""
import numpy as np
from PIL import Image

PAINT = (2.7, 0.05)                             # gain on the linear base colour, new metalness: where the tint mask is white
BARE = (1.15, 0.35)                             # gain, factor on the metalness: everywhere else


def grade(base, metal, mask, paint=PAINT, bare=BARE):
    """Display-encoded base colour (h, w, 3) and metalness and tint mask (h, w), all 0..1; returns the new base colour and metalness."""
    lin = np.where(base <= 0.04045, base / 12.92, ((base + 0.055) / 1.055) ** 2.4)
    lin = np.clip(lin * (bare[0] + (paint[0] - bare[0]) * mask[..., None]), 0, 0.9)
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055), metal * bare[1] * (1 - mask) + paint[1] * mask


def grade_images(base, metal, mask):
    """The same on PIL images; metalness and mask are brought to the size of the base colour."""
    size = base.size
    color, *grey = (np.asarray(im.resize(size), dtype=float) / 255 for im in (base.convert("RGB"), metal.convert("L"), mask.convert("L")))
    return tuple(Image.fromarray((v * 255).round().astype(np.uint8)) for v in grade(color, *grey))
