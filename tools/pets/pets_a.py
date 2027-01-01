from petkit import *


def limb(points, radii):
    """Like tube(), but each piece is a true round cone, so a tapering limb has no ripples."""
    P = np.array(points, F)
    R = np.broadcast_to(np.array(radii, F), (len(P),))

    def f(p):
        best = np.full(p.shape[:-1], 1e9, F)
        for a, b, r1, r2 in zip(P[:-1], P[1:], R[:-1], R[1:]):
            d = b - a
            l2 = d @ d + 1e-9
            rr = r1 - r2
            a2 = max(l2 - rr * rr, 1e-9)
            pa = p - a
            y = pa @ d
            z = y - l2
            x2 = ((pa * l2 - d * y[..., None]) ** 2).sum(-1)
            y2, z2 = y * y * l2, z * z * l2
            k = np.sign(rr) * rr * rr * x2
            e = np.where(np.sign(z) * a2 * z2 > k, np.sqrt(x2 + z2) / l2 - r2,
                         np.where(np.sign(y) * a2 * y2 < k, np.sqrt(x2 + y2) / l2 - r1, (np.sqrt(np.maximum(x2 * a2 / l2, 0)) + y * rr) / l2 - r1))
            best = np.minimum(best, e)
        return best
    return f


def duck():
    """Puddle Duck: a fluffy duckling in a striped swim ring."""
    P = Pet(view=2.75, middle=(0, 1.03, 0))
    yellow = lambda p, n: mix(rgb("ffd84a"), rgb("fff0a0"), step(.9, .2, p[..., 1]) * .5 + step(.2, .9, n[..., 2]) * .15)
    P.add("body", ball((0, .62, 0), (.62, .56, .60)), yellow, shade="e8962a")
    P.add("body", ball((0, 1.38, .06), (.66, .60, .60)), yellow, k=.14, shade="e8962a")
    # a tuft of down: three curls, each its own lock
    for i, (pts, r) in enumerate((([(-.02, 1.89, .06), (-.02, 2.07, .08), (.07, 2.18, .09), (.18, 2.14, .09)], .105),
                                  ([(-.08, 1.89, .05), (-.14, 2.01, .05), (-.24, 2.05, .05), (-.29, 1.99, .05)], .078),
                                  ([(.08, 1.89, .03), (.16, 1.99, .02), (.26, 2.00, .02), (.31, 1.95, .02)], .064))):
        P.add("tuft%d" % i, limb(bend(pts), np.linspace(r, .022, 16)), "ffd84a", shade="e8962a")
    P.add("tail", ball((0, .86, -.62), (.2, .2, .28), turn(x=40)), "ffd84a", shade="e8962a")
    P.add("wings", both(ball((.66, .92, .02), (.13, .25, .30), turn(z=28))), yellow, shade="e8962a")
    a = lambda p: np.arctan2(p[..., 2], p[..., 0]) / (2 * np.pi) * 10
    P.add("ring", ring((0, .56, 0), .66, .19), lambda p, n: mix(rgb("ff6b5e"), rgb("fffaf0"), step(.46, .54, np.abs((a(p) % 1) * 2 - 1))), gloss=.8, shade=None)
    P.add("feet", both(ball((.27, .08, .24), (.21, .09, .27))), "ff9a3c", gloss=.5)
    bill = ball((0, 1.27, .70), (.23, .095, .19))
    P.add("bill", bill, lambda p, n: mix(rgb("ff9a3c"), rgb("d8622a"), 1 - step(.008, .02, np.abs(p[..., 1] - 1.265 - .7 * p[..., 0] ** 2))), gloss=.6)
    P.face("body", (0, 1.47, .1), gap=.25, eye=.14, mouth="none", blush_at=(.43, -.23))
    smile(P, "body", (0, 1.11), .085, .045, .017)
    return P


# ---- helpers
def smile(P, group, at, half, deep, width, colour="3b1a10"):
    """A thin curved mouth painted on the front of `group`."""
    def draw(p, n, c, lit):
        x, y = p[..., 0] - at[0], p[..., 1] - at[1]
        curve = deep * ((x / half) ** 2 - 1)
        d = np.where(np.abs(x) < half, np.abs(y - curve), np.hypot(np.abs(x) - half, y))
        m = (1 - step(width, width + .008, d)) * step(0, .2, n[..., 2]) * (p[..., 2] > 0)
        return mix(c, rgb(colour), m), lit * (1 - m) + m
    P.decals.append((group, draw))


def tilted(f, pivot, R):
    """f turned by R about pivot."""
    c = V(*pivot)
    return lambda p: f((p - c) @ R + c)


def hermit():
    """Shelly Crab: a small hermit crab peeking out of a big spiral shell, waving."""
    P = Pet(view=2.75, middle=(0, 1.02, 0), yaw=-18, pitch=10)

    def whorl(c, r, R, phase):
        c = V(*c)

        def paint(p, n):
            q = (p - c) @ R
            a = np.arctan2(q[..., 2], q[..., 0]) / (2 * np.pi)
            s = (a * 9 + q[..., 1] / r * .9 + phase) % 1
            col = mix(rgb("ff8fab"), rgb("fff0d6"), step(.42, .50, np.abs(s * 2 - 1)))
            return mix(col, rgb("ffc2cf"), step(.55, 1.0, q[..., 1] / r) * .5)
        return paint

    R = turn(z=30, x=-8)
    up = R @ V(0, 1, 0)
    base = V(-.02, .93, -.30)
    for i, (h, r) in enumerate(((0, .72), (.50, .51), (.84, .34), (1.07, .21))):
        c = base + up * h
        P.add("shell%d" % i, ball(c, (r, r * .74, r), R), whorl(c, r, R, i * .37), shade="d0567a", gloss=.55)
    c = base + up * 1.24
    P.add("shell4", limb([c - up * .03, c + up * .07, c + up * .16], [.11, .065, .02]), "ffb3c4", shade="d0567a", gloss=.55)
    # the lip of the opening
    P.add("lip", ring((0, .76, .22), .55, .105, turn(x=80), flat=1.0), "fff0d6", shade="e89a8a", gloss=.6)

    orange = lambda p, n: mix(rgb("ff8a4c"), rgb("ffd0a0"), step(.62, .25, p[..., 1]) * .8)
    P.add("crab", ball((0, .70, .43), (.50, .44, .38)), orange, shade="d8502c")
    # little feelers
    for s in (-1, 1):
        P.add("feel%d" % s, limb(bend([(s * .10, 1.08, .55), (s * .15, 1.23, .62), (s * .25, 1.30, .64)]), np.linspace(.045, .032, 16)), "ff8a4c", shade="d8502c")
    # legs
    for i, (a, b, c) in enumerate((((.30, .48, .50), (.62, .34, .56), (.68, .07, .60)), ((.30, .42, .36), (.80, .34, .28), (.90, .07, .30)))):
        for s in (-1, 1):
            P.add("leg%d%d" % (i, s), limb(bend([(s * a[0], a[1], a[2]), (s * b[0], b[1], b[2]), (s * c[0], c[1], c[2])]), np.linspace(.115, .05, 16)), "ff7a40", shade="c8431f")

    claw_c = lambda p, n: mix(rgb("ff7a40"), rgb("ffc292"), step(.3, .9, n[..., 1]) * .35)

    def claw(name, at, ang, size):
        R = turn(z=ang)
        at = V(*at)
        palm = ball(at, (.24 * size, .27 * size, .18 * size), R)
        gap = slab([(-.015, -.0), (.075, .40), (-.17, .40)], .4, at=at + R @ V(0, .03 * size, 0), rot=R, round_=.012)
        P.add(name, cut(ball(at + R @ V(0, .06 * size, 0), (.25 * size, .31 * size, .17 * size), R), gap, .035), claw_c, shade="c8431f", gloss=.5)

    # resting claw
    P.add("armR", limb(bend([(.38, .62, .55), (.55, .48, .72), (.55, .42, .80)]), np.linspace(.11, .10, 16)), "ff7a40", shade="c8431f")
    claw("clawR", (.55, .40, .84), -28, 1.0)
    # waving claw
    P.add("armL", limb(bend([(-.38, .70, .50), (-.72, .72, .58), (-.92, .98, .62)]), np.linspace(.12, .095, 16)), "ff7a40", shade="c8431f")
    claw("clawL", (-.98, 1.19, .64), 24, 1.15)
    P.face("crab", (0, .80, .5), gap=.215, eye=.125, mouth="open", mouth_at=-.19, mouth_w=.10, blush="ff5f7e", blush_at=(.34, -.15), blush_r=.09)
    return P


def frog():
    """Lily Frog: a squat round tree frog under a lily pad hat."""
    P = Pet(view=2.6, middle=(0, .94, 0), yaw=-18, pitch=10)
    green = lambda p, n: mix(rgb("62cc3c"), rgb("a6e655"), step(.9, 1.7, p[..., 1]) * .55)

    def belly(p, n):
        d = np.hypot(p[..., 0] / .50, (p[..., 1] - .42) / .44)
        return mix(green(p, n), rgb("f4f7b0"), step(1.04, .98, d) * step(0, .1, p[..., 2]))

    deep = "2c8a4a"
    P.add("body", ball((0, .56, -.04), (.66, .52, .56)), belly, shade=deep)
    P.add("body", ball((0, .98, .06), (.82, .52, .60)), belly, k=.16, shade=deep)
    P.add("body", both(ball((.42, 1.38, .14), (.31, .31, .30))), green, k=.07, shade=deep)
    # folded back legs
    P.add("thigh", both(ball((.66, .42, -.02), (.25, .36, .38), turn(z=34))), green, shade=deep)
    toe = "ffb040"
    for s in (-1, 1):
        g = "foot%d" % s
        P.add(g, ball((s * .76, .09, .22), (.17, .09, .17)), toe, shade="e0701c", gloss=.5)
        for dx, dz in ((-.10, .20), (.05, .24), (.19, .13)):
            P.add(g, ball((s * (.76 + dx), .075, .22 + dz), .078), toe, k=.05, shade="e0701c", gloss=.5)
        g = "arm%d" % s
        P.add(g, limb(bend([(s * .46, .62, .34), (s * .37, .38, .52), (s * .27, .16, .58)]), np.linspace(.19, .125, 16)), green, shade=deep)
        g = "hand%d" % s
        P.add(g, ball((s * .26, .09, .64), (.13, .085, .12)), toe, shade="e0701c", gloss=.5)
        for dx in (-.10, .01, .12):
            P.add(g, ball((s * (.26 + dx), .07, .75 - abs(dx) * .3), .065), toe, k=.04, shade="e0701c", gloss=.5)

    # lily pad hat, sitting between the eye bumps
    R = turn(x=14, z=-11)
    top = V(.02, 1.675, -.04)
    pad = ball((0, 0, 0), (.62, .10, .52))
    notch = slab([(0, 0), (.30, .95), (.72, .72)], .5, rot=turn(x=90), round_=.01)
    shape = cut(pad, notch, .03)

    def pad_f(p):
        q = (p - top) @ R
        q = q.copy()
        q[..., 1] += .30 * q[..., 0] ** 2 + .06 * q[..., 2] ** 2  # droops at the rim
        return shape(q) * .9

    def pad_paint(p, n):
        q = (p - top) @ R
        a = np.arctan2(q[..., 2], q[..., 0])
        r = np.hypot(q[..., 0], q[..., 2])
        vein = (1 - step(.010, .022, np.abs(((a / (2 * np.pi) * 7) % 1) - .5) * r)) * step(.1, .16, r) * step(.57, .50, r)
        return mix(rgb("1f9e62"), rgb("7fd87a"), vein)
    P.add("pad", pad_f, pad_paint, shade="0f6650", gloss=.45)

    # the flower
    f = top + R @ V(-.20, .13, .08)
    F_ = turn(x=22, z=8)
    for i in range(6):
        a = i / 6 * 360 + 15
        d = F_ @ turn(y=a)
        P.add("petal%d" % (i % 2), ball(f + d @ V(.15, .05, 0), (.14, .05, .085), F_ @ turn(y=a) @ turn(z=30)),
              lambda p, n, f=f: mix(rgb("fff0f6"), rgb("ff6fae"), step(.04, .2, np.sqrt(((p - f) ** 2).sum(-1)))), shade="d04a8a")
    P.add("pollen", ball(f + F_ @ V(0, .09, 0), (.095, .085, .095)), "ffd23c", shade="e8882a", gloss=.6)

    P.face("body", (0, 1.37, .2), gap=.41, eye=.165, tall=1.12, mouth="none", blush="ff7f8a", blush_at=(.54, -.37), blush_r=.11)
    smile(P, "body", (0, 1.07), .34, .13, .022, "17401f")
    return P


def pup():
    """Beach Pup: a sitting sandy puppy with a dotted bandana, winking with its tongue out."""
    P = Pet(view=2.75, middle=(0, 1.04, 0), yaw=-24)
    sand, deep = "f6bc55", "c9752a"
    cream = rgb("fff0cc")

    def chest(p, n):
        d = np.hypot(p[..., 0] / .30, (p[..., 1] - .60) / .46)
        return mix(rgb(sand), cream, step(1.05, .95, d) * step(.1, .2, p[..., 2]))
    P.add("body", ball((0, .66, -.08), (.46, .56, .44), turn(x=-8)), chest, shade=deep)
    P.add("haunch", both(ball((.42, .34, -.12), (.27, .33, .38), turn(z=14))), sand, shade=deep)
    toes = lambda x0: (lambda p, n: mix(cream, rgb("c9752a"), (1 - step(.009, .015, np.abs(np.abs(np.abs(p[..., 0]) - x0) - .048))) * step(.125, .11, p[..., 1]) * step(.45, .6, n[..., 2])))
    P.add("hind", both(ball((.55, .09, .22), (.17, .10, .25))), toes(.55), shade="d89a50")
    for s in (-1, 1):
        g = "leg%d" % s
        P.add(g, limb([(s * .22, .66, .24), (s * .21, .40, .36), (s * .21, .14, .42)], [.15, .125, .12]), sand, shade=deep)
        P.add(g, ball((s * .21, .10, .47), (.155, .105, .19)), toes(.21), k=.05, shade="d89a50")
    # tail up, curling
    P.add("tail", limb(bend([(.20, .34, -.36), (.66, .42, -.34), (.95, .70, -.20), (.92, 1.05, -.08)]), np.linspace(.13, .075, 16)),
          lambda p, n: mix(rgb(sand), cream, step(.88, .96, p[..., 1])), shade=deep)

    H = turn(z=9)
    pivot = V(0, 1.02, .04)
    at = lambda x, y, z: pivot + H @ V(x, y, z)
    P.add("head", ball(at(0, .42, .04), (.64, .56, .56), H), sand, shade=deep)
    # cowlick
    P.add("head", limb(bend([at(-.02, .93, .10), at(.02, 1.05, .12), at(.13, 1.09, .12)]), np.linspace(.085, .02, 16)), sand, k=.05, shade=deep)
    P.add("head", ball(at(0, .23, .47), (.29, .20, .22), H), lambda p, n: np.broadcast_to(cream, p.shape), k=.035, shade="e0a050")
    # floppy ears: soft teardrops hinged high on the head, hanging beside the face
    for s in (-1, 1):
        droop = 0 if s < 0 else .05
        R = H @ turn(y=s * 20, z=s * (22 + droop * 200))
        low = at(s * .68, .50 + droop, .16)
        ear = limb([at(s * .42, .86, .08), at(s * .60, .76, .13), low], [.07, .14, .10])
        lobe = ball(low, (.19, .29, .12), R)
        P.add("ear%d" % s, ear, "a85f2c", shade="6e3218")
        P.add("ear%d" % s, lobe, "a85f2c", k=.12, shade="6e3218")
    # tongue
    P.add("tongue", ball(at(.03, .02, .62), (.105, .15, .06), H @ turn(x=-18)),
          lambda p, n: mix(rgb("ff7088"), rgb("d84464"), (1 - step(.006, .018, np.abs(((p - at(.03, .02, .62)) @ H)[..., 0]))) * .9), shade="b83254", gloss=.55)

    # bandana
    def dots(p, n):
        q = (p - V(0, 0, 0))
        u, v = q[..., 0] / .17, q[..., 1] / .15
        v2 = np.floor(v)
        d = np.hypot((u + .5 * (v2 % 2)) % 1 - .5, (v % 1) - .5)
        return mix(rgb("2f8fe8"), rgb("ffffff"), step(.23, .18, d))
    P.add("scarf", ring((0, 1.07, .02), .37, .09, turn(x=10, z=6)), dots, shade="1c4fa8")
    P.add("scarf", slab([(-.40, .12), (.40, .12), (.04, -.36)], .045, at=(.0, .91, .47), rot=turn(x=-12, z=5), round_=.04, dome=.06), dots, k=.05, shade="1c4fa8")

    mouth_at = at(0, .46, .1)
    P.face("head", mouth_at, rot=H, gap=.27, eye=.135, mouth="none", blush_at=(.45, -.20), blush_r=.10, lids="wink")
    # nose and mouth on the muzzle
    def muzzle(p, n, c, lit):
        q = (p - pivot) @ H
        x, y = q[..., 0], q[..., 1]
        front = step(0, .2, (n @ H)[..., 2]) * (q[..., 2] > .3)
        nose = (1 - step(1, 1.09, np.hypot(x / .105, (y - .325) / .072))) * front
        shine = (1 - step(.25, .35, np.hypot(x / .105 + .3, (y - .325) / .072 - .35))) * front
        line = np.where((y < .27) & (y > .18), np.abs(x), 9)
        arcs = np.where(y < .185, np.abs(np.hypot(np.abs(x) - .075, y - .185) - .075), 9)
        ink = np.maximum(nose, (1 - step(.014, .022, np.minimum(line, arcs))) * front)
        c = mix(mix(c, rgb("3b1a14"), ink), rgb("ffffff"), shine)
        return c, lit * (1 - ink) + ink
    P.decals.append(("head", muzzle))
    return P


BUILD = {"duck": duck, "hermit": hermit, "frog": frog, "pup": pup}
