from petkit import *


# ---- helpers: parts placed in a tilted frame (centre C, rotation R)
class Frame:
    def __init__(self, C, rot=(0, 0, 0)):
        self.C, self.R = V(*C), turn(*rot)

    def __call__(self, x, y, z):
        return self.C + self.R @ V(x, y, z)

    def local(self, p):
        return (p - self.C) @ self.R

    def ball(self, at, r, rot=(0, 0, 0)):
        return ball(self(*at), r, self.R @ turn(*rot))

    def tube(self, pts, r0, r1=None, n=14):
        P = [self(*a) for a in pts]
        P = bend(P, n) if len(P) > 2 else np.array(P)
        return tube(P, np.linspace(r0, r0 if r1 is None else r1, len(P)))


def box(at, half, r, rot=None):
    """A rounded box: half sizes, corner radius."""
    h = V(*half) - r

    def f(p):
        q = np.abs(into(p, at, rot)) - h
        return np.sqrt((np.maximum(q, 0) ** 2).sum(-1)) + np.minimum(q.max(-1), 0) - r
    return f


def disc(x, y, cx, cy, rx, ry, soft=.04):
    """1 inside an ellipse on a 2D plane, crisp edge."""
    return 1 - step(1 - soft, 1 + soft, np.hypot((x - cx) / rx, (y - cy) / ry))


# ---------------------------------------------------------------- Snack Gull
def gull():
    """Snack Gull: a round seagull chick that has just pinched a chip, winking, one wing on its hip."""
    P = Pet(view=2.6, middle=(0, .98, 0), yaw=-16)
    white, shade = "fbfbff", "a9b6dd"
    grey = "a9bbd2"
    B = Frame((0, .66, -.02), (8, 0, -4))
    H = Frame((.03, 1.36, .10), (0, 0, -9))
    P.add("body", B.ball((0, 0, 0), (.55, .52, .54)), white, shade=shade)
    P.add("body", H.ball((0, 0, 0), (.62, .56, .56)), white, k=.16, shade=shade)
    # cheek fluff and a cheeky quiff
    for s in (1, -1):
        P.add("body", H.tube([(s * .50, -.14, .08), (s * .63, -.20, .08), (s * .71, -.16, .08)], .11, .015), white, k=.05, shade=shade)
    P.add("body", H.tube([(.0, .50, .08), (.02, .70, .10), (.14, .78, .12), (.25, .73, .12)], .10, .02), white, k=.05, shade=shade)
    P.add("body", H.tube([(-.08, .50, .06), (-.16, .66, .06), (-.13, .74, .08)], .075, .018), white, k=.05, shade=shade)

    # tail: one smooth fan flicked up behind, its black end scalloped, showing on the left
    fan = [(.06, -.09), (-.30, -.06), (-.53, .02), (-.64, .12), (-.62, .21), (-.69, .29), (-.62, .39), (-.50, .41), (-.26, .29), (.06, .15)]
    TR = turn(0, -24, -4)
    root = V(-.34, .41, -.24)

    def fan_paint(p, n):
        q = (p - root) @ TR
        u = -q[..., 0] - .035 * np.abs(np.sin(q[..., 1] * 17))
        return mix(rgb(white), rgb("2e3044"), step(.36, .38, u))
    P.add("tail", slab(fan, .085, root, TR, round_=.08), fan_paint, gloss=.25, shade="66708f")

    # wings: flat teardrops, round at the shoulder, pointed black tips. One flaps out, one is cocked on the hip.
    def wing(group, pts, radii, flat, rot):
        a, end = V(*pts[0]), V(*pts[-1])
        R = turn(*rot)
        path = bend(pts, 64)
        line = tube((path - a) @ R * V(1, 1, 1 / flat), np.interp(np.linspace(0, 1, 64), [0, .3, .65, 1], radii))

        def shape(p):
            return line((p - a) @ R * V(1, 1, 1 / flat)) * flat

        def paint(p, n):
            d = end - a
            t = ((p - a) @ d) / (d @ d)
            q = (p - a) @ R
            t = t + .03 * np.abs(np.sin((q[..., 0] + q[..., 1]) * 16))
            c = mix(rgb(grey), rgb("fbfbff"), step(.61, .625, t) * step(.70, .685, t))
            return mix(c, rgb("2e3044"), step(.695, .71, t))
        P.add(group, shape, paint, gloss=.3, shade="66708f")

    wing("wingL", [(-.40, .90, .06), (-.66, .92, .12), (-.86, 1.08, .12), (-.96, 1.34, .10)], [.12, .23, .17, .02], .48, (0, -10, 0))
    wing("wingR", [(.42, .98, .08), (.68, .80, .16), (.72, .58, .24), (.66, .36, .30)], [.12, .21, .14, .02], .52, (0, 35, 0))

    # legs and webbed feet
    web = [(0, -.10), (.19, .14), (.10, .12), (.07, .22), (0, .15), (-.07, .22), (-.10, .12), (-.19, .14)]
    for s, x, z, a in ((-1, -.24, .18, -14), (1, .28, .24, 18)):
        P.add(f"foot{s}", tube(np.array([(x, .30, z - .12), (x, .07, z - .06)], F), .065), "ff9a2e", gloss=.4, shade="d0561c")
        P.add(f"foot{s}", slab(web, .05, (x, .065, z), turn(x=90, y=a), round_=.045), "ff9a2e", k=.05, gloss=.45, shade="d0561c")

    # the chip, crosswise in the beak
    R = H.R @ turn(0, -8, 17)
    mid = H(.07, -.235, .70)
    chip = box(mid + R @ V(.09, 0, 0), (.46, .075, .075), .035, R)

    def fry(p, n):
        q = (p - mid) @ R
        c = mix(rgb("ffd23f"), rgb("ffe884"), step(.01, .04, q[..., 1]))
        return mix(c, rgb("e8942a"), np.maximum(step(.45, .50, q[..., 0]), step(-.29, -.33, q[..., 0])))
    P.add("fry", chip, fry, gloss=.3, glow=.12, shade="d98a1c")
    # beak: top and bottom close round the chip
    orange = lambda p, n: mix(rgb("ffa630"), rgb("ffc04a"), step(.3, .9, n[..., 1]))
    P.add("beak", H.ball((0, -.12, .57), (.21, .105, .17), (8, 0, 0)), orange, gloss=.6, shade="d0561c")
    P.add("beak", H.tube([(0, -.10, .62), (0, -.125, .76), (0, -.165, .90)], .115, .022), orange, k=.05, gloss=.6, shade="d0561c")
    P.add("jaw", H.tube([(0, -.32, .50), (0, -.34, .66), (0, -.335, .77)], .10, .03), "f5861f", gloss=.5, shade="b84a18")
    P.face("body", H.C, H.R, gap=.29, eye=.135, mouth="none", lids="wink", blush_at=(.43, -.19), blush_r=.11)
    return P


# ---------------------------------------------------------------- Clam Otter
def otter():
    """Clam Otter: sitting back, hugging its favourite scallop, eyes shut with joy."""
    P = Pet(view=2.6, middle=(0, .98, 0), yaw=-16)
    brown, dark, cream = "a5633a", "7a4226", "ffe9c2"
    sh, csh = "6e2f22", "e0a06a"
    B = Frame((0, .62, -.04), (-6, 0, 0))
    H = Frame((-.03, 1.38, .08), (-3, 0, 10))

    def belly(p, n):
        q = B.local(p)
        m = disc(q[..., 0], q[..., 1], 0, -.02, .37, .50) * step(.05, .2, q[..., 2])
        return mix(rgb(brown), rgb(cream), m)
    P.add("body", B.ball((0, -.05, 0), (.55, .52, .50)), belly, shade=sh)
    P.add("body", B.ball((0, .30, .02), (.43, .42, .40)), belly, k=.16, shade=sh)

    def fur(p, n):
        q = H.local(p)
        x, y, z = q[..., 0], q[..., 1], q[..., 2]
        m = np.maximum.reduce([disc(x, y, .23, .0, .31, .33), disc(x, y, -.23, .0, .31, .33), disc(x, y, 0, -.24, .52, .30)])
        c = mix(rgb(brown), rgb(cream), m * step(.05, .18, z))
        return c
    P.add("head", H.ball((0, 0, 0), (.66, .53, .54)), fur, shade=sh)
    for s in (1, -1):
        # round ears and a tuft at each cheek
        P.add("head", H.ball((s * .53, .34, -.02), (.17, .17, .11), (0, 0, -s * 30)), lambda p, n, s=s: mix(rgb(brown), rgb("e89a86"), disc(H.local(p)[..., 0], H.local(p)[..., 1], s * .555, .365, .09, .09, .08) * step(.02, .06, H.local(p)[..., 2])), k=.05, shade=sh)
        P.add("head", H.tube([(s * .52, -.18, .06), (s * .66, -.24, .06), (s * .76, -.21, .06)], .11, .015), fur, k=.05, shade=sh)
    P.add("head", H.tube([(0, .46, .08), (.03, .63, .10), (.15, .66, .12)], .085, .018), brown, k=.05, shade=sh)
    P.add("head", H.tube([(-.07, .46, .06), (-.14, .58, .06), (-.10, .65, .08)], .065, .016), brown, k=.05, shade=sh)
    # muzzle
    def whisk(p, n):
        q = H.local(p)
        x, y = np.abs(q[..., 0]), q[..., 1]
        m = 0
        for dx, dy in ((.15, -.19), (.20, -.23), (.14, -.26)):
            m = np.maximum(m, disc(x, y, dx, dy, .017, .017, .2))
        return mix(rgb("fff3da"), rgb("b07a52"), m)
    P.add("head", both_in(H, (.095, -.215, .46), (.16, .125, .13)), whisk, k=.05, shade=csh)
    P.add("nose", H.ball((0, -.125, .595), (.10, .066, .06)), "4a2320", gloss=.9, shade="2b1014")
    # thick tail sweeping out round the left side
    tail = bend([(-.15, .30, -.40), (-.62, .16, -.30), (-.92, .18, .06), (-.98, .36, .28), (-.86, .50, .34)], 48)
    P.add("tail", tube(tail, np.r_[np.linspace(.23, .20, 24), np.linspace(.199, .075, 24)]), dark, gloss=.3, shade="52221c")

    # hind feet
    for s in (1, -1):
        foot = Frame((s * .36, .12, .30), (0, s * 20, s * 8))

        def pad(p, n, foot=foot):
            q = foot.local(p)
            m = disc(q[..., 0], q[..., 1], 0, -.01, .085, .06, .08)
            for dx in (-.09, 0, .09):
                m = np.maximum(m, disc(q[..., 0], q[..., 1], dx, .075, .032, .03, .12))
            return mix(rgb(dark), rgb("f0b08a"), m * step(.05, .1, q[..., 2]))
        P.add("foot%d" % s, foot.ball((0, 0, 0), (.20, .135, .25)), pad, gloss=.3, shade="52221c")

    # the scallop
    hinge = V(.03, .38, .62)
    R = turn(-10, 0, -7)
    pts = [(-.16, -.06), (-.18, .07)]
    N, lobes = 40, 5
    for i in range(N + 1):
        t = i / N
        a = np.radians(158 - 136 * t)
        rad = .56 + .05 * abs(np.sin(t * lobes * np.pi))
        pts.append((rad * np.cos(a), .03 + rad * np.sin(a) * 1.02))
    pts += [(.18, .07), (.16, -.06)]

    def shell(p, n):
        q = (p - hinge) @ R
        x, y = q[..., 0], q[..., 1] + .03
        t = (158 - np.degrees(np.arctan2(y, x))) / 136 * lobes
        stripe = step(.46, .54, np.abs((t % 1) * 2 - 1))
        c = mix(rgb("2fc4b4"), rgb("fff0cf"), stripe)
        r = np.hypot(x, y)
        c = mix(c, rgb("8ff0de"), (1 - stripe) * step(.45, .51, r))
        return mix(c, rgb("1d9c98"), 1 - step(.12, .14, r))
    P.add("shell", slab(pts, .045, hinge, R, round_=.04, dome=.10), shell, gloss=.7, shade="237a86")

    # arms: from the shoulders, paws over the edges of the shell
    for s in (1, -1):
        arm = bend([(s * .34, .96, .04), (s * .58, .80, .30), (s * .55, .66, .60), (s * .36, .66, .76)], 16)
        P.add("arm%d" % s, tube(arm, np.linspace(.17, .12, 16)), brown, gloss=.25, shade=sh)
        P.add("arm%d" % s, ball((s * .35, .665, .765), (.135, .115, .10), turn(z=s * 20)), dark, k=.05, shade="52221c")

    P.face("head", H.C, H.R, gap=.27, eye=.125, mouth="open", mouth_at=-.30, mouth_w=.095, lids="happy", blush_at=(.45, -.14), blush_r=.11)
    return P


def both_in(frame, at, r):
    a = frame.ball(at, r)
    b = frame.ball((-at[0], at[1], at[2]), r)
    return lambda p: np.minimum(a(p), b(p))


# ---------------------------------------------------------------- Snorkel Cat
def cat():
    """Snorkel Cat: an orange kitten ready to dive, mask pushed up, one paw waving."""
    P = Pet(view=2.75, middle=(0, 1.03, 0), yaw=-12)
    orange, stripe, cream = "ff9d3a", "d9601c", "fff0d0"
    sh, csh = "c0461c", "e0a060"
    B = Frame((0, .55, -.06), (-5, 0, 0))
    H = Frame((.02, 1.29, .08), (0, 0, -7))

    def coat(p, n):
        q = B.local(p)
        x, y, z = q[..., 0], q[..., 1], q[..., 2]
        band = step(.55, .70, np.sin(y * 17 + np.abs(x) * 3)) * step(.22, .30, np.abs(x) + np.maximum(-z, 0))
        c = mix(rgb(orange), rgb(stripe), band)
        return mix(c, rgb(cream), disc(x, y, 0, .08, .25, .40) * step(.05, .2, z))
    P.add("body", B.ball((0, -.06, 0), (.45, .45, .42)), coat, shade=sh)
    P.add("body", B.ball((0, .24, .02), (.34, .36, .32)), coat, k=.14, shade=sh)

    def fur(p, n):
        q = H.local(p)
        x, y, z = q[..., 0], q[..., 1], q[..., 2]
        c = np.broadcast_to(rgb(orange), p.shape)
        ax = np.abs(x)
        side = np.zeros(x.shape, F)
        for y0 in (.02, -.18):
            w = .055 * step(.40, .66, ax)
            side = np.maximum(side, 1 - step(w - .008, w + .008, np.abs(y - y0 + (ax - .5) * .18)))
        c = mix(c, rgb(stripe), side * step(.40, .44, ax))
        brow = np.zeros(x.shape, F)
        for x0 in (-.17, 0, .17):
            w = .046 * step(.24, .42, y)
            brow = np.maximum(brow, 1 - step(w - .008, w + .008, np.abs(x - x0 * (1 + (y - .4) * .5))))
        c = mix(c, rgb(stripe), brow * step(.26, .30, y))
        return mix(c, rgb(cream), disc(x, y, 0, -.29, .34, .22) * step(.1, .25, z))
    P.add("head", H.ball((0, 0, 0), (.65, .55, .55)), fur, shade=sh)
    for s in (1, -1):
        P.add("head", H.tube([(s * .50, -.18, .06), (s * .66, -.24, .06), (s * .76, -.20, .06)], .12, .012), fur, k=.04, shade=sh)

        def ear(p, n, s=s):
            q = H.local(p)
            tri = [(s * .27, .50), (s * .53, .34), (s * .55, .68)]
            inside = np.ones(q.shape[:-1], F)
            mx, my = sum(a for a, _ in tri) / 3, sum(b for _, b in tri) / 3
            for i in range(3):
                (ax, ay), (bx, by) = tri[i], tri[(i + 1) % 3]
                nx, ny = by - ay, ax - bx
                L = np.hypot(nx, ny)
                if (mx - ax) * nx + (my - ay) * ny < 0:
                    nx, ny = -nx, -ny
                inside *= step(-.006, .010, ((q[..., 0] - ax) * nx + (q[..., 1] - ay) * ny) / L)
            return mix(rgb(orange), rgb("ff9aa4"), inside * step(.04, .08, q[..., 2]))
        outline = [(s * .14, .36), (s * .62, .08), (s * .66, .50), (s * .64, .84), (s * .56, .86), (s * .38, .70)]
        P.add("head", slab(outline, .085, H.C, H.R, round_=.06), ear, k=.05, shade=sh)
    P.add("head", both_in(H, (.09, -.235, .45), (.145, .11, .12)), cream, k=.05, shade=csh)
    P.add("nose", H.ball((0, -.155, .575), (.065, .045, .045)), "f4657a", gloss=.9, shade="b83a52")

    # diving mask pushed up on the forehead, its strap round the head
    M = H.R @ turn(x=-32)
    mc = H(0, .325, .475)
    mask = cut(box(mc, (.40, .19, .11), .11, M), ball(mc + M @ V(0, -.225, .06), (.095, .095, .22), M), .04)

    def glass(p, n):
        q = (p - mc) @ M
        x, y, z = q[..., 0], q[..., 1], q[..., 2]

        def rr(hx, hy, r):
            a, b = np.abs(x) - hx + r, np.abs(y) - hy + r
            return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - r
        d = np.maximum(rr(.325, .125, .085), .15 - np.hypot(x, y + .225))  # the lens, notched over the nose
        c = mix(rgb("52c6f6"), rgb("c4f2ff"), step(-.06, .09, y))
        streak = 1 - step(.028, .038, np.abs(x + .13 - y * .8))
        streak = np.maximum(streak, 1 - step(.010, .018, np.abs(x + .03 - y * .8)))
        c = mix(c, rgb("ffffff"), streak)
        front = step(.02, .05, z)
        out = mix(rgb("1f7fae"), rgb("123f66"), (1 - step(.018, .028, d)) * front)
        return mix(out, c, (1 - step(-.004, .006, d)) * front)
    P.add("mask", mask, glass, gloss=.85, glow=.1, shade="124a7a")
    S = H.R @ turn(x=-20)
    P.add("strap", meet(ring(H(0, .13, 0), .60, .055, S, flat=1.3), lambda p: np.maximum(-((p - mc) @ H.R)[..., 2] - .12, .385 - np.abs(((p - mc) @ H.R)[..., 0]))), "1f7fae", gloss=.5, shade="124a7a")

    # red snorkel, clipped to the strap, mouthpiece hanging by the cheek
    pipe = [(.47, -.25, .46), (.62, -.31, .36), (.73, -.16, .24), (.74, .18, .16), (.72, .55, .10), (.70, .82, .06)]
    P.add("snorkel", H.tube(pipe, .072, .072, 30), lambda p, n: mix(rgb("ff4d46"), rgb("fff4e6"), step(.60, .63, H.local(p)[..., 1]) * step(.73, .70, H.local(p)[..., 1])), gloss=.85, shade="a81e3a")
    P.add("snorkel", H.ball((.70, .85, .06), (.095, .06, .095)), "ffd23f", gloss=.8, shade="d98a1c")
    P.add("clip", H.ball((.69, .22, .17), (.075, .07, .11)), "1f7fae", gloss=.6, shade="124a7a")
    P.add("mouthpiece", H.ball((.45, -.245, .47), (.075, .095, .085), (0, 0, -15)), "37405e", gloss=.5)

    # paws: one planted, one raised and waving
    pink = "ffa0aa"
    P.add("armR", tube(bend([(.20, .70, .20), (.27, .42, .34), (.17, .14, .40)], 20), np.linspace(.16, .115, 20)), orange, gloss=.25, shade=sh)
    P.add("armR", ball((.16, .11, .44), (.165, .115, .17), turn(y=-10)), cream, k=.05, shade=csh)
    P.add("armL", tube(bend([(-.26, .68, .16), (-.54, .64, .32), (-.68, .82, .42)], 12), np.linspace(.14, .13, 12)), orange, gloss=.25, shade=sh)
    wave = Frame((-.70, .87, .45), (0, 0, 18))

    def beans(p, n):
        q = wave.local(p)
        x, y = q[..., 0], q[..., 1]
        m = disc(x, y, 0, -.035, .075, .058, .08)
        for dx, dy in ((-.085, .055), (0, .095), (.085, .055)):
            m = np.maximum(m, disc(x, y, dx, dy, .033, .033, .12))
        return mix(rgb(cream), rgb(pink), m * step(.04, .08, q[..., 2]))
    P.add("armL", wave.ball((0, 0, 0), (.17, .175, .13)), beans, k=.04, shade=csh)
    for s in (1, -1):
        def toe(p, n, s=s):
            return mix(rgb(orange), rgb(cream), step(.45, .48, p[..., 2]))
        P.add("leg%d" % s, ball((s * .41, .17, .08), (.21, .19, .30), turn(y=s * 14)), orange, gloss=.25, shade=sh)
        P.add("leg%d" % s, ball((s * .47, .08, .33), (.15, .09, .13)), cream, k=.05, shade=csh)

    # tail: up and curled over, striped
    tail = bend([(.18, .30, -.40), (.66, .22, -.34), (.95, .46, -.22), (.93, .80, -.18), (.74, .91, -.14), (.66, .76, -.10)], 40)
    step_len = np.r_[0, np.cumsum(np.linalg.norm(np.diff(tail, axis=0), axis=1))]

    def rings(p, n):
        i = np.argmin(((p[:, None, :] - tail[None]) ** 2).sum(-1), axis=1)
        t = step_len[i] + ((p - tail[i]) * np.gradient(tail, axis=0)[i]).sum(-1) / np.linalg.norm(np.gradient(tail, axis=0)[i], axis=-1)
        c = mix(rgb(orange), rgb(stripe), step(.2, .5, np.sin(t * 22)))
        return mix(c, rgb(cream), step(step_len[-1] - .24, step_len[-1] - .20, t))
    P.add("tail", tube(tail, np.r_[np.linspace(.12, .14, 20), np.linspace(.14, .10, 20)]), rings, gloss=.25, shade=sh)

    P.face("head", H.C, H.R, gap=.28, eye=.14, mouth="cat", mouth_at=-.265, mouth_w=.085, blush_at=(.45, -.18), blush_r=.105)
    return P


BUILD = {"gull": gull, "otter": otter, "cat": cat}
