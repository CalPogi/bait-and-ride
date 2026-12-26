"""Build the fish: python build.py OUT [--fish a,b] [--glb NAME] [--board DIR]
OUT gets the painted sheets (15 fish on each); --glb adds the skinned models, --board the files the design board draws from.
Needs Python 3.13 with: pip install bpy scipy pillow
"""
import argparse
import base64
import io
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import bmesh  # only exists once bpy is loaded
import numpy as np
from mathutils import Vector
from PIL import Image

from fishkit import Sheet, paint_common
from species import FISH

REPO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
BUNDLE = 8  # fish in each file the board loads
# the game's own list gives the order, names and rarities; a fish's place in it fixes its sheet and cell
ROSTER, rarity = {}, None
for line in open(os.path.join(REPO, "game/src/shared/Data/Fish.luau")):
    if m := re.match(r'add\((\d), "[^"]+", "(\w+)"', line):
        rarity = m[2] if m[1] == "0" else None
    if rarity:
        for n, label in re.findall(r'\{ "([a-z-]+)", "([^"]+)"', line):
            ROSTER[n] = {"name": label, "rarity": rarity}
place = {n: i for i, n in enumerate(ROSTER)}

ap = argparse.ArgumentParser()
ap.add_argument("out")
ap.add_argument("--fish", default=",".join(n for n in ROSTER if n in FISH))
ap.add_argument("--glb")
ap.add_argument("--board", help="write the design board's files into this folder (fish, sheets and the island tank)")
o = ap.parse_args()
os.makedirs(o.out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

want = o.fish.split(",")
sheets = {i: Sheet() for i in sorted({place[n] // 15 for n in want})}
for q in sheets.values():
    paint_common(q)
built = {n: FISH[n](sheets[place[n] // 15], place[n] % 15 + 1) for n in want}
mats = {}
for i, q in sheets.items():
    tex = os.path.join(o.out, f"fish-sheet-{i + 1}.png")
    pic = Image.fromarray((np.clip(q.px, 0, 1) * 255 + 0.5).astype(np.uint8))
    pic.save(tex)
    if o.board:
        os.makedirs(o.board, exist_ok=True)
        pic.save(os.path.join(o.board, f"fish-sheet-{i + 1}.webp"), quality=93)
    mats[i] = mat = bpy.data.materials.new(f"FishSheet{i + 1}")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    img = nt.nodes.new("ShaderNodeTexImage")
    img.image = bpy.data.images.load(tex)
    nt.links.new(img.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.55

info, objs = {}, {}
for name in want:
    rig = built[name]
    me = bpy.data.meshes.new(name)
    me.from_pydata(rig.v, [], rig.f)
    layer = me.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", np.array([c for f in rig.t for c in f], float).ravel())
    me.materials.append(mats[place[name] // 15])
    ob = objs[name] = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    for b in rig.bones:
        ob.vertex_groups.new(name=b["name"])
    for v, w in enumerate(rig.weights()):
        for i, q in w:
            ob.vertex_groups[i].add([v], q, "REPLACE")
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.validate()  # drops doubled faces at the sharp tips
    me.shade_smooth()
    info[name] = {"tris": len(me.polygons), "size": (np.max(rig.v, 0) - np.min(rig.v, 0)).round(3).tolist(), "move": rig.move, "bones": rig.bones}
for n, ob in objs.items():  # every closed shape must face outwards, or Roblox lights it wrongly
    me, seen = ob.data, {}
    root = list(range(len(me.vertices)))

    def top(i):
        while root[i] != i:
            root[i] = root[root[i]]
            i = root[i]
        return i

    for f in me.polygons:
        for v in f.vertices[1:]:
            root[top(v)] = top(f.vertices[0])
    for f in me.polygons:
        a, b, c = (me.vertices[v].co for v in f.vertices)
        seen.setdefault(top(f.vertices[0]), []).append((a, b, c))
    for tris in seen.values():
        mid = sum((sum(t, Vector()) for t in tris), Vector()) / (3 * len(tris))
        vol = sum((a - mid).dot((b - mid).cross(c - mid)) for a, b, c in tris)
        if vol < -1e-5:
            print("Error: inside out", ob.name, len(tris), "triangles", round(vol, 4))
print({n: (i["tris"], len(i["bones"])) for n, i in info.items()})

if o.glb:
    for i, name in enumerate(want):
        arm = bpy.data.objects.new(name + "_rig", bpy.data.armatures.new(name + "_rig"))
        scene.collection.objects.link(arm)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        for b in built[name].bones:  # every bone points the same way, so a turn means the same thing on all of them
            e = arm.data.edit_bones.new(b["name"])
            e.head, e.tail = b["pivot"], Vector(b["pivot"]) + Vector((0, 0.1, 0))
            if b["parent"]:
                e.parent = arm.data.edit_bones[b["parent"]]
        bpy.ops.object.mode_set(mode="OBJECT")
        objs[name].parent = arm
        objs[name].modifiers.new("Rig", "ARMATURE").object = arm
    bpy.ops.export_scene.gltf(filepath=os.path.join(o.out, o.glb), export_format="GLB", export_animations=False)
    json.dump(info, open(os.path.join(o.out, o.glb.replace(".glb", ".json")), "w"), indent=1)

if o.board:
    # packed triangles: position int16 x4, normal int8 x4, texture uint16 x2, bones uint8 x4, weights uint8 x4 (24 bytes a corner),
    # each different corner once, and a list of which corners make the triangles
    def b64(b):
        return base64.b64encode(b).decode()

    def pack(ob, basis=None):
        me = ob.data
        me.calc_loop_triangles()
        tri = np.empty(len(me.loop_triangles) * 3, np.int32)
        me.loop_triangles.foreach_get("loops", tri)
        vi = np.empty(len(me.loops), np.int32)
        me.loops.foreach_get("vertex_index", vi)
        co = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        no = np.empty(len(me.loops) * 3)
        me.corner_normals.foreach_get("vector", no)
        tx = np.empty(len(me.loops) * 2)
        me.uv_layers[0].data.foreach_get("uv", tx)
        co, no, tx = co.reshape(-1, 3)[vi[tri]], no.reshape(-1, 3)[tri], tx.reshape(-1, 2)[tri]
        if basis is not None:
            co = co @ basis[:3, :3].T + basis[:3, 3]
            no = no @ np.linalg.inv(basis[:3, :3])
            no /= np.linalg.norm(no, axis=1, keepdims=True)
        k = float(np.abs(co).max())
        lo = float(np.floor(tx.min()))
        span = float(np.ceil(tx.max())) - lo
        out = np.zeros(len(co), [("p", "<i2", 4), ("n", "i1", 4), ("t", "<u2", 2), ("b", "u1", 4), ("w", "u1", 4)])
        out["p"][:, :3] = np.round(co / k * 32767)
        out["n"][:, :3] = np.round(no * 127)
        out["t"] = np.round((tx - lo) / span * 65535)
        wb, ww = np.zeros((len(me.vertices), 4), int), np.zeros((len(me.vertices), 4))
        ww[:, 0] = 1
        for v in me.vertices:
            for j, g in enumerate(sorted(v.groups, key=lambda g: -g.weight)[:4]):
                wb[v.index, j], ww[v.index, j] = g.group, g.weight
        ww = np.round(ww / ww.sum(1, keepdims=True) * 255)
        ww[:, 0] += 255 - ww.sum(1)
        out["b"], out["w"] = wb[vi[tri]], ww[vi[tri]]
        rows, order = np.unique(out.view("V24"), return_inverse=True)
        assert len(rows) < 65536, ob.name
        return {"k": k, "uv": [lo, span], "n": len(co), "d": b64(rows.tobytes()), "i": b64(order.astype("<u2").tobytes())}

    def write(name, data):
        with open(os.path.join(o.board, name), "w") as f:
            json.dump(data, f, separators=(",", ":"))

    groups = {}
    for n in want:
        groups.setdefault(place[n] // BUNDLE, {})[n] = {**pack(objs[n]), "move": built[n].move, "bones": built[n].bones, "box": [np.min(built[n].v, 0).round(2).tolist(), np.max(built[n].v, 0).round(2).tolist()], **getattr(built[n], "extra", {})}
    for i, group in groups.items():
        write(f"fish-{i + 1}.json", group)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(REPO, "assets/art/models/painted/tank-2026-12-26.glb"))
    bpy.context.view_layer.update()
    tank = {ob.name: pack(ob, np.array(ob.matrix_world)) for ob in set(bpy.data.objects) - before if ob.type == "MESH"}
    buf = io.BytesIO()
    Image.open(os.path.join(REPO, "assets/art/textures/trim-wood.png")).convert("RGB").save(buf, "JPEG", quality=85)
    write("fish-core.json", {"tank": tank, "wood": b64(buf.getvalue()), "fish": {n: {**ROSTER[n], "file": f"fish-{place[n] // BUNDLE + 1}.json", "sheet": f"fish-sheet-{place[n] // 15 + 1}.webp"} for n in ROSTER}})
