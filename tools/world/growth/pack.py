"""Pack one home island in every size for the design board's growing 3D view.

python pack.py DIR OUT.json --fish a.glb ... --places places.json
DIR holds now, s1, s2, s3, s4 and big as <stage>.glb and <stage>-map.json from tools/world/pieces.py; --fish and --places as in ../island/pack.py.
OUT.json: meshes = every piece once, in its own axes (z up); stages = the Plot1 objects of each size, {key, piece, at, turn, scale}; fish.
The frame: dock towards -y, z up, the origin at the middle of the largest island, so the bridge stands still and an island grows out to sea.
A corner is 24 bytes: position float32 x3, normal int8 x4, texture float32 x2."""
import argparse
import base64
import json
import math
import pathlib
import sys

import bpy
import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from mapkit import load

STAGES = "now s1 s2 s3 s4 big".split()
ap = argparse.ArgumentParser()
ap.add_argument("dir", type=pathlib.Path), ap.add_argument("out")
ap.add_argument("--fish", nargs="*", default=[])
ap.add_argument("--places")
A = ap.parse_args()
bpy.ops.wm.read_factory_settings(use_empty=True)


def corners(me):
    me.calc_loop_triangles()
    n = len(me.loop_triangles) * 3
    loops, verts = np.empty(n, np.int32), np.empty(n, np.int32)
    me.loop_triangles.foreach_get("loops", loops)
    me.loop_triangles.foreach_get("vertices", verts)
    co, nor, uv = np.empty(len(me.vertices) * 3, np.float32), np.empty(len(me.loops) * 3, np.float32), np.empty(len(me.loops) * 2, np.float32)
    me.vertices.foreach_get("co", co)
    me.corner_normals.foreach_get("vector", nor)
    me.uv_layers[0].uv.foreach_get("vector", uv)
    uv = uv.reshape(-1, 2)[loops]
    uv[:, 1] = 1 - uv[:, 1]
    return co.reshape(-1, 3)[verts], nor.reshape(-1, 3)[loops], uv


def pack(p, n, t):
    raw = np.zeros(len(p), np.dtype([("p", "<f4", 3), ("n", "i1", 4), ("t", "<f4", 2)]))
    raw["p"], raw["t"] = p.round(3), t.round(5)
    raw["n"][:, :3] = np.clip(n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6) * 127, -127, 127).round()
    one, index = np.unique(raw, return_inverse=True)
    return {"v": base64.b64encode(one.tobytes()).decode(), "i": base64.b64encode(index.astype("<u4").tobytes()).decode()}


data = {s: json.load(open(A.dir / f"{s}-map.json")) for s in STAGES}
kit = load([A.dir / f"{s}.glb" for s in STAGES])
meshes, stages, tris = {}, {}, {}
for name in STAGES:
    d = data[name]
    mine = [e for e in d["list"] if e["g"] == "Plot1"]  # the bridge of this plot comes with it; other plots and the hub stay out
    isle = next(e for e in mine if e["p"] == "Isle")
    sy, r = isle.get("s", [1, 1, 1])[2], isle["r"]
    c, s, ox, oy = math.cos(r), math.sin(r), isle["a"][0], -isle["a"][2]
    seen, things = {}, []
    for e in mine:
        p = e["p"]
        if p not in meshes:
            meshes[p] = []
            info = d["pieces"][p]
            for k in info["meshes"]:
                col = info.get("L", [1, .78, .4])
                key = {"W": "wood", "N": "nature", "S": "sea"}.get(k) or ("plain:" if info.get("matte") else "glow:") + ",".join(map(str, col))
                meshes[p].append({"k": key, **pack(*corners(kit[f"{p}_{k}"]))})
                tris[p] = tris.get(p, 0) + len(kit[f"{p}_{k}"].loop_triangles)
        base = "path" if p.startswith("IslePath") else p
        seen[base] = seen.get(base, -1) + 1
        x, y, size = e["a"][0] - ox, -e["a"][2] - oy, e.get("s", [1, 1, 1])
        things.append({"key": base if base == "path" else f"{p}#{seen[base]}", "piece": p,
                       "at": [round(x * c + y * s, 3), round(-x * s + y * c + 43.2 - 27 * sy, 3), round(e["a"][1], 3)],
                       "turn": round(math.remainder(e["r"] - r, math.tau), 4), "scale": [size[0], size[2], size[1]]})
    tank = next(t for t in things if t["piece"] == "TankReef")
    q = d["pieces"]["TankReef"]["spots"]
    stages[name] = {"sy": sy, "list": things, "tank": {"at": tank["at"], "turn": tank["turn"], **{k: [q[j][0], -q[j][2], q[j][1]] for k, j in (("water", "water"), ("corner", "waterCorner"))}}}

# the bridge must not move between sizes
bridge = {n: [(t["key"], t["at"], t["turn"], t["scale"]) for t in q["list"] if t["piece"].startswith("Bridge")] for n, q in stages.items()}
for n, q in bridge.items():
    off = max(abs(a - b) for x, y in zip(q, bridge["big"]) for a, b in zip(x[1], y[1]))
    end = next(x for x in q if x[0] == "BridgeEnd#0")
    print(f"{n:4} bridge: {len(q)} parts, island end {end[1]}, furthest from 'big' {off:.3f}")
    assert [x[0] for x in q] == [x[0] for x in bridge["big"]] and off < .01, "the bridge moved"

out = {"meshes": meshes, "stages": stages, "fish": {}}
places = json.load(open(A.places)) if A.places else {}
for f in A.fish:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    for o in set(bpy.data.objects) - before:
        name = o.name.split(".")[0]
        if o.type != "MESH" or not places.get(name, {}).get("lanes"):
            continue
        p, n, t = corners(o.data)
        p, n = (np.stack((-q[:, 1], q[:, 0], q[:, 2]), 1) for q in (p, n))  # a fish model looks to +x, the viewer wants +y
        lo, hi = p.min(0), p.max(0)
        big = places[name]["still"][4] / (hi - lo).max()
        out["fish"][name] = {**pack((p - (lo + hi) / 2) * big, n, t), "size": ((hi - lo) * big).round(2).tolist(), "lanes": places[name]["lanes"]}
out["fish"] = dict(sorted(out["fish"].items()))
json.dump(out, open(A.out, "w"), separators=(",", ":"))
drawn = {n: sum(tris[t["piece"]] for t in q["list"]) for n, q in stages.items()}
print("triangles: meshes", sum(tris.values()), "drawn per stage", drawn, "| file", pathlib.Path(A.out).stat().st_size // 1024, "KB", {k: v["size"] for k, v in out["fish"].items()})
