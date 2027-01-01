"""Sculpted fish: smooth bodies from signed distances, real mouths cut into the head, and fins drawn as outlines.

A fish has its own 1024 px sheet: the common pictures in the top left 256 px (see fishkit.COMMON), the body in the 768 px square
beside them, and six 256 px boxes for fins (FIN). Only the left half is modelled and painted; the right half mirrors it.
Paint is a function of the place in 3D, so patterns stay crisp and have no seams.
"""
import math
import os
import numpy as np
import fast_simplification
import xatlas
from matplotlib.path import Path
from scipy import ndimage
from scipy.interpolate import CubicSpline
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import bpy  # noqa: F401  (gives mathutils)
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt

from fishkit import COMMON, PI, SHEET, Face, Rig, Sheet, curve, hexc, ink_box, mix, step, uv

DRAFT = bool(os.environ.get("DRAFT"))  # quicker, softer paint while trying things
BODY = (256, 0, 768, 768)
FIN = [(0, 768, 256, 256), (256, 768, 256, 256), (512, 768, 256, 256), (768, 768, 256, 256), (0, 256, 256, 256), (0, 512, 256, 256)]


# ---- distances: negative inside, about right near the surface

def ball(p, c, r):
    q = (p - np.array(c, float)) / np.array(r, float)
    k = np.linalg.norm(q, axis=-1)
    return (k - 1) * k / (np.linalg.norm(q / np.array(r, float), axis=-1) + 1e-6)


def rod(p, C, R):
    """A smooth tube through the points C with radii R."""
    C, R = np.array(C, float), np.array(R, float)
    best = np.full(p.shape[:-1], 1e9)
    for a, b, r, s in zip(C[:-1], C[1:], R[:-1], R[1:]):
        d = b - a
        t = np.clip(((p - a) @ d) / (d @ d + 1e-9), 0, 1)
        best = np.minimum(best, np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (r + (s - r) * t))
    return best


def held(points):
    """A curve that stays level past its ends."""
    f = curve(points)
    return lambda x: f(np.clip(x, points[0][0], points[-1][0]))


def loft(p, x0, x1, top, low, wide, square=2.0, ends=(0.5, 0.5), tall=None):
    """A body along x between the curves top and low, as wide as `wide`. They are lists of (x, value). ends: how round each end is.
    tall: the same for the height alone, when top and low already close the shape."""
    top, low, wide = held(top), held(low), held(wide)
    x = np.clip(p[..., 0], x0, x1)
    one = lambda k: np.sqrt(np.clip(1 - (1 - np.clip(k, 0, 1)) ** 2, 1e-4, 1))
    round_ = lambda e: one((x - x0) / (e[0] * 2)) * one((x1 - x) / (e[1] * 2))
    cap = round_(ends)
    zt, zb = top(x), low(x)
    mid, h = (zt + zb) / 2, np.maximum((zt - zb) / 2 * (round_(tall) if tall else cap), 0.004)
    w = np.maximum(wide(x) * cap, 0.004)
    a, b = np.abs(p[..., 2] - mid), np.abs(p[..., 1])
    k = ((a / h) ** square + (b / w) ** square) ** (1 / square)
    out = k * (k - 1) / (((a / h / h) ** square + (b / w / w) ** square) ** (1 / square) + 1e-6)
    return np.hypot(np.maximum(out, 0), np.abs(p[..., 0] - x)) + np.minimum(k - 1, 0) * np.minimum(h, w)


def blend(a, b, k=0.15):
    """Two shapes flowing into each other."""
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def cut(a, b, k=0.03):
    """a without b, with a soft edge."""
    return -blend(-a, b, k)


def line(points, n=14, closed=True):
    """A smooth line through 2D points; a point with a third number is a sharp corner."""
    pts = [tuple(q) for q in points]
    sharp = [i for i, q in enumerate(pts) if len(q) > 2]
    P = np.array([q[:2] for q in pts], float)
    if closed and not sharp:
        Q = np.vstack([P, P[:1]])
        s = np.r_[0, np.cumsum(np.sqrt(np.linalg.norm(np.diff(Q, axis=0), axis=1)))]
        return CubicSpline(s, Q, bc_type="periodic")(np.linspace(0, s[-1], n * len(P), endpoint=False))
    if closed:
        P = np.roll(P, -sharp[0], 0)
        sharp = [i - sharp[0] for i in sharp] + [len(P)]
        P = np.vstack([P, P[:1]])
    else:
        sharp = sorted({0, len(P) - 1, *sharp})
    out = []
    for a, b in zip(sharp[:-1], sharp[1:]):
        Q = P[a : b + 1]
        s = np.r_[0, np.cumsum(np.sqrt(np.linalg.norm(np.diff(Q, axis=0), axis=1)))]
        t = np.linspace(0, s[-1], n * (b - a), endpoint=False)
        out.append(CubicSpline(s, Q)(t) if len(Q) > 2 else Q[0] + (Q[1] - Q[0]) * (t / s[-1])[:, None])
    if not closed:
        out.append(P[-1:])
    return np.vstack(out)


def away(q, L, closed=True):
    """The distance of 2D points q from the line L; negative inside it when it is closed."""
    shape, q = q.shape[:-1], q.reshape(-1, 2)
    d = np.full(len(q), 1e9)
    M = np.roll(L, -1, 0) if closed else L[1:]
    for a, b in zip(L if closed else L[:-1], M):
        e = b - a
        t = np.clip(((q - a) @ e) / (e @ e + 1e-12), 0, 1)
        d = np.minimum(d, np.hypot(*(q - a - t[:, None] * e).T))
    if closed:
        d = np.where(Path(L).contains_points(q), -d, d)
    return d.reshape(shape)


def dots(p, items, soft=0.02):
    """Round spots on the skin: (x, y, z, radius)."""
    m = np.zeros(p.shape[:-1])
    for x, y, z, r in items:
        near = np.abs(p[..., 0] - x) < r + soft
        d = np.linalg.norm(p[near] - (x, y, z), axis=-1)
        m[near] = np.maximum(m[near], 1 - step(r - soft, r + soft, d))
    return m


class Sculpt:
    def __init__(self, beat, cruise, ink="2a120e", **move):
        self.rig = Rig(beat, cruise, **move)
        self.rig.move["rest"] = 12  # the mouth stays shut, and opens once in about so many seconds
        self.rig.ink = ink
        self.sheet = Sheet()
        self.ink = ink
        self.longest = None  # cut edges down to this length, for a long straight body that bends a lot
        self.rim_from = -99  # no outline behind this x, for a long body that gets a tube of its own
        self.flames = []  # the pointed tips of the fins: [bone, place, how far out]
        self.common(ink)

    def common(self, ink):
        s, dark = self.sheet, hexc(ink)

        def eye(u, v):
            x, y = u * 2 - 1, 1 - v * 2
            c = np.broadcast_to(mix(dark, np.array([.10, .04, .07]), .55), u.shape + (3,))
            glow = step(.25, .8, np.hypot(x, y)) * step(-.05, -.75, y) * (1 - step(.80, .92, np.hypot(x, y)))
            return mix(c, hexc("7a4038"), glow * .55)
        s.paint(0, ink_box(1), lambda u, v: np.broadcast_to(dark, u.shape + (3,)))
        s.paint(0, COMMON["eye"], eye)
        s.paint(0, COMMON["shine"], lambda u, v: np.ones(u.shape + (3,)))

    # ---- body

    def body(self, whole, low, high, paint, mouth=None, step_=0.04, tris=2400, skin=None, rim=.045, rim_tris=1000, shell=None):
        """whole(p): the body's distance. low, high: a box round it. mouth: see `Mouth`. paint(p, n): its colours. rim: how far the dark outline
        stands off: a second, coarser skin turned inside out, so only its far side shows. shell(p): another distance for that outline, when the body has a hole the outline would show in."""
        self.whole = whole
        if mouth:
            mouth.settle(whole)
        f = (lambda p: mouth.carve(p, whole(p))) if mouth else whole
        self.shape = f
        ax = [np.arange(a, b + step_, step_) for a, b in zip(low, high)]
        n = int(math.ceil(high[1] / step_)) + 1
        ax[1] = np.arange(-n, n + 1) * step_
        p = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
        half = self.sample(f, p[:, n:], step_)
        F = np.concatenate([half[:, :0:-1], half], 1)
        V, T = self.mesh(F, 0, step_, ax, tris, f)
        atlas = xatlas.Atlas()
        atlas.add_mesh(V.astype(np.float32), T.astype(np.uint32), self.normal(V, f).astype(np.float32))
        co, po = xatlas.ChartOptions(), xatlas.PackOptions()
        co.max_iterations, co.max_cost, co.normal_deviation_weight = 3, 6, 1.0
        po.resolution, po.padding, po.bruteForce, po.create_image = 760, 6, True, False
        atlas.generate(co, po)
        old, F2, U = atlas[0]
        U = U * (atlas.width, atlas.height) / max(atlas.width, atlas.height)
        self.bake(V[old], F2, U, paint, self.normal(V, f)[old])
        x, y, w, h = BODY
        tx = np.stack([(x + 4 + U[:, 0] * (w - 8)) / SHEET, 1 - (y + 4 + U[:, 1] * (h - 8)) / SHEET], -1)
        skin = skin or self.rig.skin
        for s in (1, -1):
            base, P = len(self.rig.v), V * (1, s, 1)
            self.rig.v += [tuple(q) for q in P]
            self.rig.at += [float(q[0]) for q in P]
            self.rig.w += self.jaw(P, skin, mouth)
            for tri, tri2 in zip(T, F2):
                o = [0, 1, 2] if s > 0 else [2, 1, 0]
                self.rig.f.append([base + int(old[tri2[i]]) for i in o])
                self.rig.t.append([tuple(tx[tri2[i]]) for i in o])
        x, y, w, h = ink_box(1)
        dark = ((x + w / 2) / SHEET, 1 - (y + h / 2) / SHEET)
        if shell:
            half = self.sample(shell, p[:, n:], step_)
            F = np.concatenate([half[:, :0:-1], half], 1)
        R, K = self.mesh(F, rim, step_, ax, rim_tris, lambda p: (shell or f)(p) - rim)
        K = K[R[K][..., 0].min(1) > self.rim_from]
        if mouth:  # none inside the mouth, or it pokes through the lips when they shut
            K = K[~(((whole(fold(R)) < rim - .035) | (mouth.flat(R) < -.02))[K]).any(1)]
            S = R + mouth.moves(R, whole, rim)  # nor any that turns over when they shut
            n = np.cross(S[K[:, 1]] - S[K[:, 0]], S[K[:, 2]] - S[K[:, 0]])
            K = K[(n * self.normal(S[K].mean(1), whole)).sum(1) > mouth.steep * np.linalg.norm(n, axis=1)]
            for t in mouth.half_way:
                S = R + t * mouth.moves(R, whole, rim)
                n = np.cross(S[K[:, 1]] - S[K[:, 0]], S[K[:, 2]] - S[K[:, 0]])
                K = K[(n * self.normal(S[K].mean(1), whole)).sum(1) > .3 * np.linalg.norm(n, axis=1)]
        for s in (1, -1):
            base, P = len(self.rig.v), R * (1, s, 1)
            self.rig.v += [tuple(q) for q in P]
            self.rig.at += [float(q[0]) for q in P]
            self.rig.w += self.jaw(P, skin, mouth, rim)
            self.rig.f += [[base + int(i) for i in (k[::-1] if s > 0 else k)] for k in K]
            self.rig.t += [[dark] * 3 for _ in K]
        self.normals = getattr(self, "normals", []) + [(V, self.normal(V, f)), (V * (1, -1, 1), self.normal(V, f) * (1, -1, 1))]
        self.mouth = mouth
        if mouth:
            self.lips(mouth, skin)
        return self

    def lips(self, mouth, skin, n=22, wide=.075):
        """A dark line that lies along the upper lip, and right over the seam when the mouth is shut, so a shut mouth is one clean line."""
        side, ends = mouth.plane == "side", np.linspace(-1, 1, n + 1)
        k = wide * (.5 + .5 * np.sqrt(1 - ends ** 2)) / 2
        R = np.linspace(0, 4, 4001)

        def on(e, up, shut):  # the place on the skin, e: -1 .. 1 from corner to corner
            if side:
                g = e * math.radians(89)
                q = np.stack([mouth.at[0] + R * math.cos(g), R * math.sin(g), 0 * R], -1)
            else:
                q = np.stack([mouth.start + R, 0 * R + e * mouth.at[-1], 0 * R], -1)
            a = q[:, 0] if side else np.abs(q[:, 1])
            top = np.interp(a, mouth.at, mouth.top)
            q[:, 2] = (np.interp(a, mouth.at, mouth.line) if shut else top) + up
            if side:
                q[:, 2] -= mouth.height(q) - q[:, 2]
            i = int(np.argmax(self.whole(fold(q)) > .02 + mouth.lip * (.45 if shut else .7)))
            return q[i]
        A, B = (np.array([[on(e, s * w, shut) for e, w in zip(ends, k)] for s in (1, -1)]) for shut in (False, True))
        D = (B - A) / mouth.far
        self.rig.grid(A, np.full((2, n + 1), .5), np.full((2, n + 1), .5), 0, ink_box(1), flip=True,
                      weigh=lambda i, j, p: {**{b: q * (1 - float(np.abs(D[i, j]).sum())) for b, q in skin(p).items()},
                                             **{mouth.bones[e, s]: float(s * D[i, j, e]) for e, s in mouth.bones if s * D[i, j, e] > 1e-5}})

    def sample(self, f, p, step_, k=4):
        """f on the grid, worked out finely only near the surface."""
        rough = [np.minimum(np.arange(0, n + k, k), n - 1) for n in p.shape[:3]]
        rough = [np.unique(a) for a in rough]
        g = f(p[np.ix_(*rough)])
        out = ndimage.map_coordinates(g, np.stack(np.meshgrid(*[np.interp(np.arange(n), a, range(len(a))) for a, n in zip(rough, p.shape)], indexing="ij")), order=1)
        near = np.abs(out) < step_ * k * 1.5
        out[near] = f(p[near])
        return out

    def mesh(self, F, level, step_, ax, tris, f):
        """The left half of the surface at `level`, thinned out to about `tris` triangles for the whole."""
        V, T, _, _ = marching_cubes(F, level, spacing=(step_,) * 3)
        V += [a[0] for a in ax]
        V, T = fast_simplification.simplify(V.astype(np.float32), T.astype(np.int32), target_count=min(tris, len(T)), agg=4)
        V, T = halve(self.settle(np.array(V, float), f), np.array(T))
        T = T[big(T, len(V))]
        if self.longest:
            V, T = split(V, T, self.longest)
        a, b, c = (V[T[:, i]] for i in range(3))
        g = self.normal((a + b + c) / 3, f)
        return V, T[:, ::-1] if np.einsum("ij,ij->i", np.cross(b - a, c - a), g).sum() < 0 else T

    def settle(self, V, f):
        for _ in range(2):  # back on to the true surface after thinning out
            n = self.normal(V, f)
            d = f(np.abs(V) * (0, 1, 0) + V * (1, 0, 1))
            V = V - n * np.clip(d, -.03, .03)[:, None] * .8
        return V

    def normal(self, V, f, e=0.012):
        g = np.stack([f(fold(V + e * np.eye(3)[i])) - f(fold(V - e * np.eye(3)[i])) for i in range(3)], -1)
        return g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)

    def jaw(self, P, skin, mouth, rim=0.0):
        """The bones that hold the places P: the skin's own, and those that shut the mouth."""
        pulls = mouth.pulls(P, self.whole, rim) if mouth else [{}] * len(P)
        return [{**{b: q * (1 - sum(pull.values())) for b, q in skin(p).items()}, **pull} for p, pull in zip(P, pulls)]

    def bake(self, V, T, U, paint, N, box=BODY):
        x0, y0, w, h = box
        S = 1 if DRAFT else 2  # paint at 2x, then shrink
        W = w * S
        pos, nor, on = np.zeros((W, W, 3)), np.zeros((W, W, 3)), np.zeros((W, W), bool)
        X = (4 + U * (w - 8)) * S
        for t in T:
            a, b, c = X[t]
            lo, hi = np.floor(np.min(X[t], 0)).astype(int) - 1, np.ceil(np.max(X[t], 0)).astype(int) + 2
            lo, hi = np.maximum(lo, 0), np.minimum(hi, W)
            gx, gy = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5)
            D = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(D) < 1e-9:
                continue
            l0 = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / D
            l1 = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / D
            k = (l0 > -.02) & (l1 > -.02) & (l0 + l1 < 1.02)
            l = np.stack([l0[k], l1[k], 1 - l0[k] - l1[k]], 1)
            pos[gy[k].astype(int), gx[k].astype(int)] = l @ V[t]
            nor[gy[k].astype(int), gx[k].astype(int)] = l @ N[t]
            on[gy[k].astype(int), gx[k].astype(int)] = True
        P, N = fold(pos[on]), nor[on]
        N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
        col = np.concatenate([paint(P[i : i + 200000], N[i : i + 200000]) for i in range(0, len(P), 200000)])
        img = np.zeros((W, W, 3))
        img[on] = np.clip(col, 0, 1)
        i = ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True)
        img = img[i[0], i[1]]
        self.sheet.px[y0 : y0 + h, x0 : x0 + w] = img.reshape(h, S, w, S, 3).mean((1, 3))

    # ---- fins

    def fin(self, name, box, outline, paint, at=(0, 0, 0), u=(1, 0, 0), v=(0, 0, 1), root=(0, 0), thick=0.12, points=44, bend=None, swing=None, count=2, both=False, reach=None, band=.085, parent=None, tip=None, puff=.5, fold_=0, other=None, along=None, pull=None, place=None):
        """A fin drawn as a closed outline in its own flat space, placed at `at` with the directions u and v. root: where it grows
        from in that space. bend(q): how far each place stands off the flat. paint(q, d, a): q the place, d from the edge, a 0 root..1 tip.
        both: a second one on the other side. swing(s)(i): its motion. fold_: turned about its root line, in degrees.
        other: (box, paint) for the face that looks away from u x v, when it has its own colours.
        along: the line its bones follow, in the flat space, for a long fin that bends. A box that is not square stretches the fin to fill it.
        pull(q, a): how far out each place counts for the bones, when that is not its distance from the root.
        place(Q): where every place of the flat space goes, and its bones, for a fin whose long foot bends with the body."""
        L = line(outline)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.vstack([L, L[:1]]), axis=0), axis=1))]
        turn = np.abs(np.angle(np.exp(1j * (np.angle(np.roll(L, -1, 0) @ (1, 1j) - L @ (1, 1j)) - np.angle(L @ (1, 1j) - np.roll(L, 1, 0) @ (1, 1j))))))
        dens = np.r_[0, np.cumsum(np.diff(s) / s[-1] + .9 * turn / turn.sum())]  # more corners where it turns
        k = np.searchsorted(dens, np.linspace(0, dens[-1], points, endpoint=False))
        B = L[np.unique(np.minimum(k, len(L) - 1))]
        lo, hi = L.min(0), L.max(0)
        g = max(hi - lo) / 6
        M = (np.roll(B, -1, 0) - np.roll(B, 1, 0)) @ np.array([[0, -1], [1, 0]])  # a second row just inside the edge keeps the painted rim even
        M /= np.linalg.norm(M, axis=1, keepdims=True) + 1e-9
        M *= np.where(away(B + M * 1e-3, L) < 0, 1, -1)[:, None]
        E = B + M * band
        E = E[away(E, L) < -band * .9]
        E = E[[i for i in range(len(E)) if not len(E[:i]) or np.linalg.norm(E[:i] - E[i], axis=1).min() > band * .5]]
        G = np.stack(np.meshgrid(np.arange(lo[0], hi[0], g), np.arange(lo[1], hi[1], g * .87)), -1)
        G[1::2, :, 0] += g / 2
        G = G.reshape(-1, 2)
        G = G[away(G, L) < -max(g * .42, band * 1.7)]
        G = np.vstack([E, G])
        Q = np.vstack([B, G])
        # triangles that keep to the outline, so thin tips are never cut off
        q2, _, faces, *_ = delaunay_2d_cdt([Vector(q) for q in Q], [], [list(range(len(B)))], 1, 1e-6)
        q2 = np.array([tuple(q) for q in q2])
        same = cKDTree(Q).query(q2)[1]
        T = same[np.array([f for f in faces if len(f) == 3])]
        T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
        e1, e2 = Q[T[:, 1]] - Q[T[:, 0]], Q[T[:, 2]] - Q[T[:, 0]]
        area = e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]
        T = np.where(area[:, None] > 0, T, T[:, ::-1])
        T = T[np.abs(area) > 1e-7]
        d = np.r_[np.zeros(len(B)), -away(G, L)]
        D = max(d.max(), 1e-6) * puff
        h = thick / 2 * np.sqrt(np.clip(1 - (1 - np.minimum(d / D, 1)) ** 2, 0, 1))
        root = np.array(root, float)
        reach = reach or np.linalg.norm(L - root, axis=1).max()
        x, y, w, hh = box
        pad = 6 / 256 * max(hi - lo)
        size = (hi - lo if w != hh else np.array([max(hi - lo)] * 2)) + 2 * pad
        self.sheet.paint(0, box, lambda a, b: paint(*self.flat(np.stack([lo[0] - pad + a * size[0], hi[1] + pad - b * size[1]], -1), L, root, reach)))
        U, W = (Q[:, 0] - lo[0] + pad) / size[0], (hi[1] + pad - Q[:, 1]) / size[1]
        tx = tx2 = np.stack(uv(0, box, U, W), -1)
        if other:
            self.sheet.paint(0, other[0], lambda a, b: other[1](*self.flat(np.stack([lo[0] - pad + a * size[0], hi[1] + pad - b * size[1]], -1), L, root, reach)))
            tx2 = np.stack(uv(0, other[0], U, W), -1)
        u, v = np.array(u, float), np.array(v, float)
        u, v = u / np.linalg.norm(u), v / np.linalg.norm(v)
        off = bend(Q) if bend else np.zeros(len(Q))
        for s in (1, -1) if both else (1,):
            m = np.array((1, s, 1))
            N = np.cross(u, v)
            P = np.array(at) + Q[:, :1] * u + Q[:, 1:] * v + off[:, None] * N
            path = np.array([np.array(at) + root[0] * u + root[1] * v] * 2)
            far = tip or L[np.argmax(np.linalg.norm(L - root, axis=1))]
            path[1] = np.array(at) + far[0] * u + far[1] * v
            if along is not None:
                path = np.array(at) + np.array(along)[:, :1] * u + np.array(along)[:, 1:] * v
            path = path * m
            ch = None if place else self.rig.chain(name + ("LR"[s < 0] if both else ""), path, count, swing(s) if swing else (lambda i: [((1, 0, 0), 6, 1, 0, .5 * i)]), parent)
            a = np.clip(np.linalg.norm(Q - root, axis=1) / reach, 0, 1)
            if pull:
                a = pull(Q, a)
            for q in outline if ch else ():
                far_ = np.linalg.norm(np.array(q[:2]) - root) / reach
                if len(q) > 2 and far_ > .5 and np.linalg.norm(L - (np.array(q[:2]) * 1.03 - root * .03), axis=1).min() > .02 and away(np.array([np.array(q[:2]) + (np.array(q[:2]) - root) * .03]), L)[0] > 0:
                    e = (np.array(at) + q[0] * u + q[1] * v) * m
                    w = ch(float(min(far_, 1)), e)
                    e = e - (e - (np.array(at) + root[0] * u + root[1] * v) * m) * .14  # it starts on the fin, not beside it
                    self.flames.append([max(w, key=w.get), [round(float(x_), 3) for x_ in e], round(float(far_), 2)])
            if place:
                P, W = place(Q)
                path = P[:1]
            else:
                W = [ch(q, p) for q, p in zip(a, P * m)]
            n = len(self.rig.v)
            nb = 0  # each side has its own rim, a hair apart: a triangle with all corners on one shared rim would be there twice, and one side would go missing
            h = np.maximum(h, 4e-4)
            top, bot = (P + h[:, None] * N) * m, (P - h[:, None] * N) * m
            self.rig.v += [tuple(q) for q in top] + [tuple(q) for q in bot[nb:]]
            self.rig.at += [float(path[0][0])] * (2 * len(P) - nb)
            self.rig.w += W + W[nb:]
            under = lambda i: i if i < nb else i + len(Q) - nb
            for t in T.tolist():
                p, q = t, [under(i) for i in t[::-1]]
                if s < 0:
                    p, q = p[::-1], q[::-1]
                self.rig.f += [[n + i for i in p], [n + i for i in q]]
                self.rig.t += [[tuple(tx[i]) for i in p], [tuple(tx2[i if i < nb else i - len(Q) + nb]) for i in q]]
        return self

    def flat(self, q, L, root, reach):
        return q, -away(q, L), np.clip(np.linalg.norm(q - root, axis=-1) / reach, 0, 1)

    # ---- face

    def eyes(self, x, z, r, look=(.6, .8, .1), turn=.55, bulge=.30, rise=.10):
        """One on each side, on the skin at x and height z."""
        F = Face(self.rig)
        ys = np.linspace(0, 6, 1200)
        inside = self.whole(np.stack([np.full(1200, x), ys, np.full(1200, z)], -1)) < 0
        y = ys[inside].max() if inside.any() else 0
        for s in (1, -1):
            F.eye((x, s * y * .8, z), (look[0], s * look[1], look[2]), r, bulge=bulge, turn=turn, rise=rise)
        return y

    def skin_y(self, x, z):
        ys = np.linspace(0, 6, 1200)
        inside = self.whole(np.stack([np.full(1200, x), ys, np.full(1200, z)], -1)) < 0
        return float(ys[inside].max()) if inside.any() else 0.0

    def teeth(self, items, box=COMMON["shine"], fine=False):
        """Small cones on the lips: (place, direction, width, length). Those of the upper lip point down.
        fine: rounded teeth with a dark outline, for a fish that is all teeth."""
        self.rig.bone("Teeth", "Body", items[0][0], shut=[0, 0, 4 * max(q[3] for q in items)])  # when the mouth shuts, the tips fold up to the lip
        for at, d, r, h in items:
            for s in (1, -1) if abs(at[1]) > 1e-3 else (1,):
                m = np.array((1, s, 1))
                a, e = np.array(at, float) * m, np.array(d, float) * m
                e /= np.linalg.norm(e)
                side = np.cross(e, (0, 0, 1) if abs(e[2]) < .8 else (1, 0, 0))
                side /= np.linalg.norm(side)
                up = np.cross(e, side)
                w, k = self.jaw(a[None], self.rig.skin, self.mouth)[0], h / max(q[3] for q in items) / 4
                if d[2] > 0:
                    k = 0  # a tooth of the lower jaw stands in front of the upper lip instead
                rows = [(0, 1), (.5, .74), (.85, .34), (1, 0)] if fine else [(0, 1), (1, 0)]
                for grow, ink in ((0, False), (.028, True)) if fine else ((0, False),):
                    th = np.linspace(0, 2 * PI, 8 if fine else 6)
                    P = np.stack([a + e * (h * u + 1.8 * grow * (u == 1)) + (side * np.cos(th)[:, None] + up * np.sin(th)[:, None]) * (r * v + grow * (v > 0)) for u, v in rows])
                    P[:, -1] = P[:, 0]
                    U = np.repeat(np.array([[u] for u, _ in rows]), len(th), 1)
                    self.rig.grid(P, U * 0 + .5, U * 0 + .5 if ink or not fine else U, 0, ink_box(1) if ink else box, flip=ink,
                                  weigh=lambda i, j, p, w=w, k=k: {**w, "Teeth": k * rows[i][0], "Body": w.get("Body", 0) - k * rows[i][0]} if i and k else w)

    def done(self):
        self.rig.sheet = self.sheet
        self.rig.smooth = self.normals
        return self.rig


def fold(p):
    return np.stack([p[..., 0], np.abs(p[..., 1]), p[..., 2]], -1)


def halve(V, T):
    """The left half (y >= 0), cut cleanly at y = 0."""
    V = V.copy()
    V[np.abs(V[:, 1]) < .012, 1] = 0
    out, new, seen = [], list(V), {}

    def mid(a, b):
        k = (min(a, b), max(a, b))
        if k not in seen:
            t = V[a, 1] / (V[a, 1] - V[b, 1])
            q = V[a] + (V[b] - V[a]) * t
            q[1] = 0
            seen[k] = len(new)
            new.append(q)
        return seen[k]
    for t in T:
        y = V[t, 1]
        if (y >= 0).all():
            if (y > 0).any():
                out.append(list(t))
            continue
        if (y <= 0).all():
            continue
        poly = []
        for i in range(3):
            a, b = t[i], t[(i + 1) % 3]
            if V[a, 1] >= 0:
                poly.append(a)
            if V[a, 1] * V[b, 1] < 0:
                poly.append(mid(a, b))
        out += [[poly[0], poly[i], poly[i + 1]] for i in range(1, len(poly) - 1)]
    new, out = np.array(new), np.array(out)
    keep, idx = np.unique(out, return_inverse=True)
    return new[keep], idx.reshape(-1, 3)


def big(T, n, least=10):
    """Which triangles are part of a piece of some size: crumbs are left where a mouth is cut."""
    piece = connected_components(coo_matrix((np.ones(len(T) * 2), (np.r_[T[:, 0], T[:, 1]], np.r_[T[:, 1], T[:, 2]])), (n, n)), False)[1][T[:, 0]]
    return np.bincount(piece)[piece] >= least


def split(V, T, far):
    """Halves every edge longer than `far`, until none is left."""
    for _ in range(6):
        E = np.sort(np.stack([T, np.roll(T, -1, 1)], -1), -1).reshape(-1, 2)
        E, back = np.unique(E, axis=0, return_inverse=True)
        long = np.linalg.norm(V[E[:, 0]] - V[E[:, 1]], axis=1) > far
        if not long.any():
            break
        new = np.where(long, len(V) + np.cumsum(long) - 1, -1)
        V = np.vstack([V, (V[E[long, 0]] + V[E[long, 1]]) / 2])
        out = []
        for t, m in zip(T.tolist(), new[back.reshape(-1)].reshape(-1, 3).tolist()):
            n = sum(q >= 0 for q in m)
            if n == 3:
                out += [[t[0], m[0], m[2]], [m[0], t[1], m[1]], [m[2], m[1], t[2]], m]
                continue
            i = next((i for i in range(3) if m[i] >= 0 and (n == 1 or m[(i + 1) % 3] >= 0)), 0)  # turn it so that the first edge is a cut one
            (a, b, c), (d, e) = [t[(i + k) % 3] for k in range(3)], (m[i], m[(i + 1) % 3])
            out += [t] if n == 0 else [[a, d, c], [d, b, c]] if n == 1 else [[d, b, e], [a, d, e], [a, e, c]]
        T = np.array(out)
    return V, T


class Mouth:
    """A mouth cut into the head. plane 'side': the outline is drawn in side view (x, z) and goes right across, as an open jaw;
    'front': it is drawn from the front (y, z), as a smile on the face. depth: how deep it goes.
    lip: how far the lips swell. smile: how much lower a side mouth hangs in front than at its corners, `half` a mouth's width away.
    meet: where the shut lips meet, from the lower lip (0) to the upper (1).
    seam: or that line given as (halfway, front), how much higher it runs there than at the corner; `smile` lowers it further.
    gum: how deep the upper lip is before the red inside starts; without it an overhanging snout shows red when the mouth is shut."""

    def __init__(self, sculpt, plane, outline, depth=.25, lip=.0, wide=.07, tongue=None, shut=1.0, start=-9, reach=.5, smile=0.0, half=.6, gum=0.0, meet=.42, seam=None):
        self.L, self.plane, self.depth, self.lip, self.wide, self.tongue = line(outline), plane, depth, lip, wide, tongue
        self.start, self.reach = start, reach
        self.half_way = ()  # how far shut (0 to 1) to look for outline triangles that turn over on the way; for big mouths
        self.ends = None  # four places in x: the lip line fades out between the first two and the inside between the last two, for a jaw that runs into a bill
        self.steep = .3  # outline triangles that stand steeper than this on the shut mouth are left out
        lo, hi = self.L.min(0), self.L.max(0)
        self.box = lo, hi
        self.smile, self.half, self.gum, self.meet, self.run = smile, half, gum, meet, seam
        # the two lips above and below every place, to know how far the jaw has to rise there
        D = np.vstack([self.L, self.L[:1]])
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(D, axis=0), axis=1))]
        D = np.stack([np.interp(np.arange(0, s[-1], .002), s, D[:, i]) for i in (0, 1)], 1)
        self.at = np.linspace(max(lo[0], 0) if plane == "front" else lo[0], hi[0], 160)[1:-1]
        near = [D[np.abs(D[:, 0] - a) < .008, 1] for a in self.at]
        self.top, self.low = np.array([q.max() for q in near]), np.array([q.min() for q in near])
        self.gap = (self.top - self.low).max()
        # the bones that shut the mouth slide one way each, and a place takes as much of each as it needs
        self.far, self.shut = 4 * (self.gap + .3), shut
        at = (lo[0] if plane == "side" else self.start + .5, 0, lo[1])
        self.bones = {(e, s): sculpt.rig.bone("Jaw" + "XYZ"[e] + "BF"[s > 0], "Body", at, shut=[self.far * shut * s * (e == i) for i in range(3)]) for e in range(3) for s in (1, -1)}

    def height(self, p):
        """Where a place counts in the outline. With `smile`, a side mouth hangs lower at the front than at its corners."""
        return p[..., 2] + self.smile * (1 - np.minimum(np.abs(p[..., 1]) / self.half, 1) ** 2) ** 1.5

    def flat(self, p):
        q = np.stack([p[..., 0], self.height(p)], -1) if self.plane == "side" else np.stack([np.abs(p[..., 1]), p[..., 2]], -1)
        d = away(q, self.L)
        return d if self.start < -8 else np.maximum(d, self.start - p[..., 0])

    def carve(self, p, whole):
        lo, hi = self.box
        near = np.zeros(whole.shape, bool)
        r = .35
        a = p[..., 0] if self.plane == "side" else np.abs(p[..., 1])
        near = (np.abs(whole) < .6) & (a > lo[0] - r) & (a < hi[0] + r) & (p[..., 2] > lo[1] - r - self.smile) & (p[..., 2] < hi[1] + r) & (p[..., 0] > self.start - .3)
        out = whole.copy()
        if near.any():
            q, w = p[near], whole[near]
            d = self.flat(q)
            f = w - self.lip * np.exp(-(((np.abs(d) - self.wide * .6) / self.wide) ** 2))  # lips swell round the edge
            f = cut(f, np.maximum(d, -(w + self.depth)), .025)
            if self.tongue:
                f = blend(f, np.maximum(ball(q, *self.tongue), w + .05), .03)  # it never sticks out
            out[near] = f
        return out

    def settle(self, whole):
        """Smooths the line where the lips meet to one gentle curve, as far as the head reaches."""
        side, mid = self.plane == "side", self.low + self.meet * (self.top - self.low)
        q = np.stack([self.at, 0 * self.at, mid - self.smile], -1) if side else None
        on = whole(q) < 0 if side else np.ones(len(mid), bool)
        a = self.at if side else self.at ** 2  # a smile seen from the front is the same on both sides
        self.line = np.polyval(np.polyfit(a[on], mid[on], 2 if side else 1), np.minimum(a, a[on].max()))
        if self.run:
            e = np.minimum((self.at - self.at[0]) / (self.at[on].max() - self.at[0]), 1)
            m, f = self.run
            self.line = mid[0] + e * (4 * m - f) + e * e * (2 * f - 4 * m)

    def seam(self, p):
        """The height of the shut mouth's line at places p."""
        side = self.plane == "side"
        z = np.interp(p[..., 0] if side else np.abs(p[..., 1]), self.at, self.line)
        return z - (self.height(p) - p[..., 2] if side else 0)

    def pulls(self, P, whole, rim=0.0):
        """How much of each bone every place takes to shut the mouth."""
        return [{self.bones[e, s]: float(s * d[e]) for e, s in self.bones if s * d[e] > 5e-4} for d in self.moves(P, whole, rim) / self.far]

    def moves(self, P, whole, rim=0.0):
        """How far every place moves, so that the shut mouth is the uncut head again: both lips slide along its skin until
        they touch on the seam, and the inside goes behind them. rim: how far P stands off the skin, for the dark outline."""
        P = np.asarray(P, float)
        side = self.plane == "side"
        a = P[:, 0] if side else np.abs(P[:, 1])
        z = self.height(P) if side else P[:, 2]
        top, low, meet = (np.interp(a, self.at, q) for q in (self.top, self.low, self.line))
        w = whole(fold(P))
        inner = (w < -.03) | (self.flat(P) < -.015)
        under = z < low + min(self.meet, .6) * (top - low)
        lip = np.where(under, np.maximum(z, low), np.minimum(z, top))  # the lip this place belongs to, or its own height inside the mouth
        way = np.where(under, 1, -1)
        press = way * (.05 * (top - low) + .10 * inner)  # the inside of each lip goes behind the other, so no gap shows
        reach = np.maximum(self.reach * np.where(under, 1, .7), 2.1 * np.abs(meet - lip))  # a shorter one would fold the skin
        part = 1 - step(0, 1, np.abs(z - lip) / reach)
        part = part * ((1 - step(.05, .20, self.at[0] - a)) if side else 1 - step(self.at[-1] + .05, self.at[-1] + .20, a))
        on = (part > 1e-3) & (P[:, 0] > self.start)
        out = np.zeros(P.shape)
        if not on.any():
            return out
        A, w, part, press, inner = P[on], w[on], part[on], press[on], inner[on]
        edge = A[:, 2] + (lip - z)[on]
        f = lambda q: whole(fold(q))
        lies = np.where(~inner & (w > rim - .035), rim + .4 * np.maximum(w - rim, 0), np.minimum(w, -.10))  # skin stays skin
        Q, more = A.copy(), np.zeros(len(A))
        for _ in range(12):
            Q[:, 2] = A[:, 2] + part * (self.seam(Q) - edge + press) + more
            g = np.stack([f(Q + .012 * np.eye(3)[i]) - f(Q - .012 * np.eye(3)[i]) for i in range(3)], -1) / .024
            g[:, 2] *= step(.6, .3, np.linalg.norm(g[:, :2], axis=1))  # level, so the lips stay on their line; the chin may also move up and down
            miss = f(Q) - lies
            miss = np.where((lies < rim - .04) & (miss < 0), 0, miss)  # the inside may lie deeper
            go = -g * (np.clip(miss, -.12, .12) / np.maximum((g ** 2).sum(1), .3))[:, None] * step(0, .15, part)[:, None]
            Q, more = Q + go, more + go[:, 2]
        out[on] = np.clip(Q - A, -self.gap - .3, self.gap + .3)
        return out

    def paint(self, c, p, whole, ink, lips=None, inside="8a2226", tongue="f0746a", edge=.028, lipw=.06):
        """Draws the dark lip line, the lips and the inside over the skin's colours c."""
        d, w = self.flat(p), whole(p)
        lo, hi = self.box
        r = .4
        front = (p[..., 0] > (self.start if self.plane == "front" else lo[0] - r)) * 1.0
        line_ = front
        if self.ends:
            line_ = front * step(self.ends[1], self.ends[0], p[..., 0])
            front = front * step(self.ends[3], self.ends[2], p[..., 0])
        up = step(.45, .6, (self.height(p) - lo[1]) / (hi[1] - lo[1])) * self.gum
        inner = (step(-.012, -.05, w + up) * (1 - step(.01, .05, d))) * front
        if lips is not None:
            c = mix(c, hexc(lips), (1 - step(lipw * .85, lipw * 1.05, d)) * front)
        c = mix(c, hexc(ink), (1 - step(edge * .7, edge * 1.2, np.abs(d))) * line_ * step(-.12, -.04, w + .05))
        c = mix(c, hexc(inside), inner)
        if self.tongue:
            t = ball(p, *self.tongue)
            c = mix(c, hexc(tongue), (1 - step(.01, .035, t)) * step(-.012, -.05, w) * (front if self.ends else 1))
        return c
