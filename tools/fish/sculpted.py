"""The sculpted fish, one function each. Side views were drawn over the icons in assets/art/icons (`Trace` turns icon pixels into studs)."""
from sculpt import *

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
WHITE = "fffaf5"


class Trace:
    """Icon pixels to fish space: x and z in studs, level. deg: how far the icon's fish points up."""

    def __init__(self, cx, cy, px, deg=0):
        self.c, self.k, self.a = (cx, cy), 1 / px, math.radians(deg)

    def __call__(self, pts):
        out = []
        for q in pts:
            x, z = (q[0] - self.c[0]) * self.k, -(q[1] - self.c[1]) * self.k
            c, s = math.cos(self.a), math.sin(self.a)
            out.append((x * c + z * s, z * c - x * s, *q[2:]))
        return out

    def one(self, x, y):
        return self([(x, y)])[0]


def tone(like, col):
    return np.broadcast_to(hexc(col), like.shape + (3,)).copy()


def fade(k, cols):
    """Colours along k from a list of (place, colour)."""
    c = tone(k, cols[0][1])
    for (a, _), (b, col) in zip(cols[:-1], cols[1:]):
        c = mix(c, hexc(col), step(a, b, k))
    return c


def finpaint(root, tip, rim, streak=None, n=8, edge=.07, k=.8, centre=(0, 0), light=None, inner=None, waves=0.0):
    """Root to tip colour, soft rays out of `centre`, and a rim along the edge."""
    def fn(q, d, a):
        c = mix(tone(a, root), hexc(tip), step(.1, .9, a))
        g = np.arctan2(q[..., 1] - centre[1], q[..., 0] - centre[0]) * n / PI
        g = g + waves * np.sin(a * 9)
        if light:
            c = mix(c, hexc(light), (1 - step(.10, .34, np.abs(g - np.round(g) - .28))) * step(.25, .7, a) * .5)
        if streak:
            c = mix(c, hexc(streak), (1 - step(.05, .13, np.abs(g - np.round(g)))) * step(.12, .3, a) * k)
        if inner:
            c = mix(c, hexc(inner), (1 - step(edge * 1.5, edge * 2.0, d)) * .8)
        return mix(c, hexc(rim), 1 - step(edge * .8, edge * 1.1, d))
    return fn


def blush(c, p, at, r, col="ff8f8f", k=.95):
    """The pink cheek with its two little lights."""
    x, y, z = at
    d = np.sqrt((p[..., 0] - x) ** 2 + ((p[..., 1] - y) * .7) ** 2 + ((p[..., 2] - z) * 1.22) ** 2)
    c = mix(c, hexc(col), (1 - step(r * .90, r * 1.02, d)) * k)
    return mix(c, hexc("fff0ec"), dots(p, [(x - r * .36, y, z + r * .34, r * .17), (x + r * .16, y, z + r * .36, r * .13)], .015))


def swing(ax, deg, rate=1, lag=0, twist=None):
    return lambda s: (lambda i: [(tuple(np.array(ax) * (s, 1, s)) if ax != Y else Y, deg * (1 + .4 * i), rate, 0, lag + .8 * i)] + ([(twist[0], twist[1] * (s if twist[0] != Y else 1), rate, 0, lag + 1.2 + .8 * i)] if twist else []))


def ripple(n, reach, lag, start=0.0, grow=.8, ax=Z, beats=1, speed=0.0):
    """A wave running down a chain of n bones: the end of bone i turns `reach` * ((i + 1) / n) ** grow degrees from the rest pose, `lag`
    radians after the bone before it. Each bone only gets what differs from the one before, so the wave travels and nothing swings as a plate."""
    P = [0] + [reach * ((i + 1) / n) ** grow * np.exp(-1j * (start + lag * i)) for i in range(n)]
    D = np.diff(P)
    return lambda i: (ax, float(abs(D[i])), beats, speed, float(-np.angle(D[i])))


def clownfish():
    ink = "4a1914"
    s = Sculpt(1.25, 2.5, ink, glide=.55, mouth=(.75, .3, 2.6), bob=.1, blink=2.9)
    s.rig.spine([.05, -.6, -1.15], [6, 10, 14], .55, head=8, roll=4)
    whole = lambda p: loft(p, -1.62, 1.42, [(-1.62, .42), (-1.1, .68), (-.4, 1.02), (.35, 1.16), (.95, 1.02), (1.42, .62)],
                           [(-1.62, -.38), (-1.1, -.62), (-.4, -.94), (.4, -1.06), (1.0, -.92), (1.42, -.52)],
                           [(-1.62, .20), (-1.1, .42), (-.4, .80), (.35, 1.06), (.9, 1.06), (1.42, .72)], 2.1, (.16, .42))
    m = Mouth(s, "front", [(-.24, .02), (0, -.03), (.24, .02), (.27, -.03), (.19, -.25), (0, -.36), (-.19, -.25), (-.27, -.03)], depth=.20, lip=0,
              tongue=((1.16, 0, -.33), (.18, .17, .13)), start=.7, reach=.35)

    def paint(p, n):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        c = fade(z, [(-1.0, "f2640a"), (-.35, "ff8413"), (.6, "ff9a1f"), (1.1, "ffa62e")])
        for x0, w, bow in ((.22, .22, .20), (-.70, .17, .10), (-1.43, .10, .02)):
            d = np.abs(x - (x0 + bow * (1 - (z / 1.1) ** 2)))
            c = mix(c, hexc(ink), 1 - step(w + .055, w + .075, d))
            c = mix(c, fade(z, [(-1.0, "e4d5ea"), (-.2, "fbf4f4"), (.4, WHITE)]), 1 - step(w - .01, w + .012, d))
        c = mix(c, hexc("fff0cf"), dots(p, [(.86, .50, .93, .115), (1.03, .26, .93, .06), (.62, .80, .80, .085), (1.18, .20, .80, .035)], .02) * .95)
        c = blush(c, p, (.98, .84, -.20), .20)
        return m.paint(c, p, whole, ink, edge=.034, inside="7d1f22")
    s.body(whole, (-1.8, 0, -1.3), (1.6, 1.25, 1.35), paint, m, skin=None)
    fp = lambda n, c: finpaint("ff7d0c", "ff9c22", ink, "f06206", n, .125, centre=c)
    s.fin("Fin", FIN[0], [(.62, -.05), (.55, .32), (.25, .66), (-.15, .72), (-.48, .48), (-.52, .1), (-.3, -.22), (.2, -.2)], fp(9, (.1, -.3)), (.15, 0, 1.0), root=(.05, -.1), thick=.2, swing=swing(X, 7, 1, .6))
    s.fin("FinB", FIN[1], [(.36, -.02), (.22, .34), (-.12, .52), (-.46, .42), (-.58, .1), (-.42, -.2), (0, -.25)], fp(9, (.1, -.3)), (-.88, 0, .72), root=(0, -.1), thick=.17, swing=swing(X, 9, 1, 1.4))
    s.fin("FinC", FIN[5], [(.36, .02), (.22, -.32), (-.12, -.52), (-.46, -.44), (-.60, -.12), (-.42, .2), (0, .25)], fp(9, (.1, .3)), (-.82, 0, -.70), root=(0, .1), thick=.17, swing=swing(X, -9, 1, 1.4))
    s.fin("Tail", FIN[2], [(.12, -.2), (-.12, -.5), (-.55, -.76), (-.95, -.62), (-1.14, 0), (-.95, .62), (-.55, .76), (-.12, .5), (.12, .2)], fp(8, (.35, 0)), (-1.55, 0, .02), root=(.05, 0), thick=.22,
          swing=lambda s_: (lambda i: [(Z, 15, 1, 0, 2.2 + .6 * i)]), count=3, tip=(-1.1, 0))
    s.fin("Side", FIN[3], [(.1, .13), (-.16, .42), (-.55, .48), (-.86, .22), (-.88, -.18), (-.6, -.46), (-.2, -.42), (.08, -.14)], fp(8, (.25, 0)), (.02, .93, -.25), u=(.78, -.62, .06), v=(0, .05, 1), root=(.05, 0), thick=.17, both=True,
          swing=lambda q: (lambda i: [((0, 0, q), 20 * (.75 if i else 1), 1.5, 0, .9 * i, 8 * (not i)), ((-q, 0, 0), 12, 1.5, 0, 1.2 + .9 * i)]), tip=(-.86, 0))
    s.fin("Belly", FIN[4], [(.2, .12), (.26, -.2), (.1, -.52), (-.22, -.62), (-.46, -.42), (-.36, -.08), (-.15, .15)], fp(8, (0, .3)), (.42, .42, -.86), u=(1, -.15, 0), v=(.1, -.42, 1), root=(0, .05), thick=.15, both=True,
          swing=lambda q: (lambda i: [((q, 0, 0), 13, 1, 0, 1), (Y, 10, 1, 0, 2)]), count=1)
    s.eyes(1.08, .22, .285, look=(.86, .60, .06), turn=.5)
    return s.done()


def salmon():
    ink = "2b2350"
    T = Trace(262, 128, 104, 17)
    s = Sculpt(1.5, 3.4, ink, glide=.5, mouth=(.72, .3, 1.9), bob=.08)
    s.rig.spine([.2, -.55, -1.2, -1.75], [4, 8, 12, 15], .55, head=6, roll=4)
    side = lambda pts: sorted((q[0], q[1]) for q in T(pts))
    top = side([(80, 178), (98, 166), (118, 156), (155, 114), (202, 77), (256, 50), (310, 35), (370, 30), (424, 31), (468, 42), (482, 49)])
    low = side([(80, 210), (108, 214), (145, 213), (189, 224), (243, 228), (296, 221), (337, 211), (377, 196), (418, 174), (455, 148), (484, 122)])
    x0, x1 = max(top[0][0], low[0][0]) - .02, T.one(497, 82)[0]
    whole = lambda p: loft(p, x0, x1, top, low, [(x0, .13), (-1.5, .24), (-.8, .50), (.2, .72), (1.0, .66), (1.6, .48), (x1, .36)], 2.05, (.06, .20))
    m = Mouth(s, "side", T([(430, 98, 1), (447, 87), (472, 78), (530, 66, 1), (530, 100, 1), (488, 104), (466, 116), (446, 114)]), depth=.42, lip=.045, wide=.075, meet=.8, smile=.13, half=.5, gum=.10,
              tongue=((*[T.one(470, 110)[0], 0], T.one(470, 110)[1]), (.30, .22, .10)), reach=.45)

    def paint(p, n):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        tp, lw = held(top)(np.clip(x, x0, x1)), held(low)(np.clip(x, x0, x1))
        v = (z - lw) / (tp - lw + 1e-6)
        c = fade(v, [(.08, "e9e6f4"), (.22, "f6f0f6"), (.40, "f7a9c4"), (.56, "f2799f"), (.72, "a07fae"), (.86, "566a9c"), (1.0, "3f527f")])
        head = step(-.03, .03, x - (.66 + .42 * ((v - .45) / .5) ** 2))
        c = mix(c, fade(v, [(.05, "d9dbee"), (.25, "f4f4fb"), (.50, "dfe4f2"), (.70, "7f93ba"), (.95, "46598a")]), head)
        gill = np.abs(x - (.66 + .42 * ((v - .45) / .5) ** 2))
        c = mix(c, hexc("8e86b4"), (1 - step(.012, .03, gill)) * step(.1, .16, v) * (1 - step(.80, .86, v)))
        c = mix(c, hexc("ffffff"), (1 - step(.012, .03, np.abs(gill - .045))) * (x > .6) * step(.1, .16, v) * (1 - step(.80, .86, v)) * .6)
        # rows of scales, faint, and round dark spots
        r = np.floor(v * 11)
        e = np.hypot(((x * 5.2 + (r % 2) * .5) % 1 - .5), (v * 11 - r - .5))
        c = mix(c, hexc("ffffff"), (1 - step(.03, .10, np.abs(e - .52))) * (1 - head) * step(.12, .3, v) * (1 - step(.55, .8, v)) * .16)
        rng, it = np.random.default_rng(4), []
        for i, q in enumerate(np.linspace(.50, .90, 4)):
            for a in np.arange(-1.95 + .11 * (i % 2), .82, .225):
                xx, zz = a, held(low)(a) + q * (held(top)(a) - held(low)(a))
                xx, zz = xx + rng.uniform(-.045, .045), zz + rng.uniform(-.03, .03)
                it.append((xx, s.skin_y(xx, zz), zz, .034 + .03 * rng.random()))
        c = mix(c, hexc("40406e"), dots(p, it, .012) * .92)
        it = [(a, s.skin_y(a, held(top)(a) - .12), held(top)(a) - .12, r) for a, r in ((1.15, .07), (1.34, .05), (.92, .05), (1.62, .045))]
        c = mix(c, hexc("eaf4ff"), dots(p, it, .015) * .75)
        cx, cz = T.one(383, 116)
        c = blush(c, p, (cx, s.skin_y(cx, cz), cz), .19, "ff9a86")
        nx, nz = T.one(437, 63)
        c = mix(c, hexc(ink), dots(p, [(nx, s.skin_y(nx, nz), nz, .03)], .01))
        return m.paint(c, p, whole, ink, lips="fbf8fc", edge=.026, lipw=.085, inside="8c1f2c", tongue="ff7a5c")
    s.body(whole, (x0 - .1, 0, -1.4), (x1 + .15, 1, 1.4), paint, m, step_=.036)
    pink, dusk = finpaint("8f6a9c", "f27f9f", ink, "c9527f", 11, .075, centre=(0, 0)), finpaint("54628f", "8d86ae", ink, "3c4672", 9, .075)
    at = lambda a, b: (T.one(a, b)[0], 0, T.one(a, b)[1])
    rel = lambda o, pts: [(q[0] - T.one(*o)[0], q[1] - T.one(*o)[1], *q[2:]) for q in T(pts)]
    o = (108, 190)
    s.fin("Tail", FIN[0], rel(o, [(116, 170), (98, 150), (62, 118), (22, 104), (22, 150), (40, 192), (28, 245), (30, 288), (72, 268), (100, 236), (118, 214), (128, 192)]), finpaint("b06a98", "f585a2", ink, "c44f7c", 13, .075, centre=(.5, 0)), at(*o), root=(.05, 0), thick=.15,
          swing=lambda q: (lambda i: [(Z, 13, 1, 0, 2.7 + .6 * i)]), count=2, tip=(-.85, 0), reach=.95)
    o = (225, 66)
    s.fin("Fin", FIN[1], rel(o, [(170, 108), (146, 86), (160, 48), (152, 18), (192, 13), (240, 24), (284, 48), (290, 62), (230, 82)]), dusk, at(*o), root=(0, 0), thick=.13, swing=swing(X, 7, 1, .8), tip=(-.5, .5))
    o = (128, 150)
    s.fin("FinB", FIN[5], rel(o, [(144, 138), (128, 129), (112, 134), (108, 146), (122, 160), (140, 152)]), dusk, at(*o), root=(.05, 0), thick=.1, points=20, swing=swing(X, 7, 1, 1.6), count=1)
    o = (190, 216)
    s.fin("FinC", FIN[2], rel(o, [(160, 208), (146, 228), (152, 264), (182, 260), (214, 232), (226, 216), (190, 204)]), pink, at(*o), root=(0, 0), thick=.12, swing=swing(X, -8, 1, 1.5))
    s.fin("Belly", FIN[3], [(.22, .10), (.18, -.2), (.02, -.52), (-.30, -.66), (-.40, -.4), (-.36, -.05), (-.16, .12)], pink, (*np.add(at(268, 216)[:2], (0, .26)), at(268, 216)[2] + .02), u=(1, -.1, 0), v=(0, -.35, 1), root=(0, .05), thick=.11, both=True,
          swing=lambda q: (lambda i: [((q, 0, 0), 11, 1, 0, 1), (Y, 8, 1, 0, 2)]), count=1)
    s.fin("Side", FIN[4], [(.08, .10), (-.22, .25), (-.62, .18), (-.92, -.06), (-.72, -.26), (-.34, -.32), (.04, -.12)], pink, (T.one(355, 178)[0], .60, T.one(355, 178)[1]), u=(.84, -.52, -.05), v=(.05, -.1, 1), root=(.04, 0), thick=.12, both=True,
          swing=lambda q: (lambda i: [((0, 0, q), 17 * (.75 if i else 1), 1, 0, .9 * i, 5 * (not i)), ((-q, 0, 0), 12, 1, 0, 1.2 + .9 * i)]), tip=(-.9, 0))
    ex, ez = T.one(404, 86)
    s.eyes(ex, ez, .235, look=(.30, 1, .06), turn=.35)
    return s.done()


def great_white():
    ink = "1b2354"
    T = Trace(255, 170, 88, 13)
    s = Sculpt(1.0, 3.6, ink, glide=.45, mouth=(.78, .22, 1.4), bob=.08)
    s.rig.spine([.1, -.75, -1.45, -2.0], [4, 8, 12, 15], .55, head=6, roll=4)
    side = lambda pts: sorted((q[0], q[1]) for q in T(pts))
    top = side([(92, 226), (118, 200), (145, 170), (190, 122), (235, 92), (290, 71), (350, 61), (410, 57), (460, 65), (482, 77)])
    low = side([(92, 262), (118, 282), (150, 298), (200, 306), (250, 307), (300, 300), (345, 283), (395, 254), (430, 228), (455, 200), (468, 176), (482, 152)])
    x0, x1 = max(top[0][0], low[0][0]) - .02, T.one(499, 112)[0]
    whole = lambda p: loft(p, x0, x1, top, low, [(x0, .14), (-1.4, .42), (-.6, .82), (.3, 1.05), (1.2, 1.0), (2.0, .78), (x1, .62)], 2.1, (.08, .24))
    m = Mouth(s, "side", T([(362, 150, 1), (392, 153), (425, 148), (462, 153), (520, 150, 1), (520, 184, 1), (462, 184), (436, 194), (412, 201), (384, 184)]), depth=.40, lip=.02, wide=.06, meet=.85, smile=.16, half=.75, gum=.26,
              tongue=((*[T.one(420, 186)[0], 0], T.one(420, 186)[1]), (.42, .62, .15)), reach=.5)
    edge = T([(60, 285), (110, 246), (165, 268), (215, 262), (262, 222), (296, 196), (322, 168), (346, 148), (372, 140), (392, 120), (424, 104), (462, 94), (520, 92)])
    ex, ez = [q[0] for q in edge], [q[1] for q in edge]

    def paint(p, n):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        b = np.interp(x, ex, ez) + .035 * np.sin(x * 7.5) * step(.9, .2, x) + .02 * np.sin(x * 17 + 1) * step(.9, .2, x)
        b = b + .25 * step(.55, 0, y) * step(1.2, 2.2, x) * 0
        tp = held(top)(np.clip(x, x0, x1))
        c = fade((z - b) / (tp - b + 1e-6), [(0, "5475ae"), (.5, "46659f"), (.85, "3d5a94"), (1.0, "6f9fd0")])
        belly = fade(z, [(-1.5, "cfc5e6"), (-.95, "efe6ef"), (-.4, "fff3e6")])
        c = mix(c, belly, 1 - step(-.02, .02, z - b))
        rng, it = np.random.default_rng(9), []
        for _ in range(38):
            a = rng.uniform(-1.7, 1.0)
            zz = held(top)(a) - rng.uniform(.10, .62)
            if zz > np.interp(a, ex, ez) + .12:
                it.append((a, s.skin_y(a, zz), zz, rng.uniform(.035, .075)))
        c = mix(c, hexc("6d92d2"), dots(p, it, .02) * .55)
        for i, a in enumerate((258, 284, 310)):
            g = line(T([(a - 6, 140 - i * 5), (a - 18, 178 - i * 3), (a + 2, 214 - i * 4)]), closed=False)
            gx, gz = g[np.argsort(g[:, 1])].T
            w = np.interp(z, gz, gx)
            on = (z > gz[0]) & (z < gz[-1])
            c = mix(c, hexc(ink), (1 - step(.014, .034, np.abs(x - w))) * on)
        cx, cz = T.one(321, 157)
        c = blush(c, p, (cx + .03, s.skin_y(cx, cz), cz), .27, "ff9d8c")
        nx, nz = T.one(434, 111)
        c = mix(c, hexc(ink), dots(p, [(nx, s.skin_y(nx, nz), nz, .055)], .012))
        it = [(a, s.skin_y(a, held(top)(a) - .10), held(top)(a) - .10, r) for a, r in ((1.75, .10), (1.55, .07), (2.0, .06))]
        c = mix(c, hexc("cfeaff"), dots(p, it, .02) * .8)
        return m.paint(c, p, whole, "3a1536", edge=.03, inside="8f1c26", tongue="ff6c50")
    s.body(whole, (x0 - .1, 0, -1.9), (x1 + .15, 1.3, 1.7), paint, m, step_=.042, tris=3400)
    blue = finpaint("4a6fb6", "3c5ea6", ink, "7fb0e6", 0.0001, .085, inner="6f9fdc", centre=(0, 0), k=0)

    def under(q, d, a):
        return mix(blue(q, d, a), hexc("f1e8f4"), step(-.02, .06, -(q[..., 1] + .20 + .25 * q[..., 0])) * step(.08, .11, d))
    at = lambda a, b, y=0: (T.one(a, b)[0], y, T.one(a, b)[1])
    rel = lambda o, pts: [(q[0] - T.one(*o)[0], q[1] - T.one(*o)[1], *q[2:]) for q in T(pts)]
    o = (108, 244)
    s.fin("Tail", FIN[0], rel(o, [(118, 214), (92, 176), (56, 157), (13, 154), (34, 196), (54, 242), (62, 268), (58, 320), (38, 372), (80, 356), (112, 322), (134, 286), (138, 250)]), blue, at(*o), root=(.1, 0), thick=.24,
          swing=lambda q: (lambda i: [(Z, 14, 1, 0, 2.7 + .6 * i)]), tip=(-.8, 0), reach=1.5)
    o = (240, 92)
    s.fin("Fin", FIN[1], rel(o, [(184, 130), (184, 92), (172, 55), (146, 18), (194, 16), (244, 38), (296, 78), (310, 104), (240, 126)]), blue, at(*o), root=(0, -.1), thick=.26, swing=swing(X, 5, 1, .8), tip=(-.7, .9))
    s.fin("Side", FIN[2], [(.32, .06), (.08, .20), (-.32, .10), (-.72, -.28), (-1.06, -.80), (-1.22, -1.14), (-.86, -.98), (-.36, -.72), (.12, -.34), (.34, -.14)], blue, at(292, 238, .86), u=(1, -.05, .12), v=(-.05, -.5, .86), root=(.05, 0), thick=.22, points=60, both=True,
          swing=lambda q: (lambda i: [((q, 0, 0), 9, 1, 0, .8 * i), (Y, 6, 1, 0, 1 + .8 * i)]), tip=(-1.1, -1.05))
    s.fin("Belly", FIN[3], [(.16, .08), (-.02, .10), (-.28, -.12), (-.42, -.38), (-.20, -.38), (.10, -.16)], blue, at(150, 296, .22), u=(1, 0, 0), v=(0, -.5, .85), root=(0, 0), thick=.12, points=22, both=True, count=1,
          swing=lambda q: (lambda i: [((q, 0, 0), 8, 1, 0, 1.5)]))
    a, b = T.one(346, 119)
    s.eyes(a, b, .31, look=(.50, 1, .05), turn=.45, bulge=.20)
    items = []
    for px, r, h in ((388, .085, .20), (408, .10, .25), (429, .10, .24), (448, .08, .19)):
        q = T.one(px, 151)
        items.append(((q[0], s.skin_y(*q) - .05, q[1] + .02), (0, -.12, -1), r, h))
    for yy in (.11, .33):
        q = T.one(462, 153)
        xs = np.linspace(1, 3, 800)
        inn = whole(np.stack([xs, np.full(800, yy), np.full(800, q[1])], -1)) < 0
        items.append(((float(xs[inn].max()) - .16, yy, q[1] + .09 - .16 * (1 - (yy / .75) ** 2)), (0, 0, -1), .085, .19))
    s.teeth(items)
    return s.done()


def along(p, C, R):
    """For places near a tube through C: the distance to it, how far along it is (0..1), and the nearest point's number."""
    C, R = np.array(C, float), np.array(R, float)
    q = p.reshape(-1, 3)
    best, a = np.full(len(q), 1e9), np.zeros(len(q))
    for i, (u, v, r, w) in enumerate(zip(C[:-1], C[1:], R[:-1], R[1:])):
        d = v - u
        t = np.clip(((q - u) @ d) / (d @ d + 1e-9), 0, 1)
        e = np.linalg.norm(q - u - t[:, None] * d, axis=1) - (r + (w - r) * t)
        k = e < best
        best, a = np.where(k, e, best), np.where(k, (i + t) / (len(C) - 1), a)
    return best.reshape(p.shape[:-1]), a.reshape(p.shape[:-1])


def smooth_tube(points, radii, n=32):
    C = line(points, 12, closed=False) if len(points[0]) == 2 else np.stack([curve(list(zip(range(len(points)), [q[k] for q in points])))(np.linspace(0, len(points) - 1, 200)) for k in range(3)], 1)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    k = np.linspace(0, s[-1], n + 1)
    C = np.stack([np.interp(k, s, C[:, i]) for i in range(C.shape[1])], 1)
    return C, np.interp(np.linspace(0, len(radii) - 1, n + 1), range(len(radii)), radii)


def octopus():
    ink = "4b1238"
    s = Sculpt(.42, 1.35, ink, glide=.3, mouth=(.78, .3, 2.1), bob=.16, blink=3.2)
    rig = s.rig
    rig.bones[0]["swing"] = [[[0, 1, 0], 5, 0, .8, 0, 0], [[1, 0, 0], 5, 0, 1.1, 1, 0], [[0, 0, 1], 6, 0, .5, 0, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .16, 1, 0, 1.2])
    rig.bone("Top", "Body", (0, 0, .9), [(Y, 5, 0, .8, 1.1), (X, 6, 0, 1.1, 2.2), (Y, 3, 1, 0, 1.6)], [(Z, .10, 1, 0, 2.4)])
    rig.skin = lambda p: (lambda k: {"Body": 1 - k, "Top": k})(float(step(.9, 2.2, p[2])))
    arms = []  # out from the middle and up, in the plane of each arm
    plans = [(22, [(.30, .20), (.90, -.14), (1.42, -.60), (1.70, -1.10), (1.58, -1.56), (1.20, -1.64), (.98, -1.36), (1.18, -1.16)], 1.0),
             (68, [(.35, .25), (1.08, .02), (1.80, -.32), (2.20, -.80), (2.10, -1.30), (1.72, -1.40), (1.50, -1.10), (1.70, -.92)], 1.0),
             (112, [(.35, .30), (1.15, .16), (1.92, .04), (2.42, -.32), (2.40, -.80), (2.02, -.96), (1.76, -.70), (1.94, -.50)], .95),
             (156, [(.30, .25), (1.02, -.06), (1.64, -.48), (1.96, -1.00), (1.82, -1.46), (1.44, -1.50), (1.26, -1.20), (1.46, -1.04)], .95)]
    rad = [.40, .41, .36, .295, .23, .175, .13, .085]
    for (deg, P, k), side in zip(plans, (.95, .6, -.3, -.7)):
        g = math.radians(deg)
        turn = [math.radians(q * side) for q in (0, 6, 14, 19, 12, -2, -6, 3)]  # it swings aside and back, so the curl shows from the front
        C, R = smooth_tube([(1.08 * a * math.cos(g + h), 1.08 * a * math.sin(g + h), z) for (a, z), h in zip(P, turn)], [q * k for q in rad])
        arms.append((C, R, np.array((math.cos(g), math.sin(g), 0))))
    chains, ARM = {}, 8
    for i, (C, R, o) in enumerate(arms):
        for m in (1, -1):
            f = np.array((1, m, 1))
            axis = np.cross((0, 0, 1), o * f)

            def wave(j, axis=axis, o=o * f, i=i, m=m):
                # all arms open and gather together, as it pushes itself along; on top, each one ripples and winds at its own time and speed
                own, pace = i * 1.7 + (2.6 if m < 0 else 0), 1.45 + .17 * ((i * 2 + (m < 0)) % 4)
                ax, side_ = tuple(axis), tuple(np.cross(axis, (0, 0, 1)) * .6 + np.array((0, 0, .8)))
                return [ripple(ARM, 14, .42, .5 + .25 * i, .6, ax)(j), ripple(ARM, 34, .7, own, 1.7, ax, 0, pace)(j), ripple(ARM, 32, .6, own + 1.5, 1.6, side_, 0, pace * .8)(j)]
            chains[i, m] = rig.chain(f"Arm{i + 1}{'LR'[m < 0]}", C * f, ARM, wave, "Body")

    head = lambda p: blend(ball(p, (0, 0, 1.02), (1.44, 1.52, 1.38)), ball(p, (0, 0, .02), (.92, .96, .70)), .45)

    def whole(p):
        f = head(p)
        for C, R, _ in arms:
            f = blend(f, rod(p, C, R), .16)
        return f
    m = Mouth(s, "front", [(-.25, .70), (0, .655), (.25, .70), (.29, .64), (.20, .40), (0, .29), (-.20, .40), (-.29, .64)], depth=.22, tongue=((1.30, 0, .32), (.26, .21, .17)), start=.6, reach=.3)

    def skin(q):
        f = np.array((1, 1 if q[1] >= 0 else -1, 1))
        d = [along((q * f)[None], C, R) for C, R, _ in arms]
        i = int(np.argmin([e[0][0] for e in d]))
        if d[i][0][0] > max(.06, float(head((q * f)[None])[0])) + .05:
            return rig.skin(q)
        w, a = chains[i, int(f[1])](float(d[i][1][0]), q), float(step(.04, .30, d[i][1][0]))  # a long soft shoulder, or the skin creases there
        return {b: a * w.get(b, 0) + (1 - a) * v.get(b, 0) for v in (rig.skin(q),) for b in {**w, **v}}

    cups = []
    for C, R, o in arms:
        side = np.cross((0, 0, 1), o)
        T_ = np.gradient(C, axis=0)
        T_ /= np.linalg.norm(T_, axis=1, keepdims=True)
        N = np.cross(T_, side)  # the inner side of the curl
        N *= np.sign((N[20] * ((C[26] + C[31]) / 2 - C[20])).sum())
        for a, k in ((.46, .16), (.56, .15), (.65, .135), (.735, .115), (.81, .095), (.88, .075)):
            i = a * 32
            c, n_, r_ = (np.array([np.interp(i, range(33), A[:, j]) for j in range(3)]) for A in (C, N, np.repeat(R[:, None], 3, 1)))
            cups.append((c + n_ * r_[0], k))
        arms[[id(x[0]) for x in arms].index(id(C))] = (C, R, N)

    def paint(p, n):
        z = p[..., 2]
        c = fade(z, [(-1.6, "a183e2"), (-.4, "b498ee"), (.9, "c3a9f5"), (2.3, "dcc7ff")])
        d = [along(p, C, R) for C, R, _ in arms]
        for (e, a), (C, R, N) in zip(d, arms):
            i = a * 32
            nn = np.stack([np.interp(i, range(33), N[:, j]) for j in range(3)], -1)
            facing = (n * nn).sum(-1)
            on = (1 - step(.03, .08, e)) * step(.22, .34, a)
            c = mix(c, fade(facing, [(.2, "f48cb8"), (.8, "ffa9c6")]), step(.18, .26, facing) * on)
        for q, k in cups:
            r_ = np.linalg.norm(p - q, axis=-1)
            c = mix(c, hexc("ffe3d6"), 1 - step(k * .92, k, r_))
            c = mix(c, hexc("f07fa8"), 1 - step(k * .42, k * .5, r_))
        sp = [(.35, 1.0, 2.05, .27), (-.25, 1.25, 1.75, .17), (.1, 1.42, 1.25, .13), (-.75, 1.05, 1.80, .20), (-1.0, .95, 1.3, .14), (-.5, 1.42, 1.0, .19), (-1.25, .45, 1.8, .2), (-1.38, .2, 1.1, .16)]
        c = mix(c, hexc("a888ea"), dots(p, sp, .015) * .45)
        gl = np.sqrt(((p[..., 0] - .80) / .30) ** 2 + ((p[..., 1] - .55) / .34) ** 2 + ((p[..., 2] - 2.02) / .22) ** 2)
        c = mix(c, hexc("fdf2ff"), (1 - step(.9, 1.02, gl)) * .9)
        c = mix(c, hexc("fdf2ff"), dots(p, [(1.05, .10, 2.03, .08)], .015) * .9)
        c = blush(c, p, (1.08, s.skin_y(1.08, .44), .44), .21, "ff8f88")
        return m.paint(c, p, whole, ink, edge=.036, inside="7d1a22", tongue="ff6a5c")
    s.body(whole, (-3.1, 0, -2.4), (3.0, 3.1, 2.55), paint, m, step_=.05, tris=6200, rim=.05, rim_tris=3000, skin=skin)
    s.eyes(1.24, .78, .31, look=(1, .46, .04), turn=.5)
    return s.done()


def moray():
    ink = "3f1a14"
    # The body is modelled straight and swims straight, as a wave that runs from the neck to the tail. The coil of the icon is a pose.
    icon = [(430, 180), (408, 178), (372, 168), (292, 178), (205, 206), (128, 262), (112, 325), (165, 362), (262, 350), (362, 350), (428, 372), (440, 418), (392, 446), (300, 440), (222, 448), (180, 470), (163, 484)]
    T = Trace(-30, 182, 84)
    s = Sculpt(.40, 2.6, ink, glide=.2, mouth=(.74, .3, 1.3), bob=.06, blink=3.9)
    rig = s.rig
    thick = [.62, .78, .88, .90, .84, .74, .64, .585, .535, .53, .50, .50, .53, .48, .36, .20, .05]
    coil, _ = smooth_tube(T(icon), thick, 56)
    far = np.linalg.norm(np.diff(coil, axis=0), axis=1).sum()
    long = far * 1.25  # stretched out it is longer and slimmer than the coil on the icon
    head_ = np.linalg.norm(np.diff(np.array(icon[:4], float), axis=0), axis=1).sum()
    C2, R = smooth_tube(T(icon[:4] + [(292 - (long * 84 - head_) * k / 9, 178 + 8 * math.sin(k / 9 * PI)) for k in range(1, 10)]), [q * min(1, 1.12 - .28 * i / 9) for i, q in enumerate(thick)], 56)
    C = np.insert(C2, 1, 0, 1)
    T2 = np.gradient(C2, axis=0)
    T2 /= np.linalg.norm(T2, axis=1, keepdims=True)
    low = np.stack([T2[:, 1], -T2[:, 0]], 1)
    low *= -np.sign(low[:, 1:])  # the belly side all along
    N = 15
    marks = np.linspace(.17, .95, N)
    at = lambda a: np.array([np.interp(a * 56, range(57), C[:, k]) for k in range(3)])
    mids = np.r_[.10, (marks[:-1] + marks[1:]) / 2, .985]
    # how far each piece of the body turns from the head's line: the wave grows towards the tail and lags behind the piece before
    far = long
    k = 2 * PI / (far * .43)
    turn = lambda reach, more: [reach * (.24 + .76 * a ** .6) * np.exp(-1j * (k * a * far - PI / 2 + more)) for a in mids]
    H, W = turn(58, 0), turn(15, 1.3)
    way = lambda a: math.atan2(*(coil[min(56, round(a * 56) + 1)] - coil[max(0, round(a * 56) - 1)])[::-1])
    bends = np.degrees(np.angle(np.exp(1j * np.diff([way(a) for a in mids]))))
    part = lambda q, ax: (ax, float(abs(q)), 1, 0, float(-np.angle(q)))
    names = ["Body"]
    rig.bones[0]["pivot"] = at(marks[0]).tolist()
    bends = np.convolve(np.r_[bends[0] * 0, bends, 0], (.25, .5, .25), "same")[1:-1] * .9  # no sharp corners
    rig.bones[0]["swing"] = [[[float(v) for v in ax], *map(float, rest), 0.0] for ax, *rest in (part(H[0], Z), part(W[0], Y), (X, 5, 1, 0, .8))]
    rig.bones[0]["slide"].append([[0, 1, 0], math.radians(abs(H[0])) / k, 1, 0, k * marks[0] * far])
    for i, a in enumerate(marks):
        names.append(rig.bone(f"Spine{i + 1}", names[-1], at(a), [part(H[i + 1] - H[i], Z), part(W[i + 1] - W[i], Y)], bend=float((marks[1] - marks[0]) * far), still=[0, -float(bends[i]), 0]))
    lo_, hi_ = coil.min(0) - .9, coil.max(0) + .9
    rig.extra = {"pose": [[float(lo_[0]), -.9, float(lo_[1]) - 1.6], [float(hi_[0]), .9, float(hi_[1])]]}  # the room it takes when coiled

    def share(a):
        u = float(np.interp(a, mids, range(N + 1)))
        i = min(int(u), N - 1)
        q = float(step(0, 1, u - i))
        return {names[i]: 1 - q, names[i + 1]: q}
    rig.skin = lambda q: share(float(along(np.array(q, float)[None], C, R)[1][0]))
    spot = lambda x, z: (T.one(x, z)[0], 0, T.one(x, z)[1])
    head = lambda p: blend(blend(ball(p, spot(385, 168), (.98, .84, .90)), ball(p, spot(446, 128), (.50, .50, .43)), .28), ball(p, spot(432, 222), (.34, .46, .33)), .22)

    def whole(p):
        q = p * (1, 1.06, 1)
        f = blend(rod(q, C, R), head(p), .12)
        # one long fin along the back, tall behind the head, and a low one under the tail
        x, y, z = p[..., 0], np.abs(p[..., 1]), p[..., 2]
        a = np.interp(-x, -C[:, 0], np.linspace(0, 1, 57))
        zc, r_ = np.interp(a * 56, range(57), C[:, 2]), np.interp(a * 56, range(57), R)
        inside = np.maximum(C[-1, 0] - .05 - x, x - C[9, 0])
        up = np.maximum(z - zc - r_ - ridge(a), zc - z)
        down = np.maximum(zc - r_ - keel(a) - z, z - zc)
        for cut_ in (up, down):
            f = blend(f, np.maximum(np.maximum(cut_ * .8, y - .07), inside), .06)
        return f
    ridge = curve([(0, -.3), (.13, -.2), (.19, .30), (.27, .52), (.36, .40), (.52, .26), (.75, .24), (.93, .18), (1, -.06)])
    keel = curve([(0, -.4), (.5, -.3), (.62, .10), (.8, .18), (.93, .14), (1, -.06)])
    m = Mouth(s, "side", T([(394, 187, 1), (422, 176), (452, 166), (540, 158, 1), (540, 208, 1), (464, 209), (436, 216), (412, 207)]), depth=.55, lip=.03, wide=.07, seam=(-.05, .02), smile=.11, half=.75,
              tongue=((T.one(446, 226)[0], 0, T.one(446, 226)[1]), (.40, .30, .13)), reach=.4)
    rng = np.random.default_rng(12)
    marks2 = []
    for a in np.arange(.13, .97, .040):
        for g in ((-62, -14, 34) if round(a / .040) % 2 else (-86, -38, 10)):
            g = math.radians(g + rng.uniform(-9, 9))
            b = a + rng.uniform(-.009, .009)
            i = b * 56
            r_ = np.interp(i, range(57), R)
            lo = np.array([np.interp(i, range(57), low[:, k]) for k in range(2)])
            up = -lo
            c0 = at(b)
            marks2.append((c0 + np.array((up[0] * math.cos(g + PI / 2 - PI / 2) * 1, 0, up[1] * math.cos(g))) * r_ * 1 + np.array((0, abs(math.sin(g)) * r_, 0)) if g < 0 else c0 + np.array((lo[0] * math.sin(g) * r_, math.cos(g) * r_, lo[1] * math.sin(g) * r_)), r_ * rng.uniform(.20, .31)))

    def paint(p, n):
        e, a = along(p, C, R)
        i = a * 56
        lo = np.stack([np.interp(i, range(57), low[:, k]) for k in range(2)], -1)
        c0 = np.stack([np.interp(i, range(57), C[:, k]) for k in range(3)], -1)
        r_ = np.interp(i, range(57), R)
        v = ((p[..., 0] - c0[..., 0]) * lo[..., 0] + (p[..., 2] - c0[..., 2]) * lo[..., 1]) / (r_ + 1e-6)  # -1 back .. 1 belly
        c = fade(v, [(-1, "c9bd1e"), (-.82, "8c9620"), (-.2, "76861f"), (.5, "8a951f"), (.95, "b5ae22")])
        warm = 1 - step(1.0, 1.9, np.hypot(p[..., 0] - T.one(410, 170)[0], p[..., 2] - T.one(410, 170)[1]))
        c = mix(c, fade(v, [(-1, "d8c81f"), (.0, "c2bb20"), (.6, "e6cf1c"), (1, "f2dc3c")]), warm)
        zc = np.interp(i, range(57), C[:, 2])
        hump = np.where(p[..., 2] > zc, (p[..., 2] - zc - r_) / np.maximum(ridge(a), .05), (zc - r_ - p[..., 2]) / np.maximum(keel(a), .05))
        fin = step(.05, .2, hump) * (a > .14)
        c = mix(c, fade(hump, [(.1, "76861f"), (.6, "8c9620"), (.8, "d6c81e")]), fin)
        c = mix(c, hexc("e3c813"), (1 - step(.30, .36, np.hypot((a * 24) % 1 - .5, (hump - .42) * 1.1))) * fin * (p[..., 2] > zc))
        for q, k in marks2:
            d = np.sqrt((((p - q) * (1, 1, 1.15)) ** 2).sum(-1)) + .06 * np.sin(p[..., 0] * 7 + q[2] * 9) * k * 2
            c = mix(c, hexc("f5dc12"), (1 - step(k * .92, k * 1.04, d)) * (1 - warm * .55))
        belly = step(.60, .68, v) * step(.12, .17, a) * (1 - step(.48, .56, a))
        c = mix(c, fade(v, [(.6, "f3dd8c"), (1, "e8cb78")]), belly)
        gx, gz = T.one(287, 210)
        g = np.abs(np.hypot((p[..., 0] - gx - .42) / 1.0, (p[..., 2] - gz + .02) / 1.25) - .46)
        c = mix(c, hexc("5d6a18"), (1 - step(.015, .05, g)) * (p[..., 0] < gx + .22) * (np.abs(p[..., 2] - gz) < .42) * (a < .3))
        gl = [(T.one(330, 92), .12), (T.one(362, 88), .07), (T.one(414, 100), .06)]
        c = mix(c, hexc("fff6b8"), dots(p, [(x, s.skin_y(x, z), z, r) for (x, z), r in gl], .02) * .85)
        x, z = T.one(343, 201)
        c = blush(c, p, (x, s.skin_y(x, z), z), .30, "ff9a96")
        c = mix(c, hexc(ink), dots(p, [(x, s.skin_y(x, z), z, .05) for x, z in (T.one(444, 137),)], .01))
        return m.paint(c, p, whole, ink, edge=.034, lips="f0d92a", lipw=.09, inside="6d1418", tongue="ff6f62")
    s.body(whole, (C[-1, 0] - .4, 0, -1.45), (C[0, 0] + 1.1, 1.2, 1.75), paint, m, step_=.05, tris=5200, rim=.045, rim_tris=3600, skin=rig.skin)

    ex, ez = T.one(369, 157)
    s.eyes(ex, ez, .36, look=(.34, 1, .06), turn=.35)
    return s.done()


def flame(pts, sharp=80):
    """Marks the points of a flame outline that are tips or notches."""
    P, out = np.array(pts, float), []
    for i, q in enumerate(P):
        a, b = P[i - 1] - q, P[(i + 1) % len(P)] - q
        g = math.degrees(math.acos(np.clip(a @ b / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-9), -1, 1)))
        out.append((*q, 1) if g < sharp else tuple(q))
    return out


def phoenix():
    ink = "7a1410"
    LEVEL = 24
    T = Trace(262, 262, 92, LEVEL)
    s = Sculpt(.68, 4.6, ink, glide=.45, mouth=(.76, .3, 1.6), bob=.14, blink=3.5)
    rig = s.rig
    rig.move["burst"] = [.35, 1.12]  # a few strong strokes, then it glides
    xs = [.35, -.15, -.65, -1.1]
    rig.spine(xs, [0] * 4, 0, head=0, roll=0)
    # One wave runs from the head to the tips. turn[bone] is where that bone points against the way it swims: so many degrees, so
    # late (radians) after the head. It is given as a whole here; every bone only gets what differs from the one before it.
    wave = lambda deg, late: deg * np.exp(-1j * late)
    turns = {"Body": wave(3.5, 0), "Spine1": wave(5, 1.0), "Spine2": wave(10, 1.5), "Spine3": wave(16, 2.0), "Spine4": wave(22, 2.45)}
    move = lambda d, ax=Z, beats=1, speed=0.0: (list(map(float, ax)), float(abs(d)), beats, speed, float(-np.angle(d)), 0.0)
    for up, b_ in zip([None, "Body", "Spine1", "Spine2", "Spine3"], rig.bones):
        b_["swing"] = [move(turns[b_["name"]] - (turns[up] if up else 0))]
    rig.bones[0]["swing"] += [([1.0, 0, 0], 4, 1, 0, .9, 0), ([0, 1.0, 0], 2.5, 0, .8, 0, 0), ([0, 1.0, 0], 2.0, 2, 0, 1.2, 0)]
    rig.bones[0]["slide"].append([[0, 0, 1], .05, 2, 0, .4])

    def trail(at, yaw, late, lag, lift=(), rise=1.0, drift=0):
        """A long fin that is drawn along: bone i points yaw[i] degrees off, `lag` later than the one before, after the body part it
        grows on; lift does the same up and down. drift: a slow stir of its own, so it still flows when the fish glides."""
        w = rig.skin(np.array(at, float))
        a = [turns[max(w, key=w.get)]] + [wave(d, late + lag * i) for i, d in enumerate(yaw)]
        h = [0] + [wave(d, late + rise + lag * i) for i, d in enumerate(lift)]
        return lambda q: (lambda i: [move(a[i + 1] - a[i])] + ([move(h[i + 1] - h[i], Y)] if lift else [])
                          + ([(X, q * drift * (.5 + .3 * i), 0, 1.7, .9 * i, 0.0), (Y, drift * (.5 + .3 * i), 0, 1.3, 1 + .9 * i, 0.0)] if drift else []))
    side = lambda pts: sorted((q[0], q[1]) for q in T(pts))
    top = side([(226, 352), (232, 318), (256, 262), (286, 212), (318, 166), (346, 144), (380, 135), (420, 133), (455, 144), (476, 157)])
    low = side([(240, 366), (258, 360), (292, 344), (335, 319), (372, 294), (402, 281), (440, 263), (470, 241), (482, 229)])
    x0, x1 = max(top[0][0], low[0][0]) - .02, T.one(498, 190)[0]
    whole = lambda p: loft(p, x0, x1, top, low, [(x0, .16), (-.6, .36), (.2, .62), (1.0, .84), (1.6, .74), (x1, .48)], 2.05, (.08, .24))
    m = Mouth(s, "side", T([(440, 203, 1), (458, 188), (478, 176), (540, 146, 1), (560, 190, 1), (494, 214), (470, 222), (450, 218)]), depth=.46, lip=.06, wide=.085, seam=(-.06, -.02), smile=.12, half=.75, gum=.10,
              tongue=((T.one(474, 214)[0], 0, T.one(474, 214)[1]), (.30, .24, .11)), reach=.4)

    def paint(p, n):
        x, z = p[..., 0], p[..., 2]
        tp, lw = held(top)(np.clip(x, x0, x1)), held(low)(np.clip(x, x0, x1))
        v = (z - lw) / (tp - lw + 1e-6)
        c = fade(v, [(0, "ffb02a"), (.35, "ff8a12"), (.7, "f2500f"), (1, "d92a12")])
        r_ = np.floor(v * 8)
        px, pv = (x * 4.6 + (r_ % 2) * .5) % 1 - .5, v * 8 - r_ - .5
        e = np.hypot(px + .15, pv)
        c = mix(c, hexc("ffc04a"), (1 - step(.30, .44, e)) * .45)
        c = mix(c, hexc("b81f0e"), (1 - step(.03, .10, np.abs(e - .52))) * (px > -.3) * .75)
        k = step(-.04, .04, x - (.62 + .34 * ((v - .5) / .5) ** 2))
        face = fade(v, [(.0, "ffd98a"), (.3, "ffe6a4"), (.52, "ffc65e"), (.75, "ff8f24"), (1, "ee5414")])
        c = mix(c, face, k)
        c = mix(c, hexc("b8300f"), 1 - step(.014, .035, np.abs(x - (.62 + .34 * ((v - .5) / .5) ** 2))))
        gl = [(T.one(386, 146), .10), (T.one(410, 144), .06), (T.one(362, 152), .06)]
        c = mix(c, hexc("fff3cf"), dots(p, [(a, s.skin_y(a, b), b, q) for (a, b), q in gl], .02) * .9)
        a, b = T.one(391, 215)
        c = blush(c, p, (a, s.skin_y(a, b), b), .215, "ff8f8c")
        return m.paint(c, p, whole, ink, edge=.032, lips="ffe3a0", lipw=.11, inside="7a1218", tongue="ff7f66")
    s.body(whole, (x0 - .1, 0, -1.6), (x1 + .2, 1.1, 1.6), paint, m, step_=.036, tris=2600)

    def fire(n=6, seed=0.0, hot=.0, rim=.055):
        def fn(q, d, a):
            g = np.arctan2(q[..., 1], q[..., 0])
            w = a + .10 * np.sin(g * n * 2 + seed + 3 * a) + .05 * np.sin(g * n * 5 + seed * 2) + hot
            c = fade(w, [(.10, "d9200f"), (.32, "f4480c"), (.50, "ff8210"), (.68, "ffb21c"), (.86, "ffe23c"), (1.0, "fff07a")])
            streak = np.abs((g * n / 1.0 + .5 * np.sin(a * 4 + seed)) % 1 - .5)
            c = mix(c, hexc("e8420c"), (1 - step(.02, .10, streak)) * step(.12, .3, a) * (1 - step(.6, .85, a)) * .65)
            c = mix(c, hexc("ffef8a"), (1 - step(rim * 1.5, rim * 2.6, d)) * step(.45, .8, a) * .7)
            return mix(c, hexc(ink), 1 - step(rim * .8, rim * 1.12, d))
        return fn
    pt = lambda a, b: np.array((T.one(a, b)[0], 0, T.one(a, b)[1]))
    rel = lambda o, pts: flame([(q[0] - T.one(*o)[0], q[1] - T.one(*o)[1]) for q in T(pts)])
    tilt = lambda deg: dict(u=(1, 0, 0), v=(0, math.sin(math.radians(deg)), math.cos(math.radians(deg))), both=True)
    o = (246, 346)
    s.fin("Tail", FIN[0], rel(o, [(262, 352), (225, 322), (180, 322), (150, 296), (108, 268), (62, 266), (24, 290), (10, 326), (44, 306), (92, 318), (46, 338), (18, 380), (20, 424), (40, 450), (46, 420), (80, 402), (118, 404), (90, 426), (82, 468), (100, 500), (116, 470), (164, 456), (158, 474), (206, 466), (238, 438), (254, 396)]), fire(5, 0, 0),
          pt(*o), **tilt(-13), root=(.05, 0), thick=.13, points=76, swing=trail(pt(*o), (25, 28, 31, 35, 40), 2.8, .46, (2, 4, 7, 10, 13), .8, 2.5), count=5, tip=(-2.3, -.2))
    o = (272, 214)
    s.fin("Plume", FIN[1], rel(o, [(300, 190), (268, 126), (214, 96), (146, 80), (110, 50), (104, 10), (78, 44), (82, 86), (106, 124), (74, 102), (66, 84), (54, 112), (78, 148), (108, 168), (62, 164), (40, 124), (18, 164), (38, 204), (80, 226), (134, 228), (104, 242), (52, 244), (86, 270), (142, 280), (178, 266), (152, 292), (212, 288), (266, 244)]), fire(5, 1.3),
          pt(*o) + (0, .10, 0), **tilt(16), root=(0, 0), thick=.13, points=80, swing=trail(pt(*o), (8, 14, 20, 26, 32), 1.6, .5, (3, 6, 9, 12, 15), 1.2, 2.5), count=5, tip=(-2.2, .3))
    o = (300, 166)
    s.fin("Fin", FIN[2], rel(o, [(330, 158), (306, 106), (270, 72), (228, 44), (236, 14), (206, 34), (204, 82), (178, 58), (172, 32), (148, 66), (166, 104), (222, 140), (288, 196)]), fire(6, 2.1, -.12),
          pt(*o), root=(0, 0), thick=.14, points=56, swing=lambda q: (lambda i: [ripple(4, 26, .75, 1.3, .9, X)(i), ripple(4, 9, .75, 2.2, .9, Y)(i), (Y, 1.5 + .8 * i, 0, 1.4, .8 * i)]), count=4, tip=(-1.0, 1.2))
    o = (372, 146)
    s.fin("Crown", (768, 768, 128, 128), rel(o, [(330, 162), (352, 132), (342, 106), (332, 76), (366, 98), (400, 108), (424, 140), (384, 160)]), fire(5, .4, .25, .05), pt(*o), root=(0, 0), thick=.14, points=30, swing=swing(X, 5, 1, 1.0), tip=(-.2, .7))
    # the ruff behind the cheeks
    o = (350, 192)
    s.fin("Ruff", (896, 768, 128, 128), rel(o, [(362, 156), (318, 158), (270, 146), (290, 174), (232, 192), (268, 208), (246, 230), (296, 232), (340, 222), (364, 214)]), fire(5, .4, .30, .05), pt(*o) + (0, .70, 0), u=(1, .28, 0), v=(0, -.22, 1), both=True, root=(0, 0), thick=.12, points=36, swing=lambda q: (lambda i: [((0, 0, q), 5, 1, 0, .8)]), count=1)
    s.fin("Side", FIN[4], flame([(.12, .10), (-.35, .22), (-.95, .12), (-1.50, -.26), (-1.05, -.30), (-1.20, -.52), (-.55, -.46), (.02, -.20)]), fire(4, .9, .12, .05), pt(388, 262) + (0, .62, 0), u=(.86, -.46, .12), v=(.0, -.25, 1), both=True, root=(.05, 0), thick=.12, points=34,
          swing=lambda q: (lambda i: [((0, 0, q), 13 - 2 * i, 1, 0, .8 * i + (q < 0) * 1.6, 7 * (not i)), ((-q, 0, 0), 11, 1, 0, 1.5 + .8 * i + (q < 0) * 1.6), (Y, 5, 1, 0, .6 + .8 * i + (q < 0) * 1.6)]), count=3, tip=(-1.45, -.25))
    s.fin("Wing", FIN[5], flame([(.28, .10), (.36, -.45), (.10, -1.05), (-.42, -1.62), (-.36, -1.15), (-.80, -1.30), (-.62, -.78), (-.86, -.66), (-.40, -.20), (-.12, .12)]), fire(4, 2.2, .02, .05), pt(360, 292) + (0, .34, 0), u=(1, 0, 0), v=(.06, -.42, .9), both=True, root=(.05, 0), thick=.12, points=44,
          swing=lambda q: (lambda i: [((q, 0, 0), 9, 1, 0, 1.8 + .7 * i), (Y, 7, 1, 0, 1.4 + .8 * i)]), count=3, tip=(-.4, -1.5))
    a, b = T.one(412, 181)
    s.eyes(a, b, .275, look=(.36, 1, .06), turn=.35)
    # the water pushes the tall and the hanging fins back when it swims; on its picture they stand as on the icon. trail: how much further
    # they fold back while it glides
    for name, live, more in (("Plume{}1", -17, -5), ("Plume{}2", -9, -4), ("Fin1", -17, -8), ("Fin2", -9, -6), ("Fin3", -4, -5), ("Wing{}1", 16, 16), ("Wing{}2", 8, 10), ("Side{}1", 0, -6)):
        for b_ in rig.bones:
            if b_["name"] in (name.format("L"), name.format("R")):
                b_["live"], b_["trail"] = [0, live, 0], [0, more, 0]
    rig.extra = {"flames": s.flames}
    return s.done()


SCULPTED = {"clownfish": clownfish, "salmon": salmon, "great-white": great_white, "octopus": octopus, "moray-eel": moray, "phoenix-fish": phoenix}
