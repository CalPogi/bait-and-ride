"""The painted sky: python sheet_sky.py OUT_DIR  writes sky-a.png, sky-b.png (sides) and sky-up.png, 1024 px each.

No cloud crosses the edge of a side and the blue depends on the height alone, so the sides fit in any order:
sky-a is front and back, sky-b left and right, sky-up the top (and the bottom, which the sea hides)."""
import math
import pathlib
import sys

import numpy as np
from PIL import Image

SIZE, SS = 1024, 2
# elevation in degrees: colour. The low end is the pale blue the sea fades to
BLUES = [(-90, "#bfeefb"), (0, "#bfeefb"), (8, "#97defa"), (22, "#5cc0f6"), (45, "#2f9bee"), (90, "#1c7fe0")]
LINE, SHADE, LIGHT = "#4a8fd4", "#b9ddf8", "#ffffff"
# clouds: (azimuth, elevation of the flat base, width, puffs, mirrored), degrees. Low ones are small, as if far off
SHAPES = {
    "big": [(-.40, .07, .10), (-.22, .15, .16), (.03, .22, .21), (.25, .13, .15), (.41, .06, .09)],
    "long": [(-.42, .05, .07), (-.24, .09, .11), (-.03, .11, .13), (.18, .08, .10), (.38, .05, .08)],
    "puff": [(-.30, .10, .15), (.02, .20, .24), (.31, .10, .16)],
}
SIDES = {
    "sky-a": [(-22, 20, 25, "big", 0), (19, 31, 17, "puff", 1), (24, 9, 17, "long", 0), (-4, 7, 9, "puff", 0), (-35, 6, 9, "long", 1)],
    "sky-b": [(17, 17, 27, "big", 1), (-21, 28, 19, "long", 0), (-27, 9, 13, "puff", 1), (-7, 6, 12, "long", 1), (35, 6, 8, "puff", 0)],
}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32)


def blue(el):
    xs = [e for e, _ in BLUES]
    cs = np.array([rgb(c) for _, c in BLUES])
    return np.stack([np.interp(el, xs, cs[:, i]) for i in range(3)], -1).astype(np.float32)


def shape(x, y, puffs):
    """Distance to the cloud's edge, below 0 inside: round puffs on a flat, soft-cornered base. Width is 1."""
    d = np.full_like(x, 9)
    for cx, cy, r in puffs:
        d = np.minimum(d, np.hypot(x - cx, y - cy) - r)
    x0, x1 = puffs[0][0], puffs[-1][0]
    base = np.hypot(np.maximum(0, np.maximum(x0 - x, x - x1)), y - .035) - .035
    return np.minimum(np.maximum(d, -y), base)


def side(clouds):
    n = SIZE * SS
    t = (np.arange(n, dtype=np.float32) + .5) / n * 2 - 1
    X, Y = np.meshgrid(t, -t)
    im = blue(np.degrees(np.arctan2(Y, np.hypot(X, 1))))
    for az, el, wide, kind, flip in clouds:
        a, e = math.radians(az), math.radians(el)
        c = np.array([math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)])
        r = np.array([math.cos(a), 0, -math.sin(a)])
        u = np.cross(c, r)
        w = 2 * math.tan(math.radians(wide / 2))
        z = X * c[0] + Y * c[1] + c[2]
        x, y = (X * r[0] + r[2]) / z / w * (-1 if flip else 1), (X * u[0] + Y * u[1] + u[2]) / z / w
        near = (np.abs(x) < .62) & (y > -.1) & (y < .6)
        x, y = x[near], y[near]
        p = SHAPES[kind]
        d = shape(x, y, p)
        lit = np.min([np.hypot(x - cx + .012, y - cy - .055) - r * .93 for cx, cy, r in p], 0)  # lit from the upper left, scalloped shade below
        px = .9 / (wide / 90 * n)
        ink = .0035 + .035 / wide  # one line width on the sky, whatever the cloud's size
        cover = lambda q: np.clip(.5 - q / px / 2, 0, 1)[:, None]
        far = min(1, .65 + el / 40)  # low clouds fade into the haze
        col = rgb(SHADE) + (rgb(LIGHT) - rgb(SHADE)) * cover(lit)
        old = im[near]
        new = old + (rgb(LINE) - old) * cover(d - ink) * .9
        new = new + (col - new) * cover(d)
        im[near] = old + (new - old) * far
    return Image.fromarray(np.clip(im + .5, 0, 255).astype(np.uint8)).resize((SIZE, SIZE), Image.LANCZOS)


def up():
    t = (np.arange(SIZE, dtype=np.float32) + .5) / SIZE * 2 - 1
    X, Y = np.meshgrid(t, t)
    return Image.fromarray((blue(np.degrees(np.arctan2(1, np.hypot(X, Y)))) + .5).astype(np.uint8))


if __name__ == "__main__":
    out = pathlib.Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name, clouds in SIDES.items():
        side(clouds).save(out / f"{name}.png", optimize=True)
    up().save(out / "sky-up.png", optimize=True)
