"""Pets as smooth sculpts: signed distances traced per pixel, painted by place, with one even ink line.

A pet is a function build() -> Pet. x is right (as the viewer sees it), y is up, z is towards the viewer; the pet stands on y = 0 and is about
2 high. Parts in the same group flow into each other and share no ink line; different groups get an ink line between them.
    python render.py duck --size 320          quick look
    python render.py duck --size 1024         the finished sticker
"""
import numpy as np

F = np.float32


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)], F)


def V(*a):
    return np.array(a, F)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.asarray(t)
    return a + (b - a) * (t[..., None] if t.ndim else t)


def turn(x=0, y=0, z=0):
    """Rotation matrix, degrees; about x, then y, then z."""
    x, y, z = np.radians([x, y, z])
    X = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    Y = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    Z = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return (Z @ Y @ X).astype(F)


def into(p, at, r=None):
    """p in the part's own frame."""
    q = p - V(*at)
    return q if r is None else q @ r


# ---- shapes: negative inside
def ball(at, r, rot=None):
    """An ellipsoid (r = radius or three radii)."""
    r = np.broadcast_to(np.array(r, F), (3,)).copy()

    def f(p):
        q = into(p, at, rot) / r
        k = np.sqrt((q * q).sum(-1))
        g = q / r
        return k * (k - 1) / (np.sqrt((g * g).sum(-1)) + 1e-6)
    return f


def tube(points, radii):
    """A bent tube through points, one radius a point (tails, arms, tentacles, stalks). Give a curve 6 or more points, or use bend()."""
    P = np.array(points, F)
    R = np.broadcast_to(np.array(radii, F), (len(P),))

    def f(p):
        best = np.full(p.shape[:-1], 1e9, F)
        for a, b, r, s in zip(P[:-1], P[1:], R[:-1], R[1:]):
            d = b - a
            t = np.clip(((p - a) @ d) / (d @ d + 1e-9), 0, 1)
            best = np.minimum(best, np.sqrt(((p - a - t[..., None] * d) ** 2).sum(-1)) - (r + (s - r) * t))
        return best
    return f


def bend(points, n=16):
    """More points along a smooth curve through a few."""
    from scipy.interpolate import CubicSpline
    P = np.array(points, float)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    return CubicSpline(s, P)(np.linspace(0, s[-1], n)).astype(F)


def slab(outline, thick, at=(0, 0, 0), rot=None, round_=0.03, dome=0.0):
    """A flat shape cut from a closed 2D outline (its own x, y), for fins, leaves, ears, wings, stars. dome bulges it forward."""
    L = np.array(outline, F)

    def f(p):
        q = into(p, at, rot)
        z = q[..., 2] - dome * np.clip(1 - (q[..., 0] ** 2 + q[..., 1] ** 2) / (np.abs(L).max() ** 2 + 1e-6), 0, 1)
        xy = q[..., :2]
        d = np.full(p.shape[:-1], 1e9, F)
        inside = np.zeros(p.shape[:-1], bool)
        for a, b in zip(L, np.roll(L, -1, 0)):
            e = b - a
            w = xy - a
            t = np.clip((w @ e) / (e @ e + 1e-12), 0, 1)
            d = np.minimum(d, ((w - t[..., None] * e) ** 2).sum(-1))
            c = (a[1] > xy[..., 1]) != (b[1] > xy[..., 1])
            inside ^= c & (xy[..., 0] < (b[0] - a[0]) * (xy[..., 1] - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
        d = np.sqrt(d) * np.where(inside, -1, 1)
        w = np.abs(z) - thick
        return (np.sqrt(np.maximum(d + round_, 0) ** 2 + np.maximum(w + round_, 0) ** 2) + np.minimum(np.maximum(d, w) + round_, 0) - round_) * (0.8 if dome else 1)
    return f


def ring(at, R, r, rot=None, flat=1.0):
    """A torus round its own y axis (swim ring, collar). flat < 1 squashes it."""
    def f(p):
        q = into(p, at, rot)
        return (np.sqrt((np.sqrt(q[..., 0] ** 2 + q[..., 2] ** 2) - R) ** 2 + (q[..., 1] / flat) ** 2) - r) * min(1, flat)
    return f


def both(f):
    """The same shape mirrored to -x as well."""
    return lambda p: np.minimum(f(p), f(p * V(-1, 1, 1)))


def cut(f, g, k=0.03):
    """f without g."""
    def h(p):
        a, b = f(p), -g(p)
        t = np.clip(0.5 + 0.5 * (a - b) / k, 0, 1)
        return b + (a - b) * t + k * t * (1 - t)
    return h


def meet(f, g):
    return lambda p: np.maximum(f(p), g(p))


def swell(f, amount):
    """f with a bumpy or ridged skin: amount(p) is added outwards (keep it small, under 0.04)."""
    return lambda p: (f(p) - amount(p)) * 0.8


class Pet:
    def __init__(self, ink="3b2314", yaw=-24, pitch=9, middle=(0, 1.0, 0), view=2.7, light=(-0.45, 0.85, 0.75)):
        """yaw: how far it is turned (negative: it looks to the viewer's right). view: how much height the picture shows."""
        self.ink, self.yaw, self.pitch, self.middle, self.view, self.light = rgb(ink), -yaw, pitch, V(*middle), view, light
        self.groups = {}
        self.decals = []

    def add(self, group, shape, paint, k=0.0, gloss=0.35, glow=0.0, shade=None):
        """paint: a hex colour or f(p, n) -> rgb array. k: how softly it flows into the group's earlier parts. gloss 0..1. glow 0..1 lights itself.
        shade: hex colour its shadow side goes to (default: its own, darker and warmer)."""
        c = rgb(paint) if isinstance(paint, str) else paint
        self.groups.setdefault(group, []).append((shape, c, k, gloss, glow, None if shade is None else rgb(shade)))
        return self

    # ---- face: drawn on the skin, from the front of the face
    def face(self, group, at, rot=None, gap=0.36, eye=0.17, tall=1.25, mouth="smile", mouth_at=-0.14, mouth_w=0.13, blush="ff8f9c", blush_at=(0.52, -0.17), blush_r=0.12,
             colour="2b1014", glint="8a4a3a", lids="open", nose=None):
        """Eyes, cheeks and mouth painted on `group`, seen along -z of the frame (at, rot). gap: from the middle to each eye.
        lids: open, happy (closed arcs, smiling) or wink. mouth: smile, open, cat, none. nose: (hex, width, height, y) or None."""
        A, dark, gl = V(*at), rgb(colour), rgb(glint)

        def draw(p, n, c, lit):
            q = into(p, at, rot)
            nz = n if rot is None else n @ rot
            front = step(0.0, 0.2, nz[..., 2]) * (q[..., 2] > -0.3)
            x, y = q[..., 0], q[..., 1]
            w = 0.008
            def lay(col, m, bright=True):
                nonlocal c, lit
                m = m * front
                c = mix(c, col, m)
                if bright:
                    lit = lit * (1 - m) + m
            if blush:
                for s in (1, -1):
                    d = np.hypot((x - s * blush_at[0]) / 1.35, y - blush_at[1]) / blush_r
                    lay(rgb(blush), (1 - step(0.55, 1.05, d)) * 0.8, False)
            for s in (1, -1):
                ex, ey = (x - s * gap) / eye, y / (eye * tall)
                closed = lids == "happy" or (lids == "wink" and s > 0)
                if closed:
                    d = np.abs(np.hypot(ex, ey + 0.35) - 0.85)
                    lay(dark, (1 - step(0.13, 0.13 + w / eye, d)) * step(-0.12, 0.0, ey))
                    continue
                d = np.hypot(ex, ey)
                m = 1 - step(1, 1 + w / eye * 1.5, d)
                iris = mix(dark, gl, step(-0.05, -0.9, ey) * (1 - step(0.72, 0.9, d)) * 0.85)
                iris = mix(iris, V(1, 1, 1), 1 - step(0.36, 0.36 + w / eye * 1.5, np.hypot((ex + 0.28) / 1.0, (ey - 0.42) / 0.85)))
                iris = mix(iris, V(1, 1, 1), 1 - step(0.15, 0.15 + w / eye * 1.5, np.hypot(ex - 0.36, ey + 0.38)))
                front2 = step(-0.05, 0.1, nz[..., 2]) * (q[..., 2] > -0.3) * m
                c = mix(c, iris, front2)
                lit = lit * (1 - front2) + front2
            mx, my = x / mouth_w, (y - mouth_at) / mouth_w
            t = 0.17
            if mouth == "smile":
                lay(dark, 1 - step(t, t + w / mouth_w, np.where(my < 0.1, np.abs(np.hypot(mx, my - 0.25) - 0.95), np.hypot(np.abs(mx) - 0.94, my - 0.1))))
            elif mouth == "cat":
                d = np.where(my < 0.05, np.abs(np.hypot(np.abs(mx) - 0.55, my) - 0.55), np.minimum(np.hypot(np.abs(mx) - 1.1, my), np.hypot(mx, my)))
                lay(dark, 1 - step(t, t + w / mouth_w, d))
            elif mouth == "open":
                k = np.maximum(np.hypot(mx, np.minimum(my, 0) / 1.15) - 1, my - 0.12)
                lay(dark, 1 - step(0.12, 0.12 + w / mouth_w, k))
                lay(rgb("a8323c"), 1 - step(-0.08, -0.08 + w / mouth_w, k))
                lay(rgb("ff8a8a"), (1 - step(-0.08, -0.08 + w / mouth_w, k)) * (1 - step(0.55, 0.6, np.hypot(mx, my + 1.0))))
            if nose:
                d = np.hypot(x / nose[1], (y - nose[3]) / nose[2])
                lay(rgb(nose[0]), 1 - step(1, 1.08, d))
                lay(V(1, 1, 1), 1 - step(0.25, 0.33, np.hypot(x / nose[1] + 0.3, (y - nose[3]) / nose[2] - 0.35)))
            return c, lit
        self.decals.append((group, draw))
        return self

    # ---- evaluate
    def far(self, p, want=False):
        best = np.full(p.shape[:-1], 1e9, F)
        who = np.zeros(p.shape[:-1], np.int16)
        for i, parts in enumerate(self.groups.values()):
            d = None
            for f, _, k, *_ in parts:
                e = f(p)
                if d is None:
                    d = e
                elif k <= 0:
                    d = np.minimum(d, e)
                else:
                    h = np.clip(0.5 + 0.5 * (d - e) / k, 0, 1)
                    d = d + (e - d) * h - k * h * (1 - h)
            if want:
                who = np.where(d < best, i, who)
            best = np.minimum(best, d)
        return (best, who) if want else best

    def look(self, p, n, who):
        """Colour, gloss, glow and shadow colour of points on the skin."""
        c = np.zeros(p.shape, F)
        gloss, glow = np.zeros(len(p), F), np.zeros(len(p), F)
        sh = np.zeros(p.shape, F)
        for i, (name, parts) in enumerate(self.groups.items()):
            m = who == i
            if not m.any():
                continue
            q, nn = p[m], n[m]
            C, G, L, S, d = None, None, None, None, None
            for f, col, k, g, l, s in parts:
                e = f(q)
                cc = np.broadcast_to(col, q.shape) if isinstance(col, np.ndarray) else col(q, nn)
                ss = np.broadcast_to(s, q.shape) if s is not None else cc * V(.66, .52, .60)
                if d is None:
                    C, G, L, S, d = cc, np.full(len(q), g, F), np.full(len(q), l, F), ss, e
                    continue
                h = np.clip(0.5 + 0.5 * (d - e) / max(k, 0.006), 0, 1)
                C, S = mix(C, cc, h), mix(S, ss, h)
                G, L = G + (g - G) * h, L + (l - L) * h
                d = d + (e - d) * h - k * h * (1 - h)
            for grp, draw in self.decals:
                if grp == name:
                    C2, L = draw(q, nn, C, L)
                    S = np.where(np.abs(C2 - C).max(-1, keepdims=True) > .02, C2 * V(.8, .7, .75), S)
                    C = C2
            c[m], gloss[m], glow[m], sh[m] = C, G, L, S
        return c, gloss, glow, sh
