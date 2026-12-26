"""Shape and paint helpers for the 3D fish (Blender's bpy + numpy). See Brain/Workflow/Fish models.md.

Fish space: +x is forward (nose), +z is up, +y is the fish's left. 1 unit = 1 stud.
A fish is one skinned mesh. Its bones only turn and slide, never scale, so Roblox can move them the same way (Bone.Transform).
Each bone carries its own motion as numbers (see Rig.bone), which board/engine.js plays and the game will copy.
Every fish paints one 256 px cell of a shared 1024 px sheet; cell 0 holds the eyes, mouths and cheeks.
"""
import functools
import inspect
import math
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PI = math.pi
SHEET, CELL = 1024, 256
# pixel boxes inside a cell: x, y (from the top), w, h
AREAS = {"body": (0, 0, 256, 128), "a": (0, 128, 96, 128), "b": (96, 128, 96, 128), "c": (192, 128, 64, 128)}
COMMON = {"eye": (0, 0, 128, 128), "mouth": (128, 0, 128, 96), "cheek": (128, 96, 64, 64), "shine": (192, 96, 64, 64)}
def ink_box(cell):
    """The small square of cell 0 that holds a fish's outline colour."""
    return (cell - 1) % 8 * 16, 192 + (cell - 1) // 8 * 16, 16, 16


SS = 3  # paint at 3x, then shrink


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)])


def step(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.asarray(t)[..., None] if np.ndim(t) else t
    return a * (1 - t) + b * t


def curve(points):
    p = np.array(points, float)
    return PchipInterpolator(p[:, 0], p[:, 1], extrapolate=True)


def spots(u, v, items, soft=0.12):
    """How much each point lies in one of the ovals (u, v, ru, rv)."""
    m = np.zeros(np.shape(u))
    for cu, cv, ru, rv in items:
        d = np.sqrt(((u - cu) / ru) ** 2 + ((v - cv) / rv) ** 2)
        m = np.maximum(m, 1 - step(1 - soft, 1 + soft, d))
    return m


class Sheet:
    def __init__(self):
        self.px = np.full((SHEET, SHEET, 3), 0.5)

    def paint(self, cell, box, fn):
        x, y, w, h = box
        x += cell % 4 * CELL
        y += cell // 4 * CELL
        u, v = np.meshgrid((np.arange(w * SS) + 0.5) / (w * SS), (np.arange(h * SS) + 0.5) / (h * SS))
        # the mesh uses the box minus 2 px on each side; stretch so the paint bleeds past it
        u = (u * w - 2) / (w - 4)
        v = (v * h - 2) / (h - 4)
        c = np.clip(np.broadcast_to(fn(u, v), (h * SS, w * SS, 3)), 0, 1)
        self.px[y : y + h, x : x + w] = c.reshape(h, SS, w, SS, 3).mean((1, 3))


def uv(cell, box, u, v):
    x, y, w, h = box
    X = cell % 4 * CELL + x + 2 + np.clip(u, 0, 1) * (w - 4)
    Y = cell // 4 * CELL + y + 2 + np.clip(v, 0, 1) * (h - 4)
    return X / SHEET, 1 - Y / SHEET


class Rig:
    """The mesh, its bones, and which bones pull each corner."""

    def __init__(self, beat, cruise, glide=0.4, mouth=(0.45, 0.35, 1.7), bob=0.08, blink=3.4):
        """beat: tail beats a second at cruise speed (studs a second); slower or faster swimming slows or quickens them alike. glide: how much it speeds up and coasts. mouth: how open, how far it moves, how fast."""
        self.v, self.f, self.t, self.w, self.at = [], [], [], [], []
        self.hold = None  # while a fin is laid: the x of its root, so that arch() turns it as one piece
        self.move = {"beat": beat, "cruise": cruise, "glide": glide, "mouth": mouth, "blink": blink}
        self.bones = []
        self.skin = lambda p: {"Body": 1.0}
        self.bone("Body", None, (0, 0, 0), slide=[((0, 0, 1), bob, 0, 1.1, 0)])

    def bone(self, name, parent, pivot, swing=(), slide=(), **more):
        """swing: (axis, degrees, beats, speed, lag, rest degrees): turns by rest + degrees * sin(beats * tail beat + speed * time - lag).
        slide: the same, but it moves along the axis in studs."""
        self.bones.append({"name": name, "parent": parent, "pivot": [float(q) for q in pivot], "at": float(pivot[0]) if self.hold is None else self.hold,
                           "swing": [[list(map(float, s[0])), *map(float, s[1:])] + [0.0] * (6 - len(s)) for s in swing],
                           "slide": [[list(map(float, s[0])), *map(float, s[1:])] for s in slide], **more})
        return name

    def spine(self, xs, degrees, lag=0.6, head=4, roll=0, axis=(0, 0, 1)):
        """Bones along the back from the head to the tail; the bend runs down the body as a wave. axis: Z sweeps the tail
        sideways like a fish, Y up and down like a whale."""
        axis = list(map(float, axis))
        self.bones[0]["swing"] = [[axis, -head, 1, 0, 0, 0], [[1, 0, 0], roll, 1, 0, 0.8, 0], [[0, 1, 0], 2.5, 0, 0.8, 0, 0]]
        names, last = ["Body"], 0.6
        for i, (x, deg) in enumerate(zip(xs, degrees)):
            names.append(self.bone(f"Spine{i + 1}", names[-1], (x, 0, 0), [(axis, deg, 1, 0, lag * (i + 1))], bend=last - x))
            last = x
        half = [min(abs(x - y) for y in list(xs) + [xs[0] + 1.0] if y != x) * 0.55 for x in xs]

        def skin(p):
            w, left = {}, 1.0
            for i in range(len(xs) - 1, -1, -1):
                k = float(step(-half[i], half[i], xs[i] - p[0]))
                w[names[i + 1]] = left * k
                left *= 1 - k
            w["Body"] = left
            return w
        self.skin = skin

    def chain(self, name, path, n, swing, parent=None):
        """n bones along a fin or arm. swing(i) gives bone i its motion. Returns the weights for a point `a` of the way along."""
        C = bez(path, 41) if len(path) < 8 else np.array(path, float)
        hold, self.hold = self.hold, float(C[0][0]) if self.hold is None else self.hold
        if parent is None:
            w = self.skin(C[0])
            parent = max(w, key=w.get)
        names = []
        for i in range(n):
            names.append(self.bone(f"{name}{i + 1}", names[-1] if names else parent, C[round(i / n * (len(C) - 1))], swing(i)))
        self.hold = hold

        def weigh(a, p):
            s, w, left = a * n, {}, 1.0
            for i in range(n - 1, -1, -1):
                k = float(step(i - 0.5, i + 0.5, s)) if i else float(step(0, 0.5, s))
                w[names[i]] = left * k
                left *= 1 - k
            for b, q in self.skin(p).items():
                w[b] = w.get(b, 0) + q * left
            return w
        return weigh

    def grid(self, P, U, V, cell, box, flip=False, weigh=None):
        """P: (n, m, 3) points with their texture position; weigh(i, j, p) gives the bones. Zero-size faces are dropped."""
        n, m = P.shape[:2]
        base = len(self.v)
        self.v += [tuple(p) for p in P.reshape(-1, 3)]
        self.at += [float(p[0]) if self.hold is None else self.hold for p in P.reshape(-1, 3)]
        self.w += [weigh(i, j, P[i, j]) if weigh else self.skin(P[i, j]) for i in range(n) for j in range(m)]
        X, Y = uv(cell, box, np.asarray(U, float), np.asarray(V, float))
        for i in range(n - 1):
            for j in range(m - 1):
                q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
                if flip:
                    q = q[::-1]
                out = []
                for a in q:
                    if not any(np.linalg.norm(P[a] - P[b]) < 1e-6 for b in out):
                        out.append(a)
                if len(out) > 2:
                    self.f.append([base + a * m + b for a, b in out])
                    self.t.append([(X[c], Y[c]) for c in out])

    def arch(self, turns):
        """Curls the finished, straight fish in side view. turns: (x, degrees) along the body, degrees = how far the nose end
        points up there. Fins turn as one piece with the place they grow from; the bones and their axes turn along."""
        x = np.linspace(-20, 12, 3201)
        q = sorted(turns)
        h = np.radians(np.interp(x, [a for a, _ in q], [b for _, b in q]))
        k = np.hanning(61)
        h = np.convolve(np.pad(h, 30, mode="edge"), k / k.sum(), "valid")  # no kinks
        cx, cz = (np.concatenate([[0], np.cumsum((f[1:] + f[:-1]) / 2 * np.diff(x))]) for f in (np.cos(h), np.sin(h)))
        cx, cz = cx - np.interp(0, x, cx), cz - np.interp(0, x, cz)

        def turn(v, a):
            g = np.interp(a, x, h)
            return np.array((v[0] * math.cos(g) - v[2] * math.sin(g), v[1], v[0] * math.sin(g) + v[2] * math.cos(g)))
        put = lambda p, a: np.array((np.interp(a, x, cx), 0, np.interp(a, x, cz))) + turn((p[0] - a, p[1], p[2]), a)
        self.v = [tuple(put(p, a)) for p, a in zip(self.v, self.at)]
        for b in self.bones[1:]:
            a = b["at"]
            b["pivot"] = put(b["pivot"], a).tolist()
            for m in b["swing"] + b["slide"]:
                m[0] = turn(m[0], a).tolist()
            for key in ("fold", "shut"):
                if key in b:
                    b[key] = turn(b[key], a).tolist()
        glow = getattr(self, "extra", {}).get("glow", [])
        for g in glow:
            g[1] = put(g[1], next(b["at"] for b in self.bones if b["name"] == g[0])).tolist()
        if np.ptp([b for _, b in q]) > 60:  # a long curl hangs below its head: put its middle back where the fish turns
            c = (np.min(self.v, 0) + np.max(self.v, 0)) / 2 * (1, 0, 1)
            self.v = [tuple(np.array(p) - c) for p in self.v]
            for b in self.bones[1:]:
                b["pivot"] = (np.array(b["pivot"]) - c).tolist()
            for g in glow:
                g[1] = (np.array(g[1]) - c).tolist()
        return self

    def weights(self):
        """The four strongest bones of every corner, as (index, weight) lists."""
        at = {b["name"]: i for i, b in enumerate(self.bones)}
        out = []
        for w in self.w:
            top = sorted(((q, at[b]) for b, q in w.items() if q > 0.002), reverse=True)[:4]
            total = sum(q for q, _ in top)
            out.append([(i, q / total) for q, i in top])
        return out


class Loft:
    """A body along x. up/down/wide are point lists of the radii, mid the height of the widest line."""

    def __init__(self, x0, x1, up, down, wide, mid=((0, 0), (1, 0)), nose=3.0, tail=3.0, axis="x"):
        self.x0, self.x1, self.nose, self.tail, self.axis = x0, x1, nose, tail, axis
        self.up, self.down, self.wide, self.mid = map(curve, (up, down, wide, mid))

    def at(self, t, th):
        """t 0 = tail end, 1 = nose. th 0 = top, pi = bottom, on the +y side for 0..pi."""
        t = np.clip(t, 0, 1)
        x = self.x0 + (self.x1 - self.x0) * t
        cap = np.where(t > 0.5, 1 - (2 * np.abs(t - 0.5)) ** self.nose, 1 - (2 * np.abs(t - 0.5)) ** self.tail)
        cap = np.sqrt(np.clip(cap, 0, 1))
        c, s = np.cos(th), np.sin(th)
        z = self.mid(t) + np.where(c > 0, self.up(t), self.down(t)) * c * cap
        y = self.wide(t) * s * cap
        if self.axis == "z":  # stands upright; th 0 faces forward
            return np.stack([z, y, x], -1)
        return np.stack([x, y, z], -1)

    def add(self, rig, cell, rings=18, sides=16, ridge=None, box=AREAS["body"], even=0.0):
        """ridge(t): how far the top line is pulled up into a fin. even: 0 packs the rings at the ends, 1 spaces them evenly."""
        k = np.arange(rings + 1) / rings
        t = (1 - np.cos(PI * k)) / 2 * (1 - even) + k * even
        T, H = np.meshgrid(t, np.linspace(0, 2 * PI, sides + 1), indexing="ij")
        P = self.at(T, H)
        P[:, -1] = P[:, 0]
        if ridge:
            P[:, [0, -1], 2] += ridge(t)[:, None]
        rig.grid(P, T, 1 - np.abs(1 - H / PI), cell, box, flip=self.axis == "x")

    def paint(self, sheet, cell, fn, box=AREAS["body"]):
        """fn(t, v, p): t along, v 0 top..1 bottom, p the point on the surface."""
        sheet.paint(cell, box, lambda u, v: fn(np.clip(u, 0, 1), v, self.at(u, np.clip(v, 0, 1) * PI)))


def rooted(arg):
    """Marks what a fin function lays as growing from its first point (see Rig.arch)."""
    def wrap(fn):
        names = inspect.signature(fn)

        @functools.wraps(fn)
        def run(part, *a, **k):
            p = np.array(names.bind(part, *a, **k).arguments[arg], float)
            hold, part.hold = part.hold, float(p.reshape(-1, 3)[0, 0]) if part.hold is None else part.hold
            fn(part, *a, **k)
            part.hold = hold
        return run
    return wrap


def bez(p, n):
    """Smooth curve through control points (Bezier of any order)."""
    p = np.array(p, float)
    t = np.linspace(0, 1, n)[:, None]
    k = len(p) - 1
    return sum(math.comb(k, i) * t**i * (1 - t) ** (k - i) * p[i] for i in range(k + 1))


def plate(part, P, cell, box, thick, ch=None, under=None):
    """A puffy fin from a middle surface P (a = root to edge, b = across), thin at the rim. under: other paint for the side that faces down."""
    n, m = P.shape[:2]
    a, b = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing="ij")
    da, db = np.gradient(P, axis=0), np.gradient(P, axis=1)
    N = np.cross(da, db)
    N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
    w = np.sqrt(np.clip(1 - a**3, 0, 1))
    w = w * np.sqrt(np.clip(1 - (2 * b - 1) ** 2, 0, 1))
    off = N * (w * thick / 2)[..., None]
    weigh = (lambda i, j, p: ch(i / (n - 1), P[0, j])) if ch else (lambda i, j, p: part.skin(P[0, j]))
    top, low = (box, under or box) if (N[..., 2] * w).sum() > 0 else (under or box, box)
    part.grid(P + off, a, b, cell, top, flip=True, weigh=weigh)
    part.grid(P - off, a, b, cell, low, weigh=weigh)


@rooted("at")
def fan(part, cell, box, at, out, across, spread, size, root=0.2, thick=0.16, n=4, m=8, curl=0, tilt=(0, 0, 0), scallop=0.0, ch=None):
    """A round fin: fans from `at` along `out`, opening over `spread` radians in the out/across plane."""
    out, across = np.array(out, float), np.array(across, float)
    out /= np.linalg.norm(out)
    across -= out * across.dot(out)
    across /= np.linalg.norm(across)
    up = np.cross(out, across)
    a, b = np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(-1, 1, m + 1), indexing="ij")
    r = size(b) if callable(size) else size * (1 - 0.42 * np.abs(b) ** 2.8)
    r = r * (1 - scallop * (1 - np.abs(np.cos(b * PI * 1.5))))
    ang = b * spread / 2
    P = np.array(at)[None, None] + across * (b * root)[..., None]
    P = P + out * (a * r * np.cos(ang))[..., None] + across * (a * r * np.sin(ang))[..., None]
    P = P + up * (curl * a**2 * r)[..., None] + np.array(tilt) * (a**2)[..., None]
    plate(part, P, cell, box, thick, ch)


@rooted("path")
def leaf(part, cell, box, path, width, chord, thick=0.14, n=6, m=2, ch=None, under=None):
    """A blade that follows `path` (Bezier points) and tapers: width(a) wide along `chord`."""
    C = bez(path, n + 1)
    a = np.linspace(0, 1, n + 1)
    w = np.array([width(x) for x in a])
    chord = np.array(chord, float)
    chord /= np.linalg.norm(chord)
    T = np.gradient(C, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    side = chord[None] - T * (T @ chord)[:, None] * 0.85
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    b = np.linspace(-0.5, 0.5, m + 1)
    P = C[:, None] + side[:, None] * (w[:, None] * b[None])[..., None]
    plate(part, P, cell, box, thick, ch, under)


def crest(part, cell, box, loft, t0, t1, height, lean=0.0, sink=0.12, thick=0.16, n=3, m=8, bottom=False, ch=None):
    """A fin along the back (or belly) from t0 to t1; height(b) studs, leaning back by `lean`."""
    b = np.linspace(0, 1, m + 1)
    root = loft.at(t0 + (t1 - t0) * b, np.full(m + 1, PI if bottom else 0.0))
    s = -1 if bottom else 1
    a = np.linspace(0, 1, n + 1)
    h = np.array([height(x) for x in b])
    P = np.repeat(root[None], n + 1, 0)
    P[..., 2] += s * (a[:, None] * (h + sink)[None] - sink)
    P[..., 0] -= a[:, None] ** 1.3 * h[None] * lean
    plate(part, P, cell, box, thick, ch)


def through(points, n):
    """n + 1 evenly spaced points on a smooth curve that passes through `points`."""
    p = np.array(points, float)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    fine = CubicSpline(s, p)(np.linspace(0, s[-1], 200))
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(fine, axis=0), axis=1))])
    k = np.linspace(0, d[-1], n + 1)
    return np.stack([np.interp(k, d, fine[:, i]) for i in range(3)], 1)


@rooted("C")
def tube(part, cell, box, C, radius, side, sides=7, ch=None, cups=None):
    """A tapering arm along the points C. It bends in the plane across `side`; the underside gets the bottom of the paint.
    cups: (paint box, [how far along each sucker sits])."""
    n = len(C) - 1
    T = np.gradient(C, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    side = np.array(side, float)
    U = np.cross(side[None], T)
    th = np.linspace(0, 2 * PI, sides + 1)
    r = np.array([radius(i / n) for i in range(n + 1)])
    ring = lambda c, u, q: c + (u * np.cos(th)[:, None] + side * np.sin(th)[:, None]) * q
    P = np.stack([ring(C[i], U[i], r[i]) for i in range(n + 1)] + [ring(C[-1] + T[-1] * r[-1] * 0.6, U[-1], r[-1] * 0.6), ring(C[-1] + T[-1] * r[-1], U[-1], 0)])
    P[:, -1] = P[:, 0]
    u = np.repeat(np.minimum(np.arange(n + 3) / n, 1)[:, None], sides + 1, 1)
    v = np.repeat((1 - np.abs(1 - th / PI))[None], n + 3, 0)
    part.grid(P, u, v, cell, box, weigh=(lambda i, j, p: ch(min(i / n, 1), C[0])) if ch else None)
    for a in cups[1] if cups else ():
        i = a * n
        at = lambda A: np.array([np.interp(i, np.arange(n + 1), A[:, k]) for k in range(3)])
        c, up, t, q = at(C), at(U), at(T), float(np.interp(i, np.arange(n + 1), r))
        k = np.linspace(0, 2 * PI, 8)
        rim = (t * np.cos(k)[:, None] + side * np.sin(k)[:, None]) * q * 0.62
        P = np.stack([np.repeat((c - up * q * 0.98)[None], 8, 0), c - up * q * 1.1 + rim * 0.6, c - up * q * 0.8 + rim * 0.95])
        P[:, -1] = P[:, 0]
        rad = np.array([0, 0.62, 1.0])[:, None]
        part.grid(P, 0.5 + rad * np.cos(k) * 0.5, 0.5 + rad * np.sin(k) * 0.5, cell, cups[0], flip=True, weigh=(lambda i, j, p: ch(a, C[0])) if ch else None)


class Face:
    """Places eyes, mouth and cheeks by shooting at the finished body."""

    def __init__(self, part):
        self.part = part
        self.tree = BVHTree.FromPolygons([Vector(v) for v in part.v], part.f)

    def hit(self, target, direction):
        d = Vector(direction).normalized()
        p, n, self.last, _ = self.tree.ray_cast(Vector(target) + d * 6, -d)
        if p is None:
            return None, None
        return np.array(p), np.array(n if n.dot(d) > 0 else -n)

    def frame(self, d):
        d = np.array(d, float) / np.linalg.norm(d)
        right = np.cross((0, 0, 1), d)
        right /= np.linalg.norm(right)
        return d, right, np.cross(d, right)

    def lay(self, P, U, V, box, d, weigh=None):
        """Adds a shape on the skin with its faces turned towards d."""
        k = len(self.part.f)
        self.part.grid(P, U, V, 0, box, weigh=weigh)
        f = [np.array([self.part.v[i] for i in q[:3]]) for q in self.part.f[k:]]
        if sum(np.dot(np.cross(q[1] - q[0], q[2] - q[0]), d) for q in f) < 0:
            self.part.f[k:] = [q[::-1] for q in self.part.f[k:]]
            self.part.t[k:] = [q[::-1] for q in self.part.t[k:]]

    def eye(self, target, direction, r, bulge=0.34, turn=0.5, rise=0.10):
        """An eye that looks around and blinks. To blink, the eye itself folds into a curved line on the skin: one bone pulls
        its top down, one its bottom up, and one sinks its bulge. turn: 0 = lies flat on the skin, 1 = looks straight along `direction`.
        rise: how far its rim stands off the skin, against r; below 0 on a head that is round and small, or the rim shows as a black slab."""
        rig, name = self.part, "L" if target[1] > 0 else "R"
        p, nrm = self.hit(target, direction)
        d0 = np.array(direction, float) / np.linalg.norm(direction)
        d, right, up = self.frame(nrm * (1 - turn) + d0 * turn)
        R = (1 + bulge**2) / (2 * bulge) * r
        rim = math.asin(r / R)
        mid = p + d * (bulge * r - R + rise * r)
        th = np.linspace(0, 2 * PI, 25)

        def cap(k, angles):
            g = np.array(angles)[:, None, None]
            ring = right * np.cos(th)[None, :, None] + up * np.sin(th)[None, :, None]
            P = mid + (d * np.cos(g) + ring * np.sin(g)) * R * k
            return np.concatenate([P, P[-1:] - d * 0.7 * r])  # a straight wall down into the skin keeps the outline round
        q = np.array([0, 0.42, 0.78, 1.0, 1.0])
        q = np.minimum(q, 0.985)[:, None]
        # the highlights slide over the ball, so the eye looks around while its outline stays put
        ball = rig.bone("Eye" + name, "Body", mid)
        far = 5 * r  # long slides on small weights leave the rest of the weight to the head
        top, low, sink = (rig.bone(n + name, "Body", mid, fold=(way * far).tolist()) for n, way in (("LidT", -up), ("LidB", up), ("LidS", -d)))

        def fold(home, lift=0.045, height=0.15):
            def weigh(i, j, v):
                x, y, z = (float(np.dot(v - p, e)) for e in (right, up, d))
                bow = max(0.0, 1 - (x / r) ** 2)
                line = (0.12 - 0.42 * bow) * r  # shut, it is a smile-shaped line
                thick = height * r * bow ** 0.5
                y1 = line + max(-1.0, min(1.0, (y - line) / (0.8 * r))) * thick
                skin, _ = self.hit(p + right * x * 0.94 + up * y1, d)
                floor = float(np.dot(skin - p, d)) if skin is not None else 0.0
                z1 = floor + lift * r if z > (rise - 0.2) * r else z
                w = {top: max(0.0, y - y1) / far, low: max(0.0, y1 - y) / far, sink: max(0.0, z - z1) / far}
                return {**w, home: 1 - sum(w.values())}
            return weigh
        self.lay(cap(1, [0, 0.42 * rim, 0.78 * rim, rim]), 0.5 + q * np.cos(th) * 0.5, 0.5 - q * np.sin(th) * 0.5, COMMON["eye"], d, fold("Body"))
        fwd = 1 if right[0] >= 0 else -1  # the big highlight sits up and forward
        for x, y, size in ((0.26 * fwd, 0.36, 0.33), (-0.36 * fwd, -0.36, 0.14)):
            e = d + right * x * math.sin(rim) + up * y * math.sin(rim)
            e, a, c = self.frame(e)
            k, g = np.linspace(0, 2 * PI, 15), np.array([0, size * rim])[:, None, None]
            P = mid + (e * np.cos(g) + (a * np.cos(k)[None, :, None] + c * np.sin(k)[None, :, None]) * np.sin(g)) * R * 1.025
            self.lay(P, np.full((2, 15), 0.5), np.full((2, 15), 0.5), COMMON["shine"], d, fold(ball, lift=0.10, height=0))

    def sticker(self, kind, target, direction, w, h, lift=0.02, n=8, m=3, teeth=0):
        """Lays a flat shape on the skin: 'mouth' (open smile) or 'cheek' (oval)."""
        d, right, up = self.frame(direction)
        if kind == "mouth":  # a fine grid hugs the skin, so it can lie flush and never sticks out in profile
            n, m, lift = 14, 5, 0.006 + 0.03 * max(0.0, w - 0.45)  # a wide one needs a little more, or the skin shows through
        P, N = np.zeros((m + 1, n + 1, 3)), np.zeros((m + 1, n + 1, 3))
        U, V = np.zeros((m + 1, n + 1)), np.zeros((m + 1, n + 1))
        for j in range(n + 1):
            x = 2 * j / n - 1
            if kind == "cheek":
                x = math.sin(x * PI / 2)
                top, bot = math.sqrt(max(0, 1 - x * x)), -math.sqrt(max(0, 1 - x * x))
            else:
                x = math.sin(x * PI / 2)
                top, bot = 0.35 * x * x + 0.25, 0.6 - 1.6 * math.sqrt(max(0, 1 - x * x)) ** 0.9
                top = max(top, bot)
            for i in range(m + 1):
                y = top + (bot - top) * i / m
                q = np.array(target) + right * x * w / 2 + up * y * h / 2
                p, nn = self.hit(q, d)
                if p is None:
                    p, nn = np.array(target, float), d
                P[i, j], N[i, j] = p + nn * lift + d * lift * 0.5, nn
                U[i, j], V[i, j] = 0.5 + x * 0.5, 0.5 - y * 0.5
        if kind == "cheek":
            return self.lay(P, U, V, COMMON[kind], d)
        # Shut, every place lies on the upper lip above it, but for a thin line of a smile. Each bone slides one way only, and a place
        # takes as much of each as it needs, so the mouth closes along the skin on any snout.
        shut = P[0] + (P - P[0]) * 0.11
        far = 4 * max(float(np.abs(shut - P).max()), 1e-3)
        ways = {(e, s): self.part.bone("Jaw" + "XYZ"[e] + "BF"[s > 0], "Body", P[m, n // 2], shut=[far * s * (e == i) for i in range(3)])
                for e in range(3) for s in (1, -1) if (s * (shut - P)[..., e]).max() > 1e-3}

        def pull(p, q):
            w = {ways[e, s]: float(max(0.0, s * (q - p)[e])) / far for e, s in ways}
            return {**w, "Body": 1 - sum(w.values())}
        self.lay(P, U, V, COMMON[kind], d, lambda i, j, p: pull(P[i, j], shut[i, j]))
        # teeth stand on both lips and fold away with the mouth when it shuts
        for e in range(teeth):
            for low in (0, 1):
                q = 1.5 + (e + 0.5 * low + 0.25) / teeth * (n - 3)
                j, long = int(q), (0.40 if low else 0.46)
                at = lambda a, b: (lambda i, c: sum((P + N * 0.02)[min(m, int(i) + di), min(n, int(c) + dc)] * abs(1 - di - i % 1) * abs(1 - dc - c % 1) for di in (0, 1) for dc in (0, 1)))(a * m, b)  # just off the mouth
                a0, a1, half = (1.0, 1 - long, 0.36 * (n - 3) / teeth) if low else (0.0, long, 0.36 * (n - 3) / teeth)
                T = np.stack([np.stack([at(a0, q - half), at(a0, q + half)]), np.stack([at(a1, q)] * 2)])
                self.lay(T, np.full((2, 2), 0.5), np.full((2, 2), 0.5), COMMON["shine"], d, lambda i, jj, p, j=j: pull(np.array(p), shut[0, j] - d * 0.03))


def paint_common(sheet):
    ink, brown = hexc("2a120e"), hexc("9a4a26")

    def eye(u, v):
        x, y = u * 2 - 1, 1 - v * 2
        c = np.broadcast_to(ink, u.shape + (3,))
        low = step(0.35, 0.8, np.hypot(x, y)) * step(0.1, -0.6, y) * (1 - step(0.84, 0.92, np.hypot(x, y)))
        return mix(c, brown, low)

    def mouth(u, v):
        x, y = u * 2 - 1, 1 - v * 2
        c = np.broadcast_to(hexc("8a2224"), u.shape + (3,))
        return mix(c, mix(hexc("f0766c"), hexc("ff9d90"), step(-0.8, -0.3, y)), spots(x, y, [(0, -0.98, 0.70, 0.95)], 0.06))

    def cheek(u, v):
        x, y = u * 2 - 1, 1 - v * 2
        c = mix(hexc("ff8e94"), hexc("ffaaa8"), step(-0.8, 0.8, y))
        return mix(c, hexc("ffe6e2"), spots(x, y, [(-0.22, 0.32, 0.17, 0.2), (0.28, 0.32, 0.14, 0.17)], 0.1))

    for i in range(15):
        sheet.paint(0, ink_box(i + 1), lambda u, v: np.broadcast_to(ink, u.shape + (3,)))
    sheet.paint(0, COMMON["eye"], eye)
    sheet.paint(0, COMMON["shine"], lambda u, v: np.ones(u.shape + (3,)))
    sheet.paint(0, COMMON["mouth"], mouth)
    sheet.paint(0, COMMON["cheek"], cheek)
