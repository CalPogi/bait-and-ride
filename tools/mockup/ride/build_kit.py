"""Packs the map pieces the ride film needs into one JSON file: python build_kit.py OUT_DIR
Same piece versions as tools/world/mapkit.py, read straight from the GLBs (needs only numpy and Pillow)."""
import base64
import json
import math
import pathlib
import struct
import sys

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[3]
PAINTED = ROOT / "assets/art/models/painted"
FILES = "map fix-2026-12-20 tank-2026-12-21 cavepier-2026-12-21 deco-2026-12-21 fix-2026-12-21 stalls-2026-12-21 stalls2-2026-12-21 fix-2026-12-26 tank-2026-12-26 fix-2026-12-26b".split()
CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
LANE = 80  # degrees: the lane of plot 2, which has two ramps and the giant bones


def glb(path):
    b = path.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j, B = json.loads(b[20:20 + n]), b[28 + n:]

    def acc(i):
        a = j["accessors"][i]
        v, t, c = j["bufferViews"][a["bufferView"]], CT[a["componentType"]], NC[a["type"]]
        o, s, z = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride") or 0, np.dtype(t).itemsize * c
        if s and s != z:
            r = np.frombuffer(B, np.uint8, offset=o, count=s * (a["count"] - 1) + z)
            r = np.frombuffer(np.stack([r[k * s:k * s + z] for k in range(a["count"])]).tobytes(), t)
        else:
            r = np.frombuffer(B, t, offset=o, count=a["count"] * c)
        r = r.reshape(-1, c)
        return r / np.iinfo(t).max if a.get("normalized") else r

    def mat(n):
        if "matrix" in n:
            return np.array(n["matrix"]).reshape(4, 4).T
        T = np.eye(4)
        x, y, z, w = n.get("rotation", [0, 0, 0, 1])
        R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
        T[:3, :3], T[:3, 3] = R * np.array(n.get("scale", [1, 1, 1])), n.get("translation", [0, 0, 0])
        return T

    out = {}

    def walk(i, M):
        n = j["nodes"][i]
        M = M @ mat(n)
        if "mesh" in n:
            vs, ns, us, ix, o = [], [], [], [], 0
            for p in j["meshes"][n["mesh"]]["primitives"]:
                a = p["attributes"]
                v = acc(a["POSITION"]) @ M[:3, :3].T + M[:3, 3]
                vs.append(v)
                ns.append(acc(a["NORMAL"]) @ np.linalg.inv(M[:3, :3]) if "NORMAL" in a else np.ones_like(v))
                us.append(acc(a["TEXCOORD_0"]) if "TEXCOORD_0" in a else np.zeros((len(v), 2)))
                ix.append(acc(p["indices"]).ravel().astype(np.uint32) + o)
                o += len(v)
            out[n["name"].split(".")[0]] = [np.concatenate(x) for x in (vs, ns, us, ix)]
        for c in n.get("children", []):
            walk(c, M)

    for r in j["scenes"][j.get("scene", 0)]["nodes"]:
        walk(r, np.eye(4))
    return out


b64 = lambda a: base64.b64encode(a.tobytes()).decode()


def pack(m):
    v, n, u, i = m
    k = float(np.abs(v).max()) or 1
    lo = u.min(0)
    span = np.maximum(u.max(0) - lo, 1e-6)
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    return {"k": k, "p": b64(np.round(v / k * 32767).astype(np.int16)), "n": b64(np.round(n * 127).astype(np.int8)),
            "u": b64(np.round((u - lo) / span * 65535).astype(np.uint16)), "lo": lo.tolist(), "span": span.tolist(),
            "i": b64(i.astype(np.uint16 if len(v) < 65536 else np.uint32)), "wide": len(v) >= 65536}


out = pathlib.Path(sys.argv[1])
kit = {}
for f in FILES:
    kit.update(glb(PAINTED / f"{f}.glb"))
kit.update(glb(PAINTED / "outline-2026-12-27.glb"))
data = json.loads((PAINTED / "map-data.json").read_text("utf-8"))
keep = []
for e in data["list"]:
    ang = math.degrees(math.atan2(e["a"][0], e["a"][2]))
    off, r = abs((ang - LANE + 180) % 360 - 180), math.hypot(e["a"][0], e["a"][2])
    g = e["g"]
    if g == "Lanes" and off > 12 or g == "Far" and off > (75 if r < 1000 else 100) or g == "Reef" and off > 25:
        continue
    if g.startswith("Plot") and g not in ("Plot1", "Plot2", "Plot3") or e["p"] in ("FishShadow",):
        continue
    keep.append({k: e[k] for k in ("p", "a", "r", "s", "g", "tint") if k in e})
use = {f"{e['p']}_{k}" for e in keep for k in data["pieces"][e["p"]]["meshes"]}
meshes = {n: pack(kit[n]) for n in sorted(use) if n in kit}
meshes |= {n + "i": pack(kit[n + "i"]) for n in sorted(use) if n + "i" in kit}
lights = {p: q.get("L", [1, .78, .4]) for p, q in data["pieces"].items() if "L" in q["meshes"]}
(out / "map.json").write_text(json.dumps({"lane": LANE, "list": keep, "meshes": meshes, "lights": lights}, separators=(",", ":")))
for k in ("wood", "nature", "sea"):
    Image.open(ROOT / f"assets/art/textures/fish-style/trim-{k}.png").convert("RGB").save(out / f"trim-{k}.webp", quality=88)
L = ROOT / "assets/art/ui/layers"
for n, w in {"rv-frame": 1093, "rv-sign": 616, "title-wave": 340, "close-button": 154, "rv-water": 370, "rv-card": 427, "rv-huge": 175, "rv-new": 142, "rv-plank": 262, "rv-plaque": 259, "rv-ico-scale": 60, "rv-ico-stack": 66, "rv-ico-dna": 60, "rv-ico-coin": 60, "rv-btn-orange": 288, "rv-btn-green": 277, "rv-btn-cream": 280, "rb-coin": 64}.items():
    im = Image.open(L / f"{n}.png").convert("RGBA")
    if im.width > w:
        im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    im.save(out / f"{n}.webp", quality=88)
im = Image.open(ROOT / "assets/art/icons/golden-turtle.png").convert("RGBA")
im.thumbnail((400, 400))
im.save(out / "golden-turtle.webp", quality=88)
print(len(keep), "pieces placed,", len(meshes), "meshes,", (out / "map.json").stat().st_size // 1024, "KB")
