"""Build the outline meshes for Roblox: python outline.py OUT.glb OUT.json [--skip Isle,TankReef]

One dark, inside-out shell for each solid mesh, named like it with an i at the end (RodShop_Wi). The JSON gives each
one's size and centre in Roblox axes and its colour; tools/forge/make-build.py hands it to the Studio build.
Roblox must draw one side only (DoubleSided off), or the shell hides the piece."""
import argparse
import json

import bpy

from mapkit import INK, PAINTED, has_ink, load, shell, width

ap = argparse.ArgumentParser()
ap.add_argument("glb")
ap.add_argument("json")
ap.add_argument("--skip", default="", help="pieces to leave out, by name")
A = ap.parse_args()
bpy.ops.wm.read_factory_settings(use_empty=True)
data = json.loads((PAINTED / "map-data.json").read_text("utf-8"))
kit, out, skip = load(), {}, A.skip.split(",")
used = {e["p"] for e in data["list"]}
srgb = lambda x: round(255 * (x * 12.92 if x <= .0031308 else 1.055 * x ** (1 / 2.4) - .055))
for p, info in data["pieces"].items():
    for k, q in info["meshes"].items():
        name = f"{p}_{k}"
        if p in skip or p not in used or not has_ink(name):
            continue
        me = shell(kit[name], width(q["size"]))
        me.materials.clear()
        for a in list(me.uv_layers):
            me.uv_layers.remove(a)
        me.shade_smooth()
        me.name = name + "i"
        o = bpy.data.objects.new(name + "i", me)
        bpy.context.scene.collection.objects.link(o)
        v = [(c.co.x, c.co.z, -c.co.y) for c in me.vertices]
        lo, hi = [min(x) for x in zip(*v)], [max(x) for x in zip(*v)]
        tris = sum(len(f.vertices) - 2 for f in me.polygons)
        assert tris < 19500, name
        out[name] = {"size": [round(b - a, 4) for a, b in zip(lo, hi)], "center": [round((a + b) / 2, 4) for a, b in zip(lo, hi)],
                     "tris": tris, "color": "#%02x%02x%02x" % tuple(srgb(x) for x in INK[k])}
        grew = [a - b for a, b in zip(out[name]["size"], q["size"])]
        if not -.02 < min(grew) <= max(grew) < .5:
            print("look at", name, [round(g, 2) for g in grew])
bpy.ops.export_scene.gltf(filepath=A.glb, export_format="GLB", export_animations=False, export_materials="NONE", export_texcoords=False)
json.dump(out, open(A.json, "w"), separators=(",", ":"))
print(len(out), "outlines,", sum(q["tris"] for q in out.values()), "triangles; in the map",
      sum(out.get(f"{e['p']}_{k}", {"tris": 0})["tris"] for e in data["list"] for k in data["pieces"][e["p"]]["meshes"]))
