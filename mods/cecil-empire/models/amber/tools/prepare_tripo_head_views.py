"""Crop the approved turnarounds at matching scale for a separate Tripo head."""

from collections import deque
from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFilter


WIDTH, HEIGHT = 296, 248
VIEWS = {
    'front': ('55', (511, 184), [(414, 338), (443, 342), (465, 350), (487, 350),
                                (517, 351), (543, 347), (560, 343), (587, 341), (609, 337)]),
    'left': ('50', (546, 196), [(432, 349), (472, 362), (500, 367), (532, 358),
                               (571, 350), (616, 350), (651, 395), (700, 393)]),
    'back': ('58', (512, 198), [(417, 342), (454, 354), (479, 353), (498, 383),
                               (528, 391), (551, 354), (576, 350), (607, 340)]),
}


def cutout(image, center, edge):
    x, crown = center
    left, top = x - WIDTH // 2, crown - 29
    crop = image.crop((left, top, left + WIDTH, top + HEIGHT)).convert('RGB')
    rgb = crop.load()
    opacity = Image.new('L', crop.size, 255)
    alpha = opacity.load()
    pending = deque([(x, y) for x in range(WIDTH) for y in (0, HEIGHT - 1)] +
                    [(x, y) for y in range(HEIGHT) for x in (0, WIDTH - 1)])
    while pending:
        cx, cy = pending.popleft()
        if alpha[cx, cy] == 0 or max(rgb[cx, cy]) > 8:
            continue
        alpha[cx, cy] = 0
        pending.extend((nx, ny) for nx, ny in ((cx-1, cy), (cx+1, cy), (cx, cy-1), (cx, cy+1))
                       if 0 <= nx < WIDTH and 0 <= ny < HEIGHT)
    boundary = [(px - left, py - top) for px, py in edge]
    ImageDraw.Draw(opacity).polygon([(0, boundary[0][1]), *boundary,
                                     (WIDTH, boundary[-1][1]), (WIDTH, HEIGHT), (0, HEIGHT)], fill=0)
    crop.putalpha(opacity.filter(ImageFilter.GaussianBlur(.32)))
    scaled = crop.resize((888, 744), Image.Resampling.LANCZOS)
    result = Image.new('RGBA', (960, 960))
    result.alpha_composite(scaled, (36, 99))
    return result


def prepare(reference, output):
    output.mkdir(parents=True, exist_ok=True)
    for view, (seconds, center, edge) in VIEWS.items():
        path, = reference.glob(f'*06_43_{seconds} PM.png')
        cutout(Image.open(path), center, edge).save(output / f'amber-head-{view}.png')


if __name__ == '__main__':
    prepare(*(Path(argument) for argument in sys.argv[1:]))
