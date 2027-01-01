"""Draw the real map in Blender with a chosen set of texture sheets. No game file is touched.

python scene.py OUT_DIR --tex DIR [--ink] [--views a,b] [--size 1600x900] [--samples 32]
--tex   folder with trim-wood.png, trim-nature.png and trim-sea.png
--ink   add the dark outline: a slightly larger inside-out copy of the solid pieces, as on the fish
"""
import argparse
import json
import math
import pathlib
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

from mapkit import INK, PAINTED, has_ink, load, shell, width

ROOT = pathlib.Path(__file__).resolve().parents[2]
# name: (camera, target, lens in mm), in map axes: x right, y towards the back, z up
VIEWS = {
    "hub": ((3, -112, 62), (0, 22, 14), 27),
    "island": ((0, 0, 0), (0, 0, 0), 28),  # filled in from the plot's own place below
    "shop": ((-38, -52, 14), (-42, -9, 12), 30),
    "market": ((40, -48, 14), (49, -8, 10), 30),
    "tank": ((0, 0, 0), (0, 0, 0), 30),
    "sea": ((0, 0, 0), (0, 0, 0), 30),
    "cave": ((9, -24, 12.5), (13, 34, 13), 24),
}
FISH_SIZE = 1.5

ap = argparse.ArgumentParser()
ap.add_argument("out")
ap.add_argument("--tex", required=True)
ap.add_argument("--ink", action="store_true")
ap.add_argument("--views", default=",".join(VIEWS))
ap.add_argument("--size", default="1600x900")
ap.add_argument("--samples", type=int, default=32)
ap.add_argument("--sky", default="", help="folder with the painted sky (sheet_sky.py)")
ap.add_argument("--water", default="", help="sea colour as a hex code")
ap.add_argument("--fish", nargs="*", default=[], help="GLB files from tools/fish/build.py: these swim in the first island's tank")
ap.add_argument("--places", default="", help="JSON file, fish name -> {still: [x, y, z, turn, length in studs]} in the tank's own axes, in place of the standard spots")
ap.add_argument("--map", nargs=2, default=[], metavar=("GLB", "DATA"), help="extra pieces and their map data (from pieces.py), to show a layout that is not in the game yet")
ap.add_argument("--only", default="", help="draw only these areas, such as Plot1 (much faster)")
ap.add_argument("--cam", action="append", default=[], help="name:x,y,z:x,y,z:lens in the first plot's own axes (dock towards -y)")
ap.add_argument("--hubcam", action="append", default=[], help="the same in map axes: x right, y towards the back, z up")
ap.add_argument("--player", action="append", default=[], help="x,y,z,turn: a 5-stud player, in the first plot's own axes")
A = ap.parse_args()
pathlib.Path(A.out).mkdir(parents=True, exist_ok=True)
D, C = bpy.data, bpy.context
bpy.ops.wm.read_factory_settings(use_empty=True)
data = json.loads(pathlib.Path(A.map[1] if A.map else PAINTED / "map-data.json").read_text("utf-8"))
if A.only:
    data["list"] = [e for e in data["list"] if e["g"] in A.only.split(",")]


def lin(h):
    v = [int(h.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in v)


def material(name, img=None, colour=None, alpha=1.0, glow=0.0, rough=.75, spec=.25):
    m = D.materials.new(name)
    m.use_nodes = True
    b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value, b.inputs["Specular IOR Level"].default_value = rough, spec
    if img:
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = D.images.load(str(img))
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
        if alpha == "img":
            m.node_tree.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
    else:
        b.inputs["Base Color"].default_value = (*colour, 1)
        if glow:
            b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = (*colour, 1), glow
    if alpha != "img":
        b.inputs["Alpha"].default_value = alpha
    return m


def ink(kind):
    m = D.materials.new("ink" + kind)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    g, e, c, x, o = (t.nodes.new("ShaderNode" + k) for k in ("NewGeometry", "Emission", "BsdfTransparent", "MixShader", "OutputMaterial"))
    e.inputs["Color"].default_value = (*INK[kind], 1)
    t.links.new(g.outputs["Backfacing"], x.inputs["Fac"])  # like Roblox: the side that faces away is not drawn
    t.links.new(e.outputs[0], x.inputs[1])
    t.links.new(c.outputs[0], x.inputs[2])
    t.links.new(x.outputs[0], o.inputs["Surface"])
    return m


def cull(m):
    """Fish carry their outline in the same mesh: hide faces that look away, and let light through all of it."""
    t = m.node_tree
    o = next(x for x in t.nodes if x.type == "OUTPUT_MATERIAL")
    old = o.inputs["Surface"].links[0].from_socket
    g, p, a, c, x = (t.nodes.new("ShaderNode" + k) for k in ("NewGeometry", "LightPath", "Math", "BsdfTransparent", "MixShader"))
    a.operation, a.use_clamp = "SUBTRACT", True  # shown = camera ray and not facing away
    t.links.new(p.outputs["Is Camera Ray"], a.inputs[0])
    t.links.new(g.outputs["Backfacing"], a.inputs[1])
    t.links.new(a.outputs[0], x.inputs["Fac"])
    t.links.new(c.outputs[0], x.inputs[1])
    t.links.new(old, x.inputs[2])
    t.links.new(x.outputs[0], o.inputs["Surface"])


tex = pathlib.Path(A.tex)
MAT = {k: material(k, tex / f"trim-{v}.png") for k, v in (("W", "wood"), ("N", "nature"), ("S", "sea"))}
INKS = {k: ink(k) for k in INK} if A.ink else {}
kit = load(A.map[:1])

tris = inked = 0
shells = {}


def place(e, only=None):
    global tris, inked
    info, x, s = data["pieces"][e["p"]], e["a"], e.get("s", [1, 1, 1])
    M = Matrix.Translation((x[0], -x[2], x[1])) @ Matrix.Rotation(e["r"], 4, "Z") @ Matrix.Diagonal((s[0], s[2], s[1], 1))
    for k, q in info["meshes"].items():
        name = f"{e['p']}_{k}"
        me = kit.get(name)
        if not me:
            print("missing", name)
            continue
        if not me.get("ready"):
            me["ready"] = 1
            me.materials.clear()
            c = info.get("L", [1, .78, .4])
            me.materials.append(MAT.get(k) or material("plain" + e["p"], colour=lin("%02x%02x%02x" % tuple(int(v * 255) for v in c)), glow=0 if info.get("matte") else 1.5))
        o = D.objects.new(name, me)
        o.matrix_world = M
        C.scene.collection.objects.link(o)
        tris += q["tris"]
        if A.ink and has_ink(name):
            if name not in shells:
                shells[name] = shell(me, width(q["size"]))
                shells[name].materials.clear()
                shells[name].materials.append(INKS[k])
            o = D.objects.new(name + "_ink", shells[name])
            o.matrix_world = M
            o.visible_shadow = o.visible_diffuse = o.visible_glossy = False  # it draws a line, it blocks no light
            C.scene.collection.objects.link(o)
            inked += q["tris"]
    for q in info.get("pics", []):
        if e["g"] == "Far":
            continue
        w = q["h"]
        n_, at = Vector((q["face"][0], -q["face"][2], q["face"][1])), Vector((q["at"][0], -q["at"][2], q["at"][1]))
        side = Vector((0, 0, 1)).cross(n_)
        side = side.normalized() if side.length > .01 else Vector((1, 0, 0))
        up = n_.cross(side)
        me = D.meshes.new("pic")
        me.from_pydata([at + side * a * w / 2 + up * b * w / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [], [(0, 1, 2, 3)])
        uv = me.uv_layers.new()
        for i, c in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
            uv.data[i].uv = c
        key = "pic-" + q["icon"]
        me.materials.append(D.materials.get(key) or material(key, ROOT / f"assets/art/icons/{q['icon']}.png", alpha="img"))
        o = D.objects.new("pic", me)
        o.matrix_world = M
        C.scene.collection.objects.link(o)


def leaderboard(e):
    """The face that the game draws on a leaderboard."""
    from PIL import Image, ImageDraw, ImageFont
    b, q = e["board"], data["pieces"][e["p"]]["spots"]["face"]
    im = Image.new("RGBA", (680, 680), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 680, 136), b["color"])
    f = ImageFont.load_default(74)
    d.text((340, 66), b["title"], "white", f, "mm", stroke_width=2)
    cup = Image.open(ROOT / "assets/art/icons/bw-ico-trophy.png").convert("RGBA").resize((330, 330))
    im.alpha_composite(cup, (175, 170))
    d.text((340, 580), "Top 100", "#4a2a16", f, "mm", stroke_width=2)
    png = pathlib.Path(A.out).resolve() / f"board-{b['id']}.png"
    im.save(png)
    s = e["s"][0]
    side = 3.4 * s
    me = D.meshes.new("board")
    me.from_pydata([(a * side, 0, c * side) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new()
    for i, c in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
        uv.data[i].uv = c
    me.materials.append(material("board" + b["id"], png, alpha="img"))
    o = D.objects.new("board", me)
    x = e["a"]
    o.matrix_world = Matrix.Translation((x[0], -x[2], x[1])) @ Matrix.Rotation(e["r"], 4, "Z") @ Matrix.Translation((q[0] * s, -q[2] * s - .15, q[1] * s))
    C.scene.collection.objects.link(o)


def waterfall():
    """The curtain that waterfall.luau makes from beams, as one curved sheet."""
    png = tex / "falls.png"
    nx, nz = 16, 24
    V, F, UV = [], [], []
    for j in range(nz + 1):
        t = j / nz
        for i in range(nx + 1):
            u = i / nx
            wide = 8.4 + 1.2 * t
            V.append((-10.5 + (u * 2 - 1) * wide, 23 - 8 * t ** .45 - .5 * math.sin(u * math.pi * 6) ** 2, 43.4 - 43 * t ** 1.25))
            UV.append((u * 4.5, 1 - t * 2.9))
    F = [(j * (nx + 1) + i, (j + 1) * (nx + 1) + i, (j + 1) * (nx + 1) + i + 1, j * (nx + 1) + i + 1) for j in range(nz) for i in range(nx)]
    me = D.meshes.new("falls")
    me.from_pydata(V, [], F)
    uv = me.uv_layers.new()
    for l in me.loops:
        uv.data[l.index].uv = UV[l.vertex_index]
    m = material("falls", colour=(1, 1, 1), rough=.4)
    t = m.node_tree
    b = next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED")
    i, x = t.nodes.new("ShaderNodeTexImage"), t.nodes.new("ShaderNodeMixRGB")
    i.image = D.images.load(str(png if png.exists() else ROOT / "assets/art/textures/waterfall-streaks.png"))
    x.inputs[1].default_value = (*lin("#35b4e0"), 1)
    t.links.new(i.outputs["Alpha"], x.inputs[0])
    t.links.new(i.outputs["Color"], x.inputs[2])
    t.links.new(x.outputs[0], b.inputs["Base Color"])
    t.links.new(x.outputs[0], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = .25
    me.materials.append(m)
    C.scene.collection.objects.link(D.objects.new("falls", me))
    top = D.meshes.new("stream")  # the stream that feeds it
    top.from_pydata([(-18, 23, 43.2), (-3, 23, 43.2), (-3, 50, 43.2), (-18, 50, 43.2)], [], [(0, 1, 2, 3)])
    for l, c in zip(top.uv_layers.new().uv, ((0, 0), (4, 0), (4, 1.9), (0, 1.9))):
        l.vector = c
    top.materials.append(m)
    C.scene.collection.objects.link(D.objects.new("stream", top))


waterfall()
for e in data["list"]:
    if e.get("board"):
        leaderboard(e)
    if e["g"] in ("Lanes",):
        continue
    place(e)
print("triangles", tris, "outline", inked)

bpy.ops.mesh.primitive_plane_add(size=9000, location=(0, 0, 0))
sea = material("water", colour=lin(A.water or "#17a9c9"), rough=.25)
C.object.data.materials.append(sea)
for e in data["list"]:  # clear water in each island tank
    if e["p"] == "TankReef":
        q = data["pieces"]["TankReef"]["spots"]
        x, r, m, k = e["a"], e["r"], q["water"], q["waterCorner"]
        half = [abs(k[i] - m[i]) for i in range(3)]
        for z, h, name in ((m[1], half[1], ""), (m[1] - half[1] + .2, .2, "floor")):  # the water, and the flat pale floor
            bpy.ops.mesh.primitive_cube_add(size=2, location=Vector((x[0], -x[2], x[1])) + Matrix.Rotation(r, 4, "Z") @ Vector((m[0], -m[2], z)), rotation=(0, 0, r))
            C.object.scale = (half[0] - (.05 if name else 0), half[2] - (.05 if name else 0), h)
            wet = {"colour": lin("#f0deb2")} if name else {"colour": lin("#6ed2fa"), "alpha": .13, "rough": .1}
            C.object.data.materials.append(D.materials.get("tank" + name) or material("tank" + name, **wet))

sun = D.objects.new("Sun", D.lights.new("Sun", "SUN"))
C.scene.collection.objects.link(sun)
sun.data.energy, sun.data.color, sun.data.angle = 3.4, (1, .95, .86), .02
sun.rotation_euler = (.75, -.4, .1)
w = D.worlds.new("W")
C.scene.world = w
w.use_nodes = True
bg = next(x for x in w.node_tree.nodes if x.type == "BACKGROUND")
bg.inputs[0].default_value, bg.inputs[1].default_value = (.5, .76, 1, 1), .85

plot = next(e for e in data["list"] if e["p"] == "Isle")
tank = next(e for e in data["list"] if e["p"] == "TankReef" and e["g"] == plot["g"])
P, T = Vector((plot["a"][0], -plot["a"][2], 0)), Vector((tank["a"][0], -tank["a"][2], tank["a"][1]))
inward = (-P).normalized()
side = Vector((-inward[1], inward[0], 0))
VIEWS["island"] = (P + inward * 66 + side * 18 + Vector((0, 0, 40)), P + Vector((0, 0, 4)), 30)
VIEWS["tank"] = (T + inward * 40 + side * 6 + Vector((0, 0, 11)), T + Vector((0, 0, 6.5)), 34)
VIEWS["sea"] = ((425, -1165, 52), (360, -985, 14), 28)

turned = Matrix.Rotation(plot["r"], 4, "Z")
for c in A.cam:
    name, a, b, lens = c.split(":")
    VIEWS[name] = tuple(P + turned @ Vector([float(v) for v in p.split(",")]) for p in (a, b)) + (float(lens),)

for c in A.hubcam:
    name, a, b, lens = c.split(":")
    VIEWS[name] = tuple(tuple(float(v) for v in p.split(",")) for p in (a, b)) + (float(lens),)

SPOTS = [(-9, 1, 6.8), (-1, 3, 6.6), (9, -1, 6), (3.6, -2, 7), (-4, -3, 10.8), (8.6, 2, 11.4), (3, 4, 11.6), (0, 4, 13)]  # a clear place for each
places = json.loads(pathlib.Path(A.places).read_text()) if A.places else {}
i = 0
for f in A.fish:
    before = set(D.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    new = set(D.objects) - before
    for m in {m for o in new if o.type == "MESH" for m in o.data.materials}:
        cull(m)
    for o in sorted(new, key=lambda o: o.name):
        if o.type == "ARMATURE" and places:
            name = o.name.removesuffix("_rig")
            if name in places:
                x, y, z, turn, long = places[name]["still"]
                o.matrix_world = Matrix.Translation(T) @ Matrix.Rotation(tank["r"], 4, "Z") @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Scale(long / max(next(c for c in o.children).dimensions), 4)
            else:
                o.location.z = -900
        elif o.type == "ARMATURE":
            x, y, z = SPOTS[i % len(SPOTS)]
            seen = math.atan2(*reversed((VIEWS["tank"][0] - T)[:2]))
            turn = .15 if "octopus" in o.name else (.95, -1.0, .8)[i % 3]
            o.matrix_world = Matrix.Translation(T) @ Matrix.Rotation(tank["r"], 4, "Z") @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(seen - tank["r"] + turn, 4, "Z") @ Matrix.Scale(FISH_SIZE, 4)
            i += 1

for c in A.player:
    x, y, z, r = map(float, c.split(","))
    for a, b, colour in (((-.52, 0, 1), (1, 1, 2), "#3b6ea8"), ((.52, 0, 1), (1, 1, 2), "#3b6ea8"), ((0, 0, 3), (2, 1, 2), "#e2574c"), ((-1.52, 0, 3), (1, 1, 2), "#f0c08a"), ((1.52, 0, 3), (1, 1, 2), "#f0c08a"), ((0, 0, 4.6), (1.2, 1.2, 1.2), "#f0c08a"), ((0, 0, 5.15), (1.35, 1.35, .5), "#5a3420")):
        bpy.ops.mesh.primitive_cube_add(size=1)
        o = C.object
        o.matrix_world = Matrix.Translation(P) @ turned @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(r, 4, "Z") @ Matrix.Translation(a) @ Matrix.Diagonal((*b, 1))
        o.data.materials.append(D.materials.get("player" + colour) or material("player" + colour, colour=lin(colour)))

S = C.scene
S.render.engine = "CYCLES"
S.cycles.samples, S.cycles.use_denoising, S.cycles.max_bounces, S.cycles.transparent_max_bounces = A.samples, True, 3, 24
S.view_settings.view_transform = "Standard"
S.render.resolution_x, S.render.resolution_y = map(int, A.size.split("x"))
S.render.use_persistent_data = True
S.render.image_settings.file_format = "PNG"
cam = D.objects.new("Cam", D.cameras.new("Cam"))
C.scene.collection.objects.link(cam)
S.camera = cam
cam.data.clip_end = 60000 if A.sky else 6000
box = []
for k in range(5 if A.sky else 0):  # a sky box round the camera, seen by the camera alone
    m = D.materials.new("sky")
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    i, e, o = (t.nodes.new("ShaderNode" + q) for q in ("TexImage", "Emission", "OutputMaterial"))
    i.image, i.extension = D.images.load(str(pathlib.Path(A.sky).resolve() / ("sky-up.png" if k == 4 else "sky-a.png" if k % 2 == 0 else "sky-b.png"))), "EXTEND"
    t.links.new(i.outputs[0], e.inputs[0])
    t.links.new(e.outputs[0], o.inputs[0])
    me = D.meshes.new("sky")
    me.from_pydata([(a * 9000, 9000, b * 9000) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [], [(0, 1, 2, 3)])
    me.uv_layers.new().uv.foreach_set("vector", (0, 0, 1, 0, 1, 1, 0, 1))
    me.materials.append(m)
    q = D.objects.new("sky", me)
    q.rotation_euler = (math.pi / 2, 0, 0) if k == 4 else (0, 0, k * math.pi / 2)
    q.visible_shadow = q.visible_diffuse = q.visible_glossy = q.visible_transmission = False
    C.scene.collection.objects.link(q)
    box.append(q)
for v in A.views.split(","):
    at, to, lens = VIEWS[v]
    cam.location = at
    for q in box:
        q.location = at
    cam.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    S.render.filepath = f"{pathlib.Path(A.out).resolve()}/{v}.png"
    bpy.ops.render.render(write_still=True)
