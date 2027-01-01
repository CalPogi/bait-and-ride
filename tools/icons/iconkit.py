"""Bait & Ride icon kit: every icon is a small 3D toy, rendered in Blender (bpy) with the same camera, light and outline.

    from iconkit import *
    @icon("ui-daily")
    def daily():
        box((1.6, .4, 1.4), color=RED)
    if __name__ == "__main__": main()      # python3 set_menu.py [names...]  ->  out/<name>.png (512 px, see-through)

Space: x right, z up, y AWAY from the viewer (y = -1 is nearest). Draw around the origin at any size: the camera frames it.
The view is from the front, a little above and from the right (VIEW), so fronts face the viewer and tops and right sides show.
Every call adds one part and returns its Blender object. Parts of different calls get a thin dark line where they meet, unless
they share the same `group` name. All colours are hex strings.
"""
import bpy, math, os, sys
import numpy as np
from mathutils import Vector, Matrix, Euler
from PIL import Image, ImageFilter

INK = "3B2314"
# the shared palette: use these, so the icons belong together
RED, ORANGE, YELLOW, GOLD = "F04438", "FF8A1F", "FFD23F", "FFB81C"
GREEN, LEAF, TEAL, SKY = "4CC94A", "2FA84F", "16B8B0", "38B6FF"
BLUE, NAVY, PURPLE, PINK = "2F7DF0", "27427F", "9B5CF0", "FF7FB0"
WOOD, DARKWOOD, CREAM, WHITE = "C67B3A", "8A4B22", "FFF1D2", "FFFFFF"
STEEL, GREY, DARK, CORAL = "B9C7D6", "8593A3", "4A4456", "FF7A66"
WATER, SAND, ROPE, PEARL = "3CCBEA", "F7D794", "E8BE78", "FBE9F4"
VIEW = (14, 0, 20)          # camera: degrees above, roll, degrees to the right
SIZE, LINE, INNER, MARGIN = 512, 17, 6, 14
_icons = {}
_parts = []

def icon(name, view=None):
    def wrap(f):
        _icons[name] = (f, view or VIEW)
        return f
    return wrap

def _rgb(h):
    c = np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    return tuple(np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)) + (1,)

def _mat(color, gloss, metal, glow, alpha):
    m = bpy.data.materials.new("m"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"].inputs
    b["Base Color"].default_value = _rgb(color)
    b["Roughness"].default_value = 1 - gloss
    b["Metallic"].default_value = metal
    b["Alpha"].default_value = alpha
    if glow:
        b["Emission Color"].default_value = _rgb(color); b["Emission Strength"].default_value = glow
    return m

def _done(o, color, gloss, metal, glow, alpha, loc, rot, bevel, segs, smooth, group, sub=0):
    o.location = loc; o.rotation_euler = Euler([math.radians(a) for a in rot])
    o.data.materials.clear(); o.data.materials.append(_mat(color, gloss, metal, glow, alpha))
    if bevel:
        b = o.modifiers.new("b", "BEVEL"); b.width = bevel; b.segments = segs; b.limit_method = "ANGLE"; b.angle_limit = math.radians(40)
    if sub:
        s = o.modifiers.new("s", "SUBSURF"); s.levels = s.render_levels = sub
    if smooth:
        for p in o.data.polygons: p.use_smooth = True
    o["group"] = group or f"#{len(_parts)}"; o["alpha"] = alpha
    _parts.append(o)
    return o

def _mesh(verts, faces):
    me = bpy.data.meshes.new("p"); me.from_pydata([tuple(map(float, v)) for v in verts], [], faces); me.validate()
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("p", me); bpy.context.scene.collection.objects.link(o)
    return o

def box(size, loc=(0, 0, 0), rot=(0, 0, 0), color=WOOD, bevel=.08, gloss=.55, metal=0, glow=0, alpha=1, group=None):
    """A rounded box: size (width x, depth y, height z)."""
    x, y, z = [s / 2 for s in size]
    v = [(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return _done(_mesh(v, f), color, gloss, metal, glow, alpha, loc, rot, min(bevel, min(size) * .49), 5, True, group)

def ball(r=1, loc=(0, 0, 0), rot=(0, 0, 0), color=RED, gloss=.6, metal=0, glow=0, alpha=1, group=None):
    """A ball; r is a number or (rx, ry, rz) for an egg or a disc."""
    r = (r, r, r) if isinstance(r, (int, float)) else r
    n, m = 48, 24
    v = [(0, 0, r[2])] + [(r[0] * math.sin(math.pi * i / m) * math.cos(2 * math.pi * j / n), r[1] * math.sin(math.pi * i / m) * math.sin(2 * math.pi * j / n), r[2] * math.cos(math.pi * i / m)) for i in range(1, m) for j in range(n)] + [(0, 0, -r[2])]
    f = [(0, 1 + j, 1 + (j + 1) % n) for j in range(n)]
    f += [(1 + i * n + j, 1 + (i + 1) * n + j, 1 + (i + 1) * n + (j + 1) % n, 1 + i * n + (j + 1) % n) for i in range(m - 2) for j in range(n)]
    f += [(len(v) - 1, 1 + (m - 2) * n + (j + 1) % n, 1 + (m - 2) * n + j) for j in range(n)]
    return _done(_mesh(v, f), color, gloss, metal, glow, alpha, loc, rot, 0, 0, True, group)

def lathe(profile, loc=(0, 0, 0), rot=(0, 0, 0), color=STEEL, gloss=.6, metal=0, glow=0, alpha=1, bevel=0, group=None, start=0, turn=360):
    """Spins a profile [(radius, height), ...] round the z axis: bottles, pots, bells, cups."""
    n = 56; full = turn >= 360; k = n if full else n + 1
    v = [(r * math.cos(math.radians(start + turn * j / n)), r * math.sin(math.radians(start + turn * j / n)), z) for r, z in profile for j in range(k)]
    f = [(i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j) for i in range(len(profile) - 1) for j in range(n)]
    if profile[0][0] > 1e-4: f.append(tuple(range(k))[::-1])
    if profile[-1][0] > 1e-4: f.append(tuple((len(profile) - 1) * k + j for j in range(k)))
    return _done(_mesh(v, f), color, gloss, metal, glow, alpha, loc, rot, bevel, 4, True, group)

def cyl(r, h, loc=(0, 0, 0), rot=(0, 0, 0), color=GOLD, bevel=.06, r2=None, **k):
    """A rounded cylinder along z, r2 = other radius at the top. rot=(90, 0, 0) turns its flat face to the viewer (a coin)."""
    r2 = r if r2 is None else r2
    bevel = min(bevel, h * .45, max(r, r2) * .45)
    b = [(1 - math.cos(a), math.sin(a)) for a in np.linspace(0, math.pi / 2, 6)]
    low = [(max(r - bevel + bevel * s, 0), -h / 2 + bevel * c) for c, s in b]
    top = [(max(r2 - bevel + bevel * s, 0), h / 2 - bevel * c) for c, s in b][::-1]
    return lathe(low + top, loc, rot, color, **k)

def ring(r, thick, loc=(0, 0, 0), rot=(0, 0, 0), color=GOLD, start=0, turn=360, **k):
    """A round bar bent into a circle in the front plane (x, z). start and turn in degrees make an arc, 0 = right, 90 = up."""
    n = max(8, int(64 * turn / 360))
    pts = [(r * math.cos(math.radians(start + turn * i / n)), 0, r * math.sin(math.radians(start + turn * i / n))) for i in range(n + (turn < 360))]
    return tube(pts, thick, loc, rot, color, closed=turn >= 360, **k)

def curve(points, n=12):
    """A smooth line through the points (use it for tube or extrude)."""
    p = [np.array(q, float) for q in points]; p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t ** 2 + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return [tuple(q) for q in out + [p[-2]]]

def loop(points, n=8):
    """A smooth closed outline through 2D points, for extrude."""
    p = [np.array(q, float) for q in points]; k = len(p); out = []
    for i in range(k):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % k], p[(i + 2) % k]
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return [tuple(q) for q in out]

def tube(points, r, loc=(0, 0, 0), rot=(0, 0, 0), color=ROPE, closed=False, gloss=.55, metal=0, glow=0, alpha=1, group=None):
    """A round bar along 3D points. r is a number or one radius per point (tapers). Ends are round."""
    P = np.array(points, float); n = len(P); R = np.full(n, r, float) if isinstance(r, (int, float)) else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(r)), r)
    T = np.gradient(P, axis=0)
    if closed: T = np.roll(P, -1, 0) - np.roll(P, 1, 0)
    T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9
    k = 20; up = np.array([0, 1, 0]) if abs(T[0][1]) < .9 else np.array([1, 0, 0]); v = []; f = []
    A = np.cross(T[0], up); A /= np.linalg.norm(A)
    if not closed:  # round caps
        cap = np.linspace(math.pi / 2, 0, 6)[:-1]
        P = np.concatenate([[P[0] - T[0] * R[0] * math.sin(a) for a in cap], P, [P[-1] + T[-1] * R[-1] * math.sin(a) for a in cap[::-1]]])
        R = np.concatenate([[R[0] * max(math.cos(a), .02) for a in cap], R, [R[-1] * max(math.cos(a), .02) for a in cap[::-1]]])
        T = np.concatenate([np.repeat(T[:1], 5, 0), T, np.repeat(T[-1:], 5, 0)]); n = len(P)
    for i in range(n):
        A = A - T[i] * A.dot(T[i]); A /= np.linalg.norm(A) + 1e-9; B = np.cross(T[i], A)
        v += [P[i] + R[i] * (A * math.cos(2 * math.pi * j / k) + B * math.sin(2 * math.pi * j / k)) for j in range(k)]
    f = [(i * k + j, i * k + (j + 1) % k, ((i + 1) % n) * k + (j + 1) % k, ((i + 1) % n) * k + j) for i in range(n - (not closed)) for j in range(k)]
    if not closed: f += [tuple(range(k))[::-1], tuple((n - 1) * k + j for j in range(k))]
    return _done(_mesh(v, f), color, gloss, metal, glow, alpha, loc, rot, 0, 0, True, group)

def extrude(outline, depth=.3, loc=(0, 0, 0), rot=(0, 0, 0), color=YELLOW, bevel=.08, holes=(), gloss=.55, metal=0, glow=0, alpha=1, puff=0, group=None):
    """A flat 2D shape [(x, z), ...] made `depth` thick with soft edges. holes: more outlines, cut out. Good for stars, arrows, hearts,
    letters, boards, leaves. Bevel must be smaller than half of the thinnest place of the shape."""
    cu = bpy.data.curves.new("c", "CURVE"); cu.dimensions = "2D"; cu.fill_mode = "BOTH"
    for pts in [outline, *holes]:
        s = cu.splines.new("POLY"); s.points.add(len(pts) - 1); s.use_cyclic_u = True
        for q, (x, z) in zip(s.points, pts): q.co = (x, z, 0, 1)
    bevel = min(bevel, depth * .49)
    cu.extrude = depth / 2 - bevel; cu.bevel_depth = bevel; cu.bevel_resolution = 5; cu.offset = -bevel
    t = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(t); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(t.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(t)
    me.transform(Matrix.Rotation(math.pi / 2, 4, "X"))
    o = bpy.data.objects.new("p", me); bpy.context.scene.collection.objects.link(o)
    _done(o, color, gloss, metal, glow, alpha, loc, rot, 0, 0, True, group)
    e = o.modifiers.new("e", "WEIGHTED_NORMAL"); e.keep_sharp = False
    return o

# ready 2D outlines for extrude
def star(r=1, inner=.5, points=5, soft=.16):
    c = [(math.sin(math.pi * i / points) * (r if i % 2 == 0 else r * inner), math.cos(math.pi * i / points) * (r if i % 2 == 0 else r * inner)) for i in range(points * 2)]
    return soften(c, soft * r)
def soften(poly, r=.1, n=6):
    """Rounds the corners of any 2D polygon."""
    out = []; k = len(poly); P = [np.array(p, float) for p in poly]
    for i in range(k):
        a, b, c = P[i - 1], P[i], P[(i + 1) % k]
        da, dc = a - b, c - b; ra = min(r, np.linalg.norm(da) * .45); rc = min(r, np.linalg.norm(dc) * .45)
        s, e = b + da / np.linalg.norm(da) * ra, b + dc / np.linalg.norm(dc) * rc
        out += [tuple((1 - t) ** 2 * s + 2 * t * (1 - t) * b + t * t * e) for t in np.linspace(0, 1, n)]
    return out
def rect(w, h, r=.1): return soften([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], r)
def circle(r, n=48, c=(0, 0)): return [(c[0] + r * math.cos(2 * math.pi * i / n), c[1] + r * math.sin(2 * math.pi * i / n)) for i in range(n)]
def heart(r=1): return [(r * .062 * 16 * math.sin(t) ** 3, r * .062 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in np.linspace(0, 2 * math.pi, 64, endpoint=False)]
def drop(r=1): return [(r * .62 * math.sin(t) * math.sin(t / 2) ** 1.3, -r * math.cos(t) * -1 if False else r * math.cos(t)) for t in np.linspace(0.02, 2 * math.pi - .02, 60)]
def bolt(s=1): return soften([(s * x, s * z) for x, z in [(.15, 1), (-.6, -.1), (-.1, -.1), (-.25, -1), (.6, .25), (.08, .25), (.5, 1)]], .08 * s)
def arc_arrow(r=.8, w=.3, start=20, turn=130, head=.34):
    """A bent arrow; draw two of them, 180 degrees apart, for 'again'."""
    a = [math.radians(start + turn * i / 24) for i in range(25)]
    e = a[-1]; tip = e + head * 1.5 / r
    p = [((r + w / 2) * math.cos(t), (r + w / 2) * math.sin(t)) for t in a] + [((r + head) * math.cos(e), (r + head) * math.sin(e)), (r * math.cos(tip), r * math.sin(tip)), ((r - head) * math.cos(e), (r - head) * math.sin(e))]
    return p + [((r - w / 2) * math.cos(t), (r - w / 2) * math.sin(t)) for t in a[::-1]]

def spin(objs, rot, about=(0, 0, 0)):
    """Turns finished parts together (degrees), for a whole object at an angle."""
    bpy.context.view_layer.update()
    m = Matrix.Translation(about) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Translation([-a for a in about])
    for o in objs: o.matrix_world = m @ o.matrix_world
def parts(): return list(_parts)

def _setup(samples):
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.samples = samples; s.cycles.use_denoising = True
    s.cycles.max_bounces = 3; s.cycles.use_adaptive_sampling = True; s.cycles.transparent_max_bounces = 12
    s.render.film_transparent = True; s.view_settings.view_transform = "Standard"; s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGBA"
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.86, .93, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .85
    def lamp(loc, power, size, color=(1, 1, 1)):
        l = bpy.data.lights.new("l", "AREA"); l.energy = power; l.size = size; l.color = color
        o = bpy.data.objects.new("l", l); o.location = loc; o.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler(); s.collection.objects.link(o)
    lamp((-4, -5, 6.5), 480, 2.6, (1, .97, .9)); lamp((5, -5, 1), 70, 5, (.8, .9, 1))
    return s

def render(name, out="out", samples=48):
    f, view = _icons[name]; _parts.clear(); bpy.ops.wm.read_factory_settings(use_empty=True)
    s = _setup(samples); f(); bpy.context.view_layer.update()
    # camera: frame the parts exactly
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); cam.data.type = "ORTHO"; s.collection.objects.link(cam); s.camera = cam
    R = (Matrix.Rotation(math.radians(view[2]), 3, "Z") @ Matrix.Rotation(math.radians(90 - view[0]), 3, "X") @ Matrix.Rotation(math.radians(view[1]), 3, "Z"))
    dg = bpy.context.evaluated_depsgraph_get(); pts = []
    for o in _parts:
        e = o.evaluated_get(dg); me = e.to_mesh(); a = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", a)
        pts.append((np.array(e.matrix_world) @ np.c_[a.reshape(-1, 3), np.ones(len(a) // 3)].T).T[:, :3]); e.to_mesh_clear()
    P = np.concatenate(pts) @ np.array(R); lo, hi = P.min(0), P.max(0); mid = (lo + hi) / 2
    room = (SIZE - 2 * MARGIN - 2 * LINE) / SIZE
    cam.data.ortho_scale = max(hi[0] - lo[0], hi[1] - lo[1]) / room
    cam.matrix_world = Matrix.Translation(R @ Vector((mid[0], mid[1], hi[2] + 10))) @ R.to_4x4(); cam.data.clip_end = 100
    os.makedirs(out, exist_ok=True); s.render.resolution_x = s.render.resolution_y = SIZE * 2; s.render.resolution_percentage = 100
    tmp = os.path.join(out, f".{name}")
    s.render.filepath = tmp + "-c.png"; bpy.ops.render.render(write_still=True)
    # second picture: one flat colour per group, to find where parts meet
    groups = {}
    for o in _parts:
        i = groups.setdefault(o["group"], len(groups) + 1)
        m = bpy.data.materials.new("id"); m.use_nodes = True; n = m.node_tree; n.nodes.clear()
        e = n.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = ((i * 83 % 255) / 255, (i * 151 % 253) / 255, (i * 37 % 251) / 255, 1)
        q = n.nodes.new("ShaderNodeOutputMaterial"); n.links.new(e.outputs[0], q.inputs[0])
        if o["alpha"] < .95: o.hide_render = True
        o.data.materials.clear(); o.data.materials.append(m)
    s.view_settings.view_transform = "Raw"; s.render.dither_intensity = 0; s.cycles.samples = 1; s.cycles.use_denoising = False; s.cycles.pixel_filter_type = "BOX"; s.cycles.filter_width = .01
    s.render.filepath = tmp + "-i.png"; bpy.ops.render.render(write_still=True)
    c = np.asarray(Image.open(tmp + "-c.png").convert("RGBA")).astype(float); d = np.asarray(Image.open(tmp + "-i.png").convert("RGBA")).astype(int)
    ids = d[..., 0] * 65536 + d[..., 1] * 256 + d[..., 2]; ids[d[..., 3] < 128] = -1
    e = np.zeros(ids.shape, bool)
    for ax in (0, 1):
        k = np.roll(ids, 1, ax) != ids; e |= k & (np.roll(ids, 1, ax) >= 0) & (ids >= 0)
    ink = np.array([int(INK[i:i + 2], 16) for i in (0, 2, 4)])
    grow = lambda m, px: np.asarray(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(px / 2)), float) / 255
    inner = np.clip(grow(e.astype(float), INNER) * 14 - .6, 0, 1)
    a = c[..., 3] / 255; rgb = c[..., :3] * (1 - inner[..., None] * .88) + ink * inner[..., None] * .88
    # outline: every pixel within LINE of the shape, round and even
    from scipy.ndimage import distance_transform_edt as edt
    solid = a > .5; dist = edt(~solid) / 2; o = np.clip(LINE - dist + .5, 0, 1); o[solid] = 1
    alpha = np.maximum(o, a); img = rgb * a[..., None] + ink * (1 - a[..., None])
    im = Image.fromarray(np.dstack([img, alpha * 255]).clip(0, 255).astype("uint8"), "RGBA").resize((SIZE, SIZE), Image.LANCZOS)
    im.save(os.path.join(out, name + ".png")); os.remove(tmp + "-c.png"); os.remove(tmp + "-i.png")
    return im

def sheet(names, out="out", path=None):
    """Contact sheet: each icon large and at 40 px (its size on a phone), on sea blue."""
    n = min(6, len(names)); rows = (len(names) + n - 1) // n; im = Image.new("RGB", (n * 230, rows * 250), (96, 178, 205))
    for i, k in enumerate(names):
        a = Image.open(os.path.join(out, k + ".png")); x, y = i % n * 230, i // n * 250
        b = a.resize((180, 180), Image.LANCZOS); im.paste(b, (x + 4, y + 4), b); b = a.resize((40, 40), Image.LANCZOS); im.paste(b, (x + 186, y + 140), b)
    im.save(path or os.path.join(out, "_sheet.png"))

def main():
    names = [a for a in sys.argv[1:] if not a.startswith("-")] or list(_icons); draft = "--draft" in sys.argv
    for n in names: render(n, samples=16 if draft else 48); print("drew", n, flush=True)
    sheet(names)
