"""Nine storyboard frames for the 25 s trailer. story.py N [final]  (N = 1..9)."""
import sys, math, random
sys.path.insert(0, '/home/user/bait-and-ride/tools/gamepage')
from kit import *
import kit

N = int(sys.argv[1])
FINAL = "final" in sys.argv
OUT = f"/tmp/w/story/{'s' if FINAL else 'p'}{N}.png"
PI = math.pi


def fwd(turn):
    return V((-math.sin(turn), math.cos(turn), 0))


def verts(arm):
    C.view_layer.update()
    dg = C.evaluated_depsgraph_get()
    out = []
    for m in [o for o in arm.children_recursive if o.type == 'MESH']:
        e = m.evaluated_get(dg).to_mesh()
        out += [m.matrix_world @ v.co for v in e.vertices]
    return out


def pfish(name, centre, length, turn, pitch=0, **k):
    """A fish placed by the middle of its box. Returns (arm, mouth point)."""
    a = fish(name, (0, 0, 0), length, turn=turn, pitch=pitch, **k)
    p = verts(a)
    mid = V([(min(v[i] for v in p) + max(v[i] for v in p)) / 2 for i in range(3)])
    a.matrix_world = Matrix.Translation(V(centre) - mid) @ a.matrix_world
    p = verts(a)
    d = Matrix.Rotation(turn, 3, 'Z') @ Matrix.Rotation(pitch, 3, 'X') @ V((0, 1, 0))
    far = sorted(p, key=lambda v: -v.dot(d))[:12]
    mouth = sum(far, V()) / len(far) - d * length * .025
    return a, mouth


def surfer(at, turn, pose, face, tilt=(0, 0), bturn=None, **ch):
    """Board and rider together: at is the board's place."""
    bturn = turn if bturn is None else bturn
    board(at, turn=bturn, tilt=tilt)
    M = Matrix.Rotation(bturn, 4, 'Z') @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y')
    up = M @ V((0, 0, .27))
    return rider(V(at) + up, turn=turn, pose=pose, face=face, tilt=tilt, **ch)


def foam(at, size, n=14, seed=1, flat=.45, drops=40, height=1.2, way=(0, 0, 0)):
    """A soft heap of foam (big overlapping puffs) with small drops thrown from it."""
    r = random.Random(seed)
    at, way = V(at), V(way)
    balls = []
    for i in range(n):
        a, t = r.random() * math.tau, r.random() ** .7
        p = at + V((math.cos(a) * t * size, math.sin(a) * t * size, r.uniform(-.1, .25) * size * (1 - t))) + way * r.random()
        balls.append((p, size * r.uniform(.22, .38) * (1.15 - .6 * t)))
    for i in range(n * 2):
        a, t = r.random() * math.tau, r.uniform(.6, 1.25)
        balls.append((at + V((math.cos(a) * t * size, math.sin(a) * t * size, 0)) + way * r.random(), size * r.uniform(.08, .17)))
    for i in range(drops):
        a, t = r.random() * math.tau, r.random()
        d = size * (.5 + t)
        balls.append((at + V((math.cos(a) * d, math.sin(a) * d, size * height * 4 * t * (1 - t * .8) * r.uniform(.3, 1))) + way * t,
                      size * r.uniform(.025, .07)))
    blobs(balls)


def trail(a, turn, length=22, wide=.9, grow=1.6, seed=4):
    """Two soft lines of foam running back from a board."""
    r = random.Random(seed)
    a, f = V(a), fwd(turn)
    side = V((f.y, -f.x, 0))
    balls = []
    x = 1.5
    while x < length:
        k = x / length
        for s in (-1, 1):
            p = a - f * x + side * s * wide * (1 + grow * k * 2) * r.uniform(.85, 1.1)
            balls.append((p + V((0, 0, r.uniform(-.1, .12))), r.uniform(.22, .42) * (1.15 - .8 * k)))
        x += .28
    blobs(balls)


def shadow(at, turn, length, wide, z=.5, strength=.8, name="shade"):
    """A soft dark shape lying just on the water: something big below. Not a fish anyone can name."""
    w, h = 512, 256
    im = Image.new("L", (w, h), 0)
    g = ImageDraw.Draw(im)
    g.ellipse((120, 60, 470, 196), 255)
    g.polygon([(150, 100), (30, 40), (70, 128), (30, 216), (150, 156)], 255)
    g.polygon([(260, 80), (200, 20), (330, 70)], 255)
    g.polygon([(260, 176), (200, 236), (330, 186)], 255)
    im = im.filter(ImageFilter.GaussianBlur(12))
    a = im.point(lambda v: int(v * strength))
    rgba = Image.merge("RGBA", (*Image.new("RGB", (w, h), "#04163f").split(), a))
    o = card(rgba, (0, 0, 0), length, wide, name)
    del o["faces"]
    o.location = (at[0], at[1], z)
    o.rotation_euler = (0, 0, turn + PI / 2)


def plain(vs, fs, m, smooth=True):
    me = D.meshes.new("m")
    me.from_pydata(vs, [], fs)
    if smooth:
        me.shade_smooth()
    me.materials.append(m)
    return link(D.objects.new("m", me))


def holding(R, way, pull, bend=.7, length=7.2):
    return rod(R, way, pull, bend=bend, length=length)


def finish(cam, target, lens, roll=0, fstop=None):
    w, h, s = (960, 540, 20) if FINAL else (384, 216, 8)
    im = shoot(OUT, w, h, cam, target, lens, samples=s, roll=roll)
    pop(im, 1.08, 1.03).save(OUT)


# ------------------------------------------------------------------ frames
def s1():
    start(sky=("#1466c8", "#3fa8f5", "#bfeaff"))
    sea(chop=.18)
    T = -.95
    f = fwd(T)
    side = V((f.y, -f.x, 0))  # screen right of the heading
    at = V((0, 0, .45))
    g, R, L = surfer(at, T - .45, "crouch", "grit", bturn=T, tilt=(.08, .12), look=-.75, lean=.1,
                     R=(.75, 1.7, 2.9), L=(.1, 1.95, 2.8))
    fin = at + f * 23 + side * 4.5
    FT = T - .6
    ff = fwd(FT)
    # the back and fin of something huge
    m = mat("dark", "#10285a", rough=.3)
    M = Matrix.Translation((fin.x, fin.y, 0)) @ Matrix.Rotation(FT, 4, 'Z')
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1)
    hump = C.object
    hump.data.transform(Matrix.Diagonal((3.6, 9.5, 2.3, 1)))
    hump.data.shade_smooth()
    hump.data.materials.append(m)
    hump.matrix_world = M @ Matrix.Translation((0, -1.5, -.55))
    inked(hump, .09)
    prof = [(3.4, 0), (2.2, 2.2), (.6, 4.2), (-1.4, 5.6), (-2.9, 6.0), (-2.0, 4.6), (-1.7, 3.0), (-2.2, 1.3), (-3.4, 0)]
    n = len(prof)
    vs = [(s * .38 * (1 - z / 7), y, z) for s in (-1, 1) for y, z in prof]
    fs = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    d = plain(vs, fs, m, False)
    b = d.modifiers.new("b", "BEVEL")
    b.width, b.segments = .14, 3
    d.matrix_world = M @ Matrix.Translation((0, 0, .8)) @ Matrix.Scale(1.12, 4)
    inked(d, .09)
    shadow((fin.x - ff.x * 5, fin.y - ff.y * 5), FT, 32, 15, z=.3, strength=.6)
    nose = fin + ff * 6
    spray(fin + ff * 6.0, ff, 3)
    side2 = V((ff.y, -ff.x, 0))
    for s in (-1, 1):
        for i in range(2, 30):
            p = fin + ff * (6 - i * .62) + side2 * s * (2.6 + i * .26)
            foam((p.x, p.y, .08), max(.24, .75 - i * .02), n=3, seed=i * 3 + s, drops=3, height=.9)
    tip = holding(R, f * .85 + V((0, 0, .75)), nose, bend=.75, length=6.5)
    line(tip, fin + ff * 6.2 + V((0, 0, .4)), sag=.3, r=.05)
    trail(at, T, 16, .8, 1.2)
    foam(at - f * 3.2 + side * .2, 1.6, n=14, seed=8, drops=70, height=1.5, way=-f * 3)
    cam = at - f * 9.0 + side * 9.0 + V((0, 0, 3.7))
    finish(cam, at + f * 9 - side * .3 + V((0, 0, 2.3)), 33, roll=-.06)


def spray(at, way, seed):
    """Fine water thrown up where something cuts the sea: many small drops, thinning upwards."""
    r = random.Random(seed)
    at, way = V(at), V(way)
    side = V((way.y, -way.x, 0))
    balls = []
    for i in range(900):
        t, s = r.random() ** 1.6, r.choice((-1, 1))
        u = r.random()
        p = at - way * (u * 5) + side * s * (.2 + u * 2.6) * r.uniform(.5, 1.1) * (.4 + t)
        p.z = .15 + t * 3.6 * (1 - u * .6) * r.uniform(.6, 1.15)
        balls.append((p, r.uniform(.05, .19) * (1.2 - t)))
    blobs(balls, "#eefcff", glow=.3)


def dockscene():
    """The dock running right from the island; its end is at x = 36, deck at z = 4."""
    piece('Dock', (0, 0, 0), turn=PI / 2)
    piece('Isle', (-48, 6, 0))
    for p, s, t in [((-9, 10, 3), 1.15, .3), ((-20, 20, 3), 1.4, 2.0), ((-6, 24, 3), 1.0, 4.0)]:
        piece('Palm1', p, turn=t, scale=s)
    piece('SeaRock', (-3, 16, 0), turn=1, scale=.8)


def s2():
    start(sky=("#1f86e8", "#62c2ff", "#d5f4ff"))
    sea()
    dockscene()
    at = V((32.5, -.5, 4.02))
    g, R, L = rider(at, turn=-1.45, pose="tow", face="joy", hip=(0, .1, 1.9), lean=.22, twist=.15, look=-1.45, nod=.1,
                    L=(-.1, 1.7, 3.7), R=(.55, 1.6, 4.1), FL=(-.6, .9, 0), FR=(.65, -.8, 0))
    bob = V((66, 16, .6))
    tip = holding(R, (.75, .15, .7), bob, bend=.45, length=7.5)
    # the line flies out in one high arc
    mid = tip.lerp(bob, .5) + V((0, 0, 9))
    pts = [(1 - t) ** 2 * tip + 2 * (1 - t) * t * mid + t * t * bob for t in [i / 40 for i in range(41)]]
    tube(pts, .06, .09, mat("line", "#ffffff", glow=.8))
    bobber(bob, .9)
    foam((bob.x, bob.y, .1), 1.6, n=6, seed=2, drops=16)
    # the whip of the rod
    for k, (rad, wd) in enumerate([(1.0, .34), (.88, .26), (.76, .18)]):
        arc = [R + V((math.cos(.86 + a), 0, math.sin(.86 + a))) * (tip - R).length * rad for a in (.06, .25, .45, .65, .85)]
        ribbon(arc, wd, ("#ffffff", "#ffffff", "#ffffff"), name=f"whip{k}", normal=(0, 1, 0), alpha=.9)
    piece('Isle', (31, 115, -1), scale=.34)
    for p, sc, t in [((27, 114, 0), 1.3, .4), ((36, 118, 0), 1.6, 2.2), ((42, 112, 0), 1.1, 4.0)]:
        piece('Palm1', p, turn=t, scale=sc)
    finish((27.5, -18.5, 11.5), (40.0, 2, 8.0), 31)


def bobber(at, r, tilt=(0, 0)):
    """Red above, white below, with a small stick on top."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=r)
    o = C.object
    o.data.shade_smooth()
    o.data.materials.append(mat("bobw", "#fff6ea", rough=.25, glow=.12))
    o.data.materials.append(mat("bobr", "#f0232a", rough=.25, glow=.12))
    for p in o.data.polygons:
        p.material_index = 1 if p.center.z > 0 else 0
    M = Matrix.Translation(at) @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y')
    o.matrix_world = M
    inked(o, r * .055)
    a, b = M @ V((0, 0, r * .9)), M @ V((0, 0, r * 1.65))
    tube([a, b], r * .11, r * .11, mat("bobr", "#f0232a"), ink=r * .04)
    return b


def ring(r, thick, z=.05, seed=0, at=(0, 0)):
    """A broken-edged ripple ring on the water."""
    n, m, vs, fs = 96, 8, [], []
    for i in range(n):
        a = i / n * math.tau
        th = thick * (1 + .35 * math.sin(a * 3 + seed) + .15 * math.sin(a * 7 + seed * 2))
        for k in range(m):
            b = k / m * math.tau
            rr = r + th * math.cos(b)
            vs.append((at[0] + rr * math.cos(a), at[1] + rr * math.sin(a), z + th * .45 * math.sin(b)))
    for i in range(n):
        for k in range(m):
            fs.append((i * m + k, (i + 1) % n * m + k, (i + 1) % n * m + (k + 1) % m, i * m + (k + 1) % m))
    plain(vs, fs, mat("foamffffff", "#ffffff", glow=.35, rough=.5))


def s3():
    start(sky=("#1f86e8", "#62c2ff", "#d5f4ff"))
    sea(chop=0, shallow="#19bcd0", deep="#0a74bd", lines=.3)
    shadow((1.6, 1.5), -2.25, 27, 14, z=.03, strength=.93)
    top = bobber(V((0, 0, .8)), 2.0, tilt=(-.3, .55))
    ring(2.7, .28, seed=1)
    ring(4.7, .17, seed=2)
    ring(7.2, .10, seed=4)
    # water thrown up as it goes under
    r = random.Random(5)
    water = mat("tongue", "#eafcff", glow=.4, rough=.3)
    balls = []
    for i in range(26):
        a = i / 26 * math.tau + r.uniform(-.08, .08)
        out = V((math.cos(a), math.sin(a), 0))
        h = r.uniform(1.0, 2.4) * (1.1 if out.y > -.3 else .45)
        pts = [out * (2.25 + 1.7 * t) + V((0, 0, h * math.sin(t * 2.0))) for t in np.linspace(0, 1, 9)]
        tube(pts, r.uniform(.24, .36), .025, water)
        tip_ = out * r.uniform(4.3, 5.0) + V((0, 0, h * r.uniform(.8, 1.2)))
        if i % 2:
            tube([tip_ - out * .25, tip_, tip_ + out * .18 - V((0, 0, .06))], .03, .11, water)
    for i in range(70):
        a = i / 70 * math.tau
        balls.append((V((math.cos(a) * 2.3, math.sin(a) * 2.3, .08)), r.uniform(.2, .34)))
    blobs(balls)
    line(top, (-17, 3, 9), sag=.5, r=.06)
    finish((0, -17, 12.5), (.4, .6, .7), 36, roll=.06)


def s4():
    start(sky=("#1b7fe6", "#55bcff", "#cdf0ff"))
    sea()
    dockscene()
    at = V((45.5, -1, 8.4))
    T = -2.05
    g, R, L = surfer(at, T, "tow", "awe", tilt=(.22, -.08), look=.0, nod=.06, twist=.15, lean=-.25)
    ahead = V((75, -16, 3))
    tip = holding(R, (.9, -.35, .5), ahead, bend=.75)
    line(tip, ahead, r=.055)
    foam((37.0, -.5, 4.3), .8, n=6, seed=9, drops=28, height=2.6, way=(4, 0, 2.5))
    for i, (dz, dy) in enumerate([(.3, 1.6), (1.9, 2.3), (3.6, 1.9)]):
        a = at + V((-2.0, dy, dz))
        ribbon([a, a + V((-3, .5, -.7)), a + V((-7, 1.2, -2.2))], .42, ("#ffffff", "#ffffff", "#cdf0ff"), normal=(0, 1, 0), alpha=.85)
    foam((52, -3, .1), 2.2, seed=4, drops=30)
    finish(at + V((10.0, -12.0, 2.8)), at + V((-.8, 0, 2.3)), 36, roll=-.06)


def repaint(o, seed):
    """The wave's colours again, with a few fine smooth streaks in place of the kit's thick ones."""
    W, H = 2048, 1024
    S = np.linspace(0, 1, H)
    c = np.array([[8, 62, 150], [10, 140, 200], [76, 214, 222]], float)
    up = np.interp(S, [0, .3, .46, .56, .72, .9, 1], [.0, .35, .8, 1, .55, .12, .05])
    col = np.stack([np.interp(up, [0, .5, 1], c[:, i]) for i in range(3)], -1)
    im = Image.fromarray(np.broadcast_to(col[:, None], (H, W, 3)).astype(np.uint8)).convert("RGBA")
    L = Image.new("RGBA", (W * 2, H * 2), (230, 255, 255, 0))
    g = ImageDraw.Draw(L)
    r = random.Random(seed)
    for _ in range(120):
        x, s0, ln = r.random() * W * 2, r.uniform(.5, .82), r.uniform(.08, .2)
        bow, a, wd = r.uniform(20, 70), r.randint(60, 140), r.uniform(2.5, 5)
        q = [(x + bow * (t - .5) ** 2 * 6, (s0 + ln * t) * H * 2) for t in np.linspace(0, 1, 60)]
        for i in range(59):
            k = math.sin(math.pi * (i + .5) / 59)
            g.line([q[i], q[i + 1]], (230, 255, 255, int(a * k)), max(1, round(wd * k)))
    for _ in range(1100):  # foam along the lip
        x, s, rad = r.random() * W * 2, .47 + r.gauss(0, .012), r.uniform(8, 20)
        g.ellipse((x - rad, s * H * 2 - rad * .7, x + rad, s * H * 2 + rad * .7), (255, 255, 255, 255))
    im.alpha_composite(L.resize((W, H), Image.LANCZOS))
    p = TMP / f"repaint{seed}.png"
    im.convert("RGB").save(p)
    m = o.data.materials[0]
    for n in m.node_tree.nodes:
        if n.type == "TEX_IMAGE":
            n.image = D.images.load(str(p))
        if n.type == "BSDF_PRINCIPLED":
            n.inputs["Emission Strength"].default_value = .05
            n.inputs["Roughness"].default_value = .3


def s5():
    start(sky=("#1f86e8", "#62c2ff", "#d5f4ff"), sun=(.65, -.25, .15), ambient=.85)
    sea(chop=.1)
    X0, LONG = -17, 60
    w, spot = wave((X0, 0, 0), PI, height=13.5, long=LONG, open_=.95, foam=0, seed=21)
    repaint(w, 8)
    rr = random.Random(4)
    lip = []
    for i in range(520):
        x = -LONG / 2 + i * .115
        lip.append((spot(x, .47) + V((rr.gauss(0, .12), rr.gauss(0, .2), rr.gauss(0, .16))), rr.uniform(.15, .36) * (1 + .4 * math.sin(x * 1.3) ** 2)))
    # the open end of the barrel: a bright rim that draws the curl
    rim = [spot(-LONG / 2, s) for s in np.linspace(.2, .66, 150)]
    for k, p in enumerate(rim):
        t = k / len(rim)
        lip.append((p + V((rr.gauss(0, .06), rr.gauss(0, .06), rr.gauss(0, .06))), rr.uniform(.14, .3) * (.45 + math.sin(math.pi * min(1, t * 1.1)))))
    blobs(lip)
    fl = link(D.objects.new('fill', D.lights.new('fill', 'SUN')))
    fl.data.energy, fl.data.color, fl.data.angle = 1.5, (.85, .93, 1), .2
    fl.data.use_shadow = False
    fl.rotation_euler = (1.45, 0, -.35)
    at = V((-.5, -6.2, 1.0))
    T = -2.25
    g, R, L = surfer(at, T, "crouch", "joy", tilt=(.04, -.12), look=-.2, nod=.02, twist=.15,
                     L=(-2.6, -.4, 2.6), R=(.6, 1.6, 2.6))
    ahead = V((24, -10, 1))
    tip = holding(R, (.95, -.15, .5), ahead, bend=.6, length=6.5)
    line(tip, ahead, r=.05)
    trail(at, -PI / 2, 24, .7, .9)
    foam(at + V((-3.2, .2, -.5)), 1.5, seed=6, drops=16, height=1.2, way=(-3.5, .5, .8))
    # where the hand cuts the wall
    foam(V(L) + V((-.4, .5, -.1)), .65, n=7, seed=3, drops=8, way=(-2.5, .3, .8))
    ribbon([L, V(L) + V((-3, .8, .2)), V(L) + V((-8, 2, -.2))], .8, ("#ffffff", "#e8ffff", "#9ff0ef"), normal=(0, 1, 0))
    finish((12.5, -25.5, 3.0), (.6, -7, 4.6), 47, roll=-.06)


def goldcoin(at, r, look, spin=0):
    """A plain gold coin: thick disc, raised rim, a five point star, facing the point `look`."""
    face, rim, star = mat("gold", "#e79a08", rough=.3, glow=.18), mat("goldrim", "#ffc21c", rough=.25, glow=.22), mat("goldstar", "#ffe27a", rough=.3, glow=.3)
    g = link(D.objects.new("coinroot", None))
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=r, depth=r * .22)
    o = C.object
    o.data.materials.append(face)
    inked(o, r * .08)
    o.parent = g
    for s in (1, -1):
        bpy.ops.mesh.primitive_torus_add(major_radius=r * .86, minor_radius=r * .13, major_segments=48, minor_segments=12, location=(0, 0, s * r * .11))
        t = C.object
        t.data.materials.append(rim)
        t.data.polygons.foreach_set("use_smooth", [True] * len(t.data.polygons))
        t.parent = g
    pts = [(math.sin(i * PI / 5) * r * (.56 if i % 2 == 0 else .25), math.cos(i * PI / 5) * r * (.56 if i % 2 == 0 else .25)) for i in range(10)]
    vs = [(x, y, z) for z in (r * .1, r * .2) for x, y in pts]
    fs = [tuple(range(10, 20))] + [(i, (i + 1) % 10, (i + 1) % 10 + 10, i + 10) for i in range(10)]
    st = plain(vs, fs, star, False)
    inked(st, r * .035)
    st.parent = g
    q = (V(look) - V(at)).to_track_quat("Z", "Y") @ Quaternion((0, 1, 0), spin)
    g.matrix_world = Matrix.Translation(at) @ q.to_matrix().to_4x4()


def s6():
    start(sky=("#0f6fdc", "#38a6fb", "#bfeaff"), ambient=.95, sun=(.9, -.45, .1), seed=7)
    sea()
    piece('Ramp', (-7, 1, 0), turn=-PI / 2, scale=1.15)
    at = V((5, 0, 14.0))
    T = -2.35
    g, R, L = surfer(at, T, "fly", "joy", tilt=(.2, .12), nod=.06, look=-.1, twist=.15, hip=(0, 0, 1.55),
                     L=(-2.7, .4, 4.1), R=(1.5, 1.7, 2.1))
    ahead = V((28, -3, 14))
    tip = holding(R, (.95, -.1, .35), ahead, bend=.6, length=6.0)
    line(tip, ahead, r=.05)
    # coins along the flight, from the lip of the ramp up to the board
    a, m, b = V((-4.5, -.5, 8.0)), V((-3.5, -1, 20.5)), V((2.6, -.5, 16.0))
    cam = V((6.0, -26, 3.0))
    for i, t in enumerate([.02, .2, .38, .56, .74]):
        p = (1 - t) ** 2 * a + 2 * (1 - t) * t * m + t * t * b
        goldcoin(p, 1.05, cam, spin=.35 * math.sin(i * 1.7 + .6))
    ribbon([p_ for p_ in [(1-t)**2*a+2*(1-t)*t*m+t*t*b for t in (1,.75,.5,.25,0)]], .8, ("#fff7b0", "#ffd23c", "#ffb020"), normal=(0, 1, 0), alpha=.8)
    foam((-1, 1, .2), 2.0, seed=4, drops=30)
    finish(cam, (1.3, 0, 13.3), 41, roll=-.05)


def s7():
    start(sky=("#071a5c", "#14489e", "#63b4e4"), sun=(.7, -.45, .1))
    sea(shallow="#108fc0", deep="#07549c", chop=.2)
    T = -1.95
    F = V((6, 20, 16.0))
    glow((F.x + 1, F.y + 7, F.z), 52, '#ffb03a', .95, power=1.5)
    glow((F.x + 1, F.y + 6, F.z + 1), 40, '#fff0a0', .5, rays=11, power=1.3)
    FT, FP = 1.9, .7
    f, mouth = pfish('phoenix-fish', F, 22, FT, pitch=FP, curl=-.35, light=.3)
    d = Matrix.Rotation(FT, 3, 'Z') @ Matrix.Rotation(FP, 3, 'X') @ V((0, 1, 0))
    pv = verts(f)
    back = sorted(pv, key=lambda v: v.dot(d))[:len(pv) // 5]
    r = random.Random(7)
    for k in range(13):
        a = r.choice(back).copy()
        a.y += 1.2
        out = V((r.uniform(.2, 1.0), 0, r.uniform(-1.0, -.15))).normalized()
        sd = V((-out.z, 0, out.x))
        ln, ph = r.uniform(6, 11), r.random() * 6
        pts = [a + out * ln * t + sd * math.sin(t * 5 + ph) * 1.1 * t for t in (0, .2, .4, .6, .8, 1)]
        ribbon(pts, r.uniform(.8, 1.9), ("#fff6b0", "#ffa51f", "#ff4a12"), normal=(0, 1, 0), alpha=.55)
    # the tower of water under it
    r = random.Random(11)
    balls = []
    base = V((F.x - 3, F.y + .5, 0))
    for i in range(230):
        t = r.random() ** 1.25
        a = r.random() * math.tau
        rad = 5.2 * (1 - t) ** 1.4 + 1.6
        balls.append((base + V((math.cos(a) * rad * r.uniform(.4, 1), math.sin(a) * rad * r.uniform(.4, 1), t * 11.5)), r.uniform(.45, 1.15) * (1 - t * .55)))
    for i in range(130):
        a, t = r.random() * math.tau, r.random()
        d = 4 + 10 * t
        balls.append((base + V((math.cos(a) * d, math.sin(a) * d * .6, 17 * t * (1 - t * .75) * r.uniform(.4, 1.2))), r.uniform(.14, .48)))
    blobs(balls, "#eefcff", glow=.22)
    for i in range(34):
        a = i / 34 * math.tau + r.uniform(-.1, .1)
        d0, h = r.uniform(2.5, 5.5), r.uniform(5, 15)
        out = V((math.cos(a), math.sin(a) * .6, 0))
        pts = [base + out * (d0 + 6 * t * t) + V((0, 0, h * (1 - (1 - t) ** 2))) for t in (0, .25, .5, .75, 1)]
        ribbon(pts, r.uniform(.6, 1.5), ("#ffffff", "#c9f4ff", "#6fd0f0"), normal=(0, 1, 0), alpha=.85)
    foam((base.x, base.y, .2), 9.5, n=26, seed=12, drops=20)
    at = V((-7.2, -1, .45))
    g, R, L = surfer(at, -2.3, "tow", "awe", bturn=-1.75, tilt=(.1, .05), look=-.3, nod=.14)
    tip = holding(R, (.55, .4, .95), mouth, bend=.6, length=6.5)
    line(tip, mouth, sag=.4, r=.06)
    trail(at, -1.75, 15, .8, 1.3)
    foam(at + V((-3, .3, -.2)), 1.3, seed=8, drops=45, way=(-2, 0, 1))
    finish((-4.5, -25, 4.6), (0.6, 5, 8.2), 30)


def s8():
    start(sky=("#1a76e4", "#4cb4ff", "#ffe9b0"), sun=(.75, -.3, .1), ambient=.85)
    sea()
    glow((0, 9, 8.5), 34, '#ffe27a', 1.0, rays=13, power=1.1)
    glow((0, 8, 8.5), 17, '#fff4bc', .9, power=1.6)
    at = V((0, 0, .45))
    T = PI - .18
    fl = link(D.objects.new('fill', D.lights.new('fill', 'SUN')))
    fl.data.energy, fl.data.color = 1.7, (1, .93, .84)
    fl.data.use_shadow = False
    fl.rotation_euler = (1.5, 0, .25)
    bend0, box0 = kit._bend, kit.box  # the arms stretch a little so the catch clears the hat
    kit._bend = lambda a, b, l1, l2, way: bend0(a, b, l1 * 1.4, l2 * 1.4, way)
    kit.box = lambda w, d, h, *a, **k: box0(w, d, h * 1.4 if h == 1.12 else h, *a, **k)
    g, R, L = surfer(at, T, "hold", "joy", bturn=PI / 2 + .45, nod=.16, hip=(0, 0, 1.9),
                     L=(-2.05, .45, 6.5), R=(2.05, .45, 6.5), FL=(-.85, .1, 0), FR=(.85, -.1, 0))
    kit._bend, kit.box = bend0, box0
    f, mouth = pfish('phoenix-fish', (-.3, .9, 9.25), 7.8, -PI / 2 - .45, pitch=.04, light=.3)
    foam((-3.6, .6, .1), 1.5, seed=3, drops=45, height=2.0)
    foam((3.6, -.3, .1), 1.5, seed=5, drops=45, height=2.0)
    r = random.Random(2)
    for i in range(9):
        a = math.radians(-20 + i * 27.5)
        p = V((math.cos(a) * r.uniform(5.2, 6.6), r.uniform(0, 1), 6.2 + math.sin(a) * r.uniform(3.4, 4.6)))
        if p.z > 2:
            d = D.meshes.new("spark")
            s = r.uniform(.22, .48)
            vs = [(0, 0, s), (s * .2, 0, s * .2), (s, 0, 0), (s * .2, 0, -s * .2), (0, 0, -s), (-s * .2, 0, -s * .2), (-s, 0, 0), (-s * .2, 0, s * .2)]
            d.from_pydata(vs, [], [tuple(range(8))])
            d.materials.append(mat("spark", "#fff6b0", glow=1.4))
            link(D.objects.new("spark", d)).location = p
    finish((0.6, -22.0, 3.8), (0, 0, 6.0), 37)


def s9():
    start(sky=("#2c8fee", "#72c9ff", "#e2f8ff"), seed=9, ambient=.85, sun=(.7, -.3, .1))
    sea()
    piece('Isle', (0, 0, 0))
    piece('TankReef', (0, 0, 0))
    for p, s, t in [((-27, 9, 3), 1.25, .3), ((27, 8, 3), 1.15, 2.6)]:
        piece('Palm1', p, turn=t, scale=s)
    # clear water: thin tinted panes, so the island and the sky show through
    def pane(corners, name, rgb, a0, a1):
        t = np.linspace(a0, a1, 256)
        im = Image.fromarray(np.broadcast_to(np.stack([np.full(256, rgb[0]), np.full(256, rgb[1]), np.full(256, rgb[2]), t * 255], -1)[:, None], (256, 8, 4)).astype(np.uint8), "RGBA")
        o = plain(corners, [(0, 1, 2, 3)], card_mat(name, im), False)
        o.data.uv_layers.new().uv.foreach_set("vector", (0, 0, 1, 0, 1, 1, 0, 1))
        o.visible_shadow = o.visible_diffuse = o.visible_glossy = False
    pane([(-12.6, 6.3, 3), (12.6, 6.3, 3), (12.6, 6.3, 27.7), (-12.6, 6.3, 27.7)], "paneback", (40, 190, 215), .26, .55)
    for x in (-12.5, 12.5):
        pane([(x, -6.5, 3), (x, 6.3, 3), (x, 6.3, 27.7), (x, -6.5, 27.7)], f"paneside{x > 0}", (50, 185, 220), .16, .3)
    pane([(-12.6, -6.7, 3), (12.6, -6.7, 3), (12.6, -6.7, 27.7), (-12.6, -6.7, 27.7)], "panefront", (90, 220, 235), .06, .16)
    plain([(-12.6, -6.4, 3.25), (12.6, -6.4, 3.25), (12.6, 6.2, 3.25), (-12.6, 6.2, 3.25)], [(0, 1, 2, 3)], mat("sand", "#f2d58c", glow=.12))
    tube([(-12.6, -6.7, 27.7), (12.6, -6.7, 27.7)], .09, .09, mat("waterline", "#aeeefa", glow=.4))
    for p, s, t in [((-9.5, 2.5, 3), .42, 0), ((9.8, 3, 3), .5, 2), ((5, 4, 3), .25, 4)]:
        piece('SeaRock', p, turn=t, scale=s)
    r = random.Random(3)
    for x, yy, hgt, col in [(-6.5, 3.5, 6, "#2fbf6a"), (-5.6, 3, 4.2, "#57d17a"), (7.6, 1.5, 5, "#2fbf6a"), (-11, -1, 4, "#ff6f91"), (11, -2, 3.4, "#ffa23c"), (2.5, 4.5, 3, "#ff6f91")]:
        for k in (-1, 0, 1):
            tube([(x + k * .5 + math.sin(j * 1.3 + k) * .35 + k * j * .12, yy, 3.2 + j * hgt * (1 - abs(k) * .25) / 6) for j in range(7)], .36, .12,
                 mat("weed" + col, col, glow=.2), ink=.05)
    blobs([(V((r.uniform(-11, 11), r.uniform(2, 5.5), r.uniform(8, 26))), r.uniform(.08, .22)) for _ in range(34)], "#d8fbff", glow=.6)
    right, left = -PI / 2 - .35, PI / 2 + .35
    glow((0, 5.2, 16), 17, '#ffc04a', .8, power=1.5)
    pfish('phoenix-fish', (0, -1.5, 16), 13, right, pitch=.12, curl=.3, light=.32)
    for name, p, ln, t, pt in [
        ('great-white', (-5.0, 4.0, 23.6), 9.5, right, 0),
        ('sakura-bream', (6.4, -3.5, 22.6), 7.5, left, -.05),
        ('golden-turtle', (-7.0, -4.0, 17.0), 6.8, right, .15),
        ('storm-swordfish', (6.4, 4.5, 9.6), 10, left, .05),
        ('sea-serpent', (-3.6, 4.2, 10.0), 11, right, .05),
        ('mahi-mahi', (8.2, 1.5, 14.4), 7.0, left, -.1),
        ('lionfish', (-7.4, -2, 12.4), 5.0, right, 0),
        ('blue-tang', (8.0, -4, 7.0), 4.0, left, .1),
        ('pufferfish', (1.0, -3.5, 7.2), 4.0, right - .5, 0),
        ('yellow-tang', (1.6, 1, 24.8), 3.4, left, 0)]:
        pfish(name, p, ln, t, pitch=pt, light=.3)
    rider((-11.0, -22, 3.02), turn=-.3, pose="stand", face="joy", scale=1.15, look=.1, R=(1.9, .5, 4.6))
    board((-15.2, -20.5, 6.4), turn=.1, tilt=(PI / 2, -.12), scale=1.05)
    finish((-13, -68, 5.0), (-.6, 0, 21.4), 36)


globals()[f"s{N}"]()
