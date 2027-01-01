"""Draw the pack boards without Studio. Usage: lune run tools/looks/dump.luau | render.py out.png

Each board is a pile of ovals, so a ray per pixel against each oval gives the exact shape. The light and the
outline are only close to Roblox's.
"""
import json
import sys

import numpy as np
from PIL import Image

W, H, SS = 560, 400, 2
data = json.load(sys.stdin)


def look(eye, to):
    f = to - eye
    f = f / np.linalg.norm(f)
    r = np.cross(f, [0, 1, 0])
    r /= np.linalg.norm(r)
    return r, np.cross(r, f), f


def draw(pieces, eye, to, fov=0.24):
    w, h = W * SS, H * SS
    eye, to = np.array(eye, float), np.array(to, float)
    r, u, f = look(eye, to)
    x = (np.arange(w) - w / 2) / h * 2 * fov
    y = -(np.arange(h) - h / 2) / h * 2 * fov
    d = f + x[None, :, None] * r + y[:, None, None] * u
    d /= np.linalg.norm(d, axis=2, keepdims=True)
    best = np.full((h, w), np.inf)
    img = np.ones((h, w, 3)) * [0.13, 0.62, 0.86]
    sun = np.array([0.4, 0.8, 0.35])
    sun /= np.linalg.norm(sun)
    for sx, sy, sz, col, c in pieces:
        at = np.array(c[:3])
        rot = np.array(c[3:]).reshape(3, 3)
        half = np.array([sx, sy, sz]) / 2
        o = (eye - at) @ rot / half
        q = d @ rot / half
        a, b, k = (q * q).sum(2), (q @ o), o @ o - 1
        disc = b * b - a * k
        t = np.where(disc > 0, (-b - np.sqrt(np.maximum(disc, 0))) / a, np.inf)
        hit = (t > 0) & (t < best)
        best[hit] = t[hit]
        n = ((o + q[hit] * t[hit][:, None]) / half) @ rot.T
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        rgb = np.array([int(col[i : i + 2], 16) for i in (0, 2, 4)]) / 255
        img[hit] = rgb * (0.62 + 0.42 * np.clip(n @ sun, 0, 1))[:, None]
    solid = np.isfinite(best)
    grown = solid.copy()
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            grown |= np.roll(solid, (dy, dx), (0, 1))
    img[grown & ~solid] = np.array([58, 32, 19]) / 255
    return Image.fromarray((np.clip(img, 0, 1) * 255).astype("uint8")).resize((W, H), 3)


sheet = Image.new("RGB", (W * 2, H * len(data["boards"])))
for i, pieces in enumerate(data["boards"]):
    sheet.paste(draw(pieces, [6, 6.5, -8], [0, 0.1, 0.2]), (0, H * i))
    sheet.paste(draw(pieces, [-4.5, 3.6, 10.5], [0, 0.2, 0.4]), (W, H * i))
sheet.save(sys.argv[1])
