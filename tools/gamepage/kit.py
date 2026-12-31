"""Shared scene for the game page art (icon, thumbnails, trailer storyboard). Needs bpy, numpy, Pillow.

Axes: x right, y away from the camera at the default view, z up. One unit is one stud. The rider faces +y at turn=0.
Usage: `from kit import *`, `start()`, add things, `shoot(path, w, h, cam, target, lens)`.
"""
import math
import os
import pathlib
import random
import sys

import bpy
import numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance, ImageChops

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/world"))
from mapkit import INK, PAINTED, has_ink, load, shell, width  # noqa: E402

TEX = ROOT / "assets/art/textures/fish-style"
TMP = pathlib.Path(f"/tmp/gamepage/{os.getpid()}")  # each run has its own scratch pictures
TMP.mkdir(parents=True, exist_ok=True)
D, C = bpy.data, bpy.context
V = Vector


def lin(h):
    v = [int(h.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in v)


def link(o):
    C.scene.collection.objects.link(o)
    return o


def mat(name, colour="#ffffff", img=None, rough=.6, glow=0.0, alpha=1.0, spec=.3):
    """Plain or textured material. img: a PIL image or a path."""
    if name in D.materials:
        return D.materials[name]
    m = D.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    b = next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*lin(colour), 1)
    b.inputs["Roughness"].default_value, b.inputs["Specular IOR Level"].default_value, b.inputs["Alpha"].default_value = rough, spec, alpha
    if img is not None:
        if isinstance(img, Image.Image):
            p = TMP / f"{name}.png"
            img.save(p)
            img = p
        i = t.nodes.new("ShaderNodeTexImage")
        i.image = D.images.load(str(img))
        t.links.new(i.outputs[0], b.inputs["Base Color"])
        if glow:
            t.links.new(i.outputs[0], b.inputs["Emission Color"])
    if glow:
        if img is None:
            b.inputs["Emission Color"].default_value = (*lin(colour), 1)
        b.inputs["Emission Strength"].default_value = glow
    return m


def card_mat(name, img, strength=1.0):
    """Unlit picture with transparency; it casts no shadow. For glows, clouds and streaks."""
    if name in D.materials:
        return D.materials[name]
    m = D.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    i, e, c, x, o = (t.nodes.new("ShaderNode" + k) for k in ("TexImage", "Emission", "BsdfTransparent", "MixShader", "OutputMaterial"))
    p = TMP / f"{name}.png"
    img.save(p)
    i.image, i.extension = D.images.load(str(p)), "CLIP"
    e.inputs[1].default_value = strength
    t.links.new(i.outputs[0], e.inputs[0])
    t.links.new(i.outputs[1], x.inputs[0])
    t.links.new(c.outputs[0], x.inputs[1])
    t.links.new(e.outputs[0], x.inputs[2])
    t.links.new(x.outputs[0], o.inputs[0])
    return m


def ink_mat(colour=(.040, .012, .006)):
    n = "ink%.3f%.3f%.3f" % tuple(colour)
    if n in D.materials:
        return D.materials[n]
    m = D.materials.new(n)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    g, e, c, x, o = (t.nodes.new("ShaderNode" + k) for k in ("NewGeometry", "Emission", "BsdfTransparent", "MixShader", "OutputMaterial"))
    e.inputs[0].default_value = (*colour, 1)
    t.links.new(g.outputs["Backfacing"], x.inputs[0])
    t.links.new(e.outputs[0], x.inputs[1])
    t.links.new(c.outputs[0], x.inputs[2])
    t.links.new(x.outputs[0], o.inputs[0])
    return m


def inked(o, wide=.05):
    """Add the dark outline round an object, as the game's models have."""
    C.view_layer.update()
    me = shell(D.meshes.new_from_object(o.evaluated_get(C.evaluated_depsgraph_get())), wide)
    me.materials.clear()
    me.materials.append(ink_mat())
    q = link(D.objects.new(o.name + "_ink", me))
    q.parent = o
    q.visible_shadow = q.visible_diffuse = q.visible_glossy = q.visible_transmission = False
    return o


def box(w, d, h, r, m, face=None):
    """Rounded box: w along x, d along y, h along z. face: material of the +y side, uv flat over it."""
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = C.object
    o.data.transform(Matrix.Diagonal((w, d, h, 1)))
    b = o.modifiers.new("b", "BEVEL")
    b.width, b.segments, b.limit_method = min(r, .49 * min(w, d, h)), 5, "NONE"
    C.view_layer.update()
    me = D.meshes.new_from_object(o.evaluated_get(C.evaluated_depsgraph_get()))
    o.modifiers.clear()
    o.data = me
    me.shade_smooth()
    me.materials.clear()
    me.materials.append(m)
    if face:
        me.materials.append(face)
    uv = (me.uv_layers.active or me.uv_layers.new()).data
    for p in me.polygons:
        front = p.normal.y > .55
        p.material_index = 1 if face and front else 0
        for l in p.loop_indices:
            c = me.vertices[me.loops[l].vertex_index].co
            if face and front:
                uv[l].uv = (.5 - c.x / w, .5 + c.z / h)
            else:  # boxes keep a steady pattern size
                a = c.y if abs(p.normal.x) > .7 else c.x
                uv[l].uv = (a / 2 + .5, c.z / 2 + .5) if abs(p.normal.z) < .7 else (c.x / 2 + .5, c.y / 2 + .5)
    return o


# ---------- the rider: the blocky angler of the gameplay film ----------
SKIN = "#f3bf8d"


def _shirt():
    im = Image.new("RGB", (512, 512), "#1f6fe0")
    g = ImageDraw.Draw(im)
    for x, y, r in [(50, 54, 34), (150, 36, 24), (208, 100, 34), (110, 128, 30), (38, 176, 28), (170, 190, 36), (96, 226, 22), (240, 230, 20)]:
        x, y, r = x * 2, y * 2, r * 2
        for i in range(5):
            a = i / 5 * 6.283 + x
            cx, cy = x + math.cos(a) * r * .62, y + math.sin(a) * r * .62
            g.ellipse((cx - r * .45, cy - r * .45, cx + r * .45, cy + r * .45), "#ffffff")
        g.ellipse((x - r * .24, y - r * .24, x + r * .24, y + r * .24), "#ffd23c")
    return im


def _face(mood):
    k = 4
    im = Image.new("RGB", (256 * k, 256 * k), SKIN)
    g = ImageDraw.Draw(im)
    E = lambda x, y, rx, ry, c: g.ellipse([(x - rx) * k, (y - ry) * k, (x + rx) * k, (y + ry) * k], c)
    line = lambda pts, c, w: (g.line([(a * k, b * k) for a, b in pts], c, w * k, "curve"), [E(a, b, w / 2, w / 2, c) for a, b in pts])
    dark, red = "#2b1a14", "#7d2320"
    if mood == "awe":
        for x in (84, 172):
            E(x, 124, 31, 31, dark), E(x, 124, 27, 27, "#fff"), E(x, 121, 14, 14, dark), E(x + 5, 115, 5, 5, "#fff")
    else:
        h = {"grit": 18, "joy": 25}.get(mood, 23)
        for x in (84, 172):
            E(x, 124, 17, h, dark), E(x + 6, 115, 7, 7, "#fff"), E(x - 5, 134, 3.5, 3.5, "#fff")
    if mood in ("grit", "awe"):
        d = 11 if mood == "grit" else -7
        for q in (-1, 1):
            line([(128 + q * 66, 90 - d), (128 + q * 26, 90 + d)], "#5b3320", 10)
    for x in (54, 202):
        E(x, 160, 15, 9, "#ff9d86")
    if mood == "grit":
        g.rounded_rectangle([90 * k, 158 * k, 166 * k, 194 * k], 12 * k, red)
        g.rounded_rectangle([96 * k, 163 * k, 160 * k, 189 * k], 7 * k, "#fff")
        for x in (112, 128, 144):
            line([(x, 164), (x, 188)], "#c9a99a", 2)
        line([(97, 176), (159, 176)], "#c9a99a", 2)
    elif mood == "awe":
        E(128, 186, 18, 25, red), E(128, 200, 11, 8, "#ff7a70")
    else:  # a wide open smile
        w = 36 if mood == "joy" else 28
        g.pieslice([(128 - w) * k, (156 - w) * k, (128 + w) * k, (156 + w) * k], 0, 180, red)
        g.pieslice([(128 - w * .8) * k, (150 - w * .35) * k, (128 + w * .8) * k, (157 + w * .3) * k], 0, 180, "#fff")
        E(128, 156 + w * .72, w * .48, w * .22, "#ff7a70")
    return im


# hip, hands and feet in the rider's own space: x right, y forward, z up
POSES = {
    # towed: leaning back against the pull, sideways on the board
    "tow": dict(hip=(0, -.55, 1.75), lean=-.30, side=.0, twist=.25, nod=.02, look=.15, L=(-.25, 1.55, 3.2), R=(.45, 1.25, 3.0), FL=(-.55, .95, 0), FR=(.6, -.9, 0)),
    # the same, crouched low, for a tube or a landing
    "crouch": dict(hip=(0, -.5, 1.25), lean=.22, side=.0, twist=.35, nod=-.1, look=.1, L=(-.35, 1.75, 2.7), R=(.4, 1.45, 2.5), FL=(-.6, 1.2, 0), FR=(.65, -1.15, 0)),
    # both arms up, for holding a fish over the head
    "hold": dict(hip=(0, 0, 2.0), lean=-.04, side=0, twist=0, nod=.08, look=0, L=(-1.25, .25, 5.6), R=(1.25, .25, 5.6), FL=(-.6, .1, 0), FR=(.6, -.1, 0)),
    # arms out to the sides, in the air
    "fly": dict(hip=(0, 0, 1.45), lean=.15, side=-.15, twist=.3, nod=.05, look=.2, L=(-2.7, .4, 4.1), R=(1.3, 1.6, 3.6), FL=(-.6, .9, 0), FR=(.7, -.9, 0)),
    # hands in front, holding something small
    "show": dict(hip=(0, 0, 2.0), lean=0, side=0, twist=0, nod=.0, look=0, L=(-.62, 1.5, 3.1), R=(.62, 1.5, 3.1), FL=(-.55, 0, 0), FR=(.55, 0, 0)),
    "stand": dict(hip=(0, 0, 2.0), lean=0, side=0, twist=0, nod=0, look=0, L=(-1.45, .2, 1.9), R=(1.45, .2, 1.9), FL=(-.5, 0, 0), FR=(.5, 0, 0)),
}


def _bend(a, b, l1, l2, way):
    d = b - a
    n = min(d.length, (l1 + l2) * .999)
    d.normalize()
    x = (l1 * l1 - l2 * l2 + n * n) / (2 * n)
    w = (way - d * way.dot(d)).normalized()
    return a + d * x + w * math.sqrt(max(0, l1 * l1 - x * x)), a + d * n


def rider(at=(0, 0, 0), turn=0, pose="tow", face="calm", tilt=(0, 0), scale=1, **change):
    """turn: radians, 0 looks along +y. tilt: (nose up, roll right). change: any pose value, such as nod=.3.
    Returns (group, right palm in world space, left palm). Pose names: see POSES. Faces: calm, joy, grit, awe."""
    p = {**POSES[pose], **change}
    g = link(D.objects.new("rider", None))
    skin, khaki, cream, hair, shirt = mat("skin", SKIN), mat("khaki", "#c9a56b"), mat("cream", "#fff4e2"), mat("hair", "#5b3320"), mat("shirt", img=_shirt())
    hip = V(p["hip"])
    q = Matrix.Rotation(p["twist"], 3, "Z") @ Matrix.Rotation(-p["lean"], 3, "X") @ Matrix.Rotation(p["side"], 3, "Y")
    on = lambda x, y, z: q @ V((x, y, z)) + hip
    add = lambda o, pos, rot, wide=.045: (setattr(o, "matrix_world", Matrix.Translation(pos) @ rot.to_4x4()), inked(o, wide), setattr(o, "parent", g))
    add(box(1.92, 1.08, .5, .16, khaki), on(0, 0, .18), q)
    add(box(1.9, 1.05, 1.75, .2, shirt), on(0, 0, 1.2), q)
    head = link(D.objects.new("head", None))
    head.matrix_world = Matrix.Translation(on(0, .02, 2.72)) @ (Matrix.Rotation(p["look"] + p["twist"] * .5, 4, "Z") @ Matrix.Rotation(-p["nod"], 4, "X"))
    head.parent = g

    def on_head(o, x, y, z, wide=.04):
        inked(o, wide)
        o.parent = head
        o.matrix_parent_inverse = Matrix()
        o.matrix_basis = Matrix.Translation((x, y, z)) @ o.matrix_basis.to_3x3().to_4x4()
    on_head(box(1.36, 1.24, 1.25, .3, skin, mat("face-" + face, img=_face(face), rough=.7)), 0, 0, 0)
    on_head(box(1.5, .72, .8, .24, hair), 0, -.40, .22)
    for x, y, z in [(-.64, -.32, -.12), (.64, -.32, -.12), (-.3, -.7, -.2), (.12, -.72, -.26), (.48, -.66, -.18)]:
        on_head(box(.42, .4, .55, .16, hair), x, y, z)
    for x in (-.4, .05, .45):
        on_head(box(.45, .3, .34, .13, hair), x, .56, .42)
    prof = [(0, .86), (.55, .86), (.74, .76), (.84, .3), (.88, .16), (1.38, -.12), (1.42, -.2), (1.34, -.22), (.86, .02), (0, .02)]
    for nm, pr, m in (("hat", prof, mat("hat", "#e2c08d")), ("band", [(.86, .32), (.915, .3), (.935, .16), (.9, .14)], mat("band", "#a8743e"))):
        n, vs, fs = 40, [], []
        for r, z in pr:
            vs += [(r * math.cos(i / n * math.tau), r * math.sin(i / n * math.tau), z) for i in range(n)]
        for j in range(len(pr) - 1):
            fs += [(j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n) for i in range(n)]
        me = D.meshes.new(nm)
        me.from_pydata(vs, [], fs)
        me.validate()
        import bmesh
        b = bmesh.new()
        b.from_mesh(me)
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=.001)
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
        b.to_mesh(me)
        b.free()
        me.shade_smooth()
        me.materials.append(m)
        o = link(D.objects.new(nm, me))
        if nm == "hat":
            on_head(o, 0, 0, .5)
        else:
            o.parent = head
            o.location = (0, 0, .5)

    fwd = q @ V((0, 1, 0))
    palms = {}

    def lay(o, a, b):
        z = (a - b).normalized()
        x = fwd.cross(z).normalized()
        y = z.cross(x)
        add(o, (a + b) / 2, Matrix((x, y, z)).transposed())
    for s, k in (("L", -1), ("R", 1)):
        sh = on(k * 1.2, 0, 1.72)
        el, ha = _bend(sh, V(p[s]), .95, 1.0, q @ V((k * .7, -.5, -1)))
        lay(box(.8, .8, 1.12, .17, shirt), sh, el)
        lay(box(.7, .7, 1.12, .17, skin), el, ha)
        palms[s] = ha
        foot = V(p["F" + s]) + V((0, 0, .35))
        kn, an = _bend(on(k * .48, 0, .05), foot, 1.05, 1.0, q @ V((k * .5, 1, .25)))
        lay(box(.92, .92, 1.2, .17, khaki), on(k * .48, 0, .05), kn)
        lay(box(.78, .78, 1.1, .17, skin), kn, an)
        add(box(.86, 1.25, .42, .17, cream), an + V((0, .16, -.14)), Matrix.Rotation(p.get("toes", 0), 3, "Z"))
    M = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(tilt[0], 4, "X") @ Matrix.Rotation(tilt[1], 4, "Y") @ Matrix.Scale(scale, 4)
    g.matrix_world = M
    C.view_layer.update()
    return g, M @ palms["R"], M @ palms["L"]


def board(at=(0, 0, 0), turn=0, tilt=(0, 0), scale=1, base="#ffc42e", stripe="#f2822a"):
    """The yellow surfboard, 6.2 long, nose along +y at turn=0. The deck is at z = .25: put the rider's `at` there."""
    half = lambda u: .98 * math.sin(math.pi * min(1, max(0, u * .9 + .055))) ** .62
    n = 60
    rings = [(.90, .16), (1, .06), (1.0, -.06), (.88, -.15)]
    rise = lambda y: max(0, min(1, (y - 1.4) / 1.8)) ** 2 * .55
    vs, fs = [], []
    for s, z in rings:
        for i in range(n + 1):
            u = i / n
            vs.append((half(u) * s * 1.05, (u - .5) * 6.2 * (.97 + .03 * s), z + rise((u - .5) * 6.2)))
        for i in range(n, -1, -1):
            u = i / n
            vs.append((-half(u) * s * 1.05, (u - .5) * 6.2 * (.97 + .03 * s), z + rise((u - .5) * 6.2)))
    m = 2 * (n + 1)
    for j in range(len(rings) - 1):
        fs += [(j * m + i, j * m + (i + 1) % m, (j + 1) * m + (i + 1) % m, (j + 1) * m + i) for i in range(m)]
    for j, up in ((0, 1), (len(rings) - 1, 0)):  # deck and bottom, in strips
        for i in range(n):
            f = (j * m + i, j * m + i + 1, j * m + m - 2 - i, j * m + m - 1 - i)
            fs.append(f if up else f[::-1])
    me = D.meshes.new("board")
    me.from_pydata(vs, [], fs)
    import bmesh
    b = bmesh.new()
    b.from_mesh(me)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.to_mesh(me)
    b.free()
    me.shade_smooth()
    im = Image.new("RGB", (512, 1440), base)
    g = ImageDraw.Draw(im)
    pts = [(256 + s * half(.07 + .86 * t) * 172, 1440 * (.93 - .86 * t)) for s, r in ((1, 1), (-1, -1)) for t in [i / 40 for i in range(41)][::r]]
    g.line(pts + pts[:1], "#fff6da", 18, "curve")
    g.rectangle((0, 240, 512, 292), stripe)
    g.rectangle((0, 316, 512, 336), stripe)
    uv = me.uv_layers.new().data
    for l in me.loops:
        c = me.vertices[l.vertex_index].co
        uv[l.index].uv = (c.x / 2.3 + .5, c.y / 6.5 + .5)
    me.materials.append(mat("board" + base.strip("#") + stripe.strip("#"), img=im, rough=.3))
    o = link(D.objects.new("board", me))
    inked(o, .055)
    for x in (-.45, 0, .45):
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=.3, depth=.6, rotation=(math.pi, 0, 0), location=(x, -2.5 if not x else -2.1, -.38))
        C.object.scale = (.2, 1, 1)
        C.object.data.materials.append(mat("fin", "#f2822a"))
        C.object.parent = o
    o.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(tilt[0], 4, "X") @ Matrix.Rotation(tilt[1], 4, "Y") @ Matrix.Scale(scale, 4)
    return o


def tube(pts, r0, r1, m, bands=None, ink=0):
    """A round rod through the points, thick r0 to thin r1."""
    n, vs, fs = 10, [], []
    pts = [V(p) for p in pts]
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        a = d.orthogonal().normalized() if i == 0 else (a - d * a.dot(d)).normalized()  # noqa: F821
        c, r = d.cross(a), r0 + (r1 - r0) * i / (len(pts) - 1)
        vs += [p + (a * math.cos(k / n * math.tau) + c * math.sin(k / n * math.tau)) * r for k in range(n)]
    for i in range(len(pts) - 1):
        fs += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    me = D.meshes.new("tube")
    me.from_pydata(vs, [], fs)
    me.shade_smooth()
    for x in [m] + (bands or []):
        me.materials.append(x)
    if bands:
        for f in me.polygons:
            i = f.index // n
            f.material_index = 2 if i < 3 else 1 if i % 5 == 4 else 0
    o = link(D.objects.new("tube", me))
    if ink:
        inked(o, ink)
    return o


def rod(palm, way, pull, bend=.8, length=7.2, scale=1):
    """The fishing rod from the palm along `way`, its tip bent towards the point `pull`. Returns the tip."""
    palm, way = V(palm), V(way).normalized()
    p = palm - way * .7 * scale
    pts, n = [p.copy()], 24
    for i in range(n):
        s = (i + .5) / n
        d = way.lerp((V(pull) - p).normalized(), bend * s ** 1.6).normalized()
        p = p + d * (length + .7) / n * scale
        pts.append(p.copy())
    tube(pts, .15 * scale, .05 * scale, mat("rod", "#b5652b"), [mat("rodband", "#ffd166"), mat("grip", "#6b3a1e")], .035 * scale)
    side = way.cross(V((0, 0, 1))).normalized()
    c = palm + way * .55 * scale + V((0, 0, -.38)) * scale
    for r, h, m in ((.34, .3, mat("reel", "#5c6b78")), (.2, .4, mat("reelcap", "#ffb52e"))):
        bpy.ops.mesh.primitive_cylinder_add(radius=r * scale, depth=h * scale, location=c)
        C.object.rotation_mode = "QUATERNION"
        C.object.rotation_quaternion = side.to_track_quat("Z", "Y")
        C.object.data.materials.append(m)
        inked(C.object, .035)
    return pts[-1]


def line(a, b, sag=0, r=.035):
    a, b = V(a), V(b)
    return tube([a.lerp(b, i / 16) - V((0, 0, sag * 4 * (i / 16) * (1 - i / 16))) for i in range(17)], r, r, mat("line", "#ffffff", glow=.8))


# ---------- the real fish ----------
def _cull(m):
    t = m.node_tree
    o = next(x for x in t.nodes if x.type == "OUTPUT_MATERIAL")
    old = o.inputs["Surface"].links[0].from_socket
    g, p, a, c, x = (t.nodes.new("ShaderNode" + k) for k in ("NewGeometry", "LightPath", "Math", "BsdfTransparent", "MixShader"))
    a.operation, a.use_clamp = "SUBTRACT", True
    t.links.new(p.outputs["Is Camera Ray"], a.inputs[0])
    t.links.new(g.outputs["Backfacing"], a.inputs[1])
    t.links.new(a.outputs[0], x.inputs["Fac"])
    t.links.new(c.outputs[0], x.inputs[1])
    t.links.new(old, x.inputs[2])
    t.links.new(x.outputs[0], o.inputs["Surface"])


def fish(name, at=(0, 0, 0), length=5, turn=0, pitch=0, roll=0, curl=0, up=0, bones=None, light=.22):
    """A sculpted fish from the game. turn=0 swims along +y; pitch lifts the nose; curl/up bend the spine sideways/upwards (radians in all).
    bones: {bone name: (x, y, z) radians} for more. length: longest side in studs. light: how much it glows by itself, so it never goes dark.
    Returns the armature; o['r'] is half its length."""
    before = set(D.objects)
    bpy.ops.import_scene.gltf(filepath=f"/mnt/project-files/fish/roblox/glb/{name}.glb")
    new = set(D.objects) - before
    arm = next(o for o in new if o.type == "ARMATURE")
    for o in list(new):
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            D.objects.remove(o)
        elif o.type == "MESH":
            size = max(o.dimensions)
            for m in o.data.materials:
                b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
                i = next(x for x in m.node_tree.nodes if x.type == "TEX_IMAGE")
                m.node_tree.links.new(i.outputs[0], b.inputs["Emission Color"])
                b.inputs["Emission Strength"].default_value, b.inputs["Roughness"].default_value = light, .42
                _cull(m)
    spine = [b for b in arm.pose.bones if b.name.startswith(("Spine", "Tail")) and b.name[-1].isdigit() and not any(k in b.name for k in ("TailB", "TailC"))]
    for b in arm.pose.bones:
        b.rotation_mode = "XYZ"
    for k, b in enumerate(spine):  # bend about the world's up and side axes, whatever the bone's own axes are
        R = b.bone.matrix_local.to_3x3()
        e = Matrix.Rotation(curl / len(spine), 3, "Z") @ Matrix.Rotation(up / len(spine), 3, "X")
        b.rotation_euler = (R.inverted() @ e @ R).to_euler()
    for k, r in (bones or {}).items():
        arm.pose.bones[k].rotation_euler = r
    arm.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(pitch, 4, "X") @ Matrix.Rotation(roll, 4, "Y") @ Matrix.Scale(length / size, 4) @ Matrix.Rotation(FACING, 4, "Z")
    C.view_layer.update()
    return arm


FACING = 0  # set after a look at how the files face


# ---------- map pieces ----------
_kit = {}
_data = None


def map_data():
    global _data
    if _data is None:
        import json
        _data = json.loads((PAINTED / "map-data.json").read_text("utf-8"))
        _kit.update(load())
        for me in _kit.values():
            me.use_fake_user = True
    return _data


def piece(name, at=(0, 0, 0), turn=0, scale=1, ink=True):
    """A model of the real map, such as Palm1, SeaRock, Ramp, WhaleBones, IcePeak1, Crystals1, Wreck1, SeaArch, Dock, TankReef, Isle, Lighthouse, Buoy."""
    info = map_data()["pieces"][name]
    M = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z") @ (Matrix.Scale(scale, 4) if isinstance(scale, (int, float)) else Matrix.Diagonal((*scale, 1)))
    out = []
    for k, q in info["meshes"].items():
        me = _kit.get(f"{name}_{k}")
        if not me:
            continue
        me.materials.clear()
        c = info.get("L", [1, .78, .4])
        tex = {"W": "wood", "N": "nature", "S": "sea"}.get(k)
        me.materials.append(mat("trim" + tex, img=TEX / f"trim-{tex}.png", rough=.75, spec=.25) if tex else mat("plain" + name, "#%02x%02x%02x" % tuple(int(v * 255) for v in c), glow=0 if info.get("matte") else 1.5))
        o = link(D.objects.new(name, me))
        o.matrix_world = M
        out.append(o)
        if ink and has_ink(f"{name}_{k}"):
            key = f"{name}_{k}_ink"
            if key not in _kit:
                _kit[key] = shell(me, width(q["size"]))
                _kit[key].materials.clear()
                _kit[key].materials.append(ink_mat(INK[k]))
            o = link(D.objects.new(key, _kit[key]))
            o.matrix_world = M
            o.visible_shadow = o.visible_diffuse = o.visible_glossy = False
            out.append(o)
    return out


# ---------- water ----------
def _pattern():
    p = pathlib.Path("/mnt/project-files/gameplay-build/water-pattern.png")
    return Image.open(p).convert("L")


def sea(shallow="#12a5cb", deep="#0868b8", size=2400, chop=.35, hole=None, lines=.45):
    """The game's sea: teal with pale lines. It darkens towards the horizon. chop: height of the small waves."""
    n = 320
    g = np.sign(np.linspace(-1, 1, n)) * np.abs(np.linspace(-1, 1, n)) ** 2.6 * size
    X, Y = np.meshgrid(g, g)
    near = np.exp(-(np.hypot(X, Y) / 260) ** 2)
    Z = chop * near * (np.sin(X * .33 + Y * .12) * .5 + np.sin(Y * .41 - X * .2 + 1) * .5 + .4 * np.sin(X * .9 + Y * .7))
    me = D.meshes.new("sea")
    me.from_pydata(np.stack([X, Y, Z], -1).reshape(-1, 3).tolist(), [], [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(n - 1) for i in range(n - 1)])
    me.shade_smooth()
    m = D.materials.new("sea")
    m.use_nodes = True
    t = m.node_tree
    N, L = lambda k: t.nodes.new("ShaderNode" + k), t.links.new
    b = next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value, b.inputs["Specular IOR Level"].default_value = .16, .5
    geo, mp, tex, dist, rng, ramp, mix, mul = N("NewGeometry"), N("Mapping"), N("TexImage"), N("CameraData"), N("MapRange"), N("MixRGB"), N("MixRGB"), N("Math")
    p = TMP / "water-pattern.png"
    _pattern().save(p)
    tex.image = D.images.load(str(p))
    tex.image.colorspace_settings.name = "Non-Color"
    mp.inputs["Scale"].default_value = (1 / 34,) * 3
    L(geo.outputs["Position"], mp.inputs[0]), L(mp.outputs[0], tex.inputs[0])
    rng.inputs["From Min"].default_value, rng.inputs["From Max"].default_value = 20, 420
    L(dist.outputs["View Distance"], rng.inputs["Value"])
    ramp.inputs[1].default_value, ramp.inputs[2].default_value = (*lin(shallow), 1), (*lin(deep), 1)
    L(rng.outputs[0], ramp.inputs[0])
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = lines
    L(tex.outputs[0], mul.inputs[0]), L(mul.outputs[0], mix.inputs[0]), L(ramp.outputs[0], mix.inputs[1])
    mix.inputs[2].default_value = (*lin("#c9fbff"), 1)
    L(mix.outputs[0], b.inputs["Base Color"]), L(mix.outputs[0], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = .10
    me.materials.append(m)
    return link(D.objects.new("sea", me))


PROFILE = [(-24, 0), (-15, .5), (-9, 2.2), (-4.5, 5.6), (-1, 8.7), (2.6, 10), (6, 9.6), (8.6, 7.9), (9.9, 5.6), (10.1, 4.6), (9.3, 5.6), (7.4, 7.3), (4.6, 8.2), (1.9, 7.3), (.2, 5.0), (0, 2.8), (1.2, 1.2), (3.6, .3), (7.5, 0), (13, -.15)]


def _spline(P, n):
    P = np.array(P, float)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [P[-2]])


def wave(at=(0, 0, 0), turn=0, height=10, long=70, open_=.75, foam=1.0, seed=3, dark="#0a62b4", mid="#0f9fcf", light="#4fdcdf"):
    """A curling barrel wave. Its hollow side looks along its own +y, and it runs along its own x.
    It is a full barrel at x < 0 and falls away towards +x; open_ (0..1) is how much of the length keeps the full curl.
    Returns (object, spot(x, s) -> world point on the surface, s 0..1 from the back, over the lip (about .47), down the face, to the trough)."""
    rnd = np.random.default_rng(seed)
    k = height / 10
    P = _spline(PROFILE, 8)
    n, xs = len(P), np.linspace(-long / 2, long / 2, 220)
    lip = int(n * .47)

    def shape(x):
        u = (x + long / 2) / long
        a = 1 if u < open_ else math.cos((u - open_) / (1 - open_) * math.pi / 2) ** 1.1  # height left
        c = 1 if u < open_ * .55 else max(0, 1 - (u - open_ * .55) / (open_ * .6)) ** .8  # curl left
        Q = P.copy()
        s = np.linspace(0, 1, n)
        flat = np.stack([np.interp(s, [0, .3, .5, .8, 1], [-24, -6, -1.5, 4.5, 13]), np.interp(s, [0, .18, .36, .47, .58, .78, 1], [0, 2.2, 7.6, 9.4, 7.4, 1.2, -.15])], -1)
        Q = flat * (1 - c) + Q * c
        Q[:, 1] *= a * (1 + .035 * math.sin(x * .7) + .03 * math.sin(x * .29 + 2))
        w = np.exp(-((np.arange(n) - lip) / 6) ** 2)
        Q[:, 0] += w * (.5 * math.sin(x * 1.1) + .35 * math.sin(x * 2.3 + 1)) * c
        Q[:, 1] += w * (.22 * math.sin(x * 1.7 + 2)) * c
        return Q * k
    pts = np.array([[(x, y, z) for y, z in shape(x)] for x in xs])
    me = D.meshes.new("wave")
    me.from_pydata(pts.reshape(-1, 3).tolist(), [], [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(len(xs) - 1) for i in range(n - 1)])
    me.shade_smooth()
    # paint: colour runs up the wall, pale streaks follow the pull of the water, the lip is foam with a scalloped edge
    W, H = 2048, 1024
    S, X = np.meshgrid(np.linspace(0, 1, H), np.linspace(0, 1, W), indexing="ij")
    c = lambda h: np.array([int(h.strip("#")[i:i + 2], 16) for i in (0, 2, 4)], float)
    up = np.interp(S, [0, .3, .46, .56, .72, .9, 1], [.0, .35, .8, 1, .55, .12, .05])[..., None]
    col = np.where(up < .5, c(dark) + (c(mid) - c(dark)) * up * 2, c(mid) + (c(light) - c(mid)) * (up - .5) * 2)
    im = Image.fromarray(col.clip(0, 255).astype(np.uint8))
    g = ImageDraw.Draw(im, "RGBA")
    for _ in range(170):  # streaks on the wall
        x, s0 = rnd.random() * W, rnd.uniform(.5, .8)
        L, w = rnd.uniform(.05, .22), rnd.uniform(3, 9)
        q = [(x + 60 * (t - .5) ** 2 * 4, (s0 + L * t) * H) for t in np.linspace(0, 1, 14)]
        for i in range(13):
            g.line([q[i], q[i + 1]], (226, 255, 255, int(rnd.uniform(90, 190))), max(1, int(w * math.sin(math.pi * (i + 1) / 14))))
    for _ in range(int(900 * foam)):  # foam at the lip
        s, r = .47 + abs(rnd.normal(0, .02)) * rnd.choice([-1.2, .8]), rnd.uniform(5, 15)
        x = rnd.random() * W
        g.ellipse((x - r * 1.4, s * H - r, x + r * 1.4, s * H + r), (255, 255, 255, 255))
    for _ in range(int(240 * foam)):  # drips below it
        x, r, s0, L = rnd.random() * W, rnd.uniform(3, 9), .485, rnd.uniform(.02, .11)
        g.line([(x, s0 * H), (x + rnd.uniform(-8, 8), (s0 + L) * H)], (255, 255, 255, 235), int(r))
        g.ellipse((x - r * .7, (s0 + L) * H - r, x + r * .7, (s0 + L) * H + r), (255, 255, 255, 235))
    uv = me.uv_layers.new().data
    for l in me.loops:
        j, i = divmod(l.vertex_index, n)
        uv[l.index].uv = (j / (len(xs) - 1), 1 - i / (n - 1))
    m = mat(f"wave{seed}{dark}{light}", img=im, rough=.14, glow=.12, spec=.5)
    me.materials.append(m)
    o = link(D.objects.new("wave", me))
    M = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z")
    o.matrix_world = M

    def spot(x, s):
        return M @ V(pts[int(np.clip((x + long / 2) / long, 0, 1) * (len(xs) - 1)), int(np.clip(s, 0, 1) * (n - 1))])
    if foam:
        balls = []
        for x in np.arange(-long / 2, long / 2 * .8, .5 / foam):
            u = (x + long / 2) / long
            c_ = 1 if u < open_ * .55 else max(0, 1 - (u - open_ * .55) / (open_ * .6)) ** .8
            if rnd.random() < .85:
                balls.append((spot(x, .47) + V(rnd.normal(0, .25 * k, 3)), rnd.uniform(.25, .75) * k * (.35 + .65 * c_)))
            if u < open_ * .5 and rnd.random() < .5:
                balls.append((spot(x, .47) + V((rnd.normal(0, .5), rnd.normal(0, .5), -rnd.uniform(.5, 4.5) * k)), rnd.uniform(.08, .28) * k))
        blobs(balls)
    return o, spot


def blobs(balls, colour="#ffffff", glow=.35):
    """Many round foam or water drops at once: [(point, radius)]."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1)
    o = C.object
    v0 = np.array([v.co for v in o.data.vertices])
    f0 = np.array([p.vertices for p in o.data.polygons])
    D.objects.remove(o)
    if not balls:
        return None
    vs = np.concatenate([v0 * r + np.array(p) for p, r in balls])
    fs = np.concatenate([f0 + i * len(v0) for i in range(len(balls))])
    me = D.meshes.new("blobs")
    me.from_pydata(vs.tolist(), [], fs.tolist())
    me.shade_smooth()
    me.materials.append(mat("foam" + colour.strip("#"), colour, glow=glow, rough=.5))
    return link(D.objects.new("blobs", me))


def splash(at, size=3, count=150, up=1.0, seed=1, way=(0, 0, 0), crown=True):
    """Water thrown up round a point. size: its radius in studs. way: a push, such as (0, -2, 0) for spray behind a board."""
    r = random.Random(seed)
    at, way = V(at), V(way)
    out = []
    for i in range(count):
        a, t = r.random() * math.tau, r.random()
        d = size * (.35 + .75 * t)
        h = size * up * 2.1 * (4 * t * (1 - t)) * r.uniform(.35, 1)
        out.append((at + V((math.cos(a) * d, math.sin(a) * d, h)) + way * t, size * r.uniform(.02, .085) * (1.25 - t * .6)))
    if crown:
        for i in range(int(26 + size * 6)):
            a = i / (26 + size * 6) * math.tau
            out.append((at + V((math.cos(a), math.sin(a), 0)) * size * r.uniform(.5, .72) + V((0, 0, r.uniform(0, .12) * size)), size * r.uniform(.10, .19)))
    return blobs(out)


def wake(path, wide=1.2, grow=2.2, seed=5, rise=.5):
    """White water behind a board: points from the board backwards."""
    r = random.Random(seed)
    path = [V(p) for p in path]
    out = []
    for i in range(len(path) - 1):
        a, b = path[i], path[i + 1]
        side = (b - a).cross(V((0, 0, 1))).normalized()
        for _ in range(int((b - a).length * 9)):
            t = r.random()
            k = (i + t) / (len(path) - 1)
            for s in (-1, 1):
                p = a.lerp(b, t) + side * s * wide * (1 + grow * k) * r.uniform(.75, 1.05)
                out.append((p + V((0, 0, r.uniform(-.05, rise) * (1 - k))), r.uniform(.08, .3) * (1.1 - .7 * k)))
    return blobs(out)


def glow(at, size, colour="#ffd23c", strength=1.0, rays=0, power=2.0):
    """A soft light behind something (a flat picture that turns to the camera in shoot())."""
    n = 512
    y, x = np.mgrid[-1:1:n * 1j, -1:1:n * 1j]
    r = np.hypot(x, y)
    a = np.clip(1 - r, 0, 1) ** power
    if rays:
        a *= .55 + .45 * (np.sin(np.arctan2(y, x) * rays) > 0)
    rgb = np.broadcast_to(np.array([int(colour.strip("#")[i:i + 2], 16) for i in (0, 2, 4)], np.uint8), (n, n, 3))
    im = Image.fromarray(np.dstack([rgb, (a * 255 * min(1, strength)).astype(np.uint8)]), "RGBA")
    return card(im, at, size, size, f"glow{colour.strip('#')}{rays}{power}{strength}")


def card(im, at, w, h, name, strength=1.0):
    """A flat picture that faces the camera."""
    me = D.meshes.new(name)
    me.from_pydata([(-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0)], [], [(0, 1, 2, 3)])
    me.uv_layers.new().uv.foreach_set("vector", (0, 0, 1, 0, 1, 1, 0, 1))
    me.materials.append(card_mat(name, im, strength))
    o = link(D.objects.new(name, me))
    o.location = at
    o["faces"] = 1
    o.visible_shadow = o.visible_diffuse = o.visible_glossy = False
    return o


def ribbon(pts, wide, colours=("#fff3a0", "#ff9a1f", "#ff4a12"), name=None, taper=True, normal=(0, 0, 1), alpha=.95):
    """A glowing trail (fire, magic water, a jump arc) through the points, bright at the first point and gone at the last."""
    pts = _spline([tuple(p) for p in pts], 10)
    n = V(normal)
    vs, uvs = [], []
    for i, p in enumerate(pts):
        d = V(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        s = d.cross(n).normalized()
        t = i / (len(pts) - 1)
        w = wide * ((1 - t) ** .7 * (min(1, t * 6 + .35)) if taper else 1)
        vs += [V(p) + s * w / 2, V(p) - s * w / 2]
        uvs += [(t, 0), (t, 1)]
    me = D.meshes.new("ribbon")
    fs = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(pts) - 1)]
    me.from_pydata(vs, [], fs)
    uv = me.uv_layers.new().data
    for l in me.loops:
        uv[l.index].uv = uvs[l.vertex_index]
    c = np.array([[int(h.strip("#")[i:i + 2], 16) for i in (0, 2, 4)] for h in colours], float)
    T, Y = np.meshgrid(np.linspace(0, 1, 256), np.linspace(-1, 1, 64))
    e = np.clip(T * .8 + np.abs(Y) * .45, 0, 1) * (len(c) - 1)
    rgb = np.stack([np.interp(e, range(len(c)), c[:, i]) for i in range(3)], -1)
    a = np.clip((1 - np.abs(Y)) * 3, 0, 1) * np.clip((1 - T) * 1.6, 0, 1) * alpha
    im = Image.fromarray(np.dstack([rgb, a * 255]).clip(0, 255).astype(np.uint8), "RGBA")
    me.materials.append(card_mat(name or "ribbon" + "".join(colours).replace("#", "") + str(alpha), im, 1.15))
    o = link(D.objects.new("ribbon", me))
    o.visible_shadow = o.visible_diffuse = o.visible_glossy = False
    return o


def coin(at, size=1, turn=0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=size, depth=size * .28, location=at, rotation=(math.pi / 2, 0, turn))
    o = C.object
    b = o.modifiers.new("b", "BEVEL")
    b.width, b.segments = size * .07, 3
    o.data.materials.append(mat("coin", "#ffc22e", rough=.25, glow=.25))
    for s in (-1, 1):
        bpy.ops.mesh.primitive_torus_add(major_radius=size * .72, minor_radius=size * .07, major_segments=36)
        q = C.object
        q.parent = o
        q.location = (0, 0, s * size * .14)
        q.data.materials.append(mat("coinrim", "#fff0a0", rough=.3, glow=.3))
    inked(o, size * .07)
    return o


# ---------- light, sky, camera ----------
def start(sun=(.75, -.4, .1), energy=3.3, ambient=.7, sky=("#1f8df0", "#5cc0ff", "#c9f1ff"), clouds=True, seed=2):
    """Empty scene with a sun and a painted sky. sky: colours from the top down to the horizon."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _kit.clear()
    global _data
    _data = None
    s = link(D.objects.new("Sun", D.lights.new("Sun", "SUN")))
    s.data.energy, s.data.color, s.data.angle = energy, (1, .95, .86), .03
    s.rotation_euler = sun
    w = D.worlds.new("W")
    C.scene.world = w
    w.use_nodes = True
    t = w.node_tree
    bg = next(x for x in t.nodes if x.type == "BACKGROUND")
    W, H = 4096, 1024  # upper half of the sky, horizon at the bottom
    c = np.array([[int(h.strip("#")[i:i + 2], 16) for i in (0, 2, 4)] for h in sky], float)
    y = np.linspace(0, 1, H)
    im = Image.fromarray(np.broadcast_to(np.stack([np.interp(y, [0, .55, 1], c[:, i]) for i in range(3)], -1)[:, None], (H, W, 3)).astype(np.uint8)).convert("RGB")
    if clouds:
        r, k = random.Random(seed), 1
        g = ImageDraw.Draw(im)
        for _ in range(26):  # the game's puffy flat-bottomed clouds
            x, base, z = r.random() * W, H * r.choice([.97, .93, .9, .82, .7]), r.uniform(.6, 1.5)
            puffs = [(x + (i - 3) * 34 * z, r.uniform(26, 60) * z * (1 - abs(i - 3) / 5)) for i in range(7)]
            for col, off in (("#bfe4fa", 0), ("#ffffff", -7 * z)):
                for px, pr in puffs:
                    g.pieslice((px - pr * 1.25, base - pr + off, px + pr * 1.25, base + pr + off), 180, 360, col)
    full = Image.new("RGB", (W, H * 2), sky[-1])
    full.paste(im, (0, 0))
    p = TMP / "sky.png"
    full.save(p)
    e, tc, lp, plain, mx, o = (t.nodes.new("ShaderNode" + k) for k in ("TexEnvironment", "TexCoord", "LightPath", "Background", "MixShader", "OutputWorld"))
    e.image = D.images.load(str(p))
    t.links.new(e.outputs[0], bg.inputs[0])
    plain.inputs[0].default_value, plain.inputs[1].default_value = (.55, .78, 1, 1), ambient
    t.links.new(lp.outputs["Is Camera Ray"], mx.inputs[0])
    t.links.new(plain.outputs[0], mx.inputs[1])
    t.links.new(bg.outputs[0], mx.inputs[2])
    for x in [x for x in t.nodes if x.type == "OUTPUT_WORLD" and x != o]:
        t.nodes.remove(x)
    t.links.new(mx.outputs[0], o.inputs[0])


def shoot(path, w, h, cam, target, lens=35, samples=24, roll=0, fstop=None, focus=None):
    S = C.scene
    S.render.engine = "CYCLES"
    S.cycles.samples, S.cycles.use_denoising, S.cycles.max_bounces, S.cycles.transparent_max_bounces = samples, True, 3, 24
    S.cycles.use_adaptive_sampling = True
    S.render.threads_mode, S.render.threads = "FIXED", int(os.environ.get("KIT_THREADS", 2))
    S.view_settings.view_transform = "Standard"
    S.render.resolution_x, S.render.resolution_y, S.render.resolution_percentage = w, h, 100
    S.render.image_settings.file_format = "PNG"
    c = D.objects.get("Cam") or link(D.objects.new("Cam", D.cameras.new("Cam")))
    S.camera = c
    c.location = cam
    q = (V(target) - V(cam)).to_track_quat("-Z", "Y") @ Quaternion((0, 0, 1), roll)
    c.rotation_mode = "QUATERNION"
    c.rotation_quaternion = q
    c.data.lens, c.data.clip_start, c.data.clip_end = lens, .05, 9000
    c.data.sensor_fit, c.data.sensor_width = "HORIZONTAL", 36
    for o in D.objects:
        if o.get("faces"):
            o.rotation_mode = "QUATERNION"
            o.rotation_quaternion = q
    S.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    return Image.open(path).convert("RGB")


# ---------- finishing, in Pillow ----------
_font = None


def font(size):
    """Fredoka One, the game's display letters."""
    global _font
    if _font is None:
        from fontTools.ttLib import TTFont
        f = TTFont(ROOT / "tools/mockup/draws/fredoka-one.woff2")
        f.flavor = None
        _font = TMP / "fredoka-one.ttf"
        f.save(_font)
    return ImageFont.truetype(str(_font), size)


def pop(im, colour=1.14, contrast=1.05):
    return ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(colour)).enhance(contrast)


def text(im, s, xy, size, fill="#ffffff", edge="#3a1d0e", wide=None, anchor="mm", tilt=0, shadow=True):
    """Outlined game letters, drawn at 1x the picture's own pixels."""
    wide = wide or max(3, size // 9)
    L = Image.new("RGBA", im.size, (0, 0, 0, 0))
    g = ImageDraw.Draw(L)
    f = font(size)
    if shadow:
        g.text((xy[0], xy[1] + size * .09), s, edge, f, anchor, stroke_width=wide, stroke_fill=edge)
    g.text(xy, s, fill, f, anchor, stroke_width=wide, stroke_fill=edge)
    if tilt:
        L = L.rotate(tilt, Image.BICUBIC, center=xy)
    out = im.convert("RGBA")
    out.alpha_composite(L)
    return out.convert("RGB")


def sign(im, x, y, w, words="Bait & Ride"):
    """The game's hanging wooden name sign, centred on x with its top at y."""
    s = Image.open(ROOT / "assets/art/ui/bw-sign.png").convert("RGBA")
    s = s.crop(s.getbbox())
    s = s.resize((w, round(s.height * w / s.width)), Image.LANCZOS)
    out = im.convert("RGBA")
    out.alpha_composite(s, (round(x - w / 2), y))
    return out.convert("RGB"), s.height
