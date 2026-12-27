"""Turns the built board data of the fish into Roblox files.

  python roblox.py BOARD_DIR OUT_DIR [--fish a,b]

BOARD_DIR holds what build_all.py wrote for the design board (fish-core.json, fish-N.json, sheets).
Writes OUT_DIR/<id>.glb (one skinned mesh with its sheet) and game/src/shared/Data/FishRigs/<id>.luau (how
its bones move). Fish axes are x forward, y left, z up; Roblox gets (-y, z, -x), so a fish faces -Z.
Every bone keeps the axes of the world, so the game can move them with the plain numbers of the rig file.
"""
import argparse, base64, io, json, os, struct
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RIGS = os.path.join(HERE, "..", "..", "game", "src", "shared", "Data", "FishRigs")
CORNER = np.dtype([("p", "<i2", 4), ("n", "i1", 4), ("t", "<u2", 2), ("b", "u1", 4), ("w", "u1", 4)])
MAX_TRIANGLES, MAX_BYTES = 20000, 20e6
# Roblox leaves out a bone that pulls too weakly: at 0.008 of the weight at most it was gone, at 0.03 it stayed.
FIRM = 26  # of 255: what every sliding bone (jaw, eyelid) gets at its strongest corner
AS_UPLOADED = {"clownfish"}  # went up before this was known. Its rig has to keep matching its mesh


def roblox(v):
    v = np.asarray(v, float)
    return np.stack([-v[..., 1], v[..., 2], -v[..., 0]], -1)


def firmer(name, m):
    """Gives weak sliding bones more weight and a shorter way, so the corners still move the same distance."""
    c = np.frombuffer(base64.b64decode(m["d"]), CORNER).copy()
    bones = [dict(b) for b in m["bones"]]
    index = {b["name"]: i for i, b in enumerate(bones)}
    for i, b in enumerate(bones):
        far = [k for k in ("fold", "shut") if not empty(b.get(k))]
        mine = np.where(c["b"] == i, c["w"], 0).astype(int)
        peak = mine.max()
        if not far or b.get("swing") or b.get("slide") or not 0 < peak < FIRM:
            continue
        # the weight comes from its parent: a corner can only give what the parent holds there
        parent = np.where(c["b"] == index[b["parent"]], c["w"], 0).astype(int)
        pull, room = mine.sum(1), parent.sum(1)
        times = min(int(np.ceil(FIRM / peak)), int(((pull + room)[pull > 0] // pull[pull > 0]).min()))
        if peak * times < 8:
            print(f"  {name}: {b['name']} stays weak ({peak * times} of 255), Roblox may leave it out")
        if times < 2:
            continue
        extra = pull * (times - 1)
        w = c["w"].astype(int) + mine * (times - 1)
        at = parent.argmax(1)
        rows = np.arange(len(c))
        w[rows, at] -= extra
        assert (w >= 0).all() and (w.sum(1) == 255).all(), f"{name}: {b['name']}"
        c["w"] = w
        for k in far:
            b[k] = [q / times for q in b[k]]
    return {**m, "d": base64.b64encode(c.tobytes()).decode(), "bones": bones}


def glb(name, m, sheet):
    c = np.frombuffer(base64.b64decode(m["d"]), CORNER)
    tri = np.frombuffer(base64.b64decode(m["i"]), "<u2")
    assert len(tri) % 3 == 0 and len(tri) // 3 < MAX_TRIANGLES, f"{name}: {len(tri) // 3} triangles"
    pos = roblox(c["p"][:, :3] / 32767 * m["k"]).astype("<f4")
    nor = roblox(c["n"][:, :3] / 127)
    nor = (nor / np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-6)).astype("<f4")
    uv = m["uv"][0] + c["t"] / 65535 * m["uv"][1]
    uv = np.stack([uv[:, 0], 1 - uv[:, 1]], -1).astype("<f4")  # the board stores v upwards, glTF counts it down
    w = c["w"]
    assert (w.sum(1, dtype=int) == 255).all(), f"{name}: weights do not sum to 255"
    joints = np.where(w > 0, c["b"] + 1, 0).astype("u1")  # joint 0 is the extra Root
    bones = m["bones"]
    assert c["b"].max() < len(bones) < 255
    index = {b["name"]: i + 1 for i, b in enumerate(bones)}
    place = np.vstack([[0, 0, 0], roblox([b["pivot"] for b in bones])])
    above = [None] + [index[b["parent"]] if b.get("parent") else 0 for b in bones]
    inverse = np.tile(np.eye(4), (len(place), 1, 1))
    inverse[:, 3, :3] = -place  # column-major: the last row in memory is the translation

    blob, views, accessors = bytearray(), [], []

    def view(data, target=None):
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), **({"target": target} if target else {})})
        blob.extend(data)
        return len(views) - 1

    def accessor(a, kind, code, target=None, **more):
        accessors.append({"bufferView": view(a.tobytes(), target), "componentType": code, "count": len(a), "type": kind, **more})
        return len(accessors) - 1

    bounds = {"min": pos.min(0).tolist(), "max": pos.max(0).tolist()}
    attributes = {
        "POSITION": accessor(pos, "VEC3", 5126, 34962, **bounds),
        "NORMAL": accessor(nor, "VEC3", 5126, 34962),
        "TEXCOORD_0": accessor(uv, "VEC2", 5126, 34962),
        "JOINTS_0": accessor(joints, "VEC4", 5121, 34962),
        "WEIGHTS_0": accessor(w, "VEC4", 5121, 34962, normalized=True),
    }
    faces = accessor(tri, "SCALAR", 5123, 34963)
    binds = accessor(inverse.astype("<f4"), "MAT4", 5126)
    png = io.BytesIO()
    Image.open(sheet).convert("RGB").save(png, "PNG", optimize=True)
    picture = view(png.getvalue())

    nodes = [{"name": name, "mesh": 0, "skin": 0}]
    for i, at in enumerate(place):
        node = {"name": bones[i - 1]["name"] if i else "Root"}
        if i:
            node["translation"] = (at - place[above[i]]).tolist()
        kids = [k + 1 for k, a in enumerate(above) if a == i]
        if kids:
            node["children"] = kids
        nodes.append(node)
    doc = {
        "asset": {"version": "2.0", "generator": "bait-and-ride tools/fish/roblox.py"},
        "scene": 0,
        "scenes": [{"name": name, "nodes": [0, 1]}],
        "nodes": nodes,
        "skins": [{"name": name, "skeleton": 1, "joints": list(range(1, len(nodes))), "inverseBindMatrices": binds}],
        "meshes": [{"name": name, "primitives": [{"attributes": attributes, "indices": faces, "material": 0}]}],
        "materials": [{"name": name, "doubleSided": False, "pbrMetallicRoughness": {
            "baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 1}}],
        "textures": [{"source": 0, "sampler": 0}],
        "samplers": [{"magFilter": 9729, "minFilter": 9987}],
        "images": [{"name": name, "mimeType": "image/png", "bufferView": picture}],
        "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": 0}],
    }
    while len(blob) % 4:
        blob.append(0)
    doc["buffers"][0]["byteLength"] = len(blob)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    out = struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob))
    out += struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob)
    assert len(out) < MAX_BYTES, f"{name}: {len(out)} bytes"
    return out, len(tri) // 3


def lua(v):
    """Numbers to 4 significant digits, lists as { a, b }."""
    if isinstance(v, str):
        return json.dumps(v)
    if isinstance(v, (list, tuple)):
        return "{ " + ", ".join(lua(q) for q in v) + " }"
    if abs(v) < 1e-5:
        return "0"
    r = float(f"{v:.4g}")
    return str(int(r)) if r == int(r) else np.format_float_positional(r, trim="-")


def empty(v):
    return not v if isinstance(v, (list, str, type(None))) and not (v and isinstance(v[0], (int, float))) else not np.any(np.abs(v) > 1e-5)


def rig(name, m, seed):
    move = ", ".join(f"{k} = {lua(m['move'][k])}" for k in ("beat", "cruise", "glide", "mouth", "blink", "rest", "burst") if m["move"].get(k) is not None)
    out = ["--!strict", "-- GENERATED by tools/fish/roblox.py. Do not edit by hand.",
           "-- Fish axes and units: x forward, y left, z up. Roblox is (-y, z, -x).", "", "-- stylua: ignore",
           "return table.freeze({", f"\tbox = {lua(m['box'])},", f"\tseed = {lua(seed)},", f"\tmove = {{ {move} }},", "\tbones = {"]
    for b in m["bones"]:
        parts = [f"{k} = {lua(b[k])}" for k in ("name", "parent") if b.get(k)] + [f"pivot = {lua(b['pivot'])}"]
        parts += [f"{k} = {lua(b[k])}" for k in ("swing", "slide", "live", "trail", "bend", "fold", "shut") if not empty(b.get(k))]
        out.append("\t\t{ " + ", ".join(parts) + " },")
    out.append("\t},")
    if m.get("flames"):
        out += ["\tflames = {"] + [f"\t\t{lua(q)}," for q in m["flames"]] + ["\t},"]
    return "\n".join(out + ["} :: any)", ""])


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("board"), a.add_argument("out"), a.add_argument("--fish", default="")
    a = a.parse_args()
    listed = json.load(open(os.path.join(a.board, "fish-core.json")))["fish"]
    wanted = a.fish.split(",") if a.fish else list(listed)
    os.makedirs(a.out, exist_ok=True), os.makedirs(RIGS, exist_ok=True)
    groups, total, rigs, most = {}, 0, 0, 0
    for i, (name, info) in enumerate(listed.items()):
        if name not in wanted:
            continue
        if info["file"] not in groups:
            groups[info["file"]] = json.load(open(os.path.join(a.board, info["file"])))
        m = groups[info["file"]][name]
        if name not in AS_UPLOADED:
            m = firmer(name, m)
        data, tris = glb(name, m, os.path.join(a.board, info["sheet"]))
        open(os.path.join(a.out, name + ".glb"), "wb").write(data)
        text = rig(name, m, i * 7.3 + 1)  # the seed the board uses
        open(os.path.join(RIGS, name + ".luau"), "w", newline="\n").write(text)
        total, rigs, most = total + len(data), rigs + len(text), max(most, len(data))
        print(f"{name}: {tris} triangles, {len(m['bones'])} bones, {len(data) / 1e6:.2f} MB")
    print(f"{len(wanted)} fish: GLBs {total / 1e6:.1f} MB (largest {most / 1e6:.2f}), rigs {rigs / 1024:.0f} KB")


if __name__ == "__main__":
    main()
