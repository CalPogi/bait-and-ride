"""Where two hands under a fish touch its body: writes game/src/shared/Data/FishCarry.luau from the models.

    python tools/fish/carry.py

The box of a fish (FishRigs) ends at its lowest fin, so a whale resting on that would hover over the hands.
This looks only at the middle strip of the belly, at the place where the fish is held. The numbers are in
the model's own size and axes: forward, up.
"""
import glob, json, os, struct

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
STRIP = 0.09  # of its length: how far from the middle line still counts as belly, and how far along


def points(path):
    data = open(path, "rb").read()
    size = struct.unpack("<I", data[12:16])[0]
    doc, body = json.loads(data[20 : 20 + size]), data[28 + size :]
    out = []
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            a = doc["accessors"][prim["attributes"]["POSITION"]]
            view = doc["bufferViews"][a["bufferView"]]
            start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
            step = view.get("byteStride", 12)
            out += [struct.unpack_from("<3f", body, start + i * step) for i in range(a["count"])]
    return out


def hold(pts):
    """pts: (forward, left, up)"""
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    long = hi[0] - lo[0]
    if hi[2] - lo[2] > long:  # upright: on the tip of its tail
        x, _, z = min(pts, key=lambda p: p[2])
        return x, z
    x, reach = lo[0] + 0.45 * long, STRIP * long
    while True:
        near = [p for p in pts if abs(p[0] - x) < reach and abs(p[1]) < reach]
        if near:
            return x, min(p[2] for p in near)
        reach *= 1.3


def main():
    rows = []
    for path in sorted(glob.glob(os.path.join(ROOT, "assets/art/models/fish/*.glb"))):
        pts = [FORWARD(p) for p in points(path)]
        x, z = hold(pts)
        rows.append('\t["%s"] = { %.2f, %.2f },' % (os.path.basename(path)[:-4], x, z))
    out = "--!strict\n-- Written by tools/fish/carry.py: where hands under a fish touch its body, forward and up from its origin.\n\n"
    out += "return table.freeze({\n" + "\n".join(rows) + "\n} :: { [string]: { number } })\n"
    open(os.path.join(ROOT, "game/src/shared/Data/FishCarry.luau"), "w", newline="\n").write(out)


FORWARD = lambda p: (-p[2], p[0], p[1])  # the export looks down -Z, Y up

if __name__ == "__main__":
    main()
