"""Build the outline meshes for Roblox: python outline.py OUT.glb OUT.json [--skip Isle,TankReef]

One dark, inside-out shell for each solid mesh, named like it with an i at the end (RodShop_Wi). The JSON gives each
one's size and centre in Roblox axes and its colour; tools/forge/make-build.py hands it to the Studio build.
Roblox must draw one side only (DoubleSided off), or the shell hides the piece."""
import argparse
import json

import bpy

from mapkit import PAINTED, has_ink, load, outline

ap = argparse.ArgumentParser()
ap.add_argument("glb")
ap.add_argument("json")
ap.add_argument("--skip", default="", help="pieces to leave out, by name")
A = ap.parse_args()
bpy.ops.wm.read_factory_settings(use_empty=True)
data = json.loads((PAINTED / "map-data.json").read_text("utf-8"))
kit, out, skip = load(), {}, A.skip.split(",")
used = {e["p"] for e in data["list"]}
for p, info in data["pieces"].items():
    for k, q in info["meshes"].items():
        name = f"{p}_{k}"
        if p in skip or p not in used or not has_ink(name):
            continue
        out[name] = outline(name, kit[name], q["size"])
bpy.ops.export_scene.gltf(filepath=A.glb, export_format="GLB", export_animations=False, export_materials="NONE", export_texcoords=False)
json.dump(out, open(A.json, "w"), separators=(",", ":"))
print(len(out), "outlines,", sum(q["tris"] for q in out.values()), "triangles; in the map",
      sum(out.get(f"{e['p']}_{k}", {"tris": 0})["tris"] for e in data["list"] for k in data["pieces"][e["p"]]["meshes"]))
