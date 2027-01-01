"""The sculpted Common fish. The outlines come from trace/icons.json, which was drawn over the icons; the paint is drawn here, at places
read off the icon in its own pixels. `Icon` does what they share, and each fish below adds its shape, colours and markings."""
import json

from sculpt import *
from sculpted import SCULPTED, WHITE, X, Y, Z, Trace, blush, fade, tone

TRACED = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "trace/icons.json")))


def spread(q, d, soft):
    return 1 - step(-soft, soft, d)


def region(q, pts, soft=1.2, smooth=True):
    """How much each icon pixel q lies inside the outline."""
    L = line(pts, 7) if smooth else np.array(pts, float)
    out, lo, hi = np.zeros(q.shape[:-1]), L.min(0) - soft, L.max(0) + soft
    near = ((q > lo) & (q < hi)).all(-1)
    out[near] = spread(q[near], away(q[near], L), soft)
    return out


def stroke(q, pts, half, soft=1.2):
    """A smooth brush stroke. half: its half width, or one for every point."""
    P = np.array(pts, float)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    t = np.linspace(0, s[-1], 7 * len(P))
    L = np.stack([curve(np.stack([s, P[:, i]], 1))(t) for i in (0, 1)], 1)
    H = np.interp(t, s, np.broadcast_to(half, len(P)))
    out, m = np.zeros(q.shape[:-1]), H.max() + soft
    near = ((q > L.min(0) - m) & (q < L.max(0) + m)).all(-1)
    n, d = q[near], np.full(near.sum(), 1e9)
    for a, b, g, h in zip(L[:-1], L[1:], H[:-1], H[1:]):
        e = b - a
        k = np.clip((n - a) @ e / (e @ e + 1e-9), 0, 1)
        d = np.minimum(d, np.linalg.norm(n - a - k[:, None] * e, axis=1) - g - (h - g) * k)
    out[near] = spread(n, d, soft)
    return out


def ovals(q, items, soft=1.2):
    """Spots: (x, y, r) or (x, y, rx, ry) or with a turn in degrees after those."""
    out = np.zeros(q.shape[:-1])
    for x, y, a, *r in items:
        b, g = (r + [a, 0])[0] if r else a, math.radians(r[1]) if len(r) > 1 else 0
        near = (np.abs(q - (x, y)) < max(a, b) + soft).all(-1)
        n = q[near] - (x, y)
        n = np.stack([n[:, 0] * math.cos(g) + n[:, 1] * math.sin(g), n[:, 1] * math.cos(g) - n[:, 0] * math.sin(g)], -1) / (a, b)
        out[near] = np.maximum(out[near], spread(n, (np.linalg.norm(n, axis=1) - 1) * min(a, b), soft))
    return out


def scales(q, size, deg=0.0, thick=.05):
    """Rows of round scales that open towards the tail. Gives the line, how far down each scale a place is, and a number for each scale."""
    g = math.radians(deg)
    u, v = (q[..., 0] * math.cos(g) - q[..., 1] * math.sin(g)) / size, (q[..., 1] * math.cos(g) + q[..., 0] * math.sin(g)) / size * 1.12
    best, who = np.full(u.shape, -1e9), np.zeros(u.shape)
    ring = np.full(u.shape, 1e9)
    # the scale nearest the head lies on top
    for k in range(3, -3, -1):
        c = np.floor(u * 2) + k
        o = (c % 2) * .5
        r = np.round(v - o)
        d = np.hypot((u - c / 2), (v - r - o)) - .56
        new = (d < 0) & (best < -1e8)
        ring = np.where(new, -d, ring)
        who = np.where(new, np.sin(c * 12.99 + r * 78.23) * 43758.5 % 1, who)
        best = np.where(new, 0, best)
    return 1 - step(thick * .8, thick * 1.5, ring), np.clip(ring / .56, 0, 1), who


class Long(Trace):
    """A trace of a fish that is turned towards you on its icon: it is really longer than it is drawn."""

    def __init__(self, *a, long=1.0):
        super().__init__(*a)
        self.long = long

    def __call__(self, pts):
        return [(q[0] * self.long, *q[1:]) for q in super().__call__(pts)]


class Icon:
    def __init__(self, name, ink, deg, size, wide, beat, cruise, square=2.05, ends=(.12, .20), spine=(.55, 13), long=1.0, push=0, trace=None, outline=None, **move):
        """deg: how far the icon's fish points up. size: icon pixels to a stud. wide: how thick the body is against its height, as
        (place from tail 0 to nose 1, share). long: how much longer than drawn, for a fish that is turned towards you.
        push: how many pixels further forward its markings go, since its face goes round the front. trace: another way from pixels to
        fish space. outline: a body outline to use in place of the traced one."""
        d = TRACED[name]
        self.parts = {p["name"]: p for p in d["parts"]}
        self.push = push
        self.eye, self.cheek, self.ink = d["eyes"][0], d["cheeks"][0], ink
        body = np.array(outline or next(p["polygon"] for n, p in self.parts.items() if n.startswith("body")), float)
        self.T = T = trace or Long(*((body.max(0) + body.min(0)) / 2), size, deg, long=long)
        self.s = Sculpt(beat, cruise, ink, **move)
        L = line([q[:2] for q in T(body)], 10)
        self.x0, self.x1 = x0, x1 = L[:, 0].min() + .02, L[:, 0].max() - .01
        xs = x0 + (x1 - x0) * (1 - np.cos(np.linspace(0, PI, 22))) / 2  # closer together at both ends
        cuts = [self.cross(L, x) for x in np.clip(xs, x0 + .015, x1 - .015)]
        self.top, self.low = [(x, b) for x, (a, b) in zip(xs, cuts)], [(x, a) for x, (a, b) in zip(xs, cuts)]
        share = curve(wide)
        k = np.array([(b - a) / 2 for a, b in cuts])
        self.wide = [(x, float(h * share((x - x0) / (x1 - x0)))) for x, h in zip(xs, k)]
        self.whole = lambda p: loft(p, x0, x1, self.top, self.low, self.wide, square, ends, (.03, .05))
        self.back(*spine)
        self.s.whole = self.whole
        self.free = list(FIN)

    def back(self, share, deg):
        x0, x1 = self.x0, self.x1
        a = x0 + (x1 - x0) * share
        self.s.rig.spine([a, a - (a - x0) * .45, x0 + (a - x0) * .12], [deg * .4, deg * .7, deg], .55, head=7, roll=4)

    @staticmethod
    def cross(L, x):
        A, B = L, np.roll(L, -1, 0)
        on = (A[:, 0] - x) * (B[:, 0] - x) <= 0
        z = A[on, 1] + (B[on, 1] - A[on, 1]) * (x - A[on, 0]) / (B[on, 0] - A[on, 0] + 1e-12)
        return z.min(), z.max()

    def px(self, x, z):
        """Fish space back to icon pixels."""
        c, s = math.cos(self.T.a), math.sin(self.T.a)
        x = x / self.T.long
        return np.stack([self.T.c[0] + (x * c - z * s) / self.T.k, self.T.c[1] - (x * s + z * c) / self.T.k], -1)

    def skin(self, a, b):
        x, z = self.T.one(a, b)
        return x, self.s.skin_y(x, z), z

    # ---- body and face

    def body(self, colour, mouth=None, shine=(), cheek=None, tris=2000, rim=.04, step_=.036, extra=None, lips=None, lipw=.06, inside="8a2226", tongue="f0746a", high=.15, ahead=.15, rim_tris=900, hole=None, edge=.026):
        """colour(q, v, p): the paint, from icon pixels, the height from belly 0 to back 1, and the place itself. shine: small lights, as
        (x, y, radius) in pixels. cheek: its place in studs, (x, z, radius) or (x, y, z, radius), when the icon's own does not fit.
        hole(p): cut out of the body, for a mouth at the end of a tube."""
        s, T = self.s, self.T
        whole = self.whole = extra(self.whole) if extra else self.whole
        s.whole = whole
        shell = whole if hole else None
        if hole:
            whole = lambda p, w=whole: cut(w(p), hole(p), .03)
        top, low = held(self.top), held(self.low)
        cx = cheek if cheek and len(cheek) == 4 else (cheek[0], s.skin_y(*cheek[:2]), *cheek[1:]) if cheek else (*self.skin(*self.cheek["c"]), self.cheek["rx"] * T.k)
        light = [(*self.skin(a, b), r * T.k) for a, b, r in shine]

        def paint(p, n):
            x = np.clip(p[..., 0], self.x0, self.x1)
            v = (p[..., 2] - low(x)) / np.maximum(top(x) - low(x), .05)
            q = self.px(p[..., 0], p[..., 2])
            q[..., 0] -= self.push * step(170, 330, q[..., 0])
            c = colour(q, v, p)
            c = mix(c, hexc("ffffff"), dots(p, light, .015) * .75)
            c = blush(c, p, cx[:3], cx[3])
            return mouth.paint(c, p, whole, self.ink, lips=lips, lipw=lipw, edge=edge, inside=inside, tongue=tongue) if mouth else c
        zs, ws = [q[1] for q in self.top + self.low], [q[1] for q in self.wide]
        s.body(whole, (self.x0 - .15, 0, min(zs) - .15), (self.x1 + ahead, max(ws) + .15, max(zs) + high), paint, mouth, step_=step_, tris=tris, rim=rim, rim_tris=rim_tris, shell=shell)

    def jaw(self, pts, wide, smile=.09, meet=.8, depth=.15, tongue=.6, seam=(-.075, -.07), small=.62, lick=(.62, .72)):
        """An open mouth seen from the side, drawn in icon pixels. wide: the head's half width there.
        small: its size against the icon's; a mouth goes round the snout, so it looks larger on the model. lick: where the tongue lies and how long it is."""
        ax, ay = self.px(self.x1, 0)[0], pts[0][1]
        P = self.T([(min(ax + (a - ax) * small, a) if a < ax else a, ay + (b - ay) * max(small, .74), *r) for a, b, *r in pts])
        L = np.array([q[:2] for q in P])
        lo, hi = L.min(0), L.max(0)
        x = min(hi[0], self.x1)
        a = lo[0] + (x - lo[0]) * lick[0]
        z = min(q[1] for q in L)
        t = ((a, 0, z + .02), ((x - lo[0]) * lick[1], wide * .62, (hi[1] - lo[1]) * .27)) if tongue else None
        m = Mouth(self.s, "side", P, depth=depth, lip=.012, wide=.04, smile=smile, half=wide * 1.25, meet=meet, seam=seam, gum=.08, tongue=t, reach=.3)
        m.steep = .5
        return m

    def grin(self, z, k=1.0, start=.55, deep=.18, reach=.3, meet=.42):
        """An open smile on the front of a round face, at height z."""
        P = [(-.23, .10), (0, .05), (.23, .10), (.26, .05), (.18, -.15), (0, -.25), (-.18, -.15), (-.26, .05)]
        P = [(a * k, z + b * k) for a, b in P]
        xs = np.linspace(0, 6, 3000)
        front = xs[self.whole(np.stack([xs, 0 * xs, 0 * xs + z - .1 * k], -1)) < 0].max()
        m = Mouth(self.s, "front", P, depth=deep, lip=0, start=front - start, reach=reach, meet=meet, tongue=((front - .24, 0, z - .22 * k), (.18, .16 * k, .12 * k)))
        m.steep = .5
        return m

    def eyes(self, look=(.32, 1, .06), turn=.35, grow=.94, at=None, bulge=.20, rise=.10):
        x, z, r = at or (*self.T.one(*self.eye["c"]), self.eye["rx"] * self.T.k * grow)
        self.s.eyes(x, z, r, look=look, turn=turn, bulge=bulge, rise=rise)

    # ---- fins

    def spot(self, small=False):
        """A place on the sheet: a whole square, or a quarter of the last one."""
        if small:
            if not getattr(self, "quarters", None):
                x, y, w, h = self.free.pop()
                self.quarters = [(x + i * w // 2, y + j * h // 2, w // 2, h // 2) for i in (0, 1) for j in (0, 1)]
            return self.quarters.pop()
        return self.free.pop(0)

    def fin(self, part, name, paint, kind="up", small=False, thick=.12, points=34, count=2, deg=None, lag=.8, deep=.12, out=None, root=None, sharp=88, grow=1.0, rate=1, side=None, tilt=None, tip=None, pair=None, swing=None):
        """kind: 'tail', 'up' on the back, 'down' under the belly, 'side' for a breast fin and 'pelvic' for the pair below.
        pair: (y, degrees) makes two of a tail, back or belly fin, that far from the middle and leaning out by so much, so layers never share one plane."""
        T, s = self.T, self.s
        q = self.parts[part]
        P = np.array([w[:2] for w in T(q["polygon"])], float)
        R = np.array([w[:2] for w in T(root or q["root"])], float)
        f = lambda A: self.whole(np.stack([A[:, 0], 0 * A[:, 0], A[:, 1]], -1))
        o = R.mean(0)
        if kind in ("tail", "up", "down"):  # sink the root into the body
            for _ in range(4):
                w = f(P)
                g = np.stack([f(P + e) - f(P - e) for e in (np.array((.02, 0)), np.array((0, .02)))], -1)
                g /= np.linalg.norm(g, axis=1, keepdims=True) + 1e-9
                P = P - g * np.where(w < .05, np.clip(w + deep, 0, .06), 0)[:, None]
        S = []
        for i, a in enumerate(P):
            u, v = P[i - 1] - a, P[(i + 1) % len(P)] - a
            g = math.degrees(math.acos(np.clip(u @ v / (np.linalg.norm(u) * np.linalg.norm(v) + 1e-9), -1, 1)))
            b = (a - o) * grow
            S.append((*b, 1) if g < sharp else tuple(b))

        def fn(q_, d, a):
            x, z = q_[..., 0] / grow + o[0], q_[..., 1] / grow + o[1]
            if kind in ("tail", "up", "down"):  # no dark edge where the fin grows out of the body
                w = self.whole(np.stack([x, 0 * x, z], -1))
                d = d + .3 * step(.06, .02, w)
            return paint(self.px(x, z), d, a)
        far = max(S, key=lambda w: math.hypot(w[0], w[1]))
        opt = dict(points=points, thick=thick, count=count, root=(0, 0), tip=tip or far[:2], band=.07)
        box = self.spot(small)
        if pair:
            y, g = pair[0], math.radians(pair[1])
            m = deg or 8
            s.fin(name, box, S, fn, (o[0], y, o[1]), u=(1, 0, 0), v=(0, math.sin(g), math.cos(g)), both=True,
                  swing=swing or (lambda e: (lambda i: [((e, 0, 0), m * (1 + .4 * i), 1, 0, lag + .8 * i), (Z, m * .8, 1, 0, lag + .7 * i)])), **opt)
        elif swing:
            s.fin(name, box, S, fn, (o[0], 0, o[1]), swing=swing, **opt)
        elif kind == "tail":
            m = deg or 14
            opt["tip"] = (min(w[0] for w in S), 0)
            s.fin(name, box, S, fn, (o[0], 0, o[1]), swing=lambda e: (lambda i: [(Z, m, 1, 0, 2.5 + .6 * i)]), **opt)
        elif kind in ("up", "down"):
            m = (deg or 7) * (1 if kind == "up" else -1)
            s.fin(name, box, S, fn, (o[0], 0, o[1]), swing=lambda e: (lambda i: [(X, m * (1 + .4 * i), 1, 0, lag + .8 * i)]), **opt)
        elif kind == "side":
            y = s.skin_y(*o)
            m = deg or 16
            s.fin(name, box, S, fn, (o[0], y - .02, o[1]), u=side or (.84, -.52, .02), v=(.04, tilt or -.08, 1), both=True,
                  swing=lambda e: (lambda i: [((0, 0, e), m * (.75 if i else 1), rate, 0, .9 * i, 6 * (not i)), ((-e, 0, 0), 12, rate, 0, 1.2 + .9 * i)]), **opt)
        else:
            zs = held(self.low)(o[0])
            y = out if out is not None else .5 * held(self.wide)(o[0])
            z = max(o[1], zs)
            ys = s.skin_y(o[0], z + .12)
            s.fin(name, box, S, fn, (o[0], min(y, ys), z + .10), u=(1, -.1, 0), v=(0, -(tilt or .35), 1), both=True,
                  swing=lambda e: (lambda i: [((e, 0, 0), 11, 1, 0, 1), (Y, 8, 1, 0, 2)]), **{**opt, "count": 1})

    def rays(self, cols, centre, n, streak=None, w=.10, k=.75, edge=.05, inner=None, light=None, lit=(0, 1), over=None, spots=None, far=1.0, run=(.12, .95)):
        """A fin's paint. cols: colours from root 0 to tip 1. centre: where its rays meet, in icon pixels. n: rays to a half turn."""
        stops = [(i / (len(cols) - 1), c) for i, c in enumerate(cols)] if isinstance(cols, (list, tuple)) and isinstance(cols[0], str) else cols

        def fn(q, d, a):
            a = a * far
            c = fade(a, stops)
            g = np.arctan2(q[..., 1] - centre[1], q[..., 0] - centre[0]) * n / PI
            e = np.abs(g - np.round(g))
            if light:
                c = mix(c, hexc(light), (1 - step(.10, .30, np.abs(g - np.round(g) - .27))) * step(.25, .7, a) * .45)
            if streak:
                c = mix(c, hexc(streak), (1 - step(w * .6, w * 1.4, e)) * step(run[0], run[0] + .15, a) * (1 - step(run[1] - .1, run[1], a)) * k)
            if over:
                c = over(c, q, d, a)
            if inner:
                c = mix(c, hexc(inner), (1 - step(edge * 1.45, edge * 2.0, d)) * step(.12, .3, a) * .85)
            return mix(c, hexc(self.ink), 1 - step(edge * .85, edge * 1.15, d))
        return fn

    def done(self, **extra):
        rig = self.s.done()
        return rig


def shade(c, v, lo=.18, hi=1.0, dark="000000", k=.10):
    """A little darker under the belly."""
    return mix(c, hexc(dark), (1 - step(0, lo, v)) * k)


FLAT = [(0, .75), (.12, .55), (.4, .50), (.75, .56), (.92, .80), (1, 1.0)]  # a tall, thin reef fish
ROUND = [(0, .55), (.15, .56), (.5, .64), (.8, .74), (1, .85)]  # one that looks at you with a round face
FRONT = dict(look=(.86, .60, .06), turn=.5)


def blue_tang():
    f = Icon("blue-tang", "1f2257", 5, 112, ROUND, 1.4, 2.8, ends=(.12, .42), long=1.08, push=34, glide=.5, blink=3.0, bob=.09)
    navy = [(108, 182), (108, 292), (135, 268), (165, 262), (205, 272), (240, 262), (262, 232), (270, 186), (292, 134), (332, 102), (378, 96), (344, 80), (300, 78), (232, 98), (172, 138), (128, 186)]
    isle = [(172, 206), (170, 220), (192, 224), (228, 206), (252, 172), (254, 152), (234, 150), (196, 174)]

    def colour(q, v, p):
        c = fade(v, [(0, "0f6be6"), (.25, "157cf6"), (.6, "2690fb"), (1, "4db0ff")])
        head = region(q, [(268, 210), (290, 135), (345, 98), (420, 95), (520, 150), (520, 260), (450, 325), (370, 330), (300, 290)])
        c = mix(c, fade(v, [(.1, "1f86fa"), (.5, "2f98fd"), (1, "5cbcff")]), head)
        c = mix(c, hexc("262a63"), region(q, navy))
        return mix(c, fade(v, [(.4, "2f93fb"), (.8, "45a6ff")]), region(q, isle))
    m = f.grin(.00, .86)
    f.body(colour, m, shine=[(378, 124, 12), (398, 133, 6), (404, 146, 3.5)], cheek=(f.x1 - .62, .02, .17), tongue="fb7d74")
    y = dict(streak="ffb300", light="ffe54e", k=.8)
    f.fin("tail", "Tail", f.rays(["ffc400", "ffd90a", "ffe21c"], (150, 232), 9, **y), "tail", points=30)
    f.fin("dorsal", "Fin", f.rays(["1f8cff", "ffd000", "ffe01a"], (300, 330), 22, far=1.0, over=lambda c, q, d, a: c, **y))
    f.fin("anal", "FinC", f.rays(["ffc800", "ffdc14"], (270, 230), 16, **y), "down")
    f.fin("near pelvic", "Belly", f.rays(["2a93fb", "4aabff"], (380, 330), 8, streak="1668d8"), "pelvic", points=22)
    f.fin("near pectoral", "Side", f.rays(["ffc60a", "ffe21c"], (318, 285), 9, **y), "side", points=28)
    f.eyes(at=(f.x1 - .46, .34, .255), **FRONT)
    return f.done()


def yellow_tang():
    f = Icon("yellow-tang", "73270b", 3, 112, FLAT, 1.3, 2.7, glide=.5, blink=3.4)

    def colour(q, v, p):
        c = fade(v, [(0, "f9ad04"), (.18, "fdc105"), (.5, "fdd606"), (.8, "fee41a"), (1, "ffe54e")])
        c = mix(c, hexc("fcc404"), region(q, [(120, 250), (170, 205), (230, 170), (275, 150), (340, 200), (330, 245), (270, 262), (210, 300), (170, 285)], 9) * .55)
        return mix(c, hexc("fff7a8"), stroke(q, [(150, 200), (200, 140), (265, 105), (340, 103), (395, 120)], [1, 4, 5, 4, 1], 2.5) * .8)
    m = f.jaw([(434, 226, 1), (446, 227), (468, 220), (520, 216, 1), (520, 250, 1), (474, 251), (458, 248), (445, 237)], .22)
    f.body(colour, m, shine=[(320, 111, 11), (345, 110, 6), (300, 116, 4)], lips="fff08a", lipw=.05, inside="8f1f1c")
    y = dict(streak="f59a04", light="ffe95c", k=.8)
    f.fin("tail", "Tail", f.rays(["fdb404", "fdd108", "ffde28"], (150, 233), 12, **y), "tail", points=30)
    f.fin("dorsal", "Fin", f.rays(["fdb904", "fdca08", "ffd21a"], (285, 260), 26, **y), points=40, count=3)
    f.fin("anal", "FinC", f.rays(["fdae04", "fdc80a", "ffd21a"], (265, 220), 24, **y), "down")
    f.fin("near pelvic", "Belly", f.rays(["fdb404", "fee63a"], (392, 325), 12, **y), "pelvic", points=20, small=True)
    f.fin("near pectoral", "Side", f.rays(["fdc207", "fee63a", "ffe64e"], (358, 256), 11, **y), "side", points=28)
    f.eyes()
    return f.done()


def butterflyfish():
    f = Icon("butterflyfish", "6b1d0c", 1, 112, FLAT, 1.35, 2.5, ends=(.12, .07), glide=.5, blink=3.0)
    bars = [([(180, 20), (199, 70), (206, 125), (178, 190), (164, 248), (180, 310), (200, 370)], 17), ([(290, 20), (308, 54), (317, 101), (291, 170), (277, 225), (275, 294), (280, 370)], 18),
            ([(404, 90), (388, 130), (373, 175), (372, 232), (380, 271), (366, 340)], 16)]

    def colour(q, v, p):
        c = fade(q[..., 1], [(40, "ffdf80"), (100, "fffdf8"), (240, "fdf6ee"), (300, "e6dcec"), (350, "dccfe6")])
        c = mix(c, fade(q[..., 1], [(20, "ffb414"), (110, "ffc52c"), (180, "ffdb58")]), region(q, [(70, -20), (170, -20), (196, 60), (206, 120), (178, 186), (130, 214), (100, 160)], 3))
        for pts, h in bars:
            c = mix(c, hexc("e87e00"), stroke(q, pts, h + 2.5))
            c = mix(c, fade(q[..., 1], [(40, "ffb21a"), (180, "ff9d08"), (300, "ffa814")]), stroke(q, pts, h - 1))
        c = mix(c, hexc("2f1716"), ovals(q, [(158, 139, 19, 26, 8)]))
        # the icon shows no mouth, only a snout: a small smile line stands in for it
        return mix(c, hexc("6b1d0c"), stroke(q, [(462, 252), (474, 257), (500, 252)], [1.2, 2, 2], .8))
    f.body(colour, None, shine=[(318, 113, 9), (336, 111, 5), (302, 117, 4)])
    y = dict(streak="f7a60c", light="fff8c0", k=.75)
    f.fin("tail", "Tail", f.rays(["ffbe14", "ffdf70", "fff6d8"], (140, 232), 12, **y), "tail", points=30)
    f.fin("dorsal", "Fin", lambda q, d, a: mix(colour(q, a, None), hexc(f.ink), 1 - step(.045, .06, d)), points=42)
    f.fin("anal", "FinC", f.rays(["ffb81c", "ffd838", "ffea70"], (250, 230), 22, **y), "down")
    f.fin("near pelvic", "Belly", f.rays(["ffc21c", "ffe65a"], (345, 335), 12, **y), "pelvic", points=20, small=True)
    f.fin("near pectoral", "Side", f.rays(["ffc414", "ffe44a", "ffe450"], (336, 270), 11, **y), "side", points=28)
    f.eyes()
    return f.done()


def damselfish():
    f = Icon("damselfish", "1d2058", 5, 112, ROUND, 1.45, 2.8, ends=(.12, .42), long=1.08, push=34, glide=.55, blink=2.8)

    def colour(q, v, p):
        back = step(330, 180, q[..., 0] + (q[..., 1] - 200) * .35)
        c = mix(fade(v, [(0, "0f8ff2"), (.3, "0ab4fb"), (.6, "0cc0ff"), (1, "3bc4ff")]), fade(v, [(0, "1467e8"), (.5, "0a7cf8"), (1, "239cff")]), back)
        ring, deep, who = scales(q, 38, -12, .055)
        on = step(345, 300, q[..., 0] + (q[..., 1] - 200) * .25) * step(.04, .14, v)
        c = mix(c, hexc("38b4ff"), step(.12, .30, deep) * (1 - step(.30, .60, deep)) * on * .45)
        c = mix(c, hexc("0a57d8"), ring * on * .85)
        return mix(c, hexc("7be4ff"), stroke(q, [(345, 300), (400, 318), (455, 300), (480, 270)], [.5, 2, 2, .5], 2) * .5)
    m = f.grin(-.12, .86)
    f.body(colour, m, shine=[(328, 107, 15), (370, 119, 8)], cheek=(f.x1 - .62, -.12, .17), tongue="fb7d74")
    b = dict(streak="0f55d4", light="ffef9a", k=.8)
    f.fin("tail", "Tail", f.rays(["1187fb", "3fb0f0", "ffdc3c", "ffd22c"], (150, 216), 11, **b), "tail", points=30)
    f.fin("dorsal", "Fin", f.rays(["0f6ff2", "1c8efc", "3aa6f4", "ffd650"], (330, 320), 30, **b), points=50, sharp=112)
    f.fin("anal", "FinC", f.rays(["1468ec", "2c92f8", "ffd850"], (250, 230), 20, **b), "down")
    f.fin("near pelvic", "Belly", f.rays(["128af8", "4ab8f8", "ffdc50"], (375, 315), 10, **b), "pelvic", points=22)
    f.fin("near pectoral", "Side", f.rays(["1a8cf8", "6cc4f0", "ffe478"], (340, 262), 10, **b), "side", points=28)
    f.eyes(at=(f.x1 - .46, .20, .25), **FRONT)
    return f.done()


def angelfish():
    f = Icon("angelfish", "14205a", 3, 110, FLAT, 1.25, 2.7, glide=.45, blink=3.3)
    lines = [[(120, 30), (180, 72), (211, 112), (207, 159), (173, 197), (157, 236), (165, 283), (192, 321), (207, 345)], [(180, 10), (222, 50), (246, 93), (238, 135), (200, 190), (184, 236), (192, 283), (227, 335)],
             [(222, 10), (258, 60), (272, 100), (269, 135), (250, 182), (211, 228), (211, 275), (231, 314), (258, 345)], [(255, 10), (285, 50), (302, 92), (304, 135), (289, 182), (246, 228), (240, 270), (262, 312), (290, 340)],
             [(290, 10), (320, 50), (338, 89), (344, 128), (327, 174), (318, 215), (300, 250), (300, 300), (322, 340)]]

    def colour(q, v, p):
        c = fade(q[..., 1], [(60, "2f9df2"), (130, "1a72d8"), (220, "0c50c0"), (330, "0a2f92")])
        c = mix(c, fade(q[..., 1], [(30, "aeeaff"), (110, "4cc6fa"), (170, "2aa6f0")]), region(q, [(300, -20), (420, -20), (520, 180), (450, 200), (400, 130), (345, 128), (322, 80)], 6))
        for L in lines:
            c = mix(c, fade(q[..., 1], [(40, "ffc41c"), (120, "ffe22a"), (260, "ffd81c"), (330, "ff9f1c")]), stroke(q, L, 4.6))
        c = mix(c, hexc("46b2f2"), region(q, [(349, 138), (405, 128), (455, 172), (510, 180), (510, 320), (400, 318), (350, 280), (326, 205)]))
        c = mix(c, hexc("17246c"), region(q, [(355, 146), (402, 137), (446, 172), (430, 200), (460, 220), (440, 308), (400, 308), (358, 270), (335, 205)]))
        c = mix(c, hexc("5cc8f6"), region(q, [(418, 214), (440, 186), (470, 180), (500, 196), (470, 208), (440, 212), (420, 226)]))
        return mix(c, fade(q[..., 1], [(200, "ffe22c"), (240, "ffd010"), (300, "f9a808")]), region(q, [(397, 262), (410, 230), (445, 211), (480, 200), (530, 190), (530, 260), (450, 304), (412, 300)]))
    m = f.jaw([(433, 227, 1), (446, 227), (464, 222), (520, 216, 1), (520, 251, 1), (474, 250), (460, 249), (446, 239)], .22)
    f.body(colour, m, shine=[(356, 98, 11), (372, 110, 5)], lips="ffe65a", lipw=.05, inside="8f1f1c")
    y = dict(streak="f5a008", light="ffe650", k=.75)

    def dorsal(q, d, a):
        c = colour(q, a, None)
        rear = step(235, 165, q[..., 0] + (q[..., 1] - 80) * .15)
        c = mix(c, fade(q[..., 1], [(30, "ffc008"), (128, "ffd60a"), (155, "2c90dc"), (190, "1c66cc")]), rear * (1 - step(150, 200, q[..., 1]) * .6))
        for L in lines[:2]:
            c = mix(c, hexc("ffe22a"), stroke(q, L, 4.6))
        c = mix(c, hexc("f79a08"), np.maximum(stroke(q, [(140, 62), (90, 58), (45, 66)], [3, 3, 1]), stroke(q, [(150, 88), (120, 82), (85, 76)], [3, 3, 1])) * .8)
        return mix(c, hexc(f.ink), 1 - step(.045, .06, d))
    f.fin("tail", "Tail", f.rays(["fba60c", "fdd20c", "ffe21c"], (145, 226), 11, **y), "tail", points=30)
    f.fin("dorsal", "Fin", dorsal, points=44, count=3)
    f.fin("anal", "FinC", f.rays([(0, "0c3cae"), (.35, "1484f0"), (.62, "3cb8f0"), (.74, "ffd62c"), (1, "ffce14")], (300, 260), 26, streak="0b2f8c", light="8ae0ff"), "down", points=40)
    f.fin("near pelvic", "Belly", f.rays(["1a78e4", "2cb0f8", "ffdc2c"], (385, 310), 14, streak="0c50b8"), "pelvic", points=26)
    f.fin("near pectoral", "Side", f.rays(["1c7cd8", "f2c81c", "ffe230", "ffe230"], (338, 264), 11, **y), "side", points=28)
    f.eyes()
    return f.done()


def moorish_idol():
    f = Icon("moorish-idol", "1d1c42", 3, 104, FLAT, 1.15, 2.4, glide=.45, blink=3.5)

    def colour(q, v, p):
        c = fade(q[..., 1], [(60, "ffffff"), (240, "f8f5fa"), (300, "ddd6ec"), (360, "e6e0f0")])
        c = mix(c, hexc("ffd91c"), stroke(q, [(262, 62), (272, 110), (258, 150), (225, 195), (188, 222)], [4, 9, 13, 13, 9], 2))
        c = mix(c, hexc("2b2a52"), stroke(q, [(262, 48), (284, 74), (288, 110), (274, 165), (242, 225), (234, 290), (226, 350), (170, 420)], [3, 10, 17, 22, 24, 22, 22, 18]))
        c = mix(c, fade(q[..., 1], [(60, "ffe224"), (200, "ffd21a"), (340, "ffb818")]), stroke(q, [(282, 38), (308, 58), (322, 92), (306, 159), (281, 225), (270, 290), (245, 352), (190, 420)], [5, 10, 14, 17, 17, 15, 12, 9]))
        c = mix(c, hexc("2b2a52"), stroke(q, [(320, 20), (368, 60), (396, 110), (386, 165), (376, 220), (370, 275), (362, 335), (340, 410)], [4, 14, 28, 40, 42, 36, 34, 34]))
        c = mix(c, hexc("55548c"), region(q, [(345, 150), (352, 118), (384, 124), (410, 150), (396, 152)], 5) * .5)
        return mix(c, hexc("ffdf2a"), ovals(q, [(420, 216, 9, 7)], 4) * .9)
    m = f.jaw([(437, 227, 1), (449, 227), (468, 220), (520, 214, 1), (520, 255, 1), (474, 254), (460, 250), (448, 238)], .2)
    f.body(colour, m, shine=[(382, 134, 7), (398, 142, 4)], lips="ffffff", lipw=.05, inside="8f1f24")
    y = dict(streak="f2a20a", light="ffe650", k=.75)

    def dorsal(q, d, a):
        c = colour(q, a, None)
        c = mix(c, fade(q[..., 0], [(20, "cfd0e2"), (150, "f4f2f8")]), step(262, 232, q[..., 0]) * step(100, 70, q[..., 1] - (q[..., 0] < 120) * 60))
        e = np.minimum(1, .25 + step(60, 220, q[..., 0]))  # the long thread has a thinner rim
        return mix(c, hexc(f.ink), 1 - step(.04 * e, .058 * e, d))
    f.fin("tail", "Tail", f.rays(["f9a60c", "fdce12", "ffe230"], (205, 240), 12, **y), "tail", points=30)
    f.fin("dorsal", "Fin", dorsal, points=52, count=4, deg=6, thick=.10, tip=(-2.2, .6))
    f.fin("anal", "FinC", lambda q, d, a: mix(colour(q, a, None), hexc(f.ink), 1 - step(.045, .06, d)), "down", points=36)
    f.fin("near pelvic", "Belly", f.rays(["2b2a52", "3a3968"], (365, 340), 9, streak="17163a"), "pelvic", points=22)
    f.fin("near pectoral", "Side", f.rays(["2b2a52", "c89a24", "ffd61c", "ffe040"], (362, 268), 11, **y), "side", points=28)
    f.eyes()
    return f.done()


def wrasse():
    f = Icon("wrasse", "1b1f56", 17, 100, [(0, .55), (.3, .62), (.7, .74), (.9, .95), (1, 1.05)], 1.3, 2.9, spine=(.62, 16), glide=.55, blink=3.0)

    def colour(q, v, p):
        x = (p[..., 0] - f.x0) / (f.x1 - f.x0)
        c = fade(v, [(0, "b9b4f6"), (.14, "d9e4ff"), (.30, "a8d8ff"), (.40, "2fb4ff"), (.52, "128cfa")])
        c = mix(c, fade(v, [(.05, "cfe0ff"), (.3, "f4f9ff"), (.5, "e2efff")]), step(.72, .80, x + (v - .3) * .10))
        c = mix(c, hexc("ffffff"), 0)
        y0, y1 = .53 - .04 * step(.3, 0, x), .69 - .05 * step(.6, .95, x)
        hi = fade(x, [(.0, "e6ecff"), (.18, "f2ecfa"), (.34, "ff8f9c"), (.50, "ff9a5c"), (.62, "ffc21c"), (1, "ffd428")])
        yel = fade(x, [(0, "ff9a4c"), (.25, "ffae30"), (.5, "ffc51c"), (1, "ffd840")])
        c = mix(c, yel, step(y1 - .01, y1 + .01, v))
        c = mix(c, hi, step(y1 + .13, y1 + .20, v))
        c = mix(c, hexc("142a86"), step(y0 - .012, y0 + .012, v) * (1 - step(y1 - .012, y1 + .012, v)))
        c = mix(c, hexc("8fd0ff"), stroke(q, [(362, 88), (356, 112), (372, 138), (400, 146)], [1, 2.4, 2.4, 1]))
        return c
    m = f.jaw([(438, 80, 1), (450, 78), (470, 70), (530, 56, 1), (530, 106, 1), (472, 103), (460, 104), (448, 91)], .26, smile=.03, seam=(-.045, -.04), small=.5)
    f.body(colour, m, shine=[(372, 44, 6), (346, 48, 4)], lips="eaf4ff", lipw=.05)
    b = dict(streak="1c3cb8", light="dff4ff", k=.75)
    f.fin("tail", "Tail", f.rays(["1c56dc", "2f9cf8", "8adcff"], (150, 168), 12, **b), "tail", points=32, deg=16)
    f.fin("dorsal", "Fin", f.rays(["2a50d0", "7486f4", "9ab4fb", "bcd8ff"], (330, 200), 26, **b), points=34)
    f.fin("anal", "FinC", f.rays(["2c6ce4", "5cb0f8", "c0eaff"], (290, 120), 18, **b), "down")
    f.fin("near pelvic", "Belly", f.rays(["6ab8fa", "d6f0ff"], (385, 135), 12, streak="2f7ce0"), "pelvic", points=20, small=True)
    f.fin("near pectoral", "Side", f.rays(["9cd4fc", "dcf0ff", "eef8ff"], (362, 118), 11, streak="4f9ce8"), "side", points=28)
    f.eyes()
    return f.done()


def parrotfish():
    f = Icon("parrotfish", "42204f", 3, 110, [(0, .6), (.2, .58), (.6, .72), (.85, .85), (1, 1.0)], 1.2, 2.7, ends=(.12, .28), glide=.5, blink=3.4)
    pal = ["1fdcd0", "2ae6b8", "74eb8e", "a8ee74", "d6ec62", "58e4a8"]

    def colour(q, v, p):
        ring, deep, who = scales(q, 36, -6, .05)
        c = tone(v, pal[0])
        t = np.clip(who * .55 + .5 * (1 - np.abs(v - .52) * 2.1), 0, .999) * len(pal)
        for i, h in enumerate(pal):
            c = np.where((t >= i)[..., None] & (t < i + 1)[..., None], hexc(h), c)
        c = mix(c, hexc("c8a4f4"), step(.30, .20, v) * (who > .35) * .9)
        c = mix(c, hexc("ffb3bd"), step(.22, .12, v) * (who < .6) * .9)
        c = mix(c, hexc("ffffff"), step(.15, .3, deep) * (1 - step(.3, .65, deep)) * .25)
        c = mix(c, hexc("16a8b0"), ring * .8)
        face = region(q, [(330, 60), (420, 60), (520, 150), (520, 260), (440, 300), (372, 285), (338, 235), (328, 160)])
        c = mix(c, fade(v, [(.1, "2ad0c4"), (.3, "7eea90"), (.5, "3ce0c0"), (1, "26d8dc")]), face)
        c = mix(c, hexc("b795f2"), np.maximum(stroke(q, [(362, 92), (340, 130), (333, 175), (338, 222), (362, 262)], [15, 22, 24, 22, 13]), ovals(q, [(385, 122, 22), (356, 118, 20), (346, 250, 17)])))
        c = mix(c, hexc("cdb4fa"), ovals(q, [(350, 128, 13), (330, 170, 12), (338, 214, 12)], 5) * .8)
        return mix(c, fade(q[..., 1], [(150, "ffe45a"), (190, "ffc828"), (240, "ffa82c")]), region(q, [(420, 193), (440, 168), (462, 148), (520, 140), (520, 262), (462, 252), (434, 230)]))
    m = f.jaw([(424, 192, 1), (440, 199), (463, 203), (530, 201, 1), (530, 228, 1), (478, 227), (462, 227), (444, 215)], .30)
    f.body(colour, m, shine=[(275, 91, 10), (300, 86, 6), (462, 162, 6)], lips="ffd23c", lipw=.04)
    st = [(0, "2f5ae0"), (.25, "4a80f0"), (.42, "b8a8f0"), (.55, "ff8fa0"), (.8, "ff8a74"), (1, "ffb464")]
    b = dict(streak="4a3ca8", light="ffd8dc", k=.6)
    f.fin("tail", "Tail", f.rays([(0, "18c8b8"), (.3, "3c70ea"), (.45, "c0b0f4"), (.6, "ff8898"), (1, "ff9a6c")], (145, 200), 13, **b), "tail", points=30)
    f.fin("dorsal", "Fin", f.rays([(0, "18b4c0"), (.28, "3c70ea"), (.40, "b8a8f4"), (.50, "ff7f98"), (1, "ff8a78")], (285, 300), 30, **b), points=38, count=3)
    f.fin("anal", "FinC", f.rays([(0, "3c58d8"), (.5, "6c80f0"), (.62, "f0b0c8"), (1, "ffa45c")], (270, 220), 24, **b), "down")
    f.fin("near pelvic", "Belly", f.rays(["10c4b8", "3ce8c0", "c0f088"], (370, 270), 12, streak="0c94a4"), "pelvic", points=24)
    f.fin("near pectoral", "Side", f.rays([(0, "14c8c4"), (.35, "48dcc0"), (.6, "ff9c90"), (1, "ff7c84")], (334, 236), 11, streak="18a0ac"), "side", points=28)
    f.eyes()
    return f.done()


def triggerfish():
    f = Icon("triggerfish", "15162a", 2, 110, FLAT, 1.05, 2.3, ends=(.12, .24), spine=(.45, 11), glide=.4, blink=3.6)
    spots_ = [(183, 245, 26), (237, 290, 23), (300, 316, 32, 23), (353, 280, 27, 23), (413, 299, 25, 17), (364, 335, 26, 19), (313, 360, 22, 11), (249, 341, 22, 15, 20), (194, 303, 17, 18), (138, 242, 9, 15), (157, 276, 9, 11), (126, 222, 12, 11)]

    def colour(q, v, p):
        c = fade(v, [(0, "232436"), (.5, "2c2d42"), (1, "3b3c55")])
        sad = region(q, [(212, 142), (236, 104), (305, 78), (365, 78), (396, 112), (356, 158), (302, 212), (246, 196)])
        g = (q[..., 0] * .95 - (q[..., 1] - 130) * .42) / 20
        c = mix(c, fade(q[..., 1], [(90, "ffe03c"), (150, "ffcf1c"), (205, "ff9d10")]), sad)
        c = mix(c, hexc("3560ae"), sad * (1 - step(.17, .25, np.abs(g - np.round(g) + .06 * np.sin(q[..., 1] / 11)))) * step(97, 112, q[..., 1]))
        c = mix(c, fade(v, [(0, "cfc9e4"), (.3, "f6f3f8")]), ovals(q, spots_))
        c = mix(c, fade(q[..., 0], [(90, "ffae14"), (160, "ffd42a")]), stroke(q, [(60, 222), (100, 218), (135, 203), (164, 190)], [26, 14, 9, 7]))
        return mix(c, fade(q[..., 1], [(170, "ffe43c"), (220, "ffcf14"), (275, "ffa80c")]), region(q, [(410, 226), (424, 196), (446, 172), (530, 160), (530, 290), (454, 281), (420, 254)]))
    m = f.jaw([(449, 225, 1), (461, 221), (478, 214), (530, 210, 1), (530, 244, 1), (478, 244), (466, 239), (456, 231)], .24)
    f.body(colour, m, shine=[(400, 130, 5), (412, 141, 3), (456, 192, 6)], lips="ffe04a", lipw=.05)
    w = dict(streak="8f94cc", light="ffffff", k=.7)
    f.fin("tail", "Tail", f.rays([(0, "ffae14"), (.22, "ffae14"), (.24, "24253a"), (.38, "24253a"), (.42, "b8bbe6"), (.68, "dcdcf4"), (.80, "ffd23c"), (1, "ffc21c")], (125, 222), 13, **w), "tail", points=30, thick=.15)
    f.fin("rear dorsal", "Fin", f.rays(["ff9f0c", "ffc42c", "dcd8f0", "e6e6fa"], (215, 175), 16, **w))
    f.fin("spine dorsal", "FinB", f.rays(["33344c", "44455f", "2c2d42"], (350, 130), 10, streak="1b1c30"), points=26, small=True)
    f.fin("anal", "FinC", f.rays(["ff9f0c", "ffc42c", "dcd8f0", "e6e6fa"], (210, 280), 16, **w), "down")
    f.fin("belly fin", "FinD", f.rays(["33344c", "2c2d42"], (300, 360), 8, streak="1b1c30"), "down", points=20, small=True, count=1)
    f.fin("near pectoral", "Side", f.rays(["ffae14", "ffd860", "dcdcf4", "eeeefc"], (326, 252), 11, **w), "side", points=26)
    f.eyes()
    return f.done()


def cowfish():
    f = Icon("cowfish", "7a3f06", 3, 116, [(0, .7), (.15, .72), (.5, .84), (.8, .84), (1, .85)], 1.5, 1.9, square=2.7, ends=(.12, .34), long=1.1, spine=(.4, 10), glide=.35, blink=2.9, bob=.12)
    xf = f.x1

    def extra(w):
        def whole(p):
            d = w(p)
            a = np.stack([p[..., 0], np.abs(p[..., 1]), p[..., 2]], -1)
            d = blend(d, rod(a, [(.72, .52, .72), (.78, .60, 1.10), (.86, .68, 1.46)], [.22, .12, .045]), .16)
            return blend(d, rod(p, [(xf - .25, 0, -.23), (xf + .10, 0, -.20), (xf + .15, 0, -.20)], [.26, .15, .19]), .10)
        return whole
    hole = lambda p: rod(p, [(xf + .27, 0, -.20), (xf + .6, 0, -.18)], [.085, .16])
    sp = [(286, 158, 11), (240, 191, 10), (276, 211, 9), (178, 220, 10), (216, 245, 8), (158, 244, 6), (184, 262, 10), (315, 290, 13), (350, 307, 10), (281, 320, 9), (268, 122, 9), (228, 128, 8), (196, 176, 9), (393, 148, 8), (412, 285, 9), (390, 312, 6), (205, 200, 6), (246, 290, 7), (330, 330, 6), (150, 215, 5)]

    def colour(q, v, p):
        c = fade(v, [(0, "ee9204"), (.3, "fbb206"), (.65, "fecb0a"), (1, "ffdc2c")])
        # six-sided plates
        g = q / 58.0
        u, w = g[..., 0], g[..., 1] * 1.1547
        best, two = np.full(u.shape, 9.0), np.full(u.shape, 9.0)
        for j in (-1, 0, 1, 2):
            r = np.floor(w) + j
            for i in (-1, 0, 1, 2):
                k = np.floor(u - (r % 2) * .5) + i + (r % 2) * .5
                d = np.hypot(u - k - .10 * np.sin(k * 9 + r * 5), (w - r) * .866 - .08 * np.sin(k * 5 + r * 7))
                two, best = np.where(d < best, best, np.minimum(two, d)), np.minimum(best, d)
        e = two - best
        c = mix(c, hexc("fff08c"), step(.17, .06, e) * step(.02, .06, e) * .6)
        c = mix(c, hexc("e08c00"), 1 - step(.03, .08, e))
        face = step(.70, .95, p[..., 0])
        c = mix(c, fade(v, [(0, "f8ac06"), (.5, "fecb0c"), (1, "ffdc2c")]), face * .75)
        c = mix(c, hexc("fff6cc"), ovals(q, sp) * (1 - face * .8) * .95)
        c = mix(c, hexc("ffe85a"), step(xf + .10, xf + .16, p[..., 0]))  # the lips
        return mix(c, hexc("7a2c12"), (1 - step(.0, .035, hole(p))) * step(xf, xf + .06, p[..., 0]))
    # the icon also has a smile, but the tube is a cowfish's real mouth, so it is the only one here
    f.body(colour, None, shine=[(312, 130, 9), (330, 124, 5)], cheek=(f.x1 - .60, .02, .17), extra=extra, hole=hole, step_=.034, tris=3000, high=.95, ahead=.45, rim_tris=1500)
    y = dict(streak="f3a208", light="fff2a0", k=.75)
    f.fin("tail", "Tail", f.rays(["fcb80a", "fed41c", "ffe65a"], (145, 232), 12, **y), "tail", points=30)
    f.fin("dorsal", "Fin", f.rays(["fcb40a", "fed01c", "ffe250"], (225, 160), 14, **y), deg=16)
    f.fin("anal", "FinC", f.rays(["fcb40a", "fed01c", "ffe250"], (200, 280), 14, **y), "down", deg=16)
    f.fin("near pectoral", "Side", f.rays(["fcc00e", "ffe04a", "ffe352"], (308, 254), 11, **y), "side", points=28, rate=1.5, deg=20)
    f.eyes(at=(f.x1 - .42, .34, .24), **FRONT)
    return f.done()


SLIM = [(0, .52), (.25, .62), (.6, .76), (.85, .88), (1, 1.0)]  # a long fish


def gill(c, q, pts, light, dark, w=2.6):
    c = mix(c, hexc(dark), stroke(q, [(x - 4, y) for x, y in pts], [.5] + [w] * (len(pts) - 2) + [.5], 2) * .55)
    return mix(c, hexc(light), stroke(q, pts, [.5] + [w] * (len(pts) - 2) + [.5]) * .9)


def goatfish():
    f = Icon("goatfish", "7a1834", 3, 102, SLIM, 1.35, 2.9, spine=(.6, 14), glide=.55, blink=3.2)

    def colour(q, v, p):
        c = fade(v, [(0, "f0cfe0"), (.16, "f9ded8"), (.28, "ff9a90"), (.42, "f8505a"), (.7, "f42a44"), (1, "e01c40")])
        ring, deep, who = scales(q, 17, -8, .07)
        on = step(322, 300, q[..., 0])
        c = mix(c, hexc("ff8a86"), step(.2, .35, deep) * (1 - step(.35, .7, deep)) * on * .30)
        c = mix(c, hexc("cf1f48"), ring * on * step(.22, .34, v) * .55)
        c = mix(c, hexc("ffc63c"), region(q, [(112, 190), (200, 174), (290, 141), (352, 116), (346, 140), (290, 166), (200, 189)]))
        face = region(q, [(336, 70), (420, 60), (520, 130), (520, 240), (380, 246), (338, 215), (322, 170), (324, 115)])
        c = mix(c, fade(v, [(0, "f6d6dc"), (.25, "ffece0"), (.42, "ffd2b8"), (.60, "ff7a68"), (.85, "f63a48")]), face)
        return gill(c, q, [(348, 96), (328, 125), (322, 165), (338, 210), (375, 240)], "ffb0a4", "c02a48")
    m = f.jaw([(431, 180, 1), (446, 179), (466, 169), (530, 158, 1), (530, 200, 1), (472, 199), (455, 196), (441, 189)], .24)
    f.body(colour, m, shine=[(352, 96, 6), (370, 92, 4)], lips="ffc8b0", lipw=.065)
    r = dict(streak="d02a40", light="ffd8a8", k=.7)
    f.fin("tail", "Tail", f.rays(["ee3a48", "ff7a58", "ffb070"], (150, 188), 12, **r), "tail", points=36)
    f.fin("dorsal front", "Fin", f.rays(["ee3444", "ff7250", "ffa866"], (330, 150), 18, **r), points=34, sharp=105)
    f.fin("dorsal rear", "FinB", f.rays(["ee3444", "ff7a58", "ffb070"], (225, 150), 15, **r), points=30, sharp=105, small=True)
    f.fin("anal fin", "FinC", f.rays(["f46a68", "ff9468", "ffc080"], (225, 205), 14, **r), "down", points=30, sharp=105, small=True)
    f.fin("pelvic fin near", "Belly", f.rays(["f88a70", "ffc078", "ffe08c"], (345, 235), 14, **r), "pelvic", points=26)
    f.fin("pectoral fin", "Side", f.rays(["ff9a4c", "ffd468", "ffe88c"], (338, 206), 11, streak="ee7a3c", light="fff4b8"), "side", points=26)
    f.fin("barbel near", "Whisker", lambda q, d, a: mix(fade(a, [(0, "ffd8cc"), (1, "fff0e4")]), hexc(f.ink), 1 - step(.012, .022, d)), "pelvic", points=22, out=.12, thick=.07, tilt=.12, small=True)
    f.eyes()
    return f.done()


def red_snapper():
    f = Icon("red-snapper", "7a1016", 6, 108, SLIM, 1.3, 3.0, spine=(.55, 14), glide=.55, blink=3.3)

    def colour(q, v, p):
        c = fade(v, [(0, "e8c4d4"), (.14, "f8dcd0"), (.28, "ffa894"), (.45, "fb5a50"), (.75, "ee3034"), (1, "d81c28")])
        ring, deep, who = scales(q, 21, -14, .06)
        on = step(338, 312, q[..., 0] + (q[..., 1] - 180) * .1)
        c = mix(c, hexc("ffb8a4"), ring * on * .62)
        c = mix(c, hexc("d02028"), step(.45, .9, deep) * on * step(.3, .5, v) * .25)
        face = region(q, [(330, 70), (420, 60), (530, 140), (530, 270), (420, 300), (356, 280), (332, 235), (308, 190), (322, 130)])
        c = mix(c, fade(v, [(0, "f0ccd0"), (.18, "ffeadc"), (.36, "ffc8b0"), (.52, "ff7c6c"), (.8, "f0403e")]), face)
        return gill(c, q, [(342, 100), (322, 132), (308, 188), (330, 232), (352, 274), (392, 292)], "ffc0b0", "b82028", 3)
    m = f.jaw([(420, 185, 1), (436, 182), (458, 171), (530, 156, 1), (530, 218, 1), (474, 219), (456, 216), (436, 204)], .30)
    f.body(colour, m, shine=[(312, 95, 9), (290, 108, 5), (350, 92, 5)], lips="ffc4b0", lipw=.07)
    r = dict(streak="c01c28", light="ffd0c0", k=.75)
    f.fin("tail", "Tail", f.rays(["e42c34", "fb5a50", "ff8a74"], (145, 215), 13, **r), "tail", points=36)
    f.fin("dorsal", "Fin", f.rays(["e02a32", "f84c46", "ff8068"], (320, 280), 34, **r), points=56, sharp=115, count=3)
    f.fin("anal fin", "FinC", f.rays(["ea4844", "ff7c68", "ffa88c"], (230, 240), 18, **r), "down", points=34, sharp=112)
    f.fin("pelvic fin near", "Belly", f.rays(["f05048", "ff8c74", "ffbc9c"], (350, 270), 14, **r), "pelvic", points=30, sharp=112)
    f.fin("pectoral fin", "Side", f.rays(["e43c3c", "ff7260", "ffa48c"], (320, 226), 11, **r), "side", points=28)
    f.eyes()
    return f.done()


def goby():
    f = Icon("goby", "5c1a10", 13, 108, [(0, .62), (.3, .72), (.6, .80), (.85, .86), (1, .9)], 1.5, 2.2, ends=(.12, .42), long=1.12, push=30, spine=(.55, 15), glide=.6, blink=2.6)
    sp = [(155, 193, 12, 17), (190, 172, 13, 22, 12), (234, 176, 17, 32, 6), (276, 143, 12, 28, 10), (276, 187, 9, 12), (186, 206, 7), (211, 206, 7, 9), (250, 214, 5), (302, 185, 6, 8), (306, 150, 8, 18, 10), (134, 200, 6), (170, 214, 4), (330, 118, 10, 7), (357, 112, 8, 5), (320, 140, 5), (215, 146, 8, 6), (165, 168, 7, 5), (256, 126, 9, 6), (330, 160, 4)]

    def colour(q, v, p):
        c = fade(v, [(0, "e8bcae"), (.2, "f8dcc4"), (.45, "ffe4c4"), (.75, "ffc888"), (1, "ffa84c")])
        c = mix(c, fade(v, [(0, "f0cbb8"), (.3, "fbe6d0"), (.7, "fff0da"), (1, "ffb45c")]), step(318, 345, q[..., 0]))
        c = mix(c, fade(v, [(.2, "ffa040"), (.6, "fb8a1e")]), ovals(q, sp) * .95)
        return gill(c, q, [(332, 118), (317, 150), (318, 185), (340, 215)], "fff4e4", "e0a080", 2)
    m = f.grin(.02, .82)
    f.body(colour, m, shine=[(333, 118, 10), (350, 108, 6), (228, 140, 6), (182, 155, 5)], cheek=(f.x1 - .60, .02, .16), tongue="fb8070")
    r = dict(streak="ff9630", k=.7)
    dorsal = lambda c, q, d, a: mix(c, hexc("fb8c26"), ovals(q, [(265, 50, 9, 8), (242, 65, 9, 7), (276, 78, 7, 10, 20), (262, 98, 6, 9, 20), (186, 98, 9), (165, 116, 9, 7), (185, 122, 7, 9), (205, 125, 6, 8), (290, 95, 5, 8, 20)]))
    f.fin("tail", "Tail", f.rays(["ffb868", "ffe4c4", "fff6ea"], (150, 200), 10, **r), "tail", points=32, thick=.15)
    f.fin("dorsal front", "Fin", f.rays(["ff9c44", "ffd8ac", "fff4e4"], (320, 160), 13, over=dorsal, **r), points=30, thick=.14)
    f.fin("dorsal rear", "FinB", f.rays(["ff9c44", "ffd8ac", "fff4e4"], (225, 190), 12, over=dorsal, **r), points=28, thick=.14)
    f.fin("anal fin", "FinC", f.rays(["f8a870", "ffd8b8", "fff0e0"], (205, 225), 11, **r), "down", points=26)
    f.fin("pelvic fin far", "Belly", f.rays(["f0a078", "ffcca8", "ffe0c4"], (410, 220), 10, **r), "pelvic", points=24, tilt=.5)
    f.fin("pectoral fin", "Side", f.rays(["ffa850", "ffdcb0", "fff4e6"], (335, 215), 11, **r), "side", points=30, thick=.15, deg=20, side=(.90, -.40, .02), tilt=-.40)
    f.eyes(at=(f.x1 - .50, .33, .245), look=(.80, .66, .16), turn=.5, bulge=.32)
    return f.done()


def flounder():
    f = Icon("flounder", "5a2410", 7, 112, [(0, .6), (.15, .46), (.5, .44), (.8, .62), (.93, .86), (1, 1.0)], .95, 2.1, ends=(.12, .30), long=1.06, push=38, spine=(.6, 13), glide=.45, blink=3.5)
    sp = [(263, 115, 15, 14), (222, 138, 10, 12), (205, 160, 10, 7), (278, 193, 17, 17), (208, 199, 13), (174, 170, 7), (245, 265, 15, 14), (299, 285, 11), (298, 230, 9), (340, 100, 14, 9), (300, 98, 10, 6), (320, 128, 8), (200, 235, 8), (238, 226, 8), (262, 240, 6), (180, 200, 5), (150, 205, 7), (138, 178, 6), (290, 150, 7), (330, 290, 7), (350, 270, 8), (375, 262, 6), (222, 250, 5), (310, 255, 5), (188, 150, 5), (246, 165, 5), (325, 175, 5), (270, 290, 7), (165, 225, 4), (360, 290, 5), (285, 260, 4)]

    def colour(q, v, p):
        c = fade(v, [(0, "8a4a1e"), (.3, "9c5826"), (.7, "a8642e"), (1, "b8783c")])
        b = np.sin(q[..., 0] / 17 + 2 * np.sin(q[..., 1] / 23)) * np.sin(q[..., 1] / 15 + 1.5 * np.sin(q[..., 0] / 29))
        c = mix(c, hexc("8a4820"), step(.15, .40, b) * .55)
        c = mix(c, hexc("6f3616"), stroke(q, [(115, 208), (170, 212), (225, 200), (270, 178), (318, 172)], [2, 2, 2, 2, .6]) * .8)
        c = mix(c, hexc("e2a45a"), ovals(q, sp, 1.6) * .95)
        face = region(q, [(332, 165), (345, 128), (385, 112), (430, 98), (520, 110), (520, 220), (450, 232), (380, 218), (345, 200)], 2)
        return mix(c, fade(v, [(.2, "cf8c48"), (.6, "bc7638"), (1, "bb7838")]), face * .9)
    m = f.grin(.16, .76, start=.5)
    f.body(colour, m, shine=[(325, 95, 7), (345, 98, 4)], cheek=(f.x1 - .54, .14, .14), tongue="fb8070")
    r = dict(streak="a8602a", light="ffe8a8", k=.8)
    f.fin("tail", "Tail", f.rays(["d89040", "f4bc62", "fbd488"], (140, 196), 12, **r), "tail", points=32)
    f.fin("dorsal frill", "Fin", f.rays(["d08838", "f2b65c", "fbd488"], (290, 290), 40, w=.16, **r), points=52, count=3, lag=.4)
    f.fin("anal frill", "FinC", f.rays(["d08838", "f2b65c", "fbd488"], (285, 130), 40, w=.16, **r), "down", points=52, count=3, lag=.4)
    f.fin("pelvic fin", "Belly", f.rays(["dc9844", "fbd07c"], (440, 245), 12, **r), "pelvic", points=22, small=True)
    f.fin("pectoral fin", "Side", f.rays(["e0a04a", "f8c86c", "ffe09c"], (380, 222), 11, **r), "side", points=26)
    f.eyes(at=(f.x1 - .36, .44, .205), look=(.80, .62, .14), turn=.5, bulge=.30)
    return f.done()


def cod():
    f = Icon("cod", "3f2416", 6, 104, SLIM, 1.25, 2.6, spine=(.58, 14), glide=.5, blink=3.4)
    rng = np.random.default_rng(4)
    dotsp = [(x + rng.uniform(-6, 6) + 6 * (i % 2), 62 + i * 13 + rng.uniform(-4, 4), rng.uniform(2.4, 5.6), rng.uniform(3, 7), rng.uniform(0, 40)) for i in range(11) for x in np.arange(110, 330, 15)]

    def colour(q, v, p):
        c = fade(v, [(0, "e6cbbf"), (.16, "f6e4d2"), (.32, "f0d8b4"), (.5, "cfa870"), (.8, "a87c4a"), (1, "8c643a")])
        c = mix(c, hexc("6c4424"), ovals(q, dotsp) * step(.36, .46, v) * .85)
        c = mix(c, hexc("fff4e0"), stroke(q, [(108, 172), (160, 168), (210, 150), (260, 125), (330, 118)], [2, 3, 3, 3, 2]))
        face = region(q, [(330, 68), (420, 60), (530, 100), (530, 230), (400, 232), (340, 215), (314, 180), (314, 130)])
        c = mix(c, fade(v, [(0, "e8cec2"), (.2, "fbead6"), (.42, "f4d8b4"), (.62, "c89c68"), (.85, "a4794a")]), face)
        return gill(c, q, [(342, 104), (320, 132), (314, 168), (334, 208), (372, 230)], "fff2e0", "96683e", 3)
    m = f.jaw([(418, 152, 1), (434, 152), (460, 138), (530, 122, 1), (530, 184, 1), (468, 185), (450, 181), (433, 168)], .30)
    f.body(colour, m, shine=[(300, 80, 7), (324, 78, 4), (352, 92, 4)], lips="f0d4ac", lipw=.065)
    r = dict(streak="96602a", light="ffe49c", k=.8)
    f.fin("tail", "Tail", f.rays(["b88444", "e0a852", "f2c66c"], (135, 175), 13, **r), "tail", points=34)
    f.fin("dorsal front", "Fin", f.rays(["b88040", "e4ac50", "f4c868"], (330, 150), 17, **r), points=30)
    f.fin("dorsal rear", "FinB", f.rays(["b88040", "e4ac50", "f4c868"], (225, 160), 15, **r), points=30)
    f.fin("anal fin rear", "FinC", f.rays(["c08c4c", "eab860", "f8d07c"], (200, 200), 14, **r), "down", points=26, small=True)
    f.fin("anal fin front", "FinD", f.rays(["c08c4c", "eab860", "f8d07c"], (270, 225), 13, **r), "down", points=24, small=True)
    f.fin("pelvic fin near", "Belly", f.rays(["c89450", "ecba60", "f8d480"], (350, 230), 12, **r), "pelvic", points=22, small=True)
    f.fin("pectoral fin", "Side", f.rays(["d09c54", "f0c068", "fbd888"], (322, 194), 11, **r), "side", points=26)
    f.fin("chin barbel", "Whisker", f.rays(["f0dcc4", "c8a484"], (464, 190), 3, edge=.022), "down", points=20, small=True, deg=12, thick=.08)
    f.eyes()
    return f.done()


PLUMP = [(0, .56), (.25, .64), (.6, .76), (.85, .84), (1, .9)]


def sardine():
    f = Icon("sardine", "3a1f26", 13, 108, PLUMP, 1.5, 3.2, ends=(.12, .42), long=1.14, push=38, spine=(.55, 14), glide=.6, blink=2.9)

    def colour(q, v, p):
        c = fade(v, [(0, "d4d2e4"), (.14, "f0f2f8"), (.38, "dde9f4"), (.56, "aecbe4"), (.66, "5d9bd0"), (.85, "3f83bd"), (1, "3676b0")])
        ring, deep, who = scales(q, 34, -20, .05)
        on = step(312, 292, q[..., 0]) * step(.12, .22, v)
        c = mix(c, hexc("ffffff"), step(.10, .22, deep) * (1 - step(.22, .5, deep)) * on * .35)
        c = mix(c, mix(tone(v, "9ab4cc"), hexc("2c6498"), step(.5, .7, v)), ring * on * .8)
        face = region(q, [(318, 150), (330, 108), (370, 84), (440, 70), (540, 90), (540, 240), (400, 250), (340, 222), (320, 185)])
        c = mix(c, fade(v, [(0, "dfe0ec"), (.25, "fbfcfe"), (.55, "e6eff8"), (.72, "c0d8ec"), (.86, "5f9fd2"), (1, "4488c2")]), face)
        return gill(c, q, [(352, 92), (326, 120), (317, 160), (330, 205), (362, 235)], "f4fafe", "88a8c4", 2.4)
    m = f.grin(-.08, .80)
    f.body(colour, m, shine=[(355, 77, 13, ), (320, 84, 11), (283, 93, 11), (236, 110, 12), (196, 130, 10), (163, 150, 7)], cheek=(f.x1 - .66, -.10, .16), tongue="fb8070")
    r = dict(streak="7c95ae", light="ffffff", k=.7)
    f.fin("tail", "Tail", f.rays(["9cb8d0", "c4d4e2", "e4ecf4"], (150, 180), 9, **r), "tail", points=36, thick=.14)
    f.fin("dorsal", "Fin", f.rays(["6f93b4", "a8c0d4", "d4e0ea"], (320, 120), 11, **r), points=30, thick=.14)
    f.fin("pelvic fin far", "FinC", f.rays(["7c97b0", "a0b6ca"], (240, 230), 9, **r), "down", points=22, small=True, count=1)
    f.fin("belly fin near", "Side", f.rays(["b8cce0", "dce8f2", "f2f7fb"], (345, 200), 10, **r), "side", points=28, side=(.88, -.42, .02), tilt=-.34)
    f.eyes(at=(f.x1 - .52, .19, .24), **FRONT)
    return f.done()


def mackerel():
    f = Icon("mackerel", "1f1c48", 11, 106, PLUMP, 1.6, 3.6, ends=(.12, .42), long=1.14, push=38, spine=(.55, 14), glide=.6, blink=3.1)
    bars = [[(130, 128), (126, 140), (133, 153)], [(154, 110), (148, 128), (152, 142), (160, 152)], [(186, 94), (178, 112), (180, 128), (190, 145)], [(222, 78), (212, 98), (214, 116), (228, 138)],
            [(258, 66), (248, 86), (250, 104), (265, 126)], [(292, 58), (281, 76), (284, 92), (296, 110)], [(326, 52), (314, 66), (314, 80)]]

    def colour(q, v, p):
        x = (p[..., 0] - f.x0) / (f.x1 - f.x0)
        c = fade(v, [(0, "c8c4e4"), (.16, "eeecf6"), (.50, "ffffff")])
        blue = fade(v, [(.5, "36b4f8"), (.7, "2a9cec"), (1, "2a80cc")])
        c = mix(c, blue, step(.525, .55, v))
        for b in bars:
            c = mix(c, hexc("17549c"), stroke(q, b, [3] + [6] * (len(b) - 2) + [4.5]))
        face = region(q, [(308, 150), (318, 108), (352, 78), (430, 66), (540, 90), (540, 240), (380, 250), (326, 212), (308, 180)])
        c = mix(c, fade(v, [(0, "d8d4ec"), (.25, "fcfcfe"), (.60, "f0f6fc"), (.74, "b8d8f2"), (.88, "3f9ade"), (1, "2f84cc")]), face)
        return gill(c, q, [(340, 86), (314, 116), (306, 155), (320, 198), (352, 226)], "f2f8fe", "6c8cc0", 2.6)
    m = f.grin(-.06, .80)
    f.body(colour, m, shine=[(345, 74, 8), (322, 79, 9), (285, 83, 8), (248, 92, 8), (212, 108, 7), (176, 126, 6)], cheek=(f.x1 - .66, -.08, .16), tongue="fb8070")
    r = dict(streak="2458a4", light="b8d8f8", k=.7)
    f.fin("tail", "Tail", f.rays(["2f6cbc", "4a8edc", "74b0ee"], (138, 170), 10, **r), "tail", points=36, thick=.14)
    f.fin("dorsal", "Fin", f.rays(["2c68b8", "4c90dc", "7cb6f0"], (310, 120), 12, **r), points=28, thick=.13)
    f.fin("second dorsal", "FinB", f.rays(["2f6cbc", "74b0ee"], (180, 130), 8, streak="2458a4"), points=18, small=True, count=1)
    f.fin("anal fin", "FinC", f.rays(["2f6cbc", "5c9ce4"], (200, 215), 8, streak="2458a4"), "down", points=18, small=True, count=1)
    f.fin("pelvic fin near", "Belly", f.rays(["9cb8dc", "d0e0f2", "f0f6fc"], (340, 225), 10, streak="6c90c0"), "pelvic", points=24)
    f.fin("pectoral fin", "Side", f.rays(["b8cce8", "e0eaf6", "f6f9fd"], (322, 195), 10, streak="6c90c0"), "side", points=26)
    f.eyes(at=(f.x1 - .52, .21, .24), **FRONT)
    return f.done()


SCULPTED = {**SCULPTED, "blue-tang": blue_tang, "yellow-tang": yellow_tang, "butterflyfish": butterflyfish, "damselfish": damselfish, "angelfish": angelfish, "moorish-idol": moorish_idol, "wrasse": wrasse,
           "parrotfish": parrotfish, "triggerfish": triggerfish, "cowfish": cowfish, "goatfish": goatfish, "red-snapper": red_snapper, "goby": goby, "flounder": flounder, "cod": cod, "sardine": sardine, "mackerel": mackerel}
