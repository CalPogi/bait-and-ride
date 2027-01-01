from petkit import *

WHITE = V(1, 1, 1)


# ---- what the kit lacks
def tilted(f, pivot, R):
    """The shape f turned by R round pivot."""
    c = V(*pivot)
    return lambda p: f((p - c) @ R + c)


def moved(point, pivot, R):
    return tuple(R @ (V(*point) - V(*pivot)) + V(*pivot))


def local(paint, pivot, R):
    """A paint function that works in the unturned frame."""
    c = V(*pivot)
    return lambda p, n: paint((p - c) @ R + c, n @ R)


def block(at, half, r, rot=None):
    """A box with rounded edges (r = rounding)."""
    h = V(*half) - r

    def f(p):
        q = np.abs(into(p, at, rot)) - h
        return np.sqrt((np.maximum(q, 0) ** 2).sum(-1)) + np.minimum(q.max(-1), 0) - r
    return f


def mark(P, group, at, draw_xy, rot=None, depth=-0.3):
    """Paint on `group` seen along -z of the frame: draw_xy(x, y) -> [(hex or rgb, mask)]."""
    A = V(*at)

    def draw(p, n, c, lit):
        q = into(p, A, rot)
        nz = n if rot is None else n @ rot
        front = step(-0.05, 0.15, nz[..., 2]) * (q[..., 2] > depth)
        for col, m in draw_xy(q[..., 0], q[..., 1]):
            m = m * front
            c = mix(c, rgb(col) if isinstance(col, str) else col, m)
            lit = lit * (1 - m) + m
        return c, lit
    P.decals.append((group, draw))


def oval(x, y, cx, cy, rx, ry, soft=0.06):
    return 1 - step(1 - soft, 1 + soft, np.hypot((x - cx) / rx, (y - cy) / ry))


# ---- Bubble Axolotl
def axolotl():
    P = Pet(view=2.8, middle=(-0.02, 1.04, 0), yaw=-20)
    R = turn(z=-8)
    neck = (0, 1.0, 0)
    deep = "c9487a"

    def skin(p, n):
        c = mix(rgb("ffa9c6"), rgb("ffc4d8"), step(.2, .9, n[..., 2]) * .5)
        belly = (1 - step(.9, 1.1, np.hypot(p[..., 0] / .30, (p[..., 1] - .52) / .42))) * step(.1, .3, p[..., 2])
        return mix(c, rgb("ffe3ea"), belly)

    # small sitting body
    P.add("body", ball((0, .58, -.02), (.43, .52, .40)), skin, shade=deep)
    # wide flat head
    P.add("body", tilted(ball((0, 1.36, .05), (.77, .52, .56)), neck, R), skin, k=.10, shade=deep)
    P.add("body", tilted(both(ball((.40, 1.20, .14), (.36, .30, .40))), neck, R), skin, k=.14, shade=deep)

    # three feathery gills a side
    gill = lambda p, n: mix(rgb("ff4f92"), rgb("ff8a78"), step(.75, 1.15, np.abs(((p - V(*neck)) @ R)[..., 0])))
    stalks = [
        [(.52, 1.66, -.02), (.78, 1.90, -.04), (.94, 2.10, -.02)],
        [(.62, 1.45, -.04), (.95, 1.54, -.05), (1.17, 1.62, -.02)],
        [(.60, 1.23, -.04), (.91, 1.17, -.04), (1.11, 1.06, -.02)],
    ]
    for s in (1, -1):
        for i, st in enumerate(stalks):
            C = bend([(s * x, y, z) for x, y, z in st], 7)
            f = tube(C, np.linspace(.095, .05, len(C)))
            P.add(f"gill{s}{i}", tilted(f, neck, R), gill, gloss=.45, shade="b0246c")
            for j, ln in ((2, .17), (3, .16), (4, .14), (5, .11)):
                d = C[j + 1] - C[j - 1]
                d /= np.linalg.norm(d)
                side = np.array([-d[1], d[0], 0], F)
                for u in (1, -1):
                    tip = C[j] + (side * u * .85 + d * .65) * ln
                    P.add(f"gill{s}{i}", tilted(tube([C[j], tip], [.055, .032]), neck, R), gill, k=.035, gloss=.45, shade="b0246c")

    # long finned tail sweeping out to the side: a pink core inside one wavy coral fin
    top = bend([(-.10, .62), (-.45, .56), (-.76, .66), (-.98, .88), (-1.18, 1.05)], 14)
    low = bend([(-1.18, 1.05), (-1.27, .74), (-1.22, .42), (-1.00, .18), (-.64, .08), (-.10, .16)], 22)
    edge = np.r_[top, low[1:]]
    i = np.arange(len(edge))
    nrm = np.gradient(edge, axis=0)
    nrm = np.stack([nrm[:, 1], -nrm[:, 0]], -1) / np.linalg.norm(nrm, axis=1, keepdims=True)
    edge = edge + nrm * (.022 * np.sin(i * 1.9) * step(1, 6, i) * step(1, 6, len(edge) - 1 - i) * step(0, 3, np.abs(i - len(top) + 1)))[:, None]
    fa = (-.10, .40, -.24)
    P.add("fin", slab(edge - V(fa[0], fa[1]), .065, fa, turn(y=-12), round_=.05), "ff5c8e", gloss=.35, shade="b0246c")
    core = bend([(-.08, .38, -.20), (-.48, .30, -.20), (-.83, .38, -.22), (-1.04, .66, -.25), (-1.13, .92, -.26)], 16)
    P.add("fin", tube(core, np.interp(np.linspace(0, 1, 16), [0, .5, 1], [.17, .11, .025])), "ffa9c6", k=.03, gloss=.35, shade=deep)

    # feet
    P.add("feet", both(ball((.33, .11, .20), (.19, .12, .24))), skin, gloss=.4, shade=deep)

    # the bubble, painted to look see-through
    bc, br = V(0.02, .66, .60), .34

    def soap(p, n):
        q = (p - bc) / br
        x, y = q[..., 0], q[..., 1]
        rr = np.hypot(x, y)
        c = mix(rgb("e8fbff"), rgb("9fe4ff"), step(.15, .8, rr))
        c = mix(c, rgb("ffc3e4"), (1 - step(.2, .9, np.hypot(x - .15, y + .65))) * .8)
        c = mix(c, rgb("c9a8ff"), (1 - step(.2, .7, np.hypot(x - .65, y - .1))) * .55)
        c = mix(c, rgb("56bdf2"), step(.80, .98, rr))
        arc = (1 - step(.07, .11, np.abs(rr - .68))) * step(.15, .35, -x * .75 + y * .66 - .45)
        c = mix(c, WHITE, arc)
        c = mix(c, WHITE, oval(x, y, -.30, .30, .20, .15, .1))
        c = mix(c, WHITE, oval(x, y, .42, -.42, .09, .09, .15))
        return c

    P.add("bubble", ball(tuple(bc), br), soap, gloss=.9, glow=.6, shade="4a9fd8")
    for s in (1, -1):
        arm = tube(bend([(s * .36, .84, .05), (s * .46, .60, .38), (s * .30, .48, .72)], 8), np.linspace(.13, .11, 8))
        P.add(f"arm{s}", arm, "ffa9c6", gloss=.35, shade=deep)
        for dx, dy in ((-.08, .07), (-.10, -.02)):
            P.add(f"arm{s}", ball((s * (.30 + dx), .48 + dy, .76), .06), "ffa9c6", k=.04, shade=deep)

    P.face("body", moved((0, 1.40, .1), neck, R), rot=R, gap=.39, eye=.14, tall=1.2, mouth="open", mouth_at=-.215, mouth_w=.14,
           blush="ff5f8f", blush_at=(.56, -.19), blush_r=.11)
    return P


# ---- Captain Capy
def capybara():
    P = Pet(view=2.95, middle=(0.02, 1.17, 0), yaw=-25, pitch=8)
    deep = "8a4020"
    fur = lambda p, n: mix(rgb("c98a4e"), rgb("dba266"), step(.3, 1.0, n[..., 1]) * .6)

    def coat(p, n):
        belly = (1 - step(.85, 1.15, np.hypot(p[..., 0] / .46, (p[..., 1] - .66) / .60))) * step(.05, .35, p[..., 2])
        return mix(fur(p, n), rgb("f0c892"), belly)

    # barrel body, sat on its haunches
    P.add("body", ball((0, .62, -.18), (.74, .60, .74)), coat, gloss=.15, shade=deep)
    P.add("body", ball((0, .88, -.08), (.62, .50, .54)), coat, k=.18, gloss=.15, shade=deep)
    P.add("haunch", both(ball((.60, .32, -.04), (.25, .31, .42))), fur, gloss=.15, shade=deep)
    P.add("feet", both(ball((.66, .09, .28), (.16, .10, .24))), "8a5230", gloss=.3, shade="55281a")
    legs = both(tube([(.25, .60, .38), (.25, .36, .52), (.25, .16, .56)], [.21, .17, .16]))
    P.add("body", legs, fur, k=.05, gloss=.15, shade=deep)
    P.add("paws", both(ball((.26, .10, .62), (.19, .12, .21))), "8a5230", gloss=.3, shade="55281a")

    # head: tall and square, with a long blunt muzzle
    R = turn(z=5)
    neck = (0, 1.05, .1)
    T = lambda f: tilted(f, neck, R)
    P.add("head", T(block((0, 1.47, .04), (.60, .47, .44), .34)), fur, gloss=.15, shade=deep)
    muzzle = lambda p, n: mix(rgb("e6b87e"), rgb("a9683a"), (1 - step(.8, 1.2, np.hypot(p[..., 0] / .33, (p[..., 1] - 1.31) / .14))) * step(.6, .85, p[..., 2]))
    P.add("head", T(block((0, 1.13, .56), (.41, .28, .42), .23, turn(x=8))), local(muzzle, neck, R), k=.11, gloss=.15, shade=deep)
    # small round ears
    for s in (1, -1):
        e = turn(z=-28 * s, y=14 * s)
        ear = cut(ball((s * .58, 1.83, -.02), (.15, .17, .09), e), ball((s * .585, 1.85, .09), (.085, .10, .08), e))
        P.add(f"ear{s}", T(ear), local(lambda p, n, s=s: mix(rgb("b5743f"), rgb("7a3f2c"), oval(p[..., 0], p[..., 1], s * .585, 1.85, .10, .12) * step(-.02, .03, p[..., 2])), neck, R),
              shade=deep)

    # captain's hat, tipped a little
    H = turn(x=-8, z=-7)
    hc = (-.03, 1.83, .03)
    k, off = .82, V(0, .15, -.11)
    mid = V(*hc)

    def small(f):
        return lambda p: f((p - off - mid) / k + mid) * k

    def seat(pt):
        return moved(moved(tuple((V(*pt) - mid) * k + mid + off), hc, H), neck, R)

    TH = lambda f: T(tilted(small(f), hc, H))
    lp = lambda paint: local(local(lambda p, n: paint((p - off - mid) / k + mid, n), hc, H), neck, R)

    def crown(p):
        q = p - V(-.03, 2.06, .0)
        rad = np.sqrt(q[..., 0] ** 2 + q[..., 2] ** 2)
        wide = .39 + .15 * step(-.14, .08, q[..., 1])
        d = np.stack([rad - wide + .09, np.abs(q[..., 1]) - .12 + .09], -1)
        return (np.sqrt((np.maximum(d, 0) ** 2).sum(-1)) + np.minimum(d.max(-1), 0) - .09) * .85

    P.add("hat", TH(crown), "fdfaf2", gloss=.3, shade="a9b4d8")

    def band(p, n):
        c = np.broadcast_to(rgb("2b4585"), p.shape).copy()
        x, y = p[..., 0] + .03, p[..., 1] - 1.875
        return mix(c, rgb("ffc93c"), step(.082, .09, y))

    def drum(p):
        q = p - V(-.03, 1.89, .02)
        d = np.stack([np.sqrt(q[..., 0] ** 2 + q[..., 2] ** 2) - .44 + .04, np.abs(q[..., 1]) - .105 + .04], -1)
        return np.sqrt((np.maximum(d, 0) ** 2).sum(-1)) + np.minimum(d.max(-1), 0) - .04

    P.add("band", TH(drum), lp(band), gloss=.4, shade="17234f")
    visor = meet(ball((-.03, 1.775, .34), (.42, .07, .32), turn(x=12)), lambda p: .30 - p[..., 2])
    P.add("visor", TH(visor), "22305e", gloss=.85, shade="111a3a")

    # gold anchor on the band
    def anchor(x, y):
        w = .017
        line = lambda d: 1 - step(w, w + .006, d)
        stem = line(np.hypot(x, y - np.clip(y, -.075, .045)))
        arm = line(np.hypot(x - np.clip(x, -.05, .05), y - .022))
        eye = line(np.abs(np.hypot(x, y - .068) - .022) + .004)
        hook = line(np.abs(np.hypot(x, y + .012) - .068)) * (y < -.035)
        m = np.maximum.reduce([stem, arm, eye, hook])
        return [("ffd24a", m)]

    at = seat((-.03, 1.922, .46))
    mark(P, "band", at, lambda x, y: anchor(x, y), rot=(R @ H).astype(F), depth=-.12)

    # a tangerine riding on the hat
    tc = seat((-.13, 2.31, .02))
    P.add("fruit", ball(tc, (.15, .135, .15)), "ff9420", gloss=.7, shade="d8531c")
    stem = (tc[0], tc[1] + .12, tc[2])
    P.add("leaf", tube([stem, (stem[0] + .01, stem[1] + .05, stem[2])], [.025, .022]), "6b4a22", gloss=.2)
    leaf = ball((stem[0] + .12, stem[1] + .03, stem[2] + .02), (.12, .03, .07), turn(x=25, z=14))
    P.add("leaf", leaf, "5dbb4b", k=.01, gloss=.5, shade="2c7a3a")

    # calm, half-lidded eyes
    fa = moved((0, 1.62, .1), neck, R)
    gap, eye, tall = .30, .115, 1.15
    P.face("head", fa, rot=R, gap=gap, eye=eye, tall=tall, mouth="none", blush_at=(.44, -.17), blush_r=.085, blush="ff7f70")

    def lids(x, y):
        out = []
        for s in (1, -1):
            ex, ey = (x - s * gap) / eye, y / (eye * tall)
            line = .78 - .36 * ex ** 2
            over = (1 - step(1.08, 1.16, np.hypot(ex, ey))) * step(line - .04, line + .04, ey)
            out.append(("c98a4e", over))
            edge = (1 - step(.08, .14, np.abs(ey - line))) * (1 - step(.92, 1.0, np.abs(ex)))
            out.append(("2b1014", edge))
        return out

    mark(P, "head", fa, lids, rot=R)

    # nostrils and a small mouth on the front of the muzzle
    def snout(x, y):
        out = []
        for s in (1, -1):
            tx, ty = x - s * .17, y - .10
            a = np.radians(28 * s)
            u, v = tx * np.cos(a) + ty * np.sin(a), -tx * np.sin(a) + ty * np.cos(a)
            out.append(("5a2618", oval(u, v, 0, 0, .065, .036, .08)))
        w = .014
        down = np.hypot(x, y - np.clip(y, -.10, -.02))
        smile = np.abs(np.hypot(np.abs(x) - .08, y + .045) - .085)
        smile = np.where(y < -.075, smile, 9)
        out.append(("5a2618", 1 - step(w, w + .008, np.minimum(down, smile))))
        return out

    mark(P, "head", moved((0, 1.13, .5), neck, R), snout, rot=R, depth=.05)
    return P


# ---- Surf Panda
def redpanda():
    P = Pet(view=2.95, middle=(-0.12, 1.08, 0), yaw=-20, pitch=12)
    deep = "8f2414"
    rust, cream, dark = rgb("e8602c"), rgb("fff0d6"), "5e2a22"
    lean = turn(z=-7)
    hip = (0, .55, 0)
    T = lambda f: tilted(f, hip, lean)

    # surfboard, nose towards the viewer's right
    B = turn(y=10, z=3)
    bc = V(0.02, .13, .05)

    def deck(p):
        q = (p - bc) @ B
        x, z = q[..., 0] / 1.08, q[..., 2] / (.44 * np.clip(1 - .35 * np.clip(q[..., 0] / 1.08, 0, 1) ** 3, .4, 1))
        y = (q[..., 1] - .14 * np.clip(q[..., 0] / 1.08, 0, 1) ** 4) / .10
        k = np.sqrt(x * x + y * y + z * z)
        return (k - 1) * .085

    def board(p, n):
        q = (p - bc) @ B
        x, z = q[..., 0], q[..., 2]
        c = np.broadcast_to(rgb("22c3b6"), p.shape).copy()
        wave = z - .06 - .075 * np.sin(x * 8.5)
        c = mix(c, rgb("fff6e0"), 1 - step(.065, .08, np.abs(wave - .09)))
        c = mix(c, rgb("ffb23e"), 1 - step(.03, .042, np.abs(wave + .06)))
        return c

    P.add("board", deck, board, gloss=.7, shade="0f6f80")

    # legs and feet, planted wide
    for s in (1, -1):
        P.add(f"leg{s}", tube([(s * .20, .66, 0), (s * .34, .44, .08), (s * .40, .28, .12)], [.19, .16, .14]), dark, gloss=.3, shade="35141a")
        P.add(f"leg{s}", ball((s * .43, .27, .20), (.19, .12, .23)), dark, k=.06, gloss=.3, shade="35141a")

    def torso(p, n):
        q = (p - V(*hip)) @ lean + V(*hip)
        bib = (1 - step(.85, 1.15, np.hypot(q[..., 0] / .36, (q[..., 1] - .55) / .48))) * step(-.05, .25, q[..., 2])
        return mix(rgb("e8602c"), rgb(dark), bib)

    P.add("body", T(ball((0, .72, 0), (.40, .42, .35))), torso, shade=deep)

    # arms out for balance, one high and one low
    arms = {-1: [(-.28, .84, .08), (-.60, .78, .28), (-.90, .87, .36)], 1: [(.28, .93, .02), (.64, .96, .12), (.92, 1.10, .16)]}
    for s, pts in arms.items():
        c = bend(pts, 9)
        paint = local(lambda p, n, s=s: mix(rgb("9a3a24"), rgb(dark), step(.46, .58, s * p[..., 0])), hip, lean)
        P.add(f"arm{s}", T(tube(c, np.linspace(.14, .12, 9))), paint, gloss=.3, shade="35141a")
        P.add(f"arm{s}", T(ball(tuple(c[-1]), (.14, .13, .13))), dark, k=.06, gloss=.3, shade="35141a")

    # big ringed tail sweeping up behind
    path = bend([(-.10, .55, -.30), (-.60, .44, -.52), (-1.00, .66, -.45), (-1.14, 1.10, -.40), (-1.02, 1.50, -.36)], 18)
    seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
    along = np.r_[0, np.cumsum(seg)] / seg.sum()

    def rings(p, n):
        best, u = np.full(p.shape[:-1], 1e9, F), np.zeros(p.shape[:-1], F)
        for i in range(len(path) - 1):
            a, d = path[i], path[i + 1] - path[i]
            t = np.clip(((p - a) @ d) / (d @ d + 1e-9), 0, 1)
            e = ((p - a - t[..., None] * d) ** 2).sum(-1)
            u = np.where(e < best, along[i] + (along[i + 1] - along[i]) * t, u)
            best = np.minimum(best, e)
        stripe = step(-.12, .12, np.sin(u * np.pi * 8.2 - 1.2))
        c = mix(rgb("e8602c"), rgb("ffd9a0"), stripe)
        return mix(c, rgb("6e2a22"), step(.91, .93, u))

    radii = np.interp(along, [0, .25, .65, .88, 1], [.14, .25, .28, .22, .04])
    P.add("tail", tube(path, radii), rings, gloss=.3, shade=deep)

    # head
    H = turn(z=9)
    neck = (0, 1.05, 0)
    TH = lambda f: tilted(f, neck, H)

    def mask(p, n):
        x, y, z = p[..., 0], p[..., 1] - 1.47, p[..., 2]
        ax = np.abs(x)
        c = np.broadcast_to(rgb("e8602c"), p.shape).copy()
        front = step(-.05, .08, z)
        # cream cheeks, muzzle and brows
        u = (ax - .43) * .87 + (y + .19) * .5
        v = -(ax - .43) * .5 + (y + .19) * .87
        cheek = oval(u, v, 0, 0, .19, .14, .05)
        muzzle = oval(x, y, 0, -.21, .25, .17, .05)
        brow = oval((ax - .27) * .94 + (y - .24) * .34, -(ax - .27) * .34 + (y - .24) * .94, 0, 0, .12, .075, .08)
        c = mix(c, rgb("fff0d6"), np.maximum.reduce([cheek, muzzle, brow]) * front)
        # one short tear mark under each eye, clear of it
        t = np.clip(((ax - .31) * .07 - (y + .175) * .09) / (.07 ** 2 + .09 ** 2), 0, 1)
        tear = 1 - step(-.004, .008, np.hypot(ax - .31 - .07 * t, y + .175 + .09 * t) - (.022 + .016 * t))
        return mix(c, rgb("b23c1c"), tear * front)

    head = local(mask, neck, H)
    P.add("head", TH(ball((0, 1.47, .04), (.66, .53, .54))), head, shade=deep)
    P.add("head", TH(both(ball((.40, 1.30, .10), (.33, .26, .36)))), head, k=.12, shade=deep)
    P.add("head", TH(ball((0, 1.28, .47), (.22, .15, .17))), head, k=.08, shade=deep)

    # big pointed ears with cream rims
    for s in (1, -1):
        o = [(-.24, -.17), (.24, -.17), (.235, -.02), (.19, .12), (.12, .23), (.05, .30), (-.02, .31), (-.09, .27), (-.17, .17), (-.23, .02)]
        o = [(s * x, y) for x, y in o]
        e = turn(z=-30 * s, y=18 * s)
        at = (s * .50, 1.93, -.02)

        def ear(p, n, at=at, e=e, s=s):
            q = (p - V(*at)) @ e
            x, y = q[..., 0] * s, q[..., 1]
            front = step(.0, .04, q[..., 2])
            c = mix(rgb("e8602c"), rgb("fff0d6"), front)
            inner = oval(x, y, .005, -.02, .12, .17, .06) * front
            return mix(c, rgb("8a2c1c"), inner)

        P.add(f"ear{s}", TH(slab(o, .08, at, e, round_=.07)), local(ear, neck, H), shade=deep)

    P.face("head", moved((0, 1.51, .1), neck, H), rot=H, gap=.285, eye=.135, tall=1.2, lids="wink", mouth="open", mouth_at=-.245, mouth_w=.135,
           blush="ff7a7a", blush_at=(.48, -.17), blush_r=.095)
    mark(P, "head", moved((0, 1.49, .3), neck, H), lambda x, y: [("3b1a14", oval(x, y, 0, -.135, .085, .056, .08)), ("ffffff", oval(x, y, -.025, -.115, .024, .016, .2))], rot=H)
    return P


BUILD = {"axolotl": axolotl, "capybara": capybara, "redpanda": redpanda}
