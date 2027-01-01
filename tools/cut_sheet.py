"""Cut whole icons off a sheet with a flat light blue ground (assets/art/ui/generated/6-icon-sheet, 11-coin).

Usage: cut_sheet.py <sheet> <out folder> <columns> <rows> <name,name,...>   ("-" skips a cell)
Each icon has a closed dark outline, so the ground is what can be reached from the edge of its cell. Names
ending in * also have holes that show the ground (the gear, the bag's handle), ~ have a pale outline (the fog).
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

src, out, cols, rows, names = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5].split(",")
im = Image.open(src).convert("RGB")
W, H = im.size
im = im.resize((W * 2, H * 2), Image.LANCZOS)
a = np.asarray(im).astype(float)
ground = np.median(a[60:80, 400:600].reshape(-1, 3), 0)
d = np.sqrt(((a - ground) ** 2).sum(2))
solid = nd.binary_opening(d > 40, iterations=2)
lab, n = nd.label(nd.binary_dilation(solid, iterations=14))  # sparkles and drops stay with their icon
boxes = [b for b in nd.find_objects(lab)]
found = []
for i, (sy, sx) in enumerate(boxes, 1):
    area = (sy.stop - sy.start) * (sx.stop - sx.start)
    cy, cx = (sy.start + sy.stop) / 2, (sx.start + sx.stop) / 2
    if area > 40000 and sx.start > 8 and sx.stop < W * 2 - 8:
        found.append((min(rows - 1, int(cy / (H * 2) * rows)), cx, i, sy, sx))
found.sort(key=lambda f: (f[0], f[1]))
print(len(found), "icons for", len(names), "names")
for name, (_, _, i, sy, sx) in zip(names, found):
    if name == "-":
        continue
    holes = name.endswith("*")
    soft = name.endswith("~")
    name = name.rstrip("*~")
    c, dd = a[sy, sx].copy(), d[sy, sx]
    mine = lab[sy, sx] == i
    flat = (dd < 26) | ~mine
    g, _ = nd.label(np.pad(flat, 1, constant_values=True))
    outside = (g == g[0, 0])[1:-1, 1:-1]
    if holes:
        h, k = nd.label(nd.binary_opening(dd < 45, iterations=2) & ~outside)
        for j in range(1, k + 1):
            if (h == j).sum() > 120:
                outside |= nd.binary_dilation(h == j, iterations=6) & (dd < 70)
    near = nd.binary_dilation(outside, iterations=5)
    low, high = (26, 110) if soft else (70, 220)
    al = np.where(near, np.clip((dd - low) / (high - low), 0, 1), 1.0)
    al[outside] = 0
    c = np.clip((c - (1 - al[..., None]) * ground) / np.maximum(al[..., None], 0.15), 0, 255)
    # what is half see-through at the rim is outline, whose colour comes from further in
    rim = near & (al < 0.85) & (al > 0)
    idx = nd.distance_transform_edt(near & (al < 0.85), return_distances=False, return_indices=True)
    c[rim] = c[idx[0][rim], idx[1][rim]]
    p = Image.fromarray(np.dstack([c, al * 255]).astype("uint8"), "RGBA")
    box = p.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox()
    p = p.crop((box[0] - 2, box[1] - 2, box[2] + 2, box[3] + 2))
    p.save(f"{out}/{name}.png")
    print(name, p.size)
