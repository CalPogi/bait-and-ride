"""The sculpted Epic fish: sharks, whales, the oarfish and the giant squid. Built with `Icon` (commons.py), `Free` and `stalk`
(uncommons.py) and `Arc` (rares.py)."""
from rares import *


# ---- sharks

def tiger_shark():
    f = Icon("tiger-shark", "1c2352", 11, 102, [(0, .60), (.25, .72), (.6, .86), (.85, .92), (1, .92)], 1.05, 3.6, ends=(.08, .15), spine=(.56, 14), glide=.5, blink=3.4, bob=.08,
             outline=[(84, 196), (108, 176), (155, 149), (205, 113), (260, 84), (310, 69), (370, 61), (420, 63), (466, 75), (490, 94), (494, 112), (486, 135), (473, 156), (457, 183), (428, 207), (390, 229), (330, 249), (270, 260), (215, 260), (170, 252), (125, 236), (98, 220)])
    edge = np.array([(70, 206), (100, 209), (150, 215), (200, 212), (245, 202), (285, 186), (318, 172), (344, 160), (358, 142), (384, 130), (412, 124), (424, 112), (446, 106), (470, 104), (520, 103)], float)
    stripes = [[(364, 74), (322, 92), (296, 124), (287, 160)], [(338, 72), (294, 98), (272, 132), (262, 174)], [(304, 80), (266, 106), (242, 144), (235, 190)], [(272, 90), (236, 122), (212, 160), (203, 202)], [(240, 104), (206, 138), (182, 172), (173, 208)],
               [(208, 122), (176, 154), (154, 182), (146, 211)], [(174, 146), (148, 170), (130, 190), (122, 210)], [(142, 164), (122, 180), (108, 194), (103, 206)]]

    def colour(q, v, p):
        t = np.interp(q[..., 0], *edge.T) - q[..., 1] + 2.5 * np.sin(q[..., 0] / 9) * step(330, 280, q[..., 0])
        c = fade(v, [(0, "a0a4c8"), (.55, "989dc2"), (.78, "8188b2"), (1, "727ba8")])
        c = mix(c, hexc("5f6ca4"), step(300, 400, q[..., 0]) * step(.55, .9, v) * .7)
        for s in stripes:
            c = mix(c, hexc("33427e"), stroke(q, s, [8, 7.5, 6, 1.5]))
        c = mix(c, hexc("33427e"), stroke(q, [(374, 82), (354, 92), (346, 108)], [2, 5, 1]))
        c = mix(c, hexc("a9b4da"), step(.955, .985, v) * step(480, 440, q[..., 0]) * .8)
        low = fade(v, [(0, "cfc8e6"), (.16, "e6dfee"), (.34, "f6efec"), (.6, "faf4ee")])
        c = mix(low, c, step(-1.3, 1.3, t))
        for i, x in enumerate((302, 322, 341)):  # gills
            c = mix(c, hexc("2f3b78"), stroke(q, [(x + 6, 144 - i * 4), (x, 160 - i * 3), (x + 6, 178 - i * 3), (x + 20, 196 - i * 5)], [.6, 2.6, 2.6, .6]))
        return mix(c, hexc("232a5e"), ovals(q, [(445, 108, 5.5, 6)]))
    m = f.jaw([(416, 131, 1), (434, 133), (460, 130), (540, 124, 1), (540, 158, 1), (466, 161), (446, 165), (430, 154)], .52, small=.86, smile=.10, meet=.75, depth=.22, lick=(.36, .36))
    m.steep, m.half_way = .85, (.3, .5, .7, .85)
    f.body(colour, m, extra=lambda w: lambda p: blend(w(p), ball(p, (f.x1 - .20, 0, f.T.one(478, 112)[1]), (.19, .34, .20)), .12), shine=[(262, 92, 6), (246, 99, 4)], lips="fbf5f0", lipw=.05, inside="8a1f30", tongue="ff6c50", tris=3000, rim_tris=1100)
    b, hi = ["46548e", "3f4d88", "4a5a98"], "8b9ad0"
    marks = lambda q: np.max([stroke(q, s, w) for s, w in (([(74, 134), (62, 142), (54, 156)], [1, 5, 1]), ([(88, 154), (70, 162), (62, 172)], [1, 5, 1]), ([(98, 184), (84, 190), (72, 194)], [1, 4, 1]))], 0)
    base = plain(f.ink, ["6d78a8", "7480b0", "7a86b6"], "b6c0e2")
    f.fin("tail", "Tail", lambda q, d, a: mix(base(q, d, a), hexc("33427e"), marks(q) * step(.05, .08, d)), "tail", points=46, thick=.24, sharp=100)
    f.fin("dorsal", "Fin", plain(f.ink, b, hi), points=34, thick=.26, deg=4)
    f.fin("second dorsal", "FinB", plain(f.ink, ["5c689c", "66729f"], hi), points=18, thick=.14, small=True, count=1, deg=4)
    f.fin("anal fin", "FinC", plain(f.ink, ["ece6f0", "dcd6ea"], "ffffff"), "down", points=18, thick=.14, small=True, count=1, deg=4)
    f.fin("near pectoral", "Side", plain(f.ink, ["47548c", "5a669a", "8a90bc"], "aab4da", "efe8f0"), "side", points=38, thick=.24, deg=10, side=(.88, -.46, .02), tilt=-.42, root=[(252, 214), (318, 204)])
    f.eyes()
    return f.done()


def thresher_shark():
    f = Icon("thresher-shark", "14265e", 4, 100, [(0, .62), (.25, .72), (.6, .84), (.85, .88), (1, .90)], 1.0, 3.8, ends=(.06, .15), spine=(.56, 13), glide=.5, blink=3.2, bob=.08,
             outline=[(100, 246), (122, 250), (145, 251), (180, 242), (220, 216), (270, 196), (330, 183), (390, 181), (440, 189), (478, 204), (490, 218), (482, 235), (470, 253), (450, 274), (415, 296), (370, 314), (310, 327), (250, 326), (190, 313), (140, 292), (110, 274)])
    edge = np.array([(80, 262), (120, 268), (160, 281), (200, 285), (250, 282), (300, 274), (345, 262), (372, 246), (400, 240), (418, 232), (440, 224), (465, 219), (520, 216)], float)
    bars = [[(x + 26, y - 34), (x + 6, y - 14), (x - 4, y + 14)] for x, y in ((206, 246), (232, 236), (260, 228), (288, 222), (316, 216))]

    def colour(q, v, p):
        t = np.interp(q[..., 0], *edge.T) - q[..., 1]
        c = fade(v, [(.2, "2a62b8"), (.5, "2f6cc4"), (.72, "3f82d4"), (.9, "4f94e0"), (1, "7cbcf4")])
        for s in bars:
            c = mix(c, hexc("6cabec"), stroke(q, s, [5, 4, 1], 2) * .75)
        c = mix(c, hexc("5c9ce4"), region(q, [(330, 184), (400, 180), (500, 205), (500, 225), (440, 226), (400, 235), (360, 235), (335, 215)], 9) * .6)
        low = fade(v, [(0, "cfd4f0"), (.18, "e8e6f4"), (.36, "f6f1f0"), (.6, "faf5f0")])
        c = mix(low, c, step(-1.3, 1.3, t))
        for i, x in enumerate((305, 322, 340)):
            c = mix(c, hexc("1c3c86"), stroke(q, [(x + 6, 234 - i * 2), (x, 250 - i * 2), (x + 6, 268 - i * 2), (x + 20, 284 - i * 4)], [.6, 2.4, 2.4, .6]))
        return mix(c, hexc("17285e"), ovals(q, [(441, 220, 4.5, 5)]))
    m = f.jaw([(419, 236, 1), (436, 238), (458, 237), (540, 232, 1), (540, 258, 1), (462, 258), (446, 263), (431, 253)], .50, small=.86, smile=.08, meet=.75, depth=.20, lick=(.36, .36))
    m.steep, m.half_way = .85, (.3, .5, .7, .85)
    f.body(colour, m, extra=lambda w: lambda p: blend(w(p), ball(p, (f.x1 - .20, 0, f.T.one(474, 219)[1]), (.19, .34, .20)), .12), shine=[(350, 196, 9), (366, 194, 9), (336, 208, 4)], lips="fbf5f0", lipw=.05, inside="8a1f30", tongue="ff6c50", tris=2800, rim_tris=1100)
    # the long tail blade: on the icon it curls right over the back; it swims with that curl opened out, trailing up and back
    s, rig = f.s, f.s.rig
    mid = [(494, 38), (430, 27), (360, 25), (290, 30), (215, 42), (150, 62), (96, 92), (58, 134), (44, 180), (60, 224), (100, 260), (150, 280)]
    A = ArcTrace(mid, 100, .24)
    off = np.array(f.T([mid[-1]])[0][:2])
    g = f.T.a
    turn = lambda P: np.stack([P[:, 0] * math.cos(g) + P[:, 1] * math.sin(g), P[:, 1] * math.cos(g) - P[:, 0] * math.sin(g)], 1)
    P = turn(A.fish - A.fish[-1])[::-1] + off
    k = np.linspace(0, len(P) - 1, 12).round().astype(int)
    n = 10
    # one piece: the long upper blade and the short lower lobe grow out of the same root
    C, R = smooth_tube([(x, 0, z) for x, z in P[k]], [.20, .25, .26, .25, .235, .215, .185, .16, .14, .12, .10, .07], 40)
    C, t = C[:, [0, 2]], np.gradient(C[:, [0, 2]], axis=0)
    N = np.stack([t[:, 1], -t[:, 0]], 1) / np.linalg.norm(t, axis=1, keepdims=True)
    N *= np.sign(N[20, 1])  # up
    hi, lo = C + N * R[:, None], C - N * R[:, None]
    J = C[0]
    lobe = [J + w for w in np.array([(-.66, -.02), (-.60, -.30), (-.62, -.70), (-.72, -1.14), (-.44, -.98), (-.10, -.62), (.12, -.30)])]
    S = [*hi[::4], C[-1] + (C[-1] - C[-2]) * 1.6, *lo[-1:4:-4], *lobe]
    g = math.atan2(*(C[-1] - J)[::-1])  # laid level on the sheet, to use its whole width
    U_, V_ = np.array((math.cos(g), math.sin(g))), np.array((-math.sin(g), math.cos(g)))
    level = lambda w: np.stack([(w - J) @ U_, (w - J) @ V_], -1)
    S = [(*w, 1) if i == len(S) - 4 else tuple(w) for i, w in enumerate(level(np.array(S)))]
    base = plain(f.ink, ["2f6cc4", "2a62b8", "2f6cc4", "2458ae"], "7cbcf4")

    def paint(q, d, a):
        w = J + q[..., :1] * U_ + q[..., 1:] * V_
        return base(q, d + .3 * step(.06, .02, f.whole(np.stack([w[..., 0], 0 * w[..., 0], w[..., 1]], -1))), a)

    def stay(q, a):  # the lower lobe keeps to the root when the blade curls
        return a + (np.minimum(a, .018) - a) * step(.22, .60, q[:, 1] - np.interp(q[:, 0], *level(C).T))
    f.free.remove(FIN[0]), f.free.remove(FIN[1])
    s.fin("Tail", (0, 768, 512, 256), S, paint, (J[0], 0, J[1]), u=(U_[0], 0, U_[1]), v=(V_[0], 0, V_[1]), root=(0, 0), thick=.26, points=110, band=.04, count=n, tip=tuple(level(C[-1:])[0]), along=level(C), pull=stay,
          swing=lambda e: lambda i: [ripple(n, 40, .40, 2.2, 1.0, Z)(i), ripple(n, 9, .40, 1.0, .9, Y)(i)])
    way = (A.way - A.new)[::-1]
    at = [float(way[round(i / n * (len(way) - 1))]) for i in range(n + 1)]
    for b in rig.bones:
        if b["name"].startswith("Tail"):
            i = int(b["name"][4:]) - 1
            b["still"] = [0, -math.degrees(at[i + 1] - at[i]), 0]
    Q = np.array([w[:2] for part in f.parts.values() for w in f.T(part["polygon"])])
    rig.extra = {"pose": [[float(Q[:, 0].min()), -.8, float(Q[:, 1].min())], [float(Q[:, 0].max()), .8, float(Q[:, 1].max())]]}  # the room it takes when curled
    f.fin("dorsal", "Fin", plain(f.ink, ["2f66bc", "2a5cb0", "2f68c0"], "7cb4f0"), points=32, thick=.24, deg=4)
    f.fin("second dorsal", "FinB", plain(f.ink, ["2f66bc", "3a74c8"], "7cb4f0"), points=18, thick=.14, small=True, count=1, deg=4)
    f.fin("anal fin", "FinC", plain(f.ink, ["f0ebf4", "dcdaf0"], "ffffff"), "down", points=18, thick=.14, small=True, count=1, deg=4)
    f.fin("near pectoral", "Side", plain(f.ink, ["2f66bc", "4a88d4", "92bcec"], "b4d8fa", "eef0fa"), "side", points=38, thick=.24, deg=10, side=(.88, -.46, .02), tilt=-.42, root=[(265, 300), (326, 296)])
    f.eyes()
    return f.done()


def on_skin(whole, x, deg, z0=0.0):
    """The place on a body round from its top by so many degrees, at x."""
    g, far = math.radians(deg), np.linspace(0, 3, 1200)
    P = np.stack([0 * far + x, far * math.sin(g), z0 + far * math.cos(g)], -1)
    return P[np.nonzero(whole(P) < 0)[0].max()]


def whale_shark():
    ink = "26133f"

    def whole(p):
        b = loft(p, -2.75, 1.62, [(-2.75, .17), (-2.0, .38), (-1.1, .74), (0, .94), (.8, .90), (1.62, .60)], [(-2.75, -.15), (-2.0, -.36), (-1.1, -.78), (0, -1.02), (.8, -1.02), (1.62, -.72)],
                 [(-2.75, .13), (-2.0, .42), (-1.1, 1.02), (0, 1.44), (.8, 1.54), (1.62, 1.26)], 2.15, (.06, .46))
        return b
    f = Free("whale-shark", ink, (300, 230), 104, whole, (-2.8, 1.62, 1.6, -1.1, 1.0), .75, 2.6, glide=.6, blink=3.5, bob=.10)
    s = f.s
    s.rig.spine([.0, -.85, -1.6, -2.25], [4, 8, 12, 15], .55, head=5, roll=4)
    ridges = (-2.05, -1.68, -1.30, -.92)

    def line_z(x, y):  # where the blue ends: low along the side, and over the smile in front
        side = -.30 + .10 * step(-1.4, -2.5, x) - .06 * np.sin(x * 2.2)
        side = side + .16 * step(.25, .75, x)
        return side + (.50 - .10 * np.cos(y * 3.6)) * step(.98, 1.36, x)
    rng, sp = np.random.default_rng(4), []
    for x, n in ((-2.40, 2), (-1.86, 3), (-1.49, 3), (-1.11, 4), (-.70, 4), (-.32, 5), (.04, 5), (.40, 5), (.76, 5), (1.10, 6)):
        for j in range(n):
            e = on_skin(whole, x + rng.uniform(-.10, .10), (j + rng.uniform(.1, .7)) * 100 / n)
            if e[2] > line_z(e[0], e[1]) + .14 and np.linalg.norm(e - (1.20, 1.16, -.02)) > .52:
                sp.append((*e, (.078 if x > -1.3 else .055) * rng.uniform(.75, 1.25)))

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        blue = fade(z, [(-.6, "3a4fa0"), (0, "3f57ac"), (.6, "435eb4"), (.95, "5f82d0")])
        for r in ridges:
            blue = mix(blue, hexc("86aaea"), (1 - step(.018, .04, np.abs(x - r - .06 * z))) * .85)
        for r in (-.55, -.16, .22):
            blue = mix(blue, hexc("2f4596"), (1 - step(.012, .04, np.abs(x - r + .12 * np.cos(z * 2.4)))) * step(-.45, -.2, z) * step(.95, .6, z) * .8)
        blue = mix(blue, hexc("eef0fc"), dots(a, sp, .012))
        cream = fade(z, [(-1.05, "c9bfe2"), (-.72, "e6dbe8"), (-.40, "faf0e6"), (.2, "fff6ea")])
        t = z - line_z(x, y)
        c = mix(cream, blue, step(-.015, .015, t))
        return mix(c, hexc("7fa4ea"), (1 - step(.02, .06, np.abs(t - .05))) * step(1.0, 1.3, x) * .6)
    m = f.grin(.0, 1.6, start=.55, deep=.24, reach=.35, meet=.5)
    m.steep, m.half_way = .8, (.3, .5, .7, .85)
    f.body(colour, m, cheek=(1.28, -.36, .20), shine=[], tongue="ff6a54", inside="7d1a22", step_=.04, tris=3800, rim_tris=1400, high=.2, ahead=.2)
    cols, hi = ["3a4fa2", "3f57ac", "465fb4"], "86a6e6"

    def spotty(places, rear=None):
        base = plain(ink, cols, hi, rear)
        return lambda q, d, a: mix(base(q, d, a), hexc("dfe6fb"), np.max([1 - step(r * .9, r * 1.1, np.hypot(q[..., 0] - x, q[..., 1] - z)) for x, z, r in places], 0) * step(.08, .11, d))
    s.fin("Tail", f.spot(), [(.26, .10), (-.08, .42), (-.44, .98), (-.86, 1.42), (-1.04, 1.36), (-.94, .80), (-.72, .28), (-.68, .02), (-.84, -.36), (-1.0, -.80), (-.86, -.88), (-.46, -.60), (-.05, -.24), (.26, -.12)],
          spotty([(-.26, .30, .06), (-.44, .62, .065), (-.66, .52, .05), (-.68, .90, .07), (-.84, 1.14, .055), (-.44, .10, .05), (-.40, -.24, .055), (-.62, -.40, .05), (-.76, -.62, .055)]), (-2.62, 0, .02), root=(.1, 0), thick=.24, points=54, count=2, tip=(-.95, .25), band=.07, swing=lambda e: lambda i: [(Z, 13, 1, 0, 2.7 + .6 * i)])
    s.fin("Fin", f.spot(), [(.55, -.16), (.30, .18), (-.05, .52), (-.40, .68), (-.58, .58), (-.56, .25), (-.50, -.16)], spotty([(-.30, .44, .075), (.02, .24, .065), (-.32, .10, .07)]), (-.55, 0, .86), root=(0, -.1), thick=.30, points=34, count=2, tip=(-.5, .6), band=.07, swing=lambda e: lambda i: [(X, 5, 1, 0, .8 + .8 * i)])
    s.fin("FinB", f.spot(True), [(.22, -.10), (.06, .16), (-.10, .24), (-.22, .16), (-.24, -.10)], plain(ink, cols, hi), (-1.62, 0, .52), root=(0, 0), thick=.16, points=20, count=1, tip=(-.1, .24), band=.07, swing=lambda e: lambda i: [(X, 5, 1, 0, 1.6)])
    s.fin("Belly", f.spot(True), [(.18, .08), (-.06, .10), (-.28, -.12), (-.40, -.42), (-.20, -.40), (.12, -.16)], plain(ink, cols, hi), (-1.55, .28, -.48), u=(1, 0, 0), v=(0, -.5, .85), root=(0, 0), thick=.14, points=22, both=True, count=1, swing=lambda e: lambda i: [((e, 0, 0), 8, 1, 0, 1.5)])
    s.fin("Side", f.spot(), [(.40, .06), (.05, .18), (-.38, .10), (-.80, -.30), (-1.16, -.86), (-1.26, -1.22), (-1.06, -1.32), (-.62, -1.10), (-.10, -.76), (.28, -.36), (.44, -.06)],
          spotty([(-.02, -.08, .07), (-.36, -.16, .065), (.10, -.36, .055), (-.24, -.46, .07), (-.62, -.44, .065), (-.52, -.78, .065), (-.86, -.76, .06), (-.90, -1.06, .055)]), (.15, 1.28, -.48), u=(.80, -.58, .06), v=(-.08, -.42, .90), root=(.05, 0), thick=.26, points=46, both=True, count=2, tip=(-1.15, -1.2), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), 11, 1, 0, .8 * i), (Y, 6, 1, 0, 1 + .8 * i)])
    f.eyes(at=(1.20, .02, .27), look=(.62, .78, .08), turn=.45, bulge=.36, rise=.02)
    return f.done()


def sawfish():
    ink = "46233a"

    def whole(p):
        body = loft(p, -2.1, 1.06, [(-2.1, .16), (-1.5, .32), (-.7, .56), (.1, .72), (.62, .68), (1.06, .50)], [(-2.1, -.13), (-1.5, -.28), (-.7, -.52), (.1, -.72), (.62, -.76), (1.06, -.62)],
                    [(-2.1, .14), (-1.5, .33), (-.7, .72), (.1, 1.0), (.62, .92), (1.06, .72)], 2.05, (.06, .20))
        chin = ball(p, (.78, 0, -.30), (.50, .74, .44))
        nose = rod(p * (1, .62, 1), np.array([(.55, 0, .22), (1.15, 0, .26), (1.60, 0, .30)]), np.array([.38, .25, .12]))
        return blend(blend(body, chin, .12), nose, .30)
    f = Free("sawfish", ink, (230, 215), 100, whole, (-2.15, 1.75, 1.05, -.8, .85), .95, 3.0, glide=.55, blink=3.1, bob=.10)
    s = f.s
    s.rig.spine([-.05, -.70, -1.25, -1.75], [4, 9, 13, 16], .55, head=5, roll=4)
    rng, sp = np.random.default_rng(11), []
    for _ in range(900):
        x, g = rng.uniform(-2.0, .55), rng.uniform(4, 82)
        e, r = on_skin(whole, x, g), rng.uniform(.035, .085) * (1 if x > -1.2 else .7)
        if all(np.linalg.norm(e - w[:3]) > (r + w[3]) * 1.35 + .02 for w in sp) and np.linalg.norm(e - (.70, .76, .2)) > .46:
            sp.append((*e, r, rng.random() < .4))
        if len(sp) > 52:
            break

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        top = fade(z, [(-.2, "b98a58"), (.1, "a97a50"), (.35, "9c6e4c"), (.58, "b08460")])
        top = mix(top, hexc("c89a66"), step(.6, 1.2, x) * .7)
        top = mix(top, hexc("7c5646"), dots(a, [w[:4] for w in sp if not w[4]], .012) * .9)
        top = mix(top, hexc("d8ac74"), dots(a, [(*w[:3], w[3] * .75) for w in sp if w[4]], .012) * .9)
        cream = fade(z, [(-.6, "e2c0a4"), (-.35, "f6e0bc"), (0, "fdf0d2")])
        edge = -.12 + .05 * np.sin(x * 3)
        edge = edge + .30 * step(.80, 1.05, x) + .02 * step(1.2, 1.6, x)
        c = mix(cream, top, step(-.015, .015, z - edge))
        return mix(c, hexc("fff2d8"), (1 - step(.02, .05, np.abs(z - edge - .03))) * step(.9, 1.2, x) * .8)
    m = f.grin(-.27, .74, start=.5, deep=.18, meet=.62)
    m.steep, m.half_way = .8, (.3, .5, .7, .85)
    f.body(colour, m, cheek=(.80, -.20, .18), shine=[], tongue="f8695a", inside="7d1f24", step_=.04, tris=3800, rim_tris=1500, high=.2, ahead=.2)
    # the saw: flat, with teeth on both edges. On its picture it is rolled over a little, to show them
    L = 2.0
    blade = lambda u, v: mix(fade(u, [(0, "c89a66"), (.4, "d8a870"), (1, "eab478")]), hexc("fdeccb"), (1 - step(.10, .2, np.abs(v - .5))) * .85)
    keep, s.rig.skin = s.rig.skin, lambda p: {"Body": 1.0}
    C, R = stalk(s, "Saw", [(1.10, 0, .26), (1.7, 0, .31), (2.25, 0, .37), (2.8, 0, .44), (1.25 + L, 0, .51)], [.27, .22, .20, .18, .15], f.spot(True), blade, lambda e: lambda i: [(Z, 3, 1, 0, 1 + .4 * i)], side=Z, n=2, rings=12, sides=10, flat=.34, rim=.035)
    bone = next(b for b in s.rig.bones if b["name"] == "Saw1")
    bone["still"] = [-48, -10, 0]
    tooth = f.spot(True)
    s.sheet.paint(0, tooth, lambda u, v: fade(u, [(0, "eab880"), (.35, "fbe6c0"), (1, "fff6e2")]))
    marks = np.linspace(.36, .97, 9)
    for i, a in enumerate(marks):
        c, r = np.array([np.interp(a * 12, range(13), C[:, k]) for k in range(3)]), np.interp(a * 12, range(13), R)
        h = .27 - .08 * a
        for e in (1, -1):
            spike(s, c + (0, e * (r - .03), 0), (.25, e, 0), .09, h, tooth, {"Saw1" if a < .5 else "Saw2": 1.0})
    s.rig.skin = keep
    cols, hi = ["9c6e56", "a87a5e", "b88a6c"], "e2bc94"
    cream = [(0, "e8c8a8"), (1, "f2d8b4")]
    s.fin("Tail", f.spot(), [(.26, .10), (.02, .40), (-.20, .92), (-.52, 1.46), (-.64, 1.44), (-.74, .80), (-.68, .24), (-.62, .0), (-.84, -.24), (-.92, -.42), (-.46, -.36), (-.05, -.22), (.26, -.10)],
          lambda q, d, a: mix(plain(ink, cols, hi)(q, d, a), hexc("7c5646"), stroke(q * 100, [(-46, 128), (-40, 80), (-24, 30)], [1, 4, 2]) * .5), (-1.98, 0, .02), root=(.1, 0), thick=.20, points=50, count=2, tip=(-.7, .3), band=.07, swing=lambda e: lambda i: [(Z, 14, 1, 0, 2.7 + .6 * i)])
    s.fin("Fin", f.spot(), [(.46, -.12), (.26, .22), (-.02, .60), (-.28, .84), (-.44, .80), (-.42, .40), (-.40, -.12)], lambda q, d, a: mix(plain(ink, cols, hi)(q, d, a), hexc("7c5646"), np.max([stroke(q * 100, w, [1, 3, 1]) for w in ([(-30, 66), (-22, 36), (-10, 8)], [(-8, 48), (2, 26), (14, 4)])], 0) * .6), (-.60, 0, .52), root=(0, -.1), thick=.24, points=34, count=2, tip=(-.35, .8), band=.07, swing=lambda e: lambda i: [(X, 5, 1, 0, .8 + .8 * i)])
    # wide front fins that lie nearly flat, as a ray's do
    wing = [(.52, .04), (.30, .16), (-.30, .16), (-.62, .02), (-.86, -.42), (-1.10, -.98), (-1.16, -1.34), (-1.0, -1.40), (-.60, -1.12), (-.02, -.72), (.40, -.34), (.56, -.10)]
    wp = [(rng.uniform(-.8, .3), rng.uniform(-.9, .0), rng.uniform(.035, .075), rng.random() < .35) for _ in range(26)]

    def pect(q, d, a):
        c = fade(a, [(0, "a97a50"), (.35, "b98a58"), (.7, "dca464"), (1, "f0c484")])
        for x, y, r, pale in wp:
            c = mix(c, hexc("dcae76" if pale else "845c48"), (1 - step(r * .9, r * 1.12, np.hypot(q[..., 0] - x, (q[..., 1] - y) * .85))) * .8)
        c = mix(c, hexc("fdeccb"), step(.15, .13, d) * step(.05, .07, d))
        return mix(c, hexc(ink), 1 - step(.042, .058, d))
    s.fin("Side", f.spot(), wing, pect, (.10, .78, -.26), u=(.94, -.32, .04), v=(-.16, -.76, .60), root=(0, 0), thick=.26, points=48, both=True, count=3, tip=(-1.05, -1.25), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), (9, 10, 10)[i], 1, 0, .7 * i), (Y, 4, 1, 0, 1 + .8 * i)])
    s.fin("Belly", f.spot(), [(.34, .06), (0, .14), (-.34, .04), (-.50, -.36), (-.66, -.84), (-.56, -.92), (-.26, -.68), (.10, -.34), (.36, -.06)], plain(ink, ["c49a78", "dcb48e", "eccaa2"], "fbe6c4"), (-.95, .38, -.32), u=(.98, -.18, 0), v=(-.05, -.72, .66), root=(0, 0), thick=.18, points=32, both=True, count=2, tip=(-.6, -.88), band=.07,
          swing=lambda e: lambda i: [((e, 0, 0), 9, 1, 0, 1.2 + .7 * i)])
    f.eyes(at=(.70, .20, .27), look=(.52, .84, .20), turn=.4, bulge=.36, rise=.05)
    return f.done()


def spike(s, at, way, r, h, box, w, rim=.028, sides=6):
    """A pointed tooth with a dark outline, held by the bones w."""
    a, e = np.array(at, float), np.array(way, float)
    e /= np.linalg.norm(e)
    side = np.cross(e, Z)
    side /= np.linalg.norm(side)
    up = np.cross(e, side)
    th = np.linspace(0, 2 * PI, sides + 1)
    for grow, ink in ((0, False), (rim, True)):
        P = np.stack([a + e * (h * u + 1.8 * grow * (u == 1)) + side * np.cos(th)[:, None] * (r * v + grow * (v > 0)) + up * np.sin(th)[:, None] * (r * .6 * v + grow * (v > 0)) for u, v in ((0, 1), (.6, .55), (1, 0))])
        P[:, -1] = P[:, 0]
        U = np.repeat(np.array([[.05], [.6], [.95]]), len(th), 1)
        s.rig.grid(P, U * 0 + .5 if ink else U, U * 0 + .5, 0, ink_box(1) if ink else box, flip=ink, weigh=lambda i, j, p: w)


# ---- whales

def whale(name, ink, body, beat, cruise, tail, extra=None, box=(-2.4, 1.6, 1.35, -1.2, 1.3), spine=(-.1, -.8, -1.4, -1.95), ends=(.06, .46), **move):
    """A whale with a face in front. It beats its tail up and down. body: (top, low, wide). tail: how many degrees its tail hangs down on its picture."""
    x0, x1 = body[0][0][0], body[0][-1][0]
    base = lambda p: loft(p, x0, x1, *body, 2.05, ends)
    f = Free(name, ink, (300, 200), 100, (lambda p: extra(p, base(p))) if extra else base, box, beat, cruise, **move)
    n = len(spine)
    f.s.rig.spine(list(spine), [9 * (.35 + .65 * i / (n - 1)) for i in range(n)], .42, head=5, roll=0, axis=Y)
    for b in f.s.rig.bones[1:]:
        b["still"] = [0, -tail / n, 0]
    f.end = x0
    return f


FLUKES = [(.26, .14), (-.08, .30), (-.40, .80), (-.80, 1.20), (-1.08, 1.24), (-1.18, 1.02), (-1.04, .54), (-.86, .16), (-.76, 0)]


def flukes(f, top, low=None, grow=1.0, still=None, z=.01, at=.32):
    """The flat tail. low: the paint of its under side, when that differs. still: degrees (roll, up) that it turns on its picture."""
    F = [(x * grow - .12, y * grow) for x, y in FLUKES]
    F += [(x, -y) for x, y in F[-2::-1]]
    f.s.fin("Tail", f.spot(), F, top, (f.end + at, 0, z), root=(0, 0), v=(0, 1, 0), thick=.32, points=50, count=2, tip=(-1.0 * grow, 0), band=.07, other=(f.spot(), low) if low else None,
            swing=lambda e: lambda i: [(Y, 14, 1, 0, 2.3 + .6 * i)])
    if still:
        next(b for b in f.s.rig.bones if b["name"] == "Tail1")["still"] = [still[0], still[1], 0]


PADDLE = [(.26, .06), (.02, .17), (-.26, .08), (-.50, -.34), (-.62, -.80), (-.50, -1.06), (-.24, -1.06), (.06, -.78), (.26, -.40), (.32, -.12)]


def paddles(f, paint, at, grow=1.0, u=(.80, -.58, .06), v=(-.06, -.48, .88), thick=.26):
    f.s.fin("Side", f.spot(), [(x * grow, y * grow) for x, y in PADDLE], paint, at, u=u, v=v, root=(.02, 0), thick=thick, points=36, both=True, count=2, tip=(-.5 * grow, -1.0 * grow), band=.07,
            swing=lambda e: lambda i: [((e, 0, 0), 12, 1, 0, .8 * i), (Y, 7, 1, 0, 1 + .8 * i)])


def orca():
    """Built like the dolphin: a long body and a short, blunt beak with the mouth along its side."""
    ink = "1c1430"
    body = ([(-3.0, .19), (-2.1, .42), (-1.1, .80), (-.1, 1.02), (.8, 1.00), (1.6, .62)], [(-3.0, -.13), (-2.1, -.34), (-1.1, -.70), (-.1, -.92), (.8, -.88), (1.6, -.52)], [(-3.0, .16), (-2.1, .40), (-1.1, .78), (-.1, 1.00), (.8, .98), (1.6, .68)])

    def head(p, d):
        d = blend(d, ball(p, (1.54, 0, .02), (.60, .66, .46)), .42)  # the beak
        return blend(d, ball(p, (1.38, 0, -.30), (.70, .68, .40)), .16)  # the lower jaw
    f = whale("orca", ink, body, 1.0, 4.0, 74, head, (-3.05, 2.35, 1.1, -1.0, 1.1), spine=(-.2, -1.1, -1.9, -2.55), glide=.6, blink=3.2, bob=.13)
    s = f.s
    edge = held([(-3.0, -.02), (-2.2, -.24), (-1.3, -.58), (-.4, -.74), (.4, -.64), (.9, -.36), (1.25, -.14), (2.6, -.24)])  # the top of the white belly
    lobe = [(-2.05, -.34), (-1.95, -.02), (-1.58, .14), (-1.18, .04), (-.88, -.18), (-.50, -.38), (-.20, -.70), (-.40, -.95), (-1.2, -.85), (-1.7, -.60), (-1.95, -.50)]

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        w = np.stack([x, z], -1) * 100
        dark = fade(z, [(-.8, "2b2c50"), (0, "2d2f55"), (.6, "353862"), (.95, "474b7c")])
        dark = mix(dark, hexc("7478b4"), np.max([1 - step(.88, 1.08, np.hypot((x - b) / r1, (z - g - k * (x - b)) / r2)) for b, g, r1, r2, k in ((.86, .80, .26, .075, -.25), (-1.05, .62, .28, .07, .4), (-1.60, .38, .13, .05, .4))], 0) * .8)
        cream = fade(z, [(-.95, "cdbfd8"), (-.65, "e8dbe4"), (-.35, "fbf0e6"), (.4, "fff5ea")])
        E = np.hypot((x - .42) / .46, (z - .40 - .14 * (x - .42)) / .22)  # the patch behind the eye
        k = np.maximum(1 - step(.965, 1.035, E), region(w, [(b * 100, g * 100) for b, g in lobe], 1.4))
        return mix(dark, cream, np.maximum(k, step(.015, -.015, z - edge(x))))
    m = Mouth(s, "side", [(1.24, -.13, 1), (1.42, -.13), (1.66, -.11), (2.8, -.05, 1), (2.8, -.34, 1), (1.84, -.38), (1.56, -.43), (1.38, -.31)], depth=.28, lip=.012, wide=.04, smile=.10, half=.6, gum=.08, meet=.80,
              seam=(-.09, -.05), tongue=((1.52, 0, -.38), (.24, .32, .08)), reach=.4)
    m.steep, m.half_way = .5, (.3, .5, .7, .85)
    f.body(colour, m, cheek=(.98, -.12, .17), shine=[], tongue="ff6f58", inside="7d1a22", lips="fff5ea", lipw=.05, step_=.045, tris=3600, rim_tris=1400, high=.2, ahead=.2)
    cols, hi = ["2d2f55", "31345c", "363a66"], "666aa6"
    navy = plain(ink, cols, hi)
    # white under the flukes, with a dark front edge
    white = lambda q, d, a: mix(mix(navy(q, d, a), hexc("fbf0e6"), step(-.02, .02, -q[..., 0] - .30 - .42 * np.abs(q[..., 1]))), hexc(ink), 1 - step(.040, .055, d))
    flukes(f, navy, white, 1.05, still=(0, -10))
    s.fin("Fin", f.spot(), [(.62, -.18), (.40, .22), (.05, .72), (-.36, 1.04), (-.62, 1.06), (-.66, .92), (-.46, .58), (-.38, .20), (-.40, -.18)], navy, (-.35, 0, .92), root=(0, -.1), thick=.30, points=36, count=2, tip=(-.5, 1.0), band=.07, swing=lambda e: lambda i: [(X, 4, 1, 0, .8 + .8 * i)])
    paddles(f, navy, (.42, .84, -.44), .95)
    f.eyes(at=(1.14, .20, .235), look=(.45, .88, .08), turn=.4, bulge=.32, rise=.0)
    s.rig.extra = {"pose": [[-2.4, -1.2, -2.7], [2.3, 1.2, 2.0]]}
    return f.done()


def narwhal():
    ink = "2a1a44"
    body = ([(-3.0, .19), (-2.2, .40), (-1.2, .76), (-.1, 1.02), (.75, 1.04), (1.42, .70)], [(-3.0, -.13), (-2.2, -.36), (-1.2, -.70), (-.1, -.94), (.75, -.95), (1.42, -.66)], [(-3.0, .16), (-2.2, .42), (-1.2, .78), (-.1, 1.02), (.75, 1.10), (1.42, .86)])
    f = whale("narwhal", ink, body, .95, 3.2, 72, lambda p, d: blend(d, ball(p, (1.10, 0, .62), (.40, .42, .40)), .14), box=(-3.05, 1.45, 1.2, -1.05, 1.25), spine=(-.2, -1.1, -1.8, -2.5), glide=.6, blink=3.0, bob=.14)
    s = f.s
    whole = f.whole
    rng, sp = np.random.default_rng(21), []
    for _ in range(900):
        x, g = rng.uniform(-2.6, .8), rng.uniform(5, 95)
        e, r = on_skin(whole, x, g), rng.uniform(.05, .13) * (1 if x > -1.6 else .7)
        if e[2] > -.42 and np.linalg.norm(e - (1.05, .85, 0)) > .62 and all(np.linalg.norm(e - w[:3]) > (r + w[3]) * 1.5 + .08 for w in sp):
            sp.append((*e, r))
        if len(sp) > 30:
            break

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        wave = .07 * np.sin(x * 5.2 + 1) + .035 * np.sin(x * 11 + y * 3)
        top = fade(z, [(-.2, "6a78cc"), (.2, "5a64c0"), (.7, "5d5cbc"), (1.0, "8068cc"), (1.2, "b088e4")])
        mid = fade(z, [(-.7, "b4c4ee"), (-.2, "9fb2e8"), (.2, "93a4e2")])
        cream = fade(z, [(-1.05, "f4dcd6"), (-.7, "fdeee2"), (-.3, "fff6e8")])
        face = step(.75, 1.2, x)
        hi = z - (.10 + wave * (1 - face) + face * (.24 + .05 * np.cos(y * 7)))
        lo = z - (-.52 + wave * .9 * (1 - face) + .22 * step(-1.4, -2.6, x) + face * (.42 + .07 * np.cos(y * 6)))
        c = mix(mid, top, np.where(face > .5, step(-.16, .20, hi), step(-.03, .03, hi)))
        c = mix(c, hexc("eadcf8"), dots(a, sp[::3] + sp[1::3], .012) * step(-.02, .06, hi) * .72)
        c = mix(c, hexc("5564b8"), dots(a, sp[2::3] + sp[1::3], .012) * step(.06, -.02, hi) * .85)
        c = mix(c, hexc("4c56ac"), dots(a, sp[2::3], .012) * step(-.02, .06, hi) * .7)
        return mix(cream, c, step(-.02 - .05 * face, .02 + .05 * face, lo))
    m = f.grin(.02, 1.0, start=.5, deep=.2, meet=.70)
    m.steep, m.half_way = .8, (.3, .5, .7, .85)
    f.body(colour, m, cheek=(1.08, -.20, .19), shine=[], tongue="ff6f58", inside="7d1a22", step_=.045, tris=3400, rim_tris=1300, high=.2, ahead=.2)
    # the tusk grows out of the brow: cream, with an orange line that winds round it
    horn = lambda u, v: mix(fade(v, [(0, "fff6da"), (.5, "ffe8b8"), (1, "f6c88c")]), hexc("f2a05c"), 1 - step(.07, .12, np.abs((u * 5.6 + .32 * v) % 1 - .5)))
    keep, s.rig.skin = s.rig.skin, lambda p: {"Body": 1.0}
    stalk(s, "Tusk", [(.95, 0, .52), (1.35, 0, .84), (1.80, 0, 1.18), (2.25, 0, 1.52), (2.62, 0, 1.80)], [.31, .27, .205, .135, .05], f.spot(), horn, lambda e: lambda i: [], n=1, rings=14, sides=16, cap=1.3)
    s.rig.skin = keep
    cols, hi = ["7f58c0", "a878dc", "c8a4ec", "d8c0f4"], "ecd8fc"
    pale = [(-.42, .34, .07), (-.62, .66, .09), (-.84, .84, .08), (-.80, .46, .07)]
    base = plain(ink, cols, hi)
    flukes(f, lambda q, d, a: mix(base(q, d, a), hexc("f6eafc"), np.max([1 - step(r * .9, r * 1.1, np.hypot(q[..., 0] - x, (np.abs(q[..., 1]) - y) * .8)) for x, y, r in pale], 0) * step(.07, .1, d) * .85), None, 1.0, still=(-40, 6))
    side = plain(ink, ["8a9ce0", "a4b8ec", "c8d6f6"], "eef4ff")
    paddles(f, lambda q, d, a: mix(side(q, d, a), hexc("6272c4"), np.max([1 - step(r * .9, r * 1.1, np.hypot(q[..., 0] - x, q[..., 1] - y)) for x, y, r in ((-.10, -.34, .10), (-.34, -.56, .06))], 0) * .8), (.30, .92, -.40), .98)
    f.eyes(at=(1.02, .13, .28), look=(.72, .68, .08), turn=.45, bulge=.34, rise=-.10)
    s.rig.extra = {"pose": [[-2.4, -1.2, -2.7], [2.7, 1.2, 1.9]]}
    return f.done()


def beluga():
    ink = "35193f"
    body = ([(-3.3, .20), (-2.4, .40), (-1.3, .68), (-.2, .90), (.8, .98), (1.45, .70)], [(-3.3, -.14), (-2.4, -.40), (-1.3, -.78), (-.2, -.98), (.8, -.90), (1.45, -.52)], [(-3.3, .17), (-2.4, .42), (-1.3, .78), (-.2, .99), (.8, .96), (1.45, .74)])

    def head(p, d):
        d = blend(d, ball(p, (.98, 0, .62), (.86, .90, .84)), .16)  # the dome
        d = blend(d, ball(p, (1.56, 0, .16), (.50, .62, .28)), .20)  # the lip pad
        return blend(d, ball(p, (1.18, 0, -.36), (.78, .84, .56)), .16)  # the lower jaw
    f = whale("beluga", ink, body, .9, 2.8, -84, head, (-3.35, 2.12, 1.1, -1.1, 1.46), spine=(-.3, -1.3, -2.1, -2.8), glide=.6, blink=3.3, bob=.14)
    s = f.s

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        c = fade(z, [(-1.1, "8f9cdc"), (-.80, "aab4ea"), (-.55, "cfcfee"), (-.25, "f2e2dc"), (.2, "fbe9d8"), (1.4, "fdeee0")])
        under_ = (1 - step(.0, .16, np.abs(z - .42 + .10 * y) )) * step(1.42, 1.62, x)  # a soft shade where the dome meets the lip pad
        c = mix(c, hexc("cdc8ec"), under_ * .75)
        c = mix(c, hexc("c8c6ee"), step(-1.6, -3.0, x) * step(.25, -.1, z) * .7)
        lit = np.max([1 - step(.86, 1.08, np.hypot((x - b) / r1, (z - g - k * (x - b)) / r2)) for b, g, r1, r2, k in ((.72, 1.12, .30, .10, .35), (.26, .86, .08, .10, 0), (-1.25, .22, .28, .10, -.2), (-.70, .24, .13, .08, .2), (-1.80, .18, .08, .10, 0))], 0)
        return mix(c, hexc("ffffff"), lit * .9)
    m = Mouth(s, "side", [(1.10, -.08, 1), (1.32, -.07), (1.62, -.03), (2.5, .04, 1), (2.5, -.30, 1), (1.78, -.36), (1.48, -.42), (1.26, -.28)], depth=.30, lip=.012, wide=.04, smile=.12, half=.75, gum=.08, meet=.80,
              seam=(-.13, -.10), tongue=((1.46, 0, -.36), (.24, .34, .09)), reach=.4)
    m.steep, m.half_way = .5, (.3, .5, .7, .85)
    f.body(colour, m, cheek=(.76, -.14, .18), shine=[], tongue="ff8468", inside="7d1a26", lips="fff4ea", lipw=.05, step_=.045, tris=3800, rim_tris=1500, high=.2, ahead=.2)
    cols, hi = ["f6e6da", "f0e0e2", "c8caf0"], "ffffff"
    flukes(f, plain(ink, ["f9e8da", "f2e2e0", "dcd6ee"], hi), plain(ink, ["dcd8f0", "c6caf0", "b4bcea"], "e8e8fa"), 1.0, still=(38, 0))
    paddles(f, plain(ink, cols, hi, "c0c6ee"), (.10, .86, -.46), 1.08)
    f.eyes(at=(.84, .26, .235), look=(.42, .90, .08), turn=.4, bulge=.30, rise=.0)
    s.rig.extra = {"pose": [[-2.7, -1.2, -1.3], [2.2, 1.2, 2.6]]}
    return f.done()


# ---- the oarfish and the giant squid

def eel_spine(rig, coil, C2, C, R, K, N, marks, reach=42, lift=14, waves=.46):
    """N bones down a long fish that is modelled straight along C and lies on its picture as in coil, both cut into K pieces. It swims
    as the eel does, with a wave that grows towards the tail. reach, lift: how many degrees it turns sideways and up. waves: how long
    one wave is against the fish. Gives the fish's length, the bones that pull each place along it, and those places."""
    long = np.linalg.norm(np.diff(C2, axis=0), axis=1).sum()
    at = lambda a: np.array([np.interp(a * K, range(K + 1), C[:, k]) for k in range(3)])
    mids = np.r_[marks[0] - .06, (marks[:-1] + marks[1:]) / 2, .985]
    k = 2 * PI / (long * waves)
    turn = lambda far, more: [far * (.24 + .76 * a ** .6) * np.exp(-1j * (k * a * long - PI / 2 + more)) for a in mids]
    H, W = turn(reach, 0), turn(lift, 1.3)
    way = lambda a: math.atan2(*(coil[min(K, round(a * K) + 1)] - coil[max(0, round(a * K) - 1)])[::-1])
    bends = np.degrees(np.angle(np.exp(1j * np.diff([way(a) for a in mids]))))
    bends = np.convolve(np.r_[0, bends, 0], (.2, .6, .2), "same")[1:-1]
    part = lambda q, ax: (ax, float(abs(q)), 1, 0, float(-np.angle(q)))
    names = ["Body"]
    rig.bones[0]["pivot"] = at(marks[0]).tolist()
    rig.bones[0]["swing"] = [[[float(v) for v in ax], *map(float, rest), 0.0] for ax, *rest in (part(H[0], Z), part(W[0], Y), (X, 4, 1, 0, .8))]
    rig.bones[0]["slide"].append([[0, 1, 0], math.radians(abs(H[0])) / k, 1, 0, k * marks[0] * long])
    for i, a in enumerate(marks):
        names.append(rig.bone(f"Spine{i + 1}", names[-1], at(a), [part(H[i + 1] - H[i], Z), part(W[i + 1] - W[i], Y)], bend=float((marks[1] - marks[0]) * long), still=[0, -float(bends[i]), 0]))

    def share(a):
        u = float(np.interp(a, mids, range(N + 1)))
        i = min(int(u), N - 1)
        q = float(step(0, 1, u - i))
        return {names[i]: 1 - q, names[i + 1]: q}
    rig.skin = lambda q: share(float(along(np.array(q, float)[None], C, R)[1][0]))
    return long, share, at


def oarfish():
    ink, M = "33245e", 508  # its icon looks the other way
    icon = [(M - x, z) for x, z in ((70, 186), (105, 178), (150, 172), (205, 172), (262, 186), (308, 222), (320, 278), (286, 326), (220, 344), (150, 352), (94, 384), (88, 436), (134, 474), (210, 478), (300, 460), (390, 434), (462, 396), (484, 340), (456, 290), (400, 264))]
    px = 84
    thick = [.32, .45, .53, .54, .52, .50, .47, .45, .43, .42, .41, .40, .40, .39, .37, .34, .30, .26, .20, .10]
    far = np.linalg.norm(np.diff(np.array(icon, float), axis=0), axis=1).sum()
    T = Trace(icon[0][0] - far / 2, 182, px)
    s = Sculpt(.42, 2.4, ink, glide=.2, mouth=(.74, .3, 1.3), bob=.08, blink=3.7)
    rig, K = s.rig, 72
    coil, _ = smooth_tube(T(icon), thick, K)
    head_ = np.linalg.norm(np.diff(np.array(icon[:4], float), axis=0), axis=1).sum()
    C2, R = smooth_tube(T(icon[:4] + [(icon[3][0] - (far - head_) * k / 11, 172 + 12 * math.sin(k / 11 * PI)) for k in range(1, 12)]), np.interp(np.linspace(0, 19, 15), range(20), thick), K)
    C = np.insert(C2, 1, 0, 1)
    long, share, at = eel_spine(rig, coil, C2, C, R, K, 22, np.linspace(.14, .96, 22))
    flat = 1.75  # a ribbon: far taller than it is thick
    spot = lambda x, z: (T.one(M - x, z)[0], 0, T.one(M - x, z)[1])
    head = lambda p: blend(ball(p, spot(126, 176), (.82, .46, .56)), ball(p, spot(72, 188), (.38, .31, .31)), .34)

    def whole(p):
        q = p * (1, flat, 1)
        d = rod(q, C, R)
        return blend(d / (1 + .75 * np.clip(np.abs(q[..., 1]) / (np.abs(q[..., 2]) + np.abs(q[..., 1]) + .05), 0, 1)), head(p), .16)
    m = Mouth(s, "side", T([(M - x, z, *c) for x, z, *c in ((92, 187, 1), (80, 191), (66, 187), (20, 179, 1), (20, 204, 1), (62, 207), (74, 207), (84, 199))]), depth=.24, lip=.015, wide=.05, smile=.06, half=.36, meet=.7, seam=(-.07, -.06), gum=.06,
              tongue=((spot(66, 210)[0], 0, spot(66, 208)[2]), (.20, .16, .07)), reach=.3)
    m.steep, m.half_way = .7, (.3, .5, .7, .85)
    rng = np.random.default_rng(5)
    bars = [(a, rng.uniform(-.006, .006), rng.uniform(.0032, .0052)) for a in np.arange(.155, .97, .030)]
    pale = [(rng.uniform(.13, .96), rng.uniform(-.75, .05), rng.uniform(.10, .26), rng.uniform(.06, .13)) for _ in range(46)]

    def paint(p, n):
        e, a = along(p * (1, flat, 1), C, R)
        i = a * K
        zc, r_ = np.interp(i, range(K + 1), C[:, 2]), np.interp(i, range(K + 1), R)
        v = (zc - p[..., 2]) / (r_ + 1e-6)  # -1 back .. 1 belly
        c = fade(v, [(-1, "7fa6dc"), (-.55, "a4c4ee"), (-.1, "bdd6f6"), (.25, "d2e0f8"), (.32, "e4e4f8"), (.7, "ece8f8"), (1, "c9bfe8")])
        for b, g, h, w in pale:
            d = np.hypot((a - b) * long / h, (v - g) / w * .5)
            c = mix(c, hexc("eef6ff"), (1 - step(.7, 1.2, d)) * .55)
        for b, tilt, w in bars:
            d = np.abs(a - b - tilt * v - .0015 * np.sin(v * 5 + b * 90))
            gap = step(.25, .45, np.abs(np.sin(v * 3.1 + b * 40)))
            c = mix(c, hexc("6f93c8"), (1 - step(w * .7, w * 1.2, d)) * step(.62, .45, v) * (.35 + .65 * gap) * .9)
        hx, hz = spot(120, 176)[::2]
        face = 1 - step(-.02, .02, np.hypot((p[..., 0] - hx + .10) / 1.10, (p[..., 2] - hz) / .72) - .92)
        top = fade((p[..., 2] - hz) / .58, [(-1, "b8bfe6"), (-.6, "cdd9f4"), (.1, "c2daf6"), (.55, "a8c8f0"), (1, "8fb6e6")])
        c = mix(c, top, face)
        ring = np.abs(np.hypot((p[..., 0] - hx + .10) / 1.10, (p[..., 2] - hz) / .72) - .92)  # the edge of the gill cover
        c = mix(c, hexc("5577b0"), (1 - step(.02, .045, ring)) * step(hx, hx - .3, p[..., 0]) * step(.56, .46, np.abs(p[..., 2] - hz)))
        c = mix(c, hexc("f0f8ff"), dots(p, [(x, s.skin_y(x, z), z, r) for x, z, r in ((spot(92, 152)[0], spot(92, 152)[2], .07), (spot(150, 143)[0], spot(150, 143)[2], .08))], .015) * .85)
        x, _, z = spot(136, 199)
        c = blush(c, p, (x, s.skin_y(x, z), z), .19, "ff9a96")
        return m.paint(c, p, whole, ink, edge=.028, lips="d6e6fa", lipw=.05, inside="7a1a24", tongue="ff7a62")
    lo_, hi_ = coil.min(0) - .9, coil.max(0) + .9
    rig.extra = {"pose": [[float(lo_[0]), -.7, float(lo_[1]) - .3], [float(hi_[0]), .7, float(hi_[1]) + 1.3]]}  # the room it takes when coiled
    s.longest, s.rim_from = .55, C[7, 0]
    s.body(whole, (C[-1, 0] - .3, 0, -1.1), (C[0, 0] + .7, .75, 1.2), paint, m, step_=.05, tris=2400, rim=.045, rim_tris=1300, skin=rig.skin)
    s.longest = None
    P, th = [], np.linspace(0, 2 * PI, 13)
    for i in np.r_[5, np.arange(8, K + 1)]:
        P.append(C[i] + np.outer(np.cos(th), (0, 0, R[i] + .045)) + np.outer(np.sin(th), (0, R[i] / flat + .045, 0)))
    P += [P[-1] * .5 + C[-1] * .5 - (R[-1] * .8 + .03, 0, 0), np.repeat(C[-1:] - (R[-1] + .05, 0, 0), 13, 0)]
    P = np.stack(P)
    P[:, -1] = P[:, 0]
    rig.grid(P, P[..., 0] * 0 + .5, P[..., 0] * 0 + .5, 0, ink_box(1), flip=True)
    # one long red fin along the whole back, in soft scallops
    free = list(FIN)
    red, box, arm = ink_box(2), free.pop(), free.pop()
    x, y, w, h = arm
    arm, small = (x, y, w // 2, h), (x + w // 2, y, w // 2, h)
    s.sheet.paint(0, red, lambda u, v: np.broadcast_to(hexc("8e0f2c"), u.shape + (3,)))

    def ribbon(u, v):  # u along one scallop, v from the tip 0 to the root 1
        c = fade(v, [(0, "ff8a4c"), (.3, "ff6a40"), (.65, "ee3a38"), (1, "c81c38")])
        for g, a0, b0 in ((.5, .05, .95), (0, .0, 1), (1, .0, 1)):
            c = mix(c, hexc("b0122e"), (1 - step(.035, .075, np.abs(u - g - .10 * (v - .5)))) * step(a0, a0 + .08, v))
        c = mix(c, hexc("ffb48a"), (1 - step(.05, .13, np.abs(u - .27))) * step(.12, .2, v) * step(.75, .45, v) * .7)
        return mix(c, hexc("8e0f2c"), 1 - step(.11, .15, v))
    s.sheet.paint(0, box, ribbon)
    tall = curve([(0, 0), (.09, .0), (.115, .20), (.17, .36), (.3, .37), (.6, .34), (.85, .26), (.96, .12), (1, .02)])
    n, each = 40, 3
    A = np.linspace(.095, .995, n * each + 1)
    for side in (1, -1):
        for j in range(n):
            a = A[j * each : (j + 1) * each + 1]
            u = np.linspace(0, 1, each + 1)
            P = []
            for v_, up in ((0, 1.0), (.5, .5), (1, 0)):
                base = np.array([at(q) for q in a]) + np.stack([0 * a, 0 * a, np.interp(a * K, range(K + 1), R) - .07], 1)
                H_ = tall(a) * (.80 + .20 * np.sin(u * PI)) + .07
                P.append(base + np.stack([-.10 * up * H_ / .4, side * (.012 + .05 * (1 - up)) + .05 * up * np.sin(a * 150), up * H_], 1))
            P = np.stack(P)
            hold = [share(float(q)) for q in a]
            rig.grid(P, np.repeat(u[None] * .96 + .02, 3, 0), np.repeat(np.array([[.02], [.5], [.98]]), each + 1, 1), 0, box, flip=side > 0, weigh=lambda i, j_, p, hold=hold: hold[j_])
    # the crest: long thin streamers that trail back from the top of its head
    crest = [([(86, 143), (77, 110), (87, 75), (111, 45), (146, 27), (188, 21)], .06), ([(97, 137), (102, 108), (118, 80), (145, 50), (180, 28), (235, 19)], -.07), ([(109, 134), (150, 85), (200, 45), (250, 27), (300, 23), (356, 37)], .10),
             ([(119, 131), (160, 85), (210, 53), (270, 45), (330, 55), (380, 65), (436, 52)], -.10), ([(128, 129), (165, 90), (215, 70), (270, 69), (330, 86), (380, 110), (430, 125), (485, 104)], .06), ([(136, 128), (175, 97), (225, 84), (280, 96), (330, 126), (370, 165), (405, 185), (451, 176)], -.13)]
    line_ = lambda u, v: mix(fade(u, [(0, "c81830"), (.35, "ec2c34"), (.62, "f43c34"), (.82, "ff7a34"), (1, "ff9a3c")]), hexc("ff8a5c"), (1 - step(.12, .3, np.abs(v - .3))) * .55)
    s.sheet.paint(0, arm, line_)
    keep, rig.skin = rig.skin, lambda p: {"Body": 1.0}
    for i, (P, y) in enumerate(crest):
        t = np.linspace(0, 1, len(P))
        P = [(*T.one(M - a, b)[:1], y * (.55 + 3.2 * q), T.one(M - a, b)[1]) for (a, b), q in zip([(P[0][0] + 2, P[0][1] + 14)] + P[1:], t)]
        stalk(s, f"Crest{i + 1}x", P, [.065, .055, .048, .042, .038, .036], arm, None, lambda e, i=i: lambda j: [(*ripple(4, 9, .7, i * .5, .9, Y, 1, .4)(j), 6), ripple(4, 20, .7, i * .8 + 1, .9, Z, 1, .7)(j)], n=4, rings=18, sides=5, rim=.022, dark=red)
    chin = [(150, 222), (128, 252), (84, 280), (45, 314), (22, 350), (34, 390)]
    stalk(s, "Barbel", [(T.one(M - a, b)[0], .10 + .30 * q, T.one(M - a, b)[1]) for (a, b), q in zip(chin, np.linspace(0, 1, 6))], [.075, .06, .055, .05, .05, .055], arm, None, lambda e: lambda j: [ripple(4, 16, .7, .6, .9, Y, 1, .5)(j), ripple(4, 14, .7, 1.4, .9, Z, 1, .6)(j)], n=4, rings=13, sides=6, rim=.026, both=True, dark=red)
    o = spot(192, 208)

    def pec(q, d, a):
        g = np.arctan2(q[..., 1], -q[..., 0]) * 5.2
        c = fade(a, [(0, "d8202c"), (.4, "f6463a"), (1, "ff8a50")])
        c = mix(c, hexc("b0122e"), (1 - step(.08, .16, np.abs(g - np.round(g)))) * step(.15, .3, a) * .85)
        return mix(c, hexc("8e0f2c"), 1 - step(.034, .048, d))
    s.fin("Side", small, [(.12, .10), (-.10, .20), (-.45, .20), (-.78, .10), (-.96, -.04, 1), (-.72, -.20), (-.56, -.34), (-.34, -.34), (-.06, -.18), (.12, -.08)], pec, (o[0] + .02, s.skin_y(o[0], o[2]) - .02, o[2]), u=(.86, -.50, 0), v=(0, -.12, 1), root=(.05, 0), thick=.10, points=30, both=True, count=2, tip=(-.9, 0), band=.06,
          swing=lambda e: lambda i: [((0, 0, e), 16 * (.75 if i else 1), 2, 0, .9 * i, 6 * (not i)), ((-e, 0, 0), 12, 2, 0, 1.2 + .9 * i)])
    rig.skin = keep
    x, _, z = spot(118, 172)
    s.eyes(x, z, .245, look=(.34, 1, .06), turn=.35)
    return s.done()


def grow_arms(plans, sides, rad, bend):
    """Arms that leave the head in a ring. plans: for each its direction in degrees, its places as (out, up), and its size.
    bend: how far each place turns off that direction, times the arm's own share in sides. Gives (middle, radii, direction)."""
    arms = []
    for (deg, P, k), side in zip(plans, sides):
        g = math.radians(deg)
        turn = [math.radians(q * side) for q in bend]
        C, R = smooth_tube([(1.06 * a * math.cos(g + h), 1.06 * a * math.sin(g + h), z) for (a, z), h in zip(P, turn)], [q * k for q in rad])
        arms.append((C, R, np.array((math.cos(g), math.sin(g), 0))))
    return arms


def arm_bones(rig, arms, n):
    """A chain of n bones for each arm and its twin on the other side, each with a wave of its own."""
    chains = {}
    for i, (C, R, o) in enumerate(arms):
        for m in (1, -1):
            f = np.array((1, m, 1))
            ax_ = np.cross((0, 0, 1), o * f)

            def wave(j, ax=ax_, i=i, m=m):
                own, pace = i * 1.7 + (2.6 if m < 0 else 0), 1.45 + .17 * ((i * 2 + (m < 0)) % 4)
                ax, side_ = tuple(ax), tuple(np.cross(ax, (0, 0, 1)) * .6 + np.array((0, 0, .8)))
                return [ripple(n, 16, .48, .5 + .25 * i, .6, ax)(j), ripple(n, 32, .8, own, 1.7, ax, 0, pace)(j), ripple(n, 30, .7, own + 1.5, 1.6, side_, 0, pace * .8)(j)]
            chains[i, m] = rig.chain(f"Arm{i + 1}{'LR'[m < 0]}", C * f, n, wave, "Body")
    return chains


def arm_skin(arms, chains, hold, near):
    """Which bones pull a place on the skin: those of its arm, or `hold` near the head. near(p): the distance to the head."""
    def skin(q):
        f = np.array((1, 1 if q[1] >= 0 else -1, 1))
        d = [along((q * f)[None], C, R) for C, R, _ in arms]
        i = int(np.argmin([e[0][0] for e in d]))
        if d[i][0][0] > max(.06, float(near((q * f)[None])[0])) + .05:
            return hold(q)
        w, a = chains[i, int(f[1])](float(d[i][1][0]), q), float(step(.04, .30, d[i][1][0]))
        return {b: a * w.get(b, 0) + (1 - a) * v.get(b, 0) for v in (hold(q),) for b in {**w, **v}}
    return skin


def suckers(arms, size=1.0):
    """The arms with the way their under sides look in place of their direction, and the suckers there, as (place, radius)."""
    out, cups = [], []
    for C, R, o in arms:
        T_ = np.gradient(C, axis=0)
        T_ /= np.linalg.norm(T_, axis=1, keepdims=True)
        N = np.cross(T_, np.cross((0, 0, 1), o))
        N *= -np.sign((N[2] * (0, 0, 1)).sum())  # the under side, that looks at the mouth and away from the head
        for a, k in ((.36, .135), (.45, .15), (.54, .145), (.625, .13), (.70, .112), (.77, .095), (.835, .078), (.89, .062)):
            i = a * 32
            c, n_, r_ = (np.array([np.interp(i, range(33), A[:, q]) for q in range(3)]) for A in (C, N, np.repeat(R[:, None], 3, 1)))
            cups.append((c + n_ * r_[0], k * size))
        out.append((C, R, N))
    return out, cups


def giant_squid():
    ink = "470b12"
    s = Sculpt(.45, 1.5, ink, glide=.35, mouth=(.78, .3, 2.1), bob=.16, blink=3.1)
    rig = s.rig
    rig.bones[0]["swing"] = [[[0, 1, 0], 5, 0, .8, 0, 0], [[1, 0, 0], 4, 0, 1.1, 1, 0], [[0, 0, 1], 5, 0, .5, 0, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .16, 1, 0, 1.2])
    # the mantle leans back from the head
    way = np.array((-.84, 0, .64))
    way /= np.linalg.norm(way)
    foot = np.array((-.04, 0, .84))
    axis = np.array([foot + way * d for d in (-.35, .30, .9, 1.6, 2.3, 2.95)])
    wide = np.array([1.14, 1.10, .98, .72, .36, .08])
    rig.bone("Mantle", "Body", foot + way * .3, [(Y, 4, 0, .8, 1.1), (X, 5, 0, 1.1, 2.2), (Y, 4, 1, 0, 1.6)], [(Z, .06, 1, 0, 2.4)])
    rig.bone("MantleTip", "Mantle", foot + way * 1.5, [(Y, 5, 1, 0, 2.4), (X, 6, 0, 1.1, 2.9)])

    def hold(p):
        d = float((np.array(p) - foot) @ way)
        a, b = float(step(-.05, .75, d)), float(step(1.1, 1.9, d))
        return {"Body": 1 - a, "Mantle": a * (1 - b), "MantleTip": a * b}
    rig.skin = hold
    head = lambda p: blend(ball(p, (.12, 0, .66), (.94, .97, .84)), ball(p, (0, 0, .02), (.80, .84, .62)), .35)
    axis, wide = smooth_tube(axis, wide, 16)
    mantle = lambda p: cut(rod(p, axis, wide), (p - foot) @ way - .02, .07)  # open in front, where the head looks out
    plans = [(18, [(.30, .16), (.78, -.24), (1.02, -.82), (1.30, -1.40), (1.78, -1.66), (2.22, -1.42), (2.20, -1.04), (1.94, -1.00)], 1.0),
             (62, [(.35, .25), (1.10, .06), (1.86, -.26), (2.30, -.76), (2.24, -1.30), (1.84, -1.46), (1.58, -1.18), (1.76, -.98)], 1.0),
             (108, [(.35, .26), (1.10, .06), (1.72, -.34), (2.30, -.52), (2.84, -.24), (2.90, .26), (2.54, .44), (2.36, .20)], .95),
             (152, [(.30, .25), (1.02, -.04), (1.70, -.44), (2.06, -1.00), (1.92, -1.52), (1.52, -1.58), (1.32, -1.26), (1.50, -1.08)], .95)]
    rad = [.33, .33, .30, .255, .205, .155, .115, .075]
    arms = grow_arms(plans, (.95, .6, -.3, -.7), rad, (0, 6, 14, 19, 12, -2, -6, 3))
    chains = arm_bones(rig, arms, 7)

    def whole(p):
        f = blend(head(p), mantle(p), .04)
        for C, R, _ in arms:
            f = blend(f, rod(p, C, R), .16)
        return f
    m = Mouth(s, "front", [(-.25, .60), (0, .555), (.25, .60), (.29, .54), (.20, .32), (0, .21), (-.20, .32), (-.29, .54)], depth=.20, tongue=((.94, 0, .24), (.22, .20, .15)), start=.5, reach=.3, meet=.6)

    skin = arm_skin(arms, chains, hold, lambda p: np.minimum(head(p), mantle(p)))
    arms, cups = suckers(arms)
    light = []
    for d, g, r in ((.62, 40, .10), (.95, 36, .15), (1.32, 34, .11), (1.60, 38, .06), (.75, 82, .10), (1.15, 80, .11), (.45, 66, .06)):
        side = np.array((math.cos(math.radians(g)) * way[2], math.sin(math.radians(g)), -math.cos(math.radians(g)) * way[0]))
        c0, far = foot + way * d, np.linspace(0, 2, 900)
        P = c0 + far[:, None] * side
        light.append((*P[np.nonzero(mantle(P) < 0)[0].max()], r, g < 60))

    def paint(p, n):
        c = fade(p[..., 2], [(-1.7, "d8262c"), (-.6, "ea3a30"), (.4, "f24836"), (1.4, "f0432f")])
        d = [along(p, C, R) for C, R, _ in arms]
        for (e, a), (C, R, N) in zip(d, arms):
            i = a * 32
            nn = np.stack([np.interp(i, range(33), N[:, j]) for j in range(3)], -1)
            facing = (n * nn).sum(-1)
            on = (1 - step(.03, .08, e)) * step(.20, .32, a)
            c = mix(c, fade(facing, [(.2, "f7704e"), (.8, "ff9468")]), step(.18, .26, facing) * on)
        for q, k in cups:
            r_ = np.linalg.norm(p - q, axis=-1)
            c = mix(c, hexc("ffe0b4"), 1 - step(k * .92, k, r_))
            c = mix(c, hexc("f2805c"), 1 - step(k * .42, k * .5, r_))
        # the mantle: darker behind and below, with a pale band round its opening
        gap = head(p) - mantle(p)
        h = (p - foot) @ way
        near = step(.10, .04, np.abs(mantle(p)))
        on = step(-.012, .012, gap) * step(-.2, -.1, h) * near
        front = (n * np.array((way[2], 0, -way[0]))).sum(-1)
        body_ = fade(front, [(-1, "a81c30"), (-.35, "c62832"), (.1, "e63a30"), (.6, "f85238"), (1, "ff6242")])
        c = mix(c, body_, on)
        c = mix(c, hexc("ff9a78"), on * (1 - step(.16, .19, h)))
        c = mix(c, hexc(ink), (1 - step(.02, .045, np.abs(gap))) * near * step(.10, .05, np.abs(head(p))) * .9)
        for x, y, z, r, bright in light:
            r_ = np.linalg.norm(p - (x, y, z), axis=-1)
            c = mix(c, hexc("ffeadc" if bright else "ff8260"), (1 - step(r - .015, r + .015, r_)) * on * (.95 if bright else .85))
        x, z = .74, .34
        c = blush(c, p, (x, s.skin_y(x, z), z), .19, "ff9a94")
        return m.paint(c, p, whole, ink, edge=.034, inside="7d1418", tongue="ff7a5c")

    s.body(whole, (-3.4, 0, -2.5), (3.1, 3.3, 2.95), paint, m, step_=.055, tris=6400, rim=.05, rim_tris=3000, skin=skin)
    # two broad fins at the tip of the mantle, that ripple
    free = list(FIN)
    fine = plain(ink, ["d42a30", "ee4434", "f86444", "ff8a64"], "ffa888")
    o = foot + way * 1.60
    s.fin("Wing", free.pop(0), [(1.36, -.06), (1.22, .30), (.94, .78), (.50, 1.24), (.06, 1.52), (-.34, 1.46), (-.54, 1.10), (-.50, .56), (-.52, .10), (0, -.12)], lambda q, d, a: mix(fine(q, d, a), hexc("b81e30"), np.max([1 - step(.015, .05, np.abs(q[..., 0] - .55 + k * q[..., 1])) for k in (.55, .95)], 0) * step(.15, .3, a) * step(.1, .16, d) * .35),
          tuple(o + np.array((0, .34, 0))), u=tuple(way), v=(-.10 * way[2], 1, .10 * way[0]), root=(.2, 0), thick=.20, points=44, both=True, count=3, tip=(.05, 1.4), band=.07,
          swing=lambda e: lambda i: [(tuple(way * e), (13, 15, 15)[i], 1, 0, .8 * i), ((0, e, 0), 5, 0, 1.3, .7 * i)])
    s.eyes(.82, .60, .27, look=(.90, .55, .04), turn=.5)
    return s.done()


SCULPTED = {**SCULPTED, "tiger-shark": tiger_shark, "thresher-shark": thresher_shark, "whale-shark": whale_shark, "sawfish": sawfish, "orca": orca, "narwhal": narwhal, "beluga": beluga, "oarfish": oarfish, "giant-squid": giant_squid}
