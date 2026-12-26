"""The sculpted Rare fish. Most use `Icon` from commons.py. `Arc` is for a fish that its icon shows bent: it is modelled nearly straight,
so that it can swim, and bent again for its picture. Those of another shape altogether use `Free` and `stalk` from uncommons.py."""
from uncommons import *


class ArcTrace:
    """Icon pixels to the space of a fish that is bent on its icon. mid: the middle of its body, from the tail to the nose, in pixels.
    keep: how much of the bend stays."""

    def __init__(self, mid, px, keep, long=1.0):
        self.k, self.long, self.at = 1 / px, long, None  # at: turn everything as this one place of the middle does
        P = curve_line(mid, 500) * (self.k, -self.k)
        d = np.diff(P, axis=0)
        way = np.unwrap(np.arctan2(d[:, 1], d[:, 0]))
        way = np.r_[way[0], (way[1:] + way[:-1]) / 2, way[-1]]
        new = keep * (way - way[-1])
        g = (new[1:] + new[:-1]) / 2
        D = np.r_[[[0, 0]], np.cumsum(np.linalg.norm(d, axis=1)[:, None] * np.stack([np.cos(g), np.sin(g)], 1), axis=0)]
        self.icon, self.fish, self.way, self.new = P, D - D[len(D) // 2], way, new
        self.trees = cKDTree(self.icon), cKDTree(self.fish)

    def move(self, p, back=False):
        A, B, a, b = (self.fish, self.icon, self.new, self.way) if back else (self.icon, self.fish, self.way, self.new)
        i = self.trees[int(back)].query(p)[1] if self.at is None else np.full(len(p), self.at)
        g, d = (b - a)[i], p - A[i]
        return B[i] + np.stack([d[:, 0] * np.cos(g) - d[:, 1] * np.sin(g), d[:, 0] * np.sin(g) + d[:, 1] * np.cos(g)], 1)

    def __call__(self, pts):
        Q = self.move(np.array([q[:2] for q in pts], float) * (self.k, -self.k))
        return [(float(a) * self.long, float(b), *q[2:]) for (a, b), q in zip(Q, pts)]

    def one(self, x, y):
        return self([(x, y)])[0]


def curve_line(pts, n):
    P = np.array(pts, float)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    Q = np.stack([curve(np.stack([s, P[:, i]], 1))(np.linspace(0, s[-1], n)) for i in (0, 1)], 1)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]
    return np.stack([np.interp(np.linspace(0, s[-1], n), s, Q[:, i]) for i in (0, 1)], 1)


def plain(ink, cols, hi, under=None):
    """The paint of a smooth flipper: a light band runs along inside its edge. under: a colour for its rear half."""
    def fn(q, d, a):
        c = fade(a, [(i / (len(cols) - 1), c) for i, c in enumerate(cols)])
        c = mix(c, hexc(hi), step(.05, .11, d) * step(.17, .11, d) * .6)
        if under:
            c = mix(c, hexc(under), step(-.02, .03, -q[..., 0] - .30 * q[..., 1] - .42))
        return mix(c, hexc(ink), 1 - step(.040, .055, d))
    return fn


class Arc(Icon):
    """An `Icon` that is bent on its icon. up: it beats its tail up and down, as a dolphin does. twist: degrees that its tail turns
    on its picture, to show a flat one."""

    def __init__(self, name, ink, mid, size, wide, beat, cruise, keep=.3, long=1.0, up=False, twist=0, **more):
        self.up, self.twist = up, twist
        super().__init__(name, ink, 0, size, wide, beat, cruise, trace=ArcTrace(mid, size, keep, long), **more)

    def px(self, x, z):
        x = np.asarray(x, float)
        p = np.stack([x / self.T.long, np.broadcast_to(z, x.shape)], -1)
        return (self.T.move(p.reshape(-1, 2), True) / (self.T.k, -self.T.k)).reshape(p.shape)

    def fin(self, part, name, paint, kind="up", whole=False, **o):
        """A fin that is not on the back keeps its own shape: it only turns with the piece of body it grows from. whole: so does this one."""
        if whole or kind != "up":
            root = np.mean([q[:2] for q in o.get("root") or self.parts[part]["root"]], 0)
            self.T.at = self.T.trees[0].query(root * (self.T.k, -self.T.k))[1]
        super().fin(part, name, paint, kind, **o)
        self.T.at = None

    def back(self, share, deg, n=5):
        T, rig, x0, far = self.T, self.s.rig, self.x0, self.x1 - self.x0
        xs = np.linspace(x0 + far * share, x0 + far * .07, n)
        rig.spine(list(xs), [deg * (.35 + .65 * i / (n - 1)) for i in range(n)], .42, head=5, roll=0 if self.up else 4, axis=Y if self.up else Z)
        way = lambda x: float(np.interp(x, T.fish[:, 0] * T.long, T.way - T.new))
        at = [way(x) for x in (min(xs[0] + .8, self.x1), *(xs[:-1] + xs[1:]) / 2, x0)]
        for b, a, c in zip(rig.bones[1:], at[:-1], at[1:]):
            b["still"] = [self.twist / n, -math.degrees(c - a), 0]  # bent as on the icon
        self.lean = at[0]
        P = np.array([q[:2] for part in self.parts.values() for q in part["polygon"]], float) * (T.k, -T.k)
        i = int(np.argmin(np.abs(T.fish[:, 0] * T.long - xs[0])))
        c, s = math.cos(at[0]), math.sin(at[0])
        P = (P - T.icon[i]) @ np.array([[c, -s], [s, c]]) + T.fish[i] * (T.long, 1)
        P = P @ np.array([[c, s], [-s, c]])  # looks.json leans it by at[0] on its picture, so that it points as the icon does
        lo, hi = P.min(0), P.max(0)
        rig.extra = {"pose": [[float(lo[0]), -.8, float(lo[1])], [float(hi[0]), .8, float(hi[1])]]}


# ---- fish drawn from the side

def mahi_mahi():
    f = Icon("mahi-mahi", "0e3a52", 6, 100, [(0, .60), (.25, .56), (.6, .60), (.85, .68), (1, .76)], 1.3, 3.8, ends=(.12, .20), spine=(.58, 13), glide=.55, blink=3.1,
             outline=[(112, 222), (142, 197), (165, 187), (222, 151), (276, 121), (337, 98), (391, 93), (440, 106), (474, 134), (490, 166), (492, 196), (484, 226), (456, 253), (398, 275), (337, 285), (283, 285), (222, 273), (182, 256), (138, 248), (114, 232)])
    sp = [(274, 148, 7), (296, 169, 7), (272, 184, 6), (334, 127, 7), (316, 152, 5), (314, 182, 5), (238, 194, 6), (215, 211, 6), (253, 173, 5), (240, 160, 4), (222, 181, 4), (200, 193, 5), (184, 201, 4), (164, 208, 4), (177, 219, 3), (145, 216, 4), (198, 231, 3), (217, 239, 3), (128, 212, 3), (374, 133, 5), (357, 146, 6), (390, 120, 4), (436, 138, 4), (258, 208, 4), (352, 166, 3)]

    def colour(q, v, p):
        c = fade(v, [(0, "ffcf1c"), (.10, "ffe04a"), (.28, "ffe712"), (.46, "e6e81a"), (.60, "9cd63c"), (.74, "4cc06c"), (.88, "1d9c94"), (1, "22b8e4")])
        c = mix(c, hexc("16a0dc"), ovals(q, sp) * .95)
        face = region(q, [(360, 200), (372, 230), (410, 252), (460, 256), (530, 240), (530, 150), (470, 152), (440, 170), (420, 200)], 5)
        c = mix(c, hexc("ffe31a"), face)
        return gill(c, q, [(362, 128), (342, 150), (334, 185), (342, 222), (368, 250), (410, 262)], "f2f45c", "6c9c1c", 2.4)
    m = f.jaw([(424, 191, 1), (442, 177), (462, 168), (530, 152, 1), (530, 214, 1), (468, 217), (450, 212), (434, 200)], .30, small=.66, lick=(.46, .44))
    m.steep, m.half_way = .85, (.5, .8)
    f.body(colour, m, shine=[(394, 112, 12), (376, 108, 6), (300, 124, 4)], lips="fff04a", lipw=.075, tris=2400)
    r = dict(streak="c8a000", light="fffbb0", k=.7)
    tail = lambda c, q, d, a: mix(c, hexc("2c8c5c"), step(.10, .03, d) * .35)
    f.fin("tail", "Tail", f.rays(["f2d412", "ffe616", "ffec3c"], (165, 220), 11, over=tail, **r), "tail", points=40, sharp=100)
    rng = np.random.default_rng(3)
    blot = [(x + rng.uniform(-9, 9), 188 - (x - 135) * .62 + 0 * x - rng.uniform(14, 62), rng.uniform(6, 13), rng.uniform(9, 20), 40) for x in np.linspace(140, 330, 17)]
    leaf = lambda c, q, d, a: mix(c, hexc("6fd04c"), ovals(q, blot, 5) * step(.16, .4, a) * .85)
    f.fin("dorsal", "Fin", f.rays(["1a62c8", "1448b8", "1257c4", "1f7ad8"], (440, 330), 34, over=leaf, streak="37b6f4", k=.85, w=.09), points=54, count=4, deg=4, thick=.14)
    f.fin("anal", "FinC", f.rays(["34a07c", "5cc060", "8ad850"], (250, 200), 20, streak="1c8a8c", k=.8), "down", points=30)
    f.fin("pelvic_near", "Belly", f.rays(["f8d416", "ffe62c", "fff060"], (380, 255), 12, **r), "pelvic", points=30, small=True, sharp=100)
    f.fin("pectoral_near", "Side", f.rays(["ffd01c", "ffdf2c", "ffee60"], (372, 230), 11, **r), "side", points=32, sharp=100)
    f.eyes()
    return f.done()


def barracuda():
    f = Icon("barracuda", "20284a", 10, 104, [(0, .66), (.3, .74), (.65, .80), (.80, .76), (1, .72)], 1.5, 4.6, ends=(.10, .10), long=1.08, spine=(.60, 13), glide=.6, blink=3.5,
             outline=[(78, 183), (81, 159), (114, 125), (155, 104), (202, 85), (256, 66), (310, 54), (362, 50), (410, 53), (452, 62), (484, 76), (500, 94), (498, 112), (478, 132), (446, 152), (400, 175), (346, 196), (283, 212), (216, 214), (155, 206), (118, 194), (91, 199)])
    bars = [[(168, 118), (160, 130), (163, 146)], [(196, 101), (184, 120), (188, 140)], [(222, 86), (211, 108), (214, 132)], [(249, 76), (238, 98), (240, 122)], [(275, 70), (264, 92), (266, 114)], [(302, 66), (293, 84), (292, 104)], [(143, 134), (139, 142), (142, 152)]]

    def colour(q, v, p):
        c = fade(v, [(0, "ccd2e2"), (.18, "eef2f8"), (.40, "d4e0ec"), (.56, "a8c0d6"), (.74, "7698b8"), (1, "5c80a4")])
        c = mix(c, hexc("f6fafd"), stroke(q, [(100, 172), (170, 158), (240, 136), (300, 122)], [2, 6, 7, 3], 5) * .5)
        for b in bars:
            c = mix(c, hexc("2c4a72"), stroke(q, b, [2, 8, 2]))
        c = mix(c, hexc("7c98b8"), ovals(q, [(148, 165, 4, 6), (185, 160, 4, 6), (205, 163, 6, 11), (130, 160, 3, 5)]) * .8)
        face = region(q, [(302, 110), (320, 70), (370, 56), (530, 40), (530, 190), (350, 200), (312, 170)], 2)
        c = mix(c, fade(v, [(0, "d4d8e6"), (.25, "f0f4fa"), (.55, "d6e2ee"), (.74, "9cb8d2"), (.9, "6c90b4"), (1, "5c80a4")]), face)
        return gill(c, q, [(334, 66), (308, 88), (298, 122), (306, 160), (336, 192)], "f6fafe", "54749c", 2.6)
    m = f.jaw([(372, 150, 1), (392, 126), (420, 108), (456, 93), (540, 74, 1), (540, 124, 1), (456, 131), (420, 143), (392, 154)], .30, small=.86, smile=.02, meet=.75, depth=.20, lick=(.40, .40), seam=(-.02, .02))
    m.steep, m.half_way = .7, (.3, .5, .7, .85)
    f.body(colour, m, shine=[(336, 63, 9), (364, 58, 6), (300, 74, 4)], lips="eef3fa", lipw=.05, inside="6e1a22", tongue="c8424a", tris=2600)
    r = dict(streak="48688e", light="cfe0ee", k=.7)
    for part, name, kind, c, small in (("tail", "Tail", "tail", (150, 160), False), ("dorsal_front", "Fin", "up", (290, 110), False), ("dorsal_rear", "FinB", "up", (190, 130), True), ("anal", "FinC", "down", (190, 190), True), ("pelvic_near", "Belly", "pelvic", (310, 200), False)):
        f.fin(part, name, f.rays(["5c80a6", "7c9cbe", "a4bed6"], c, 11, **r), kind, points=34 if kind == "tail" else 26, sharp=100, small=small)
    f.fin("pectoral_near", "Side", f.rays(["5c80a6", "7c9cbe", "a4bed6"], (315, 168), 11, **r), "side", points=28, sharp=100)
    f.eyes()
    fangs(f, m, [(.26, .05, .13), (.42, .075, .22), (.58, .06, .16), (.74, .08, .24), (.90, .06, .17)])
    return f.done()


def fangs(f, m, plan, inset=.05, colour=None):
    """Teeth along the upper lip. plan: (how far from the corner to the front, half width, length)."""
    a0, a1 = m.at[0], min(m.at[-1], f.x1 - .06)
    items = []
    for k, r, h in plan:
        x = a0 + (a1 - a0) * k
        z = float(np.interp(x, m.at, m.top)) - m.smile * 0
        items.append(((x, max(f.s.skin_y(x, z + .03) - inset, .02), z + .03), (0, -.10, -1), r, h))
    f.s.teeth(items)


def bluefin_tuna():
    f = Icon("bluefin-tuna", "1a1a48", 8, 100, [(0, .70), (.25, .74), (.6, .80), (.85, .86), (1, .84)], 1.5, 4.8, ends=(.08, .18), spine=(.50, 13), glide=.6, blink=3.3,
             outline=[(84, 205), (114, 175), (162, 134), (209, 100), (256, 78), (310, 68), (364, 70), (414, 85), (456, 112), (483, 142), (490, 166), (482, 194), (460, 219), (431, 240), (384, 266), (323, 282), (276, 284), (229, 276), (182, 259), (135, 232)])
    band = np.array([(84, 204), (120, 190), (170, 170), (230, 150), (290, 136), (350, 131), (420, 133), (500, 142)], float)

    def colour(q, v, p):
        t = np.interp(q[..., 0], *band.T) - q[..., 1]  # pixels above the yellow band's middle
        w = np.interp(q[..., 0], [84, 160, 260, 360, 430, 500], [2, 9, 14, 14, 9, 5])
        low = fade(v, [(0, "a8b6d6"), (.15, "c8d6ea"), (.35, "e6eef8"), (.55, "f0f5fb")])
        c = mix(low, hexc("ffd21c"), step(-1.3, 1.3, t + w))
        c = mix(c, hexc("ffe46a"), step(-1.3, 1.3, t + w) * step(6, -4, t + w * .4) * .5)
        c = mix(c, hexc("2f7ff0"), step(-1.3, 1.3, t - w))
        c = mix(c, hexc("1d3f9e"), step(-1.5, 1.5, t - w * 2.15) * step(500, 470, q[..., 0]))
        c = mix(c, hexc("6cc0ff"), step(.955, .985, v) * step(-1, 1, t - w) * step(400, 330, q[..., 0]) * .8)
        for x in (210, 240, 268, 296, 322):
            c = mix(c, hexc("ffffff"), stroke(q, [(x - 26, 176 + (300 - x) * .12), (x - 14, 206), (x + 8, 240)], [1, 3, 1]) * .8 * step(0, -6, t + w))
        face = region(q, [(330, 150), (345, 146), (440, 143), (530, 136), (530, 250), (400, 275), (344, 240), (326, 195)], 2)
        c = mix(c, fade(v, [(0, "bcc6de"), (.25, "e2e9f4"), (.6, "eef3fa")]), face * step(2, -2, t + w * .8))
        c = mix(c, hexc("e4ecf8"), region(q, [(452, 134), (470, 126), (540, 130), (540, 175), (470, 160)], 4))
        return gill(c, q, [(352, 98), (330, 130), (322, 172), (338, 212), (374, 240), (412, 248)], "ffffff", "5470b0", 2.6)
    m = f.jaw([(426, 166, 1), (446, 158), (466, 150), (540, 138, 1), (540, 184, 1), (472, 188), (452, 183), (436, 175)], .36, small=.64, lick=(.46, .44))
    m.steep, m.half_way = .85, (.5, .8)
    f.body(colour, m, shine=[(252, 98, 11), (232, 108, 8), (272, 90, 8), (440, 106, 5)], lips="f4f8fd", lipw=.06, tris=2400)
    r = dict(streak="d89000", light="fff2a0", k=.7)
    y = ["2c4c98", "e8b81c", "ffd21c", "ffe04c"]
    f.fin("tail", "Tail", f.rays([(0, "2454b4"), (.35, "2f62c4"), (.60, "f0bc1c"), (1, "ffd830")], (135, 200), 11, streak="1f3c80", k=.6, light="fff2a0"), "tail", points=42, sharp=100, thick=.16)
    f.fin("dorsal_front", "Fin", f.rays(y, (320, 110), 12, **r), points=30, sharp=100)
    f.fin("dorsal_rear", "FinB", f.rays(["f0b81c", "ffd21c", "ffe04c"], (240, 130), 11, **r), points=30, sharp=100)
    f.fin("anal", "FinC", f.rays(["f0b81c", "ffd21c", "ffe04c"], (245, 235), 11, **r), "down", points=30, sharp=100)
    f.fin("finlets_top", "FinD", f.rays(["f0b81c", "ffd21c"], (180, 190), 9, **r), points=40, small=True, sharp=120, count=1, deg=3)
    f.fin("finlets_bottom", "FinE", f.rays(["f0b81c", "ffd21c"], (180, 200), 9, **r), "down", points=36, small=True, sharp=120, count=1, deg=3)
    f.fin("pelvic_near", "Belly", f.rays(["f0b81c", "ffd21c", "ffe04c"], (360, 250), 11, **r), "pelvic", points=26, small=True, sharp=100)
    f.fin("pectoral_near", "Side", f.rays(["2c4c98", "e8b41c", "ffd21c", "ffe04c"], (335, 190), 11, **r), "side", points=32, sharp=100)
    f.eyes()
    return f.done()


# ---- fish that are bent on their icons

def sailfish():
    outline = [(113, 386), (102, 356), (108, 302), (128, 258), (168, 211), (222, 166), (276, 135), (323, 125), (364, 127), (398, 122), (440, 102), (492, 77), (498, 82), (486, 91), (460, 108), (432, 128), (412, 146), (403, 170), (390, 194), (364, 212), (323, 238), (270, 258), (222, 285), (182, 302), (152, 322), (135, 346), (139, 363)]
    mid = [(124, 378), (120, 345), (134, 304), (160, 268), (200, 233), (250, 202), (300, 184), (340, 168), (385, 146), (435, 116), (496, 80)]
    f = Arc("sailfish", "1b2060", mid, 88, [(0, .55), (.3, .66), (.55, .74), (.75, .80), (1, 1.0)], 1.5, 5.0, outline=outline, ends=(.08, .03), spine=(.52, 12), glide=.6, blink=3.2, long=1.14)

    def colour(q, v, p):
        c = fade(v, [(0, "e4d8e0"), (.18, "f8efe8"), (.38, "fff8ee"), (.43, "ffcf14"), (.56, "ffd61c"), (.60, "2f8cf0"), (.8, "1f6cdc"), (1, "2a86e8")])
        x = (p[..., 0] - f.x0) / (f.x1 - f.x0)
        bar = 1 - step(.16, .24, np.abs((x * 22) % 1 - .5))
        c = mix(c, hexc("1a50b8"), bar * step(.56, .62, v) * step(.60, .55, x) * .6)
        bill = step(.70, .76, x)
        c = mix(c, fade(v, [(0, "f0e4e4"), (.45, "f6f0ee"), (.62, "9ccaf4"), (1, "3c90e8")]), bill)
        face = region(q, [(292, 215), (292, 180), (306, 150), (330, 140), (372, 142), (440, 118), (440, 200), (360, 225), (316, 232)], 3) * step(.62, .5, v)
        c = mix(c, hexc("fdf6f0"), face)
        c = mix(c, hexc("ffd21c"), stroke(q, [(296, 180), (308, 168), (322, 160)], [6, 7, 3], 2) * step(.40, .46, v))
        return gill(c, q, [(316, 134), (298, 156), (290, 184), (298, 210), (320, 228)], "cfe8ff", "3c66b8", 2.2)
    m = f.jaw([(350, 182, 1), (364, 172), (384, 162), (430, 140, 1), (434, 148, 1), (412, 162), (397, 176), (378, 190), (362, 188)], .30, small=1.0, smile=.0, meet=1.0, seam=None, lick=(.30, .26))
    m.ends = [f.T.one(x, y)[0] for x, y in ((378, 166), (394, 160), (386, 168), (404, 160))]
    f.body(colour, m, shine=[(316, 134, 6), (298, 140, 4), (344, 132, 4)], lips="fff4ee", lipw=.04, tongue="ff6a4c", tris=2600)
    r = dict(streak="1a2f9c", light="7cc4ff", k=.7)
    rng = np.random.default_rng(5)
    dot = [(rng.uniform(60, 300), rng.uniform(50, 280), rng.uniform(3, 7)) for _ in range(34)]
    sail = lambda c, q, d, a: mix(mix(c, hexc("2ea0ff"), ovals(q, dot, 3) * .55), hexc("1c1480"), step(.30, .02, a) * .5)
    f.fin("sail", "Sail", f.rays([(0, "2a1c98"), (.45, "3422cc"), (.72, "2c50ee"), (.9, "26a0fa"), (1, "2cb4ff")], (340, 330), 22, over=sail, streak="a8d4ff", k=.75, w=.055, run=(.08, .99)), points=72, count=4, deg=4, thick=.10, sharp=120)
    f.fin("tail", "Tail", f.rays(["2458dc", "2f78f0", "48a8ff"], (125, 350), 10, **r), "tail", points=44, sharp=100)
    f.fin("dorsal_rear", "FinB", f.rays(["2458dc", "2f78f0", "48a8ff"], (120, 330), 9, **r), points=22, small=True, sharp=100, count=1)
    f.fin("anal_front", "FinC", f.rays(["2458dc", "2f78f0", "48a8ff"], (215, 270), 9, **r), "down", points=22, small=True, sharp=100, count=1)
    f.fin("anal_rear", "FinD", f.rays(["2458dc", "2f78f0"], (150, 315), 9, **r), "down", points=18, small=True, sharp=100, count=1)
    f.fin("pelvic", "Belly", f.rays(["2458dc", "2f78f0", "48a8ff"], (320, 225), 10, **r), "pelvic", points=28, sharp=100)
    f.fin("pectoral_near", "Side", f.rays(["1f50cc", "2f78f0", "48a8ff"], (310, 228), 9, **r), "side", points=28, sharp=100)
    f.eyes()
    return f.done()


def swordfish():
    mid = [(106, 338), (98, 298), (118, 256), (160, 228), (215, 207), (270, 194), (320, 180), (365, 156), (420, 128), (495, 97)]
    f = Arc("swordfish", "241440", mid, 92, [(0, .55), (.3, .68), (.55, .78), (.72, .82), (1, 1.0)], 1.4, 4.6, ends=(.08, .03), spine=(.52, 12), glide=.6, blink=3.4, long=1.14)
    bars = [[(112, 230), (113, 246), (122, 268)], [(146, 190), (144, 214), (156, 246)], [(194, 164), (184, 190), (196, 230)]]

    def colour(q, v, p):
        x = (p[..., 0] - f.x0) / (f.x1 - f.x0)
        c = fade(v, [(0, "ecd6d2"), (.16, "fbeee2"), (.40, "fff6ea"), (.44, "2768d8"), (.62, "2a74e4"), (.85, "3c92f4"), (1, "58a8fa")])
        c = mix(c, hexc("2f7cec"), region(q, [(162, 262), (190, 242), (230, 236), (258, 236), (250, 256), (200, 262)], 2))
        for b in bars:
            c = mix(c, hexc("ffd02c"), stroke(q, b, [1, 4, 1]))
        face = region(q, [(232, 190), (246, 174), (300, 172), (340, 170), (380, 158), (440, 128), (440, 220), (330, 262), (262, 258), (236, 226)], 3)
        c = mix(c, hexc("fff2e6"), face)
        c = mix(c, fade(v, [(0, "f0dcd8"), (.42, "f6e8e4"), (.52, "8cc4fa"), (1, "3c94f4")]), step(.74, .80, x))
        return gill(c, q, [(252, 134), (226, 158), (220, 192), (232, 224), (256, 246)], "a8d8ff", "3a5cb0", 2.6)
    m = f.jaw([(326, 192, 1), (344, 188), (366, 180), (430, 158, 1), (440, 196, 1), (372, 204), (354, 212), (338, 208)], .30, small=1.0, smile=.0, meet=.85, seam=None, lick=(.40, .4))
    f.body(colour, m, shine=[(318, 136, 7), (340, 139, 5), (300, 134, 4), (216, 152, 6)], lips="fff2e6", lipw=.04, tongue="ff6a4c", tris=2600)
    r = dict(streak="1c4cb0", light="9cd0ff", k=.7)
    rng = np.random.default_rng(8)
    gold = [(256, 96, 40, 24, 60), (214, 128, 32, 18, 60), (176, 158, 28, 16, 60), (130, 196, 24, 13, 60), (108, 224, 20, 11, 70), (90, 250, 10, 10), (286, 116, 22, 18)]
    paint = lambda c, q, d, a: mix(c, hexc("ffcb1c"), ovals(warp(q, 5, 13), gold, 2))
    f.fin("dorsal", "Fin", f.rays(["2c74e4", "3488f4", "3c94fa"], (330, 300), 18, over=paint, streak="1f50b4", k=.75), points=64, count=4, deg=4, sharp=115, thick=.12)
    f.fin("tail", "Tail", f.rays(["2c74e4", "2468d8", "2f7cec"], (110, 300), 8, **r), "tail", points=40, sharp=100, thick=.16)
    f.fin("anal", "FinC", f.rays(["f4b41c", "ffd02c"], (140, 280), 8, streak="c88400"), "down", points=20, small=True, sharp=100, count=1)
    f.fin("pectoral_near", "Side", f.rays(["6cb0f8", "8cc8fc", "a4d8ff"], (260, 245), 8, streak="3c7cd0", light="d8f0ff", k=.6), "side", points=30, sharp=100, side=(.90, -.42, .02), tilt=-.30)
    f.eyes()
    return f.done()


def dolphin():
    mid = [(106, 398), (94, 335), (102, 288), (118, 248), (145, 215), (185, 185), (235, 157), (290, 138), (345, 126), (400, 120), (476, 118)]
    f = Arc("dolphin", "241a4e", mid, 100, [(0, .66), (.3, .78), (.6, .82), (.78, .84), (.88, .74), (1, .82)], 1.0, 4.2, up=True, twist=-50, ends=(.08, .10), spine=(.56, 10), glide=.6, blink=3.0, bob=.14, long=1.12,
            outline=[(80, 366), (59, 313), (54, 263), (62, 206), (87, 156), (123, 114), (176, 64), (226, 37), (283, 19), (325, 17), (372, 31), (406, 57), (426, 93), (456, 98), (480, 108), (488, 126), (482, 146), (462, 164), (436, 184), (406, 208), (372, 226), (254, 263), (197, 284), (151, 309), (130, 348), (130, 405)])
    white = [(130, 395), (110, 372), (96, 330), (104, 270), (128, 224), (165, 200), (200, 196), (232, 214), (262, 206), (300, 184), (338, 158), (358, 146), (378, 150), (420, 150), (480, 146), (490, 240), (330, 300), (200, 330), (150, 400)]

    def colour(q, v, p):
        c = fade(v, [(0, "4c94e4"), (.4, "5499e8"), (.75, "5ca2ee"), (1, "78b8f8")])
        c = mix(c, fade(v, [(0, "f0d4cc"), (.25, "fbe8da"), (.5, "fff4e6")]), region(q, white, 1.6) * step(f.x0 + .25, f.x0 + .5, p[..., 0]))
        c = mix(c, hexc("e4f4ff"), stroke(q, [(206, 84), (232, 66), (266, 51), (304, 42)], [3, 9, 10, 3], 2) * .8)
        c = mix(c, hexc("a4d4fc"), stroke(q, [(392, 100), (430, 96), (460, 102)], [2, 5, 2], 4) * .6)
        return mix(c, hexc("3f7cd0"), stroke(q, [(420, 84), (404, 98), (394, 118)], [1, 3, 1], 3) * .6)
    m = f.jaw([(357, 141, 1), (376, 142), (408, 143), (450, 138), (540, 131, 1), (540, 143, 1), (482, 145), (452, 158), (412, 174), (380, 168)], .30, small=.92, smile=.03, meet=.9, seam=(-.05, -.02), lick=(.42, .44))
    m.steep, m.half_way = .8, (.3, .5, .7, .85)
    f.body(colour, m, shine=[(178, 98, 7)], lips="fdf0e4", lipw=.03, tongue="ff6a4c", tris=2800, rim_tris=1100)
    f.fin("dorsal", "Fin", plain(f.ink, ["4a90e2", "4a8ade", "4484da"], "90c8fc"), points=30, thick=.26, deg=3)
    f.fin("pectoral_near", "Side", plain(f.ink, ["5aa0ec", "7cbcf8", "88c4fc"], "b8e0ff"), "side", points=30, thick=.24, deg=11, side=(.90, -.42, .02), tilt=-.42, root=[(205, 196), (268, 200)])
    # the flukes lie flat, and beat up and down
    F = [(.18, .10), (-.10, .30), (-.42, .78), (-.86, 1.18), (-1.12, 1.16), (-1.16, .92), (-1.02, .48), (-.80, .12), (-.74, 0)]
    F = F + [(x, -y) for x, y in F[-2::-1]]
    z = held(f.top)(f.x0 + .1) * .5 + held(f.low)(f.x0 + .1) * .5
    f.s.fin("Tail", f.spot(), F, plain(f.ink, ["4a90e2", "5a9eec", "70b2f6"], "a8d8ff"), (f.x0 + .16, 0, z), u=(1, 0, 0), v=(0, 1, 0), root=(0, 0), thick=.20, points=48, count=2, tip=(-1.0, 0), band=.07,
            swing=lambda e: lambda i: [(Y, 14, 1, 0, 2.3 + .6 * i)])
    f.eyes()
    return f.done()


def hammerhead():
    ink = "2c0f34"
    zh = .20  # the height of the hammer

    def whole(p):
        x, y, z = p[..., 0], np.abs(p[..., 1]), p[..., 2]
        body = loft(p, -2.45, 1.42, [(-2.45, .13), (-1.8, .30), (-.9, .58), (0, .72), (.8, .66), (1.42, .50)], [(-2.45, -.10), (-1.8, -.26), (-.9, -.60), (0, -.84), (.7, -.80), (1.42, -.46)],
                    [(-2.45, .11), (-1.8, .27), (-.9, .60), (0, .80), (.7, .78), (1.42, .60)], 2.05, (.06, .22))
        t = np.clip(y, 0, 1.22)
        back_ = .20 * (t / 1.22) ** 2  # its ends sweep back a little
        q = np.stack([x - 1.16 + back_, y - t, z - zh - .07 * (1 - (t / 1.22) ** 2)], -1)
        big = .40 + .05 * (t / 1.22) ** 3
        bar = (np.linalg.norm(q / np.stack([big, big, big * .98], -1), axis=-1) - 1) * big
        return blend(body, bar, .20)
    f = Free("hammerhead", ink, (290, 150), 100, whole, (-2.5, 1.6, 1.75, -.9, .8), 1.15, 3.6, glide=.5, blink=3.3, bob=.08)
    s = f.s
    s.rig.spine([.15, -.65, -1.35, -1.95], [4, 8, 12, 15], .55, head=6, roll=4)
    sp = [(-.55, .30, .13), (-.95, .24, .10), (-.20, .40, .10), (-1.25, .16, .07), (.12, .24, .07)]

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        blue = fade(z, [(-.5, "4a50a8"), (0, "545cb8"), (.45, "5f69c6"), (.70, "8490e0")])
        S = np.max([1 - step(.88, 1.06, np.hypot((x - b) / r, (z - g) / r / .85)) for b, g, r in sp], 0) * step(.2, .3, y)
        blue = mix(blue, hexc("8f9ae6"), S * .9)
        cream = fade(z, [(-.85, "dccbe6"), (-.55, "f2e4e6"), (-.2, "fdf0e6"), (.4, "fff6ea")])
        side = z - (-.30 + .05 * np.sin(x * 5) + .30 * step(.3, 1.0, x))
        cap = z - (.42 - .09 * np.cos(y * 4.4))  # the blue brow over the face
        front = step(.92, 1.02, x + .30 * step(.7, 1.3, y))
        t = side * (1 - front) + np.where(x > .8, cap, side) * front
        c = mix(cream, blue, step(-.015, .015, t))
        for g in (.52, .36, .20):  # gills
            c = mix(c, hexc("3c3f92"), (1 - step(.015, .035, np.abs(x - g + .10 * np.cos(z * 4)))) * step(-.34, -.28, z) * step(.12, .04, z) * step(.5, .6, y) * .8)
        return c
    m = f.grin(.02, .95, start=.5)
    m.steep, m.half_way = .8, (.3, .5, .7, .85)
    f.body(colour, m, cheek=(1.42, .64, .02, .165), shine=[], tongue="fb6a58", step_=.042, tris=3400, rim_tris=1500, high=.2, ahead=.2)
    cols, hi = ["4a50a8", "525ab4", "5a63be"], "8c97e4"
    at = lambda i: [(Z, 14, 1, 0, 2.7 + .6 * i)]
    s.fin("Tail", f.spot(), [(.24, .10), (-.12, .40), (-.50, .92), (-.92, 1.26), (-1.06, 1.20), (-.92, .72), (-.70, .22), (-.66, .02), (-.80, -.30), (-.90, -.66), (-.78, -.70), (-.42, -.48), (-.05, -.22), (.24, -.12)], plain(ink, cols, hi), (-2.30, 0, .02), root=(.1, 0), thick=.20, points=54, count=2, tip=(-.9, .2), band=.07, swing=lambda e: at)
    s.fin("Fin", f.spot(), [(.42, -.12), (.12, .30), (-.28, .72), (-.62, .92), (-.74, .84), (-.62, .42), (-.52, .05), (-.50, -.14)], plain(ink, cols, hi), (-.25, 0, .66), root=(0, -.1), thick=.24, points=34, count=2, tip=(-.6, .85), band=.07, swing=lambda e: lambda i: [(X, 5, 1, 0, .8 + .8 * i)])
    s.fin("Side", f.spot(), [(.34, .06), (.02, .14), (-.34, .04), (-.62, -.36), (-.86, -.88), (-.84, -1.04), (-.66, -1.02), (-.22, -.70), (.18, -.30), (.36, -.06)], plain(ink, cols, hi, "f6ecf0"), (.15, .70, -.34), u=(.80, -.58, .10), v=(-.10, -.30, .94), root=(.05, 0), thick=.22, points=44, both=True, count=2, tip=(-.76, -.95), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), 10, 1, 0, .8 * i), (Y, 6, 1, 0, 1 + .8 * i)])
    s.fin("Belly", f.spot(True), [(.16, .08), (-.06, .10), (-.30, -.12), (-.44, -.40), (-.22, -.38), (.10, -.14)], plain(ink, cols, hi), (-1.15, .22, -.42), u=(1, 0, 0), v=(0, -.5, .85), root=(0, 0), thick=.12, points=22, both=True, count=1, swing=lambda e: lambda i: [((e, 0, 0), 8, 1, 0, 1.5)])
    s.fin("FinB", f.spot(True), [(.16, -.08), (-.06, .12), (-.34, .26), (-.36, .10), (-.22, -.10)], plain(ink, cols, hi), (-1.55, 0, .36), root=(0, 0), thick=.12, points=20, count=1, tip=(-.3, .2), band=.07, swing=lambda e: lambda i: [(X, 5, 1, 0, 1.6)])
    f.eyes(at=(1.17, .24, .27), look=(.70, .71, .08), turn=.45, bulge=.42, rise=-.24)
    return f.done()


# ---- fish of other shapes

def sunfish():
    f = Icon("sunfish", "1c3468", 0, 124, [(0, .40), (.3, .50), (.6, .56), (.85, .60), (1, .66)], .8, 1.9, ends=(.22, .26), spine=(.30, 4), glide=.4, blink=3.6, bob=.10,
             outline=[(83, 277), (92, 213), (122, 156), (172, 128), (243, 120), (300, 126), (350, 148), (386, 177), (406, 204), (414, 234), (412, 268), (404, 306), (385, 348), (350, 384), (300, 407), (232, 416), (172, 405), (122, 377), (94, 327)])
    sp = [(182, 122, 12, 11), (234, 116, 8, 8), (288, 103, 13, 11), (258, 124, 10, 8), (188, 248, 12, 10), (132, 146, 8, 12), (176, 166, 8, 6), (152, 228, 9, 7), (157, 362, 9, 9), (190, 398, 10, 9), (238, 392, 14, 12), (282, 424, 17, 14), (326, 440, 11, 8), (240, 450, 14, 10), (196, 446, 10, 8), (160, 426, 9, 8), (280, 464, 10, 6), (142, 390, 6, 6), (236, 98, 6, 5), (330, 96, 5, 4)]
    sp = [(a, 120 + (b - 90) * .78, c, d) for a, b, c, d in sp]
    big = [(187, 247, 27, 25), (258, 207, 14, 13), (237, 196, 11, 12), (132, 292, 15, 20), (176, 310, 11, 11), (240, 246, 13, 12), (203, 355, 9, 9)]

    def colour(q, v, p):
        c = fade(v, [(0, "c3d2ea"), (.18, "a6bbdf"), (.45, "839fd0"), (.72, "6a88c0"), (.92, "5a78b2"), (1, "8db4e2")])
        w = warp(q, 3, 21)
        c = mix(c, hexc("c2d0ea"), ovals(w, sp, 1.6) * .85)
        c = mix(c, hexc("9fb6de"), ovals(w, big, 1.6) * .8)
        face = region(warp(q, 5, 17), [(352, 218), (366, 200), (384, 196), (440, 190), (440, 340), (380, 350), (352, 392), (322, 396), (306, 372), (308, 338), (330, 318), (334, 290), (318, 262), (330, 240)], 2)
        return mix(c, hexc("f1f4fa"), face)
    m = f.jaw([(362, 223, 1), (376, 218), (392, 216), (440, 208, 1), (440, 244, 1), (398, 252), (382, 246), (370, 236)], .34, small=.72, lick=(.5, .5))
    m.steep, m.half_way = .8, (.5, .8)
    f.body(colour, m, shine=[(346, 152, 11), (330, 148, 12), (314, 146, 8), (366, 165, 4)], lips="e4e9f4", lipw=.05, tris=2600, rim_tris=1100)
    r = dict(streak="a9c0e6", light=None, k=.75, w=.07)
    balls = [(82, 164, 30), (56, 217, 38), (54, 289, 41), (72, 354, 36), (108, 396, 27)]

    def bubbles(q, d, a):
        near = np.min([np.hypot(q[..., 0] - x, q[..., 1] - y) / k for x, y, k in balls], 0)
        c = fade(near, [(0, "b4c8ea"), (.55, "93add9"), (.95, "6d8bc4"), (1.25, "5672ae")])
        hi = ovals(q, [(x - k * .22, y - k * .32, k * .26, k * .20) for x, y, k in balls], 3)
        return mix(mix(c, hexc("e6effa"), hi), hexc(f.ink), 1 - step(.042, .058, d))
    f.fin("clavus", "Tail", bubbles, "tail", points=64, thick=.30, sharp=110, deg=9)
    f.fin("dorsal", "Fin", f.rays(["6a86bf", "4c69a6", "5673b0"], (190, 260), 24, **r), points=40, thick=.18, deg=17, sharp=100, lag=0)
    f.fin("anal", "FinC", f.rays(["6a86bf", "5b78b4", "7f9ccf"], (200, 290), 24, **r), "down", points=36, thick=.18, deg=17, sharp=100, lag=0)
    f.fin("pectoral_near", "Side", f.rays(["8fa9d6", "bccbe8", "e2e9f6"], (290, 268), 12, streak="6f8cc4", k=.55), "side", points=32, thick=.14)
    f.eyes()
    return f.done()


def manta_ray():
    ink = "28143c"
    mid = curve([(0, 0), (.8, .03), (1.5, .24), (2.1, .72), (2.6, 1.32)])
    tall = curve([(0, .46), (.7, .36), (1.3, .23), (2.0, .15), (2.6, .09)])
    lead = curve([(0, .95), (.6, .97), (1.1, .85), (1.7, .62), (2.25, .15), (2.6, -.45)])
    back = curve([(0, -1.20), (.5, -1.15), (1.0, -1.05), (1.6, -.98), (2.2, -.95), (2.6, -.92)])

    def whole(p):
        y = np.abs(p[..., 1])
        yy = np.clip(y, 0, 2.6)
        xc, hx = (lead(yy) + back(yy)) / 2, np.maximum((lead(yy) - back(yy)) / 2, .05)
        q = np.stack([y, p[..., 0] - xc, p[..., 2] - mid(yy)], -1)
        g = np.linspace(0, 2.6, 27)
        d = loft(q, -2.0, 2.6, [(-2.0, float(tall(0)))] + [(a, float(tall(a))) for a in g], [(-2.0, -float(tall(0)))] + [(a, -float(tall(a))) for a in g], [(-2.0, 1.05)] + [(a, float((lead(a) - back(a)) / 2)) for a in g], 2.0, (.01, .10)) * .80
        return blend(d, ball(p, (.40, 0, .06), (1.02, .98, .66)), .22)
    f = Free("manta-ray", ink, (300, 190), 104, whole, (-1.5, 1.45, 2.65, -.8, 1.9), .50, 2.8, glide=.6, blink=3.2, bob=.14)
    s, rig = f.s, f.s.rig
    rig.bones[0]["swing"] = [[[0, 1, 0], 4, 1, 0, .6, 0], [[1, 0, 0], 4, 0, .7, 1, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .14, 1, 0, 2.2])
    marks = [.80, 1.35, 1.95]
    for e in (1, -1):
        last = "Body"
        for i, y in enumerate(marks):
            last = rig.bone(f"Wing{'LR'[e < 0]}{i + 1}", last, (-.05, e * y, float(mid(y))), [((e, 0, 0), (13, 14, 14)[i], 1, 0, .65 * i, (-5, -5, -4)[i])])

    def skin(p):
        e, y, w, left = "LR"[int(p[1] < 0)], abs(p[1]), {}, 1.0
        y -= .25 * float(step(.2, -1.0, p[0]))  # the back edge follows a little later
        for i in (2, 1, 0):
            k = float(step(marks[i] - .3, marks[i] + .3, y))
            w[f"Wing{e}{i + 1}"] = left * k
            left *= 1 - k
        w["Body"] = left
        return {b: q for b, q in w.items() if q > .003}
    rig.skin = skin
    rng, sp = np.random.default_rng(6), []
    for _ in range(400):  # pale spots, more of them towards the wing tips, clear of the face
        x, y, k = rng.uniform(-.9, .9), rng.uniform(.0, 2.45), rng.uniform(.045, .105)
        if back(y) + .16 < x < lead(y) - .16 and not (x > .5 and y < .9) and all(np.hypot(x - a, y - b) > (k + c) * 1.5 + .05 for a, b, c, _ in sp):
            sp.append((x, y, k, k * rng.uniform(.7, .95)))
        if len(sp) > 32:
            break

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        t = z - mid(np.clip(y, 0, 2.6))
        low = fade(t, [(-.6, "d0cef0"), (-.35, "e8e6f8"), (-.08, "fbf8fc")])
        low = mix(low, hexc("fbe9dc"), step(1.0, 1.8, y) * step(.3, -.6, x) * .5)
        top = fade(y, [(0, "3550b4"), (.8, "3a54ba"), (1.7, "3548ac"), (2.6, "3d50b4")])
        top = mix(top, hexc("2c3f98"), step(-.1, -1.0, x) * .5)
        top = mix(top, hexc("5a86e0"), step(.36, .62, z) * step(1.1, .6, y) * .75)
        S = np.max([1 - step(.92, 1.06, np.hypot((x - b) / r_, (y - g) / k)) for b, g, r_, k in sp], 0)
        top = mix(top, hexc("a3b8f4"), S)
        line_ = -.02 + .04 * step(.6, 1.2, x) * step(.9, .3, y)
        return mix(low, top, step(line_ - .012, line_ + .012, t))
    m = f.grin(.02, .86, start=.5)
    f.body(colour, m, cheek=(1.13, -.05, .15), shine=[], tongue="fb7060", step_=.045, tris=4000, rim_tris=2100, high=.25, ahead=.2)
    r = dict(streak="2c3f98", k=.4)
    navy = lambda q, d, a: mix(fade(a, [(0, "3550b4"), (1, "4a68cc")]), hexc(ink), 1 - step(.040, .055, d))
    s.fin("Fin", f.spot(True), [(.22, -.06), (.02, .14), (-.24, .22), (-.30, .10), (-.24, -.06)], navy, (-.85, 0, .30), root=(0, 0), thick=.14, points=20, count=1, tip=(-.25, .2), band=.07, swing=lambda e: lambda i: [(X, 6, 1, 0, .8)])
    keep, rig.skin = rig.skin, lambda p: {"Body": 1.0}
    tail = lambda u, v: mix(fade(u, [(0, "3a54ba"), (1, "5a78dc")]), hexc("b4bcf0"), step(.60, .70, v) * step(.6, .2, u))
    stalk(s, "Tail", [(-.95, 0, 0), (-1.5, 0, -.05), (-2.1, 0, -.16), (-2.8, 0, -.30), (-3.4, 0, -.34)], [.17, .12, .085, .065, .04], f.spot(True), tail, lambda e: (lambda j: [ripple(6, 34, .7, .8, .9, Z)(j), ripple(6, 14, .7, 1.6, .9, Y)(j)]), n=6, rings=16, sides=8)
    horn = lambda u, v: mix(fade(u, [(0, "fbf8fc"), (.6, "eceafa"), (1, "c4c6f2")]), hexc("a8b0ee"), step(.70, .85, v) * step(.2, .5, u))
    stalk(s, "Horn", [(.36, .50, -.10), (.98, .78, -.36), (1.24, .78, -.60), (1.30, .64, -.88), (1.16, .46, -1.04)], [.16, .21, .20, .17, .13], f.spot(True), horn, lambda e: (lambda j: [ripple(3, 7, .5, .4, .8, Y)(j), ((e, 0, 0), 4, 1, 0, 1 + .4 * j)]), n=3, rings=11, sides=9, both=True, cap=.9)
    rig.skin = keep
    f.eyes(at=(1.21, .21, .22), look=(.89, .44, .14), turn=.4, bulge=.34, rise=-.10)
    return f.done()


def cells(q, seeds):
    """How far each place is from the edge between the two nearest seeds."""
    D = np.sort(np.stack([np.hypot(q[..., 0] - x, q[..., 1] - y) for x, y in seeds]), 0)
    return D[1] - D[0]


def sea_turtle():
    ink = "44200f"
    C = (-.55, 0, .02)

    def dome(p):
        d = ball(p, C, (1.42, 1.22, 1.16))
        return -blend(-d, -(-(p[..., 2] - .02)), .05)
    rim_ = lambda p: ball(p, (C[0] - .04, 0, .02), (1.62, 1.40, .20))
    belly = lambda p: ball(p, (-.35, 0, -.04), (1.35, 1.08, .44))
    neck = lambda p: rod(p, np.array([(.35, 0, -.02), (1.0, 0, .18), (1.55, 0, .50)]), np.array([.46, .46, .5]))
    head = lambda p: ball(p, (1.62, 0, .56), (.84, .86, .82))

    def whole(p):
        shell = blend(dome(p), rim_(p), .06)
        return blend(blend(blend(shell, belly(p), .04), neck(p), .06), head(p), .10)
    f = Free("sea-turtle", ink, (260, 190), 104, whole, (-2.25, 2.46, 1.45, -.6, 1.4), .42, 2.2, glide=.6, blink=3.3, bob=.16)
    s, rig = f.s, f.s.rig
    rig.bones[0]["swing"] = [[[0, 1, 0], 5, 1, 0, .4, 0], [[1, 0, 0], 3, 0, .6, 0, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .10, 1, 0, 2.2])
    plates = [(-1.55, 0), (-.95, 0), (-.30, 0), (.40, 0)] + [(x, e * y) for x, y in ((-1.35, .82), (-.62, .98), (.12, .82)) for e in (1, -1)]
    rng, spots = np.random.default_rng(12), []
    for _ in range(3000):  # green patches over the top and back of the head
        u = rng.normal(size=3)
        u /= np.linalg.norm(u)
        u[1] = abs(u[1])
        if u[2] > .10 and u[0] < .55 and u[2] * .55 - u[0] > -.12 and all(np.linalg.norm(u - w[:3]) > .36 for w in spots):
            spots.append((*u, rng.uniform(.10, .165)))

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        # head and neck
        u = (a - np.array((1.62, 0, .56))) / (.84, .86, .82)
        u = u / (np.linalg.norm(u, axis=-1, keepdims=True) + 1e-6)
        skin = fade(z, [(-.25, "e8c480"), (.05, "f8e4a0"), (.30, "f6e79c"), (.52, "d8e068"), (.9, "bcd84a"), (1.35, "cfe668")])
        S = np.max([1 - step(k * .92, k * 1.06, np.linalg.norm(u - w, axis=-1)) for *w, k in spots], 0)
        skin = mix(skin, hexc("7cb23c"), S * step(.55, .75, x))
        # the shell: green plates, yellow seams, a yellow rim
        k = np.stack([x, p[..., 1]], -1)
        e = cells(k, plates)
        g = np.random.default_rng(3).uniform(-1, 1, len(plates))
        green = fade(z, [(.1, "2c8c34"), (.5, "34a03c"), (.85, "57b83c"), (1.05, "8cd04c")])
        green = mix(green, hexc("1f7434"), step(.35, .10, e) * .55)
        green = mix(green, hexc("a4dc50"), step(.55, .85, e) * .45)
        green = mix(green, hexc("e6e65c"), 1 - step(.05, .085, e))
        ang = np.arctan2(p[..., 1], x - C[0]) * 16 / (2 * PI)
        band = fade(z, [(-.12, "f4b81c"), (.04, "ffd934"), (.18, "e2e24c"), (.3, "c8dc48")])
        band = mix(band, hexc("a8a824"), (1 - step(.05, .09, np.abs(ang - np.round(ang)))) * .9)
        out = np.hypot((x - C[0]) / 1.42, y / 1.20)
        shell = mix(green, band, step(.915, .935, out))
        shell = mix(shell, hexc("8a8418"), (1 - step(.010, .022, np.abs(out - .925))) * .55)
        under = fade(z, [(-.5, "eac084"), (-.2, "f8dca4"), (0, "fbe8b8")])
        c = mix(under, shell, step(-.10, -.07, z))
        off = np.minimum(np.minimum(dome(p), rim_(p)), belly(p))
        at_head = step(-.04, .04, off - np.minimum(head(p), neck(p)))
        c = mix(c, skin, at_head)
        edge_ = np.abs(np.minimum(dome(p), rim_(p)) - np.minimum(head(p), neck(p)))
        return mix(c, hexc(ink), (1 - step(.02, .05, edge_)) * step(-.10, -.05, z) * .85)
    m = f.grin(.47, .84, start=.5)
    f.body(colour, m, cheek=(2.17, .37, .16), shine=[], tongue="fb7060", step_=.045, tris=3800, rim_tris=1500, high=.2, ahead=.2)

    def flipper(places):
        def fn(q, d, a):
            c = mix(hexc("f8dc94"), hexc("d2dc60"), step(-.24, .02, q[..., 1] + .30 * q[..., 0] + .18))
            c = mix(c, hexc("7cb23c"), np.max([1 - step(.90, 1.08, np.hypot((q[..., 0] - x) / r1, (q[..., 1] - y) / r2)) for x, y, r1, r2 in places], 0) * step(.07, .10, d))
            return mix(c, hexc(ink), 1 - step(.042, .058, d))
        return fn
    front = [(.40, .10), (.12, .28), (-.26, .12), (-.70, -.36), (-1.06, -.98), (-1.20, -1.60), (-1.06, -1.78), (-.76, -1.68), (-.20, -1.22), (.24, -.68), (.45, -.20)]
    dots1 = [(-.02, -.10, .15, .14), (-.30, -.26, .13, .15), (.10, -.42, .13, .13), (-.20, -.62, .17, .16), (-.55, -.62, .13, .15), (-.52, -.98, .15, .14), (-.82, -1.10, .13, .15), (.24, -.16, .08, .10), (-.88, -1.44, .12, .11), (.02, -.86, .10, .09)]
    s.fin("Side", f.spot(), front, flipper(dots1), (.55, 1.00, -.02), u=(.94, -.30, .10), v=(-.08, -.52, .85), root=(0, 0), thick=.24, points=44, both=True, count=3, tip=(-1.0, -1.5), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), (20, 15, 12)[i], 1, 0, .6 * i), (Y, (8, 5, 3)[i], 1, 0, 1.3 + .6 * i)])
    hind = [(.24, .06), (.02, .18), (-.30, .10), (-.66, -.14), (-.90, -.42), (-.88, -.60), (-.62, -.62), (-.18, -.42), (.16, -.18)]
    s.fin("Belly", f.spot(), hind, flipper([(-.10, -.06, .11, .10), (-.38, -.12, .11, .11), (-.40, -.40, .10, .09), (-.66, -.36, .11, .10), (-.14, -.28, .08, .07)]), (-1.45, .78, -.06), u=(1, .05, .04), v=(.05, -.80, .55), root=(0, 0), thick=.20, points=30, both=True, count=2, tip=(-.88, -.5), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), 12, 1, 0, 1.8 + .5 * i), (Z, 6 * e, 1, 0, .9 + .5 * i)])
    s.fin("Tail", f.spot(True), [(.16, .06), (-.10, .08), (-.34, 0), (-.10, -.08), (.16, -.06)], lambda q, d, a: mix(hexc("d2dc60"), hexc(ink), 1 - step(.040, .055, d)), (-2.02, 0, -.06), u=(1, 0, 0), v=(0, 1, 0), root=(0, 0), thick=.12, points=16, count=1, tip=(-.3, 0), band=.07, swing=lambda e: lambda i: [(Z, 12, 1, 0, 1)])
    f.eyes(at=(2.25, .69, .25), look=(.88, .46, .08), turn=.4, bulge=.34, rise=-.10)
    return f.done()


def anglerfish():
    f = Icon("anglerfish", "4a1a10", 0, 112, [(0, .62), (.3, .80), (.6, .90), (.85, .94), (1, .98)], 1.1, 2.0, ends=(.14, .22), spine=(.42, 14), glide=.5, blink=3.0,
             outline=[(94, 288), (101, 255), (121, 232), (162, 191), (209, 154), (256, 133), (303, 130), (350, 146), (390, 172), (420, 204), (440, 238), (452, 268), (468, 296), (471, 326), (455, 364), (418, 398), (370, 423), (317, 437), (263, 435), (209, 420), (155, 383), (118, 336)])
    grey = [(200, 172, 14, 10), (172, 196, 12, 16), (205, 190, 10, 14), (240, 152, 24, 12)]
    pink = [(166, 235, 6, 8), (146, 262, 5, 7), (200, 235, 6, 7), (236, 330, 7, 6), (232, 362, 9, 9), (300, 362, 6, 5), (276, 340, 5, 5), (210, 392, 6, 5), (330, 152, 8, 5), (352, 160, 4, 4), (180, 372, 5, 5)]

    def colour(q, v, p):
        x = q[..., 0]
        c = fade(x, [(110, "5e2a5c"), (200, "7a3058"), (290, "a84050"), (380, "c25048"), (460, "cc5a48")])
        c = mix(c, hexc("4c2050"), step(.35, .05, v) * step(300, 180, x) * .4)
        c = mix(c, hexc("d06a78"), step(.88, 1, v) * .5)
        c = mix(c, hexc("b9688c"), ovals(q, grey, 2) * .8)
        c = mix(c, hexc("d4646c"), ovals(q, pink, 1.5))
        wave = 392 - .16 * (x - 250) + 8 * np.sin(x / 13)
        c = mix(c, fade(v, [(0, "f0883c"), (.2, "f8a04c")]), step(-1.5, 1.5, q[..., 1] - wave) * step(205, 235, x))
        lip = region(q, [(286, 306), (300, 330), (350, 348), (420, 350), (500, 335), (500, 372), (420, 378), (340, 374), (290, 346), (274, 316)], 2)
        return mix(c, hexc("f07c50"), lip * .9)
    m = f.jaw([(284, 286, 1), (302, 268), (342, 244), (400, 232), (520, 224, 1), (520, 322, 1), (410, 340), (350, 340), (304, 318)], .62, small=.80, smile=.10, meet=.60, depth=.30, lick=(.50, .55), seam=(-.13, -.10))
    m.steep, m.half_way = .85, (.3, .5, .7, .85)
    f.body(colour, m, shine=[(250, 150, 9), (270, 144, 6)], lips="ee7450", lipw=.075, inside="5c1c18", tongue="f0683c", tris=3000, rim_tris=1200)
    r = dict(streak="cc5418", light="ffd070", k=.85, w=.12)
    o = ["e06a1c", "f58a24", "ffa83a"]
    f.fin("tail", "Tail", f.rays(o, (150, 278), 10, **r), "tail", points=44, sharp=105, thick=.18)
    f.fin("dorsal", "Fin", f.rays(o, (235, 215), 13, **r), points=38, sharp=105, thick=.16)
    f.fin("anal", "FinC", f.rays(o, (170, 340), 11, **r), "down", points=28, small=True, sharp=105)
    f.fin("pelvic_near", "Belly", f.rays(o, (300, 400), 10, **r), "pelvic", points=22, small=True)
    f.fin("pectoral_near", "Side", f.rays(o, (250, 305), 11, **r), "side", points=36, sharp=105, thick=.16)
    s = f.s
    L = [(q[0], 0, q[1]) for q in f.T([(268, 160), (268, 118), (282, 74), (318, 36), (368, 22), (420, 30), (456, 54), (472, 80)])]
    stalk(s, "Lure", L, [.17, .15, .135, .125, .12, .11, .10, .11], f.spot(True), lambda u, v: mix(fade(u, [(0, "9c3c58"), (.55, "d2587c"), (.8, "d8605c"), (1, "f89a30")]), hexc("f090a8"), step(.30, .12, v) * .6), lambda e: lambda i: [ripple(5, 8, .5, 0, .8, Y, 0, 1.3)(i), ripple(5, 6, .5, 1, .8, X)(i)], n=5, rings=18, sides=8, rim=.04)
    tip = np.array((*f.T.one(478, 110)[:1], 0, f.T.one(478, 110)[1]))
    keep, s.rig.skin = s.rig.skin, lambda p: {"Lure5": 1.0}
    big = .36
    zs = np.linspace(big * .92, -big * .88, 12)
    stalk(s, "Bulb", [tip + (0, 0, z) for z in zs], [math.sqrt(big ** 2 - z * z) for z in zs], f.spot(True), lambda u, v: fade(u, [(0, "fff9c4"), (.35, "fff07a"), (.7, "ffdc34"), (1, "f4b41e")]), lambda e: lambda i: [], n=1, rings=11, sides=12, parent="Lure5", rim=.04, cap=.3)
    s.rig.skin = keep
    s.rig.extra = {"glow": [["Lure5", tip.tolist(), 1.25, 3, .8]]}
    f.eyes(at=(*f.T.one(312, 206), .27))
    # big teeth all round the mouth. The lower ones stand close against the upper lip, as an angler's do, so they still show when it is shut
    ivory = f.spot(True)
    s.sheet.paint(0, ivory, lambda u, v: fade(v, [(0, "f2d9b0"), (.25, "fbeccb"), (.7, "fffaea")]))
    m.settle(s.whole)
    cx, items = f.T.one(330, 300)[0], []

    def lip(deg, z):
        """The skin at height z, this many degrees round from the nose."""
        g, far = math.radians(deg), np.linspace(0, 3, 1500)
        P = np.stack([cx + far * math.cos(g), far * math.sin(g), 0 * far + z], -1)
        return P[np.nonzero(s.whole(P) < 0)[0].max()]

    def edge(deg, line_):
        """A place on a lip, or on the shut mouth's line."""
        z = f.T.one(330, 300)[1]
        for _ in range(12):
            p = lip(deg, z)
            z = float(np.interp(p[0], m.at, line_)) + p[2] - float(m.height(p))
        return lip(deg, z)
    # the lower lip is a thick roll that juts out a little, and the lower teeth grow out of the middle of it
    gum = f.spot(True)
    s.sheet.paint(0, gum, lambda u, v: fade(v, [(0, "f79a6c"), (.3, "f07c50"), (1, "e2683e")]))

    def root(deg, line_, down):
        g = math.radians(deg)
        return edge(abs(deg), line_) * (1, math.copysign(1, deg) if abs(deg) > 1e-6 else 0, 1) + np.array((math.cos(g), math.sin(g), 0)) * .02 - (0, 0, down)
    turns = np.linspace(-84, 84, 29)
    C = np.array([root(g, m.low, .055) for g in turns])
    hold = s.jaw(C, s.rig.skin, m)
    R = .012 + .10 * np.sqrt(np.clip(1 - (turns / 84) ** 2, 0, 1)) ** .45
    th = np.linspace(0, 2 * PI, 9)
    for grow, ink in ((0, False), (.026, True)):
        P = np.stack([c + np.outer(np.cos(th), (math.cos(math.radians(g)), math.sin(math.radians(g)), 0)) * (r + grow) + np.outer(np.sin(th), (0, 0, 1)) * (r * .95 + grow) for c, g, r in zip(C, turns, R)])
        P[:, -1] = P[:, 0]
        U = np.repeat(np.linspace(.05, .95, len(C))[:, None], len(th), 1)
        V = np.repeat((.5 - .45 * np.sin(th))[None], len(C), 0)
        s.rig.grid(P, U * 0 + .5 if ink else U, V * 0 + .5 if ink else V, 0, ink_box(1) if ink else gum, flip=not ink, weigh=lambda i, j, p: hold[i])
    for up, places in ((True, ((13, .115, .30), (38, .125, .34), (62, .105, .27))), (False, ((0, .10, .24), (26, .115, .32), (50, .10, .28)))):
        for deg, w, h in places:
            shut = edge(deg, m.line)
            d = lip(deg, shut[2] + (h if up else -h)) - shut  # it follows the skin of the shut mouth
            out = np.array((math.cos(math.radians(deg)), math.sin(math.radians(deg)), 0))
            p = root(deg, m.low, .035) - out * (.05 + .00022 * deg) if up else edge(deg, m.top) - out * .05 + (0, 0, .05)
            if deg == 0:
                p[1] = d[1] = 0
            items.append((tuple(p), tuple(d + out * (.055 + .0004 * deg if up else -.02)), w, h + .10 if up else h + .05))
    s.teeth(items, box=ivory, fine=True)
    return f.done()


SCULPTED = {**SCULPTED, "sunfish": sunfish, "manta-ray": manta_ray, "sea-turtle": sea_turtle, "anglerfish": anglerfish, "hammerhead": hammerhead, "mahi-mahi": mahi_mahi, "barracuda": barracuda, "bluefin-tuna": bluefin_tuna, "sailfish": sailfish, "swordfish": swordfish, "dolphin": dolphin}
