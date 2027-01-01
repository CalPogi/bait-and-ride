"""Cut a sprite off a flat #FF00FF picture, keeping purple and pink paint inside it whole.

Usage: key_layers.py <in> <out> <x0> <x1>
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

src, out, x0, x1 = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
im = Image.open(src).convert("RGB")
im = im.crop((x0, 0, x1, im.height))
im = im.resize((im.width * 2, im.height * 2), 3)
a = np.asarray(im).astype(float)
key = np.array([255, 0, 255])
d = np.sqrt(((a - key) ** 2).sum(2))

# Only near-pure key colour is background; the paint inside is never that close.
bg = Image.fromarray(((d < 32) * 255).astype("uint8"))
# Transparency is allowed only within a few pixels of the background.
near = np.asarray(bg.filter(ImageFilter.MaxFilter(9))) > 0
al = np.where(near, np.clip((d - 32) / 170, 0, 1), 1.0)
c = np.clip((a - (1 - al[..., None]) * key) / np.maximum(al[..., None], 0.2), 0, 255)
# The outline is dark, so edge pixels never keep a pink tint.
e = near & (c[..., 0] > c[..., 1] + 20) & (c[..., 2] > c[..., 1] + 20)
c[e] = np.minimum(c[e], c[e][:, 1:2] + 20)
p = Image.fromarray(np.dstack([c, al * 255]).astype("uint8"), "RGBA")
p.crop(p.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox()).save(out)
