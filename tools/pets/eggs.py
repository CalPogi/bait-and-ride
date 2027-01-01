"""The four eggs, the Reef Egg's hatching stages and the pearl. Same kit as the pets, no faces."""
from petkit import *

INK = "3b2314"
CY, H, W = 1.03, .98, .76  # an egg's middle, half height and half width
R = .72                    # radius used to unroll the shell into (u, v) for marks
THICK = .09
WHITE = V(1, 1, 1)


class Egg(Pet):
    """A Pet whose glow can also be painted by place."""
    def __init__(self, view=2.82, middle=(0, 1.06, 0), pitch=9):
        super().__init__(yaw=0, pitch=pitch, view=view, middle=middle, ink=INK)
        self.lamps = {}

    def lamp(self, group, f):
        self.lamps[group] = f
        return self

    def look(self, p, n, who):
        c, gloss, glow, sh = super().look(p, n, who)
        for i, name in enumerate(self.groups):
            m = who == i
            if name in self.lamps and m.any():
                glow[m] = np.maximum(glow[m], self.lamps[name](p[m]))
        return c, gloss, glow, sh


def eggshape(grow=0.0):
    def f(p):
        x, y, z = p[..., 0], p[..., 1] - CY, p[..., 2]
        s = W * (1 - .14 * np.clip(y / H, -1, 1))
        a, b, c = x / s, y / H, z / s
        k = np.sqrt(a * a + b * b + c * c)
        g = np.sqrt((a / s) ** 2 + (b / H) ** 2 + (c / s) ** 2)
        return k * (k - 1) / (g + 1e-6) * .9 - grow
    return f


def uv(p):
    return np.arctan2(p[..., 0], p[..., 2]) * R, p[..., 1]


def radius_at(y):
    t = np.clip((y - CY) / H, -1, 1)
    return W * (1 - .14 * t) * np.sqrt(1 - t * t)


def on(u, y, out=0.0):
    """The point of the shell at (u, y), pushed out a bit."""
    a, r = u / R, radius_at(y) + out
    return (float(r * np.sin(a)), float(y), float(r * np.cos(a)))


def spot(p, u0, v0, r):
    """Distance in radii from a mark on the shell, measured in space so it does not smear near the ends."""
    return np.sqrt(((p - V(*on(u0, v0))) ** 2).sum(-1)) / r


def lines(p, paths):
    """Distance on the unrolled shell to tapering polylines [(points, width scale at start, at end)]."""
    u, v = uv(p)
    best = np.full(u.shape, 9., F)
    for pts, w0, w1 in paths:
        n = len(pts) - 1
        for i, (a, b) in enumerate(zip(pts[:-1], pts[1:])):
            ex, ey = b[0] - a[0], b[1] - a[1]
            wx, wy = u - a[0], v - a[1]
            t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey + 1e-9), 0, 1)
            w = w0 + (w1 - w0) * (i + t) / n
            best = np.minimum(best, np.hypot(wx - t * ex, wy - t * ey) / w)
    return best


def soft(col, m, c):
    return mix(c, rgb(col) if isinstance(col, str) else col, m)


def below(d, r, w=.008):
    return 1 - step(r - w, r + w, d)


# ---------------------------------------------------------------- Reef Egg
SPOTS = [(-.30, 1.52, .25), (.36, 1.27, .20), (.17, 1.83, .15), (-.62, 1.02, .16), (.66, 1.66, .15), (.02, .34, .19), (-.54, .34, .13),
         (.62, .42, .15), (-.85, 1.68, .18), (1.15, 1.05, .22), (-1.35, 1.2, .24), (1.8, 1.5, .24), (-2.0, .7, .22), (2.2, .8, .2), (.95, .36, .13)]


def reef_colour(p):
    u, v = uv(p)
    c = mix(rgb("19b4bd"), rgb("52e4d0"), step(.3, 1.7, v))
    for a, b, r in SPOTS:
        d = spot(p, a, b, r)
        c = soft("ffd0c4", below(d, 1.22, .05), c)
        c = soft(mix(rgb("ff5f80"), rgb("ff8b92"), step(b - r, b + r, v)), below(d, 1.0, .04), c)
    mid = .76 + .075 * np.sin(u / R * 7)
    d = np.abs(v - mid)
    c = soft("fff4cf", below(d, .155), c)
    c = soft(mix(rgb("f0aa3a"), rgb("ffd665"), step(-.1, .08, v - mid)), below(d, .115), c)
    for i in range(-8, 9):  # pebbles of sand in the band
        a = i * R * np.pi / 14
        c = soft("fff4cf", below(spot(p, a, .76 + .075 * np.sin(a / R * 7), .04), 1.0, .12), c)
    return c


def starfish(P, at, rot, size=.3):
    pts = []
    for i in range(10):
        a = np.pi / 2 + i * np.pi / 5
        r = size if i % 2 == 0 else size * .5
        pts.append((r * np.cos(a), r * np.sin(a)))

    def paint(p, n):
        q = into(p, at, rot)
        c = np.broadcast_to(rgb("ff9a2e"), p.shape)
        dots = [(0, 0, .05)] + [(np.cos(np.pi / 2 + i * 2 * np.pi / 5) * size * k, np.sin(np.pi / 2 + i * 2 * np.pi / 5) * size * k, r)
                                for i in range(5) for k, r in ((.42, .034), (.70, .026))]
        for x, y, r in dots:
            c = soft("ffe9a0", below(np.hypot(q[..., 0] - x, q[..., 1] - y), r, .006), c)
        return c
    P.add("star", slab(pts, .075, at, rot, round_=.065, dome=.04), paint, gloss=.45, shade="e0592a")


def coral(P):
    pink = lambda p, n: mix(rgb("ff5683"), rgb("ff9bb0"), step(.35, 1.15, p[..., 1]))
    tip = lambda name, pts, r0, r1: P.add(name, tube(bend(pts), np.linspace(r0, r1, 16)), pink, k=.05, gloss=.5, shade="c22f6c")
    # forked twigs that splay outwards, each ending in a round bud (straight up and down fingers read as a cactus)
    def twig(name, pts, r0, r1):
        tip(name, pts, r0, r1)
        P.add(name, ball(pts[-1], r1 * 1.35), pink, k=.03, gloss=.5, shade="c22f6c")
    twig("coralL", [(-.50, .05, .12), (-.76, .28, .16), (-.90, .60, .14), (-1.02, .92, .10), (-1.02, 1.20, .08)], .14, .07)
    twig("coralL", [(-.86, .52, .14), (-1.08, .60, .14), (-1.22, .80, .12)], .09, .062)
    twig("coralL", [(-.97, .82, .12), (-.82, .94, .20), (-.76, 1.12, .26)], .075, .056)
    twig("coralL", [(-.74, .28, .18), (-.99, .27, .22), (-1.15, .39, .22)], .08, .056)
    twig("coralR", [(.50, .05, .14), (.78, .22, .18), (.98, .44, .16), (1.10, .72, .12), (1.06, .92, .1)], .135, .068)
    twig("coralR", [(.94, .40, .17), (1.16, .38, .18), (1.28, .52, .16)], .085, .058)
    twig("coralR", [(1.02, .56, .15), (.86, .66, .30), (.78, .82, .36)], .072, .054)


def sand(P, col="ffe0a0", sh="d99a4e"):
    paint = lambda p, n: soft("f2c272", below(np.hypot((p[..., 0] * 7) % 1 - .5, (p[..., 2] * 7) % 1 - .5), .13, .05), np.broadcast_to(rgb(col), p.shape))
    P.add("sand", ball((0, .08, .02), (.92, .14, .72)), paint, gloss=.1, shade=sh)


def reef_base(P):
    sand(P)
    coral(P)
    starfish(P, (-.40, .31, .71), turn(x=-20, y=-24, z=12), .31)


# cracks, as paths on the unrolled shell (u to the right, v up)
FEW = [([(.02, 1.99), (-.07, 1.80), (.06, 1.68), (-.04, 1.52), (.11, 1.40), (.04, 1.22), (.13, 1.10)], .030, .010),
       ([(-.04, 1.52), (-.19, 1.46), (-.22, 1.33), (-.33, 1.29)], .019, .008),
       ([(.06, 1.68), (.21, 1.70), (.27, 1.59), (.38, 1.60)], .018, .008)]
RIM_TEETH, RIM_Y, RIM_A = 11, 1.08, .12


def rim(p):
    """Height of the break at a point: a zigzag round the egg."""
    t = np.arctan2(p[..., 0], p[..., 2]) / (2 * np.pi) * RIM_TEETH + .25
    return RIM_Y + RIM_A * (4 * np.abs(t - np.floor(t + .5)) - 1)


def rim_path(a=-1.45, b=1.45):
    step_u = 2 * np.pi * R / RIM_TEETH
    pts = []
    for i in range(-RIM_TEETH, RIM_TEETH + 1):
        u = (i * .5 - .25) * step_u
        if a <= u <= b:
            pts.append((u, RIM_Y + (RIM_A if i % 2 else -RIM_A)))
    return pts


MANY = FEW + [(rim_path(), .024, .024),
              ([(.13, 1.10), (.06, .95), (.19, .82), (.10, .64), (.20, .50)], .024, .010),
              ([(-.33, 1.29), (-.50, 1.37), (-.54, 1.54), (-.70, 1.60)], .020, .008),
              ([(-.19, 1.46), (-.28, 1.62), (-.21, 1.76), (-.33, 1.86)], .022, .008),
              ([(.38, 1.60), (.45, 1.44), (.60, 1.40), (.63, 1.22)], .022, .010),
              ([(-.42, 1.14), (-.37, .94), (-.50, .82), (-.45, .66)], .022, .008),
              ([(.47, 1.02), (.40, .86), (.52, .72), (.47, .58), (.57, .50)], .022, .008),
              ([(.10, .64), (-.04, .55), (-.03, .41), (-.14, .34)], .018, .007),
              ([(.27, 1.59), (.25, 1.76), (.36, 1.86)], .017, .008)]


def reef_shell(P, shape, paint, glow=None):
    P.add("shell", shape, paint, gloss=.75)
    if glow:
        P.lamp("shell", glow)


def egg_reef():
    P = Egg()
    reef_shell(P, eggshape(), lambda p, n: reef_colour(p))
    reef_base(P)
    return P


def egg_reef_crack1():
    P = Egg()

    def paint(p, n):
        d = lines(p, FEW)
        c = soft("d8fff4", below(d, 2.1, .15), reef_colour(p))
        return soft("3a1c22", below(d, 1.3, .15), c)
    reef_shell(P, eggshape(), paint, lambda p: below(lines(p, FEW), 2.2, .2) * .85)  # no shine over the break
    reef_base(P)
    return P


def egg_reef_crack2():
    P = Egg()

    def paint(p, n):
        d = lines(p, MANY)
        c = reef_colour(p)
        c = soft("ffc23c", (1 - step(1.8, 6.0, d)) * .85, c)
        c = soft("4a2014", below(d, 2.0, .15), c)
        c = soft("ffa51f", below(d, 1.45, .15), c)
        return soft("fffbd0", below(d, .75, .2), c)
    reef_shell(P, eggshape(), paint, lambda p: 1 - step(1.5, 5.0, lines(p, MANY)))
    reef_base(P)
    return P


def half(top):
    E = eggshape()
    sign = -1 if top else 1

    def f(p):
        e = E(p)
        shell = np.maximum(e, -(e + THICK))
        return np.maximum(shell, sign * (p[..., 1] - rim(p)) * .62)

    def paint(p, n):
        e = E(p)
        c = reef_colour(p)
        inner = mix(rgb("b9705a"), rgb("ffe9c4"), step(.78, 1.22, p[..., 1])) if not top else mix(rgb("fff2d4"), rgb("eeb48a"), step(1.2, 1.9, p[..., 1]))
        c = soft(inner, below(e, -THICK * .72, .008), c)
        edge = np.abs(p[..., 1] - rim(p))
        return soft("fff8e2", below(edge, .022, .006) * step(-THICK - .02, -THICK * .9, e), c)
    return f, paint


def egg_reef_bottom():
    P = Egg()
    f, paint = half(False)
    reef_shell(P, f, paint)
    reef_base(P)
    return P


def egg_reef_top():
    P = Egg()
    f, paint = half(True)
    reef_shell(P, f, paint)
    return P


# ---------------------------------------------------------------- Frost Egg
def crystal(base, lean, r, length, spin=0.0):
    """A six sided ice spike with a pointed tip, from base along lean (degrees about z, then x)."""
    rot = (turn(z=lean[0]) if len(lean) == 1 else turn(x=lean[1]) @ turn(z=lean[0])) @ turn(y=spin)
    rot = rot.astype(F)

    def f(p):
        q = into(p, base, rot)
        x, y, z = q[..., 0], q[..., 1], q[..., 2]
        side = np.maximum(np.abs(z), np.maximum(np.abs(.866 * x + .5 * z), np.abs(.866 * x - .5 * z))) - r
        tip = (side + r) * .82 + (y - length) * .57
        return np.maximum(np.maximum(side, tip), -y) - .012

    def paint(p, n):
        nq = n @ rot
        face = np.floor((np.arctan2(nq[..., 0], nq[..., 2]) / (2 * np.pi) * 6 + .5) % 6)
        cols = np.stack([rgb(h) for h in ("9fe6ff", "d9f7ff", "55bdf5", "3b95e6", "6fcdfa", "c4f1ff")])
        c = cols[face.astype(int) % 6]
        return soft("eafcff", step(length * .72, length * 1.05, into(p, base, rot)[..., 1]), c)
    return f, paint


def flake(p, u0, v0, size, width):
    """Distance (in line widths) to a six armed snowflake on the shell."""
    paths = []
    for i in range(6):
        a = i * np.pi / 3 + np.pi / 2
        ca, sa = np.cos(a), np.sin(a)
        tip = (u0 + size * ca, v0 + size * sa)
        paths.append(([(u0, v0), tip], width, width))
        m = (u0 + size * .56 * ca, v0 + size * .56 * sa)
        for s in (1, -1):
            b = a + s * .8
            paths.append(([m, (m[0] + size * .34 * np.cos(b), m[1] + size * .34 * np.sin(b))], width * .8, width * .8))
    return lines(p, paths)


def egg_frost():
    P = Egg(view=2.8, middle=(0, 1.09, 0))

    def shell(p, n):
        u, v = uv(p)
        c = mix(rgb("62b4ee"), rgb("c3eeff"), step(.2, 1.5, v))
        # cut ice: a lighter and a darker row of facets low down
        t = u / R * 11 / (2 * np.pi)
        zig = .46 + .16 * (2 * np.abs(t - np.floor(t + .5)))
        c = soft("3f8fe0", below(v, zig, .007), c)
        c = soft("eafaff", below(np.abs(v - zig), .024, .006), c)
        for a, b, s, w in ((-.05, 1.03, .30, .030), (.56, .78, .15, .022), (-.60, .80, .13, .021), (.66, 1.30, .09, .019), (-1.3, 1.1, .2, .025), (1.5, .95, .2, .025), (3.0, 1.0, .25, .025)):
            d = flake(p, a, b, s, w)
            c = soft("4c9be6", below(d, 1.75, .12), c)
            c = soft("ffffff", below(d, 1.0, .12), c)
        return c
    P.add("shell", eggshape(), shell, gloss=.9)

    def edge(p):
        a = np.arctan2(p[..., 0], p[..., 2])
        return 1.50 + .05 * np.sin(a * 3 + 1.0) + .03 * np.sin(a * 7)
    E = eggshape(.065)
    cap = lambda p: np.maximum(E(p), (edge(p) - p[..., 1]) * .8) - .012
    snow = lambda p, n: mix(rgb("ffffff"), rgb("e4f6ff"), step(1.85, 1.45, p[..., 1]))
    P.add("snow", cap, snow, gloss=.35, shade="8fbce8")
    for u, end, r in ((-.92, 1.30, .085), (-.52, 1.19, .105), (-.10, 1.36, .085), (.30, 1.10, .10), (.70, 1.32, .095), (1.2, 1.2, .1), (-1.5, 1.2, .1), (2.2, 1.25, .1), (-2.4, 1.2, .1), (3.14 * R, 1.15, .1)):
        P.add("snow", tube([on(u, 1.55, .0), on(u, (1.55 + end) / 2, .02), on(u, end, .025)], [r * .9, r * .72, r]), snow, k=.07, gloss=.35, shade="8fbce8")
    # a soft peak that flops over
    P.add("snow", tube(bend([(0, 1.96, 0), (.02, 2.10, 0), (.11, 2.19, .0), (.23, 2.16, .02)]), np.linspace(.17, .05, 16)), snow, k=.1, gloss=.35, shade="8fbce8")
    for i, (base, lean, r, ln, spin) in enumerate((
            ((-.60, .02, .22), (30,), .17, .98, 12), ((-.82, .03, .30), (66,), .11, .52, 40), ((-.36, .02, .60), (16, 14), .12, .50, 25),
            ((.64, .02, .20), (-36,), .15, .76, 5), ((.50, .02, .52), (-14, 12), .11, .48, 33), ((.84, .03, .10), (-70,), .09, .44, 18),
            ((.0, .02, -.78), (0, -30), .15, .7, 0))):
        f, paint = crystal(base, lean, r, ln, spin)
        P.add(f"ice{i}", f, paint, gloss=.95, glow=.12, shade="2f6fd0")
    P.add("drift", ball((0, .06, .02), (.88, .13, .68)), "f4fcff", gloss=.3, shade="8fbce8")
    return P


# ---------------------------------------------------------------- Abyss Egg
RINGS = [(-.24, 1.44, .21), (.38, 1.02, .14), (.30, 1.73, .10), (-.55, .93, .11), (-1.3, 1.3, .2), (1.3, 1.45, .2), (2.5, 1.0, .25), (-2.4, 1.0, .2)]
DOTS = [(.22, 1.40, .075), (.44, 1.53, .048), (-.60, 1.66, .07), (-.40, 1.80, .042), (-.07, 1.86, .05), (.08, 1.02, .06), (-.20, .92, .040), (.64, 1.30, .060),
        (-.66, 1.28, .05), (.06, 1.62, .034), (.62, .76, .05), (-.02, .60, .07), (.9, 1.0, .1), (-1.0, 1.0, .1), (1.9, 1.1, .1), (-1.9, 1.5, .1)]


def abyss_marks(p):
    d = np.full(p.shape[:-1], 9., F)  # below 1 is lit
    for u, v, r in RINGS:
        s = spot(p, u, v, r)
        d = np.minimum(d, np.minimum(np.abs(s - .86) / .19, s / .36))
    for u, v, r in DOTS:
        d = np.minimum(d, spot(p, u, v, r))
    return d


def egg_abyss():
    P = Egg(view=2.98, middle=(0, 1.02, 0))

    def shell(p, n):
        v = p[..., 1]
        c = mix(rgb("5a22a8"), rgb("2b2a86"), step(.5, 1.25, v))
        c = mix(c, rgb("151b55"), step(1.25, 1.95, v))
        d = abyss_marks(p)
        c = soft("1f79c8", (1 - step(1.0, 2.3, d)) * .8, c)
        c = soft("2fe8f0", below(d, 1.0, .08), c)
        return soft("d6fffb", below(d, .48, .12), c)
    P.add("shell", eggshape(), shell, gloss=.85)
    P.lamp("shell", lambda p: below(abyss_marks(p), 1.05, .1) * .92)

    def arm(name, pts, r0, col=("8b34c4", "c552cf")):
        path = bend(pts, 30)
        radii = np.linspace(r0, .042, 30)
        paint = lambda p, n: mix(rgb(col[0]), rgb(col[1]), step(.2, 1.3, p[..., 1]))
        P.add(name, tube(path, radii), paint, gloss=.6, shade="47156e")
        # suckers along the side that faces out and up
        for i in range(5, 27, 4):
            a = path[i]
            t = path[min(i + 1, 29)] - path[i - 1]
            t = t / np.linalg.norm(t)
            face = V(0, 0, 1) - t * t[2]
            face = face / (np.linalg.norm(face) + 1e-6)
            c = a + face * radii[i] * .86
            P.add(name + "s", ball(tuple(c), radii[i] * .46), "ffb3ec", gloss=.5, glow=.25, shade="c45cc0")
    # two big arms that curl out at the sides, two that grip across the front
    arm("a1", [(-.20, .10, .45), (-.72, .13, .50), (-1.02, .45, .36), (-1.00, .86, .26), (-1.18, 1.10, .24), (-1.32, .97, .26), (-1.21, .84, .28)], .20)
    arm("a2", [(.20, .10, .45), (.76, .14, .44), (1.00, .55, .32), (.88, 1.02, .30), (.91, 1.36, .24), (1.13, 1.46, .24), (1.24, 1.29, .27), (1.11, 1.21, .30)], .20)
    arm("a3", [(.55, .12, .40), (.20, .17, .80), (-.24, .36, .80), (-.56, .60, .62), (-.66, .84, .54), (-.52, .95, .64), (-.43, .83, .70)], .17)
    arm("a4", [(-.50, .08, .50), (-.12, .08, .85), (.38, .18, .82), (.66, .40, .66), (.62, .62, .70), (.47, .56, .77)], .14)
    arm("a5", [(0, .15, -.4), (-.7, .2, -.6), (-.9, .7, -.5), (-.75, 1.0, -.4)], .18)
    arm("a6", [(0, .15, -.4), (.7, .2, -.6), (.9, .6, -.5), (.75, .85, -.4)], .18)
    P.add("root", ball((0, .14, .05), (.70, .18, .62)), "5c1f99", gloss=.4, shade="300d55")
    return P


# ---------------------------------------------------------------- Storm Egg
BOLT = [(.20, 2.00), (-.06, 1.72), (.16, 1.62), (-.22, 1.30), (.06, 1.24), (-.16, .92), (.00, .88), (-.08, .55)]
TWIGS = [([(-.22, 1.30), (-.40, 1.34), (-.46, 1.20), (-.58, 1.20)], .032, .010), ([(.16, 1.62), (.34, 1.52), (.36, 1.38), (.50, 1.31)], .034, .010),
         ([(.06, 1.24), (.24, 1.14), (.24, 1.02)], .024, .009)]


def bolt_d(p):
    return lines(p, [(BOLT, .060, .040)] + TWIGS)


def egg_storm():
    P = Egg(view=2.82, middle=(0, 1.07, 0))

    def shell(p, n):
        u, v = uv(p)
        c = mix(rgb("56648c"), rgb("2d3355"), step(.8, 1.9, v))
        # billows of thunder painted darker
        for mid, amp, ph, w in ((1.66, .07, .4, .075), (1.20, .08, 2.6, .06)):  # bands of wind
            c = soft("7b8ab6", below(np.abs(v - mid - amp * np.sin(u / R * 4 + ph) - .10 * np.sin(u / R)), w * (.5 + .5 * np.sin(u / R * 3 + ph) ** 2), .008) * .7, c)
        d = bolt_d(p)
        c = soft("8a7a5a", (1 - step(1.3, 3.0, d)) * .75, c)
        c = soft("2a1830", below(d, 1.55, .1), c)
        c = soft("ffd21f", below(d, 1.08, .1), c)
        return soft("fffbc4", below(d, .5, .12), c)
    P.add("shell", eggshape(), shell, gloss=.8)
    P.lamp("shell", lambda p: below(bolt_d(p), 1.1, .1))

    # the collar: a few big thunderheads, each a heap of puffs with a curl of wind drawn on it, rising from left to right
    CURLS = [(V(-.55, .42, .80), .21, 1), (V(.20, .30, .90), .17, -1), (V(.86, .80, .52), .24, -1), (V(-1.02, .46, .34), .13, 1)]

    def cloud(p, n):
        c = mix(rgb("8791b8"), rgb("e9eefc"), step(.15, .95, p[..., 1] - .16 * p[..., 0]))
        for centre, r, hand in CURLS:
            q = p - centre
            d = np.hypot(q[..., 0], q[..., 1])
            a = np.arctan2(q[..., 1], q[..., 0]) * hand
            turns = d / r * 1.9 - a / (2 * np.pi)
            m = below(np.abs(turns - np.round(turns)), .13, .04) * step(r * 1.02, r * .9, d) * step(.035, .06, d) * step(.45, .3, np.abs(q[..., 2]))
            c = soft("5d6796", m, c)
        return c

    def heap(g, puffs):
        for x, y, z, r in puffs:
            P.add(g, ball((x, y, z), r), cloud, k=.035, gloss=.2, shade="4f5585")
    heap("left", ((-.56, .38, .46, .33), (-.90, .28, .30, .23), (-.92, .52, .20, .17), (-1.12, .24, .20, .15), (-.26, .26, .60, .23), (-.78, .24, .52, .17)))
    heap("front", ((.16, .27, .66, .27), (.46, .25, .60, .21), (-.06, .14, .70, .16), (.34, .12, .74, .14)))
    heap("right", ((.72, .66, .36, .34), (.98, .48, .30, .24), (.98, .84, .18, .22), (.60, .38, .50, .22), (1.14, .66, .14, .17), (.90, 1.04, .04, .14), (1.20, .92, .04, .10)))
    heap("back", ((-.84, .44, -.20, .26), (.84, .60, -.22, .28), (-.50, .34, -.55, .30), (.45, .48, -.55, .30), (0, .40, -.68, .32), (0, .15, .1, .36), (-.5, .15, .15, .25), (.55, .18, .1, .27)))
    return P


# ---------------------------------------------------------------- the pearl
def fan(at, rot, size, cup, thick, ridges=9):
    """A scallop valve: hinge at the frame's origin, opening along +y, cupped towards +z, with ridges and a scalloped edge."""
    half_a = np.radians(68)

    def local(p):
        q = into(p, at, rot)
        x, y, z = q[..., 0], q[..., 1], q[..., 2]
        r = np.sqrt(x * x + y * y)
        a = np.arctan2(x, y)
        t = (a / half_a + 1) / 2 * ridges
        rib = np.abs(np.sin(np.pi * t))
        return x, y, z, r, a, t, rib

    def f(p):
        x, y, z, r, a, t, rib = local(p)
        reach = size * (1 - .13 * (np.clip(np.abs(a) / half_a, 0, 1)) ** 2) * (.93 + .07 * rib)
        wall = z - cup * np.clip(r / size, 0, 1.2) ** 2 - .045 * (rib - .5) * step(.1, .5, r)
        d_wall = np.abs(wall) - thick
        d_edge = r - reach
        d_side = (np.abs(a) - half_a) * np.maximum(r, .05)
        d = np.maximum(np.maximum(d_edge, d_side), d_wall)
        return d * .55
    return f, local


def egg_pearl():
    P = Egg(view=2.7, middle=(0, .95, 0), pitch=21)

    def valve(name, at, rot, size, cup, inner, outer, rimcol, inside_sign):
        f, local = fan(at, rot, size, cup, .065)

        def paint(p, n):
            x, y, z, r, a, t, rib = local(p)
            front = (z - cup * np.clip(r / size, 0, 1.2) ** 2 - .045 * (rib - .5) * step(.1, .5, r)) * inside_sign
            ci = mix(rgb(inner[0]), rgb(inner[1]), step(.2, size, r))
            ci = soft(rimcol, below(np.abs(t - np.round(t)), .09, .04) * step(.2, .6, r) * .75, ci)
            co = mix(rgb(outer[0]), rgb(outer[1]), step(.2, .7, rib))
            c = np.where((front > 0)[..., None], ci, co)
            return soft("fff0e6", step(size * .84, size * .89, r / (.93 + .07 * rib) / (1 - .13 * np.clip(np.abs(a) / np.radians(68), 0, 1) ** 2)), c)
        P.add(name, f, paint, gloss=.55, shade="c2508e")
    pinks = ("ff6f9d", "ff93b4")
    # the lid stands behind, the bowl lies flat in front
    valve("lid", (0, .36, -.50), turn(x=-12), 1.62, .30, ("ff8fb8", "ffc9d6"), pinks, "ffe6ea", 1)
    valve("bowl", (0, .42, -.52), turn(x=100), 1.55, -.22, ("ff86ae", "ffc4d2"), pinks, "ffe0e6", -1)
    P.add("hinge", tube([(-.30, .34, -.52), (.30, .34, -.52)], [.13, .13]), "ff7fa8", gloss=.5, shade="b84484")
    for s in (1, -1):
        P.add("hinge", ball((s * .34, .34, -.50), (.16, .12, .14)), "ff93b4", k=.04, gloss=.5, shade="b84484")

    centre = V(0, .84, .12)

    def pearl(p, n):
        h = p - centre
        t = (h[..., 1] - .4 * h[..., 0]) / .5
        c = mix(rgb("ffb4d8"), rgb("fff1f4"), step(-.85, .35, t))
        c = soft("d9c8ff", step(.0, .9, n[..., 0]) * step(.3, -.6, n[..., 1]) * .8, c)
        c = soft("c8f4f2", step(.25, .95, -n[..., 0]) * step(.4, -.5, n[..., 1]) * .65, c)
        c = soft("ffffff", below(np.sqrt(((p - (centre + V(-.19, .25, .40))) ** 2).sum(-1)), .13, .035), c)
        return soft("ffffff", below(np.sqrt(((p - (centre + V(.20, .02, .45))) ** 2).sum(-1)), .05, .02), c)
    P.add("pearl", ball(tuple(centre), .50), pearl, gloss=1.0, glow=.18, shade="e07ac0")
    return P


BUILD = {"egg-reef": egg_reef, "egg-frost": egg_frost, "egg-abyss": egg_abyss, "egg-storm": egg_storm,
         "egg-reef-crack1": egg_reef_crack1, "egg-reef-crack2": egg_reef_crack2,
         "egg-reef-bottom": egg_reef_bottom, "egg-reef-top": egg_reef_top, "pearl": egg_pearl}
