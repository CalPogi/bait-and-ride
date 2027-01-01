"""Where on a home island would a player's feet sink into the sand or float over it? python ground.py [MAP-DATA.json]

Compares the boxes that build.luau makes from the Isle's solids with the sand that is drawn, every 2 studs above the water."""
import json
import math
import pathlib
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ART = pathlib.Path(__file__).resolve().parents[3] / "assets/art/models/painted"
data = json.load(open(sys.argv[1] if len(sys.argv) > 1 else ART / "map-data.json"))
isle = next(e for e in data["list"] if e["p"] == "Isle")
s = np.array(isle.get("s", [1, 1, 1]))
boxes = []
for b in data["pieces"]["Isle"]["solids"]:  # as in build.luau, in the island's own axes
    if "a" in b:
        a, z = np.array(b["a"]) * s, np.array(b["b"]) * s
        f = (z - a) / np.linalg.norm(z - a)
        r = np.cross(f, [0, 1, 0])
        r /= np.linalg.norm(r)
        u = np.cross(r, f)
        M, size = np.stack([r, u, -f], 1), np.array([b["w"] * (s[0] if abs(r[0]) > .7 else s[2]), b["th"], np.linalg.norm(z - a)])
        c = (a + z) / 2 - u * b["th"] / 2
    else:
        size = np.array(b["size"]) * s
        w, v = math.cos(b.get("rot", 0)), math.sin(b.get("rot", 0))
        M, c = np.array([[w, 0, v], [0, 1, 0], [-v, 0, w]]), np.array(b["at"]) * s + [0, size[1] / 2, 0]
    boxes.append((c, M, size / 2))


def top(x, z):
    best = -99
    for c, M, h in boxes:
        o, v = M.T @ (np.array([x, 60, z]) - c), M.T @ np.array([0, -1, 0])
        with np.errstate(divide="ignore", invalid="ignore"):
            p, q = (-h - o) / v, (h - o) / v
        flat = np.abs(v) < 1e-9
        if (flat & (np.abs(o) > h)).any():
            continue
        t0, t1 = np.where(flat, -1e9, np.minimum(p, q)).max(), np.where(flat, 1e9, np.maximum(p, q)).min()
        if t0 <= t1:
            best = max(best, 60 - t0)
    return best


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(ART / "island-2026-12-27.glb"))
o = next(o for o in bpy.data.objects if o.name.startswith("Isle_N"))
o.data.transform(o.matrix_world)
tree = BVHTree.FromPolygons([v.co for v in o.data.vertices], [p.vertices for p in o.data.polygons])
off = []
for x in np.arange(-80, 81, 2.):
    for y in np.arange(-96, 97, 2.):
        hit = tree.ray_cast(Vector((x / s[0], y / s[2], 50)), Vector((0, 0, -1)))[0]
        if hit and .2 < hit.z < 3.05:
            off.append((top(x, -y) - hit.z, x, y, round(hit.z, 1)))
g = np.array([q[0] for q in off])
print(len(boxes), "boxes,", len(g), "places; sink over 0.5:", (g < -.5).sum(), "over 1:", (g < -1).sum(), "float over 0.5:", (g > .5).sum(), "over 1:", (g > 1).sum())
print("worst sink", [float(v) for v in min(off)], "worst float", [float(v) for v in max(off)])
print("over 1:", " ".join(f"({x:.0f},{y:.0f} {d:+.1f})" for d, x, y, z in off if abs(d) > 1))
