"""Turn node-export.mjs output into a GLB and its map data: python pieces.py IN.json OUT.glb OUT-map-data.json [OUTLINE-DATA.json]

With OUTLINE-DATA.json the GLB also gets the dark outlines of these pieces, and their entries in that file are renewed."""
import json
import pathlib
import sys

import bpy
import numpy as np

from mapkit import has_ink, outline

src, glb, data = sys.argv[1:4]
d = json.load(open(src))
bpy.ops.wm.read_factory_settings(use_empty=True)
for name, m in d["meshes"].items():
    me = bpy.data.meshes.new(name)
    me.from_pydata(m["v"], [], m["f"])
    me.uv_layers.new(name="UVMap").uv.foreach_set("vector", np.array([c for f in m["uv"] for c in f], np.float32).ravel())
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=.6)
if len(sys.argv) > 4:
    file = pathlib.Path(sys.argv[4])
    ink = json.loads(file.read_text("utf-8"))
    for name in d["meshes"]:
        if has_ink(name):
            piece, kind = name.rsplit("_", 1)
            ink[name] = outline(name, bpy.data.meshes[name], d["map"]["pieces"][piece]["meshes"][kind]["size"])
    file.write_text(json.dumps(ink, separators=(",", ":")), "utf-8")
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_animations=False)
json.dump(d["map"], open(data, "w"), separators=(",", ":"))
