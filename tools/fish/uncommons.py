"""The sculpted Uncommon fish. Normal fish use `Icon` from commons.py; `Free` is the same for bodies that no side outline can give
(a ball, a ray, a jellyfish), and `stalk` makes round arms, tentacles and lures with their own dark outline."""
from commons import *
from commons import SCULPTED
from fishkit import plate
from sculpted import along, ripple, smooth_tube



class Free(Icon):
    """An `Icon` whose body is any distance you give it. centre: the icon pixel at the middle of fish space. box: its size as (x0, x1, half width, z0, z1)."""

    def __init__(self, name, ink, centre, size, whole, box, beat, cruise, deg=0, long=1.0, push=0, **move):
        d = TRACED[name]
        self.parts = {p["name"]: p for p in d["parts"]}
        self.eye, self.cheek, self.ink, self.push = d["eyes"][0], d["cheeks"][0], ink, push
        self.T = Long(*centre, size, deg, long=long)
        self.s = Sculpt(beat, cruise, ink, **move)
        self.x0, self.x1, w, z0, z1 = box
        ends = (self.x0, self.x1)
        self.low, self.top, self.wide = ([(x, z) for x in ends] for z in (z0, z1, w))
        self.whole = self.s.whole = whole
        self.free = list(FIN)

    def put(self, part, name, paint, at, u=(1, 0, 0), v=(0, 0, 1), both=True, grow=1.0, swing=None, root=None, small=False, thick=.14, points=30, count=2, sharp=88, box=None):
        """A traced fin, set down where you say."""
        q = self.parts[part]
        P, o = np.array([w[:2] for w in self.T(q["polygon"])]), np.array([w[:2] for w in self.T(root or q["root"])]).mean(0)
        S = corners((P - o) * grow, sharp)
        fn = lambda q_, d, a: paint(self.px(q_[..., 0] / grow + o[0], q_[..., 1] / grow + o[1]), d, a)
        far = max(S, key=lambda w: math.hypot(w[0], w[1]))
        self.s.fin(name, box or self.spot(small), S, fn, at, u=u, v=v, both=both, swing=swing, points=points, thick=thick, count=count, root=(0, 0), tip=far[:2], band=.07)


def corners(P, sharp=88):
    out = []
    for i, a in enumerate(P):
        u, v = P[i - 1] - a, P[(i + 1) % len(P)] - a
        g = math.degrees(math.acos(np.clip(u @ v / (np.linalg.norm(u) * np.linalg.norm(v) + 1e-9), -1, 1)))
        out.append((*a, 1) if g < sharp else tuple(a))
    return out


def stalk(s, name, points, radii, box, paint, swing, side=Y, n=4, rings=12, sides=9, rim=.04, both=False, parent=None, cap=1.0, flat=1.0, dark=None):
    """A round arm through `points`, with a dark outline of its own. paint(u, v): u along it, v from its upper side 0 to its under side 1;
    None when another arm has painted the box already. swing(e) gives the motion of its n bones on side e. cap: how round its end is.
    flat: its thickness along `side` against its width, for a blade.
    dark: a box of the sheet with another colour for its outline."""
    if paint:
        s.sheet.paint(0, box, paint)
    C0, R = smooth_tube(points, radii, rings)
    for e in (1, -1) if both else (1,):
        m = np.array((1, e, 1))
        C, S = C0 * m, np.array(side, float) * m * e
        T = np.gradient(C, axis=0)
        T /= np.linalg.norm(T, axis=1, keepdims=True)
        A = S - T * (T @ S)[:, None]
        A /= np.linalg.norm(A, axis=1, keepdims=True)
        U = np.cross(A, T)
        th = np.linspace(0, 2 * PI, sides + 1)
        ch = s.rig.chain(name + ("LR"[e < 0] if both else ""), C, n, swing(e), parent)
        for k, ink in ((0, False), (rim, True)):
            P = [C[i] + U[i] * np.cos(th)[:, None] * (R[i] + k) + A[i] * np.sin(th)[:, None] * (R[i] * flat + k) for i in range(rings + 1)]
            for g in (.55, 1.05, PI / 2):  # a round end
                P.append(C[-1] + T[-1] * (R[-1] + k) * cap * math.sin(g) + (U[-1] * np.cos(th)[:, None] * (R[-1] + k) + A[-1] * np.sin(th)[:, None] * (R[-1] * flat + k)) * math.cos(g))
            P = np.stack(P)
            P[:, -1] = P[:, 0]
            P[-1] = P[-1].mean(0)
            u = np.repeat(np.minimum(np.arange(len(P)) / (len(P) - 1), 1)[:, None], sides + 1, 1)
            v = np.repeat((1 - np.abs(1 - th / PI))[None], len(P), 0)
            if ink:
                u, v = u * 0 + .5, v * 0 + .5
            s.rig.grid(P, u, v, 0, (dark or ink_box(1)) if ink else box, flip=ink, weigh=lambda i, j, p: ch(min(i / rings, 1), C[0]))
    return C0, R


def warp(q, k=4.0, far=23.0):
    """Icon pixels pushed about a little, so round blotches come out uneven."""
    return q + k * np.stack([np.sin(q[..., 1] / far * 2.1 + 1) + .5 * np.sin(q[..., 0] / far * 3.7), np.sin(q[..., 0] / far * 1.9 + 2) + .5 * np.sin(q[..., 1] / far * 4.1)], -1)


# ---- fish drawn from the side

def mandarinfish():
    f = Icon("mandarinfish", "14206e", 4, 106, [(0, .62), (.2, .60), (.6, .74), (.85, .86), (1, .95)], 1.25, 1.9, ends=(.12, .24), spine=(.55, 14), glide=.5, blink=2.9)
    rings = [([(172, 202), (155, 215), (146, 235), (152, 258), (170, 275)], 7.5), ([(222, 160), (214, 195), (203, 215), (190, 232), (196, 252), (208, 268), (206, 300)], 7), ([(212, 206), (235, 201), (262, 212)], 6),
             ([(222, 180), (245, 182), (285, 166), (312, 146), (322, 128)], 6), ([(262, 158), (262, 140), (275, 126), (300, 126), (314, 140)], 6), ([(350, 132), (328, 150), (318, 175), (325, 198), (338, 215), (342, 240), (362, 256), (380, 274)], 7),
             ([(320, 178), (298, 184), (282, 198), (282, 222), (290, 245), (286, 275), (300, 320)], 7), ([(226, 178), (230, 160), (250, 152), (268, 160), (262, 176)], 5), ([(240, 262), (250, 290), (240, 330)], 6)]
    face = [([(347, 180), (348, 160), (362, 148), (400, 149), (425, 163), (450, 172), (466, 160)], 5), ([(412, 194), (440, 202), (500, 196)], 6), ([(386, 234), (405, 229), (418, 214)], 6)]
    sp = [(303, 215, 6), (216, 240, 5), (174, 227, 6), (180, 252, 4), (232, 190, 5), (178, 212, 4), (293, 170, 5), (332, 178, 5), (252, 168, 8, 6), (312, 160, 3), (262, 240, 5), (320, 250, 5), (240, 215, 4)]

    def colour(q, v, p):
        c = fade(v, [(0, "3b3fe0"), (.25, "0f4fe8"), (.6, "1273fa"), (1, "1c8cff")])
        c = mix(c, hexc("0a36c8"), region(q, [(270, 200), (330, 205), (350, 280), (300, 320), (250, 290)], 14) * .6)
        for pts, h in rings:
            c = mix(c, hexc("0b38c4"), stroke(q, pts, h + 3, 2) * .7)
        for pts, h in rings:
            c = mix(c, fade(q[..., 1], [(140, "ffb80a"), (220, "ffac10"), (260, "ff7418"), (300, "ff5a24")]), stroke(q, pts, h))
        c = mix(c, fade(q[..., 1], [(170, "2cc4ff"), (230, "ff9a5c")]), ovals(q, sp))
        teal = region(q, [(414, 206), (450, 205), (520, 200), (520, 250), (430, 290), (384, 284), (366, 250), (392, 236)], 2)
        c = mix(c, fade(q[..., 1], [(200, "8cf4ea"), (240, "6ceee4"), (275, "3fcfe0")]), teal)
        for pts, h in face:
            c = mix(c, fade(q[..., 1], [(145, "fff06a"), (200, "ffe62c")]), stroke(q, pts, h))
        return mix(c, hexc("38d0ff"), ovals(q, [(446, 187, 10, 5), (432, 156, 8, 4), (352, 205, 5, 8)]))
    m = f.jaw([(424, 212, 1), (440, 214), (462, 210), (530, 200, 1), (530, 236, 1), (474, 240), (456, 244), (440, 232)], .26, small=.52, lick=(.50, .46))
    f.body(colour, m, shine=[(395, 154, 5), (412, 157, 3)], lips="9ff8f0", lipw=.05)
    wav = lambda c, q, d, a: mix(c, hexc("1648e4"), step(.25, .6, np.sin(a * 22 + 1.6 * np.sin(np.arctan2(q[..., 1] - 190, q[..., 0] - 300) * 9))) * step(.12, .3, a) * (1 - step(.9, 1, a)) * .85)
    edge_ = lambda c, q, d, a: mix(mix(c, hexc("1f74f4"), 1 - step(.15, .24, d)), hexc("ffd22c"), ovals(q, [(38, 190, 5), (52, 160, 5), (30, 225, 5), (36, 262, 5), (54, 300, 5), (75, 338, 5), (75, 150, 5), (62, 240, 5)]))
    r = dict(streak="1a4be0", k=.9, w=.13)
    f.fin("tail", "Tail", f.rays(["ff5a24", "ff7c1c", "ffa414", "ff9a14"], (155, 235), 12, over=edge_, **r), "tail", points=40, deg=16)
    f.fin("dorsal sail", "Fin", f.rays(["1f60f0", "ff6a20", "ff9414", "ffac18"], (290, 190), 17, over=wav, streak="2050e4", k=.7), points=46, count=3, thick=.14, sharp=100)
    f.fin("front dorsal", "FinB", f.rays(["1f60f0", "ff6a20", "ffac18"], (400, 180), 12, **r), points=26, small=True, sharp=100)
    f.fin("anal fin", "FinC", f.rays(["2348e0", "f8502c", "ff6a24", "ffa02c"], (240, 260), 14, **r), "down", points=32)
    f.fin("pelvic fin near", "Belly", f.rays(["1f6cf4", "2cc0f8", "ffc42c", "ffd834"], (375, 270), 14, **r), "pelvic", points=40, tilt=.55, sharp=105)
    f.fin("pectoral fin", "Side", f.rays(["1548e0", "22a8fa", "8cc0c8", "ffac30", "ffd45c"], (330, 260), 13, streak="1240cc", k=.85), "side", points=32, deg=20, tilt=-.25)
    f.eyes()
    return f.done()


def frogfish():
    f = Icon("frogfish", "7d1608", 3, 116, [(0, .66), (.2, .72), (.5, .80), (.8, .86), (1, .95)], 1.0, 1.2, ends=(.14, .20), spine=(.42, 11), glide=.35, blink=3.4, bob=.12)
    sp = [(260, 129, 16, 22, 38), (212, 190, 17, 24, 22), (272, 244, 14, 20, -28), (171, 230, 12, 16), (200, 268, 14, 20), (134, 212, 9, 14, 20), (138, 252, 8, 13), (335, 296, 13, 12), (332, 113, 13, 9), (288, 164, 8, 9), (266, 193, 8, 10), (301, 115, 6), (368, 245, 8, 9),
          (378, 285, 10, 9), (400, 139, 6, 7), (262, 286, 7), (166, 278, 6, 9), (228, 86, 9, 8), (185, 192, 5, 8), (300, 318, 8, 9), (240, 330, 9, 10), (420, 292, 9, 6, -30), (360, 326, 9, 6, -25), (432, 146, 8, 4, 40), (300, 250, 5), (240, 218, 5), (225, 150, 6)]
    tan = [(222, 233, 8), (252, 167, 7, 6), (200, 232, 6, 5), (308, 268, 6), (350, 266, 7, 4), (240, 232, 5, 6), (305, 102, 8, 5), (210, 150, 8, 5), (310, 137, 5, 3), (243, 195, 4, 8)]

    def extra(w):
        B = [(*f.T.one(a, b), y, r) for a, b, y, r in ((216, 122, .28, .20), (262, 92, .26, .18), (296, 88, .30, .17), (330, 86, .30, .18), (424, 140, .22, .16), (240, 108, .62, .15), (350, 104, .56, .13), (395, 118, .40, .13), (170, 188, .22, .13))]

        def whole(p):
            d, a = w(p), np.stack([p[..., 0], np.abs(p[..., 1]), p[..., 2]], -1)
            for x, z, y, r in B:
                d = blend(d, ball(a, (x, y, z - .05), (r, r, r)), .08)
            return d
        return whole

    def colour(q, v, p):
        c = fade(p[..., 2], [(-1.3, "f8822a"), (-.7, "ff8a14"), (.2, "ff930a"), (1.2, "ffb51c")])
        c = mix(c, hexc("fb6414"), step(190, 110, q[..., 0]) * .7)
        c = mix(c, fade(q[..., 1], [(265, "ffb04c"), (340, "ffc070")]), region(q, [(395, 268), (440, 250), (520, 250), (520, 380), (300, 380), (285, 344), (330, 332), (365, 300)], 5) * .9)
        c = mix(c, hexc("ffbe34"), ovals(q, tan, 2) * .9)
        c = mix(c, hexc("e23c08"), ovals(q, sp))
        return mix(c, hexc("d04a0c"), stroke(q, [(294, 212), (298, 232), (312, 244), (334, 244)], [.5, 3, 3, .5]) * .8)
    m = f.jaw([(410, 200, 1), (428, 196), (450, 188), (530, 184, 1), (530, 222, 1), (464, 224), (442, 222), (424, 212)], .36, small=.52, lick=(.36, .30), depth=.17, seam=(-.085, -.06), smile=.05, meet=.7)
    m.steep = .85
    f.body(colour, m, shine=[(290, 82, 7), (330, 83, 7), (218, 112, 7), (432, 134, 5)], lips="ffcf5c", lipw=.085, extra=extra, tris=3200, step_=.038, rim_tris=1300, edge=.006)  # a thicker edge shows as a dark mark under the shut lip
    dots_ = lambda S: lambda c, q, d, a: mix(c, hexc("d83408"), ovals(q, S))
    r = dict(streak="e8480c", light="ffc040", k=.75, inner="ffd068")
    f.fin("tail", "Tail", f.rays(["f4560c", "ff7a10", "ff9c1c"], (155, 225), 11, **r), "tail", points=44, thick=.18, sharp=70)
    f.fin("dorsal", "Fin", f.rays(["e8400a", "fb6010", "ff8a18"], (290, 200), 18, over=dots_([(172, 92, 9, 6), (190, 110, 11, 12), (240, 78, 9, 11), (272, 48, 9), (292, 64, 7, 10), (205, 50, 8)]), **r), points=46, thick=.18, count=3, sharp=70)
    f.fin("anal fin", "FinC", f.rays(["ee4c0c", "ff7a10", "ffa424"], (190, 285), 11, **r), "down", points=30, thick=.16, small=True)
    f.fin("near arm and hand", "Side", f.rays([(0, "ff8c0c"), (.55, "ff8c0c"), (.8, "ff9c1a"), (1, "ffb834")], (238, 250), 15, streak="f0600c", run=(.66, .97), k=.8, inner="ffd068", edge=.034, over=dots_([(217, 304, 9, 11), (248, 318, 9, 11), (262, 286, 7), (222, 340, 6, 7)])), "side",
          points=44, thick=.46, sharp=70, deg=17, side=(.95, -.30, 0), tilt=-.30, root=[(225, 285), (270, 285)])
    f.fin("far hand", "Belly", f.rays(["f4600c", "ff9416", "ffb42c"], (430, 290), 12, **r), "pelvic", points=34, thick=.26, small=True, tilt=.5, sharp=70)
    L = [(*q[:1], 0, q[1]) for q in f.T([(386, 112), (388, 84), (396, 58), (414, 42), (436, 46), (440, 54)])]
    stalk(f.s, "Lure", L, [.13, .10, .09, .09, .17, .24], f.spot(True), lambda u, v: mix(fade(u, [(0, "f88a12"), (.6, "ffa81c"), (1, "ffb81c")]), hexc("ffe9a0"), (1 - step(.10, .2, v)) * step(.65, .8, u) * .8),
          lambda e: lambda i: [(Y, 8, 0, 1.6, .7 * i), (X, 7, 1, 0, .7 * i)], n=3, rings=10)
    f.eyes(bulge=.28)
    return f.done()


def grouper():
    f = Icon("grouper", "3c1c14", 9, 106, [(0, .60), (.25, .64), (.6, .74), (.85, .88), (1, 1.0)], .95, 2.4, ends=(.12, .16), spine=(.55, 12), glide=.45, blink=3.8)
    dark = [(225, 126, 22, 21), (188, 168, 17, 25), (150, 182, 14, 18), (116, 196, 12, 18), (265, 160, 14, 24), (300, 94, 20, 17), (276, 72, 22, 14), (350, 66, 20, 9), (206, 102, 15, 11), (168, 212, 9, 11), (162, 150, 12, 14), (240, 200, 14, 12), (285, 215, 11, 14), (330, 86, 13, 9), (255, 248, 10, 8), (205, 222, 11, 13), (120, 222, 8, 6)]
    mid = [(258, 116, 13, 18), (235, 165, 10, 12), (198, 208, 14, 18), (335, 118, 18, 19), (312, 152, 14, 18), (354, 172, 13, 17), (336, 190, 11, 13), (374, 206, 9, 8), (370, 84, 22, 9), (268, 225, 12, 16), (338, 238, 5), (412, 104, 7, 6), (285, 136, 4, 5), (138, 215, 4), (225, 240, 14, 9), (180, 240, 7), (440, 98, 8, 4), (300, 190, 9, 12)]

    def colour(q, v, p):
        c = fade(v, [(0, "f2b868"), (.25, "fbd284"), (.55, "f8cb74"), (.85, "e0a052"), (1, "c98a4a")])
        w = warp(q)
        on = 1 - step(388, 410, q[..., 0]) * step(110, 130, q[..., 1])
        c = mix(c, hexc("c57c34"), ovals(warp(q, 5, 31), [(x + 9, y + 7, r[0] * 1.25, (r[1] if len(r) > 1 else r[0]) * 1.2) for x, y, *r in dark]) * .55 * on)
        c = mix(c, hexc("a2622c"), ovals(w, mid) * on)
        c = mix(c, fade(v, [(.3, "5f3222"), (.85, "6a3a2a"), (1, "8a5a48")]), ovals(w, [(x, y, *(1.14 * g for g in g_)) for x, y, *g_ in dark]) * on)
        c = gill(c, q, [(362, 94), (322, 116), (298, 155), (312, 190), (340, 218), (392, 232)], "fff0cc", "8a5226", 2.6)
        return mix(c, hexc("fbd88c"), region(q, [(384, 170), (400, 134), (430, 108), (530, 90), (530, 220), (440, 214), (396, 196)], 6) * .85)
    m = f.jaw([(396, 175, 1), (416, 154), (446, 134), (530, 120, 1), (530, 184, 1), (478, 187), (446, 184), (418, 176)], .34, small=.72, smile=.07, depth=.18, lick=(.40, .40))
    m.steep, m.half_way = .75, (.3, .5, .7, .85)
    f.body(colour, m, shine=[(262, 60, 7), (236, 74, 5), (330, 55, 4)], lips="ffe39c", lipw=.12, step_=.040, tongue="f8623e", inside="6a1a14")
    sp = lambda S: lambda c, q, d, a: mix(c, hexc("5a2f1c"), ovals(warp(q, 2), S) * .9)
    r = dict(streak="ffd27c", k=.7, w=.07, inner="ffc868")
    f.fin("tail", "Tail", f.rays(["8a4c22", "a8642c", "d8923c"], (120, 200), 9, over=sp([(38, 172, 6), (60, 150, 7, 5), (52, 200, 6), (40, 225, 6), (62, 238, 7), (78, 180, 6), (82, 215, 6), (75, 150, 5), (92, 196, 5), (58, 176, 4), (62, 260, 5)]), **r), "tail", points=32)
    f.fin("dorsal spines", "Fin", f.rays(["6e3a20", "8a4c24", "c07c36"], (260, 190), 16, **r), points=46, count=2, sharp=110)
    f.fin("dorsal rear lobe", "FinB", f.rays(["6e3a20", "a05c2a", "d08c3c"], (210, 130), 12, over=sp([(126, 92, 6), (118, 114, 5), (148, 72, 6), (142, 106, 5), (165, 84, 5)]), **r), points=28)
    f.fin("anal fin", "FinC", f.rays(["6e3a20", "a05c2a", "d08c3c"], (210, 230), 12, over=sp([(140, 262, 9, 7), (170, 282, 10, 7), (135, 288, 6), (185, 300, 6)]), **r), "down", points=30)
    f.fin("near pelvic fin", "Belly", f.rays(["b8702e", "d89440", "f0b858"], (350, 255), 12, over=sp([(290, 300, 6, 9, 45), (312, 284, 5, 8, 45)]), **r), "pelvic", points=26, small=True)
    f.fin("near pectoral fin", "Side", f.rays(["d08a40", "a8642c", "c07c34", "e8a848"], (322, 205), 10, over=sp([(220, 196, 6), (226, 220, 7, 6), (258, 186, 16, 7), (262, 212, 18, 8), (245, 240, 9, 6), (285, 232, 9, 7)]), **r), "side", points=30)
    f.eyes()
    return f.done()


def lanternfish():
    f = Icon("lanternfish", "141a52", 5, 108, [(0, .58), (.3, .66), (.6, .78), (.85, .88), (1, .95)], 1.4, 2.2, ends=(.12, .26), spine=(.55, 15), glide=.55, blink=2.9)
    lights = [(302, 182, 10), (264, 192, 10), (225, 211, 9), (185, 226, 6), (139, 231, 5), (302, 273, 8), (270, 277, 10), (233, 275, 10), (199, 269, 9), (166, 266, 8), (138, 272, 5)]

    def colour(q, v, p):
        c = fade(v, [(0, "3a3590"), (.3, "26206c"), (.7, "2c2a80"), (1, "4252b8")])
        for (x, y, r) in lights:
            c = mix(c, hexc("16a4f0"), ovals(q, [(x, y, r * 1.55)], r * .75) * .8)
        c = mix(c, hexc("2ce4ff"), ovals(q, lights))
        c = mix(c, hexc("d8ffff"), ovals(q, [(x, y, r * .55) for x, y, r in lights], 2))
        face = region(q, [(345, 100), (520, 120), (520, 330), (365, 330), (322, 285), (304, 235), (312, 180), (328, 142)])
        c = mix(c, fade(v, [(0, "5b5cc8"), (.2, "38348e"), (.55, "2f2a80"), (.9, "3a3c9c"), (1, "5068cc")]), face)
        return gill(c, q, [(352, 132), (320, 165), (308, 215), (318, 262), (350, 300), (392, 312)], "3a9cec", "120f48", 2.6)
    m = f.jaw([(418, 211, 1), (434, 212), (456, 203), (530, 186, 1), (530, 238, 1), (470, 246), (450, 250), (434, 236)], .32, small=.66, lick=(.48, .46))
    f.body(colour, m, shine=[(366, 160, 9), (400, 156, 6), (348, 162, 4)], lips="5b8ce8", lipw=.04)
    r = dict(streak="2348b0", light="a8fbff", k=.75)
    f.fin("tail", "Tail", f.rays(["4a3ca8", "3478dc", "2cc4f0", "5ceaf8"], (135, 252), 11, **r), "tail", points=38, sharp=100)
    f.fin("dorsal", "Fin", f.rays(["4a34a0", "4458cc", "38a8ec", "5ce0f8"], (290, 190), 14, **r), points=36, sharp=100)
    f.fin("anal fin", "FinC", f.rays(["4a34a0", "4458cc", "44b4ec", "6ce0f4"], (225, 270), 12, **r), "down", points=30, sharp=100)
    f.fin("near pectoral fin", "Side", f.rays(["2f58c8", "28a4ec", "30e0f8", "6cf8ff"], (345, 270), 13, **r), "side", points=34, tilt=-.25, sharp=100, thick=.14)
    f.fin("far pectoral or pelvic fin", "Belly", f.rays(["4458cc", "38a8ec", "5ce0f8"], (375, 295), 11, **r), "pelvic", points=26, small=True)
    L = [(*q[:1], 0, q[1]) for q in f.T([(328, 145), (328, 100), (342, 57), (370, 26), (408, 12), (446, 18), (472, 38), (482, 60)])]
    C, R = stalk(f.s, "Lure", L, [.10, .085, .08, .075, .07, .065, .06, .07], f.spot(True), lambda u, v: fade(v, [(0, "3c9cf0"), (.35, "2a50b8"), (1, "24308c")]), lambda e: lambda i: [ripple(5, 9, .5, 0, .8, Y, 0, 1.5)(i)], n=5, rings=18, sides=7, rim=.035)
    tip = np.array((*f.T.one(485, 80)[:1], 0, f.T.one(485, 80)[1]))
    keep = f.s.rig.skin
    zs = np.linspace(.215, -.205, 11)
    f.s.rig.skin = lambda p: {"Lure5": 1.0}
    stalk(f.s, "Bulb", [tip + (0, 0, z) for z in zs], [math.sqrt(.235 ** 2 - z * z) for z in zs], f.spot(True), lambda u, v: fade(np.abs(u - .48), [(0, "f4ffff"), (.14, "c4fcff"), (.30, "5cecff"), (.5, "2cc0f8")]), lambda e: lambda i: [], n=1, rings=10, sides=11, parent="Lure5", rim=.035, cap=.3)
    f.s.rig.skin = keep
    f.s.rig.extra = {"glow": [["Lure5", tip.tolist(), .95, 4, .9]]}
    f.eyes()
    return f.done()


def flying_fish():
    f = Icon("flying-fish", "18246c", 24, 100, [(0, .75), (.3, .80), (.7, .86), (.9, .95), (1, 1.0)], 1.4, 4.2, ends=(.10, .22), spine=(.5, 12), glide=.65, blink=3.0)

    def colour(q, v, p):
        c = fade(v, [(0, "e0dcf0"), (.2, "fbf7f4"), (.44, "f2f6fc"), (.52, "8cc8f8"), (.60, "3a94ee"), (.8, "1f66d8"), (1, "2a80ec")])
        x = (p[..., 0] - f.x0) / (f.x1 - f.x0)
        ring, deep, who = scales(q, 20, -24, .07)
        on = (1 - step(.70, .74, x)) * step(.3, .42, v)
        c = mix(c, mix(tone(v, "9cc4f0"), hexc("1748b0"), step(.45, .6, v)), ring * on * .75)
        c = mix(c, hexc("1c58cc"), step(.4, .9, deep) * on * step(.5, .6, v) * .35)
        c = mix(c, fade(v, [(0, "e8e4f4"), (.3, "fdfdff"), (.56, "eef6ff"), (.68, "3f9cf0"), (1, "2470dc")]), step(.72, .75, x))
        return gill(c, q, [(400, 112), (386, 140), (388, 172), (404, 196)], "d8ecff", "5c88cc", 1.8)
    m = f.jaw([(452, 133, 1), (464, 130), (480, 122), (530, 104, 1), (530, 146, 1), (486, 152), (472, 154), (460, 146)], .24, small=.66, smile=.05, lick=(.48, .46))
    f.body(colour, m, shine=[(412, 106, 6), (430, 101, 4)], lips="e4f2ff", lipw=.045)
    r = dict(streak="ffffff", k=.8, w=.055)
    f.fin("near wing", "Wing", f.rays([(0, "1c40cc"), (.25, "3158f0"), (.48, "5f6af8"), (.62, "a48cf4"), (.76, "f0b4e0"), (.88, "ffd4c4"), (1, "ffeccc")], (380, 200), 26, run=(.06, .97), **r), "side", points=54, count=3, deg=15, side=(.94, -.34, .02), tilt=.28, thick=.10, root=[(312, 196), (356, 174)])
    f.fin("far wing, seen at the chest pointing down (or pelvic fin)", "Belly", f.rays([(0, "1c48d0"), (.35, "5c74f4"), (.6, "c0a0f0"), (.8, "ffc8d0"), (1, "ffeccc")], (375, 200), 20, **r), "pelvic", points=36, tilt=.55, thick=.10)
    b = dict(streak="1f50b8", light="d8f4ff", k=.65)
    f.fin("tail", "Tail", f.rays(["1f64d8", "3c98f0", "9cd0fa", "dceeff"], (170, 268), 16, **b), "tail", points=44, sharp=100)
    f.fin("dorsal", "Fin", f.rays(["1c50cc", "4c98f0", "a8d4fa"], (235, 230), 12, **b), points=28, sharp=100)
    f.fin("anal fin", "FinC", f.rays(["3c88ec", "9cc8f8", "e4e8fc"], (285, 235), 14, **b), "down", points=32, sharp=100)
    f.eyes()
    return f.done()


# ---- turned towards you

def lionfish():
    f = Icon("lionfish", "5a1c10", 6, 104, PLUMP, .95, 1.6, ends=(.12, .36), long=1.12, push=32, spine=(.5, 12), glide=.4, blink=3.2)

    def colour(q, v, p):
        c = fade(v, [(0, "ffdcb4"), (.4, "ffe6c4"), (1, "ffe0b8")])
        g = (q[..., 0] + 20 * ((q[..., 1] - 235) / 70) ** 2 + (q[..., 1] - 235) * .10) / 27
        bar = 1 - step(.24, .30, np.abs(g - np.round(g)))
        c = mix(c, fade(v, [(0, "e8743a"), (.4, "e2571c"), (1, "cf4a1c")]), bar * (1 - step(312, 322, q[..., 0])) * step(.02, .10, v))
        c = mix(c, fade(v, [(.2, "ffd2a0"), (.6, "ffcf9a"), (1, "f8b070")]), step(318, 345, q[..., 0]) * .85)
        for pts, h in (([(352, 158), (330, 190), (322, 230), (334, 285), (352, 330)], 6), ([(385, 165), (366, 180), (352, 200)], 4.5), ([(352, 292), (366, 312), (372, 335)], 5)):
            c = mix(c, hexc("e8662a"), stroke(q, pts, [1, h, h, h, 1][: len(pts) - 1] + [1]))
        return c
    m = f.grin(-.10, .74)
    f.body(colour, m, shine=[(362, 170, 7), (300, 165, 6)], cheek=(f.x1 - .56, -.08, .16), tongue="fb7060")
    red = lambda S: lambda c, q, d, a: mix(c, hexc("f07a34"), ovals(q, S))
    r = dict(streak="f0a878", light="fff2dc", k=.55)
    f.fin("tail", "Tail", f.rays(["f0a068", "ffd4a8", "ffe2c0", "ffe6c8"], (140, 255), 9, over=red([(45, 215, 7), (78, 205, 8), (35, 240, 6), (62, 238, 6), (40, 268, 7), (72, 262, 6), (50, 295, 8), (78, 292, 8), (60, 188, 5), (92, 235, 6, 4), (92, 262, 6, 4)]), **r), "tail", points=30, thick=.15)
    f.fin("anal fin", "FinC", f.rays(["f4b484", "ffdcb4", "ffe4c4"], (165, 290), 10, over=red([(108, 318, 6), (100, 350, 7), (128, 340, 6), (115, 368, 5), (125, 305, 4)]), **r), "down", points=28, thick=.15)
    seams = [[(312, 292), (230, 288), (146, 296)], [(312, 298), (240, 325), (160, 357)], [(314, 304), (250, 360), (176, 417)], [(316, 308), (285, 370), (251, 434)]]  # between its five petals
    feather = lambda c, q, d, a: mix(mix(c, hexc("8a3416"), np.max([stroke(q, L, [.4, 2, 3.2]) for L in seams], 0) * .85), hexc("ee6a24"), ovals(q, [(180, 268, 10, 7), (228, 268, 12, 8), (170, 324, 12, 10), (222, 300, 13, 9), (178, 388, 9, 8), (218, 422, 10, 9), (244, 385, 9, 10), (200, 356, 10, 9), (264, 428, 5), (254, 345, 9, 10), (268, 300, 10, 7), (150, 262, 5)]))
    f.fin("near pectoral fan (5 joined petals)", "Side", f.rays(["f0a064", "ffd0a0", "ffe0bc", "ffe6c8"], (322, 295), 11, over=feather, streak="fff6e4", k=.9, w=.05), "side", points=66, count=3, deg=17, tilt=-.45, thick=.14, sharp=120, side=(.86, -.50, .02))
    f.fin("near pelvic fin", "Belly", f.rays(["f0a870", "ffdcb8"], (330, 330), 8, over=red([(322, 385, 5), (330, 405, 6), (318, 415, 4), (335, 365, 4)]), **r), "pelvic", points=22, tilt=.5, thick=.14)
    band = lambda q, d, a: mix(mix(fade(a, [(0, "f4b888"), (.2, "ffe6c8"), (1, "ffeed6")]), hexc("ea6424"), 1 - step(.22, .29, np.abs((a * 3.6 + .1) % 1 - .5))), hexc(f.ink), 1 - step(.035, .05, d))
    names = ["dorsal spine 1 (front)", "dorsal spine 2", "dorsal spine 3", "dorsal spine 4", "dorsal spine 5", "dorsal stub 6 (rear)"]
    for i, n in enumerate(names):
        f.fin(n, f"Spine{'ABCDEF'[i]}", band, small=True, points=20, thick=.16, deg=6, lag=.5 * i)
    cream = lambda u, v: mix(fade(u, [(0, "ffcf9c"), (1, "ffe8cc")]), hexc("f09050"), (1 - step(.15, .25, np.abs((u * 3) % 1 - .5))) * .5)
    x1, box = f.x1, f.spot(True)
    still = lambda e: lambda i: [(Y, 7, 0, 1.3, .8 * i), (X, 6, 1, 0, .8 * i)]

    def feeler(name, q, way, radii, paint=None):
        """A short feeler that grows out of the skin nearest to q. way: its other points, from its foot."""
        q = np.array(q, float)
        for _ in range(30):
            g = np.array([f.whole((q + e)[None])[0] - f.whole((q - e)[None])[0] for e in np.eye(3) * .01])
            q = q - g / np.linalg.norm(g) * (f.whole(q[None])[0] + .07)
        stalk(f.s, name, [q, *(q + w for w in np.array(way))], radii, box, paint, still, n=2, rings=6, sides=7, both=True)
    feeler("Brow", (x1 - .60, .30, .60), [(.05, .05, .20), (.17, .11, .36)], [.095, .08, .05], cream)
    feeler("ChinA", (x1 - .10, .26, -.34), [(.10, .06, -.10), (.13, .09, -.27)], [.085, .07, .045])
    feeler("ChinB", (x1 - .30, .26, -.56), [(.05, .06, -.14), (.03, .08, -.32)], [.085, .07, .045])
    f.eyes(at=(f.x1 - .46, .20, .25), **FRONT)
    return f.done()


def pufferfish():
    R3 = np.array((1.55, 1.62, 1.46))
    g = 2.399963
    D = []
    for i in range(80):
        z = 1 - 2 * (i + .5) / 80
        d = np.array((math.sqrt(1 - z * z) * math.cos(i * g), math.sqrt(1 - z * z) * math.sin(i * g), z))
        if d[1] < -.14:
            continue
        d[1] = 0 if d[1] < .14 else d[1]
        d /= np.linalg.norm(d)
        if d[0] > .50 and -.30 < d[2] < .52 or d[0] < -.90 or abs(d[2] + .02) < .25 and d[1] > .85 or any(np.linalg.norm(d - e) < .43 for e in D):
            continue
        D.append(d)
    D = np.array(D)
    B = D * R3

    def whole(p):
        a, d = fold(p), ball(p, (0, 0, 0), R3)
        for b, e in zip(B, D):
            near = np.linalg.norm(a - b, axis=-1) < .9
            if near.any():
                d[near] = blend(d[near], rod(a[near], [b - e * .10, b + e * .32], [.25, .045]), .07)
        return d
    f = Free("pufferfish", "4a1c0c", (277, 208), 112, whole, (-1.6, 1.6, 1.62, -1.5, 1.5), 1.6, 1.5, glide=.3, blink=2.7, bob=.14)
    f.s.rig.bones[0]["swing"] = [[[0, 0, 1], 6, 1, 0, 0, 0], [[1, 0, 0], 5, 0, 1.1, 1, 0], [[0, 1, 0], 5, 0, .8, 0, 0]]

    def colour(q, v, p):
        a = fold(p)
        t = np.arctan2(a[..., 1], a[..., 0])
        side = -.20 + .05 * np.cos(t * 5) - .06 * step(.2, 1.2, t)
        c = fade(p[..., 2], [(-1.5, "ffc98a"), (-.9, "ffdcaa"), (-.3, "fff0cc"), (-.1, "fff2d2")])
        top = fade(p[..., 2], [(-.3, "ffc01c"), (.2, "ffb414"), (.8, "ff9d0a"), (1.4, "fb8a06")])
        c = mix(c, top, step(side - .012, side + .012, p[..., 2]))
        up = np.linalg.norm(a / R3, axis=-1)  # above 1 on a spike
        k = np.min([np.linalg.norm(a - b, axis=-1) for b in B], 0)
        ring = (1 - step(.015, .05, np.abs(k - .32))) * step(1.0, 1.02, up)
        c = mix(c, np.where((p[..., 2] > side)[..., None], hexc("e87a04"), hexc("eeb478")), ring * .8)
        c = mix(c, np.where((p[..., 2] > side)[..., None], hexc("ffd468"), hexc("fff0d4")), step(1.05, 1.14, up) * .8)
        return c
    m = f.grin(.18, 1.0)
    f.body(colour, m, shine=[], cheek=(1.13, -.04, .22), tongue="fb7060", step_=.045, tris=4200, rim_tris=2400, high=.35, ahead=.4)
    r = dict(streak="e88404", light="ffd45c", k=.8)
    f.put("tail", "Tail", f.rays(["f89008", "ffa814", "ffb828"], (118, 190), 9, **r), (-1.42, 0, .06), both=False, grow=1.1, swing=lambda e: lambda i: [(Z, 20, 1, 0, 1.5 + .6 * i)])
    f.put("pectoral fin near", "Side", f.rays(["ffb41c", "ffc434", "ffcc48"], (212, 222), 9, **r), (.55, 1.46, -.10), u=(.50, -.87, .02), v=(0, .05, 1), grow=1.2, swing=lambda e: lambda i: [((0, 0, e), 26, 2, 0, .9 * i), ((e, 0, 0), 14, 2, 0, 1.2 + .9 * i)], thick=.16)
    f.eyes(at=(1.30, .34, .31), look=(.86, .52, .08), turn=.5)
    return f.done()


# ---- long ones

def seahorse():
    ink = "4a1710"
    f = Free("seahorse", ink, (190, 255), 104, None, (-1.35, 1.75, .85, -2.62, 1.85), 1.0, 1.0, glide=.3, blink=3.1, bob=.16)
    T, s = f.T, f.s
    at = lambda x, z: (T.one(x, z)[0], 0, T.one(x, z)[1])
    path = [(172, 215, 46), (180, 262, 50), (184, 306, 56), (150, 346, 46), (112, 380, 35), (98, 430, 30), (125, 475, 27), (170, 484, 24), (205, 467, 21), (214, 432, 18), (196, 406, 15), (170, 403, 12.5), (155, 417, 10.5), (156, 432, 8.5), (164, 438, 7)]  # a real coil: its loops never touch
    C, R = smooth_tube([at(x, z) for x, z, _ in path], [r / 104 for *_, r in path], 60)

    belly = lambda q: ball(q, at(216, 300), (.62, .58, .60))

    def whole(p):
        q = p * (1, 1.08, 1)
        d = blend(rod(q, C, R), belly(q), .20)
        d = blend(d, ball(q, at(204, 160), (.99, .82, .86)), .12)
        d = blend(d, rod(q, [at(262, 192), at(312, 206), at(334, 207)], [.42, .235, .285]), .16)
        return d
    hole = lambda p: rod(p, [at(352, 207), at(380, 207)], [.10, .17])
    f.whole = s.whole = whole
    rig = s.rig
    rig.bones[0]["swing"] = [[[0, 1, 0], 5, 1, 0, 0, 0], [[1, 0, 0], 4, 0, .9, 1, 0]]
    rig.bone("TailA", "Body", at(150, 350), [(Y, 4, 1, 0, .8), (Z, 5, 0, .7, .5)])
    rig.bone("TailB", "TailA", at(108, 430), [(Y, 3, 1, 0, 1.6), (Z, 5, 0, .7, 1.1)])

    def skin(p):
        q = np.array(p, float)
        d, a = (float(w[0]) for w in along(q[None], C, R))
        k = float(step(.24, .42, a) * step(-.05, .12, belly(q[None])[0] - d)) if q[2] < at(0, 300)[2] else 0  # the belly stays still when the tail curls
        j = float(step(.42, .58, a))
        return {b: w for b, w in {"Body": 1 - k, "TailA": k * (1 - j), "TailB": k * j}.items() if w > .003}
    rig.skin = skin

    def colour(q, v, p):
        c = fade(q[..., 1], [(60, "ffd01c"), (160, "ffc808"), (240, "ffbe08"), (330, "ffc20c"), (480, "ffb808")])
        c = mix(c, hexc("f59a04"), region(q, [(90, 60), (122, 110), (118, 180), (150, 240), (168, 300), (140, 340), (60, 380), (60, 60)], 12) * .7)
        plates = region(q, [(196, 236), (262, 236), (300, 290), (290, 350), (240, 384), (176, 384), (163, 366), (190, 346), (206, 310), (200, 270)], 1.6)
        c = mix(c, fade(q[..., 1], [(240, "ffdc8c"), (290, "fff0c0"), (340, "ffeab0"), (380, "ffd890")]), plates)
        for L in ([(196, 262), (220, 268), (250, 256)], [(206, 303), (240, 312), (290, 296)], [(196, 346), (222, 360), (262, 350)], [(128, 288), (160, 294), (198, 284)], [(146, 324), (168, 340), (192, 342)]):
            c = mix(c, hexc("f5a21c"), stroke(q, L, [1.5, 3, 1.5]) * .85)
        c = mix(c, hexc("f59a08"), stroke(q, [(206, 252), (206, 310), (192, 344), (164, 366)], [1, 3, 3, 1]) * .9)
        c = mix(c, hexc("ffdc80"), stroke(q, [(136, 376), (116, 400), (112, 430), (132, 462), (170, 472), (196, 456), (202, 432)], [2, 6, 6, 5, 4, 3, 1.5]) * .9)
        for a, b in (((82, 420), (104, 418)), ((90, 445), (108, 438)), ((112, 470), (122, 455)), ((150, 482), (152, 470)), ((186, 476), (180, 466)), ((222, 440), (210, 434)), ((82, 392), (106, 396))):
            c = mix(c, hexc("f08c04"), stroke(q, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b], [3.5, 2, .5]) * .8)
        return mix(c, hexc("b04a08"), (1 - step(0, .035, hole(p))) * step(at(334, 0)[0], at(338, 0)[0], p[..., 0]))
    # the tube is a seahorse's mouth, so the icon's little smile line is left out
    f.body(colour, None, shine=[(222, 96, 16), (184, 105, 7), (252, 106, 5)], hole=hole, step_=.038, tris=5400, rim_tris=2800, high=.2, cheek=(*T.one(188, 207), .26))
    r = dict(streak="f08c04", light="ffe26a", k=.8)
    hug = lambda a, b: [a + (215 - a) * .3, b + (175 - b) * .3] if (a, b) in ((125, 245), (105, 210), (97, 175), (105, 135), (135, 100), (180, 74), (118, 262)) else [a, b]
    f.parts["crest"] = {**f.parts["crest"], "polygon": [hug(*q[:2]) for q in f.parts["crest"]["polygon"]]}  # its foot runs well into the head and neck
    f.fin("crest", "Fin", f.rays(["ff9c08", "ffb20c", "ffc62c"], (190, 170), 7, **r), points=48, thick=.16, deg=4, sharp=100)
    f.fin("back fin near", "FinB", f.rays(["ffc21c", "ffdc50", "fff0a4"], (160, 308), 10, **r), "side", points=34, thick=.15, deg=18, side=(.80, -.60, 0), tilt=-.10)
    f.eyes(at=(*T.one(214, 168), .30), look=(.42, .92, .05), turn=.4)
    return f.done()


def pipefish():
    ink = "4a1c28"
    size = 84
    f = Free("pipefish", ink, (345, 70), size, None, (-6.9, 1.75, .5, -.5, .5), .7, 1.7, glide=.35, blink=3.3, bob=.06, deg=13)
    s, rig = f.s, f.s.rig
    icon = [(345, 70), (308, 74), (272, 94), (238, 138), (205, 176), (155, 198), (98, 226), (56, 262), (46, 300), (72, 336), (118, 351), (165, 344), (207, 327)]
    coil, _ = smooth_tube(f.T(icon), [1] * 13, 56)
    far = float(np.linalg.norm(np.diff(coil, axis=0), axis=1).sum())
    C = np.stack([-np.linspace(0, far, 57), np.zeros(57), np.zeros(57)], 1)
    R = np.interp(np.linspace(0, 1, 57), [0, .06, .14, .3, .5, .7, .85, 1], [.42, .43, .37, .36, .33, .29, .23, .15])
    N = 16
    marks = np.linspace(.10, .96, N)
    mids = np.r_[.05, (marks[:-1] + marks[1:]) / 2, .985]
    k = 2 * PI / (far * .5)
    turn = lambda reach, more: [reach * (.15 + .85 * a ** .8) * np.exp(-1j * (k * a * far - PI / 2 + more)) for a in mids]
    H, W = turn(34, 0), turn(9, 1.3)
    way = lambda a: math.atan2(*(coil[min(56, round(a * 56) + 1)] - coil[max(0, round(a * 56) - 1)])[::-1])
    bends = np.degrees(np.angle(np.exp(1j * np.diff([way(a) for a in mids]))))
    bends = np.convolve(np.pad(bends, 2), (.12, .24, .28, .24, .12), "same")[2:-2] * 1.05  # no sharp corners
    part = lambda q, ax: (ax, float(abs(q)), 1, 0, float(-np.angle(q)))
    names = ["Body"]
    rig.bones[0]["pivot"] = [-marks[0] * far, 0, 0]
    rig.bones[0]["swing"] = [[[float(v) for v in ax], *map(float, rest), 0.0] for ax, *rest in (part(H[0], Z), part(W[0], Y), (X, 5, 1, 0, .8))]
    rig.bones[0]["slide"].append([[0, 1, 0], math.radians(abs(H[0])) / k, 1, 0, k * marks[0] * far])
    for i, a in enumerate(marks):
        names.append(rig.bone(f"Spine{i + 1}", names[-1], (-a * far, 0, 0), [part(H[i + 1] - H[i], Z), part(W[i + 1] - W[i], Y)], bend=float((marks[1] - marks[0]) * far), still=[0, -float(bends[i]), 0]))
    lo, hi = coil.min(0) - .5, coil.max(0) + .5
    rig.extra = {"pose": [[float(lo[0]), -.6, float(lo[1]) - .4], [1.9, .6, float(hi[1])]]}

    def share(a):
        u = float(np.interp(a, mids, range(N + 1)))
        i = min(int(u), N - 1)
        q = float(step(0, 1, u - i))
        return {names[i]: 1 - q, names[i + 1]: q}
    rig.skin = lambda p: share(float(np.clip(-p[0] / far, 0, 1)))

    def whole(p):
        q = p * (1, 1.06, 1)
        rings = .022 * np.abs(np.sin(PI * p[..., 0] / .235)) * step(-.6, -.9, p[..., 0])  # its armour; the edges also keep the skin smooth where it bends
        d = blend(rod(q, C, R) + rings, ball(q, (.02, 0, .02), (.62, .46, .47)), .10)
        d = blend(d, rod(q, [(.35, 0, -.02), (.85, 0, -.02), (1.40, 0, -.02), (1.62, 0, -.02)], [.24, .145, .12, .19]), .14)
        return d
    hole = lambda p: rod(p, [(1.80, 0, -.02), (2.1, 0, -.02)], [.09, .17])
    f.whole = s.whole = whole

    def colour(q, v, p):
        x, z = p[..., 0], p[..., 2]
        r_ = np.interp(-x, -C[:, 0], R)
        t = z / r_
        c = fade(t, [(-1, "f0dce4"), (-.3, "fff0dc"), (.3, "ffe4a8"), (1, "ffd884")])
        g = (-x + .10 * t) / .47
        bar = 1 - step(.24, .30, np.abs(g - np.round(g)))
        c = mix(c, fade(t, [(-1, "d8804c"), (-.4, "ec9a2c"), (.3, "f0920e"), (1, "d87a0c")]), bar * step(.55, .62, -x))
        head = step(-.60, -.55, x)
        c = mix(c, fade(z, [(-.4, "ffe6b4"), (0, "ffd05c"), (.4, "ffb62c")]), head)
        c = mix(c, hexc("e08418"), dots(p, [(a, s.skin_y(a, b), b, r) for a, b, r in ((-.36, .22, .09), (-.12, .36, .07), (-.42, -.08, .06), (.10, .30, .05), (.72, .06, .05), (.95, .02, .05), (1.2, .03, .045), (-.25, .40, .05))], .012) * .9)
        c = mix(c, hexc("a85a20"), (1 - step(.012, .03, np.abs(np.hypot(x + .02, z * 1.2) - .56))) * (x < -.2) * .8)
        return mix(c, hexc("9c3418"), (1 - step(0, .03, hole(p))) * step(1.6, 1.64, x))
    f.body(colour, None, cheek=(-.17, -.20, .17), shine=[], hole=hole, step_=.036, tris=4800, rim_tris=3400, rim=.035, ahead=.25, high=.2)
    r = dict(streak="e88a30", light="fff4d8", k=.75)
    ray = lambda q, d, a: f.rays(["f8b468", "ffd49c", "ffe6c8"], (0, 0), 14, **r)(q, d, a)
    s.fin("Fin", f.spot(), [(-.42, -.12), (-.62, .30), (-.50, .72), (-.10, .92), (.30, .74), (.44, .30), (.40, -.12)], lambda q, d, a: ray(q * (1, 1) - (0, -.4), d, a), (-.30 * far, 0, .32), swing=lambda e: lambda i: [(X, 12, 3, 0, .8 * i)], thick=.10, points=30, band=.07)
    s.fin("Tail", f.spot(), [(.12, .10), (-.30, .34), (-.72, .62), (-1.08, .66), (-1.34, .40), (-1.42, 0), (-1.34, -.40), (-1.08, -.66), (-.72, -.62), (-.30, -.34), (.12, -.10)], lambda q, d, a: ray(q - (.15, 0), d, a), (-far - .02, 0, 0), swing=lambda e: lambda i: [(Z, 16, 1, 0, 2.6 + .6 * i)], thick=.10, points=34, band=.07)
    f.eyes(at=(.06, .12, .235), look=(.30, 1, .06), turn=.35)
    return f.done()


# ---- soft ones

def cuttlefish():
    ink = "4e1a10"
    up, low, wide = [(-2.3, .06), (-1.9, .50), (-1.1, .92), (-.3, 1.08), (.45, .98)], [(-2.3, -.10), (-1.9, -.32), (-1.1, -.52), (-.3, -.62), (.45, -.60)], [(-2.3, .10), (-1.9, .56), (-1.1, .96), (-.3, 1.06), (.45, .90)]
    eye = (.92, .80, .20)

    def whole(p):
        a = fold(p)
        d = loft(p, -2.3, .45, up, low, wide, 2.1, (.10, .22), (.05, .10))
        h = blend(ball(p, (.80, 0, .10), (.92, .80, .76)), ball(p, (1.25, 0, -.18), (.55, .62, .48)), .25)
        h = blend(h, ball(a, (eye[0] - .06, eye[1] - .20, eye[2] + .02), (.46, .30, .46)), .14)
        return blend(d, h, .07)
    f = Free("cuttlefish", ink, (250, 130), 100, whole, (-2.3, 1.8, 1.08, -.7, 1.1), .8, 1.5, glide=.4, blink=3.1, bob=.12)
    s, rig = f.s, f.s.rig
    rig.bones[0]["swing"] = [[[0, 0, 1], 4, 1, 0, 0, 0], [[1, 0, 0], 4, 0, .9, 1, 0], [[0, 1, 0], 4, 0, .7, 0, 0]]
    rig.bone("Mantle", "Body", (-.5, 0, .1), [(Z, 5, 1, 0, .8), (Y, 4, 0, .9, .8)])
    rig.skin = lambda p: (lambda k: {"Body": 1 - k, "Mantle": k})(float(step(-.1, -1.3, p[0])))

    def colour(q, v, p):
        x, y, z = p[..., 0], np.abs(p[..., 1]), p[..., 2]
        c = fade(z, [(-.65, "ffe0b8"), (-.3, "f8c08c"), (.2, "f0a050"), (.9, "ee9440")])
        g = (x * 1.25 - z * .55 + y * .25 + .09 * np.sin(y * 7 + z * 6 + x * 3)) / .42
        bar = 1 - step(.22, .30, np.abs(g - np.round(g)))
        on = (1 - step(.12, .22, x)) * step(-.36, -.24, z)
        c = mix(c, fade(z, [(-.3, "ffd09a"), (.4, "ffdcaa"), (.9, "ffe4b8")]), on)
        c = mix(c, fade(z, [(-.3, "dc6a34"), (.3, "d8601f"), (.9, "e07428")]), bar * on)
        c = mix(c, hexc("a8481a"), (1 - step(.02, .05, np.abs(x - .30 + .10 * (y / .9) ** 2))) * step(-.5, -.2, z) * .75)
        face = step(.32, .40, x + .10 * (y / .9) ** 2)
        c = mix(c, fade(z, [(-.6, "ffd8a4"), (0, "ffc684"), (.5, "f8a854"), (.9, "f49a40")]), face)
        d = np.linalg.norm((p - np.array((eye[0], 0, eye[2])))[..., [0, 2]], axis=-1)
        c = mix(c, hexc("ffce80"), (1 - step(.02, .05, np.abs(d - .43))) * step(.35, .55, y) * .9)
        c = mix(c, hexc("e88a3c"), (1 - step(.015, .04, np.abs(d - .49))) * step(.35, .55, y) * .7)
        sp = [(1.22, .22, .62, .08), (1.42, .10, .44, .06), (1.05, .42, .74, .06), (1.5, .32, .26, .06), (.66, .10, .84, .07), (1.62, .12, .10, .05), (.80, .34, .82, .05)]
        return mix(c, hexc("ffd08c"), dots(fold(p), sp, .015) * .9)
    f.body(colour, None, cheek=(.60, -.16, .19), shine=[], step_=.045, tris=3600, rim_tris=2000, high=.2, ahead=.2)

    box, box2 = f.spot(), f.spot(True)
    skinny = lambda a, b, u_: lambda u, v: mix(mix(fade(u, [(0, a), (.5, b), (1, b)]), hexc(u_), step(.60, .72, v)), hexc("fff2d8"), ovals(np.stack([u * 100, v * 30], -1), [(30, 6, 5, 2.4), (52, 9, 4, 2), (72, 6, 4, 2), (15, 11, 3, 2), (62, 3, 3, 1.6)]) * .8)
    arms = [("ArmA", [(.80, .48, -.34), (1.02, .86, -.70), (.96, 1.10, -1.20), (.70, 1.16, -1.66), (.40, 1.20, -1.90), (.22, 1.24, -1.82)], [.25, .26, .24, .19, .13, .09]),
            ("ArmB", [(1.10, .42, -.24), (1.56, .68, -.60), (1.66, .84, -1.24), (1.42, .86, -1.82), (1.46, .90, -2.18), (1.68, .94, -2.24)], [.26, .26, .24, .19, .13, .09]),
            ("ArmC", [(1.32, .18, -.12), (1.90, .32, -.46), (2.20, .37, -1.14), (2.02, .37, -1.80), (2.16, .38, -2.18), (2.42, .40, -2.16)], [.26, .26, .24, .19, .13, .09]),
            ("ArmD", [(1.12, .14, -.42), (1.36, .20, -.90), (1.34, .24, -1.40), (1.10, .26, -1.74), (.92, .28, -1.76)], [.22, .21, .18, .13, .09])]
    for i, (n, P, R) in enumerate(arms):
        inner = n == "ArmD"
        A = np.array(P)
        o = np.array((A[1, 0] - .5, A[1, 1], 0))
        ax = np.cross((0, 0, 1), o / np.linalg.norm(o))
        stalk(s, n, P, R, box2 if inner else box, skinny("e88a60", "f0a07c", "f8b898") if inner else skinny("f4a458", "fbc27c", "ffdcb0") if i == 0 else None,
              lambda e, i=i, ax=ax: (lambda j: [ripple(4, 20, .6, .5 * i, .9, tuple(ax * (1, e, 1) * (e, 1, e)))(j), ripple(4, 14, .7, 1.1 * i + (e < 0), 1.0, X, 0, 1.1)(j)]), side=tuple(np.cross((0, 0, -1), (1, .0, 0))), n=4, rings=14, sides=9, both=True, rim=.045)

    # one frill round the mantle, from the head back to the tail and forward again, with waves that run along it
    n, m, B = 3, 34, 7
    for e in (1, -1):
        x_ = .10 - 2.36 * np.sin(np.linspace(0, PI / 2, 600))
        y_ = held(wide)(x_) * np.sqrt(np.clip(1 - ((-1.95 - x_).clip(0) / .36) ** 2, 0, 1)) * .93
        y_[-1] = 0
        far = np.r_[0, np.cumsum(np.hypot(np.diff(x_), np.diff(y_)))]
        t = np.linspace(0, 1, m + 1)
        xs, ys = np.interp(t * far[-1], far, x_), np.interp(t * far[-1], far, y_)
        root = np.stack([xs, ys, held(low)(xs) * .35 - .02], 1)
        Tn = np.gradient(root[:, :2], axis=0)
        out = np.stack([-np.abs(Tn[:, 1]), np.abs(Tn[:, 0])], 1)
        out[-1] = (-1, 0)
        out[1:-1] = (out[:-2] + 2 * out[1:-1] + out[2:]) / 4
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        w = .92 * step(0, .30, t) * (1 + .10 * np.sin(t * 24))
        a = np.linspace(0, 1, n + 1)
        P = np.zeros((n + 1, m + 1, 3))
        for i, k in enumerate(a):
            P[i, :, :2] = root[:, :2] + out * (k * w - .06)[:, None]
            P[i, :, 2] = root[:, 2] + k ** 1.5 * (.20 * np.sin(t * 24 + .5) - .30)
        P[..., 1] *= e
        at = np.linspace(0, 1, B)
        bones = [rig.bone(f"Frill{'LR'[e < 0]}{j}", "Mantle" if xs[round(q * m)] < -.7 else "Body", root[round(q * m)] * (1, e, 1), [(tuple(np.array((out[round(q * m), 1], -out[round(q * m), 0] * e, 0)) * (e, 1, 1) * (1, -1, 1)), 20, 2, 0, 1.15 * j)]) for j, q in enumerate(at)]

        def hold(i, j, p):
            k = float(step(0, .35, i / n)) * .98
            u = t[j] * (B - 1)
            q = min(int(u), B - 2)
            g = u - q
            base = rig.skin(root[j])
            return {**{b: x * (1 - k) for b, x in base.items()}, bones[q]: k * (1 - g), bones[q + 1]: k * g}
        fb = f.frill = getattr(f, "frill", None) or f.spot()

        def frill(b, a_):
            c = fade(a_, [(0, "7c70cc"), (.35, "a094ea"), (.62, "c8c0f8"), (.78, "f0e8fa"), (.9, "ffe8d8")])
            c = mix(c, hexc("7468cc"), (1 - step(.10, .30, np.abs((b * 26) % 1 - .5))) * (1 - step(.45, .72, a_ + .1 * np.sin(b * 60))) * .7)
            return mix(c, hexc(ink), step(.90, .925, a_))
        if e > 0:
            s.sheet.paint(0, fb, lambda u, v: frill(u, v))
        # one sheet that goes out to the edge and back underneath
        rows = list(range(n + 1)) + list(range(n, -1, -1))
        off = np.array([.035, .035, .03, .012] + [-.012, -.03, -.035, -.035])
        Q = np.stack([P[i] + (0, 0, o) for i, o in zip(rows, off)])
        U, V = np.meshgrid(t, a[rows])
        rig.grid(Q, U, V, 0, fb, flip=e > 0, weigh=lambda i, j, p: hold(rows[i], j, p))
    f.eyes(at=(eye[0], eye[2], .33), look=(.42, .90, .05), turn=.4)
    return f.done()


def stingray():
    ink = "3c1420"
    mid = curve([(0, 0), (.8, .10), (1.5, .34), (2.1, .76), (2.5, 1.10)])
    tall = curve([(0, .40), (.7, .34), (1.3, .23), (1.9, .15), (2.5, .09)])
    lead = curve([(0, 1.05), (.6, 1.02), (1.2, .78), (1.8, .50), (2.25, .20), (2.5, -.06)])
    back = curve([(0, -1.25), (.5, -1.18), (1.0, -.98), (1.6, -.78), (2.2, -.82), (2.5, -.74)])

    def whole(p):
        y = np.abs(p[..., 1])
        yy = np.clip(y, 0, 2.5)
        xc, hx = (lead(yy) + back(yy)) / 2, np.maximum((lead(yy) - back(yy)) / 2, .05)
        q = np.stack([y, p[..., 0] - xc, p[..., 2] - mid(yy)], -1)
        g = np.linspace(0, 2.5, 26)
        d = loft(q, -2.0, 2.5, [(-2.0, float(tall(0)))] + [(a, float(tall(a))) for a in g], [(-2.0, -float(tall(0)))] + [(a, -float(tall(a))) for a in g], [(-2.0, 1.15)] + [(a, float((lead(a) - back(a)) / 2)) for a in g], 2.0, (.01, .10)) * .85
        d = blend(d, ball(p, (.45, 0, .12), (.98, 1.0, .78)), .22)
        return blend(d, ball(fold(p), (-1.15, .34, -.02), (.40, .26, .13)), .08)
    f = Free("stingray", ink, (315, 165), 104, whole, (-1.6, 1.45, 2.55, -.8, 1.7), .62, 2.7, glide=.5, blink=3.4, bob=.10)
    s, rig = f.s, f.s.rig
    rig.bones[0]["swing"] = [[[0, 1, 0], 3, 1, 0, .6, 0], [[1, 0, 0], 4, 0, .8, 1, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .10, 1, 0, 2.2])
    marks = [.75, 1.30, 1.85]
    for e in (1, -1):
        last = "Body"
        for i, y in enumerate(marks):
            last = rig.bone(f"Wing{'LR'[e < 0]}{i + 1}", last, (-.1, e * y, float(mid(y))), [((e, 0, 0), (13, 13, 12)[i], 1, 0, .75 * i)])

    def skin(p):
        e, y, w, left = "LR"[int(p[1] < 0)], abs(p[1]), {}, 1.0
        y -= .25 * float(step(.2, -1.0, p[0]))  # the back edge follows a little later
        for i in (2, 1, 0):
            k = float(step(marks[i] - .3, marks[i] + .3, y))
            w[f"Wing{e}{i + 1}"] = left * k
            left *= 1 - k
        w["Body"] = left
        return {b: q for b, q in w.items() if q > .003}
    rig.skin = skin
    sp = [(.10, 1.30, .11, .075), (.35, 1.05, .08, .06), (-.35, 1.45, .10, .07), (.15, 1.75, .08, .06), (-.30, 1.95, .10, .07), (-.45, 1.0, .10, .075), (-.05, 2.15, .07, .05), (-.75, .70, .09, .07), (-.25, .62, .07, .05), (-.60, .25, .09, .07), (.02, .30, .07, .05), (-.55, 2.25, .06, .05), (.45, .62, .06, .05), (-.85, 1.25, .07, .05), (.42, 1.42, .05, .04)]

    def colour(q, v, p):
        a = fold(p)
        x, y, z = a[..., 0], a[..., 1], a[..., 2]
        t = z - mid(np.clip(y, 0, 2.5))
        line_ = -.25 + .035 * np.sin(np.arctan2(y, x + .3) * 9) + .12 * step(.7, 1.4, y)
        c = fade(t, [(-.6, "e8d4cc"), (-.35, "f8e8dc"), (-.12, "fff6ea")])
        c = mix(c, hexc("e6cfd6"), step(1.2, 2.4, y) * .6)
        top = fade(y, [(0, "5a49ae"), (.7, "5f4db6"), (1.5, "7a5cc8"), (2.5, "a47ce0")])
        top = mix(top, hexc("4a3c9c"), step(-.1, -.9, x) * .55)
        top = mix(top, fade(z, [(-.2, "9a80dc"), (.15, "7a66cc"), (.5, "5b4ab0")]), step(.75, 1.15, x) * .8)
        top = mix(top, hexc("8a94ec"), (1 - step(.03, .10, np.abs(np.hypot((x - .40) / .62, y / .66) - 1))) * step(.35, .55, z) * .45)
        S = np.max([1 - step(.92, 1.06, np.hypot((x - b) / r, (y - g) / k)) for b, g, r, k in sp], 0)
        top = mix(top, hexc("d6ccfa"), S * step(.02, .08, t))
        return mix(c, top, step(line_ - .012, line_ + .012, t))
    m = f.grin(.20, .90, start=.5)
    f.body(colour, m, cheek=(.98, .02, .19), shine=[], tongue="fb7060", step_=.045, tris=4200, rim_tris=2200, high=.25, ahead=.2)
    r = dict(streak="3f3288", k=.5)
    f.put("rear lobe (raised back fin or far pelvic fold)", "Fin", f.rays(["5a49ae", "6a56bc", "7c68cc"], (260, 90), 8, **r), (-.35, 0, .42), both=False, grow=1.05, swing=lambda e: lambda i: [(X, 7, 1, 0, .8 * i)], thick=.22, root=[(205, 90), (315, 66)])
    skinny = lambda u, v: mix(fade(u, [(0, "5f4db6"), (.5, "8a6ed0"), (1, "a88ae4")]), fade(u, [(0, "fff0e4"), (1, "e6d2e6")]), step(.52, .60, v))
    keep, rig.skin = rig.skin, lambda p: {"Body": 1.0}
    stalk(s, "Tail", [(-1.05, 0, 0), (-1.6, 0, -.03), (-2.3, 0, -.12), (-3.1, 0, -.30), (-3.9, 0, -.55)], [.22, .17, .125, .09, .045], f.spot(True), skinny, lambda e: (lambda j: [ripple(6, 34, .7, .8, .9, Z)(j), ripple(6, 12, .7, 1.6, .9, Y)(j)]), n=6, rings=16, sides=8)
    rig.skin = keep
    f.eyes(at=(1.12, .36, .265), look=(.88, .52, .16), turn=.5, bulge=.26)
    return f.done()


def moon_jelly():
    ink = "5e1440"

    def lobes(p):
        return np.abs(np.cos(np.arctan2(p[..., 1], p[..., 0]) * 5))

    def whole(p):
        r = np.hypot(p[..., 0], p[..., 1])
        d = ball(p, (0, 0, .05), (1.70, 1.70, 1.70))
        d = -blend(-d, p[..., 2] + .52, .12)  # flat below
        k = lobes(p)
        d = blend(d, (np.hypot((r - 1.56) / 1.15, (p[..., 2] + .42 + .05 * k)) - (.22 + .10 * k)) * .9, .16)
        return cut(d, ball(p, (0, 0, -.78), (1.40, 1.40, .55)), .08)
    f = Free("moon-jelly", ink, (230, 183), 108, whole, (-1.98, 1.98, 1.98, -.9, 1.75), .5, 1.0, glide=.3, blink=3.6, bob=.2)
    s, rig = f.s, f.s.rig
    rig.bones[0]["swing"] = [[[0, 1, 0], 5, 0, .7, 0, 0], [[1, 0, 0], 5, 0, .9, 1, 0], [[0, 0, 1], 5, 0, .5, 0, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .28, 1, 0, 1.5])
    for i in range(8):  # the rim closes and opens with every stroke
        w = i / 8 * 2 * PI
        rig.bone(f"Rim{i}", "Body", (1.35 * math.cos(w), 1.38 * math.sin(w), .15), [((math.sin(w), -math.cos(w), 0), -15, 1, 0, 0, -3)])

    def skin(p):
        k = 1 - float(step(-.50, .05, p[2]))
        q = (math.atan2(p[1], p[0]) / (2 * PI) * 8) % 8
        i, r = int(q) % 8, q % 1
        k *= min(1.0, math.hypot(p[0], p[1]))
        out = {"Body": 1 - k, f"Rim{i}": k * (1 - r)}
        out[f"Rim{(i + 1) % 8}"] = k * r
        return {b: x for b, x in out.items() if x > .004} or {"Body": 1.0}
    rig.skin = skin

    def colour(q, v, p):
        y, z = np.abs(p[..., 1]), p[..., 2]
        r = np.hypot(p[..., 0], p[..., 1])
        c = fade(z, [(-.6, "ff9ed0"), (-.1, "ff9ccc"), (.4, "ff92c6"), (.8, "fbb0d8"), (1.3, "f0c2e8"), (1.7, "ecc8f0")])
        side = np.hypot(p[..., 1], (z - .25) * .95)  # a paler, bluish glass round the pink middle, from the front and the back
        c = mix(c, fade(z, [(-.4, "f8c0e4"), (.4, "dcc6f0"), (1.2, "e8c6ee")]), step(1.02, 1.16, side) * .85)
        c = mix(c, hexc("c4dcf8"), region(np.stack([y * 100, z * 100], -1), [(118, 5), (150, 20), (150, 70), (118, 112), (112, 70), (126, 40)], 8) * .7)
        yz = np.stack([y * 100, z * 100], -1)
        petals = lambda g: np.maximum(ovals(yz, [(0, 128, 20 + g, 16 + g), (30, 118, 24 + g, 13 + g, 18)]), ovals(yz, [(0, 98, 17 + g, 17 + g)]))
        c = mix(c, hexc("ffe6f2"), petals(6))
        c = mix(c, hexc("ff8cc4"), petals(0))
        k = lobes(p)
        edge = -.36 - .10 * k
        hem = step(edge + .015, edge - .015, z) * step(1.2, 1.35, r)
        c = mix(c, fade(z, [(-.75, "ff9ccc"), (-.45, "ffb8da")]), hem)
        c = mix(c, hexc("fff0f6"), (1 - step(.025, .05, np.abs(z - edge))) * step(1.2, 1.35, r))
        inside = step(-.50, -.56, z) * (1 - step(1.30, 1.38, r))
        c = mix(c, hexc("e65a9c"), inside)
        return mix(c, hexc("ffffff"), ovals(yz, [(92, 122, 9, 15, -35), (118, 78, 6, 10, -20), (60, 146, 6, 4)]) * .85)
    m = f.grin(.19, .92)
    m.steep = .85
    x = math.sqrt(1.70 ** 2 - .98 ** 2 - .1 ** 2)
    f.body(colour, m, cheek=(x, -.02, .20), shine=[], tongue="fb7060", step_=.046, tris=4400, rim_tris=2200, high=.25, ahead=.1, rim=.05)
    pal = lambda u, v: mix(fade(u, [(0, "f07ab8"), (.25, "ff9ccc"), (.7, "ffb4d4"), (1, "ff9ccc")]), hexc("ffe4dc"), ovals(np.stack([u * 100, v * 34], -1), [(34, 6, 8, 5), (55, 14, 6, 4), (74, 5, 7, 4), (88, 12, 4, 3), (18, 13, 5, 3)], 2) * .85)
    rig.skin = lambda p: {"Body": 1.0}
    box = f.spot()
    for i, (deg, far, long, curl) in enumerate(((20, .66, 2.0, .16), (62, .98, 1.55, .50), (108, .70, 1.95, .24), (152, .98, 1.60, .46))):
        g = math.radians(deg)
        o = np.array((math.cos(g), math.sin(g), 0))
        P = [o * (far * a) + np.array((0, 0, -.35 - long * b)) for a, b in ((.72, 0), (1.00, .22), (1.22, .48), (1.20, .74))] + [o * (far * 1.10 + curl * .5) + np.array((0, 0, -.35 - long * .97)), o * (far * 1.15 + curl) + np.array((0, 0, -.35 - long))]
        ax = np.cross((0, 0, 1), o)
        stalk(s, f"Arm{'ABCD'[i]}", P, [.20, .215, .235, .245, .235, .225], box, pal if not i else None,
              lambda e, ax=ax, i=i: (lambda j: [ripple(4, 24, .7, 1.0, .9, tuple(ax * (1, e, 1) * (e, 1, e)))(j), ripple(4, 16, .8, 1.7 * i + (e < 0) * 2.3, .9, Z if j < 0 else X, 0, 1.0)(j)]), side=tuple(np.cross(o, (0, 0, 1))), n=4, rings=16, sides=9, both=True, rim=.045)
    x = math.sqrt(1.70 ** 2 - .68 ** 2 - .26 ** 2)
    f.eyes(at=(x, .31, .28), look=(.92, .38, .06), turn=.5)
    return f.done()


SCULPTED = {**SCULPTED, "pufferfish": pufferfish, "seahorse": seahorse, "pipefish": pipefish, "mandarinfish": mandarinfish, "lionfish": lionfish, "frogfish": frogfish, "grouper": grouper, "cuttlefish": cuttlefish, "lanternfish": lanternfish,
           "flying-fish": flying_fish, "stingray": stingray, "moon-jelly": moon_jelly}
