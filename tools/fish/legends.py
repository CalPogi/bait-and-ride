"""The sculpted Legendary fish: big sea animals with gold and gems. Built with the helpers of the rarities before them."""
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


def gem(s, at, tip, r, box, w, cols=("7fe0ff", "2f8cf0", "4fc0fa", "1f5fd0", "a8f0ff", "3aa0f4"), wide=.42, rim=.035, flat=.8):
    """A cut stone with six sides, pointed at both ends, held by the bones w. wide: how far along it is widest."""
    side = [hexc(k) for k in cols]

    def paint(u, v):
        c = np.array(side)[np.minimum((u * 6).astype(int), 5)]
        c = mix(c, hexc("ffffff"), step(wide + .01, wide + .03, v) * .30)
        e = np.abs(u * 6 - np.round(u * 6))
        return mix(c, hexc("f2fdff"), np.maximum(1 - step(.03, .09, e), 1 - step(.012, .03, np.abs(v - wide))) * .75)
    s.sheet.paint(0, box, paint)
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


def blue_whale():
    ink = "2a1538"
    body = ([(-3.9, .17), (-3.0, .33), (-1.8, .60), (-.5, .84), (.7, .84), (1.7, .50)], [(-3.9, -.12), (-3.0, -.34), (-1.8, -.74), (-.5, -1.04), (.7, -1.00), (1.7, -.52)], [(-3.9, .14), (-3.0, .34), (-1.8, .70), (-.5, .98), (.7, 1.00), (1.7, .70)])

    def head(p, d):
        d = blend(d, ball(p, (1.72, 0, .22), (.78, .64, .32)), .26)  # the flat, broad snout
        return blend(d, ball(p, (1.46, 0, -.28), (.98, .82, .52)), .20)  # the full throat
    f = whale("blue-whale", ink, body, .8, 3.0, -96, head, (-3.95, 2.46, 1.1, -1.1, .95), spine=(-.5, -1.7, -2.6, -3.4), glide=.65, blink=3.6, bob=.14)
    s = f.s
    edge = held([(-3.9, -.10), (-2.8, -.34), (-1.4, -.58), (-.4, -.58), (.35, -.38), (.72, -.14), (.98, .00), (1.5, .08), (2.6, .12)])
    swoosh = [[(-2.95, .16), (-2.72, -.06), (-2.25, -.26), (-1.7, -.34), (-1.25, -.26), (-.80, -.36), (-1.25, -.10), (-1.75, -.10), (-2.3, -.06), (-2.66, .06)],
              [(.42, .62), (.12, .46), (-.06, .22), (-.16, -.02), (-.52, -.30), (-.06, -.12), (.10, .06), (.06, .22), (.20, .42)]]
    sparks = [(-1.98, .18, .13), (-.62, .10, .10), (.36, .12, .12), (.02, -.28, .10), (-2.75, -.18, .07), (-1.1, .34, .07), (-3.2, .06, .08)]
    rng = np.random.default_rng(3)
    dust = [(*on_skin(f.whole, x, g), rng.uniform(.018, .040)) for x, g in zip(rng.uniform(-3.4, 1.9, 60), rng.uniform(4, 70, 60))]

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        w = np.stack([x, z], -1) * 100
        c = fade(z, [(-.6, "4668cc"), (-.1, "4160c4"), (.4, "3e58ba"), (.8, "5674d4"), (1.0, "86a4f0")])
        c = mix(c, hexc("6ea2f2"), step(-1.6, -3.4, x) * .45)
        c = mix(c, hexc("a4c0f8"), dots(a, dust, .012) * .8)
        for L in swoosh:
            on = region(w, [(b * 100, g * 100) for b, g in L], 1.2)
            c = mix(c, fade(z, [(-.3, "f8c84c"), (.0, "fbe07c"), (.5, "fff0b0")]), on)
        c = mix(c, hexc("fff2b4"), np.max([star(x - b, z - g, r) for b, g, r in sparks], 0))
        # the pale belly, with wide grooves that follow the jaw
        low = mix(fade(z, [(-1.0, "a8c2f4"), (-.6, "c8dafa"), (-.1, "f4f4fc")]), hexc("fdf6f0"), step(.2, 1.4, x) * step(-.75, -.2, z) * .8)
        low = mix(low, hexc("8fb0f2"), step(.0, -2.2, x) * .75)
        g = np.degrees(np.arctan2(y, .12 - z)) / 15.5
        groove = (1 - step(.07, .13, np.abs(g - np.round(g)))) * step(-2.0, -1.2, x) * step(1.95, 1.6, x)
        low = mix(low, hexc("86b4f0"), groove * .85)
        t = z - edge(x)
        return mix(low, c, step(-.012, .012, t))
    m = Mouth(s, "side", [(.98, .00, 1), (1.22, .07), (1.56, .15), (3.0, .22, 1), (3.0, -.08, 1), (1.94, -.10), (1.52, -.12), (1.20, -.08)], depth=.30, lip=.012, wide=.04, smile=.08, half=.7, gum=.07, meet=.80,
              seam=(.04, .08), tongue=((1.58, 0, -.10), (.36, .44, .10)), reach=.4)
    m.steep, m.half_way = .5, (.3, .5, .7, .85)
    f.body(colour, m, cheek=(.62, -.16, .19), shine=[], tongue="ff7a6c", inside="701a30", lips="f6f4fc", lipw=.05, step_=.05, tris=4000, rim_tris=1600, high=.2, ahead=.2)
    # flukes with curled tips, marked with gold
    F = [(.14, .12), (-.20, .30), (-.44, .74), (-.62, 1.14), (-.92, 1.50), (-1.34, 1.62, 1), (-1.30, 1.20), (-1.16, .74), (-1.00, .34), (-.86, 0)]
    F += [(x, -y, *r) for x, y, *r in F[-2::-1]]
    leaf = plain(ink, ["4462c8", "5c86e4", "84b4f8"], "c4e0ff")

    def fluke(q, d, a):
        w = np.stack([q[..., 0], np.abs(q[..., 1])], -1) * 100
        c = leaf(q, d, a)
        g = np.maximum(stroke(w, [(-50, 34), (-78, 62), (-92, 104), (-104, 132)], [.8, 4.5, 3, .6]), stroke(w, [(-70, 56), (-60, 84), (-72, 104)], [.6, 3, .5]))
        g = np.maximum(g, star(w[..., 0] / 100 + .74, w[..., 1] / 100 - .28, .10))
        return mix(c, hexc("fbe48c"), g * step(.06, .08, d))
    s.fin("Tail", f.spot(), F, fluke, (-3.62, 0, .02), root=(0, 0), v=(0, 1, 0), thick=.30, points=56, count=2, tip=(-1.0, 0), band=.07, swing=lambda e: lambda i: [(Y, 14, 1, 0, 2.3 + .6 * i)])
    next(b for b in s.rig.bones if b["name"] == "Tail1")["still"] = [40, 0, 0]
    # long leaf-shaped flippers with a cream border and gold vines
    wing = [(.34, .06), (.06, .22), (-.36, .14), (-.86, -.30), (-1.34, -.86), (-1.80, -1.24), (-2.20, -1.40, 1), (-1.74, -1.62), (-1.20, -1.52), (-1.02, -1.42), (-.46, -1.10), (.06, -.62), (.36, -.18)]
    vines = [([(-20, -14), (-62, -44), (-108, -84), (-150, -122)], [.8, 3.4, 2.6, .8]), ([(-50, -34), (-54, -66), (-84, -92), (-104, -122)], [.8, 3, 3, .6]), ([(4, -24), (-18, -46), (-12, -66), (4, -60), (0, -46)], [.6, 2.4, 2.4, 2, .6]), ([(-96, -74), (-124, -108), (-116, -134)], [.6, 2.6, .5])]

    def flipper(q, d, a):
        c = fade(a, [(0, "5c84e0"), (.35, "8cb2f4"), (.7, "bcd6fc"), (1, "f6e6c0")])
        back = step(.03, -.03, q[..., 1] - .72 * q[..., 0] + .62)  # the rear edge, where the border is broad
        c = mix(c, hexc("fff0c0"), step(.15 + .14 * back, .11 + .14 * back, d) * step(.12, .3, a))
        g = np.max([stroke(q * 100, L, w) for L, w in vines], 0)
        g = np.maximum(g, np.max([star(q[..., 0] - x, q[..., 1] - z, r) for x, z, r in ((-.34, -.62, .12), (-.86, -1.12, .10), (.06, -.10, .08))], 0))
        c = mix(c, hexc("fbd970"), g * step(.07, .10, d))
        return mix(c, hexc(ink), 1 - step(.042, .058, d))
    s.fin("Side", f.spot(), wing, flipper, (.10, .84, -.46), u=(.84, -.52, .06), v=(-.06, -.42, .90), root=(.02, 0), thick=.24, points=60, both=True, count=3, tip=(-1.7, -1.3), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), (11, 9, 8)[i], 1, 0, .7 * i), (Y, 6, 1, 0, 1 + .7 * i)])
    # the crest: gold leaves swept back from the crown down the neck, a tall one in the middle and a lower one on each side
    crest = [(.42, -.14), (.40, .16), (.10, .34), (-.22, .54), (-.62, .74, 1), (-.52, .46), (-.44, .34), (-.78, .34), (-1.10, .30, 1), (-.86, .12), (-.76, .06), (-1.16, -.02), (-1.52, -.02, 1), (-1.10, -.20), (-.50, -.24)]
    creases = [[(.30, .04), (-.10, .28), (-.46, .56)], [(.05, -.04), (-.40, .14), (-.86, .27)], [(-.20, -.12), (-.70, -.08), (-1.2, -.06)]]
    top = lambda x: float(held(f.whole and body[0])(x))
    s.fin("Fin", f.spot(), crest, gold(ink, creases), (.55, 0, top(.55) + .08), root=(0, -.1), thick=.20, points=62, count=2, tip=(-1.0, .3), band=.06, swing=lambda e: lambda i: [(X, 2.5, 1, 0, .8 + .8 * i)])
    lower = [(.44, -.06), (.30, .14), (-.04, .24), (-.44, .40, 1), (-.36, .20), (-.66, .16), (-.96, .16, 1), (-.62, -.04), (-.20, -.12)]
    e_ = on_skin(f.whole, .62, 40)
    s.fin("FinB", f.spot(), lower, gold(ink, [[(.24, .02), (-.10, .14), (-.34, .30)], [(.0, -.02), (-.4, .06), (-.76, .12)]]), tuple(e_ - (0, .03, .05)), u=(1, -.10, .04), v=(-.10, .62, .78), root=(0, -.06), thick=.16, points=44, both=True, count=1, tip=(-.6, .25), band=.055, swing=lambda e: lambda i: [((e, 0, 0), 2.5, 1, 0, 1.2)])
    s.fin("FinC", f.spot(True), [(.36, -.12), (.18, .06), (-.10, .16), (-.46, .24, 1), (-.30, .06), (-.34, -.12)], gold(ink), (-2.05, 0, top(-2.05)), root=(0, -.08), thick=.14, points=24, count=1, tip=(-.4, .2), band=.055, swing=lambda e: lambda i: [(X, 5, 1, 0, 1.4)])
    # the crown: one tall blue stone between gold prongs
    w = {"Body": 1.0}
    z0 = float(on_skin(f.whole, 1.02, 0)[2])
    gem(s, (1.00, 0, z0 - .10), (.92, 0, z0 + .84), .30, f.spot(True), w)
    prong = f.spot(True)
    s.sheet.paint(0, prong, lambda u, v: fade(u, GOLD))
    for x, y, lean, h in ((1.26, 0, .16, .52), (1.18, .21, .05, .42), (.92, .27, -.08, .46), (.72, .20, -.18, .40)):
        q = on_skin(f.whole, x, math.degrees(math.atan2(y, z0)))
        for e in (1, -1) if y else (1,):
            spike(s, q * (1, e, 1) - (0, 0, .10), (lean, e * y * .7, 1), .13, h + .10, prong, w, sides=5)
    f.eyes(at=(.74, .16, .24), look=(.38, .92, .08), turn=.4, bulge=.28, rise=.0)
    s.rig.extra = {"pose": [[-2.7, -1.2, -1.6], [2.5, 1.2, 2.6]]}
    return f.done()


def golden_turtle():
    ink = "4a240c"
    C = np.array((-.55, 0, .02))
    N = 10  # scallops round the edge of the shell

    def turn(p):
        return np.arctan2(p[..., 1], p[..., 0] - C[0])
    wave = lambda p: 1 + .085 * np.abs(np.cos(turn(p) * N / 2)) ** .7
    windows = [(g, .30) for g in np.radians([-162, -126, -90, -54, -18, 18, 54, 90, 126, 162])]

    def glass(p):
        """How far each place is from the nearest window, against that window's size: below 1 inside."""
        g, up = turn(p), p[..., 2] - C[2]
        return np.min([np.hypot(np.angle(np.exp(1j * (g - a))) / .255, (up - .54) / .215) for a, _ in windows], 0)

    def dome(p):
        d = ball(p, C, (1.48, 1.28, 1.12))
        d = d + .055 * step(1.05, .80, glass(p))  # the windows lie deeper than their frames
        d = d - .035 * (1 - step(.05, .16, np.abs(glass(p) - 1.22)))
        return -blend(-d, -(-(p[..., 2] - .02)), .05)

    def rim_(p):
        q = C + (p - C) / np.stack([wave(p), wave(p), np.ones(p.shape[:-1])], -1)
        return ball(q, C + (-.04, 0, .06), (1.66, 1.44, .33))
    belly = lambda p: ball(p, (-.35, 0, -.06), (1.35, 1.08, .46))
    neck = lambda p: rod(p, np.array([(.35, 0, -.02), (1.0, 0, .18), (1.55, 0, .50)]), np.array([.46, .45, .45]))
    H = np.array((1.64, 0, .60))
    head = lambda p: ball(p, H, (.74, .76, .72))

    def whole(p):
        shell = blend(dome(p), rim_(p), .05)
        return blend(blend(blend(shell, belly(p), .04), neck(p), .06), head(p), .10)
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
        # carved gold: each plate is lit from above, dark in the seams between the scallops
        ang = turn(p) * N / (2 * PI)
        seam = np.abs(ang - np.floor(ang) - .5)  # half a scallop from its middle: 0 at the seam
        up = z - C[2]
        gold_ = fade(up, [(-.16, "d8801c"), (-.02, "f0a42c"), (.10, "ffc93e"), (.22, "ffe27a"), (.30, "f2ac30"), (.45, "ffc640"), (.8, "ffdc68"), (1.0, "fff0a0")])
        gold_ = mix(gold_, hexc("b8641a"), (1 - step(.012, .05, seam)) * step(.62, .30, up) * .85)
        gold_ = mix(gold_, hexc("fff4bc"), (1 - step(.02, .05, np.abs(seam - .11))) * step(.34, .24, up) * .7)
        e = glass(p)
        gold_ = mix(gold_, hexc("fff2b0"), (1 - step(.03, .09, np.abs(e - 1.26))) * .8)
        gold_ = mix(gold_, hexc("8a4414"), (1 - step(.06, .12, np.abs(e - 1.0))) * .95)
        pane = fade(up, [(.32, "5fb4f8"), (.46, "5a78ec"), (.60, "5a52d0"), (.74, "7a5ce0")])
        k = (turn(p) - np.array([w[0] for w in windows])[np.argmin([np.abs(np.angle(np.exp(1j * (turn(p) - w[0])))) for w in windows], 0)])
        k = np.angle(np.exp(1j * k))
        pane = mix(pane, hexc("a8d0ff"), step(.02, -.02, up - .52 - 1.1 * k) * .30)
        pane = mix(pane, hexc("fff0b8"), star(k + .06, (up - .56) * .8, .055, .008))
        gold_ = mix(gold_, pane, step(1.0, .94, e))
        at_side = np.abs(np.abs(turn(p)) - PI / 2)  # a blue stud on each side
        stud = at_side / .115 + np.abs(up - .50) / .26
        gold_ = mix(gold_, hexc("fff0a8"), 1 - step(1.18, 1.26, stud))
        gold_ = mix(gold_, mix(hexc("58e0f8"), hexc("c4fbff"), step(.01, -.01, turn(a) - PI / 2)), 1 - step(.96, 1.02, stud))
        low = fade(z, [(-.5, "d88a34"), (-.2, "eeb050"), (0, "f8cc70")])
        low = mix(low, hexc("c47a2c"), np.maximum(1 - step(.012, .03, np.abs(np.abs(x + .35) % .62 - .31)), 1 - step(.012, .03, y)) * .7)
        c = mix(low, gold_, step(.03, -.03, np.minimum(dome(p), rim_(p)) - belly(p)))
        off = np.minimum(np.minimum(dome(p), rim_(p)), belly(p))
        c = mix(c, skin, step(-.04, .04, off - np.minimum(head(p), neck(p))))
        line_ = np.abs(np.minimum(dome(p), rim_(p)) - np.minimum(head(p), neck(p)))
        c = mix(c, hexc(ink), (1 - step(.02, .05, line_)) * step(-.12, -.06, z) * .85)
        return mix(c, hexc(ink), (1 - step(.012, .035, np.abs(np.minimum(dome(p), rim_(p)) - belly(p)))) * step(.05, -.02, z) * step(-.25, -.15, z) * .8)
    m = f.grin(.52, .80, start=.45)
    f.body(colour, m, cheek=(2.12, .43, .15), shine=[], tongue="fb7060", step_=.043, tris=4600, rim_tris=1700, high=.2, ahead=.2)
    # the great stone on its back: flat cut faces, set in gold thorns
    W = {"Body": 1.0}
    face, box = ["8fe4fb", "b9a4f6", "e6dcff", "7c62e6", "a6f0ff", "9a80f0", "fbf6ff", "6fc4f6", "c4b0fa", "8a6cea", "d2f6ff", "a890f4"], f.spot()
    s.sheet.paint(0, box, lambda u, v: _cuts(u, v, face))
    rings = [np.array([(C[0] + a * math.cos(2 * PI * (i + o) / 8), b * math.sin(2 * PI * (i + o) / 8), z) for i in range(8)]) for a, b, z, o in ((1.04, .90, .79, 0), (.88, .76, 1.22, .5), (.42, .36, 1.54, 0))]
    top_ = np.array((C[0], 0, 1.59))
    tri = []
    for A, B, o in ((rings[0], rings[1], 0), (rings[1], rings[2], 1)):
        for i in range(8):
            j = (i + 1) % 8
            up_ = B[i] if not o else B[j]
            tri += [(A[i], A[j], up_), (A[j], B[j], B[i]) if not o else (A[i], B[j], B[i])]
    tri += [(rings[2][i], rings[2][(i + 1) % 8], top_) for i in range(8)]
    mid = np.array((C[0], 0, .8))
    for n, t in enumerate(tri):
        t = np.array(t)
        if np.cross(t[1] - t[0], t[2] - t[0]) @ (t.mean(0) - mid) < 0:
            t = t[[0, 2, 1]]
        a, b = n * 5 % 12 % 4, n * 5 % 12 // 4
        u = np.array([[a + .04, a + .96], [a + .5, a + .5]]) / 4
        v = np.array([[b + .04, b + .04], [b + .96, b + .96]]) / 3
        s.rig.grid(np.array([[t[0], t[1]], [t[2], t[2]]]), u, v, 0, box, weigh=lambda *_: W)
        g = mid + (t - mid) * 1.045
        s.rig.grid(np.array([[g[0], g[1]], [g[2], g[2]]]), u * 0 + .5, v * 0 + .5, 0, ink_box(1), flip=True, weigh=lambda *_: W)
    thorn = f.spot(True)
    s.sheet.paint(0, thorn, lambda u, v: fade(u, GOLD))
    for i in range(10):
        g = 2 * PI * (i + .5) / 10
        o = np.array((C[0] + 1.10 * math.cos(g), .95 * math.sin(g), .69))
        spike(s, o, (-math.cos(g) * .22, -math.sin(g) * .22, 1), .19, .27, thorn, W, sides=5)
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
    s.fin("Belly", f.spot(), hind, flipper([(-.02, .0), (-.30, -.06), (-.16, -.28), (-.48, -.26), (-.42, -.52), (-.74, -.40), (-.76, -.60)]), (-1.45, .80, -.08), u=(1, .05, .04), v=(.05, -.80, .55), root=(0, 0), thick=.22, points=30, both=True, count=2, tip=(-.88, -.5), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), 12, 1, 0, 1.8 + .5 * i), (Z, 6 * e, 1, 0, .9 + .5 * i)])
    s.fin("Tail", f.spot(True), [(.16, .07), (-.12, .09), (-.40, 0), (-.12, -.09), (.16, -.07)], lambda q, d, a: mix(hexc("fbcf58"), hexc(ink), 1 - step(.040, .055, d)), (-2.04, 0, -.10), u=(1, 0, 0), v=(0, 1, 0), root=(0, 0), thick=.14, points=16, count=1, tip=(-.36, 0), band=.07, swing=lambda e: lambda i: [(Z, 12, 1, 0, 1)])
    f.eyes(at=(2.20, .71, .235), look=(.88, .46, .08), turn=.4, bulge=.31, rise=-.09)
    return f.done()


def _cuts(u, v, cols):
    """Twelve flat faces side by side, each a triangle with light edges."""
    a, b = np.minimum((u * 4).astype(int), 3), np.minimum((v * 3).astype(int), 2)
    c = np.array([hexc(k) for k in cols])[a + 4 * b]
    x, y = u * 4 - a, v * 3 - b
    side = np.minimum(np.minimum(y - .04, (x - .04 - (y - .04) * .5) * .9), (.96 - x - (y - .04) * .5) * .9)
    c = mix(c, hexc("ffffff"), step(.9, .2, y) * .18)
    return mix(c, hexc("ffffff"), (1 - step(.02, .06, side)) * .85)


def kraken():
    ink = "3a0f2a"
    s = Sculpt(.42, 1.3, ink, glide=.35, mouth=(.78, .3, 2.1), bob=.16, blink=3.2)
    rig = s.rig
    rig.bones[0]["swing"] = [[[0, 1, 0], 4, 0, .8, 0, 0], [[1, 0, 0], 4, 0, 1.0, 1, 0], [[0, 0, 1], 5, 0, .5, 0, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .16, 1, 0, 1.2])
    foot, way = np.array((-.10, 0, .92)), np.array((-.26, 0, .966))
    hood_, wide = smooth_tube([(-.02, 0, .55), (-.26, 0, 1.10), (-.46, 0, 1.65), (-.50, 0, 2.18), (-.34, 0, 2.64), (.02, 0, 2.94), (.40, 0, 2.98)], [1.12, 1.18, .98, .66, .38, .18, .05], 24)
    rig.bone("Mantle", "Body", foot + way * .4, [(Y, 4, 0, .8, 1.1), (X, 4, 0, 1.1, 2.2), (Y, 3, 1, 0, 1.6)], [(Z, .05, 1, 0, 2.4)])
    rig.bone("MantleTip", "Mantle", foot + way * 1.35, [(Y, 8, 1, 0, 2.6), (X, 7, 0, 1.1, 2.9)])

    def hold(p):
        d = float((np.array(p) - foot) @ way)
        a, b = float(step(.0, .8, d)), float(step(1.0, 1.9, d))
        return {"Body": 1 - a, "Mantle": a * (1 - b), "MantleTip": a * b}
    rig.skin = hold
    head = lambda p: blend(ball(p, (.12, 0, .66), (1.02, 1.05, .88)), ball(p, (0, 0, .02), (.86, .90, .64)), .35)

    def rise(p):
        """How far above the brim of the hood a place is. The brim dips to a point over the brow and at the temples."""
        g = np.abs(np.arctan2(p[..., 1], p[..., 0] - foot[0]))
        return (p - foot) @ way - .10 + .24 * np.exp(-(g / .16) ** 2) + .20 * step(.75, 1.30, g) - .10 * np.exp(-((g - .55) / .25) ** 2)

    def mantle(p):
        d = rod(p, hood_, wide)
        h = rise(p)
        d = d - .055 * step(.0, .05, h) * step(.30, .24, h)  # the gold band stands out
        return cut(d, h, .06)
    plans = [(20, [(.30, .16), (.84, -.22), (1.14, -.86), (1.46, -1.44), (2.00, -1.60), (2.46, -1.20), (2.40, -.66), (2.02, -.56)], 1.0),
             (64, [(.35, .25), (1.16, .06), (2.00, -.30), (2.46, -.84), (2.36, -1.42), (1.90, -1.56), (1.66, -1.22), (1.88, -1.00)], 1.0),
             (110, [(.35, .26), (1.14, .10), (1.80, -.16), (2.30, .16), (2.40, .72), (2.04, 1.04), (1.76, .78), (1.92, .52)], .92),
             (154, [(.30, .25), (1.08, -.04), (1.78, -.46), (2.16, -1.04), (2.00, -1.60), (1.58, -1.64), (1.40, -1.30), (1.60, -1.12)], .92)]
    arms = grow_arms(plans, (.95, .6, -.3, -.7), [.40, .40, .36, .31, .25, .185, .13, .08], (0, 6, 14, 19, 12, -2, -6, 3))
    chains = arm_bones(rig, arms, 7)
    near = lambda p: np.minimum(head(p), mantle(p))

    def whole(p):
        f = blend(head(p), mantle(p), .04)
        for C, R, _ in arms:
            f = blend(f, rod(p, C, R), .18)
        return f
    m = Mouth(s, "front", [(-.25, .62), (0, .57), (.25, .62), (.29, .56), (.20, .33), (0, .21), (-.20, .33), (-.29, .56)], depth=.20, tongue=((1.02, 0, .24), (.22, .20, .15)), start=.5, reach=.3, meet=.6)
    skin = arm_skin(arms, chains, hold, near)
    arms, cups = suckers(arms, 1.12)
    rng = np.random.default_rng(6)
    marble = [(rng.uniform(-2.2, 2.2), rng.uniform(0, 2.2), rng.uniform(-1.6, 2.4), rng.uniform(.06, .17), rng.random() < .5) for _ in range(220)]
    rune = [([(.34, 1.62), (.27, 1.72), (.33, 1.82)], [1.6, 2.4, 1.6]), ([(.40, 1.72), (.48, 1.72)], [1.2, 1.6])]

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
            if k == 0:  # a gold band with a point, on the two front arms
                h = np.abs(a - .33)
                g = (1 - step(.024, .030, h)) * (1 - step(.03, .08, e))
                c = mix(c, hexc(ink), (1 - step(.032, .038, h)) * (1 - step(.03, .08, e)) * .9)
                c = mix(c, fade(facing, [(-1, "fff0a0"), (0, "ffcf4c"), (1, "e8962a")]), g)
        for q, k in cups:
            r_ = np.linalg.norm(p - q, axis=-1)
            c = mix(c, hexc("b0587c"), (1 - step(k * 1.0, k * 1.12, r_)) * .7)
            c = mix(c, hexc("ffe0bc"), 1 - step(k * .92, k, r_))
            c = mix(c, hexc("f0988c"), 1 - step(k * .42, k * .5, r_))
        # the hood: pale in front, deep violet at the sides, a gold band round its brim
        h, g = rise(p), np.degrees(np.abs(np.arctan2(p[..., 1], p[..., 0] - foot[0])))
        close = step(.12, .05, np.abs(mantle(p)))
        on = step(-.012, .012, head(p) - mantle(p)) * step(-.12, -.03, h) * close
        up = (p - foot) @ way
        cloth = fade(up, [(.2, "a9a5d6"), (1.0, "bcbae6"), (2.0, "d4d6f4")])
        S = np.stack([g, up * 50], -1)
        side = region(S, [(46, 4), (54, 34), (62, 62), (76, 92), (110, 100), (150, 86), (186, 70), (186, 0), (100, 0)], 2.0)
        cloth = mix(cloth, fade(up, [(.1, "3a1a80"), (.8, "4c2a9c"), (1.8, "7c6cc8")]), side)
        cloth = mix(cloth, hexc("7f79b8"), (1 - step(1.2, 2.6, np.abs(g - 30 - 5 * np.sin(up * 3)))) * step(.4, .7, up) * step(2.2, 1.6, up) * .8)
        for x, y, z, r, pink in marble[::2]:
            d_ = np.sqrt(((p - (x, y, z)) ** 2 * (1, 1, 2.4)).sum(-1))
            cloth = mix(cloth, hexc("e0e6fa"), (1 - step(r * .7, r * 1.1, d_)) * .40 * (1 - side))
        y = np.abs(p[..., 1])
        front = step(-.2, .1, p[..., 0] - foot[0])
        ring = star(y, (up - 1.16) * .8, .46, .02)
        cloth = mix(cloth, hexc("f0a830"), star(y, (up - 1.16) * .8, .50, .02) * front)
        cloth = mix(cloth, hexc("ffdc6c"), ring * front)
        cloth = mix(cloth, hexc("e8962a"), star(y, (up - 1.16) * .8, .22, .015) * front)
        cloth = mix(cloth, hexc("fff6d0"), star(y, (up - 1.16) * .8, .15, .015) * front)
        for pts, w in rune:
            cloth = mix(cloth, hexc("f8cc58"), stroke(np.stack([y, up], -1) * 100, np.array(pts) * 100 - (0, 78), w) * front)
        band = step(-.02, .0, h) * step(.29, .26, h)
        cloth = mix(cloth, fade(h, [(0, "e08c24"), (.06, "f8b838"), (.15, "ffd65c"), (.22, "fff0a4"), (.27, "f0a830")]), band)
        cloth = mix(cloth, hexc(ink), (1 - step(.010, .026, np.abs(h - .285))) * .85)
        stone = y / .10 + np.abs(h - .15) / .13
        cloth = mix(cloth, hexc(ink), (1 - step(1.15, 1.3, stone)) * front)
        cloth = mix(cloth, mix(hexc("8f7cf0"), hexc("dcd4ff"), step(.0, .02, h - .15)), (1 - step(.92, 1.0, stone)) * front)
        c = mix(c, cloth, on)
        gap = np.abs(head(p) - mantle(p))
        c = mix(c, hexc(ink), (1 - step(.02, .045, gap)) * close * step(.10, .05, np.abs(head(p))) * .9)
        x, z = .80, .34
        c = blush(c, p, (x, s.skin_y(x, z), z), .20, "ff9ab0")
        return m.paint(c, p, whole, ink, edge=.034, inside="5a1430", tongue="ff7a6a")
    s.body(whole, (-2.9, 0, -2.2), (3.1, 3.1, 3.15), paint, m, step_=.055, tris=7800, rim=.05, rim_tris=3000, skin=skin)
    # gold flames that sweep up the sides of the hood from its band
    free = list(FIN)
    flame = [(.30, -.16), (.34, .10), (.10, .34), (.06, .64), (.28, 1.14, 1), (-.10, .88), (-.24, .60), (-.36, .70), (-.40, 1.02, 1), (-.62, .64), (-.56, .34), (-.36, .14), (-.30, -.14)]
    o = np.array((-.30, 0, 1.24))
    ys = np.linspace(0, 1.8, 400)

    def lie(q):  # it follows the round of the hood, and its tips stand off a little
        P = np.stack([np.repeat(o[:1] + q[:, :1], 400, 1), np.repeat(ys[None], len(q), 0), np.repeat(o[2] + q[:, 1:], 400, 1)], -1)
        on = whole(P) < 0
        return -(np.where(on, ys, 0).max(1) + .02 + .07 * step(.5, 1.0, q[:, 1]))
    s.fin("Fin", free.pop(0), flame, gold(ink, [[(.10, .0), (-.02, .40), (.12, .84)], [(-.14, .10), (-.40, .40), (-.42, .78)]]), tuple(o), bend=lie, root=(0, 0), thick=.18, points=54, both=True, count=1, tip=(0, .9), band=.06, swing=lambda e: lambda i: [((e, 0, 0), 1.5, 1, 0, 1)])
    s.eyes(.90, .64, .285, look=(.90, .55, .04), turn=.5)
    return s.done()


def web(tips, ink, cols=("1f9a98", "3cc8b8", "8ee6c8", "fbeec0"), root=(0, 0)):
    """The paint of a dragon's fin: teal to cream skin between gold ribs. tips: where the ribs end, in fin space."""
    def fn(q, d, a):
        c = fade(a, [(i / (len(cols) - 1), k) for i, k in enumerate(cols)])
        for t in tips:
            t, o = np.array(t, float), np.array(root, float)
            side = (t - o)[::-1] * (-1, 1)
            mid = (o + t) / 2 + side * .06
            c = mix(c, hexc("fff6d2"), stroke(q * 100, np.array([o, mid, t]) * 100 + side * 5, [2, 6, 1], 3) * .35)
            c = mix(c, hexc("e8b040"), stroke(q * 100, np.array([o, mid, t]) * 100, [2.6, 2.2, 1.0]) * .95)
        c = mix(c, hexc("fff3c4"), step(.05, .09, d) * step(.15, .11, d) * step(.25, .5, a) * .7)
        return mix(c, hexc(ink), 1 - step(.036, .050, d))
    return fn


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
    skull, snout, brow, chin_ = spot(336, 140), spot(378, 158), spot(330, 112), spot(358, 178)
    head = lambda p: blend(blend(blend(ball(p, skull, (.80, .64, .62)), ball(p, snout, (.42, .42, .27)), .16), ball(p, spot(404, 146), (.15, .22, .12)), .09), ball(p, chin_, (.58, .46, .25)), .14)

    def whole(p):
        return blend(rod(p, C, R), head(p), .16)
    m = Mouth(s, "side", T([(358, 168, 1), (372, 166), (392, 166), (440, 158, 1), (440, 186, 1), (396, 186), (380, 187), (366, 180)]), depth=.24, lip=.012, wide=.04, smile=.07, half=.42, gum=.06, meet=.75, seam=(-.06, -.05),
              tongue=((spot(378, 188)[0], 0, spot(378, 187)[2]), (.22, .20, .08)), reach=.35)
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
        c = mix(c, hexc(ink), ovals(q, [(405, 143, 2.8, 2.1)]) * h)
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

    def sail(name, a, shape, tips, up, size=1.0, box=None, count=3, deg=7, thick=.13):
        """A tall webbed fin on the back (up 1) or under the belly (up -1), a of the way along. Its foot bends with the body."""
        o = at(a) + np.array((0, 0, up * (where(a) - .08)))
        S = [(x * size, z * size * up, *r) for x, z, *r in shape]
        s.fin(name, box or free.pop(0), S, web([(x * size, z * size * up) for x, z in tips], ink, root=(.25 * size, 0)), tuple(o), root=(0, 0), thick=thick, points=64, count=count, tip=tuple(np.array(tips[1]) * size * (1, up)), band=.055,
              swing=lambda e: lambda i: [(X, deg, 1, 0, .8 + .7 * i), (Z, deg * .7, 1, 0, .4 + .7 * i)])
    wing = [(.95, -.10), (.80, .55), (.30, 1.20), (-.40, 1.62), (-1.10, 1.78, 1), (-.98, 1.40), (-1.05, 1.16), (-1.72, 1.06, 1), (-1.38, .82), (-1.34, .60), (-1.86, .36, 1), (-1.36, .20), (-1.05, -.10), (0, -.20)]
    sail("Fin", .25, wing, [(-1.02, 1.68), (-1.60, 1.02), (-1.72, .36)], 1, 1.0)
    keel = [(.80, -.10), (.66, .44), (.18, .96), (-.46, 1.26, 1), (-.42, .92), (-.52, .74), (-1.08, .78, 1), (-.86, .50), (-.90, .30), (-1.30, .10, 1), (-.80, -.08), (0, -.18)]
    sail("FinB", .56, keel, [(-.40, 1.16), (-1.0, .74), (-1.2, .10)], -1, 1.05)
    # the tail ends in a wide fan with two hooked lobes
    fan = [(.50, .10), (.10, .34), (-.30, .82), (-.92, 1.18), (-1.52, 1.22), (-1.20, .92), (-1.16, .66), (-1.78, .56), (-1.36, .28), (-1.30, .02), (-1.90, -.28), (-1.24, -.30), (-1.16, -.52), (-1.56, -.92), (-.92, -.86), (-.30, -.52), (.10, -.24), (.50, -.10)]
    o = at(.955)
    s.fin("Tail", free.pop(0), fan, web([(-1.42, 1.16), (-1.66, .55), (-1.78, -.27), (-1.46, -.86)], ink, root=(.2, 0)), tuple(o), root=(0, 0), thick=.13, points=66, count=3, tip=(-1.7, 0), band=.055, swing=lambda e: lambda i: [(Z, 12, 1, 0, 2.4 + .7 * i)])
    keep, rig.skin = rig.skin, lambda p: {"Body": 1.0}
    # fin-shaped ears, and long horns that sweep back over them
    ear = [(.34, -.10), (.30, .16), (-.10, .40), (-.70, .66), (-1.36, .82, 1), (-1.04, .50), (-1.00, .32), (-1.34, .10, 1), (-.92, .02), (-.80, -.16), (-1.02, -.50, 1), (-.52, -.40), (-.10, -.34), (.22, -.28)]
    o = spot(298, 136)
    s.fin("Side", free.pop(0), ear, web([(-1.24, .76), (-1.20, .10), (-.94, -.45)], ink, ("3cc0b4", "9ee8cc", "fbf0c4", "ffe49a"), root=(.2, 0)), (o[0], s.skin_y(o[0], o[2]) - .05, o[2]), u=(.84, -.54, -.02), v=(0, .16, 1), root=(.1, 0), thick=.13, points=60, both=True, count=2, tip=(-1.2, .3), band=.055,
          swing=lambda e: lambda i: [((0, 0, e), 8, 1, 0, .9 * i), ((-e, 0, 0), 6, 1, 0, 1.2 + .9 * i)])
    horn = lambda u, v: mix(fade(u, [(0, "2f9c9c"), (.35, "38c4c4"), (.75, "2a8088"), (1, "1c4a54")]), hexc("f2bc4c"), step(.52, .66, v) * step(1.0, .8, u))
    x, y, w, h = free.pop(0)
    H_ = [(*spot(322, 108)[:1], .24, spot(322, 108)[2] - .08), (spot(290, 78)[0], .34, spot(0, 82)[2]), (spot(246, 48)[0], .48, spot(0, 52)[2]), (spot(196, 28)[0], .62, spot(0, 30)[2]), (spot(146, 24)[0], .72, spot(0, 26)[2]), (spot(104, 40)[0], .78, spot(0, 42)[2])]
    stalk(s, "Horn", H_, [.15, .13, .11, .085, .06, .025], (x, y, w // 2, h // 2), horn, lambda e: lambda j: [(Y, 1.5, 1, 0, 1 + .5 * j)], n=2, rings=16, sides=8, rim=.035, both=True)
    s.fin("FinC", (x + w // 2, y, w // 2, h // 2), [(.30, -.10), (.12, .10), (-.20, .34), (-.46, .40, 1), (-.30, .16), (-.50, .10, 1), (-.32, -.12)], gold(ink), tuple(on_skin(whole, brow[0] - .10, 16, skull[2]) - (0, 0, .03)), u=(1, 0, .05), v=(0, .28, .96), root=(0, -.06), thick=.12, points=26, both=True, count=1, tip=(-.45, .3), band=.05, swing=lambda e: lambda i: [((e, 0, 0), 3, 1, 0, 1)])
    s.fin("Beard", (x, y + h // 2, w // 2, h // 2), [(.16, .06), (-.06, .02), (-.34, -.20, 1), (-.02, -.18), (.14, -.10)], plain(ink, ["8ee0c8", "c8f4de"], "f4fff0"), (spot(300, 0)[0], .30, spot(0, 192)[2] + .04), u=(.96, -.2, 0), v=(0, -.25, .97), root=(0, 0), thick=.12, points=16, both=True, count=1, tip=(-.3, -.18), band=.05, swing=lambda e: lambda i: [((e, 0, 0), 5, 1, 0, 1)])
    rig.skin = keep
    ridge = [(.62, -.10), (.34, .14), (-.04, .32), (-.62, .46, 1), (-.36, .22), (-.38, .06), (-.44, -.12), (0, -.16)]
    o = at(.70) + np.array((0, 0, where(.70) + .02))
    s.fin("Crest", (x + w // 2, y + h // 2, w // 2, h // 2), ridge, gold(ink), tuple(o), root=(0, 0), thick=.20, points=28, count=1, tip=(-.5, .4), band=.05, swing=lambda e: lambda i: [(X, 2, 1, 0, 1)])
    x, _, z = spot(340, 142)
    s.eyes(x, z, .275, look=(.42, 1, .06), turn=.38)
    return s.done()


SCULPTED = {**SCULPTED, "megalodon": megalodon, "coelacanth": coelacanth, "blue-whale": blue_whale, "golden-turtle": golden_turtle, "kraken": kraken, "sea-serpent": sea_serpent}
