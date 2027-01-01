"""The sculpted Legendary fish: big sea animals with gold and gems. Built with the helpers of the rarities before them."""
from scipy.interpolate import RegularGridInterpolator
from scipy.spatial.transform import Rotation

from epics import *

GOLD = [(0, "f0a02c"), (.35, "ffc53c"), (.75, "ffdc6a"), (1, "fff0a8")]


def star(x, z, r, soft=.012):
    """A sparkle with four points. x, z: how far each place is from its middle."""
    return 1 - step(r - soft, r + soft, (np.abs(x) ** .5 + np.abs(z) ** .5) ** 2)


def gold(ink, lines=()):
    """The paint of a gold leaf: brighter towards its tip, with a light edge and dark creases. lines: the creases, in fin space."""
    def fn(q, d, a):
        c = fade(a, GOLD)
        for w in lines:
            c = mix(c, hexc("d9821e"), stroke(q * 100, np.array(w) * 100, [.8, 2.2, .6]) * .8)
        c = mix(c, hexc("fff6c4"), step(.055, .10, d) * step(.16, .11, d) * .75)
        return mix(c, hexc(ink), 1 - step(.036, .050, d))
    return fn


def gem(s, at, tip, r, box, w, cols=("7fe0ff", "2f8cf0", "4fc0fa", "1f5fd0", "a8f0ff", "3aa0f4"), wide=.42, rim=.035, flat=.8, paint=None):
    """A cut stone with six sides, pointed at both ends, held by the bones w. wide: how far along it is widest."""
    side = [hexc(k) for k in cols]

    def cuts(u, v):
        c = np.array(side)[np.minimum((u * 6).astype(int), 5)]
        c = mix(c, hexc("ffffff"), step(wide + .01, wide + .03, v) * .30)
        e = np.abs(u * 6 - np.round(u * 6))
        return mix(c, hexc("f2fdff"), np.maximum(1 - step(.03, .09, e), 1 - step(.012, .03, np.abs(v - wide))) * .75)
    s.sheet.paint(0, box, paint or cuts)
    a, b = np.array(at, float), np.array(tip, float)
    L = np.linalg.norm(b - a)
    d = (b - a) / L
    x = np.cross((0, 1, 0), d) if abs(d[1]) < .9 else np.array((1.0, 0, 0))
    x /= np.linalg.norm(x)
    y = np.cross(d, x)
    for grow, line_ in ((0, False), (rim, True)):
        for i in range(6):
            P = np.array([[a + d * (v * L + grow * 1.6 * (1 if v == 1 else -1 if v == 0 else 0)) + (x * math.cos(j * PI / 3) + y * math.sin(j * PI / 3) * flat) * (k * r + (grow if k else 0)) for j in (i, i + 1)] for v, k in ((0, 0), (wide, 1), (1, 0))])
            U, V = np.array([[(i + .02) / 6, (i + .98) / 6]] * 3), np.array([[0, 0], [wide, wide], [1, 1]])
            s.rig.grid(P, U * 0 + .5 if line_ else U, V * 0 + .5 if line_ else V, 0, ink_box(1) if line_ else box, flip=line_, weigh=lambda *_: w)


def megalodon():
    f = Icon("megalodon", "1a1c40", 23, 86, [(0, .60), (.25, .74), (.6, .90), (.85, .94), (1, .94)], .85, 3.4, ends=(.08, .16), spine=(.56, 13), long=1.16, glide=.5, blink=3.3, bob=.10,
             outline=[(50, 240), (90, 213), (130, 187), (170, 156), (220, 126), (280, 96), (340, 73), (400, 57), (446, 50), (478, 53), (492, 68), (490, 96), (482, 130), (472, 165), (460, 198), (444, 232), (415, 268), (375, 297), (330, 314), (280, 320), (225, 311), (172, 294), (126, 278), (90, 268), (56, 264)])
    # the icon draws its tail short, because it swims at you: here it has the long stem of a real shark
    f.parts["tail fin"] = {k: [[x - 24, y + 24] for x, y in v] for k, v in f.parts["tail fin"].items() if k in ("polygon", "root")}
    f.parts["pelvic fin"] = {"polygon": [(178, 284), (150, 278), (128, 276), (112, 292), (92, 320), (122, 318), (152, 306), (174, 298)], "root": [(172, 288), (134, 276)]}
    edge = np.array([(20, 246), (60, 252), (95, 258), (128, 258), (160, 260), (195, 246), (232, 232), (268, 224), (298, 210), (320, 188), (342, 168), (368, 148), (396, 130), (428, 110), (465, 92), (520, 78)], float)
    rng = np.random.default_rng(8)
    flecks = []
    for _ in range(60):
        x, k = rng.uniform(130, 380), rng.uniform(.10, .62)
        y = np.interp(x, [130, 280, 400], [186, 96, 57]) + 90 * k + 6
        if np.interp(x, *edge.T) - y > 26 and np.hypot(x - 355, y - 118) > 40:
            flecks.append((x, y, rng.uniform(5, 13), rng.uniform(1.6, 3.4), rng.random() < .6))

    def colour(q, v, p):
        x, y = q[..., 0], q[..., 1]
        t = np.interp(x, *edge.T) - y + (4 * np.sin(x / 7.0) + 3 * np.sin(x / 3.1 + 1)) * step(300, 240, x)
        c = fade(v, [(.1, "43699f"), (.5, "3d6298"), (.8, "3f679f"), (.95, "5a86bc"), (1, "7aa6d4")])
        for a, b, l, w, light in flecks:
            c = mix(c, hexc("8fb4dc" if light else "2f4d80"), stroke(q, [(a - l, b + l * .5), (a, b), (a + l, b - l * .5)], [.4, w, .4], 1.6) * (.55 if light else .5))
        low = fade(v, [(0, "bdb2d6"), (.16, "d8cbe0"), (.36, "f4e6e2"), (.6, "fbf1e8")])
        c = mix(low, c, step(-1.4, 1.4, t))
        for i, g in enumerate((0, 1, 2, 3)):  # four long gills
            o = np.array((16.5 * g, -6.0 * g))
            c = mix(c, hexc("1f2a58"), stroke(q, np.array([(248, 158), (242, 186), (250, 214), (268, 230)]) + o, [.8, 3.1, 3.1, .8]))
        return mix(c, hexc("1c2148"), ovals(q, [(420, 101, 5.5, 6.5)]))
    m = f.jaw([(374, 160, 1), (400, 156), (440, 143), (560, 106, 1), (560, 172, 1), (476, 190), (436, 205), (398, 194)], .56, small=.90, smile=.12, meet=.80, depth=.32, lick=(.36, .40))
    m.steep, m.half_way = .85, (.3, .5, .7, .85)
    f.body(colour, m, extra=lambda w: lambda p: blend(w(p), ball(p, (f.x1 - .24, 0, f.T.one(476, 84)[1]), (.22, .40, .26)), .14), shine=[(300, 104, 8), (322, 97, 5), (430, 62, 6)], lips="fdf4ec", lipw=.06, inside="7d1a26", tongue="f8583e", tris=3400, rim_tris=1300)
    blue, hi = ["3a5e94", "426aa2", "5480b6"], "8fb8e2"
    f.fin("tail fin", "Tail", plain(f.ink, blue, hi), "tail", points=48, thick=.26, sharp=100)
    f.fin("dorsal fin", "Fin", plain(f.ink, blue, hi), points=38, thick=.28, deg=4, sharp=100)
    f.fin("second dorsal fin", "FinB", plain(f.ink, blue, hi), points=18, thick=.15, small=True, count=1, deg=4)
    f.fin("pelvic fin", "FinC", plain(f.ink, ["5d7fb0", "a8a6cc"], "d0cce4"), "down", points=20, thick=.15, small=True, count=1, deg=4)
    f.fin("near pectoral fin", "Side", plain(f.ink, ["3a5e94", "4a74aa", "6f98c8"], "a4c8ea", "e6dcea"), "side", points=42, thick=.28, deg=10, side=(.88, -.46, .02), tilt=-.40, root=[(236, 240), (300, 250)])
    f.eyes(grow=.98)
    # teeth: the upper row hangs from the lip, the lower one stands just inside it, so it is hidden when the mouth is shut
    s, whole = f.s, f.s.whole
    up, down = held([(a, b) for a, b in zip(m.at, m.top)]), held([(a, b) for a, b in zip(m.at, m.low)])
    a0 = m.box[0][0]
    items = []

    def lip(y):  # it hangs lower in front than at the corners
        return m.smile * (1 - min(abs(y) / m.half, 1) ** 2) ** 1.5

    def front(edge, y):  # how far forward that lip reaches there
        xs = np.linspace(a0, f.x1 + .3, 800)
        return float(xs[whole(np.stack([xs, xs * 0 + y, edge(xs) - lip(y)], -1)) < 0].max())
    for edge, plan, ahead in ((up, ((.20, .080, .16), (.42, .105, .24), (.63, .105, .26), (.82, .095, .22)), ((.14, .095, .22), (.42, .10, .24))), (down, ((.45, .075, .15), (.70, .08, .17)), ((.20, .075, .16),))):
        w, a1 = (-1 if edge is up else 1), front(edge, .3)
        for k, r, h in plan:
            x, y = a0 + (a1 - a0) * k, .5
            for _ in range(6):
                y = s.skin_y(x, float(edge(x)) - lip(y))
            y -= .08 if edge is up else .20
            items.append(((x, y, float(edge(x)) - lip(y) - .04 * w), (0, .1 * w, w), r, h))
        for y, r, h in ahead:
            x = front(edge, y) - (.12 if edge is up else .22)
            items.append(((x, y, float(edge(x)) - lip(y) - .05 * w), (0, 0, w), r, h))
    s.teeth(items)
    return f.done()


def coelacanth():
    f = Icon("coelacanth", "1d2358", 9, 88, [(0, .42), (.25, .60), (.6, .74), (.85, .80), (1, .84)], .8, 2.2, ends=(.22, .22), spine=(.52, 13), long=1.06, glide=.55, blink=3.5, bob=.09,
             outline=[(84, 200), (94, 174), (120, 157), (165, 141), (215, 118), (280, 101), (340, 93), (400, 93), (440, 102), (470, 115), (488, 132), (494, 154), (488, 178), (468, 202), (430, 226), (380, 246), (320, 258), (260, 256), (200, 246), (140, 238), (102, 230)])
    flowers = [(97, 204, 8), (122, 182, 10), (128, 215, 6), (152, 194, 11), (176, 226, 8), (166, 163, 6), (184, 165, 5), (193, 203, 11), (204, 161, 5), (212, 230, 6), (228, 175, 12), (233, 139, 9), (233, 212, 7), (268, 194, 9), (271, 149, 14), (262, 226, 6), (311, 113, 10), (292, 180, 6), (156, 152, 4), (250, 118, 5)]
    petals = [(x + r * .62 * math.cos(g + x), y + r * .62 * math.sin(g + x), r * .56) for x, y, r in flowers for g in np.arange(5) * 2 * PI / 5] + [(x, y, r * .6) for x, y, r in flowers]
    plate = [(352, 86), (318, 118), (302, 158), (304, 200), (326, 232), (362, 246), (560, 240), (560, 80), (400, 70)]
    inner = [(362, 86), (336, 122), (326, 160), (332, 198), (356, 224), (392, 236), (560, 250), (560, 70), (400, 70)]

    def colour(q, v, p):
        c = fade(v, [(0, "7d9fe4"), (.12, "4a72d4"), (.3, "2f55bc"), (.6, "2d56c0"), (.85, "3a72dc"), (1, "62a2f4")])
        ring, deep, who = scales(warp(q, 1.5), 26, 6)
        c = mix(c, hexc("234399"), ring * .45)
        c = mix(c, hexc("4f7fe0"), step(.55, .9, deep) * (who > .55) * .35)
        c = mix(c, hexc("e9e4fa"), ovals(q, petals, 1.1) * .95)
        head = fade(v, [(0, "c2d8f8"), (.22, "a4c4f4"), (.42, "5c8ee6"), (.65, "3569d2"), (.9, "3f80e6"), (1, "78b6fa")])
        h = region(q, plate, 1.2)
        c = mix(c, head, h)
        c = mix(c, hexc("bcd6fa"), region(q, [(384, 206), (430, 196), (470, 180), (520, 160), (520, 230), (430, 240), (396, 236)], 9) * h * .7)
        for w, k in ((plate[:6], 3.0), (inner[:6], 2.4)):
            c = mix(c, hexc("1f3480"), stroke(q, w, [.8, k, k, k, k, .8], 1.0) * .95)
        c = mix(c, hexc("7fb2f6"), stroke(q, [(a + 5, b + 1) for a, b in plate[1:5]], [.5, 2, 2, .5], 1.2) * .7)
        return mix(c, hexc("1c2a66"), ovals(q, [(434, 120, 3.4, 4.2)]))
    m = f.jaw([(402, 182, 1), (420, 164), (450, 146), (560, 112, 1), (560, 156, 1), (486, 172), (452, 186), (424, 194)], .42, small=.92, smile=.06, meet=.45, depth=.28, lick=(.50, .46))
    m.steep, m.half_way, m.lip, m.wide = .7, (.3, .5, .7, .85), .035, .07
    f.body(colour, m, shine=[(352, 104, 6), (412, 104, 7)], lips="8fbcf4", lipw=.11, inside="6e1626", tongue="f0503e", tris=3000, rim_tris=1100)
    s = f.s

    def rayed(part, cols, centre, n, lobe=None):
        """Ray fins that go from deep blue to lilac and cream. lobe: how far out the fleshy stalk with scales reaches."""
        def over(c, q, d, a):
            if lobe:
                c = mix(c, hexc("2f55bc"), step(lobe + .05, lobe - .03, a))
                c = mix(c, hexc("4c7ae0"), step(lobe * .5, lobe * .2, a) * .4)
                c = mix(c, hexc("1f3480"), (1 - step(.012, .028, np.abs(a - lobe))) * .9)
            return c
        return f.rays(cols, centre, n, streak="3038a8", w=.11, k=.75, edge=.045, inner="f0e6ff", light="d8ccff", over=over)
    cream = ["2a46b4", "4a50cc", "8a78e4", "dcc0ec", "fbe6d8"]
    lilac = ["2a46b4", "4650cc", "7a68e6", "b494f4", "e2d2fc"]
    blue = ["2c50b8", "3f6cd4", "6a9cec", "a8ccf8"]
    f.fin("tail fin", "Tail", rayed("tail fin", cream, (128, 199), 34), "tail", points=56, thick=.20, sharp=70)
    f.fin("front dorsal fin", "Fin", rayed("front dorsal fin", lilac, (300, 160), 40), points=44, thick=.18, deg=7, sharp=95)
    f.fin("rear dorsal fin", "FinB", rayed("rear dorsal fin", blue, (190, 170), 36), points=38, thick=.18, deg=9, sharp=95)
    f.fin("near pectoral fin", "Side", rayed("near pectoral fin", lilac, (318, 210), 40, .32), "side", points=44, thick=.30, deg=13, count=3, side=(.80, -.58, .06), tilt=-.55, root=[(286, 224), (322, 250)], sharp=95)
    f.fin("pelvic fin", "Belly", rayed("pelvic fin", cream, (214, 236), 38, .30), "side", points=36, thick=.24, deg=12, side=(.92, -.38, .04), tilt=-.35, root=[(168, 236), (210, 250)], sharp=95)
    f.eyes(grow=.98)
    return f.done()


def cast(s, f, low, high, box, paint, weigh, step_=.034, tris=1600, rim=.05, rim_tris=600, hide=None):
    """One solid piece worn by a fish, such as a crown: a distance f of its own, painted like a body in its own square of the sheet, with a dark outline.
    weigh(p): the bones that hold a place. hide(P): which places lie out of sight under the skin; triangles with only such corners are left out."""
    ax = [np.arange(a, b + step_, step_) for a, b in zip(low, high)]
    n = int(math.ceil(high[1] / step_)) + 1
    ax[1] = np.arange(-n, n + 1) * step_
    half = f(np.stack(np.meshgrid(ax[0], ax[1][n:], ax[2], indexing="ij"), -1))
    F = np.concatenate([half[:, :0:-1], half], 1)

    def seen(V, T):
        return T if hide is None else T[~hide(V)[T].all(1)]
    V, T = s.mesh(F, 0, step_, ax, tris, f)
    T = seen(V, T)
    keep, T = np.unique(T, return_inverse=True)
    V, T = V[keep], T.reshape(-1, 3)
    atlas = xatlas.Atlas()
    atlas.add_mesh(V.astype(np.float32), T.astype(np.uint32), s.normal(V, f).astype(np.float32))
    co, po = xatlas.ChartOptions(), xatlas.PackOptions()
    co.max_iterations, co.max_cost = 3, 8
    po.resolution, po.padding, po.bruteForce, po.create_image = 250, 4, True, False
    atlas.generate(co, po)
    old, F2, U = atlas[0]
    U = U * (atlas.width, atlas.height) / max(atlas.width, atlas.height)
    s.bake(V[old], F2, U, paint, s.normal(V, f)[old], box)
    x, y, w, h = box
    tx = np.stack([(x + 4 + U[:, 0] * (w - 8)) / SHEET, 1 - (y + 4 + U[:, 1] * (h - 8)) / SHEET], -1)
    R, K = s.mesh(F, rim, step_, ax, rim_tris, lambda p: f(p) - rim)
    K = seen(R, K)
    x, y, w, h = ink_box(1)
    dark = ((x + w / 2) / SHEET, 1 - (y + h / 2) / SHEET)
    for e in (1, -1):
        for P, faces, uvs, out in ((V, T, tx[F2], 1), (R, K, None, -1)):
            base, P = len(s.rig.v), P * (1, e, 1)
            s.rig.v += [tuple(q) for q in P]
            s.rig.at += [float(q[0]) for q in P]
            s.rig.w += [weigh(q) for q in P]
            o = [0, 1, 2] if e * out > 0 else [2, 1, 0]
            s.rig.f += [[base + int(t[i]) for i in o] for t in faces]
            s.rig.t += [[tuple(uvs[j][i]) for i in o] if uvs is not None else [dark] * 3 for j in range(len(faces))]
    N = s.normal(V, f)
    s.normals += [(V, N), (V * (1, -1, 1), N * (1, -1, 1))]


def whale_crown(whole):
    """The whale's crown as a distance: a gold band over the brow with a tall prong in front and a jewelled peak at each side, that
    sweeps back over the neck and ends in two tongues of flame. Drawn from the icon in side view, and given its width here."""
    hem = held([(-1.55, -.30), (-1.42, .02), (-1.20, .24), (-.80, .42), (-.30, .54), (.2, .60), (.7, .58), (1.1, .60), (1.36, .58), (1.50, .38), (1.58, .02), (1.66, -.30)])  # half its width on the head
    flame = line([(1.30, .80), (1.22, 1.28), (.92, 1.38), (.58, 1.48), (.24, 1.66), (-.12, 1.98), (-.72, 2.32, 1), (-.60, 1.94), (-.48, 1.60), (-.22, 1.32, 1), (-.60, 1.30), (-1.00, 1.38), (-1.52, 1.56), (-2.44, 1.52, 1), (-2.00, 1.24), (-1.62, .96), (-1.30, .60), (.3, .55)])
    prong = np.array([(1.40, 0, .92), (1.58, 0, 1.24), (1.70, 0, 1.58), (1.78, 0, 2.02)]), np.array([.21, .17, .10, .008])
    prong = smooth_tube([tuple(q) for q in prong[0]], prong[1], 14)
    c = np.array((1.33, .52, 1.06))
    n = np.array((.42, .88, .22)) / np.linalg.norm((.42, .88, .22))
    b = np.array((.0, 0, 1)) - n * n[2]
    b /= np.linalg.norm(b)
    a = np.cross(b, n)
    c = c + n * (-float(whole(c)) + .06)

    def f(p):
        p = np.asarray(p, float)
        w, y, x, z = whole(p), np.abs(p[..., 1]), p[..., 0], p[..., 2]
        big_ = lambda u, v, k: -blend(-u, -v, k)
        d = big_(w - .10, (y - hem(x)) * .9, .06)
        side = away(np.stack([x, z], -1), flame) + .85 * y ** 1.45
        side = side + .035 * (1 - step(.0, .09, away(np.stack([x, z], -1), np.array([(-.24, 1.30), (.10, 1.24), (.55, 1.08), (.55, 1.07), (.10, 1.23)])))) * step(.04, .12, y)
        d = blend(d, side, .10)
        d = blend(d, rod(p, *prong), .07)
        q = np.stack([x, y, z], -1) - c
        s_, t, u = np.abs(q @ a), q @ b, q @ n
        k = s_ / .25 + np.maximum(t / .50, -t / .34)
        d = blend(d, big_((k - 1) * .16, np.abs(u) - .075, .03), .03)
        return np.maximum(d, .42 - z)
    return f, (c, a, b, n)


def blue_whale():
    ink = "2a1538"
    body = ([(-5.9, .05), (-5.0, .28), (-3.8, .46), (-2.4, .68), (-1.0, .87), (.0, 1.0), (.8, 1.12), (1.7, .92)],
            [(-5.9, -.03), (-5.0, -.32), (-3.8, -.68), (-2.4, -1.10), (-1.0, -1.42), (.0, -1.56), (.8, -1.50), (1.7, -1.08)],
            [(-5.9, .13), (-5.0, .30), (-3.8, .60), (-2.4, .90), (-1.0, 1.08), (.0, 1.13), (.8, 1.13), (1.7, .80)])
    back = lambda x: x if x > -.4 else -.4 + (x + .4) * 1.618  # the markings behind the head, drawn on a short body, spread over the long one
    top = held(body[0])
    shoulder = (-.62, .90, -.82)

    def head(p, d):
        d = blend(d, ball(p, (.86, 0, -.50), (1.14, 1.18, 1.03)), .42)  # the great throat
        d = blend(d, ball(p, (1.36, 0, .36), (.94, .82, .70)), .24)  # the short, blunt snout above it
        d = blend(d, ball(p, (1.98, 0, .38), (.44, .54, .38)), .18)
        return blend(d, ball(p, shoulder, (.50, .20, .28)), .30)
    f = whale("blue-whale", ink, body, .8, 3.0, -84, head, (-5.95, 2.46, 1.25, -1.55, 1.05), spine=(-.7, -1.85, -2.95, -4.0, -5.0), glide=.65, blink=3.6, bob=.14)
    s = f.s
    for b, turn_ in zip(s.rig.bones[1:], (12, 26, 32, 35, 30)):
        b["still"] = [{35: 6, 30: 10}.get(turn_, 0), turn_, 0]
        b["pivot"] = [b["pivot"][0], 0, round(float(top(b["pivot"][0])) * .85, 3)]  # it bends close to the back, so the skin there doesn't crumple
    crown, peak = whale_crown(f.whole)
    edge = held([(-5.9, -.10), (-4.5, -.24), (-3, -.56), (-1.5, -.88), (-.6, -.98), (-.1, -.84), (.45, -.58), (.95, -.30), (1.2, -.15), (1.36, -.01), (1.6, .04), (2.6, .0)])
    swoosh = [[(-5.35, .24), (-5.12, .12), (-4.90, -.02), (-4.55, -.24), (-4.0, -.36), (-3.45, -.36), (-3.0, -.44), (-3.12, -.24), (-2.80, -.16), (-2.15, -.24), (-2.65, -.03), (-3.35, .02), (-4.0, -.06), (-4.60, .03), (-5.02, .16)],
              [(-.10, .56), (-.55, .62), (-.98, .52), (-1.34, .28), (-1.52, .06), (-2.10, -.12), (-1.62, -.16), (-1.22, -.14), (-.86, .04), (-1.04, .12), (-.86, .34), (-.5, .50)]]
    sparks = [(-.81, .13, .19), (-.34, -.28, .21), (-3.25, .26, .16), (-2.35, -.46, .13), (-4.3, .22, .09), (-1.95, .36, .08), (-.36, .24, .09)]
    rng = np.random.default_rng(3)
    dust = [(*on_skin(f.whole, x, g), rng.uniform(.022, .050)) for x, g in zip(rng.uniform(-5.4, 1.0, 46), rng.uniform(25, 75, 46))]
    nose = [(*on_skin(f.whole, x, g), r) for x, g, r in ((1.62, 22, .055), (1.84, 24, .12), (1.72, 38, .06), (1.58, 34, .04), (1.98, 10, .05), (2.10, 26, .055), (1.48, 46, .05), (1.40, 40, .075), (1.32, 46, .05), (1.24, 48, .04), (2.02, 0, .08), (1.02, 48, .13), (.92, 51, .10))]

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        w = np.stack([x, z], -1) * 100
        c = fade(z, [(-.8, "4060c4"), (-.1, "3f58bc"), (.4, "3f55b2"), (.8, "4e68c6"), (1.0, "6f8ce0")])
        c = mix(c, hexc("6ea2f2"), step(-2.6, -5.4, x) * .45)
        c = mix(c, hexc("a4c0f8"), dots(a, dust, .012) * .8)
        c = mix(c, hexc("c3cdf6"), dots(a, nose, .012) * .9)
        for L in swoosh:
            on = region(w, [(b * 100, g * 100) for b, g in L], 1.2)
            c = mix(c, fade(z, [(-.4, "f8c84c"), (-.1, "fbe07c"), (.5, "fff0b0")]), on)
        c = mix(c, hexc("fff2b4"), np.max([star(x - b, z - g, r) for b, g, r in sparks], 0))
        t = z - edge(x)
        c = mix(c, hexc("6fd0ff"), step(.16, .02, t) * step(-1.4, -2.8, x) * .75)  # light from below on the tail
        # the pale pouch, with long grooves that fan out from the chin
        low = fade(z, [(-1.5, "b4c4f2"), (-1.1, "d8e2fa"), (-.5, "f8f6fa"), (0, "fdf6ee")])
        low = mix(low, hexc("a3b4ee"), step(.0, -2.6, x) * .80)
        g = np.degrees(np.arctan2(y, .16 - z)) / 14.5
        groove = (1 - step(.06, .12, np.abs(g - np.round(g)))) * step(-5.4, -4.2, x)
        low = mix(low, hexc("7fb0f0"), groove * .9)
        c = mix(low, c, step(-.012, .012, t))
        k = np.hypot(np.hypot(x - cheek[0], y - cheek[1]) / .36, (z - cheek[2]) / .26)
        c = mix(c, hexc("ff8f95"), step(1.03, .97, k) * .95)
        return mix(c, hexc("fff4f0"), dots(a, [(*cheek_on(-.12), .055), (*cheek_on(.09), .05)], .012))
    cheek_on = lambda d: (.42 + d, s.skin_y(.42 + d, -.15), -.15)
    cheek = (.42, s.skin_y(.42, -.24), -.24)
    m = Mouth(s, "side", [(1.36, .10, 1), (1.52, .10), (1.76, .11), (2.1, .10), (3.0, .08, 1), (3.0, -.15, 1), (2.1, -.19), (1.80, -.18), (1.52, -.09)], depth=.30, lip=.012, wide=.04, smile=.04, half=.8, gum=.07, meet=.80,
              seam=(-.09, -.06), tongue=((1.62, 0, -.185), (.29, .42, .13)), reach=.4)
    m.steep, m.half_way = .6, (.3, .5, .7, .85)
    s.longest = .46  # short edges, so the long back and its dark outline follow the curl
    f.body(colour, m, cheek=(*cheek, .002), shine=[], tongue="ff7a6c", inside="7a1a30", step_=.05, rim=.06, tris=3800, rim_tris=1400, high=.2, ahead=.2)
    s.longest = None
    # broad leaf-shaped flukes with curled tips, veined with gold
    F = [(x * .98 + .02, y * .98, *r) for x, y, *r in [(.62, .05), (.12, .19), (-.06, .40), (-.12, .76), (-.22, 1.14), (-.52, 1.56), (-1.00, 1.84), (-1.50, 1.86), (-2.06, 1.62, 1), (-1.72, 1.48), (-1.52, 1.16), (-1.40, .70), (-1.16, .28), (-.92, 0)]]
    F += [(x, -y, *r) for x, y, *r in F[-2::-1]]
    leaf = plain(ink, ["4664cc", "5a80e2", "7aa8f6"], "b8f0ff")

    def fluke(q, d, a):
        w = np.stack([q[..., 0], np.abs(q[..., 1])], -1) * 102
        c = leaf(q, d, a)
        c = mix(c, hexc("8fd4ff"), step(.34, .12, d) * step(.05, .08, d) * step(.3, .8, a) * .7)
        g = np.max([stroke(w, L, r) for L, r in (([(-40, 28), (-62, 66), (-84, 108), (-116, 152)], [.8, 6, 7, .8]), ([(-62, 66), (-40, 82), (-34, 108)], [5, 4.5, .6]), ([(-104, 34), (-124, 66), (-132, 112)], [.6, 5, .6]))], 0)
        g = np.maximum(g, np.maximum(star(w[..., 0] / 100 + .80, w[..., 1] / 100 - .92, .26), star(w[..., 0] / 100 + .84, w[..., 1] / 100 - .36, .12), star(w[..., 0] / 100 + 1.36, w[..., 1] / 100 - 1.62, .09)))
        c = mix(c, hexc("4d74d6"), step(.34, .20, a))  # no dark edge where the flukes grow out of the body
        return mix(c, hexc("fbe08a"), g * step(.06, .09, d))
    s.fin("Tail", f.spot(), F, fluke, (-5.65, 0, .02), root=(0, 0), v=(0, 1, 0), thick=.36, points=64, bend=lambda Q: .05 * np.abs(Q[:, 1]) ** 1.7, count=2, tip=(-1.1, 0), band=.07, swing=lambda e: lambda i: [(Y, 14, 1, 0, 2.3 + .6 * i)])
    next(b for b in s.rig.bones if b["name"] == "Tail1")["still"] = [28, 0, 0]
    # broad leaf-shaped flippers: a wide cream border behind, gold vines and a curl
    wing = [(.42, .10), (.05, .33), (-.56, .27), (-1.1, .08), (-1.66, -.25), (-2.0, -.66), (-2.17, -1.04), (-2.60, -1.36), (-3.12, -1.44, 1), (-2.90, -1.74), (-2.36, -1.88), (-1.96, -1.80), (-1.80, -1.86), (-1.40, -1.76), (-.90, -1.44), (-.40, -.95), (-.02, -.44), (.30, -.10)]
    vines = [([(-55, -4), (-20, -14), (-14, -34), (-44, -50), (-100, -54), (-160, -66), (-204, -88)], [.6, 3, 4.5, 5, 5, 4, .8]), ([(-86, -80), (-112, -92), (-140, -122), (-172, -150)], [.8, 3.5, 4, .8]), ([(-66, -78), (-72, -104), (-100, -138), (-146, -166)], [.8, 3.4, 4, .8]), ([(-24, -52), (-44, -84), (-74, -118)], [.6, 2.6, .5])]

    def flipper(q, d, a):
        c = fade(a, [(0, "4461c4"), (.08, "4663c8"), (.2, "6088e0"), (.35, "7ea6f0"), (.65, "aecbfa"), (.9, "ece6d8")])
        back = np.maximum(step(.05, -.05, q[..., 1] - .78 * q[..., 0] + .62), step(-1.6, -2.3, q[..., 0]))  # the rear edge, where the border is broad
        wide = .10 + .15 * back + .02 * np.sin(q[..., 0] * 11) * back
        c = mix(c, hexc("fbe2a0"), step(wide + .05, wide + .02, d) * np.maximum(step(.16, .34, a), back * step(.03, .10, a)))
        c = mix(c, hexc("fff2cc"), step(wide + .01, wide - .02, d) * np.maximum(step(.16, .34, a), back * step(.03, .10, a)))
        g = np.max([stroke(q * 100, L, w) for L, w in vines], 0)
        g = np.maximum(g, np.max([star(q[..., 0] - x, q[..., 1] - z, r) for x, z, r in ((-.66, -.16, .11), (-1.62, -1.16, .15), (-1.02, -.30, .08))], 0))
        c = mix(c, hexc("fbd970"), g * step(.07, .10, d))
        return mix(c, hexc(ink), 1 - step(.042, .058, d))
    # on the picture the near flipper is spread flat towards the viewer; as it swims, both hang a little lower and further out
    low = lambda q: Rotation.from_rotvec(hang).apply(q)
    hang = np.radians((-15, -31, -10))
    s.fin("Side", f.spot(), wing, flipper, (-.60, .98, -.80), u=tuple(low((.77, -.479, -.42))), v=tuple(low((.479, 0, .878))), root=(.10, .0), thick=.26, points=54, both=True, count=3, tip=(-2.8, -1.5), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), (11, 8, 7)[i], 1, 0, .7 * i), (Y, 6, 1, 0, 1 + .7 * i)])
    next(b for b in s.rig.bones if b["name"] == "SideR1")["still"] = [-15, 31, -10]
    face = Rotation.from_matrix(np.stack([(.77, .479, -.42), (.479, 0, .878), np.cross((.77, .479, -.42), (.479, 0, .878))], 1)) * Rotation.from_euler("z", 45, degrees=True)
    now = np.stack([low((.77, -.479, -.42)), low((.479, 0, .878))], 1)
    face = face * Rotation.from_matrix(np.column_stack([now, np.cross(*now.T)])).inv()
    next(b for b in s.rig.bones if b["name"] == "SideL1")["still"] = [round(float(q), 1) for q in np.degrees(face.as_rotvec()) * .62]
    # the crown: one piece of gold, orange by the skin and pale on top, with the stones set into it
    creases = [[(1.0, 1.14), (.62, 1.22), (.18, 1.40), (-.20, 1.76), (-.62, 2.20)], [(.80, 1.06), (.30, 1.14), (-.20, 1.26)], [(.30, 1.0), (-.40, 1.12), (-1.3, 1.30), (-2.2, 1.49)], [(-.20, .90), (-.90, 1.0), (-1.70, 1.20)]]

    def gilt(q, v):
        x, y, z = q[..., 0], np.abs(q[..., 1]), q[..., 2]
        h = f.whole(q)
        w = np.stack([x, z], -1) * 100
        c = fade(h + .10 * np.sin(x * 5 + 1), [(.05, "ea8420"), (.17, "f6a02c"), (.30, "ffc244"), (.55, "ffd968"), (.95, "ffeeae")])
        c = mix(c, hexc("ffd45e"), step(.85, 1.15, x) * .6)
        g = np.max([stroke(w, np.array(L_) * 100, r) for L_, r in ((creases[0], [.6, 5, 6, 5, .6]), (creases[2], [.6, 5, 5, .6]))], 0)
        c = mix(c, hexc("fff6cc"), g)
        g = np.max([stroke(w, np.array(L_) * 100, r) for L_, r in ((creases[1], [.6, 4, .8]), (creases[3], [.6, 4, .6]), ([(.10, 1.56), (-.22, 1.72), (-.46, 2.02)], [.6, 3, .6]), ([(-.9, 1.34), (-1.4, 1.42), (-1.9, 1.46)], [.6, 2.6, .6]))], 0)
        c = mix(c, hexc("e07a1c"), g)
        c = mix(c, hexc("fff6cc"), step(1.02, 1.12, x) * step(.5, .9, v[..., 2]) * .5)
        c = mix(c, hexc("5a1c34"), step(.055, .035, h))
        c_, a_, b_, n_ = peak
        d = np.stack([x, y, z], -1) - c_
        s_, t, u = d @ a_, d @ b_, d @ n_
        on = step(.0, .05, u) * step(1.05, .95, np.abs(s_) / .26 + np.abs(t - .04) / .46)
        c = mix(c, mix(hexc("fff0a8"), hexc("f4a838"), step(-.01, .01, s_)), on * .9)
        k = np.abs(s_) / .15 + np.abs(t - .04) / .23
        c = mix(c, hexc(ink), on * step(1.24, 1.12, k))
        return c
    skin = lambda q: s.rig.skin((max(float(q[0]), -1.25), 0, .8))
    cast(s, crown, (-2.55, 0, .3), (2.0, .85, 2.5), f.spot(), gilt, skin, hide=lambda P: f.whole(P) < -.05)
    w = skin((1, 0, 1))

    def cut_(u, v):  # the great stone: a white facet in the middle of each side, blue ones round it
        g = u * 6
        d = np.minimum(np.abs(g - 1), np.abs(g - 5))  # from the edge that looks out to the side
        fore = (g < 1) | (g > 5)
        c = np.where((v > .55)[..., None], np.where(fore[..., None], hexc("a9dcff"), hexc("35b4fa")), np.where(fore[..., None], hexc("3f9cf6"), hexc("1f86f0")))
        c = mix(c, hexc("f4fcff"), step(.02, -.02, d - .34 + .5 * np.maximum(v - .55, 0)) * (v > .55))
        c = mix(c, np.where(fore[..., None], hexc("1546d2"), hexc("2a6cf0")), step(.02, -.02, d - .5 + .3 * (.55 - v)) * (v <= .55))
        c = mix(c, hexc("d8f3ff"), (1 - step(.012, .028, np.abs(v - .55))) * .9)
        return mix(c, hexc("d8f3ff"), (1 - step(.02, .05, np.abs(d))) * (v < .55) * .8)
    gem(s, (1.06, 0, 1.08), (1.14, 0, 2.34), .42, f.spot(True), w, wide=.55, rim=.055, paint=cut_)
    blue = f.spot(True)
    for at, tip, r in (((.52, 0, 1.34), (.32, 0, 1.98), .18), ((-.82, 0, 1.18), (-1.26, 0, 1.70), .17)):
        gem(s, at, tip, r, blue, skin(at), cols=("4a62d0", "2f43b0", "4058c4", "283a9c", "6a86ea", "3c54c2"))
    c_, a_, b_, n_ = peak
    small = f.spot(True)
    for e in (1, -1):
        m_ = np.array((1, e, 1))
        q = c_ + n_ * .06 + b_ * .04
        gem(s, (q - b_ * .22) * m_, (q + b_ * .22) * m_, .14, small, w, wide=.5, rim=.012, flat=.6, cols=("bfe6ff", "4aa2f2", "e6f7ff", "3a8cec", "9ad8ff", "5cb4f8"))
    s.fin("FinC", f.spot(True), [(.36, -.16), (.18, .10), (-.10, .28), (-.46, .38), (-.86, .40, 1), (-.56, .18), (-.34, -.16)], lambda q, d, a: mix(mix(fade(a, [(0, "4c68c8"), (.4, "8fb8f6"), (.62, "fbe08a"), (1, "ffd050")]), hexc("fff6c4"), step(.05, .08, d) * step(.14, .10, d) * .6), hexc(ink), (1 - step(.036, .050, d)) * step(.25, .4, a)),
          (-3.5, 0, float(top(-3.5))), root=(0, -.08), thick=.20, points=28, count=1, tip=(-.8, .27), band=.055, swing=lambda e: lambda i: [(X, 5, 1, 0, 1.4)])
    s.fin("FinB", f.spot(True), [(.50, -.24), (.40, .16), (.05, .36), (-.38, .36), (-.86, .24, 1), (-.50, .08), (-.34, -.24)], lambda q, d, a: mix(fade(a, [(0, "4058b8"), (.5, "3a4eac"), (1, "32409a")]), hexc(ink), (1 - step(.036, .050, d)) * step(.32, .45, a)),
          (-1.50, 0, float(top(-1.50))), root=(0, -.08), thick=.24, points=28, count=1, tip=(-.6, .15), band=.055, swing=lambda e: lambda i: [(X, 3, 1, 0, 1.4)])
    f.eyes(at=(.84, .12, .345), look=(.42, .90, .08), turn=.4, bulge=.28, rise=.0)
    s.rig.extra = {"pose": [[-4.6, -1.3, -3.2], [2.6, 1.3, 3.6]]}
    return f.done()


class Shell:
    """The golden turtle's armour, built piece by piece round C: a skirt of bevelled plates, ten gold frames with a window in each,
    one great cut stone in the prongs between them, a blue stud on each side, and spikes. A place on it is an angle g (0 in front)
    and a height h: 0 at the foot of the frames, 1 at their top."""
    FRONT, REAR, WIDE, TILT = 1.32, 1.52, .86, .075

    def __init__(self, C):
        self.C = C

    def lean(self, q, way=1):
        c, s = math.cos(self.TILT), way * math.sin(self.TILT)
        d = q - self.C
        return self.C + np.stack([d[..., 0] * c - d[..., 2] * s, d[..., 1], d[..., 0] * s + d[..., 2] * c], -1)

    def back(self, p):
        return self.lean(p, -1)

    def at(self, g, r, z):
        """r: how far out, against the foot of the frames. The shell is shorter in front, and arches up over the neck there."""
        g, r, z = np.broadcast_arrays(np.asarray(g, float), r, z)
        f = .5 + .5 * np.cos(g)
        a = self.REAR + (self.FRONT - self.REAR) * f
        out = np.where(r > 1, 1 + (r - 1) * (1 - .45 * np.exp(-(np.sin(g / 2) / .30) ** 2)), r)
        up = .46 * np.exp(-(np.sin(g / 2) / .27) ** 2) * step(.75, .25, z)
        return self.lean(np.stack([self.C[0] + a * out * np.cos(g), (a + .10 * f) * self.WIDE * out * np.sin(g), self.C[2] + z + up], -1))

    def band(self, g, h, off=0.0):
        f = lambda g, h: self.at(g, 1 - .31 * h + .05 * h * (1 - h), .26 + .52 * h)
        P = f(g, h)
        N = np.cross(f(g + .01, h) - f(g - .01, h), f(g, h + .01) - f(g, h - .01))
        N /= np.linalg.norm(N, axis=-1, keepdims=True)
        return P + N * np.asarray(off)[..., None]

    def wear(self, f, ink):
        s, w = f.s, {"Body": 1.0}
        hold = lambda *_: w

        def put(P, U, V, box, flip=False):
            s.rig.grid(P, U, V, 0, box, flip=flip, weigh=hold)

        def rimmed(P, U, V, box, rim=.028):
            """A piece with its dark outline: the same skin a little larger and inside out."""
            put(P, U, V, box, True)
            du, dv = np.gradient(P, axis=1), np.gradient(P, axis=0)
            N = np.cross(dv, du)
            N /= (np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9)
            put(P + N * rim, U * 0 + .5, V * 0 + .5, ink_box(1))
        # ---- the skirt: twelve chunky plates, each a slope, a bright bevel and a dark lower edge
        plate = f.spot()

        def plates(u, v):
            q = np.stack([(u * 2 % 1) * 100, v * 100], -1)
            c = fade(v, [(0, "c87418"), (.10, "f0a830"), (.16, "fff2ae"), (.22, "ffd95e"), (.50, "ffc93e"), (.56, "fff6c0"), (.61, "ffe27c"), (.66, "e8982a"), (.80, "c06c18"), (1, "6e3812")])
            one = u < .5
            for on, P, k, m in ((one, [(8, 20), (46, 20), (24, 54), (8, 54)], "ffe88c", .8), (one, [(60, 20), (92, 20), (92, 54), (78, 54)], "eea22c", .75), (one, [(46, 20), (60, 20), (78, 54), (52, 54)], "ffd552", .6),
                                (~one, [(8, 20), (30, 20), (52, 54), (8, 54)], "f2ac34", .75), (~one, [(38, 20), (72, 20), (60, 54), (52, 54)], "ffec98", .8), (~one, [(80, 20), (92, 20), (92, 54), (70, 54)], "f0a62e", .7)):
                c = mix(c, hexc(k), region(q, P, 1.0) * m * on)
            e = np.minimum(q[..., 0], 100 - q[..., 0])
            c = mix(c, hexc("fff0a8"), step(11, 9, e) * step(7, 8, e) * step(.64, .60, v) * .7)
            return mix(c, hexc("7a3f14"), step(7.5, 5, e) * .95)
        s.sheet.paint(0, plate, plates)
        rows = [(.93, .36, .02), (1.03, .31, .15), (1.20, .115, .54), (1.235, .045, .63), (1.205, -.085, .82), (.96, -.10, .98)]
        ts = np.array([-1, -.95, -.80, -.3, .3, .80, .95, 1])
        for i in range(12):
            g0, big = math.radians(15 + 30 * i), (.022 if i % 2 else -.012)
            P = []
            for k, (r, z, _) in enumerate(rows):
                edge = np.array([1, .35, 0, 0, 0, 0, .35, 1])
                sl = (k in (1, 2, 3, 4))
                r_ = r + sl * (big + .030 * (1 - ts ** 2) * (k > 1)) - .055 * edge * sl
                P.append(self.at(g0 + ts * math.radians(14.3), r_, z - (.10 * edge if k in (0, 1, 2, 3) else 0)))
            U = np.broadcast_to((ts * .5 + .5) * .49 + .005 + (.5 if (i % 12) in (0, 3, 4, 7, 8, 11) else 0), (6, 8))
            rimmed(np.array(P), U, np.broadcast_to(np.array([q[2] for q in rows])[:, None], (6, 8)), plate)
        # ---- the frames: each one a raised arch round its window, drawn up into prongs at its corners
        frame, pane = f.spot(), f.spot(True)

        def frames(u, v):  # u goes round from the foot, v from the window outwards
            top = .5 - .5 * np.cos(u * 2 * PI)  # 1 above the window
            c = fade(v, [(0, "5a2a10"), (.10, "9a5216"), (.22, "d88a22"), (.30, "fff4b8"), (.40, "ffdf70"), (.58, "ffc83c"), (.74, "f2aa30"), (.88, "dc8c22"), (.94, "9a5418"), (1, "6a3612")])
            t = u * 16
            facet = np.where(np.floor(t + v * 1.6) % 3 == 0, 1.0, 0) * step(.40, .43, v) * step(.86, .83, v)
            c = mix(c, hexc("fff0a0"), facet * (.35 + .4 * top))
            facet = np.where(np.floor(t + v * 1.6) % 3 == 1, 1.0, 0) * step(.40, .43, v) * step(.86, .83, v)
            return mix(c, hexc("e89a26"), facet * (.65 - .35 * top))
        s.sheet.paint(0, frame, frames)

        def glass(u, v):
            x, y = u * 2 - 1, 1 - v * 2
            r = np.hypot(x, y)
            c = fade(-y, [(-1, "4a3cb4"), (-.4, "5a58d8"), (.15, "5a82f0"), (.7, "68bcfa"), (1, "8ad8ff")])
            c = mix(c, hexc("7c60e4"), region(np.stack([x, y], -1) * 100, [(-90, 60), (-10, 95), (-34, -14), (-86, -30)], 3) * .55)
            c = mix(c, hexc("a8d4ff"), region(np.stack([x, y], -1) * 100, [(30, 90), (58, 74), (10, -70), (-16, -78)], 3) * .32)
            c = mix(c, hexc("fff6d0"), star(x - .28, y - .18, .34, .02))
            return mix(c, hexc("2a1a5e"), step(.80, 1.0, r + .16 * y) * .75)
        s.sheet.paint(0, pane, glass)
        half = math.radians(17.9)
        outer = [(0, 0), (.55, 0), (1, 0), (1, .42), (1, .82), (1, 1.36), (.80, 1.06), (.45, .90)]
        outer = outer + [(0, .86)] + [(-x, h) for x, h in outer[:0:-1]] + [(0, 0)]
        O = np.array(outer)
        mid = .45
        th = np.arctan2((O[:, 1] - mid) / .46, O[:, 0])
        oval = lambda k: np.stack([.77 * k * np.cos(th), mid + .335 * k * np.sin(th)], -1)
        n = len(O)
        for i in range(10):
            g0 = math.radians(36 * i)
            G = lambda Q: g0 + Q[:, 0] * half
            high = step(.95, 1.3, O[:, 1])
            I = oval(1.0)
            rows = [(oval(1.05), -.10), (I, .055), (I + (O - I) * .30, .105), (I + (O - I) * .74, .060 + .02 * high), (O, .015 - .10 * high)]
            P = np.array([self.band(G(Q), Q[:, 1], np.broadcast_to(np.asarray(o, float), (n,))) for Q, o in rows])
            U = np.broadcast_to(np.linspace(0, 1, n), (5, n))
            put(P, U, np.broadcast_to(np.array([.02, .27, .38, .80, .98])[:, None], (5, n)), frame, True)
            R = oval(1.02)
            mid_ = np.repeat(np.array([[0, mid]]), n, 0)
            P = np.array([self.band(G(q), q[:, 1], np.full(n, o)) for q, o in ((mid_, -.015), (mid_ + (R - mid_) * .6, -.03), (R, -.045))])
            K = np.array([0, .6, .98])[:, None]
            put(P, .5 + .5 * K * np.cos(th), .5 - .5 * K * np.sin(th), pane, True)
        # ---- the great stone: a brilliant cut, with long faces between its girdle and a wide flat table
        stone = f.spot()
        F = {("a", 0): ("b89cf8", "7048e0"), ("a", 1): ("dccaff", "8e62ec"), ("a", 2): ("8eb4ff", "5a50de"), ("a", 3): ("c4fbff", "62d0f6"),
             ("b", 0): ("eee4ff", "b496f6"), ("b", 1): ("9a78f0", "d8c8ff"), ("b", 2): ("dff4ff", "8ab0fa"), ("b", 3): ("7fe2fb", "e2ffff"), ("b", 4): ("e6ffff", "7ed8fa")}
        cell = {k: (j % 4, 1 + j // 4) for j, k in enumerate([k for k in F if k != ("b", 4)])}
        cell["b", 4] = (2, 0)

        def cuts(u, v):
            x, y = u * 4, v * 4
            c = np.ones(u.shape + (3,)) * hexc("d8d0ff")
            for k, (i, j) in cell.items():
                j = j if j == 0 else j + 1
                on = (x >= i) & (x < i + 1) & (y >= j) & (y < j + 1)
                a, b = x - i, y - j
                side = np.minimum(np.minimum(b - .04, (a - .04 - (b - .04) * .5) * .9), (.96 - a - (b - .04) * .5) * .9)
                q = mix(np.ones(u.shape + (3,)) * hexc(F[k][0]), hexc(F[k][1]), step(.0, .9, b * .8 + a * .3))
                q = mix(q, hexc("ffffff"), step(.02, -.02, np.abs(a - .62 + b * .30) - .07) * .30)
                q = mix(q, hexc("ffffff"), (1 - step(.015, .045, side)) * .85)
                c = np.where(on[..., None], q, c)
            on = (x < 2) & (y < 2)  # the table: x runs to the front, y across
            a, b = x - 1, y - 1
            q = fade(a, [(-.95, "9cecff"), (-.4, "c4d4ff"), (.05, "e4d6ff"), (.5, "b79cf6"), (.95, "9476ee")])
            w = np.stack([a, b], -1) * 100
            for L, k, m in (([(-95, -30), (-20, -95), (-30, 0)], "f4ffff", .55), ([(-30, 0), (-20, -95), (45, -85), (30, 10)], "a88cf4", .50), ([(-95, 40), (-30, 0), (0, 95), (-40, 90)], "86d6fb", .55), ([(30, 10), (90, 45), (40, 95), (0, 95)], "f6efff", .6), ([(45, -85), (95, -30), (30, 10)], "d8c6ff", .7)):
                q = mix(q, hexc(k), region(w, L, 1.5) * m)
            rim = np.max([a * math.cos(t) + b * math.sin(t) for t in np.radians(np.arange(0, 360, 45))], 0) / math.cos(PI / 8)
            q = mix(q, hexc("ffffff"), step(.83, .88, rim) * .9)
            return np.where(on[..., None], q, c)
        s.sheet.paint(0, stone, cuts)
        lo = [self.band(np.array(math.radians(45 * i)), np.array(.86), -.02) for i in range(8)]
        low = lambda g: self.at(g, .47, 1.20)
        hi = [low(np.array(math.radians(45 * i + 22.5))) for i in range(8)]
        heart = self.at(np.array(0.0), 0, .7)
        tri = [((lo[i], lo[(i + 1) % 8], hi[i]), ("a", min(i, 7 - i))) for i in range(8)] + [((hi[i], hi[i - 1], lo[i]), ("b", min(i, 8 - i))) for i in range(8)]
        for T_, k in tri:
            T_ = np.array(T_)
            i, j = cell[k]
            j = j if j == 0 else j + 1
            U, V = np.array([[i + .05, i + .95], [i + .5, i + .5]]) / 4, np.array([[j + .05] * 2, [j + .95] * 2]) / 4
            fl = np.cross(T_[1] - T_[0], T_[2] - T_[0]) @ (T_.mean(0) - heart) < 0
            put(np.array([[T_[0], T_[1]], [T_[2], T_[2]]]), U, V, stone, fl)
            g = heart + (T_ - heart) * 1.04
            put(np.array([[g[0], g[1]], [g[2], g[2]]]), U * 0 + .5, V * 0 + .5, ink_box(1), not fl)
        ring = np.array(hi + hi[:1])
        mid_ = np.repeat(ring[:8].mean(0)[None] + (-.05, 0, .12), 9, 0)
        a = np.radians(22.5 + 45 * np.arange(9))
        U, V = np.stack([a * 0 + .25, .25 + .235 * np.cos(a)]), np.stack([a * 0 + .25, .25 + .235 * np.sin(a)])
        put(np.stack([mid_, ring]), U, V, stone, True)
        put(heart + (np.stack([mid_, ring]) - heart) * 1.04, U * 0 + .5, V * 0 + .5, ink_box(1), False)
        # ---- a blue stud on each side, in a gold setting, over the seam between two windows
        blue = f.spot(True)

        def facets(u, v):
            k = (u * 4).astype(int)
            c = np.array([hexc(q) for q in ("d8ffff", "5cdcf8", "2fa8ec", "8ef0ff")])[np.minimum(k, 3)]
            e = np.abs(u * 4 - np.round(u * 4))
            c = mix(c, hexc("ffffff"), np.maximum(1 - step(.03, .10, e), step(.86, .94, v)) * .8)
            return np.where((v < .30)[..., None], mix(np.ones(u.shape + (3,)) * hexc("ffd45a"), hexc("fff2b0"), step(.08, .20, v)) * 1.0, c)
        s.sheet.paint(0, blue, facets)
        gold_ = f.spot(True)
        s.sheet.paint(0, gold_, lambda u, v: mix(fade(u, [(0, "d8861e"), (.3, "ffc53c"), (.7, "ffe27a"), (1, "fff6c4")]), hexc("e2942a"), step(.45, .55, np.abs(v * 2 % 2 - 1)) * .55))
        for e in (1, -1):
            g0 = e * PI / 2
            D = [(1, 0), (0, 1), (-1, 0), (0, -1), (1, 0)]
            look = lambda k, o: np.array([self.band(np.array(g0 + e * x * k * .088), np.array(.52 + y * k * .36), o) for x, y in D])
            back, girdle, inner, tip = look(1.50, .0), look(1.45, .14), look(1.05, .16), np.repeat(self.band(np.array(g0), np.array(.52), .30)[None], 5, 0)
            for i in range(4):
                c = slice(i, i + 2)
                U = np.array([[i + .06, i + .94]]) / 4
                P = np.stack([back[c], girdle[c], inner[c]])
                put(P, np.repeat(U, 3, 0), np.repeat(np.array([[.04], [.14], [.26]]), 2, 1), blue, e < 0)
                put(np.stack([inner[c], tip[c]]), np.repeat(U, 2, 0), np.repeat(np.array([[.36], [.96]]), 2, 1), blue, e < 0)
                O_ = look(1.76, -.02), look(1.70, .165), np.repeat(self.band(np.array(g0), np.array(.52), .17)[None], 5, 0)
                put(np.stack([q[c] for q in O_]), np.zeros((3, 2)) + .5, np.zeros((3, 2)) + .5, ink_box(1), e > 0)  # inside out, as every outline
        # ---- spikes that sweep out from the front of the shell and from behind
        for g, h, way, L, r in ((18, .96, (.50, .42, .62), .44, .16), (54, .90, (.42, .70, .50), .40, .14), (162, .55, (-.85, .30, .42), .42, .15), (126, .62, (-.55, .72, .42), .36, .13)):
            for e in (1, -1):
                a = self.band(np.array(math.radians(g) * e), np.array(h), -.02)
                horn(s, a, np.array(way) * (1, e, 1), L, r, gold_, w)


def horn(s, at, way, L, r, box, w, rim=.026):
    """A curved gold blade with a sharp ridge, that sweeps up towards its tip."""
    d = way / np.linalg.norm(way)
    side = np.cross(d, Z)
    side /= np.linalg.norm(side)
    up = np.cross(side, d)
    t = np.array([0, .35, .7, 1.0])
    C = at + d * (t * L)[:, None] + up * (.22 * L * t ** 2)[:, None]
    ring = [(1, 0), (0, .55), (-1, 0), (0, -.55), (1, 0)]
    for grow, dark in ((0, False), (rim, True)):
        P = np.array([[c + (side * x + up * y) * (r * k + (grow if k else 0)) + d * (grow * 1.8 if not k else 0) for x, y in ring] for c, k in zip(C, (1, .80, .42, 0))])
        for i in range(4):  # flat faces
            U = np.repeat(np.array([[.05], [.4], [.72], [.97]]), 2, 1)
            V = np.repeat(np.array([[i / 4 + .02, i / 4 + .23]]), 4, 0)
            s.rig.grid(P[:, i:i + 2], U * 0 + .5 if dark else U, V * 0 + .5 if dark else V, 0, ink_box(1) if dark else box, flip=not dark, weigh=lambda *_: w)


def golden_turtle():
    ink = "4a240c"
    C = np.array((-.60, 0, .06))
    shell = Shell(C)

    def dome(p):  # only the dark core that shows in the seams of the armour
        q = shell.back(p)
        return blend(-blend(-ball(q, C + (-.05, 0, -.03), (1.33, 1.14, .96)), q[..., 2] - .02, .05), ball(q, C + (-.08, 0, .03), (1.60, 1.38, .13)), .05)
    belly = lambda p: ball(p, (-.35, 0, -.06), (1.35, 1.08, .46))
    neck = lambda p: rod(p, np.array([(.35, 0, -.02), (1.0, 0, .18), (1.55, 0, .50)]), np.array([.46, .45, .45]))
    H = np.array((1.64, 0, .60))
    head = lambda p: ball(p, H, (.74, .76, .72))

    def whole(p):
        return blend(blend(blend(dome(p), belly(p), .04), neck(p), .06), head(p), .10)
    f = Free("golden-turtle", ink, (260, 190), 104, whole, (-2.35, 2.52, 1.62, -.6, 1.46), .42, 2.2, glide=.6, blink=3.3, bob=.16)
    s, rig = f.s, f.s.rig
    rig.bones[0]["swing"] = [[[0, 1, 0], 5, 1, 0, .4, 0], [[1, 0, 0], 3, 0, .6, 0, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .10, 1, 0, 2.2])

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        skin = fade(z, [(-.25, "de8226"), (.05, "ee9e36"), (.35, "f6b848"), (.7, "fbcb5c"), (1.1, "fbd060"), (1.35, "ffe48a")])
        u = (a - H) / (.74, .76, .72)
        g = np.degrees(np.arctan2(u[..., 1], u[..., 0] + 1e-9))
        for b in (6, 20, 34):  # tufts on the brow
            skin = mix(skin, hexc("eda43a"), stroke(np.stack([g, u[..., 2] * 100], -1), [(b - 7, 92), (b, 80), (b + 5, 92)], [.5, 3.2, .5], 1.6) * step(.1, .3, u[..., 0]) * .8)
        low = fade(z, [(-.5, "d88a34"), (-.2, "eeb050"), (0, "f8cc70")])
        low = mix(low, hexc("c47a2c"), np.maximum(1 - step(.012, .03, np.abs(np.abs(x + .35) % .62 - .31)), 1 - step(.012, .03, y)) * .7)
        c = mix(low, hexc("6e3812"), step(.03, -.03, dome(p) - belly(p)))
        off = np.minimum(dome(p), belly(p))
        c = mix(c, skin, step(-.04, .04, off - np.minimum(head(p), neck(p))))
        line_ = np.abs(dome(p) - np.minimum(head(p), neck(p)))
        c = mix(c, hexc(ink), (1 - step(.02, .05, line_)) * step(-.12, -.06, z) * .85)
        return mix(c, hexc(ink), (1 - step(.012, .035, np.abs(dome(p) - belly(p)))) * step(.05, -.02, z) * step(-.25, -.15, z) * .8)
    m = f.grin(.52, .80, start=.45)
    f.body(colour, m, cheek=(2.12, .43, .15), shine=[], tongue="fb7060", step_=.043, tris=4200, rim_tris=1400, high=.2, ahead=.2)
    shell.wear(f, ink)

    def flipper(seeds):
        def fn(q, d, a):
            e = cells(q, seeds)
            c = fade(a, [(0, "f8c24c"), (.5, "fcd668"), (1, "ffe68c")])
            c = mix(c, fade(a, [(0, "f6a82c"), (1, "fbb63a")]), step(.045, .085, e) * step(.10, .15, d))
            c = mix(c, hexc("ffd05c"), step(.16, .26, e) * step(.12, .2, d) * .5)
            c = mix(c, hexc("fff4b4"), step(.05, .09, d) * step(.14, .11, d) * .7)
            return mix(c, hexc(ink), 1 - step(.044, .060, d))
        return fn
    front = [(.46, .10), (.14, .32), (-.34, .18), (-.86, -.34), (-1.28, -1.00), (-1.42, -1.62), (-1.24, -1.84), (-.86, -1.78), (-.18, -1.36), (.36, -.78), (.54, -.22)]
    s.fin("Side", f.spot(), front, flipper([(.05, -.02), (-.30, -.22), (.16, -.42), (-.14, -.56), (-.56, -.56), (-.40, -.88), (-.06, -.98), (-.90, -.86), (-.62, -1.24), (-1.10, -1.26), (-.96, -1.62)]), (.55, 1.02, -.04), u=(.90, -.42, .10), v=(-.08, -.66, .75), root=(0, 0), thick=.28, points=46, both=True, count=3, tip=(-1.0, -1.5), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), (20, 15, 12)[i], 1, 0, .6 * i), (Y, (8, 5, 3)[i], 1, 0, 1.3 + .6 * i)])
    hind = [(.24, .06), (.02, .20), (-.30, .12), (-.68, -.14), (-.94, -.44), (-.90, -.64), (-.62, -.66), (-.18, -.44), (.16, -.18)]
    s.fin("Belly", f.spot(), hind, flipper([(-.02, .0), (-.30, -.06), (-.16, -.28), (-.48, -.26), (-.42, -.52), (-.74, -.40), (-.76, -.60)]), (-1.28, .66, -.36), u=(1, .05, .12), v=(.05, -.80, .55), root=(0, 0), thick=.22, points=30, both=True, count=2, tip=(-.88, -.5), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), 12, 1, 0, 1.8 + .5 * i), (Z, 6 * e, 1, 0, .9 + .5 * i)])
    s.fin("Tail", f.spot(True), [(.40, .13), (-.20, .13), (-.86, 0), (-.20, -.13), (.40, -.13)], lambda q, d, a: mix(hexc("fbcf58"), hexc(ink), 1 - step(.040, .055, d)), (-1.80, 0, -.34), u=(1, 0, .20), v=(0, 1, 0), root=(0, 0), thick=.14, points=16, count=1, tip=(-.80, 0), band=.07, swing=lambda e: lambda i: [(Z, 12, 1, 0, 1)])
    f.eyes(at=(2.20, .71, .235), look=(.88, .46, .08), turn=.4, bulge=.31, rise=-.09)
    return f.done()


class Gilt:
    """Raised gold that lies on a fish's skin: bands and flat cut pieces that follow its surface and move with the skin beneath.
    whole: the body's distance. skin(p): the bones that pull a place."""

    def __init__(self, s, whole, skin, box, ink=1):
        self.s, self.whole, self.skin, self.box, self.ink = s, whole, skin, box, ink
        s.sheet.paint(0, box, self.colour)

    @staticmethod
    def colour(u, v):
        """Across the box: the paint of a band, from its lower edge to its upper one. The right quarter is the light stone."""
        c = fade(v, [(0, "ffe27c"), (.10, "ffd25a"), (.30, "ffcf50"), (.47, "ffe488"), (.50, "fff6cc"), (.53, "f2a836"), (.75, "ec9a2c"), (.93, "f6b444"), (1, "d9801f")])
        return mix(c, fade(v, [(0, "fbf8ff"), (.45, "cfc4ff"), (.5, "ffffff"), (.55, "8f7ae8"), (1, "6a52cc")]), step(.74, .76, u))

    def normal(self, P):
        e = 2e-3
        g = np.stack([self.whole(P + d) - self.whole(P - d) for d in np.eye(3) * e], -1)
        return g / (np.linalg.norm(g, axis=-1, keepdims=True) + 1e-9)

    def lay(self, P, n=6):
        P = np.array(P, float)
        for _ in range(n):
            P = P - self.normal(P) * self.whole(P)[..., None] * .9
        return P

    def sheet_(self, P, H, U, V, m, dark=False):
        """A grid of places on the skin, raised by H, on the side m."""
        Q = self.lay(P)
        N = self.normal(Q)
        R, m = Q + N * np.array(H)[..., None], np.array((1, m, 1))
        a, b, c = R[:-1, :-1] * m, R[:-1, 1:] * m, R[1:, 1:] * m
        out = (np.cross(b - a, c - a) * N[:-1, :-1] * m).sum() < 0
        if dark:
            U = V = U * 0 + .5
        self.s.rig.grid(R * m, U, V, 0, ink_box(self.ink) if dark else self.box, flip=bool(out), weigh=lambda i, j, p: self.skin(Q[i, j] * m))

    def band(self, P, W, lift=.075, rim=.036, both=True, n=15):
        """A bevelled strip along the places P, W wide to each side: light above its ridge, dark below."""
        P = self.lay(P)
        P = smooth_tube([tuple(q) for q in P], [0] * len(P), n)[0]
        W = np.interp(np.linspace(0, 1, n + 1), np.linspace(0, 1, len(W)), W)
        P = self.lay(P)
        T = np.gradient(P, axis=0)
        S = np.cross(self.normal(P), T)
        S /= np.linalg.norm(S, axis=1, keepdims=True)
        if S[:, 2].sum() < 0:
            S = -S
        put = lambda K: np.stack([P + S * k[:, None] for k in K], 1)
        u = np.full((n + 1, 5), .3)
        small = np.clip(W / max(W.max(), 1e-6) * 1.6, .35, 1)
        for m in (1, -1) if both else (1,):
            self.sheet_(put([W, W, W * 0, -W, -W]), np.stack([W * 0 - .05, .3 * lift * small, lift * small, .3 * lift * small, W * 0 - .05], 1), u, u * 0 + np.array([0, .04, .5, .96, 1]), m)
            for e in (1, -1):
                self.sheet_(put([e * W * .8, e * (W + rim * .8), e * (W + rim)]), np.stack([W * 0 + .022, W * 0 + .022, W * 0 - .06], 1), u[:, :3], u[:, :3], m, True)

    def cut(self, at, L, where, rows, rim=.034):
        """A flat cut piece with the outline L (from its middle), put on the skin by where(places). rows: (size, height, paint across, stone or gold)."""
        L = np.vstack([L, L[:1]])
        n = len(L)
        far = np.linalg.norm(L, axis=1, keepdims=True)
        side = np.where((np.arange(n) // max(1, (n - 1) // 8)) % 2 == 0, 0, 1)
        for (k0, h0, v0, g0), (k1, h1, v1, g1) in zip(rows[:-1], rows[1:]):
            P = np.stack([where(at + L * k0), where(at + L * k1)])
            for i in range(n - 1):  # every facet has its own light
                lit = side[i] == 0
                q = [abs(v0 - (0 if lit else 1)), abs(v1 - (0 if lit else 1))]
                self.sheet_(P[:, i:i + 2], np.array([[h0, h0], [h1, h1]]), np.full((2, 2), .87 if g0 else .3), np.array([[q[0]] * 2, [q[1]] * 2]), 1)
        O = L * (1 + rim / far)
        self.sheet_(np.stack([where(at + L * .9), where(at + O), where(at + O * 1.01)]), np.array([[.022] * n, [.022] * n, [-.06] * n]), np.zeros((3, n)), np.zeros((3, n)), 1, True)


def kraken():
    ink = "3a0f2a"
    s = Sculpt(.42, 1.3, ink, glide=.35, mouth=(.78, .3, 2.1), bob=.16, blink=3.2)
    rig = s.rig
    rig.bones[0]["swing"] = [[[0, 1, 0], 4, 0, .8, 0, 0], [[1, 0, 0], 4, 0, 1.0, 1, 0], [[0, 0, 1], 5, 0, .5, 0, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .16, 1, 0, 1.2])
    foot, way = np.array((-.10, 0, .92)), np.array((-.26, 0, .966))
    hood_, wide = smooth_tube([(-.06, 0, .80), (-.18, 0, 1.22), (-.27, 0, 1.62), (-.26, 0, 2.02), (-.13, 0, 2.40), (.08, 0, 2.72), (.27, 0, 2.96), (.40, 0, 3.12)], [1.12, 1.27, 1.19, .95, .64, .36, .16, .03], 28)
    rig.bone("Mantle", "Body", foot + way * .4, [(Y, 4, 0, .8, 1.1), (X, 4, 0, 1.1, 2.2), (Y, 3, 1, 0, 1.6)], [(Z, .05, 1, 0, 2.4)])
    rig.bone("MantleTip", "Mantle", foot + way * 1.35, [(Y, 8, 1, 0, 2.6), (X, 7, 0, 1.1, 2.9)])

    def hold(p):
        d = float((np.array(p) - foot) @ way)
        a, b = float(step(.0, .8, d)), float(step(1.0, 1.9, d))
        return {"Body": 1 - a, "Mantle": a * (1 - b), "MantleTip": a * b}
    rig.skin = hold
    head = lambda p: blend(ball(p, (.12, 0, .66), (1.02, 1.05, .88)), ball(p, (0, 0, .02), (.86, .90, .64)), .35)

    turn = lambda p: np.degrees(np.abs(np.arctan2(p[..., 1], p[..., 0] - np.interp(p[..., 2], hood_[:, 2], hood_[:, 0]))))
    folds = [lambda z: 40 + 5 * np.sin((z - 1.2) * 1.9), lambda z: 66 + 9 * np.sin((z - 1.1) * 1.7)]  # where the two folds run up to the tip, in degrees from the front
    # the back of the hood repeats the front, a little lower: which place on the front a place on the back copies
    twin = lambda g, z: (np.interp(g, [0, 88, 106, 130, 180], [0, 88, 88, 50, 0]), z + .36 * step(88, 125, g))
    hem = lambda g: np.interp(g, [0, 33, 50, 62, 75, 100, 125, 150, 168, 180], [1.05, 1.02, .90, .76, .72, .69, .66, .69, .74, .66])  # the lower edge of the hood

    def mantle(p):
        d = rod(p, hood_, wide)
        g, z = turn(p), p[..., 2]
        r = np.interp(z, hood_[:, 2], wide)
        g, z = twin(g, z)
        for k, deep in zip(folds, (.050, .035)):
            d = d + deep * np.exp(-((g - k(z)) * PI / 180 * r / .05) ** 2) * step(1.0, 1.3, z) * step(2.9, 2.5, z)
        return d
    plans = [(20, [(.30, .16), (.84, -.22), (1.14, -.86), (1.46, -1.44), (2.00, -1.60), (2.46, -1.20), (2.40, -.66), (2.02, -.56)], 1.0),
             (64, [(.35, .25), (1.16, .06), (2.00, -.30), (2.46, -.84), (2.36, -1.42), (1.90, -1.56), (1.66, -1.22), (1.88, -1.00)], 1.0),
             (110, [(.35, .26), (1.14, .10), (1.80, -.16), (2.30, .16), (2.40, .72), (2.04, 1.04), (1.76, .78), (1.92, .52)], .92),
             (154, [(.30, .25), (1.08, -.04), (1.78, -.46), (2.16, -1.04), (2.00, -1.60), (1.58, -1.64), (1.40, -1.30), (1.60, -1.12)], .92)]
    arms = grow_arms(plans, (.95, .6, -.3, -.7), [.40, .40, .36, .31, .25, .185, .13, .08], (0, 6, 14, 19, 12, -2, -6, 3))
    chains = arm_bones(rig, arms, 7)
    near = lambda p: np.minimum(head(p), mantle(p))

    def whole(p):
        f = blend(head(p), mantle(p), .22)
        for C, R, _ in arms:
            f = blend(f, rod(p, C, R), .18)
        return f
    m = Mouth(s, "front", [(-.25, .62), (0, .57), (.25, .62), (.29, .56), (.20, .33), (0, .21), (-.20, .33), (-.29, .56)], depth=.20, tongue=((1.02, 0, .24), (.22, .20, .15)), start=.5, reach=.3, meet=.6)
    skin = arm_skin(arms, chains, hold, near)
    arms, cups = suckers(arms, 1.12)
    rng = np.random.default_rng(6)
    marble = [(rng.uniform(-2.2, 2.2), rng.uniform(0, 2.2), rng.uniform(-1.6, 2.4), rng.uniform(.06, .17), rng.random() < .5) for _ in range(220)]

    def paint(p, n):
        c = fade(p[..., 2], [(-1.7, "9b96c8"), (-.6, "aaa7d6"), (.4, "bab8e2"), (1.2, "b0add8")])
        for x, y, z, r, pink in marble:
            d = np.sqrt(((p - (x, y, z)) ** 2 * (1, 1, 2.4)).sum(-1))
            c = mix(c, hexc("e6c0e4" if pink else "d6dcf6"), (1 - step(r * .7, r * 1.1, d)) * .60)
        d = [along(p, C, R) for C, R, _ in arms]
        for k, ((e, a), (C, R, N)) in enumerate(zip(d, arms)):
            i = a * 32
            nn = np.stack([np.interp(i, range(33), N[:, j]) for j in range(3)], -1)
            facing = (n * nn).sum(-1)
            on = (1 - step(.03, .08, e)) * step(.18, .28, a)
            c = mix(c, fade(facing, [(.2, "d884b4"), (.8, "f4a6c8")]), step(.18, .26, facing) * on)
        for q, k in cups:
            r_ = np.linalg.norm(p - q, axis=-1)
            c = mix(c, hexc("b0587c"), (1 - step(k * 1.0, k * 1.12, r_)) * .7)
            c = mix(c, hexc("ffe0bc"), 1 - step(k * .92, k, r_))
            c = mix(c, hexc("f0988c"), 1 - step(k * .42, k * .5, r_))
        # the mantle: a pale leaf in front that runs up to the tip, a greyer strip beside it, and royal purple in the hollow behind
        g, z = turn(p), p[..., 2]
        r = np.interp(z, hood_[:, 2], wide) * PI / 180
        on = step(.03, -.03, mantle(p) - .05) * step(-.03, .03, z - hem(g))
        low = z - hem(g)
        g, high = twin(g, z)
        a, b = ((g - k(high)) * r for k in folds)
        leaf = fade(z, [(1.0, "a6a3d4"), (1.6, "b6b7e0"), (2.4, "c4c9ea"), (3.0, "d8dcf4")])
        for x, y, zz, r_, pink in marble:
            d_ = np.sqrt(((p - (x, y, zz + .9)) ** 2 * (1, 1, 1.8)).sum(-1))
            leaf = mix(leaf, hexc("f0e2f6" if pink else "bcc2e6"), (1 - step(r_ * .7, r_ * 1.15, d_)) * .5)
        strip = fade(z, [(1.0, "6f64b4"), (1.7, "8e88c8"), (2.5, "b0aedc")])
        # royal purple at the sides, marbled, and paler towards the tip
        back = fade(z, [(.5, "4a2aa0"), (1.1, "5a36b8"), (1.8, "6a48c6"), (2.35, "8a7cd0"), (2.75, "a9a6da")])
        for x, y, zz, r_, pink in marble:
            d_ = np.sqrt(((p - (x * .8, y, zz * .6 + 1.2)) ** 2 * (1, 1, 1.8)).sum(-1))
            back = mix(back, hexc("a07ce6" if pink else "7f74dc"), (1 - step(r_ * .5, r_ * 1.2, d_)) * .5)
        back = mix(back, hexc("2e1470"), step(.34, .06, low) * .55)
        z = high
        cloth = mix(mix(leaf, strip, step(-.02, .02, a)), back, step(-.02, .03, b))
        cloth = mix(cloth, hexc("6a45c4"), (1 - step(.03, .14, np.abs(b - .16))) * step(2.1, 1.5, z) * .6)
        for e, w in ((a, .024), (b, .018)):
            cloth = mix(cloth, hexc("3a2468"), (1 - step(w * .5, w, np.abs(e))) * step(1.0, 1.2, z) * step(2.95, 2.5, z) * .9)
        cloth = mix(cloth, hexc("eef2ff"), (1 - step(.01, .05, np.abs(a + .07))) * step(1.2, 1.5, z) * step(2.8, 2.3, z) * .6)
        c = mix(c, cloth, on)
        x, z = .80, .34
        c = blush(c, p, (x, s.skin_y(x, z), z), .20, "ff9ab0")
        return m.paint(c, p, whole, ink, edge=.034, inside="5a1430", tongue="ff7a6a")
    s.body(whole, (-2.9, 0, -2.2), (3.1, 3.1, 3.15), paint, m, step_=.055, tris=6350, rim=.05, rim_tris=2350, skin=skin)
    # the tiara: it arches over each eye, sweeps down behind it and up into two curling flames. All of it lies on the skin
    free = list(FIN)
    smooth = lambda p: np.minimum(blend(head(p), rod(p, hood_, wide), .22), 9)  # without the folds and the arms, so that the gold runs straight over them
    gilt = Gilt(s, smooth, skin, free.pop(0))

    def ring(W):  # places given as (degrees from the front, height)
        W = np.array(W, float)
        g = np.radians(W[:, 0])
        o = np.stack([np.interp(W[:, 1], hood_[:, 2], hood_[:, 0]), W[:, 1] * 0, W[:, 1]], -1)
        d, t = np.stack([np.cos(g), np.sin(g), g * 0], -1), np.linspace(0, 2, 500)
        on = smooth(o[:, None] + d[:, None] * t[None, :, None]) < 0
        return o + d * (on * t).max(1)[:, None]

    def front(q, way=1):  # places given as (sideways, height), on the front of the hood or, with -1, on its back
        t = np.linspace(-1, 2, 700)
        P = np.stack([np.repeat(way * t[None], len(q), 0), np.repeat(q[:, :1], 700, 1), np.repeat(q[:, 1:], 700, 1)], -1)
        return np.stack([way * np.where(smooth(P) < 0, t, -1).max(1), q[:, 0], q[:, 1]], -1)
    gilt.band(ring([(3, 1.15), (10, 1.20), (20, 1.24), (32, 1.21), (44, 1.09), (54, .92), (61, .75), (66, .58)]), [.115, .092, .088, .094, .105, .100, .070, .014], lift=.085, n=17)
    gilt.band(ring([(46, 1.03), (58, 1.09), (70, 1.12), (83, 1.22), (92, 1.40), (92, 1.62), (85, 1.84)]), [.04, .125, .135, .115, .090, .058, .008], lift=.095)
    gilt.band(ring([(52, 1.06), (59, 1.26), (70, 1.44), (77, 1.66), (74, 1.94), (64, 2.18), (52, 2.40)]), [.04, .125, .130, .110, .088, .055, .008], lift=.095)
    gilt.band(ring([(72, 1.42), (82, 1.56), (85, 1.74), (80, 1.96)]), [.04, .070, .048, .008], n=9)

    # behind, the tiara runs on round the hem, arches up like the one over the eyes, and sends up the same two flames
    behind = lambda W: ring([(np.interp(g, [0, 50, 92], [180, 130, 107]), z - .36) for g, z in W])
    gilt.band(ring([(60, .82), (74, .76), (92, .73), (110, .70), (126, .68), (142, .72), (157, .80), (169, .80), (177, .74)]), [.05, .072, .080, .084, .090, .094, .092, .092, .11], lift=.085, n=15)
    gilt.band(behind([(46, 1.06), (58, 1.12), (70, 1.16), (83, 1.26), (92, 1.42), (92, 1.62), (85, 1.84)]), [.04, .115, .125, .105, .085, .055, .008], lift=.09, n=11)
    gilt.band(behind([(52, 1.08), (59, 1.26), (70, 1.44), (77, 1.66), (74, 1.94), (64, 2.18), (52, 2.40)]), [.04, .115, .120, .105, .085, .055, .008], lift=.09, n=11)

    def points(tips, waist, n=3):  # a star: its tips, and how far the hollows between them are from the middle
        k = len(tips)
        A = []
        for i in range(k):
            t, u = np.array(tips[i], float), np.array(tips[(i + 1) % k], float)
            w = (t / np.linalg.norm(t) + u / np.linalg.norm(u)) / 2 ** .5 * waist
            A += [t + (w - t) * j / n for j in range(n)] + [w + (u - w) * j / n for j in range(n)]
        return np.array(A)
    gilt.cut(np.array((0, 1.20)), points([(0, .36), (.31, 0), (0, -.33), (-.31, 0)], .185, 1), front, [(1, .03, 1, 0), (.62, .10, .55, 0), (.60, .10, .9, 1), (.0, .15, .55, 1)])
    gilt.cut(np.array((0, 1.93)), points([(0, .62), (.42, 0), (0, -.33), (-.42, 0)], .155, 2), front, [(1, .02, 1, 0), (.52, .075, .6, 0), (.46, .06, .92, 0), (.0, .11, .45, 0)])
    for a in ([(.24, 1.62), (.27, 1.50), (.38, 1.50), (.42, 1.62), (.35, 1.68)], [(.27, 2.22), (.33, 2.32), (.29, 2.44)], [(.47, 2.10), (.53, 2.18), (.50, 2.28)]):
        gilt.band(front(np.array(a)), [.012, .042, .044, .012], lift=.045, rim=.02, n=6)
    # the same star, jewel and small marks on the back
    rear = lambda q: front(q, -1)
    gilt.cut(np.array((0, .80)), points([(0, .34), (.31, 0), (0, -.33), (-.31, 0)], .185, 1), rear, [(1, .03, 1, 0), (.62, .10, .55, 0), (.60, .10, .9, 1), (.0, .15, .55, 1)])
    gilt.cut(np.array((0, 1.57)), points([(0, .62), (.42, 0), (0, -.33), (-.42, 0)], .155, 2), rear, [(1, .02, 1, 0), (.52, .075, .6, 0), (.46, .06, .92, 0), (.0, .11, .45, 0)])
    for a in ([(.26, 1.26), (.29, 1.14), (.40, 1.14), (.44, 1.26), (.37, 1.32)], [(.29, 1.86), (.35, 1.96), (.31, 2.08)], [(.50, 1.74), (.56, 1.82), (.53, 1.92)]):
        gilt.band(rear(np.array(a)), [.012, .042, .044, .012], lift=.045, rim=.02, n=5)
    # a thorned cuff that curls round each front arm
    C, R, N = arms[0]
    hug = Gilt(s, whole, skin, gilt.box)

    def round_(W):  # places given as (how far along the arm, degrees round it from its back)
        out = []
        for a, g in W:
            i, g = a * 32, math.radians(g)
            c, n_, t = (np.array([np.interp(i, range(33), A[:, q]) for q in range(3)]) for A in (C, -N, np.gradient(C, axis=0)))
            out.append(c + (n_ * math.cos(g) + np.cross(t / np.linalg.norm(t), n_) * math.sin(g)) * np.interp(i, range(33), R))
        return np.array(out)
    hug.band(round_([(.27, -125), (.345, -85), (.385, -40), (.385, 5), (.36, 50), (.31, 90), (.25, 120)]), [.008, .06, .10, .115, .10, .06, .008], n=15)
    hug.band(round_([(.375, -34), (.325, -42), (.28, -34), (.235, -14)]), [.06, .085, .055, .008], n=8)
    s.eyes(.90, .64, .285, look=(.90, .55, .04), turn=.5)
    return s.done()


def web(ribs, ink, close, brown="5e3a1a", cols=("1c8f94", "36bfb6", "8ce4cc", "fdf0c6")):
    """The paint of a dragon's fin: teal at the body, cream at the edge, with long curved ribs, each dark teal with gold beside it.
    ribs: their lines, from the body out, in fin space. close(q): how far out each place is, 0 at the body, 1 at the tips."""
    def fn(q, d, a):
        far = close(q)
        rim_ = step(.50, .10, d) * step(.05, .40, far)  # cream follows the edge
        c = fade(np.maximum(far ** 1.2, rim_), [(i / (len(cols) - 1), k) for i, k in enumerate(cols)])
        q = q * 100
        for t in ribs:
            t = np.array(t, float) * 100
            w = np.gradient(t, axis=0)[:, ::-1] * (-1, 1)
            w /= np.linalg.norm(w, axis=1, keepdims=True)
            n = np.linspace(0, 1, len(t))
            c = mix(c, hexc("e4fbe6"), stroke(q, t - w * 13, 1 + 10 * np.sin(n * PI), 5) * .40)
            c = mix(c, hexc("f4b63e"), stroke(q, t + w * 3.2, 3.6 - 2.6 * n) * .95)
            c = mix(c, fade(far, [(0, "0f5a68"), (.6, "1c7a80"), (1, "8a6a30")]), stroke(q, t, 3.0 - 2.0 * n))
        return mix(c, fade(far, [(.1, ink), (.75, brown)]), 1 - step(.052, .066, d))
    return fn


def coiled(rig, coil, C, R, K, spine, share):
    """Webbed fins with a long foot, on a body made by `eel_spine`. They are drawn where they lie on the picture, where the body is coiled up,
    and laid back from there on to the straight body. The foot bends with the body; further out a few bones of the fin's own, spread along the
    foot, share the pull. Returns fin(name, reach, feet, high, swing, guide, lean), which gives (close, place) for `web` and `Sculpt.fin`.
    reach: which part of the body its foot takes, 0 the head and 1 the tail. feet: where its own bones stand; close together, the fin
    keeps the width it has on the picture. high: how far from the body it counts as all fin. guide: a line (x, z, place on the body) that
    says which part of the body holds each place, for a fin that goes round the end of it. lean: how many degrees it lies back as it swims."""
    bones, M = {b["name"]: b for b in rig.bones}, {"Body": np.eye(3)}
    turn = lambda g, x, z: np.array([[math.cos(g), -math.sin(g), x - math.cos(g) * x + math.sin(g) * z], [math.sin(g), math.cos(g), z - math.sin(g) * x - math.cos(g) * z], [0, 0, 1]])
    for n in spine:  # how each bone lies on the picture, in side view
        M[n] = M[bones[n]["parent"]] @ turn(math.radians(-bones[n]["still"][1]), bones[n]["pivot"][0], bones[n]["pivot"][2])
    pull = lambda w: sum(v * M[n] for n, v in w.items())
    line_ = np.linspace(0, 1, 401)
    there = np.array([(pull(share(q)) @ (np.interp(q * K, range(K + 1), C[:, 0]), np.interp(q * K, range(K + 1), C[:, 2]), 1))[:2] for q in line_])  # where the body really lies
    drawn = np.stack([np.interp(line_ * K, range(K + 1), coil[:, j]) for j in (0, 1)], -1)

    def fin(name, reach, feet, high, swing, guide=None, lean=0):
        on = (line_ >= reach[0]) & (line_ <= reach[1])
        hold_, far_ = (drawn[on], line_[on]) if guide is None else (lambda g: (g[:, :2], g[:, 2]))(np.stack([np.interp(np.linspace(0, len(guide) - 1, 300), range(len(guide)), np.array(guide)[:, j]) for j in range(3)], -1))
        feet = np.array(feet)
        wide = (feet[1] - feet[0]) * .62 if len(feet) > 1 else 1
        for i, q in enumerate(feet):
            w = share(q)
            hold = max(w, key=w.get)
            M[f"{name}{i + 1}"] = M[hold]
            rig.bone(f"{name}{i + 1}", hold, [float(np.interp(q * K, range(K + 1), C[:, j])) for j in range(3)], swing(i), live=[0, -lean, 0])

        def foot(q):  # the nearest place of the body, without jumps
            d = np.linalg.norm(q[..., None, :] - hold_, axis=-1)
            e = np.exp(-(d - d.min(-1, keepdims=True)) / .05)
            e /= e.sum(-1, keepdims=True)
            return (e * far_).sum(-1), np.linalg.norm(q[..., None, :] - drawn, axis=-1).min(-1)

        def far(q):
            a, d = foot(q)
            return np.clip((d - np.interp(a * K, range(K + 1), R) * .9) / high, 0, 1)

        def close(q):
            lo, hi = q.reshape(-1, 2).min(0), q.reshape(-1, 2).max(0)  # it changes slowly: worked out on a coarse grid
            x, z = np.linspace(lo[0], hi[0], 64), np.linspace(lo[1], hi[1], 64)
            return RegularGridInterpolator((x, z), far(np.stack(np.meshgrid(x, z, indexing="ij"), -1)))(q)

        def place(Q):
            a, _ = foot(Q)
            P, W = [], []
            for q, a_, f in zip(Q, a, far(Q)):
                k = float(step(0, .6, f))
                g = ((a_ - feet) / wide) ** 2
                g = np.exp(g.min() - g)
                w = {n: v * (1 - k) for n, v in share(a_).items()}
                w.update({f"{name}{i + 1}": k * float(v) for i, v in enumerate(g / g.sum()) if v / g.sum() > .02})
                all_ = sum(w.values())
                w = {n: v / all_ for n, v in w.items()}
                J = pull(w)
                x = q + [np.interp(a_, line_, there[:, j] - drawn[:, j]) for j in (0, 1)]
                r = np.linalg.solve(J[:2, :2], x - J[:2, 2])
                P.append((r[0], 0, r[1]))
                W.append(w)
            return np.array(P), W
        return close, place
    return fin


def sea_serpent():
    ink = "17343c"
    icon = [(392, 160), (345, 143), (292, 150), (240, 162), (207, 192), (206, 232), (238, 262), (296, 284), (340, 312), (350, 352), (318, 392), (262, 396), (212, 374), (166, 364), (130, 384), (128, 420), (158, 446), (204, 458)]
    px, K = 80, 72
    thick = [.36, .60, .50, .43, .43, .45, .47, .48, .49, .49, .48, .47, .45, .42, .36, .28, .20, .10]
    P = np.array(icon, float)
    far = np.linalg.norm(np.diff(P, axis=0), axis=1).sum()
    T = Trace(392 - far / 2, 150, px)
    s = Sculpt(.5, 2.8, ink, glide=.2, mouth=(.74, .3, 1.3), bob=.09, blink=3.4)
    rig = s.rig
    coil, _ = smooth_tube(T(icon), thick, K)
    lead = np.linalg.norm(np.diff(P[:3], axis=0), axis=1).sum()
    C2, R = smooth_tube(T(icon[:3] + [(292 - (far - lead) * k / 11, 150 + 14 * math.sin(k / 11 * PI)) for k in range(1, 12)]), np.interp(np.linspace(0, 17, 14), range(18), thick), K)
    C = np.insert(C2, 1, 0, 1)
    N = 20
    long, share, at = eel_spine(rig, coil, C2, C, R, K, N, np.linspace(.17, .96, N), reach=38, lift=18, waves=.55)
    where = lambda a: float(np.interp(a * K, range(K + 1), R))
    spot = lambda x, z: (T.one(x, z)[0], 0, T.one(x, z)[1])
    skull, snout, brow, chin_ = spot(334, 140), spot(357, 169), spot(328, 112), spot(338, 176)
    head = lambda p: blend(blend(blend(ball(p, skull, (.80, .64, .62)), ball(p, snout, (.45, .43, .44)), .14), ball(p, spot(383, 141), (.17, .26, .16)), .07), ball(p, chin_, (.44, .46, .33)), .12)

    def whole(p):
        return blend(rod(p, C, R), head(p), .16)
    m = Mouth(s, "side", T([(346, 163, 1), (358, 166), (374, 165), (430, 158, 1), (430, 174, 1), (390, 179), (372, 184), (354, 178)]), depth=.24, lip=.015, wide=.05, smile=.02, half=.44, gum=.06, meet=.7, seam=(-.07, -.05),
              tongue=((spot(362, 185)[0], 0, spot(362, 185)[2]), (.20, .24, .07)), reach=.3)
    m.steep, m.half_way = .7, (.3, .5, .7, .85)

    def paint(p, n):
        e, a = along(p, C, R)
        i = a * K
        zc, r_ = np.interp(i, range(K + 1), C[:, 2]), np.interp(i, range(K + 1), R)
        g = np.arctan2(np.abs(p[..., 1]), p[..., 2] - zc)  # 0 on the back, pi under the belly
        c = fade(g / PI, [(0, "3cc4c4"), (.10, "239a9e"), (.35, "1c7f8a"), (.62, "1a6c7c"), (.75, "1f7484")])
        c = mix(c, hexc("49b8b0"), step(.45, .05, a) * .35)
        ring, deep, who = scales(np.stack([-a * long * 100, g * .47 * 100], -1), 30)
        c = mix(c, hexc("115260"), ring * .55)
        c = mix(c, hexc("5cd0c0"), step(.35, .75, deep) * (who > .62) * .50)
        c = mix(c, hexc("e8d880"), (1 - step(.10, .2, np.abs(deep - .35))) * (who > .93) * .7)
        belly = step(-.03, .03, g / PI - .70)
        low = fade(a, [(0, "d8f6e4"), (.4, "c4f2e0"), (.8, "8ee6da"), (1, "a8ecd8")])
        plate = np.abs((a * long / .27 + .9 * (1 - g / PI)) % 1 - .5) * 2
        low = mix(low, hexc("58b8b4"), step(.80, .94, plate) * .85)
        low = mix(low, hexc("f4fff0"), step(.45, .1, plate) * .4)
        c = mix(c, low, belly)
        c = mix(c, hexc("2f98a0"), (1 - step(.010, .028, np.abs(g / PI - .70))) * .8)
        # the head is smooth: teal above, pale mint on the jaw, with light marks on the brow
        u = p[..., 2]
        h = step(-.03, .03, rod(p, C[12:], R[12:]) - head(p))
        top = fade(u, [(spot(0, 200)[2], "a8ead0"), (spot(0, 172)[2], "b4f0d6"), (spot(0, 160)[2], "4cc4b4"), (spot(0, 130)[2], "34aeac"), (spot(0, 96)[2], "5cd4c8")])
        q = np.stack([T.c[0] + p[..., 0] * px, T.c[1] - p[..., 2] * px], -1)
        top = mix(top, hexc("e8f4b8"), np.max([stroke(q, w, [.4, 3, .4]) for w in ([(318, 104), (334, 100), (350, 106)], [(352, 112), (364, 116), (374, 126)], [(300, 116), (308, 108), (318, 112)])], 0) * .8)
        top = mix(top, hexc("238a90"), stroke(q, [(272, 128), (282, 156), (276, 184)], [.6, 2.4, .6]) * .7)
        c = mix(c, top, h)
        c = mix(c, hexc(ink), ovals(q, [(389, 136, 2.8, 2.1)]) * h)
        x, _, z = spot(312, 168)
        c = blush(c, p, (x, s.skin_y(x, z), z), .21, "ff9aa0")
        return m.paint(c, p, whole, ink, edge=.028, lips="c8f4de", lipw=.05, inside="6e1a2c", tongue="ff6a56")
    lo_, hi_ = coil.min(0) - .6, coil.max(0) + .6
    rig.extra = {"pose": [[float(lo_[0]) - 1.0, -.8, float(lo_[1]) - .5], [float(hi_[0]) + .3, .8, float(hi_[1]) + 1.2]]}  # the room it takes when coiled
    s.longest, s.rim_from = .55, C[9, 0]
    s.body(whole, (C[-1, 0] - .3, 0, -1.0), (spot(410, 0)[0] + .3, .95, 1.2), paint, m, step_=.05, tris=3400, rim=.045, rim_tris=1400, skin=rig.skin)
    s.longest = None
    ring_ = np.linspace(0, 2 * PI, 13)
    Q = [C[i] + np.outer(np.cos(ring_), (0, 0, R[i] + .045)) + np.outer(np.sin(ring_), (0, R[i] + .045, 0)) for i in np.r_[7, np.arange(10, K + 1)]]
    Q = np.stack(Q + [Q[-1] * .5 + C[-1] * .5 - (R[-1] * .8 + .03, 0, 0), np.repeat(C[-1:] - (R[-1] + .05, 0, 0), 13, 0)])
    Q[:, -1] = Q[:, 0]
    rig.grid(Q, Q[..., 0] * 0 + .5, Q[..., 0] * 0 + .5, 0, ink_box(1), flip=True)
    free = list(FIN)

    big = lambda P: [(*T.one(q[0] * 467 / 1100, q[1] * 467 / 1100)[:2], *q[2:]) for q in P]  # from pixels of the icon drawn 1100 wide
    lay = coiled(rig, coil, C, R, K, [f"Spine{i + 1}" for i in range(N)], share)

    def sail(name, box, shape, ribs, reach, feet, high, deg=7, points=84, thick=.15, late=0.0, guide=None, lean=0):
        close, place = lay(name + "Rib", reach, feet, high, lambda i: [(X, deg, 1, 0, late + .8 + .5 * i), (Z, deg * .9, 1, 0, late + .4 + .5 * i)], guide and [(*big([q])[0][:2], q[2]) for q in guide], lean)
        s.fin(name, box, big(shape), web([line(big(r), 4, closed=False) for r in ribs], ink, close), thick=thick, points=points, band=.075, place=place)
    def wing(name, box, a, up, shape, ribs, feet, high, size=1.0, deg=7, points=80, late=0.0, thick=.15, open_=0):
        """A webbed fin with a long foot, drawn on the straight body: x along it from the place a, z out from its surface, on the back (up 1) or
        the belly (-1). The foot bends with the body, and bones of its own along the foot open it like a fan where the body curls. open_: how many degrees further out it stands on the picture."""
        o = at(a)
        feet = np.array(feet)
        wide = (feet[1] - feet[0]) * .75 if len(feet) > 1 else 1
        for i, q in enumerate(feet):
            w = share(q)
            rig.bone(f"{name}{i + 1}", max(w, key=w.get), at(q), [(X, deg, 1, 0, late + .8 + .5 * i), (Z, deg * .8, 1, 0, late + .4 + .5 * i)], still=[0, open_ * up, 0])

        def far(q):
            return np.clip(q[..., 1] * up / high, 0, 1)

        def foot(q):  # it sweeps back, so each place belongs to a part of the foot further ahead
            x = o[0] + q[..., 0] + .55 * np.maximum(q[..., 1] * up, 0)
            return np.interp(-x, -C[:, 0], np.arange(K + 1) / K)

        def place(Q):
            P, W = [], []
            for q, a_, f in zip(Q, foot(Q), far(Q)):
                k = float(step(0, .7, f))
                g = ((a_ - feet) / wide) ** 2
                g = np.exp(g.min() - g)
                w = {n: v * (1 - k) for n, v in share(float(a_)).items()}
                w.update({f"{name}{i + 1}": k * float(v) for i, v in enumerate(g / g.sum()) if k * v / g.sum() > .02})
                all_ = sum(w.values())
                x = o[0] + q[0]
                b_ = float(np.interp(-x, -C[:, 0], np.arange(K + 1)))
                P.append((x, 0, float(np.interp(b_, range(K + 1), C[:, 2])) + up * (float(np.interp(b_, range(K + 1), R)) - .04) + q[1]))
                W.append({n: v / all_ for n, v in w.items()})
            return np.array(P), W
        put = lambda P: [(q[0] * size, q[1] * size * up, *q[2:]) for q in P]
        s.fin(name, box, put(shape), web([line(put(r), 4, closed=False) for r in ribs], ink, far), thick=thick, points=points, band=.075, place=place)
    # the mane: its foot runs down the whole neck, and it sweeps back to three hooks
    wing("Fin", free.pop(0), .27, 1, [(1.35, -.12), (1.05, .42), (.55, .95), (-.10, 1.36), (-.85, 1.62), (-1.75, 1.66), (-1.42, 1.38), (-1.36, 1.10), (-1.62, .96), (-2.30, .92), (-1.90, .72), (-1.76, .50), (-1.98, .34), (-2.55, .14), (-1.75, .02), (-1.15, -.14), (0, -.16)],
         [[(.95, .05), (.40, .70), (-.45, 1.22), (-1.60, 1.62)], [(.35, .02), (-.25, .52), (-1.10, .82), (-2.15, .91)], [(-.35, .0), (-.95, .22), (-1.65, .26), (-2.40, .15)]], (.265,), 1.35, size=1.04, open_=34)
    # the second sail, on the outer side of the next bend, with a small hook in front
    wing("FinB", free.pop(0), .56, -1, [(1.25, -.12), (1.08, .22), (.92, .62), (.72, .42), (.52, .48), (.10, .82), (-.50, 1.08), (-1.20, 1.14), (-.94, .90), (-.90, .70), (-1.12, .60), (-1.66, .56), (-1.34, .38), (-1.28, .20), (-1.70, .06), (-1.05, -.12), (0, -.16)],
         [[(.60, .02), (.20, .45), (-.35, .80), (-1.10, 1.10)], [(.10, .0), (-.35, .32), (-.90, .50), (-1.55, .55)], [(-.50, .0), (-.95, .10), (-1.50, .06)]], (.53,), .95, late=.9, size=.90, open_=20)
    # the tail: a low sail with hooks before its end, and a long lobe with a fork at the very end that keeps its shape when the body lies straight
    c = free.pop(0)
    c, d = (c[0], c[1], 128, 256), (c[0] + 128, c[1], 128, 256)
    wing("TailTop", c, .815, 1, [(.95, -.10), (.70, .34), (.25, .70), (-.30, .92), (-.95, .94), (-.68, .74), (-.66, .56), (-.86, .46), (-1.30, .40), (-1.00, .22), (-.90, .0), (-.60, -.10), (0, -.14)],
         [[(.45, .04), (.10, .42), (-.35, .72), (-.86, .91)], [(-.05, .02), (-.45, .28), (-.80, .36), (-1.20, .39)]], (.83,), .8, deg=6, late=1.5, points=60, open_=-6)
    sail("Tail", d, [(290, 1000), (330, 1060), (376, 1108), (440, 1142), (510, 1158), (580, 1160), (640, 1178), (705, 1222), (690, 1150), (660, 1090), (628, 1050), (646, 1010), (690, 962), (610, 972), (540, 1000), (470, 1010), (415, 1012), (365, 1000), (330, 970)],
         [[(400, 1060), (490, 1092), (590, 1118), (690, 1200)], [(420, 1040), (510, 1040), (600, 1010), (672, 972)]], (.90, .96), (.955,), .55, deg=11, late=2.0, thick=.15, points=60)
    # a slim gold leaf lies along its back
    x, y, w, h = free.pop(0)
    quarter = [(x + i * w // 2, y + j * h // 2, w // 2, h // 2) for i in (0, 1) for j in (0, 1)]
    s.sheet.paint(0, quarter[0], lambda u, v: mix(fade(1 - v, [(0, "c86f16"), (.35, "f0a32c"), (.62, "ffd257"), (1, "fff2ac")]), hexc("fff8d0"), stroke(np.stack([u, v], -1) * 100, [(15, 26), (50, 16), (85, 24)], [.5, 4, .5]) * .8))
    A_ = np.linspace(.585, .775, 15)
    t = (A_ - A_[0]) / (A_[-1] - A_[0])
    r_ = np.interp(t, [0, .12, .35, .6, .85, 1], [.012, .09, .15, .14, .075, .008])
    th = np.linspace(0, 2 * PI, 11)
    ridge = np.array([at(q) + np.array((0, 0, where(q) + .05 + .20 * max(u - .62, 0) ** 1.4 * 2.6)) for q, u in zip(A_, t)])
    for grow_, dark in ((0, False), (.042, True)):
        P = ridge[:, None] + np.sin(th)[None, :, None] * np.array((0, 1, 0)) * (r_[:, None, None] * 1.05 + grow_) + np.cos(th)[None, :, None] * np.array((0, 0, 1)) * (r_[:, None, None] * .95 + grow_)
        P[0], P[-1] = P[0].mean(0) + (grow_ * 1.6, 0, 0), P[-1].mean(0) - (grow_ * 1.6, 0, 0)
        P[:, -1] = P[:, 0]
        u, v = np.repeat(t[:, None], 11, 1), np.repeat((1 - np.abs(1 - th / PI))[None], 15, 0)
        rig.grid(P, u * 0 + .5 if dark else u, v * 0 + .5 if dark else v, 0, ink_box(1) if dark else quarter[0], flip=dark, weigh=lambda i, j, p: share(float(A_[i])))
    keep, rig.skin = rig.skin, lambda p: {"Body": 1.0}
    # long horns, and a webbed ear that hangs from each. Both lean out by the same angle, so the ear stays on its horn
    slope, x0 = .36, spot(322, 0)[0]
    side_ = lambda x: .30 + slope * (x0 - x)
    H_ = [(q[0], side_(q[0]) * .92 + .02, q[1]) for q in big([(790, 290), (690, 212), (592, 142), (490, 92), (385, 64), (295, 62), (228, 108)])]
    horn = lambda u, v: mix(mix(fade(u, [(0, "2a9ea2"), (.3, "3ccfd2"), (.6, "2c98a0"), (.8, "2a6468"), (1, "4a3a20")]), hexc("b4f8f0"), (1 - step(.08, .2, np.abs(v - .22))) * step(.75, .5, u) * .7), hexc("f2b440"), step(.60, .72, v) * step(.95, .7, u))
    stalk(s, "Horn", H_, [.20, .185, .16, .13, .10, .07, .02], quarter[1], horn, lambda e: lambda j: [(Y, 1.5, 1, 0, 1 + .5 * j)], n=2, rings=18, sides=8, rim=.04, both=True)
    f_ = math.hypot(1, slope)
    o = big([(690, 270)])[0]

    def flat_(P):  # the picture's places on the leaning ear
        return [((q[0] - o[0]) * f_, q[1] - o[1], *q[2:]) for q in big(P)]

    def ear(name, box, shape, ribs, high, points, cols, dy=0.0, tip=(410, 270), deg=6):
        s.fin(name, box, flat_(shape), web([flat_(q) for q in ribs], ink, lambda q: np.clip(np.hypot(q[..., 0] + .0, q[..., 1]) / high, 0, 1), cols=cols), (o[0], side_(o[0]) + dy, o[1]), u=(1, -slope, 0), v=(0, .06, 1), root=(0, 0), thick=.15, points=points, both=True, count=2, tip=flat_([tip])[0][:2], band=.06,
              swing=lambda e: lambda i: [((0, 0, e), deg, 1, 0, .9 * i), ((-e, 0, 0), deg * .7, 1, 0, 1.2 + .9 * i)])
    ear("Side", free.pop(0), [(745, 260), (640, 178), (520, 112), (534, 172), (505, 215), (450, 222), (385, 196, 1), (424, 262), (492, 312), (512, 345), (490, 366), (440, 370, 1), (500, 402), (585, 400), (660, 366), (735, 340)],
        [[(700, 270), (610, 205), (545, 150)], [(690, 300), (600, 285), (500, 255), (410, 210)], [(690, 330), (610, 332), (540, 355), (462, 372)]], 1.45, 62, ("3cbcb4", "b4ecd0", "fdf0c8", "ffe6a4"))
    ear("Back", quarter[2], [(560, 200), (470, 168), (400, 160), (332, 170, 1), (392, 200), (440, 236), (540, 270)], [[(540, 215), (450, 196), (360, 178)]], 1.9, 26, ("1f8f94", "2ba6a8", "38b8b4", "4cc4bc"), dy=-.06, tip=(340, 172), deg=5)
    # small webbed spikes between horn and brow
    x, y, w, h = quarter[3]
    e_ = on_skin(whole, brow[0] - .06, 14, skull[2])
    s.fin("FinC", (x, y, w, h // 2), [(.42, -.12), (.26, .10), (.02, .30), (-.36, .52, 1), (-.26, .28), (-.34, .20), (-.66, .24, 1), (-.48, .02), (-.44, -.14)], web([[(.16, -.04), (-.06, .22), (-.30, .46)], [(-.10, -.04), (-.34, .10), (-.58, .21)]], ink, lambda q: np.clip(np.hypot(q[..., 0] - .2, q[..., 1]) / .8, 0, 1), cols=("3cbcb4", "d4f0cc", "fbe8a8", "f8d070")),
          tuple(e_ - (0, 0, .04)), u=(1, 0, .02), v=(0, .20, .98), root=(0, -.06), thick=.12, points=30, both=True, count=1, tip=(-.5, .35), band=.05, swing=lambda e: lambda i: [((e, 0, 0), 3, 1, 0, 1)])
    s.fin("Beard", (x, y + h // 2, w, h // 2), [(.16, .06), (-.06, .02), (-.34, -.20, 1), (-.02, -.18), (.14, -.10)], plain(ink, ["8ee0c8", "c8f4de"], "f4fff0"), (spot(300, 0)[0], .30, spot(0, 192)[2] + .04), u=(.96, -.2, 0), v=(0, -.25, .97), root=(0, 0), thick=.12, points=16, both=True, count=1, tip=(-.3, -.18), band=.05, swing=lambda e: lambda i: [((e, 0, 0), 5, 1, 0, 1)])
    rig.skin = keep
    x, _, z = spot(340, 142)
    s.eyes(x, z, .275, look=(.42, 1, .06), turn=.38)
    return s.done()


def fan(a, b, n):
    """n rays spread evenly between the lines a and b, which have as many points as each other."""
    a, b = np.array(a, float), np.array(b, float)
    return [a + (b - a) * k for k in np.linspace(0, 1, n)]


def silk(ribs, ink, far, streaks=(), k=1.0, gold_=(.30, 1.0), hem_=1.0):
    """The paint of a flowing silk fin: dark crimson at the body, then red and orange, yellow at the tips, with gold ribs and a gold hem.
    ribs, streaks: lines in fin space, from the body out: thick gold ones and thin light red ones. far(q): how far out a place is, 0 to 1."""
    def fn(q, d, a):
        e = far(q)
        c = fade(e, [(0, "4e0318"), (.20, "7c0322"), (.42, "a80626"), (.62, "d8182a"), (.79, "f25a20"), (.92, "ffb834"), (1, "ffde58")])
        q = q * 100
        for t in streaks:
            t = np.array(t, float) * 100
            n = np.linspace(0, 1, len(t))
            c = mix(c, hexc("f8323a"), stroke(q, t, (.4 + 5.2 * np.sin(n * PI)) * k, 3.5) * .45)
        for t in ribs:
            t = np.array(t, float) * 100
            w = np.gradient(t, axis=0)[:, ::-1] * (-1, 1)
            w /= np.linalg.norm(w, axis=1, keepdims=True)
            n = np.linspace(0, 1, len(t))
            c = mix(c, hexc("5a0218"), stroke(q, t + w * 6.5 * k, (6 - 4.5 * n) * k, 5) * .6)
            c = mix(c, fade(e, [(0, "c24a14"), (.3, "f08a1c"), (.6, "ffbe34"), (1, "fff09a")]), stroke(q, t, (2.9 - 1.7 * n) * k))
        hem = step(.122 * hem_, .100 * hem_, d) * step(.04, gold_[0], e)
        c = mix(c, fade(e, [(0, "c24a14"), (.35, "f39a1e"), (.7, "ffc93c"), (1, "fff08e")]), hem)
        return mix(c, fade(e, [(.1, ink), (.9, "8c2c0c")]), 1 - step(.042, .054, d))
    return fn


def dragon_arowana():
    # The dragon fish: a long, flat body with a straight back and a mouth that opens upwards. On its picture the tail curls down and under.
    ink = "480616"
    s = Sculpt(.62, 3.2, ink, glide=.35, blink=3.5, bob=.10, mouth=(.74, .3, 1.4))
    rig = s.rig
    x0, x1 = -3.45, 2.90
    top = [(x0, .15), (-2.9, .24), (-2.0, .44), (-1.0, .61), (0, .68), (.9, .68), (1.7, .66), (2.3, .64), (2.7, .65), (x1, .68)]
    low = [(x0, -.15), (-2.9, -.25), (-2.0, -.50), (-1.0, -.75), (0, -.86), (.8, -.86), (1.5, -.74), (2.1, -.46), (2.6, -.15), (x1, .03)]
    wide = [(x0, .07), (-2.9, .12), (-2.0, .25), (-1.0, .38), (0, .45), (.8, .49), (1.5, .52), (2.1, .47), (2.6, .37), (x1, .32)]
    up, down, side_ = held(top), held(low), held(wide)

    def whole(p):
        d = loft(p, x0, x1, top, low, wide, 2.35, (.05, .22), (.02, .15))
        return blend(d, ball(p, (1.75, .20, -.06), (.52, .36, .46)), .12)  # full cheeks
    s.whole = whole
    marks = [.35, -.15, -.65, -1.15, -1.65, -2.15, -2.65, -3.1]
    n = len(marks)
    rig.spine(marks, [13 * (.25 + .75 * i / (n - 1)) for i in range(n)], .36, head=5, roll=3)
    curl = [5, 10, 15, 19, 20, 19, 16, 10]  # the bend of its picture, in degrees
    for b, g in zip(rig.bones[1:], curl):
        b["still"] = [0, -g, 0]
    m = Mouth(s, "side", [(2.38, .13, 1), (2.50, .26), (2.68, .35), (3.4, .42, 1), (3.4, .16, 1), (2.72, .08), (2.52, .06)], depth=.24, lip=.028, wide=.10, smile=.03, half=.50, gum=.05, meet=.55,
              seam=(.0, .13), tongue=((2.56, 0, .10), (.20, .18, .07)), reach=.34)
    m.steep, m.half_way = .88, (.3, .5, .7, .85, .95)
    cheek = (1.66, -.17, .20)

    def paint(p, _):
        x, z = p[..., 0], p[..., 2]
        t, b = up(x), down(x)
        v = np.clip((z - b) / np.maximum(t - b, .05), 0, 1)
        c = fade(v, [(0, "fbc65c"), (.14, "fbb040"), (.30, "f4702c"), (.48, "d81c2c"), (.68, "a80830"), (.88, "98062e"), (.96, "a60a3a"), (1, "c42056")])
        # rows of big scales that follow the body, each with a gold edge
        q = np.stack([x * 100, (.5 - v) * 150], -1)
        ring, deep, who = scales(q, 92, 0, .078)
        on = step(1.30, 1.18, x + .22 * np.abs(z + .05) ** 1.5) * step(-3.4, -3.1, x)
        c = mix(c, fade(v, [(0, "f08a2c"), (.3, "c81c24"), (.6, "5a0018"), (1, "6e0226")]), step(.30, .85, deep) * on * .88)
        c = mix(c, fade(v, [(0, "ffdc78"), (.3, "ff7a34"), (.6, "e01c38"), (1, "cc1a48")]), step(.42, .20, deep) * on * .45)
        c = mix(c, fade(v, [(0, "ffe88c"), (.35, "ffc93c"), (.65, "f79a26"), (.9, "f9a45c"), (1, "f9a070")]), ring * on)
        # the face: crimson over the eye, warm gold under it
        h = step(1.28, 1.36, x + .20 * np.abs(z + .05) ** 1.5)
        line_ = z - np.interp(x, [1.2, 1.7, 2.1, 2.4, 2.9], [-.02, .04, .14, .22, .30])
        face = fade(line_, [(-.55, "f3a052"), (-.25, "fbc868"), (-.05, "ffd070"), (.10, "fb7a34"), (.24, "e41c38"), (.40, "a80832")])
        face = mix(face, fade(v, [(.84, "98062e"), (1, "b81446")]), step(.80, .95, v) * .85)
        c = mix(c, face, h)
        # two gold gill plates, one in front of the other
        a = np.stack([x, z], -1) * 100
        for at, col in ((118, 0), (142, 1)):
            moon = region(a, [(at + 22, 34, 1), (at + 1, 24), (at - 13, 2), (at - 15, -20), (at - 5, -44), (at + 20, -62), (at + 46, -66, 1), (at + 26, -50), (at + 11, -30), (at + 8, -8), (at + 12, 14)], 1.0)
            edge = region(a, [(at + 25, 38, 1), (at - 1, 27), (at - 17, 3), (at - 19, -21), (at - 9, -47), (at + 18, -67), (at + 52, -70, 1), (at + 28, -47), (at + 14, -29), (at + 11, -8), (at + 15, 14)], 1.0)
            c = mix(c, hexc("6a0a1c"), edge * .95)
            g = np.hypot(x * 100 - at - 34, (z * 100 + 14) * .8)
            c = mix(c, fade(g, [(18, "ffe070"), (26, "fbb41c"), (38, "f59a12"), (46, "ffd65c"), (50, "fff0a0")]), moon)
        c = blush(c, p, (cheek[0], s.skin_y(*cheek[:2]), cheek[1]), cheek[2], "ff7cab")
        c = mix(c, hexc("fff0f6"), dots(p, [(2.28, s.skin_y(2.28, .50), .50, .035), (2.18, s.skin_y(2.18, .52), .52, .02)], .012) * .8)
        # thick gold lips: a dark line round them and a light one along their middle
        d = m.flat(p)
        near = step(2.28, 2.36, x)
        c = mix(c, hexc("b8420e"), (1 - step(.010, .026, np.abs(d - .135))) * near * .8)
        c = m.paint(c, p, whole, ink, lips="ffbe34", lipw=.128, edge=.024, inside="6c0a24", tongue="e8364c")
        return mix(c, hexc("fff0a0"), (1 - step(.006, .030, np.abs(d - .070))) * near * .85)
    s.longest = .36
    thin = s.lips
    s.lips = lambda mouth, skin: thin(mouth, skin, wide=.05)
    s.body(whole, (x0 - .15, 0, -1.05), (x1 + .15, .75, .85), paint, m, step_=.032, tris=3900, rim=.042, rim_tris=1500, skin=rig.skin)
    # no outline that stands out from the snout like a thorn at any opening of the mouth
    P = np.array(rig.v, float)
    way = np.zeros(P.shape)
    for i, w in enumerate(rig.w):
        for (e, sign), b in m.bones.items():
            way[i, e] += sign * m.far * w.get(b, 0)
    off = np.max([whole(fold(P + t * way)) for t in np.linspace(0, 1, 9)], 0) > .042 + .022
    last = len(rig.f) - 44  # the lip line itself comes last and stays
    keep = [not (i < last and len(set(t)) == 1 and P[list(f), 2].min() > .15 and P[list(f), 0].min() > 2.3 and (off[list(f)].any() or (P[list(f), 0].min() > 2.75 and P[list(f), 2].min() < .46))) for i, (f, t) in enumerate(zip(rig.f, rig.t))]
    rig.f, rig.t = [f for f, k in zip(rig.f, keep) if k], [t for t, k in zip(rig.t, keep) if k]
    s.longest = None
    free = list(FIN)
    X_, Y_, W_, H_ = free.pop(0)
    small = [(X_, Y_, W_ // 2, H_), (X_ + W_ // 2, Y_, W_ // 2, H_ // 2), (X_ + W_ // 2, Y_ + H_ // 2, W_ // 2, H_ // 2)]

    def sail(name, box, foot, side, shape, ribs, streaks, high, sweep, tris=70, deg=8, late=0.0, open_=(0, 0), thick=.15, k=1.0, tall=1.3, rear=None, band=.075):
        """A long fin on the back (side 1) or the belly (-1), drawn on the straight body: x along it, z out from it. Its foot bends with the
        body, and two bones let the rest trail behind. foot: (x of the bones). sweep: how far it leans back, for a stud out.
        open_: how many degrees each bone stands further out on the picture."""
        edge_ = up if side > 0 else down
        grow = lambda a: a * 1.17 if a < 0 else a
        put = lambda P: [(grow(q[0]), q[1] * side * tall, *q[2:]) for q in P]
        foot, high = grow(foot), high * tall
        far = lambda q: np.clip(q[..., 1] * side / high, 0, 1)
        feet = (foot,) if rear is None else (foot, rear)
        for f_, tag in zip(feet, ("", "R")):
            w, z0 = rig.skin((f_, 0, 0)), float(edge_(f_))
            for i in (0, 1):
                rig.bone(f"{name}{tag}{i + 1}", f"{name}{tag}1" if i else max(w, key=w.get), (f_ - i * sweep * high * .45, 0, z0 + side * i * high * .45), [(X, deg * (1 + .5 * i), 1, 0, late + .7 + .8 * i + .4 * bool(tag)), (Z, deg * (1 + .3 * i), 1, 0, late + .3 + .8 * i + .4 * bool(tag))], still=[0, side * open_[i] * (-1 if tag else 1), 0])

        def place(Q):
            P, W = [], []
            for q in Q:
                out = max(q[1] * side, 0)
                e, xf = out / high, q[0] + sweep * out
                # out from the body a place hangs on the bones of the fin, near it on the spine under its foot
                a, b = float(step(0, .55, e)), float(step(.40, 1.0, e))
                w = {n_: v * (1 - a) for n_, v in rig.skin((xf, 0, 0)).items()}
                back = 0 if rear is None else float(step(foot + .15 * (rear - foot), rear, xf))
                for tag, h in (("", 1 - back), ("R", back)):
                    if h > 0:
                        w[f"{name}{tag}1"], w[f"{name}{tag}2"] = a * (1 - b) * h, a * b * h
                P.append((q[0], 0, float(edge_(np.clip(xf, x0 + .05, x1))) + q[1] - side * .02))
                W.append({n_: v for n_, v in w.items() if v > 1e-4})
            return np.array(P), W
        lines = lambda L: [line(put(r), 5, closed=False) for r in L]
        s.fin(name, box, put(shape), silk(lines(ribs), ink, lambda q: np.clip(np.hypot(far(q) * .75, np.clip((foot + .5 - q[..., 0]) / 4.1, 0, 1)), 0, 1), lines(streaks), k, hem_=min(k * 1.05, 1)), thick=thick, points=tris, band=band, place=place)
    a, b, c = free.pop(0), free.pop(0), free.pop(0)
    big, low_ = (*a[:2], a[2] * 2, a[3]), [(c[0], c[1] + i * c[3] // 2, c[2], c[3] // 2) for i in (0, 1)]
    if b[1] != a[1]:
        a, b, c = b, c, a
        big, low_ = (*a[:2], a[2] * 2, a[3]), [(c[0], c[1] + i * c[3] // 2, c[2], c[3] // 2) for i in (0, 1)]
    # the small lobe in front, the great sail with its two hooks, and a third one that runs down to the tail
    sail("FinB", small[0], 1.0, 1, [(1.28, -.10), (1.24, .16), (1.06, .44), (.74, .68), (.22, .80, 1), (.50, .56), (.68, .30), (.80, .06), (.82, -.10)],
         [[(1.16, .0), (1.08, .26), (.84, .52), (.44, .71)]], fan([(1.08, .0), (.98, .26), (.76, .50), (.44, .69)], [(.92, .0), (.84, .22), (.70, .42), (.48, .62)], 2), .8, .9, 40, open_=(0, 0), k=.6)
    one = [(.46, .0), (.40, .28), (.14, .56), (-.28, .76), (-.84, .86), (-1.55, .77)], [(-.14, .0), (-.20, .20), (-.34, .38), (-.52, .50), (-.72, .60), (-1.0, .70)]
    two = [(-.24, .0), (-.44, .24), (-.80, .42), (-1.32, .50), (-1.90, .49), (-2.70, .36)], [(-1.10, .0), (-1.28, .10), (-1.52, .20), (-1.80, .28), (-2.12, .34), (-2.50, .38)]
    sail("Fin", big, .1, 1, [(.72, -.10), (.64, .28), (.38, .63), (-.06, .90), (-.62, 1.03), (-1.20, .98), (-1.80, .72, 1), (-1.38, .80), (-1.02, .75), (-.80, .62, 1), (-1.32, .69), (-1.90, .67), (-2.45, .54), (-2.95, .28, 1), (-2.50, .33), (-2.10, .27), (-1.70, .13), (-1.35, -.10), (-.3, -.12)],
         fan(*one, 3) + fan(*two, 3), fan(*one, 8)[1::2] + fan(*two, 8)[1::2], 1.05, 1.0, 120, late=.3, k=.62, rear=-1.35, band=.13)
    sail("FinC", low_[0], -1.85, 1, [(-1.35, -.10), (-1.62, .08), (-2.0, .22), (-2.5, .33), (-3.1, .36), (-3.80, .24, 1), (-3.25, .22), (-2.86, .12, 1), (-3.30, .06), (-3.70, -.06, 1), (-3.05, -.05), (-2.62, -.06), (-2.45, -.09), (-2.0, -.10)],
         [[(-1.75, .0), (-2.15, .14), (-2.7, .27), (-3.5, .26)], [(-2.3, .0), (-2.55, .05), (-2.95, .07), (-3.5, .0)]], [[(-1.95, .0), (-2.3, .12), (-2.75, .20), (-3.2, .27)], [(-2.1, .0), (-2.35, .07), (-2.65, .12), (-2.8, .13)]], .36, 1.0, 56, late=.8, k=.6)
    sail("Belly", low_[1], -1.7, -1, [(-1.05, -.10), (-1.22, .22), (-1.52, .50), (-2.0, .70), (-2.7, .74, 1), (-2.35, .58), (-2.12, .40, 1), (-2.50, .45), (-2.92, .38, 1), (-2.52, .26), (-2.32, .08), (-2.15, -.07), (-1.7, -.10)],
         [[(-1.30, .0), (-1.52, .34), (-1.95, .56), (-2.5, .69)], [(-1.85, .0), (-2.05, .20), (-2.40, .33), (-2.75, .37)]], fan([(-1.45, .0), (-1.65, .32), (-2.0, .50), (-2.35, .62)], [(-1.75, .0), (-1.88, .20), (-2.02, .32), (-2.15, .41)], 3), .75, 1.0, 72, late=.6, k=.62)

    # the tail: three long flames
    tail = [(.22, .11), (-.22, .21), (-.72, .45), (-1.42, .66), (-2.30, .74, 1), (-1.92, .48), (-1.52, .27, 1), (-2.0, .12), (-2.42, -.10), (-2.85, -.12), (-3.40, .22, 1), (-3.16, -.32), (-2.74, -.62), (-2.18, -.74, 1), (-2.82, -.76, 1), (-2.16, -1.0), (-1.46, -.84), (-.82, -.46), (-.25, -.18), (.22, -.11)]
    lay = lambda L: [line(r, 5, closed=False) for r in L]
    gold_1, gold_2, gold_3 = [(-.05, .04), (-.6, .22), (-1.2, .43), (-2.05, .66)], [(-.05, .0), (-.9, -.04), (-1.9, -.26), (-3.1, -.06)], [(-.05, -.04), (-.7, -.30), (-1.4, -.66), (-2.5, -.80)]
    s.fin("Tail", free.pop(0), tail, silk(lay([gold_1, gold_2, gold_3, [(-.5, .05), (-1.0, .16), (-1.45, .20), (-2.0, .06)]]), ink, lambda q: np.clip(np.hypot(q[..., 0], q[..., 1]) / 2.85, 0, 1),
          lay(fan(gold_1, gold_2, 5)[1:4:2] + fan(gold_2, gold_3, 6)[1:5] + [[(-.4, .20), (-1.0, .44), (-1.5, .55), (-1.95, .60)], [(-1.4, -.36), (-2.0, -.50), (-2.5, -.45), (-2.95, -.25)]]), k=.8), (x0 + .02, 0, 0), root=(.1, 0), thick=.14, points=128, count=4, tip=(-2.9, -.05), band=.06,
          swing=lambda e: lambda i: [ripple(4, 30, .75, 2.6, .8)(i), ripple(4, 8, .8, 3.4, .9, Y)(i)])
    for b in rig.bones:
        if b["name"].startswith("Tail"):
            b["still"] = [0, -12, 0]

    # long breast fins, and a small pair under the belly
    O = (297, 256)
    leaf = [((a - O[0]) / 90, -(b - O[1]) / 90, *r) for a, b, *r in [(304, 256), (262, 252), (222, 262), (186, 284), (158, 314), (134, 335), (112, 345), (142, 347), (176, 332), (216, 324), (252, 309), (280, 288), (302, 266)]]
    own = lambda P: [((a - O[0]) / 90, -(b - O[1]) / 90) for a, b in P]
    x, z = 1.22, -.42
    s.fin("Side", free.pop(0), leaf, silk(lay([own([(288, 264), (240, 282), (190, 306), (130, 342)])]), ink, lambda q: np.clip(.12 + np.hypot(q[..., 0], q[..., 1]) / 2.4, 0, 1), lay([own([(280, 262), (230, 272), (185, 296)]), own([(285, 270), (238, 288), (190, 312), (150, 334)]), own([(285, 276), (240, 298), (190, 320)])]), k=.7), (x, s.skin_y(x, z) - .04, z),
          u=(.86, -.50, .0), v=(.05, -.30, .95), root=(0, 0), thick=.10, points=46, both=True, count=3, tip=leaf[6][:2], band=.05, bend=lambda q: .30 * (q @ (-.45, .89)) ** 2 - .05 * np.hypot(q[..., 0], q[..., 1]) ** 2, swing=lambda e: lambda i: [((0, 0, e), 13 * (.7 if i else 1), 1, 0, .8 * i, 5 * (not i)), ((-e, 0, 0), 9, 1, 0, 1.2 + .8 * i)])
    leaf2 = [(.18, .10), (.14, -.22), (.0, -.50), (-.26, -.76), (-.62, -.94, 1), (-.60, -.64), (-.50, -.34), (-.32, -.06), (-.16, .12)]
    x, z = -.45, -.60
    s.fin("Pelvic", small[1], leaf2, silk(lay([[(-.04, .02), (-.18, -.30), (-.48, -.76)]]), ink, lambda q: np.clip(.1 + np.hypot(q[..., 0], q[..., 1]) / 1.1, 0, 1), k=.5, hem_=.55), (x, s.skin_y(x, z) - .05, z),
          u=(1, 0, 0), v=(0, -.34, 1), root=(0, 0), thick=.09, points=24, both=True, count=2, tip=(-.62, -.92), band=.05, swing=lambda e: lambda i: [((0, e, 0), 8, 1, 0, 1.6 + .7 * i), ((e, 0, 0), 7, 1, 0, 2 + .7 * i)])
    rig.extra = {"pose": [[-3.0, -.8, -3.4], [3.6, .8, 1.9]]}  # the room it takes when curled
    return barbels(s, m, ink)


def barbels(s, m, ink):
    """The two golden barbels of the arowana, from the tip of the lower lip. They follow the jaw as the mouth shuts."""
    x, y, w, h = FIN[0]
    xs = np.linspace(2.2, 3.4, 600)
    foot = np.array((float(xs[s.whole(np.stack([xs, xs * 0 + .14, xs * 0 + .06], -1)) < 0].max()), .14, .06))
    box = (x + w // 2, y + h // 2, w // 2, h // 2)
    gold = lambda u, v: mix(mix(fade(u, [(0, "e8901c"), (.3, "ffc23a"), (.75, "ffd85c"), (1, "fff0a0")]), hexc("fff6c0"), step(.30, .12, v) * .8), hexc("a8480c"), step(.62, .95, v) * .75)
    path = [foot + q for q in ((-.12, -.03, -.03), (.08, .02, .02), (.30, .10, .045), (.52, .20, -.03), (.68, .30, -.20), (.74, .38, -.42), (.69, .44, -.63), (.54, .47, -.78), (.35, .47, -.82), (.20, .45, -.77))]
    move = m.moves(np.array([foot]), s.whole)[0]
    s.rig.bone("Lip", "Body", foot * (1, 0, 1), shut=[float(move[0]), 0, float(move[2])])
    skin, s.rig.skin = s.rig.skin, lambda p: {"Lip": 1.0}  # all of a barbel hangs on the lip
    stalk(s, "Barbel", path, [.046, .046, .043, .040, .037, .033, .028, .022, .015, .007], box, gold, lambda e: lambda j: [ripple(4, 7, .7, 1.4, .4)(j)], n=4, rings=26, sides=6, rim=.020, both=True)
    s.rig.skin = skin
    s.eyes(1.98, .17, .285, look=(.40, 1, .10), turn=.38)

    def brown(u, v):
        a, b = u * 2 - 1, 1 - v * 2
        r = np.hypot(a, b)
        c = fade(r, [(0, "24060c"), (.45, "2c080e"), (1, "2a060c")])
        return mix(c, mix(hexc("7c1c10"), hexc("c4501c"), step(-.35, -.75, b)), step(.42, .62, r) * step(.92, .80, r) * step(.25, -.45, b))
    s.sheet.paint(0, COMMON["eye"], brown)
    return s.done()


def leafy_seadragon():
    ink, px, cx, cz = "4a2a10", 170, 330, 430
    s = Sculpt(.55, 1.0, ink, glide=.25, bob=.13, blink=3.5)
    rig = s.rig
    at = lambda x, z, y=0.0: (float((x - cx) / px), y, float((cz - z) / px))  # from the pixels of the icon, drawn 980 high
    path = [(455, 232, 40), (428, 266, 32), (432, 312, 35), (468, 362, 47), (500, 412, 55), (503, 462, 54), (474, 506, 45), (424, 532, 36), (366, 553, 30), (314, 588, 25), (285, 634, 21), (283, 678, 17), (304, 710, 14), (330, 716, 10)]
    K = 64
    C, R = smooth_tube([at(x, z) for x, z, _ in path], [r / px for *_, r in path], K)
    skull, long = at(494, 222), np.linalg.norm(np.diff(C, axis=0), axis=1).sum()
    rig.bones[0]["pivot"] = list(at(490, 440))
    rig.bones[0]["swing"] = [[[0, 1, 0], 4, 0, .8, 0, 0], [[1, 0, 0], 4, 0, .62, 1, 0], [[0, 0, 1], 4, 0, .5, .4, 0]]
    rig.bone("Head", "Body", at(434, 300), [(Y, 4, 0, .8, 1.4), (Z, 4, 0, .62, 1.2)])
    rig.bone("TailA", "Body", at(440, 526), [(Y, 5, 0, .8, 1.0), (Z, 6, 0, .7, .8), (Z, 2, 1, 0, .6)])
    rig.bone("TailB", "TailA", at(330, 575), [(Y, 6, 0, .8, 1.9), (Z, 7, 0, .7, 1.7), (Z, 3, 1, 0, 1.4)])
    rig.bone("TailC", "TailB", at(284, 650), [(Y, 7, 0, .8, 2.8), (Z, 7, 0, .7, 2.6), (Z, 3, 1, 0, 2.2)])

    def skin(p):
        p = np.array(p, float)
        if p[0] > at(520, 0)[0] and p[2] > at(0, 300)[2]:
            return {"Head": 1.0}
        a = float(along(p[None], C, R)[1][0])
        h, *t = float(step(.22, .08, a)), *(float(step(u, v, a)) for u, v in ((.50, .64), (.66, .78), (.80, .92)))
        return {n: w for n, w in {"Head": h, "Body": 1 - h - t[0], "TailA": t[0] - t[1], "TailB": t[1] - t[2], "TailC": t[2]}.items() if w > .003}
    rig.skin = skin
    tube = [at(x, z) for x, z in ((520, 226), (560, 229), (620, 231), (676, 234), (702, 236))]
    hole = lambda p: rod(p, [at(706, 236), at(740, 238)], [.055, .11])

    def whole(p):
        q = p * (1, 1.08, 1)
        d = blend(rod(q, C, R), ball(q, skull, (.40, .38, .385)), .10)
        d = blend(d, rod(q, tube, [.24, .135, .088, .092, .10]), .10)
        d = blend(d, rod(q, [at(698, 236), at(706, 236)], [.135, .135]), .03)  # the lip round its small mouth
        return cut(d, hole(p), .02)

    def side(p):
        """Along the body 0 to 1, and round it: 1 on the belly, -1 on the back."""
        _, a = along(p, C, R)
        T_ = np.gradient(C, axis=0)
        T_ /= np.linalg.norm(T_, axis=1, keepdims=True)
        o, t = (np.stack([np.interp(a * K, range(K + 1), Q[:, j]) for j in range(3)], -1) for Q in (C, T_))
        front = np.stack([-t[..., 2], 0 * a, t[..., 0]], -1)
        return a, ((p - o) * front).sum(-1) / np.interp(a * K, range(K + 1), R)

    def paint(p, n):
        a, g = side(p)
        c = fade(g, [(-1, "2f9a34"), (-.4, "3fae38"), (.1, "7cc83c"), (.3, "a4d63e")])
        ring = np.abs((a * long / .245) % 1 - .5) * 2
        c = mix(c, hexc("1d7c36"), step(.84, .97, ring) * step(.14, .2, a) * .55)
        c = mix(c, hexc("b8e85a"), (1 - step(.0, .16, np.abs(g + .52))) * step(.75, .3, ring) * step(.14, .2, a) * .45)
        low = fade(g, [(0, "f09c18"), (.35, "fdb928"), (.75, "ffd24e"), (1, "ffe07a")])
        low = mix(low, hexc("e08a14"), step(.80, .96, ring) * .85)
        low = mix(low, hexc("fff4bc"), (1 - step(.05, .3, np.abs(ring - .35))) * step(.3, .6, g) * .35)
        edge = .02
        on = step(.10, .17, a)
        c = mix(c, hexc("3a8a24"), (1 - step(.03, .10, np.abs(g - edge))) * on * .8)
        c = mix(c, low, step(-.03, .03, g - edge) * on)
        # the head is smooth: green on top, lime below, and the tube turns gold at its lip
        x, z = p[..., 0], p[..., 2]
        h = fade(z - (.0 - .02 * x), [(skull[2] - .40, "e6dc4c"), (skull[2] - .22, "b6d83e"), (skull[2] - .02, "84c83a"), (skull[2] + .2, "4fb23c"), (skull[2] + .4, "2f9a3a")])
        h = mix(h, hexc("b8d83e"), step(at(545, 0)[0], at(640, 0)[0], x) * .6)
        h = mix(h, hexc("e8f48c"), dots(p, [(*at(470, 178, .16), .055), (*at(492, 168, .15), .03)], .02) * .7)
        c = mix(c, h, np.maximum(step(.17, .10, a), step(at(512, 0)[0], at(524, 0)[0], x) * step(at(0, 312)[2], at(0, 296)[2], z)))
        c = mix(c, fade(z - at(0, 236)[2], [(-.13, "e09a18"), (.13, "ffd84a")]), step(at(688, 0)[0], at(692, 0)[0], x))
        c = mix(c, hexc("5a2a0c"), (1 - step(.0, .03, hole(p))) * step(at(690, 0)[0], at(696, 0)[0], x))
        x, _, z = at(479, 252)
        return blush(c, p, (x, s.skin_y(x, z), z), .115, "ff86a4")
    s.body(whole, (at(250, 0)[0], 0, at(0, 740)[2]), (at(728, 0)[0], .55, at(0, 138)[2]), paint, None, step_=.024, tris=4000, rim=.034, rim_tris=2100, skin=skin)

    free = list(FIN)
    x, y, w, h = free.pop()
    small = [(x + i * 128, y + j * 128, 128, 128) for i in (0, 1) for j in (0, 1)]
    x, y, w, h = free.pop()
    slim, small = (x, y, 128, 256), small + [(x + 128, y, 128, 128), (x + 128, y + 128, 128, 128)]
    small, thin = small[:3], [(x + i, y, 64, 128) for x, y, *_ in small[3:] for i in (0, 64)]
    x, y, *_ = small.pop()
    thin, tiny = thin + [(x, y, 64, 128)], [(x + 64, y, 64, 64), (x + 64, y + 64, 64, 64)]

    def leaf(name, box, foot, shape, veins, y0=0.0, slope=0.0, tilt=0.0, both=True, count=2, deg=9, late=0.0, points=40, cup=.10, curl=0.0, quick=0, thick=.13, dark=0.0):
        """A leaf that grows out of the body at foot. slope: how far out to the side it leans for each step back. tilt: the same for each step up.
        cup: how hollow it is across, curl: how far its end bends out. quick: it beats like a true fin instead of drifting."""
        o, f_, g_ = at(*foot), math.hypot(1, slope), math.hypot(1, tilt)
        put = lambda P: [((q[0] - foot[0]) / px * f_, (foot[1] - q[1]) / px * g_, *q[2:]) for q in P]
        L = put(shape)
        end = np.array(max(L, key=lambda q: math.hypot(*q[:2]))[:2])
        far, way = np.linalg.norm(end), end / np.linalg.norm(end)
        lines = [line(put(v), 5, closed=False) * 100 for v in veins]
        size = min(1.0, .35 + far * .45)

        def colour(q, d, a):
            c = fade(a, [(0, "2f9a36"), (.18, "128040"), (.45, "0a7442"), (.66, "2f9a34"), (.85, "b4c02a"), (1, "ffcf30")])
            c = mix(c, hexc("f6d030"), step(.17 * size, .04, d) * step(.25, .7, a) * .85)
            q = q * 100
            for i, v in enumerate(lines):
                n = np.linspace(0, 1, len(v))
                t = np.gradient(v, axis=0)[:, ::-1] * (-1, 1)
                t /= np.linalg.norm(t, axis=1, keepdims=True)
                c = mix(c, hexc("0a6a40"), stroke(q, v + t * 4.5 * size, (.6 + 5.5 * np.sin(n * PI)) * size, 4 * size) * step(.95, .55, a) * .55)
                c = mix(c, hexc("a8dc4a"), stroke(q, v - t * 5.0 * size, (.6 + 4.0 * np.sin(n * PI)) * size, 4 * size) * .32)
                c = mix(c, hexc("ecf07c"), stroke(q, v, (2.2 - 1.6 * n) * size * (1 if i == 0 else .7)) * .95)
            return mix(c, fade(a, [(0, "3c6a1c"), (.3, "6a4410"), (1, "9a5a10")]), 1 - step(.034, .048, d))

        def bend(q):
            u = q @ way
            return cup * ((q @ (-way[1], way[0])) ** 2 / (far * .3)) + curl * np.clip(u / far, 0, 1) ** 2 * far

        def swing(e):
            if quick:
                return lambda i: [((0, 0, e), quick, 3, 0, late + .9 * i), ((e, 0, 0), quick * .7, 3, 0, late + 1.2 + .9 * i)]
            return lambda i: [((0, 0, e), deg, 0, 1.15, late + .95 * i), ((e, 0, 0), deg * .8, 0, .85, late + 1.1 + .95 * i), (Y, deg * .55, 0, 1.0, late + .5 + .9 * i), ((0, 0, e), deg * .3, 1, 0, late + .8 * i)]
        s.fin(name, box, L, colour, (o[0], y0, o[2]), u=(1, -slope, 0), v=(0, tilt, 1), root=(0, 0), thick=thick, points=points, both=both, count=count, band=.045, bend=bend, swing=swing)
    # the crown of leaves on its head
    leaf("Fin", slim, (466, 190), [(478, 186), (452, 140), (418, 90), (372, 46), (318, 20), (268, 24), (228, 52, 1), (282, 58), (306, 84), (330, 116), (378, 134), (424, 160), (452, 200)],
         [[(462, 182), (420, 128), (365, 80), (300, 40), (245, 42)], [(405, 112), (366, 104), (326, 96)]], .07, .34, .10, count=2, late=.3, points=46, curl=-.10)
    leaf("Back", free[1], (452, 206), [(462, 190), (398, 164), (352, 122), (290, 100), (228, 108), (178, 118), (136, 84, 1), (112, 132), (124, 176), (166, 206), (196, 233, 1), (232, 214), (282, 192), (272, 222), (262, 258, 1), (306, 234), (346, 202), (400, 200), (452, 222)],
         [[(452, 206), (380, 178), (300, 146), (210, 152), (128, 118)], [(330, 156), (262, 176), (200, 218)], [(370, 188), (318, 210), (274, 248)]], .10, .62, .0, count=3, late=.9, points=66, curl=-.12)
    leaf("Crest", thin[0], (484, 180), [(470, 182), (456, 140), (442, 104), (446, 70, 1), (480, 86), (498, 124), (498, 180)], [[(484, 176), (476, 124), (452, 80)]], .0, both=False, count=1, late=.1, points=20, deg=6)
    # small quick fins behind its neck: they do the real swimming
    leaf("NeckA", thin[1], (426, 226), [(436, 212), (394, 208), (352, 236), (330, 292, 1), (372, 284), (408, 256), (436, 240)], [[(424, 226), (376, 248), (340, 284)]], .10, .55, both=True, count=1, quick=15, points=22)
    leaf("NeckB", thin[2], (416, 272), [(428, 262), (396, 256), (372, 282), (360, 326, 1), (388, 316), (408, 294), (428, 286)], [[(414, 270), (388, 290), (366, 318)]], .08, .75, both=True, count=1, quick=17, late=.8, points=20)
    # the wings
    leaf("Side", free[0], (452, 372), [(468, 352), (408, 350), (345, 332), (290, 312), (250, 303), (236, 288), (196, 274), (130, 268), (66, 288), (22, 322), (26, 356, 1), (62, 336), (96, 342), (56, 388), (22, 446), (40, 532, 1), (78, 494), (118, 482), (108, 516), (118, 556, 1), (160, 534), (188, 502), (204, 470), (240, 466, 1), (274, 440), (302, 402), (352, 380), (408, 386), (462, 398)],
         [[(452, 372), (370, 360), (290, 352), (190, 358), (110, 400), (44, 510)], [(300, 350), (220, 312), (130, 300), (34, 334)], [(290, 356), (230, 398), (170, 460), (124, 542)], [(330, 360), (290, 392), (246, 458)]], .12, .78, .06, count=3, late=1.4, points=92, deg=8, curl=-.10, thick=.15)
    # leaves along its flanks and tail
    leaf("FlankA", small[0], (478, 432), [(500, 426), (462, 424), (418, 410), (364, 414), (320, 438), (304, 480, 1), (352, 486), (406, 476), (448, 450), (500, 440)], [[(478, 432), (410, 440), (320, 474)]], .12, .85, .10, count=1, late=2.0, points=26)
    leaf("FlankB", thin[3], (484, 462), [(504, 454), (468, 456), (424, 460), (390, 482), (370, 528, 1), (416, 520), (452, 498), (476, 474), (506, 468)], [[(484, 462), (430, 486), (380, 520)]], .11, 1.0, -.25, count=1, late=2.5, points=22)
    leaf("Breast", tiny[0], (546, 424), [(536, 398), (566, 404), (588, 436), (578, 476, 1), (556, 458), (538, 446)], [[(546, 422), (572, 440), (578, 470)]], .09, -.55, both=True, count=1, quick=10, late=1.5, points=18)
    leaf("TailTop", thin[4], (372, 536), [(384, 520), (332, 498), (288, 502), (248, 522, 1), (290, 534), (332, 532), (380, 552)], [[(372, 534), (320, 516), (256, 522)]], .06, .45, both=True, count=1, late=2.9, points=22, deg=11)
    leaf("TailMid", small[1], (306, 588), [(318, 566), (262, 560), (206, 580), (172, 622), (196, 662, 1), (240, 634), (276, 606), (308, 612)], [[(306, 586), (240, 592), (194, 650)]], .05, .50, both=True, count=2, late=3.4, points=28, deg=10)
    leaf("TailLow", thin[5], (284, 640), [(292, 622), (250, 640), (226, 676), (234, 712), (264, 750, 1), (282, 706), (296, 658)], [[(284, 640), (250, 682), (260, 742)]], .05, .55, both=True, count=1, late=3.9, points=22, deg=11)
    leaf("TailIn", tiny[1], (296, 622), [(290, 604), (318, 616), (338, 636), (334, 660, 1), (312, 650), (292, 640)], [[(296, 622), (320, 638), (332, 656)]], .0, both=False, count=1, late=3.6, points=16, deg=8)
    # the end of the tail: two broad leaves that spread from one stalk
    leaf("TailUp", free[2], (322, 716), [(306, 704), (352, 696), (386, 664), (402, 626), (440, 598), (492, 592, 1), (478, 618), (536, 616), (586, 642), (604, 692, 1), (566, 680), (532, 700), (478, 712), (400, 722), (322, 728)],
         [[(322, 715), (400, 690), (480, 654), (560, 648), (598, 684)], [(410, 685), (436, 640), (484, 600)]], -.02, -.42, -.10, both=False, count=2, late=4.2, points=56, deg=10, cup=.16)
    leaf("Tail", free[3], (322, 716), [(312, 704), (380, 702), (450, 700), (514, 712), (556, 752), (568, 802), (550, 858, 1), (520, 828), (468, 838), (404, 826), (354, 784), (326, 738), (308, 724)],
         [[(322, 716), (400, 728), (478, 756), (530, 800), (550, 848)], [(400, 728), (430, 776), (468, 826)]], .02, .42, -.10, both=False, count=2, late=4.6, points=56, deg=10, cup=-.16)
    x, _, z = at(505, 214)
    s.eyes(x, z, .185, look=(.45, 1, .04), turn=.4)
    return s.done()


SCULPTED = {**SCULPTED, "megalodon": megalodon, "coelacanth": coelacanth, "blue-whale": blue_whale, "golden-turtle": golden_turtle, "kraken": kraken, "sea-serpent": sea_serpent, "dragon-arowana": dragon_arowana, "leafy-seadragon": leafy_seadragon}
