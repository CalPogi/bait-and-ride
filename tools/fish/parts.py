"""What many fish share: skin patterns, fin paint, fin motion and the Kit that puts a fish together from a few numbers."""
from fishkit import *

A, B, C_ = AREAS["a"], AREAS["b"], AREAS["c"]
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


# ---- paint

def rays(b, n, w=0.1):
    """Soft lines fanning out from a fin's root."""
    k = b * n
    return 1 - step(w * 0.4, w * 1.6, np.abs(k - np.round(k)))


def shade(c, v, dark=0.16, light=0.10):
    """Lighter towards the back, a touch darker under the belly."""
    c = mix(c, np.ones(3), light * (1 - step(0.0, 0.45, v)))
    return mix(c, c * np.array([0.62, 0.52, 0.66]), dark * 2 * step(0.68, 1.0, v))


def flat(like, col):
    return np.broadcast_to(hexc(col), like.shape + (3,))


def tones(v, back, side, belly, line=0.62, soft=0.08):
    """Back, side and belly colours running into each other."""
    c = mix(flat(v, back), hexc(side), step(0.04, 0.36, v))
    return mix(c, hexc(belly), step(line - soft, line + soft, v))


def scales(c, t, v, dark, nx=15, nv=9, k=0.45, t0=0.06, t1=0.62, rim=None):
    """Rows of round scales between t0 and t1."""
    row = np.floor(v * nv)
    d = np.hypot(((t * nx + (row % 2) * 0.5) % 1 - 0.5) * 1.05, v * nv - row - 0.1)
    on = step(t0, t0 + 0.06, t) * (1 - step(t1 - 0.03, t1, t)) * (1 - step(0.84, 0.95, v))
    c = mix(c, hexc(dark), step(0.30, 0.62, d) * on * k)
    return mix(c, hexc(rim), (1 - step(0.05, 0.11, np.abs(d - 0.60))) * on * 0.8) if rim else c


def band(x, x0, w, soft=0.03):
    """1 inside a stripe of half width w round x0."""
    return 1 - step(w - soft, w + soft, np.abs(x - x0))


def gill(c, t, v, at, col, k=0.7, lo=0.28, hi=0.78):
    """The curved line behind the head."""
    d = np.abs(t - (at - 0.035 * ((v - 0.52) / 0.3) ** 2))
    return mix(c, hexc(col), (1 - step(0.004, 0.011, d)) * step(lo, lo + 0.05, v) * (1 - step(hi - 0.05, hi, v)) * k)


def scatter(seed, r0, r1, n=1500, t=(0.04, 0.94), v=(0.03, 0.9), gap=0.012, tall=2.2):
    """Spots spread evenly by keeping the ones that have room."""
    rng, pts = np.random.default_rng(seed), []
    for _ in range(n):
        a, b, r = rng.uniform(*t), rng.uniform(*v), rng.uniform(r0, r1)
        if all(((a - q[0]) / (r + q[2] + gap)) ** 2 + ((b - q[1]) / ((r + q[2] + gap) * tall)) ** 2 > 1 for q in pts):
            pts.append((a, b, r, r * tall))
    return pts


GLOSS = [(0.83, 0.13, 0.035, 0.06), (0.77, 0.19, 0.016, 0.035)]


def gloss(c, t, v, col="ffffff", k=0.75, items=GLOSS):
    return mix(c, hexc(col), spots(t, v, items) * k)


def fin(root, tip, line=None, edge=None, n=6, w=0.76, k=0.7, dots=None, dot=None):
    """Fin paint: root to tip, ray lines, a dark or bright rim, spots."""
    def fn(a, b):
        c = mix(flat(a, root), hexc(tip), step(0.05, 0.8, a))
        if line:
            c = mix(c, hexc(line), rays(b, n) * step(0.1, 0.3, a) * k)
        if dots:
            c = mix(c, hexc(dot), spots(a, b, dots))
        if edge:
            c = mix(c, hexc(edge), np.maximum(step(w, w + 0.06, a), step(0.41, 0.45, np.abs(b - 0.5)) * step(0.15, 0.5, a)))
        return c
    return fn


# ---- motion

def paddle(s, deg, rate=1.0, speed=0.0, rest=0.0):
    """A side fin's motion: the root rows, the tip follows late. s = +1 on the fish's left."""
    return lambda i: [((0, 0, s), deg * (0.75 if i else 1), rate, speed, 0.9 * i + (0.5 if s > 0 else 0), rest * (not i)),
                      ((-s, 0, 0), deg * 0.7, rate, speed, 1.2 + 0.9 * i, 0)]


def sway(deg, rate=1.0, lag=0.0, speed=0.0, axis=X):
    """An upright fin that bends from side to side, more towards the tip."""
    return lambda i: [(axis, deg * (1 + 0.5 * i), rate, speed, lag + 0.8 * i)]


def wing(s, deg, rate=1.0, lag=0.0, rest=0.0):
    """A flipper that rows up and down, the tip late, and twists as it goes."""
    return lambda i: [((s, 0, 0), deg * (1 + 0.15 * i), rate, 0, lag + 0.8 * i, rest * (not i)), (Y, deg * 0.45, rate, 0, lag + 1.4 + 0.8 * i, 0)]


# ---- shapes

def body5(x0, x1, up, down, wide, mid=(0, 0), fat=1.0, **more):
    """A Loft from lists of radii spread evenly from the tail end to the nose. fat: thicker all round, face included."""
    even = lambda q, k=fat: [(a, b * k) for a, b in zip(np.linspace(0, 1, len(q)), q)]
    body = Loft(x0, x1, even(up), even(down), even(wide), even(mid, 1), **more)
    body.fat = fat
    return body


hump = lambda h, p=0.55, a=0.9: (lambda b: h * math.sin(PI * min(1, b * a + 1 - a)) ** p)   # a rounded fin
swept = lambda h, back=1.6: (lambda b: h * (math.sin(PI * min(1, (1 - b) ** back * 0.92 + 0.08)) ** 0.7))  # higher towards the front or back
spiky = lambda h, n, d=0.25, p=0.5: (lambda b: h * math.sin(PI * min(1, b * 0.88 + 0.12)) ** p * (1 - d * abs(math.cos(PI * n * b))))
hook = lambda h, at=0.70: (lambda b: h * (0.22 * min(1, b / 0.15) + 0.78 * math.exp(-((b - at) / (0.30 if b < at else 0.13)) ** 2)) * (1 if b < at else 1 - 0.75 * (b - at) / (1 - at)))  # sweeps up to a point, then cuts in
taper = lambda w, p=0.8: (lambda a: w * (1 - a) ** p + 0.02)
blade = lambda w, p=0.75: (lambda a: w * (1 - a**1.7) ** p + 0.01)
petal = lambda w: (lambda a: w * math.sin(PI * min(1, 0.16 + 0.84 * a ** 0.85)) ** 0.8 + 0.015)


class Kit:
    """A fish from a body, its paint and a few fins."""

    def __init__(self, sheet, cell, body, skin, fins, beat, cruise, spine=(3, 15), head=8, roll=4, rings=14, sides=14, lag=0.55, axis=Z, back=None, ridge=None, even=0.0, **move):
        o, by, speed = move.get("mouth", (0.45, 0.35, 1.7))
        move["mouth"] = (max(o, 0.68), min(by, 0.30), speed)  # mostly an open, happy mouth, as on the icons
        body.paint(sheet, cell, skin)
        for box, fn in zip((A, B, C_), fins):
            sheet.paint(cell, box, fn)
        self.cell, self.body, self.rig = cell, body, Rig(beat, cruise, **move)
        n, deg = spine
        L = body.x1 - body.x0
        self.L = L
        if n:
            xs = back or list(body.x0 + L * np.linspace(0.56, 0.10, n))
            self.rig.spine(xs, [round(float(q), 2) for q in np.linspace(deg * 0.42, deg, n)], lag, head=head, roll=roll, axis=axis)
        self.end = lag * n + 0.5
        body.add(self.rig, cell, rings, sides, ridge=ridge, even=even)

    def p(self, t, th=0.0):
        """A place on the body: t 0 tail..1 nose, th 0 top..pi bottom on the left side."""
        return self.body.at(np.array(float(t)), np.array(float(th)))

    def crest(self, name, t0, t1, h, lean=0.4, box=A, thick=0.17, deg=8, lag=None, bottom=False, m=8, n=3, k=None, count=2, sink=0.12, flow=0.0):
        """A fin along the back or belly. Long ones get several rows of bones, so they ripple."""
        k = k or max(1, round((t1 - t0) * self.L / 1.1))
        tops = [t0 + (t1 - t0) * (i + 0.5) / k for i in range(k)]
        size = max(h(b) for b in np.linspace(0, 1, 21))
        s, rows = (-1 if bottom else 1), []
        for i, t in enumerate(tops):
            p = self.p(t, PI if bottom else 0)
            late = (lag if lag is not None else 0.6 + (1 - t) * 1.6)
            swing = lambda j, late=late: [(X, s * deg * (1 + 0.5 * j), 1, 0, late + 0.8 * j)] + ([(X, flow, 0, 1.6, late * 1.5 + j)] if flow else [])
            rows.append((p[0], self.rig.chain(f"{name}{chr(97 + i)}" if k > 1 else name, [p, p + (-lean * size * 0.6, 0, s * size)], count, swing)))

        def ch(a, p):
            xs = [r[0] for r in rows]
            if len(rows) == 1:
                return rows[0][1](a, p)
            q = float(np.interp(p[0], xs, range(len(xs))))
            i = min(len(xs) - 2, int(q))
            w = {}
            for r, f in ((rows[i][1], 1 - (q - i)), (rows[i + 1][1], q - i)):
                if f > 0.01:
                    for b, x in r(a, p).items():
                        w[b] = w.get(b, 0) + x * f
            return w
        crest(self.rig, self.cell, box, self.body, t1, t0, h, lean=lean, thick=thick, n=n, m=m, bottom=bottom, ch=ch, sink=sink)

    def leaf(self, name, path, width, box=A, chord=X, thick=0.15, n=5, m=2, count=2, swing=None, under=None):
        leaf(self.rig, self.cell, box, path, width, chord, thick, n, m, ch=self.rig.chain(name, path, count, swing or sway(8)), under=under)

    def tail(self, size=1.0, spread=1.7, box=A, root=0.22, thick=0.2, deg=16, m=8, n=4, count=2, scallop=0.0, dip=0.0):
        """A round or notched tail fin. dip: how much the middle is cut in."""
        at = self.p(0.03) * (1, 0, 0) + (0, 0, float(self.body.mid(0.03)))
        ch = self.rig.chain("Tail", [at, at - (size, 0, 0)], count, lambda i: [(Z, deg, 1, 0, self.end + 0.6 * i)])
        fan(self.rig, self.cell, box, at, (-1, 0, 0), Z, spread, lambda b: size * (1 - 0.36 * np.abs(b) ** 3.0) * (1 - dip * (1 - np.abs(b)) ** 1.2), root=root, thick=thick, n=n, m=m, ch=ch, scallop=scallop)

    def fork(self, up=1.1, down=None, back=0.9, w=0.55, box=A, thick=0.16, deg=10, n=6, axis=Z, shape=taper, wide=0.0, under=None):
        """A forked tail: an upper and a lower blade. axis Y lays it flat, as whales have it."""
        at = self.p(0.05) * (1, 0, 0) + (0, 0, float(self.body.mid(0.05)))
        o = np.array(Y if axis == Y else Z, float)
        for s, h in ((1, up), (-1, down or up)):
            k = abs(h) / up if up else 1
            path = [at + o * s * 0.02, at + (-0.32 * back * k, 0, 0) + o * s * h * 0.28, at + (-0.45 * back * k, 0, 0) + o * s * h * (0.65 + wide), at + (-back * k, 0, 0) + o * s * h]
            name = "TailT" if s > 0 else "TailB"
            side = (lambda i, s=s: [(X, s * 7, 1, 0, self.end + 0.5 * i)]) if axis == Z else (lambda i, s=s: [(X, -s * 7, 1, 0, self.end + 0.4 + 0.5 * i)])
            self.leaf(name, path, shape(w * (0.55 + 0.45 * k)), box, (-1, 0, 0), thick, n, 2, 2, lambda i, side=side: [(axis, deg, 1, 0, self.end + 0.5 * i)] + side(i), under)

    def pecs(self, t, z, size=0.8, box=A, deg=24, rate=1.5, spread=1.6, out=(-0.8, 0.62, -0.12), thick=0.14, root=0.12, across=Z, name="Side", n=3, m=8, rest=10):
        """Round side fins at t along the body and height z."""
        for s in (1, -1):
            at = self.side(t, z, s)
            o = np.array((out[0], s * out[1], out[2]), float)
            fan(self.rig, self.cell, box, at, o, across, spread, size, root=root, thick=thick, n=n, m=m, ch=self.rig.chain(name + "LR"[s < 0], [at, at + o / np.linalg.norm(o) * size], 2, paddle(s, deg, rate, 0, rest)))

    def blades(self, name, t, z, path, w, box=A, deg=12, rate=0.5, thick=0.13, n=5, count=2, chord=X, shape=taper, lag=0.0, m=2, rest=0.0, under=None):
        """Pointed side or belly fins. path: steps outward from the body, for the left side."""
        for s in (1, -1):
            at = self.side(t, z, s)
            P = [at] + [at + np.array(q, float) * (1, s, 1) for q in path]
            c = np.array(chord, float) * (1, s, 1)
            self.leaf(name + "LR"[s < 0], P, shape(w), box, c, thick, n, m, count, lambda i, s=s: [((s, 0, 0), deg * (1 + 0.2 * i), rate, 0, lag + 0.85 * i, rest * (not i)), ((0, 0, s), deg * 0.6, rate, 0, lag + 1 + 0.8 * i, 0)], under)

    def side(self, t, z, s=1, sink=0.05):
        """The point on the skin at t along and height z."""
        th = np.linspace(0.02, PI - 0.02, 60)
        P = self.body.at(np.full(60, float(t)), th)
        i = int(np.argmin(np.abs(P[:, 2] - z)))
        return P[i] * (1, s, 1) - np.array((0, s * sink, 0))

    def face(self, eye, mouth, look=(0.9, 0.85, 0.12), cheek=None, teeth=0, turn=0.5, size=1.0, grin=1.3, arch=((1.0, 4), (-0.8, 12), (-2.0, 20))):
        """arch: see Rig.arch. eye: x, z, radius. mouth: x, z, width, height (and its direction). cheek: x, z, or None to sit under the eye."""
        f = Face(self.rig)
        fat = getattr(self.body, "fat", 1.0)
        r = eye[2] * fat ** 0.7 * 0.76
        x, z = eye[0] + 0.40 * r, eye[1] * fat  # well forward, so both show from the front corner, as on the icons
        cheek = cheek and (cheek[0], cheek[1] * fat)
        t = (x - self.body.x0) / self.L
        y = abs(self.side(t, z)[1]) * 0.72
        cx, cz = cheek or (x - r * 0.25, z - r * 1.22)
        cy = abs(self.side((cx - self.body.x0) / self.L, cz)[1]) * 0.8
        for s in (1, -1):
            f.eye((x, s * y, z), (look[0], s * look[1], look[2]), r, turn=turn)
            f.sticker("cheek", (cx, s * cy, cz), (look[0] * 0.8, s * look[1], -0.05), r * 1.3 * size, r * 0.9 * size, n=8, m=2)
        if mouth:
            f.sticker("mouth", (mouth[0], 0, mouth[1] * fat + 0.16 * r), mouth[4] if len(mouth) > 4 else (1, 0, -0.25), mouth[2] * grin * fat ** 0.7, mouth[3] * grin * fat ** 0.7, teeth=teeth)
        return self.rig.arch(arch) if arch else self.rig

    def ball(self, at, r, box=C_, bone=None, n=6, m=8, u=(0.0, 1.0)):
        """A small ball, such as a lure or a gem."""
        a, b = np.meshgrid(np.linspace(0, PI, n + 1), np.linspace(0, 2 * PI, m + 1), indexing="ij")
        P = np.array(at) + np.stack([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)], -1) * np.array(r)
        P[:, -1] = P[:, 0]
        self.rig.hold = next((b["at"] for b in self.rig.bones if b["name"] == bone), None) if bone else float(at[0])
        self.rig.grid(P, u[0] + (u[1] - u[0]) * a / PI, b / PI % 1, self.cell, box, flip=True, weigh=(lambda i, j, p: {bone: 1.0}) if bone else None)
        self.rig.hold = None

    def cone(self, at, d, r, h, box=C_, sides=5, bend=(0, 0, 0), rows=1, weigh=None):
        """A spike, horn or tooth standing on `at`."""
        at, d = np.array(at, float), np.array(d, float)
        d /= np.linalg.norm(d)
        side = np.cross(d, X if abs(d[0]) < 0.8 else Z)
        side /= np.linalg.norm(side)
        up = np.cross(d, side)
        th = np.linspace(0, 2 * PI, sides + 1)
        k = np.linspace(0, 1, rows + 2)
        P = np.stack([at + d * h * a + np.array(bend, float) * a**2 + (side * np.cos(th)[:, None] + up * np.sin(th)[:, None]) * r * (1 - a) for a in k])
        P[:, -1] = P[:, 0]
        own = self.rig.skin(at) if weigh is None else weigh
        self.rig.hold = float(at[0])
        self.rig.grid(P, np.repeat(k[:, None], sides + 1, 1), np.repeat(np.abs(1 - th / PI)[None], len(k), 0), self.cell, box, weigh=lambda i, j, p: own)
        self.rig.hold = None

    def tube(self, name, C, r, box=C_, side=Y, count=3, swing=None, sides=6, parent=None):
        """A bendy stalk or tentacle along the points C."""
        C = np.array(C, float)
        ch = self.rig.chain(name, C if len(C) >= 8 else through(C, 10), count, swing or sway(8), parent)
        tube(self.rig, self.cell, box, C if len(C) >= 8 else through(C, 10), r if callable(r) else (lambda a: r * (1 - 0.6 * a)), side, sides, ch)
