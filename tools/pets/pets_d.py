"""The Epic and Legendary pets: parrot, dragon, fox."""
import numpy as np

from petkit import *


def horn(points, radii):
    """Like tube(), but each piece is a true round cone, so a tapering tail has no ridges."""
    P = np.array(points, F)
    R = np.broadcast_to(np.array(radii, F), (len(P),))

    def f(p):
        best = np.full(p.shape[:-1], 1e9, F)
        for a, b, r1, r2 in zip(P[:-1], P[1:], R[:-1], R[1:]):
            ba = b - a
            l2 = ba @ ba + 1e-12
            rr = r1 - r2
            a2 = l2 - rr * rr
            pa = p - a
            y = pa @ ba
            z = y - l2
            x2 = ((pa * l2 - y[..., None] * ba) ** 2).sum(-1)
            k = np.sign(rr) * rr * rr * x2
            d = (np.sqrt(np.maximum(x2 * a2 / l2, 0)) + y * rr) / l2 - r1
            d = np.where(np.sign(z) * a2 * z * z * l2 > k, np.sqrt(x2 + z * z * l2) / l2 - r2, d)
            d = np.where(np.sign(y) * a2 * y * y * l2 < k, np.sqrt(x2 + y * y * l2) / l2 - r1, d)
            best = np.minimum(best, d)
        return best
    return f


def along(path):
    """f(p) -> 0..1: how far along the path the nearest point of it is (for painting tails, horns, beaks)."""
    P = np.array(path, F)
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))].astype(F)

    def f(p):
        best = np.full(p.shape[:-1], 1e9, F)
        out = np.zeros(p.shape[:-1], F)
        for i, (a, b) in enumerate(zip(P[:-1], P[1:])):
            d = b - a
            t = np.clip(((p - a) @ d) / (d @ d + 1e-9), 0, 1)
            e = ((p - a - t[..., None] * d) ** 2).sum(-1)
            m = e < best
            best = np.where(m, e, best)
            out = np.where(m, (L[i] + t * (L[i + 1] - L[i])) / L[-1], out)
        return out
    return f


def ramp(x, *stops):
    """Colour along (position, hex) stops."""
    c = np.broadcast_to(rgb(stops[0][1]), x.shape + (3,))
    for (a, _), (b, h) in zip(stops, stops[1:]):
        c = mix(c, rgb(h), step(a, b, x))
    return c


def line(d, width):
    return 1 - step(width, width + .008, d)


def seg(x, y, a, b):
    ax, ay = a
    ex, ey = b[0] - ax, b[1] - ay
    t = np.clip(((x - ax) * ex + (y - ay) * ey) / (ex * ex + ey * ey), 0, 1)
    return np.hypot(x - ax - t * ex, y - ay - t * ey)


def blade(pts, width, n=20):
    """Outline of a leaf-shaped feather or fin along a curve in x, y, and its middle line."""
    mid = bend([(x, y, 0) for x, y in pts], n)[:, :2]
    d = np.gradient(mid, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    side = np.stack([-d[:, 1], d[:, 0]], 1)
    u = np.linspace(0, 1, n)
    w = np.interp(u, [0, .2, .65, .85, 1], [.55, .9, 1, .75, .06]) * width
    return np.r_[mid + side * w[:, None], (mid - side * w[:, None])[::-1]], mid


def quill(mid, col, z):
    path = along([(x, y, z) for x, y in mid])

    def f(p, n):
        d = np.full(p.shape[:-1], 1e9, F)
        for a, b in zip(mid[:-4], mid[1:-3]):
            d = np.minimum(d, seg(p[..., 0], p[..., 1], a, b))
        c = np.broadcast_to(rgb(col), p.shape)
        return mix(c, rgb("fff3d0"), line(d, .016) * step(.1, .25, path(p)) * .75)
    return f


# ---------------------------------------------------------------- Pirate Parrot
def feather(base, angle, length, width, thick=.065, yaw=0):
    """A round-ended feather from base, pointing at angle (degrees, 0 = right, 90 = up)."""
    r = turn(y=yaw, z=angle)
    at = V(*base) + r[:, 0] * length / 2
    return ball(at, (length / 2, width, thick), r)


def parrot():
    """Pirate Parrot: a chubby scarlet macaw waving a three-colour wing, in a little black hat."""
    P = Pet(view=3.1, middle=(-.04, 1.2, 0), yaw=-14)
    red, red_s = "f4343a", "a50f3c"
    body = lambda p, n: mix(rgb(red), rgb("ff6a3d"), step(.2, .95, n[..., 2]) * step(1.0, .4, p[..., 1]) * .8)
    P.add("body", ball((0, .72, -.02), (.55, .56, .50)), body, shade=red_s)
    head_c = V(.02, 1.52, .08)

    def head(p, n):
        c = np.broadcast_to(rgb(red), p.shape)
        x, y = p[..., 0] - .02, p[..., 1] - 1.52
        d = np.minimum(np.hypot((np.abs(x) - .30) / .31, (y + .02) / .33), np.hypot(x / .30, (y + .16) / .24))
        return mix(c, rgb("fff6e6"), (1 - step(.97, 1.03, d)) * step(.1, .25, p[..., 2]))

    P.add("body", ball(head_c, (.66, .59, .58)), head, k=.12, shade=red_s)
    P.face("body", (.02, 1.54, .1), gap=.33, eye=.14, tall=1.2, mouth="none", blush_at=(.45, -.23), blush_r=.095, lids="wink", glint="9a5a2a")

    # beak: a fat hooked upper half over a small dark lower one
    low = ball((.02, 1.22, .65), (.11, .085, .09))
    P.add("beak_low", low, "4a3038", gloss=.6)
    up = bend([(.02, 1.44, .56), (.02, 1.45, .73), (.02, 1.37, .84), (.02, 1.25, .85), (.02, 1.17, .79)], 24)
    u = along(up)
    P.add("beak", horn(up, np.interp(np.linspace(0, 1, 24), [0, .3, .65, 1], [.175, .17, .10, .022])),
          lambda p, n: ramp(u(p), (0, "ffe9b8"), (.45, "ffc65a"), (.62, "ffb040"), (.80, "4a3038")), gloss=.8, shade="c8702c")

    # hat: a bicorne worn low and a bit tipped
    tip = turn(x=-8, z=-9)
    base = V(-.04, 2.02, .05)
    H = lambda x, y, z: base + tip @ V(x, y, z)
    P.add("hat", ball(H(0, .05, -.03), (.38, .25, .30), tip), "33263a", gloss=.55, shade="140c1c")
    front = [(-.62, -.03), (-.55, .05), (-.36, .13), (-.24, .30), (0, .39), (.24, .30), (.36, .13), (.55, .05), (.62, -.03), (.34, -.045), (0, -.02), (-.34, -.045)]

    def mark(p, n):
        q = (p - H(0, .14, .24)) @ tip
        x, y = q[..., 0], q[..., 1]
        d = seg(x, y, (-.14, 0), (.13, 0))
        for i, h in ((-.04, .085), (.045, .07)):
            d = np.minimum(d, np.minimum(seg(x, y, (i + .035, 0), (i - .01, h)), seg(x, y, (i + .035, 0), (i - .01, -h))))
        d = np.minimum(d, np.minimum(seg(x, y, (-.13, 0), (-.20, .072)), seg(x, y, (-.13, 0), (-.20, -.072))))
        m = np.maximum(line(d, .017), line(np.hypot((x - .14) / 1.25, y), .05))
        m = np.maximum(m * (1 - line(np.hypot(x - .155, y - .012), .014)), 0)
        return mix(rgb("33263a"), rgb("ffffff"), m * step(-.05, .05, n[..., 2]))

    P.add("brim", slab(front, .05, H(0, .02, .24), tip, round_=.035), mark, gloss=.4, shade="140c1c")

    blue, gold = ("2f86ee", "1c3fae"), ("ffc52e", "d9731c")
    # raised wing (waving): blue flight feathers behind, a gold band, a red shoulder in front
    sh = V(.50, .86, .16)
    for i, (a, l) in enumerate([(68, .92), (47, 1.00), (27, .96), (8, .82)]):
        P.add(f"wb{i}", feather(sh + V(0, 0, -.06 - i * .015), a, l, .135), blue[0], gloss=.4, shade=blue[1])
    for i, (a, l) in enumerate([(62, .66), (41, .70), (20, .65)]):
        P.add(f"wg{i}", feather(sh + V(0, -.01, .045 - i * .012), a, l, .135), gold[0], gloss=.4, shade=gold[1])
    P.add("body", feather(sh + V(-.22, -.10, .0), 36, .60, .17, .13), red, k=.07, shade=red_s)
    # folded wing: one rounded shape painted in three scalloped layers, with blue tips below
    wr = turn(y=-12, z=-20)
    wc = V(-.56, .80, .20)

    def folded(p, n):
        q = (p - wc) @ wr
        x, y = q[..., 0], q[..., 1]
        sc = .075 * np.sqrt(np.abs(np.sin(x * np.pi / .17 + 1.2)))
        y1, y2 = y + sc - .15, y + sc + .09
        c = np.broadcast_to(rgb(blue[0]), p.shape)
        c = mix(c, rgb(gold[0]), step(-.006, .006, y2))
        c = mix(c, rgb(red), step(-.006, .006, y1))
        return mix(c, P.ink, np.maximum(line(np.abs(y1), .012), line(np.abs(y2), .012)) * .85)

    P.add("folded", ball(wc, (.23, .36, .13), wr), folded, gloss=.4, shade="7a2460")
    for dx, l, w in ((-.07, .36, .085), (.07, .30, .08)):
        tipf = feather(wc + wr @ V(dx, -.18, -.01), -110 + dx * 90, l, w, .065)
        P.add("folded", tipf, blue[0], k=.02, gloss=.4, shade=blue[1])

    # long flat tail feathers with a pale quill, sweeping out to the side
    for name, pts, w, z, col, sh in (
            ("t1", [(-.15, .72), (-.65, .66), (-1.05, .70), (-1.42, .92)], .17, -.40, red, red_s),
            ("t0", [(-.15, .60), (-.62, .36), (-1.02, .28), (-1.48, .40)], .18, -.28, blue[0], blue[1]),
            ("t2", [(-.05, .48), (-.40, .22), (-.72, .11), (-1.14, .09)], .13, -.14, gold[0], gold[1])):
        leaf, mid = blade(pts, w)
        P.add(name, slab(leaf, .05, (0, 0, z), round_=.045), quill(mid, col, z), gloss=.4, shade=sh)

    # feet: three round toes each
    for s in (1, -1):
        for j in (-1, 0, 1):
            P.add(f"foot{s}", tube([(s * .23 + .03 + j * .02, .14, .18), (s * .23 + .03 + j * .10, .07, .42)], [.09, .07]), "8d8294", k=.03, gloss=.5, shade="4e4260")
    return P


# ---------------------------------------------------------------- Coral Dragon
def cone(a, b, r0, r1=.012):
    return tube(bend([a, tuple((np.array(a) + np.array(b)) / 2), b], 12), np.linspace(r0, r1, 12))


def fan(root, a0, a1, radii, dip=.2, n=9):
    """A fin: round lobes spread from root between angles a0 and a1 (degrees), one radius a lobe. Returns outline and lobe middles."""
    out, mids = [root], []
    for i, R in enumerate(radii):
        for u in np.linspace(0, 1, n):
            a = np.radians(a0 + (a1 - a0) * (i + u) / len(radii))
            r = R * (1 - dip + dip * np.sin(np.pi * u) ** .6)
            out.append((root[0] + r * np.cos(a), root[1] + r * np.sin(a)))
            if u == .5:
                mids.append((root[0] + r * np.cos(a), root[1] + r * np.sin(a)))
    return out, mids


def dragon():
    """Coral Dragon: a baby sea dragon, violet fading to teal, with glowing coral horns and fin wings."""
    P = Pet(view=3.0, middle=(0, 1.19, 0), yaw=-22)
    violet, teal, deep = "9d63ee", "22c4bd", "4a2396"
    coral, coral_s = "ff6f91", "d42f74"
    skin = lambda p, n: ramp(p[..., 1], (.35, teal), (.75, "4ea2d8"), (1.35, violet))

    def belly(p, n):
        c = skin(p, n)
        x, y = p[..., 0], p[..., 1]
        m = (1 - step(.97, 1.03, np.hypot(x / .34, (y - .63) / .46))) * step(.15, .25, p[..., 2])
        cream = mix(rgb("fff0c4"), rgb("eab878"), line(np.abs(((y - .6 * x * x) / .17) % 1 - .5) * .17, .009))
        return mix(c, cream, m)

    P.add("body", ball((0, .66, -.02), (.50, .54, .46)), belly, shade="3a2f9a")
    hc = V(0, 1.48, .08)
    P.add("body", ball(hc, (.64, .56, .57)), skin, k=.11, shade=deep)
    muzzle = lambda p, n: mix(skin(p, n), rgb("d9b8ff"), (1 - step(.92, 1.04, np.hypot(p[..., 0] / .33, (p[..., 1] - 1.26) / .21))) * step(.5, .62, p[..., 2]) * .7)
    P.add("body", ball((0, 1.29, .52), (.31, .22, .24)), muzzle, k=.10, shade=deep)
    P.face("body", (0, 1.54, .1), gap=.34, eye=.15, mouth="open", mouth_at=-.30, mouth_w=.15, blush_at=(.47, -.22), blush_r=.10, glint="4a3aa0", colour="220c30")

    def nostrils(p, n, c, lit):
        d = np.hypot((np.abs(p[..., 0]) - .085) / .03, (p[..., 1] - 1.385) / .022)
        m = (1 - step(.9, 1.15, d)) * step(.55, .62, p[..., 2])
        return mix(c, rgb("3a1c70"), m), lit
    P.decals.append(("body", nostrils))

    # branching coral horns with knobbly tips
    glow = lambda p, n: ramp(p[..., 1], (1.9, coral), (2.45, "ffc4b0"))
    for s in (1, -1):
        main = bend([(s * .28, 1.88, .02), (s * .42, 2.10, -.02), (s * .43, 2.30, -.02), (s * .54, 2.52, 0)], 20)
        P.add(f"horn{s}", horn(main, np.linspace(.12, .05, 20)), glow, glow=.35, shade=coral_s, gloss=.45)
        for pts, r0, r1 in (([(s * .42, 2.10, -.02), (s * .62, 2.17, 0), (s * .76, 2.32, .02)], .075, .045),
                            ([(s * .43, 2.29, -.02), (s * .31, 2.38, .02), (s * .29, 2.52, .05)], .062, .04)):
            P.add(f"horn{s}", horn(bend(pts, 14), np.linspace(r0, r1, 14)), glow, k=.045, glow=.35, shade=coral_s)
    # little fins for ears
    for s in (1, -1):
        root = (s * .50, 1.50)
        pts, mids = fan(root, 90 - s * 45, 90 - s * 115, [.44, .48, .40], dip=.16)

        def ear(p, n, s=s, root=root, mids=mids):
            x, y = p[..., 0], p[..., 1]
            d = np.full(x.shape, 1e9, F)
            for t in mids:
                d = np.minimum(d, seg(x, y, root, t))
            return mix(ramp(np.hypot(x - root[0], y - root[1]), (.2, violet), (.42, "35d6c8")), rgb(coral), line(d, .022))
        P.add(f"ear{s}", slab(pts, .035, (0, 0, -.02), round_=.035), ear, shade="4a2a90")
    # crest down the head and back
    for i, (a, b, r) in enumerate([((0, 1.95, .22), (0, 2.18, .26), .10), ((0, 1.98, -.10), (0, 2.22, -.24), .11), ((0, 1.72, -.38), (0, 1.84, -.66), .11),
                                   ((0, 1.12, -.36), (0, 1.22, -.66), .11), ((0, .80, -.42), (0, .80, -.72), .10)]):
        P.add(f"spike{i}", cone(a, b, r, .025), coral, glow=.3, shade=coral_s, gloss=.45)
    # fin wings
    for s in (1, -1):
        root = (s * .26, .76)
        pts, mids = fan(root, 90 - s * 50, 90 - s * 108, [1.00, 1.02, .82], dip=.2)

        def wing(p, n, s=s, root=root, mids=mids):
            x, y = p[..., 0], p[..., 1]
            c = ramp(np.hypot(x - root[0], y - root[1]), (.35, violet), (.7, "35d6c8"), (1.0, "a8ffe6"))
            d = np.full(x.shape, 1e9, F)
            for t in mids:
                d = np.minimum(d, seg(x, y, root, t))
            return mix(c, rgb(coral), line(d, .028))
        P.add(f"wing{s}", slab(pts, .032, (0, 0, -.30), round_=.032), wing, glow=.12, shade="2a5aa8", gloss=.4)

    # tail curling round to the front, ending in a three-lobed fin
    path = bend([(.05, .42, -.34), (.50, .18, -.46), (.90, .14, -.16), (1.02, .24, .20), (.98, .48, .32)], 48)
    P.add("tail", horn(path, np.linspace(.25, .07, 48)), lambda p, n: ramp(p[..., 0], (.2, teal), (1.0, "35d6c8")), shade="1f6aa0")
    root = (.98, .46)
    pts, mids = fan(root, 128, 36, [.60, .72, .60], dip=.2)

    def fin(p, n):
        x, y = p[..., 0], p[..., 1]
        d = np.full(x.shape, 1e9, F)
        for t in mids:
            d = np.minimum(d, seg(x, y, root, t))
        c = ramp(np.hypot(x - root[0], y - root[1]), (.12, "35d6c8"), (.36, coral), (.66, "ffc4b0"))
        return mix(c, rgb("fff0e0"), line(d, .018) * .85)
    P.add("tailfin", slab(pts, .04, (0, 0, .32), round_=.04), fin, glow=.25, shade=coral_s, gloss=.45)

    # arms and feet with cream claws
    claw = rgb("fff0c4")
    for s in (1, -1):
        P.add(f"leg{s}", ball((s * .40, .30, .02), (.24, .27, .28)), skin, shade="2a4a9a")
        P.add(f"leg{s}", ball((s * .40, .11, .25), (.20, .12, .24)), lambda p, n: mix(skin(p, n), claw, step(.415, .43, p[..., 2]) * step(.035, .045, np.abs(((p[..., 0] / .13) % 1) - .5) * .13) ), k=.07, shade="2a4a9a")
    for s, pts in ((1, [(.38, .92, .20), (.36, .72, .45), (.20, .68, .54)]), (-1, [(-.36, .94, .20), (-.58, .86, .40), (-.70, 1.00, .50)])):
        P.add(f"arm{s}", horn(bend(pts, 16), np.linspace(.12, .10, 16)), skin, shade="3a2f9a")
        hand = V(*pts[-1])
        P.add(f"arm{s}", ball(hand, .125), skin, k=.05, shade="3a2f9a")
        P.add(f"arm{s}", ball(hand + V(-.02 * s, .09, .05), .058), skin, k=.04, shade="3a2f9a")
    return P


# ---------------------------------------------------------------- Tide Fox
def wave(root, angle, side, reach, curl, z):
    """The middle line of a wave tail: out from root at angle (degrees), then curling over towards `side` (+1 right, -1 left)."""
    a = np.radians(angle)
    d = np.array([np.cos(a), np.sin(a)])
    top = np.array(root) + d * reach
    mid = np.array(root) + d * reach * .55 - side * np.array([d[1], -d[0]]) * .0
    pts = [tuple(root), tuple(mid)]
    # a spiral that starts along d and turns over
    turn_to = -side
    normal = np.array([-d[1], d[0]]) * turn_to
    centre = top + normal * curl
    start = np.arctan2(*(top - centre)[::-1])
    for u in np.linspace(0, 1, 7):
        t = start + turn_to * u * np.radians(285)
        r = curl * (1 - .55 * u)
        pts.append(tuple(centre + r * np.array([np.cos(t), np.sin(t)])))
    path = bend([(x, y, z) for x, y in pts], 56)
    path[:, 2] = z
    return path


def fox():
    """Tide Fox: a seated white and aqua fox whose five tails rise and break into waves."""
    P = Pet(view=4.15, middle=(-.02, 1.68, 0), yaw=-10, pitch=7)
    white, aqua, deep, sea = "fbfdff", "3fd6e0", "1a4fc4", "1d8fe0"
    white_s, blue_s = "8fb4e8", "102a80"

    # five tails fanned like a peacock, each a breaking wave
    for i, (angle, side, reach, curl, z) in enumerate([
            (170, -1, 1.00, .36, -.46), (134, -1, 1.55, .43, -.60), (93, -1, 2.00, .46, -.76), (46, 1, 1.55, .43, -.60), (10, 1, 1.00, .36, -.46)]):
        path = wave((0, .58), angle, side, reach, curl, z)
        L = len(path)
        radii = np.interp(np.linspace(0, 1, L), [0, .15, .42, .64, .84, 1], [.13, .25, .33, .24, .12, .035]).astype(F)
        tang = np.gradient(path, axis=0)
        tang /= np.linalg.norm(tang, axis=1, keepdims=True)
        out = (np.stack([-tang[:, 1], tang[:, 0], 0 * tang[:, 0]], 1) * side).astype(F)  # to the outside of the curl

        def water(p, n, path=path, radii=radii, out=out):
            near = np.full(p.shape[:-1], 1e9, F)
            t, v = np.zeros(p.shape[:-1], F), np.zeros(p.shape[:-1], F)
            for a in range(len(path) - 1):
                d = path[a + 1] - path[a]
                w = np.clip(((p - path[a]) @ d) / (d @ d + 1e-9), 0, 1)
                off = p - path[a] - w[..., None] * d
                e = (off[..., :2] ** 2).sum(-1)
                m = e < near
                near = np.where(m, e, near)
                t = np.where(m, (a + w) / (len(path) - 1), t)
                v = np.where(m, (off @ out[a]) / radii[a], v)
            c = ramp(t, (.32, deep), (.62, sea), (.86, aqua), (.99, "8ff0f4"))
            # water lines running with the wave
            c = mix(c, rgb(aqua), line(np.abs(v + .12 + .10 * np.sin(t * 9)), .085) * step(.2, .35, t) * (1 - step(.72, .8, t)))
            # the crest: a scalloped band of aqua, then foam
            edge = v + .30 * np.abs(np.sin(t * 34)) + .30 * step(.55, .9, t)
            c = mix(c, rgb("8ff0f4"), step(.58, .64, edge) * step(.18, .3, t))
            c = mix(c, rgb(white), step(.90, .96, edge) * step(.24, .34, t))
            return mix(c, rgb(white), step(.94, .965, t + .04 * np.abs(np.sin(v * 5))))

        flat = lambda f, z=z: (lambda p: f((p - V(0, 0, z)) * V(1, 1, 1.6) + V(0, 0, z)) * .65)
        P.add(f"tail{i}", flat(horn(path, radii)), water, glow=.15, gloss=.45, shade=blue_s)
        # fingers of foam hooking off the crest, as in a painted sea wave
        for f, r in ((.52, .095), (.66, .11), (.79, .085)):
            k = int(f * (L - 1))
            t1 = tang[k].astype(F)
            c = path[k] + out[k] * radii[k] * .78
            hook = bend([c, c + out[k] * r * 1.55 + t1 * r * .5, c + out[k] * r * 1.95 + t1 * r * 1.7, c + out[k] * r * 1.15 + t1 * r * 2.5], 14)
            P.add(f"tail{i}", flat(horn(hook, np.linspace(r * .85, .014, 14))), "ffffff", k=.035, glow=.3, shade="9fdcf5")

    # haunches and chest
    body = lambda p, n: mix(rgb(white), rgb("bff2f6"), step(.55, .15, p[..., 1]) * .6)
    P.add("body", ball((0, .66, -.04), (.38, .55, .36)), body, shade=white_s)
    for s in (1, -1):
        P.add(f"haunch{s}", ball((s * .35, .36, -.05), (.25, .33, .34), turn(z=s * 14)), body, shade=white_s)
        P.add(f"foot{s}", ball((s * .46, .11, .20), (.17, .11, .25)), deep, shade=blue_s, gloss=.45)
    # front legs, straight and together, in blue socks
    for s in (1, -1):
        leg = bend([(s * .17, .80, .18), (s * .16, .45, .32), (s * .16, .12, .36)], 16)
        P.add(f"leg{s}", horn(leg, np.linspace(.15, .12, 16)), lambda p, n: ramp(p[..., 1], (.33, deep), (.38, aqua), (.46, white)), shade=white_s)
        P.add(f"leg{s}", ball((s * .16, .10, .42), (.14, .10, .17)), deep, k=.04, shade=blue_s, gloss=.45)
    # chest ruff: three soft points
    for x, y, r in ((0, .72, .15), (-.15, .88, .13), (.15, .88, .13)):
        P.add("ruff", horn([(x * .7, 1.08, .24), (x, y, .36)], [r + .05, .035]), "ffffff", k=.07, shade=white_s)

    # head
    hy = 1.50
    lean, neck = turn(z=8), V(0, 1.05, .1)

    def tipped(f):
        """The same shape or paint, on the tipped head."""
        return lambda p, *a: f((p - neck) @ lean + neck, *a)

    def fur(p, n):
        x, y = p[..., 0], p[..., 1]
        c = np.broadcast_to(rgb(white), p.shape)
        front = step(.2, .3, p[..., 2])
        # a gold crescent painted on the forehead, horns up
        m = (1 - step(.125, .135, np.hypot(x, y - (hy + .30)))) * step(.112, .122, np.hypot(x, y - (hy + .385)))
        c = mix(c, rgb("ffb81f"), m * front)
        return c

    P.add("head", tipped(ball((0, hy, .10), (.60, .51, .52))), tipped(fur), shade=white_s)
    for s in (1, -1):
        for a, b, r in (((s * .42, hy - .14, .10), (s * .80, hy - .24, .02), .17), ((s * .36, hy - .24, .12), (s * .64, hy - .42, .05), .13)):
            P.add("head", tipped(horn([a, b], [r, .015])), tipped(lambda p, n: mix(rgb(white), rgb("8fe8ee"), step(.62, .72, np.abs(p[..., 0])))), k=.07, shade=white_s)
    P.add("head", tipped(ball((0, hy - .17, .52), (.22, .15, .19))), "ffffff", k=.10, shade=white_s)
    P.face("head", neck + lean @ (V(0, hy + .02, .1) - neck), rot=lean, gap=.265, eye=.128, tall=1.28, mouth="cat", mouth_at=-.27, mouth_w=.075, blush_at=(.42, -.20), blush_r=.085,
           nose=("23306e", .065, .045, -.165), glint="1c86a8", colour="14193c")
    # tall ears with deep blue tips
    for s in (1, -1):
        outline = [(-.27, -.08), (-.24, .22), (-.12, .52), (.06, .76), (.17, .52), (.26, .22), (.26, -.08)]
        rot = turn(y=s * 8, z=-s * 24)
        at = V(s * .36, hy + .39, .02)

        def ear(p, n, s=s, rot=rot, at=at):
            q = (p - at) @ rot
            x, y = q[..., 0] * s, q[..., 1]
            c = ramp(y + .10 * np.abs(x), (.42, white), (.45, aqua), (.50, deep))
            inner = 1 - step(1, 1.08, np.hypot(x / .14, (y - .18) / .27))
            return mix(c, rgb("8fe6f2"), inner * step(.0, .04, q[..., 2]))
        flip = [(x * s, y) for x, y in outline]
        P.add(f"ear{s}", tipped(slab(flip, .06, at, rot, round_=.055)), tipped(ear), shade=white_s)
    return P


BUILD = {"parrot": parrot, "dragon": dragon, "fox": fox}
