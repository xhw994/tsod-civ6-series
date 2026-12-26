"""Tint mask of a Gorgon atlas, derived from its baked base colour.

Official unit convention: 255 on painted body panels, 0 on lights, trim, glass and mechanical parts.
The two painted hull materials are tinted; the culture's vehicle tint in Units.artdef supplies the colour.
"""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageFilter

PAINTED = ((107, 117, 128), (178, 185, 195))   # MAT_CAD_HullDark, MAT_CAD_HullSilver as baked
GUTTER = (41, 48, 58)                          # atlas fill between UV islands
TOLERANCE = 30                                 # sum of the absolute channel differences
BLEED = 4                                      # pixels the mask runs into the fill, for the mip levels


def _near(rgb: np.ndarray, colour) -> np.ndarray:
    return np.abs(rgb - np.array(colour, dtype=np.int32)).sum(axis=-1) <= TOLERANCE


def make_tint_mask(base_color: Image.Image) -> Image.Image:
    rgb = np.asarray(base_color.convert("RGB"), dtype=np.int32)
    painted = np.zeros(rgb.shape[:2], dtype=bool)
    for colour in PAINTED:
        painted |= _near(rgb, colour)
    grown = Image.fromarray(np.where(painted, 255, 0).astype(np.uint8), mode="L")
    grown = grown.filter(ImageFilter.MaxFilter(2 * BLEED + 1))
    out = painted | ((np.asarray(grown) > 0) & _near(rgb, GUTTER))
    return Image.fromarray(np.where(out, 255, 0).astype(np.uint8), mode="L")
