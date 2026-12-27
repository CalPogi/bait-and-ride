"""Pack the first home island for the design board's 3D view (section 8).

python pack.py NEW.glb MAP-DATA.json OUT.json [--fish a.glb ... --places places.json]
NEW.glb and MAP-DATA.json come from tools/world/pieces.py; places.json is the one scene.py takes: still = [x, y, z, turn, length] for the
renders, lanes = [half straight, radius, height, start, studs a second, way round, sway] for each fish that swims in the 3D view.
OUT.json: groups of triangles in plot axes (dock towards -y, z up), one per texture or plain colour, plus the fish.
A corner is 24 bytes: position float32 x3, normal int8 x4, texture float32 x2."""
import argparse
import base64
import json
import pathlib

import bpy
import numpy as np
from mathutils import Matrix

ROOT = pathlib.Path(__file__).resolve().parents[3]
PAINTED = ROOT / "assets/art/models/painted"
FILES = "map fix-2026-12-20 tank-2026-12-21 cavepier-2026-12-21 deco-2026-12-21 fix-2026-12-21 stalls-2026-12-21 stalls2-2026-12-21 fix-2026-12-26 tank-2026-12-26 fix-2026-12-26b island-2026-12-27".split()
ap = argparse.ArgumentParser()
ap.add_argument("glb"), ap.add_argument("data"), ap.add_argument("out")
ap.add_argument("--fish", nargs="*", default=[])
ap.add_argument("--places")
A = ap.parse_args()
data = json.load(open(A.data))
bpy.ops.wm.read_factory_settings(use_empty=True)


def load(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return [o for o in bpy.data.objects if o not in before]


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


kit = {}
for f in [PAINTED / f"{f}.glb" for f in FILES] + [pathlib.Path(A.glb)]:
    for o in load(f):
        if o.type == "MESH":
            o.data.transform(o.matrix_world)
            kit[o.name.split(".")[0]] = o.data
        bpy.data.objects.remove(o)
mine = [e for e in data["list"] if e["g"] == "Plot1"]
M = lambda e: Matrix.Translation((e["a"][0], -e["a"][2], e["a"][1])) @ Matrix.Rotation(e["r"], 4, "Z") @ Matrix.Diagonal((*[e.get("s", [1, 1, 1])[i] for i in (0, 2, 1)], 1))
home = M(next(e for e in mine if e["p"] == "Isle")).inverted()
groups, tris = {}, 0
for e in mine:
    info, m = data["pieces"][e["p"]], home @ M(e)
    turn = np.array(m.to_3x3().inverted().transposed())
    for k in info["meshes"]:
        p, n, t = corners(kit[f"{e['p']}_{k}"])
        c = info.get("L", [1, .78, .4])
        key = {"W": "wood", "N": "nature", "S": "sea"}.get(k) or ("plain:" if info.get("matte") else "glow:") + ",".join(map(str, c))
        groups.setdefault(key, []).append((p @ np.array(m.to_3x3()).T + np.array(m.translation), n @ turn.T, t))
        tris += len(p) // 3
out = {"groups": {k: pack(*(np.concatenate(x) for x in zip(*v))) for k, v in groups.items()}}
tank = next(e for e in mine if e["p"] == "TankReef")
q, m = data["pieces"]["TankReef"]["spots"], home @ M(tank)
out["tank"] = {"at": [round(v, 3) for v in m.translation], "turn": round(m.to_euler().z, 4), "water": [q["water"][0], -q["water"][2], q["water"][1]], "corner": [q["waterCorner"][0], -q["waterCorner"][2], q["waterCorner"][1]]}
places = json.load(open(A.places)) if A.places else {}
out["fish"] = {}
for f in A.fish:
    for o in load(f):
        name = o.name.split(".")[0]
        if o.type != "MESH" or not places.get(name, {}).get("lanes"):
            continue
        p, n, t = corners(o.data)
        p, n = (np.stack((-q[:, 1], q[:, 0], q[:, 2]), 1) for q in (p, n))  # a fish model looks to +x, the viewer wants +y
        lo, hi = p.min(0), p.max(0)
        big = places[name]["still"][4] / (hi - lo).max()
        out["fish"][name] = {**pack((p - (lo + hi) / 2) * big, n, t), "size": ((hi - lo) * big).round(2).tolist(), "lanes": places[name]["lanes"]}
json.dump(out, open(A.out, "w"), separators=(",", ":"))
print("triangles", tris, "file", pathlib.Path(A.out).stat().st_size // 1024, "KB", {k: v["size"] for k, v in out["fish"].items()})
