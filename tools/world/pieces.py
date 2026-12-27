"""Turn node-export.mjs output into a GLB and its map data: python pieces.py IN.json OUT.glb OUT-map-data.json"""
import json
import sys

import bpy
import numpy as np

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
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_animations=False)
json.dump(d["map"], open(data, "w"), separators=(",", ":"))
