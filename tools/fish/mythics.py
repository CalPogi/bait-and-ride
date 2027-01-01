"""The sculpted Mythic fish, on top of the Legendaries. Its `SCULPTED` is the list the builds use."""
from legends import *


def crystal_marlin():
    # It dives: its bill points down and its tail curls up over its back.
    ink = "5c0c3c"
    mid = [(50, 176), (42, 214), (56, 256), (92, 298), (146, 320), (205, 332), (262, 340), (318, 352), (372, 380), (430, 414), (500, 455)]
    f = Arc("crystal-marlin", ink, mid, 92, [(0, .62), (.3, .70), (.55, .76), (.72, .78), (1, 1.0)], 1.35, 5.0, keep=.22, long=1.08, ends=(.08, .03), spine=(.52, 12), glide=.4, blink=3.4, bob=.12)
    PINK, MINT, LILAC, PLUM = "ff6cca", "a6ecc8", "eda8fa", "c650e6"
    panes = [(LILAC, [(10, 230), (34, 160), (66, 158), (44, 205), (46, 236)]), ("b04adf", [(66, 158), (44, 205), (62, 212), (80, 175)]), (MINT, [(44, 205), (46, 236), (92, 252), (66, 200)]),
             ("eaa0f8", [(46, 236), (92, 240), (128, 256), (112, 283)]), ("dc50d0", [(10, 230), (46, 236), (112, 283), (76, 290), (40, 275)]), (PLUM, [(112, 283), (128, 256), (150, 268)]), ("f868c8", [(76, 290), (112, 283), (100, 316)]),
             ("d850d0", [(112, 283), (145, 320), (120, 336), (100, 316)]), ("c2f6dc", [(112, 283), (130, 255), (270, 245), (185, 296)]), ("86d8b0", [(112, 283), (185, 296), (246, 262), (280, 258), (185, 300), (145, 320)]),
             ("f2b8fd", [(185, 300), (274, 262), (300, 240), (345, 250), (282, 282), (255, 303)]), (PLUM, [(145, 320), (185, 300), (255, 303), (255, 330), (203, 342)]), ("e070f0", [(145, 320), (203, 342), (190, 356), (140, 340)]),
             ("de60e2", [(255, 303), (282, 282), (296, 335), (300, 352), (255, 330)]), ("b8f4d4", [(203, 342), (255, 330), (270, 374), (240, 384)]), ("8edcb4", [(255, 330), (300, 352), (310, 380), (270, 374)]),
             (PINK, [(282, 282), (355, 322), (380, 364), (346, 380), (300, 352), (296, 335)]), ("ffb8e8", [(282, 282), (330, 240), (390, 290), (365, 300), (355, 322)]), ("f85cc4", [(355, 322), (365, 300), (410, 300), (400, 356), (380, 364)]),
             ("a6ecc8", [(346, 380), (380, 364), (402, 340), (530, 430), (530, 480), (372, 398)])]
    glints = [((282, 282), (355, 322)), ((255, 303), (282, 282)), ((185, 300), (255, 303)), ((112, 283), (240, 258)), ((112, 283), (145, 320)), ((46, 236), (112, 283)), ((255, 330), (300, 352)), ((203, 342), (255, 330)), ((355, 322), (380, 364)), ((346, 380), (380, 364))]

    def colour(q, v, p):
        c = np.ones(q.shape[:-1] + (3,)) * hexc("e85cd0")
        for col, pts in panes:
            c = mix(c, hexc(col), region(q, pts, .8, smooth=False))
        c = mix(c, hexc("ffffff"), step(.80, 1.0, v) * .22)
        bill = step(396, 402, q[..., 0])
        c = mix(c, fade(v, [(0, "78d0a4"), (.50, "8edcb4"), (.54, "d4fbe8"), (1, "b4f2d4")]), bill)
        for a, b in glints:
            c = mix(c, hexc("fff4ff"), (1 - step(1.0, 2.6, away(q, np.array((a, b), float), closed=False))) * .75)
        belly = region(q, [(8, 214), (44, 262), (74, 302), (108, 322), (150, 334), (196, 354), (246, 384), (300, 378), (346, 380), (372, 396), (396, 412), (396, 470), (200, 470), (8, 330)], 1.0, smooth=False)
        c = mix(c, fade(v, [(0, "f0d2c2"), (.18, "fbe8d6"), (.4, "fff4e4")]), belly)
        for w in ([(236, 386), (250, 404), (278, 420)], [(280, 386), (288, 404), (308, 420)]):
            c = mix(c, hexc("f0cdb8"), stroke(q, w, [1, 3, 1], 1) * belly * .8)
        return c
    m = f.jaw([(316, 385, 1), (338, 394), (362, 401), (402, 412, 1), (394, 440, 1), (360, 430), (342, 424), (326, 408)], .30, small=1.0, smile=.0, meet=.85, seam=None, lick=(.40, .4))
    f.body(colour, m, shine=[], lips="fff0e2", lipw=.04, tongue="ff6276", inside="6a1030", tris=2800)

    def facets(cols, lines=()):
        """The paint of a flat crystal blade: straight panes with light edges, in icon pixels."""
        def fn(q, d, a):
            c = np.ones(q.shape[:-1] + (3,)) * hexc(cols[0][0])
            for col, pts in cols[1:]:
                c = mix(c, hexc(col), region(q, pts, .8, smooth=False))
            for w in lines:
                c = mix(c, hexc("fff6ff"), (1 - step(1.0, 2.6, away(q, np.array(w, float), closed=False))) * .8)
            return mix(c, hexc(ink), 1 - step(.042, .058, d))
        return fn
    f.fin("tail", "Tail", facets([("ff66c8", None), ("c0f6da", [(0, 200), (0, 0), (170, 0), (72, 78), (42, 80), (44, 200)]), ("8edcb4", [(44, 200), (42, 80), (72, 78), (170, 0), (104, 84), (68, 108), (48, 160)]), ("ff9ada", [(68, 108), (104, 84), (112, 124), (78, 138)]),
        ("ffc0ea", [(60, 162), (106, 126), (150, 122), (240, 80), (148, 150), (100, 149)]), ("f048b8", [(60, 162), (100, 149), (148, 150), (118, 178), (90, 195), (60, 195)])], [((72, 78), (170, 0)), ((72, 78), (68, 108), (48, 160)), ((60, 162), (100, 149), (148, 150), (225, 100))]), "tail", points=46, sharp=105, thick=.24)
    f.fin("near pectoral fin", "Side", facets([("c04ee8", None), ("efb0fc", [(100, 325), (150, 325), (200, 340), (250, 384), (172, 362)]), ("dc78f4", [(172, 362), (250, 384), (190, 344)])], [((108, 330), (172, 362), (250, 384))]), "side", points=30, sharp=100, thick=.20, tilt=-.30)

    # five standing crystals in place of a back fin, each cut with six sides
    s, rig = f.s, f.s.rig
    box = f.spot(True)
    side_cols = [hexc(k) for k in ("d070f0", "e8a4fa", "c45cea", "9a34cc", "b448e0", "a53cd6")]

    def paint(u, v):
        i = np.minimum((u * 6).astype(int), 5)
        c = np.array(side_cols)[i]
        top = np.array([hexc(k) for k in ("e29cf8", "fbe4ff", "e6a6fa", "c062ea", "d88af6", "c874ee")])[i]
        c = mix(c, top, step(.60, .62, v))
        c = mix(c, hexc("7c22b0"), step(.30, 0, v) * .45)
        e = np.abs(u * 6 - np.round(u * 6))
        c = mix(c, hexc("fff2ff"), np.maximum(1 - step(.03, .08, e), 1 - step(.008, .02, np.abs(v - .61))) * step(.10, .3, v) * .8)
        return c
    s.sheet.paint(0, box, paint)
    for n, (base, tip, w, lean) in enumerate((((322, 272), (346, 116), 44, .05), ((268, 268), (260, 156), 36, -.08), ((220, 268), (200, 184), 30, .09), ((170, 272), (164, 208), 31, -.09), ((126, 262), (108, 220), 21, .07))):
        f.T.at = f.T.trees[0].query(np.array(base) * (f.T.k, -f.T.k))[1]
        a, b = (np.array((q[0], 0, q[1])) for q in f.T([base, tip]))
        f.T.at = None
        d = b - a
        L = float(np.linalg.norm(d))
        d /= L
        w *= f.T.k
        a = np.array((a[0], 0, held(f.top)(a[0]))) - d * .16  # it stands in the back
        L += .10
        fwd = np.cross((0, 1, 0), d)
        turn = PI / 6
        weight = rig.skin(a + d * .16)
        root = max(weight, key=weight.get)
        name = rig.bone(f"Fin{n + 1}", root, a.tolist(), [(X, 2.5 + n * .5, 1, 0, .8 + .4 * n)])
        for grow, line_ in ((0, False), (.045, True)):
            for i in range(6):
                rows = []
                for v, r_ in ((0, .80), (.61, 1.0), (1, 0)):
                    long_ = v * L + (grow * 1.7 if v == 1 else grow * .2 * (v > 0))
                    row = []
                    for j in (i, i + 1):
                        g = turn + j * PI / 3
                        r2 = r_ * w + (grow if r_ else 0)
                        row.append(a + d * long_ * (1 + (.05 * math.cos(g) if 0 < v < 1 else 0)) + fwd * math.cos(g) * r2 + np.array((0, 1, 0)) * math.sin(g) * r2 * .80 + np.array((0, 1, 0)) * lean * v)
                    rows.append(row)
                U = np.array([[(i + .02) / 6, (i + .98) / 6]] * 3)
                V = np.array([[0, 0], [.61, .61], [1, 1]])
                rig.grid(np.array(rows), U * 0 + .5 if line_ else U, V * 0 + .5 if line_ else V, 0, ink_box(1) if line_ else box, flip=line_, weigh=lambda *_, name=name: {name: 1.0})
    f.eyes()
    return f.done()


def zigzag(q, pts, half, soft=1.0):
    """A bolt: like `stroke`, but its corners stay sharp. half: its half width at the start and at the end."""
    P = np.array(pts, float)
    H = np.linspace(*half, len(P))
    out, m = np.zeros(q.shape[:-1]), max(half) + soft
    near = ((q > P.min(0) - m) & (q < P.max(0) + m)).all(-1)
    n, d = q[near], np.full(near.sum(), 1e9)
    for a, b, g, h in zip(P[:-1], P[1:], H[:-1], H[1:]):
        e = b - a
        k = np.clip((n - a) @ e / (e @ e + 1e-9), 0, 1)
        d = np.minimum(d, np.linalg.norm(n - a - k[:, None] * e, axis=1) - g - (h - g) * k)
    out[near] = spread(n, d, soft)
    return out


def bolts(c, q, lines, col, glow, w=3.6, wide=7):
    """Lightning painted on a fin or a side: a soft glow, then the bright bolt. Side branches (any line after the first) are thinner."""
    for i, pts in enumerate(lines):
        k = 1 if i == 0 else .72
        c = mix(c, hexc(glow), zigzag(q, pts, (w * k + 2, w * k), wide) * .65)
    for i, pts in enumerate(lines):
        c = mix(c, hexc(col), zigzag(q, pts, ((w if i == 0 else w * .75), .7)))
    return c


def storm_swordfish():
    # It arches like a leaping wave: its bill points down and its tail hangs.
    ink = "14105e"
    # the body runs on into the tail as a thin stalk, and out into the bill; the point of the bill is a needle of its own (below)
    outline = [(72, 344), (64, 322), (61, 298), (62, 270), (70, 235), (88, 198), (120, 163), (170, 138), (230, 130), (290, 137), (340, 153), (385, 176), (412, 205), (446, 237), (478, 262), (490, 271), (488, 276), (474, 269), (446, 256), (424, 250), (404, 250), (384, 254), (345, 253), (312, 244), (265, 230), (210, 224), (160, 230), (118, 250), (96, 276), (86, 300), (80, 322), (76, 344)]
    mid = [(74, 344), (73, 314), (74, 275), (92, 230), (135, 193), (185, 178), (245, 178), (300, 190), (350, 208), (400, 226), (446, 247), (489, 273)]
    f = Arc("storm-swordfish", ink, mid, 98, [(0, .50), (.08, .60), (.3, .70), (.55, .76), (.70, .82), (1, 1.0)], 1.3, 5.2, outline=outline, keep=.26, long=1.04, ends=(.10, .07), spine=(.52, 12, 8), glide=.45, blink=3.3, bob=.12)
    vein = [[(311, 200), (290, 178), (258, 166), (232, 165), (218, 171), (198, 171), (180, 185), (155, 188), (140, 199), (120, 203), (110, 220), (88, 240)], [(258, 166), (243, 151), (212, 146)], [(246, 154), (239, 142)],
            [(200, 171), (185, 162), (157, 166)], [(291, 180), (281, 161)], [(288, 182), (257, 185)], [(224, 170), (210, 188)], [(182, 185), (167, 201)], [(155, 188), (138, 183)], [(144, 198), (140, 209)], [(113, 216), (112, 227)]]

    def colour(q, v, p):
        c = fade(v, [(0, "c9a6f0"), (.16, "d8bcf8"), (.32, "8f86ee"), (.46, "2f55e6"), (.66, "2434c6"), (.86, "3418a0"), (1, "4a22b8")])
        L, deep, _ = scales(q, 19, 20)
        c = mix(c, hexc("7fa8ff"), L * step(.25, .4, v) * step(.95, .8, v) * .22 * step(330, 305, q[..., 0]))
        c = bolts(c, q, vein, "ffe98a", "2f8cff", 3.8, 6)
        c = mix(c, fade(v, [(0, "3a1cb4"), (.5, "2412a0"), (1, "1c0c86")]), step(236, 292, q[..., 1]) * step(130, 104, q[..., 0]))
        head = region(q, [(318, 196), (330, 176), (352, 168), (392, 186), (420, 214), (520, 280), (520, 300), (400, 262), (330, 256), (316, 226)], 3)
        c = mix(c, fade(v, [(0, "ead2f4"), (.3, "f8e6f2"), (.52, "e2c6fa"), (.72, "8a62e0"), (1, "3a1ca8")]), head)
        bill = step(404, 432, q[..., 0])
        c = mix(c, fade(v, [(0, "bda8f4"), (.42, "e6dcff"), (.60, "56c4fa"), (1, "2450d8")]), bill)
        c = gill(c, q, [(352, 172), (328, 186), (318, 208), (322, 230), (338, 246)], "d9b8ff", "24128a", 3.2)
        return mix(c, hexc("2a1690"), stroke(q, [(338, 176), (322, 192), (315, 214), (320, 234), (336, 250)], [1, 3.4, 3.8, 3.4, 1], 1.2))  # the ring behind its cheek
    m = f.jaw([(374, 216, 1), (388, 227), (400, 233), (408, 238, 1), (408, 243, 1), (398, 246), (386, 243), (377, 232)], .30, small=1.0, smile=.0, meet=.85, depth=.085, seam=None, lick=(.32, .30))
    f.body(colour, m, shine=[(340, 160, 6), (322, 152, 4), (362, 170, 3)], tongue="ff6474", inside="6a0c2c", tris=3400)

    def blade(lines, centre, n, **more):
        over = lambda c, q, d, a: bolts(mix(c, hexc("7a2ae0"), step(.08, .28, a) * step(.62, .36, a) * .5 * (.5 + .5 * np.sin(q[..., 0] * .05 + q[..., 1] * .11))), q, lines, "eafcff", "38b8ff")
        return f.rays([(0, "1c0c86"), (.28, "2a10a4"), (.50, "2c26cc"), (.67, "2468f4"), (.82, "22b4fc"), (.94, "4fe6ff"), (1, "a8f8ff")], centre, int(n * 1.8), over=over, streak="120a66", k=.5, w=.09, light="5c8cff", far=1.14)
    back = dict(whole=True, count=3, points=40, deg=5, sharp=100)
    f.T.at = f.T.trees[0].query(np.array((74, 304)) * (f.T.k, -f.T.k))[1]  # the tail bends toward the middle of its two tips
    tips = (np.mean([w[:2] for w in f.T([(14, 464), (68, 484)])], 0) - np.mean([w[:2] for w in f.T([(62, 304), (86, 304)])], 0)) * 1.34
    f.T.at = None
    f.fin("tail", "Tail", blade([[(66, 322), (57, 334), (44, 335), (38, 349), (48, 367), (38, 383), (35, 400), (17, 452)], [(38, 350), (20, 367)], [(48, 367), (52, 376)]] + [[(84, 324), (97, 338), (93, 356), (108, 376), (92, 410), (95, 428), (74, 474)], [(108, 376), (124, 394)], [(92, 410), (100, 402)]], (74, 280), 12), "tail", points=64, sharp=110, count=3, grow=1.34, thick=.20, deep=.20, tip=tuple(tips), swing=lambda e: (lambda i: [(Z, 14, 1, 0, 2.5 + .6 * i)]))
    f.fin("dorsal1", "Fin", blade([[(363, 157), (345, 137), (342, 120), (310, 92), (315, 70), (285, 42), (263, 38), (248, 25), (200, 18)], [(308, 92), (272, 79)], [(343, 137), (326, 126)], [(285, 42), (266, 24)]], (400, 210), 16), points=48, grow=1.20, **{k: v for k, v in back.items() if k != "points"})
    f.fin("dorsal2", "Crown", blade([[(278, 127), (262, 112), (256, 98), (220, 87), (203, 63), (172, 61), (150, 52), (100, 57)], [(203, 63), (178, 48)], [(220, 87), (195, 90)], [(262, 112), (250, 108)]], (330, 200), 16), pair=(.10, 9), grow=1.22, **back)
    f.fin("dorsal3", "FinB", blade([[(222, 126), (200, 114), (168, 115), (147, 101), (110, 102), (62, 122)], [(168, 115), (142, 123)], [(147, 101), (134, 93)]], (300, 180), 16), grow=1.20, **back)
    f.fin("dorsal4", "CrownB", blade([[(148, 149), (105, 149), (80, 158), (36, 188)], [(112, 149), (92, 145)]], (230, 170), 14), pair=(.07, 11), small=True, grow=1.15, deep=.17, **{**back, "points": 32})
    f.fin("dorsal5", "FinC", blade([], (150, 150), 10), small=True, grow=1.3, **{**back, "points": 26, "count": 1})
    f.fin("pectoral2", "Belly", blade([], (330, 230), 14), "side", small=True, points=32, sharp=100, side=(.93, -.30, 0), tilt=-.42, grow=1.12)
    f.fin("pectoral1", "Side", blade([[(305, 224), (280, 244), (262, 250), (240, 279), (212, 285), (162, 325)], [(262, 248), (238, 251)], [(240, 279), (232, 292)]], (345, 205), 16), "side", points=46, sharp=100, tilt=-.30, grow=1.12)
    # the needle
    s, rig, box = f.s, f.s.rig, f.spot(True)
    s.sheet.paint(0, box, lambda u, v: mix(fade(v, [(0, "bda8f4"), (.42, "e6dcff"), (.60, "56c4fa"), (1, "2450d8")]), hexc("8ff0ff"), step(.45, 1, u) * .6))
    a, e = (np.array((x, 0, z)) for x, z in (f.T.one(462, 257), f.T.one(536, 306)))
    d = (e - a) / np.linalg.norm(e - a)
    up = np.cross(d, (0, 1, 0)) * np.sign(np.cross(d, (0, 1, 0))[2])
    turn = np.linspace(0, 2 * PI, 9)
    for grow, dark in ((0, False), (.03, True)):
        rows = [[a + (e - a) * k + d * grow * 2.2 * (k == 1) + (up * -math.cos(g) + np.array((0, 1, 0)) * math.sin(g)) * (r_ + grow * (1 - .35 * k)) * (k < 1) for g in turn] for k, r_ in ((0, .058), (.35, .046), (.7, .024), (1, 0))]
        U = np.repeat(np.array([[.03], [.35], [.7], [.97]]), 9, 1)
        V = np.repeat([(1 - np.cos(turn)) / 2 * .94 + .03], 4, 0)
        rig.grid(np.array(rows), U * 0 + .5 if dark else U, V * 0 + .5 if dark else V, 0, ink_box(1) if dark else box, flip=dark, weigh=lambda *_: {"Body": 1.0})
    f.eyes()
    return f.done()


def blossom(c, q, x, y, r, turn=0.0, rim="a3134a", w=2.0):
    """A cherry blossom painted flat: five notched petals, five gold stamens and a gold heart."""
    near = (np.abs(q - (x, y)) < r * 1.2).all(-1)
    if not near.any():
        return c
    n = q[near] - (x, y)
    d, g = np.hypot(n[:, 0], n[:, 1]) / r, np.arctan2(n[:, 0], -n[:, 1]) - math.radians(turn)
    e = np.abs((g / (2 * PI / 5) + .5) % 1 - .5) * 2  # 0 in the middle of a petal, 1 between two
    edge = .50 + .50 * np.sqrt(np.clip(1 - e ** 2.4, 0, 1)) - .13 * step(.17, 0, e)
    s = w / r
    k = mix(np.ones((len(n), 3)) * hexc("ffd9e2"), hexc("ffeef0"), step(.45, .85, d))
    k = mix(k, hexc("f58fb4"), step(.42, .12, d) * .8)
    k = mix(k, hexc("f3a3bd"), step(.13, .03, e) * step(.2, .35, d) * step(.85, .6, d) * .5)
    k = mix(k, hexc(rim), step(edge - s * 1.3, edge - s * .7, d))
    k = mix(k, hexc(rim), step(1 - .10 / np.maximum(d, .1), 1 - .04 / np.maximum(d, .1), e) * step(.2, .3, d) * .75)
    stem = np.abs(((g / (2 * PI / 5)) % 1) - .5) * d * 2 * PI / 5
    k = mix(k, hexc("d98a10"), step(.032, .015, stem) * step(.42, .38, d))
    a = (np.round(g / (2 * PI / 5) - .5) + .5) * 2 * PI / 5
    k = mix(k, hexc("f2ae1c"), step(.075, .05, np.hypot(d * np.sin(g) - .40 * np.sin(a), d * np.cos(g) - .40 * np.cos(a))))
    k = mix(k, hexc("d98a10"), step(.185, .165, d))
    k = mix(k, hexc("ffc62e"), step(.155, .13, d))
    old = c[near]
    c[near] = mix(old, k, step(edge + s * .5, edge - s * .2, d))
    return c


def sakura_bream():
    # Its body curves down into a tail of long petals.
    ink = "7a0c36"
    mid = [(174, 322), (174, 292), (190, 250), (222, 208), (268, 172), (322, 147), (375, 128), (420, 118), (464, 110)]
    f = Arc("sakura-bream", ink, mid, 92, [(0, .50), (.25, .52), (.5, .58), (.75, .66), (1, .78)], .95, 4.2, keep=.28, long=1.0, ends=(.10, .24), spine=(.55, 14), glide=.35, blink=3.4, bob=.15)
    # the layers on its back reach under each other and down into the body, so no gap opens between them when it moves
    more = {"dorsal2": [(345, 72), (325, 50), (305, 44), (270, 36), (235, 45), (217, 47), (205, 35), (197, 55), (205, 74), (225, 86), (258, 98), (285, 100)],
            "dorsal3": [(300, 88), (285, 70), (240, 70), (200, 69), (163, 75), (175, 88), (128, 95), (98, 118), (85, 138), (120, 136), (106, 150), (150, 162), (190, 162), (218, 160), (246, 134)],
            "dorsal4": [(240, 130), (215, 124), (150, 132), (110, 136), (85, 154), (60, 149), (41, 122), (27, 145), (29, 166), (42, 187), (24, 177), (28, 201), (50, 217), (90, 224), (71, 229), (95, 237), (125, 228), (160, 220), (192, 204)],
            "dorsal5": [(196, 196), (150, 204), (127, 217), (120, 245), (128, 263), (143, 280), (144, 262), (172, 244)]}
    more["pectoral1"] = [(385, 166), (393, 176), (397, 190), *f.parts["pectoral1"]["polygon"][2:-1], (374, 178), (378, 169)]  # a rounded root on the breast
    for k, P in more.items():
        f.parts[k] = {**f.parts[k], "polygon": P}

    def colour(q, v, p):
        c = fade(v, [(0, "ffeee6"), (.16, "ffe4dc"), (.34, "ffbccb"), (.55, "f8769e"), (.8, "ea3f7a"), (1, "da2a68")])
        # soft round scales: each is pale near its free end and sinks into rose under the next one
        n = np.stack([p[..., 0] * 100, (.5 - v) * 150], -1)
        L, deep, who = scales(n, 38, 0)
        on = step(366, 340, q[..., 0] + (q[..., 1] - 130) * .1) * step(.0, .10, v) * step(1.0, .88, v)
        c = mix(c, fade(v, [(0, "ffd0cc"), (.35, "f580a2"), (.7, "cc1f5c"), (1, "b81850")]), step(.24, .0, deep) * on * .80)
        c = mix(c, fade(v, [(0, "fffaf2"), (.5, "ffdfe2"), (.75, "ff9dbb"), (1, "f56f9b")]), step(.14, .34, deep) * step(.85, .42, deep) * on * (.55 + .4 * who))
        face = region(q, [(362, 118), (372, 84), (400, 62), (432, 62), (500, 90), (500, 150), (440, 180), (396, 172), (370, 150)], 7)
        c = mix(c, fade(v, [(0, "fff2ea"), (.35, "ffe9e2"), (.6, "ffbccb"), (.82, "f26d99"), (1, "e24a80")]), face)
        plate = [(366, 106), (360, 124), (364, 145), (380, 160), (398, 166), (412, 165)]
        c = mix(c, hexc("e0507f"), stroke(q, [(x - 5, y + 2) for x, y in plate], [1, 4, 5, 5, 3, 1], 5) * .5)
        c = mix(c, hexc("96103f"), stroke(q, plate, [.4, 1.6, 2.0, 2.0, 1.3, .4]))
        c = mix(c, hexc("f58fae"), step(34, 6, np.hypot(q[..., 0] - 385, (q[..., 1] - 180) * 1.1)) * .75)  # a blush where the breast fin starts
        return blossom(c, q, 311, 160, 47, 0)
    m = f.jaw([(426, 117, 1), (438, 111), (450, 102), (530, 88, 1), (530, 136, 1), (458, 131), (444, 130), (433, 125)], .40, small=.74, lick=(.50, .55))
    m.steep, m.half_way = .85, (.5, .8)
    f.body(colour, m, shine=[(392, 60, 8), (376, 62, 5), (412, 62, 4)], lips="fff0ea", lipw=.065, tongue="ff7a72", inside="7a0c2c", tris=3000)

    def petal(flow, folds=(), flowers=(), lilac=.3, k=1.0, root=None):
        """A long petal: deep rose at the body, luminous cream at its tips. flow: curved streaks from the body out, in icon pixels.
        folds: where one petal lies over the next; the lower one is shaded along that line, on its right as the line runs."""
        def fn(q, d, a):
            c = fade(a, [(0, "d8265f"), (.16, "ea4781"), (.40, "fb7aa6"), (.64, "ffaec8"), (.84, "ffd9e0"), (1, "fff0ea")])
            c = mix(c, hexc("e6a0e2"), step(.45, .8, a) * step(.05, .16, d) * (.5 + .5 * np.sin(q[..., 0] * .05 + q[..., 1] * .06)) * lilac)
            for t in folds:
                t = np.array(t, float)
                w = np.gradient(t, axis=0)[:, ::-1] * (-1, 1)
                w /= np.linalg.norm(w, axis=1, keepdims=True)
                c = mix(c, hexc("d63a78"), stroke(q, t + w * 6 * k, 3.5 * k, 8 * k) * .55)
                c = mix(c, hexc("fffaf6"), stroke(q, t - w * 3.2 * k, [.6, *[1.8 * k] * (len(t) - 2), .6], 2.4) * .65)
                c = mix(c, hexc("c01f5c"), stroke(q, t, [.4, *[1.1 * k] * (len(t) - 2), .5]) * .9)
            for t in flow:
                t = np.array(t, float)
                w = np.gradient(t, axis=0)[:, ::-1] * (-1, 1)
                w /= np.linalg.norm(w, axis=1, keepdims=True)
                n = np.linspace(0, 1, len(t))
                c = mix(c, hexc("fff4f2"), stroke(q, t + w * 6 * k, (1 + 3 * np.sin(n * PI)) * k, 4 * k) * step(.12, .4, a) * .55)
                c = mix(c, hexc("e8437c"), stroke(q, t, (.5 + 2.0 * np.sin(np.clip(n + .15, 0, 1) * PI)) * k, 2.0 * k) * step(1.05, .6, a) * .95)
            if root:  # it starts in the colour of the skin around it
                c = mix(c, hexc(root), step(.20, .02, a) * .9)
            for x, y, r, g in flowers:
                c = blossom(c, q, x, y, r, g)
            return mix(c, hexc(ink), 1 - step(.040, .055, d + .2 * step(.15, .06, a)))  # no dark edge where it grows out of the body
        return fn
    flow = lambda wide, high, lag, n: (lambda e: (lambda i: [ripple(n, wide, .8, lag, .7)(i), ripple(n, high, .8, lag + 1.1, .9, Y)(i), ripple(n, e * high * .7, .5, lag, .6, X)(i)]))
    f.fin("tail2", "Tail", petal([[(160, 314), (112, 334), (72, 362), (36, 392)], [(160, 318), (120, 348), (84, 382), (54, 424)], [(166, 335), (146, 400), (116, 442), (110, 478)], [(168, 345), (155, 410), (138, 455), (142, 488)], [(170, 350), (164, 410), (156, 455), (165, 484)]],
                                  [[(78, 418), (118, 402), (146, 368), (164, 322)]], [(123, 378, 31, 0)]), "tail", points=84, count=4, sharp=105, grow=1.26, swing=flow(34, 10, 2.2, 4), tip=None)
    f.fin("tail1", "Plume", petal([[(158, 294), (125, 278), (90, 266), (50, 270)], [(158, 299), (120, 289), (82, 283), (42, 293)], [(158, 304), (118, 304), (76, 304), (38, 318)]]), "tail", points=56, count=4, small=True, sharp=105, grow=1.24, pair=(.05, 16), swing=flow(36, 14, 2.4, 4))
    f.fin("tail3", "PlumeB", petal([[(172, 318), (208, 344), (258, 368), (302, 404)], [(168, 322), (195, 358), (245, 392), (298, 424)], [(170, 380), (192, 424), (232, 442)]], [[(166, 340), (180, 388), (228, 414), (276, 428)]]), "tail", points=70, count=4, sharp=105, grow=1.28, pair=(.05, -16),
          swing=flow(36, 14, 2.0, 4))
    crest = dict(whole=True, sharp=105, grow=1.14)
    f.fin("dorsal4", "Fin", petal([[(212, 146), (160, 152), (110, 156), (44, 158)], [(210, 156), (150, 168), (95, 178), (40, 194)], [(196, 186), (150, 204), (104, 226)]], [[(102, 222), (128, 192), (168, 172), (212, 164)]]), points=70, count=4, pair=(.10, 6), swing=flow(20, 14, 1.4, 4), **crest)
    f.fin("dorsal3", "Crown", petal([[(284, 84), (230, 82), (180, 92), (104, 124)], [(278, 94), (225, 97), (172, 114), (108, 140)], [(262, 110), (225, 134), (190, 152)]], [[(180, 128), (215, 113), (262, 98)]], [(150, 137, 23, 0)]), points=58, count=3, small=True, pair=(.12, 12), swing=flow(14, 12, 1.2, 3), **crest)
    f.fin("dorsal2", "CrownB", petal([[(322, 60), (280, 48), (240, 54), (204, 62)], [(316, 70), (270, 64), (228, 72)]], (), [(277, 67, 23, 0)], k=.8), points=44, count=3, small=True, pair=(.15, 14), swing=flow(12, 10, 1.0, 3), **crest)
    f.fin("dorsal1", "CrownC", petal([[(374, 48), (342, 34), (310, 27), (286, 28)], [(368, 54), (332, 44), (294, 42)]], k=.8), points=38, count=2, small=True, deg=6, **crest)
    f.fin("dorsal5", "FinB", petal([[(180, 210), (150, 224), (136, 245), (140, 270)]], k=.8), points=30, count=2, small=True, deg=8, **crest)
    f.fin("belly2", "FinC", petal([[(272, 246), (246, 262), (236, 284), (246, 314)], [(262, 247), (232, 262), (224, 284)]], k=.8), "down", points=38, count=2, small=True, sharp=105, grow=1.08)
    f.fin("belly1", "Belly", petal([[(311, 240), (284, 262), (288, 300), (314, 332)], [(304, 242), (270, 266), (268, 296), (296, 322)]], k=.8), "pelvic", points=44, small=True, sharp=105, tilt=.55, grow=1.12)
    f.fin("pectoral2", "Wing", petal([[(372, 186), (342, 215), (338, 250), (358, 285), (380, 324)], [(364, 190), (328, 222), (326, 246)]], lilac=.6), "side", root=[(366, 200), (380, 198)], points=46, count=2, small=True, sharp=105, grow=1.08, side=(.98, -.10, 0), tilt=-.62)
    f.fin("pectoral1", "Side", petal([[(388, 186), (408, 216), (440, 244), (464, 272)], [(384, 188), (396, 224), (426, 262), (450, 300)], [(380, 190), (380, 228), (404, 266), (434, 294)], [(376, 192), (362, 224), (376, 260), (398, 284)]], root="f9a3b8"), "side", root=[(376, 196), (392, 194)], points=60, count=3, sharp=105, grow=1.16, side=(.98, .14, 0), tilt=-.45)
    f.eyes()
    return f.done()


def phoenix_fish():
    """It replaces the first phoenix. Feathers of flame in layers, a scaled body that curves down into the tail, plumes behind the cheeks."""
    ink = "6e1212"
    mid = [(236, 352), (250, 322), (272, 288), (302, 254), (338, 228), (380, 208), (430, 194), (488, 180)]
    f = Arc("phoenix-fish", ink, mid, 92, [(0, .56), (.25, .62), (.5, .70), (.72, .78), (1, .80)], .68, 4.6, keep=.45, long=1.06, ends=(.10, .36), spine=(.60, 14, 4), glide=.45, blink=3.5, bob=.14, mouth=(.76, .3, 1.6),
            outline=[(222, 340), (226, 312), (240, 280), (260, 244), (284, 204), (308, 172), (334, 151), (370, 139), (408, 134), (438, 138), (458, 147), (474, 157), (487, 169), (493, 187), (490, 208), (479, 230), (453, 252), (420, 269), (386, 282), (348, 308), (308, 336), (272, 354), (244, 366), (228, 358)])
    f.parts.update({n: {"polygon": P, "root": R} for n, P, R in (
        ("plume top", [(292, 182), (284, 154), (268, 128), (245, 108), (215, 97), (180, 90), (150, 76), (125, 61), (110, 42), (98, 9), (82, 34), (76, 60), (84, 90), (102, 116), (130, 136), (165, 158), (210, 186), (245, 222), (266, 238)], [(290, 178), (266, 236)]),
        ("plume middle", [(288, 172), (250, 142), (200, 126), (150, 118), (112, 120), (88, 111), (65, 88), (57, 106), (61, 126), (76, 149), (102, 168), (76, 169), (54, 156), (36, 129), (22, 146), (20, 171), (32, 200), (55, 219), (85, 227), (122, 226), (170, 232), (225, 238), (264, 240)], [(286, 176), (264, 238)]),
        ("plume low", [(282, 196), (240, 194), (190, 200), (150, 210), (124, 228), (92, 239), (56, 243), (76, 262), (105, 273), (135, 277), (174, 267), (156, 292), (184, 294), (214, 284), (240, 266), (262, 246)], [(280, 200), (262, 244)]),
        ("back fin", [(322, 152), (318, 125), (305, 100), (285, 84), (260, 74), (243, 58), (236, 40), (226, 20), (209, 34), (200, 56), (204, 84), (188, 70), (180, 54), (170, 36), (156, 50), (152, 74), (166, 102), (220, 134), (282, 180)], [(318, 156), (284, 190)]),
        ("under fin", [(262, 240), (228, 268), (206, 288), (194, 309), (222, 304), (244, 286), (256, 268)], [(262, 244), (246, 280)]),
        ("crest", [(414, 142), (406, 119), (390, 104), (366, 97), (352, 88), (342, 79), (334, 92), (337, 110), (350, 122), (362, 131), (352, 143), (344, 154), (372, 152)], [(350, 149), (412, 142)]),
        ("ruff", [(374, 158), (344, 161), (318, 157), (291, 143), (300, 161), (318, 172), (290, 168), (260, 145), (262, 166), (274, 181), (292, 190), (262, 196), (226, 188), (236, 204), (256, 214), (288, 215), (254, 227), (282, 235), (312, 228), (338, 212), (358, 200), (372, 190)], [(372, 164), (366, 192)]),
        ("breast", [(390, 254), (366, 257), (332, 267), (300, 280), (272, 295), (248, 315), (290, 315), (326, 318), (352, 308), (374, 291), (388, 272)], [(382, 258), (380, 276)]),
        ("hanging", [(388, 272), (393, 300), (391, 335), (378, 366), (355, 392), (325, 408), (298, 409), (278, 398), (300, 390), (314, 374), (322, 356), (305, 369), (284, 371), (292, 352), (302, 335), (320, 314), (350, 290)], [(362, 284), (386, 274)]),
        ("tail top", [(232, 322), (205, 332), (182, 322), (160, 300), (135, 278), (105, 266), (75, 265), (45, 278), (24, 298), (12, 324), (36, 307), (62, 300), (86, 308), (106, 325), (128, 345), (165, 366), (205, 368), (246, 360)], [(230, 326), (244, 358)]),
        ("tail", [(234, 332), (200, 350), (160, 350), (130, 337), (105, 325), (80, 320), (56, 326), (34, 346), (56, 350), (32, 366), (16, 394), (14, 420), (27, 442), (49, 453), (46, 430), (53, 412), (70, 400), (95, 397), (125, 405), (165, 404), (210, 392), (250, 364)], [(232, 334), (250, 362)]),
        ("tail low", [(256, 358), (252, 385), (251, 410), (241, 440), (221, 462), (190, 475), (154, 471), (166, 454), (138, 461), (117, 479), (106, 502), (89, 488), (82, 460), (88, 430), (104, 410), (128, 396), (165, 384), (205, 366), (236, 344)], [(236, 346), (256, 360)]))})
    rig = f.s.rig
    rig.move["burst"] = [.35, 1.12]  # a few strong strokes, then it glides
    # One wave runs from the head to the tips. turns[bone] is where that bone points against the way it swims: so many degrees, so
    # late (radians) after the head. Every bone only gets what differs from the one before it.
    wave = lambda deg, late: deg * np.exp(-1j * late)
    turns = {"Body": wave(3.5, 0), "Spine1": wave(5, 1.0), "Spine2": wave(10, 1.5), "Spine3": wave(16, 2.0), "Spine4": wave(22, 2.45)}
    move = lambda d, ax=Z: (list(map(float, ax)), float(abs(d)), 1, 0.0, float(-np.angle(d)), 0.0)
    for up, b_ in zip([None, "Body", "Spine1", "Spine2", "Spine3"], [b for b in rig.bones if b["name"] in turns]):
        b_["swing"] = [move(turns[b_["name"]] - (turns[up] if up else 0))]
    rig.bones[0]["swing"] += [([1.0, 0, 0], 4, 1, 0, .9, 0), ([0, 1.0, 0], 2.5, 0, .8, 0, 0), ([0, 1.0, 0], 2.0, 2, 0, 1.2, 0)]
    rig.bones[0]["slide"].append([[0, 0, 1], .05, 2, 0, .4])

    def trail(part, yaw, late, lag, lift=(), rise=1.0, drift=0):
        """A long fin that is drawn along: bone i points yaw[i] degrees off, `lag` later than the one before, after the body part it
        grows on; lift does the same up and down. drift: a slow stir of its own, so it still flows when the fish glides."""
        x, z = f.T.one(*np.mean(f.parts[part]["root"], 0))
        w = rig.skin(np.array((x, 0, z), float))
        a = [turns[max(w, key=w.get)]] + [wave(d, late + lag * i) for i, d in enumerate(yaw)]
        h = [0] + [wave(d, late + rise + lag * i) for i, d in enumerate(lift)]
        return lambda q: (lambda i: [move(a[i + 1] - a[i])] + ([move(h[i + 1] - h[i], Y)] if lift else [])
                          + ([(X, q * drift * (.5 + .3 * i), 0, 1.7, .9 * i, 0.0), (Y, drift * (.5 + .3 * i), 0, 1.3, 1 + .9 * i, 0.0)] if drift else []))

    turn = lambda m: ([float(k) for k in m[0]], float(m[1]), m[2], m[3], float(m[4]), float((*m, 0)[5]))

    def colour(q, v, p):
        x, y = q[..., 0], q[..., 1]
        along = x - (y - 300) * .55  # further from the tail
        c = fade(along, [(215, "d8210f"), (290, "f0480f"), (350, "ff7d12"), (400, "ff9a1c")])
        c = mix(c, hexc("ffb636"), step(.34, .10, v) * step(225, 300, along) * .75)
        # scales that open toward the tail, each lit at its free end and sinking into red under the next
        n = np.stack([p[..., 0] * 100, (.5 - v) * 150], -1)
        ring, deep, who = scales(n, 38, 0, .06)
        on = step(388, 372, x + np.abs(y - 215) * .10)
        c = mix(c, fade(along, [(215, "a81010"), (300, "c42408"), (380, "e04a06")]), step(.26, .02, deep) * on * .85)
        c = mix(c, fade(along, [(215, "ff5a1e"), (290, "ff8a22"), (360, "ffbe36")]), step(.16, .32, deep) * step(.86, .46, deep) * on * (.55 + .35 * who))
        c = mix(c, hexc("8e1410"), ring * on * .8)
        face = region(q, [(330, 120), (420, 100), (540, 120), (540, 260), (430, 300), (398, 272), (376, 246), (364, 216), (367, 186), (350, 166)], 2)
        skin = fade(v, [(0, "ffc48a"), (.16, "ffd48c"), (.24, "ffe3a6"), (.44, "ffe09a"), (.56, "ffb63a"), (.68, "ff8420"), (.84, "fb6a1a"), (.93, "ffb45c"), (1, "ffe9b8")])
        skin = mix(skin, fade(v, [(0, "ffcf90"), (.35, "ffe4ae"), (.55, "ffc85a"), (.75, "ffa23a"), (1, "ff9030")]), step(448, 476, x))  # no pale ridge down to the nose
        c = mix(c, skin, face)
        c = mix(c, hexc("ffc21e"), region(q, [(364, 196), (380, 190), (400, 206), (398, 232), (384, 240), (368, 226)], 4) * .8)
        c = mix(c, hexc("8e1810"), stroke(q, [(370, 188), (363, 210), (370, 234), (388, 250), (412, 256)], [.5, 1.8, 2.3, 1.8, .4]))
        return c
    m = f.jaw([(440, 204, 1), (452, 193), (466, 182), (560, 146, 1), (560, 196, 1), (480, 219), (463, 223), (448, 215)], .34, small=.58, smile=.055, meet=.86, seam=(-.065, -.005), lick=(.36, .34))
    m.steep, m.half_way = .85, (.5, .8)
    f.body(colour, m, shine=[(366, 152, 5), (378, 149, 3)], lips="ffe2a2", lipw=.10, tongue="ff7a5c", inside="6e1212", tris=4000, step_=.031)

    HOT = [("c8140e", .00), ("ef3410", .20), ("ff6a10", .34), ("ff9c0c", .44), ("ffbe22", .54), ("ffd940", .64), ("ffe98e", .84)]

    def feathers(*ways, shift=0.0, folds=(), rootcol=None, edge=.066, pale=.9, cols=HOT, far=1.0):
        """The paint of a sheet of flame feathers. ways: the middle of each feather from its root to its tip, and its half width, in icon
        pixels. The colours change in crisp steps along a feather, and each step ends in tongues that point to the tip.
        shift: hotter (paler) from the root on. folds: dark lines where one feather lies over the next."""
        L = []
        for pts, w in ways:
            C = curve_line(pts, 60)
            g = np.gradient(C, axis=0)
            L.append((C, g / np.linalg.norm(g, axis=1, keepdims=True), w, cKDTree(C)))

        def fn(q, d, a):
            best, t, s = np.full(q.shape[:-1], 1e9), np.zeros(q.shape[:-1]), np.zeros(q.shape[:-1])
            for C, g, w, tree in L:
                i = tree.query(q)[1]
                o = q - C[i]
                across = (o[..., 0] * g[i][..., 1] - o[..., 1] * g[i][..., 0]) / w  # above it: positive, for one that points left
                full = np.linalg.norm(o, axis=-1) / w
                new = full < best
                best, t, s = np.where(new, full, best), np.where(new, i / 59, t), np.where(new, across, s)
            c = np.ones(q.shape[:-1] + (3,)) * hexc(cols[0][0])
            for k, (col, at) in enumerate(cols[1:]):
                e = s * (.85 + .3 * (k % 2)) + .37 * k + 1.1 * np.sin(1.7 * k)
                r = np.abs(e % 1 - .5) * 2  # 1 between two tongues, 0 on the middle of one
                u = t * far + shift + .10 * s * s - .17 * (1 - r) ** 1.3 - .05 * np.sin(3 * s + k * 2)
                c = mix(c, hexc(col), step(-.010, .012, u - at + .06))
            glow = step(.30, .55, t + shift)
            c = mix(c, hexc("fffbd0"), step(.150, .125, d) * step(edge, edge + .02, d) * step(.15, .5, s) * glow * pale)
            for F in folds:
                c = mix(c, hexc("9c1410"), stroke(q, F, [.4, *[2.0] * (len(F) - 2), 3.2]))
            if rootcol:
                c = mix(c, hexc(rootcol), step(.22, .04, a))
            line_ = edge * (.45 + .55 * step(.16, .42, a))
            return mix(c, hexc(ink), 1 - step(line_ * .86, line_ * 1.12, d + .2 * step(.10, .04, a)))
        return fn

    def put(part, name, box, paint, *kind, **o):
        f.free.insert(0, box)
        o = {"sharp": 100, "grow": 1.0, **o}
        f.fin(part, name, paint, *kind, **o)
    put("back fin", "Fin", (800, 768, 224, 144), feathers(([(306, 162), (290, 118), (252, 88), (222, 60), (222, 26)], 26), ([(290, 172), (240, 130), (190, 98), (166, 70), (170, 40)], 26), shift=-.10, cols=[("c0140e", 0), ("e8260f", .30), ("fb4a12", .52), ("ff7c14", .70), ("ffa722", .84)], pale=.5, folds=[[(270, 160), (236, 118), (206, 88)]]),
        whole=True, points=46, count=4, swing=lambda q: (lambda i: [ripple(4, 24, .75, 1.3, .9, X)(i), ripple(4, 9, .75, 2.2, .9, Y)(i), (Y, 1.5 + .8 * i, 0, 1.4, .8 * i)]))
    put("plume top", "Plume", (0, 768, 256, 256), feathers(([(276, 208), (240, 160), (180, 122), (120, 96), (92, 60), (97, 14)], 27), shift=-.09, pale=1), whole=True, points=50, count=4, pair=(.10, 7), swing=trail("plume top", (9, 15, 22, 30), 1.6, .5, (3, 7, 11, 15), 1.2, 2.5))
    put("plume middle", "PlumeB", (512, 768, 288, 176), feathers(([(276, 200), (215, 160), (150, 146), (95, 140), (68, 118), (64, 94)], 23), ([(274, 212), (210, 200), (140, 196), (70, 194), (34, 170), (35, 134)], 26), shift=-.06, folds=[[(230, 186), (170, 176), (102, 168)]]),
        whole=True, points=56, count=4, pair=(.14, 12), swing=trail("plume middle", (9, 16, 24, 32), 1.7, .5, (3, 6, 10, 14), 1.4, 2.5))
    put("plume low", "PlumeC", (0, 256, 256, 144), feathers(([(268, 218), (210, 216), (160, 230), (110, 254), (62, 245)], 22), ([(262, 236), (230, 250), (200, 270), (160, 289)], 17), shift=.04, folds=[[(238, 230), (206, 246), (174, 267)]]),
        whole=True, points=44, count=4, pair=(.17, 10), swing=trail("plume low", (9, 16, 24, 32), 1.8, .5, (2, 5, 8, 12), 1.6, 2.5))
    put("under fin", "FinB", (0, 672, 96, 96), feathers(([(254, 262), (226, 284), (198, 306)], 16), cols=[("c0140e", 0), ("e8260f", .35), ("fb4a12", .8)], pale=0), whole=True, points=16, count=1, deg=6)
    put("tail", "Tail", (256, 768, 256, 256), feathers(([(240, 350), (190, 366), (130, 362), (70, 366), (34, 396), (34, 430), (46, 448)], 27), ([(238, 342), (170, 354), (110, 338), (70, 332), (38, 345)], 13), shift=.03), "tail", points=60, count=5, swing=trail("tail", (25, 28, 31, 35, 40), 2.8, .46, (2, 4, 7, 10, 13), .8, 2.5))
    put("tail top", "TailB", (0, 400, 256, 112), feathers(([(238, 342), (196, 346), (150, 318), (104, 286), (60, 283), (16, 320)], 19), shift=-.03), "tail", points=44, count=4, pair=(.04, 13), swing=trail("tail top", (25, 28, 33, 40), 2.75, .5, (3, 6, 10, 14), .9, 2.5))
    put("tail low", "TailC", (0, 512, 128, 160), feathers(([(246, 354), (212, 388), (160, 414), (112, 440), (104, 498)], 28), ([(250, 356), (236, 410), (206, 450), (160, 470)], 20), shift=.05, folds=[[(226, 398), (200, 432), (166, 455)]]),
        "tail", points=52, count=4, pair=(.05, -13), swing=trail("tail low", (25, 28, 33, 40), 2.9, .5, (3, 6, 10, 14), .9, 2.5))
    put("crest", "Crown", (672, 944, 96, 80), feathers(([(396, 142), (372, 118), (348, 104), (342, 82)], 17), shift=.30, edge=.055), points=28, count=2, deg=5)
    put("ruff", "Ruff", (800, 912, 224, 112), feathers(([(372, 172), (330, 168), (294, 146)], 9), ([(370, 178), (310, 180), (276, 168), (262, 148)], 11), ([(368, 186), (300, 200), (260, 204), (230, 190)], 12), ([(366, 190), (330, 212), (296, 224), (258, 227)], 12), edge=.034, far=1.25,
        cols=[("fb7a1c", 0), ("ff9a20", .22), ("ffc22c", .38), ("ffe860", .52), ("fff6b4", .70), ("fffbe0", .92)], folds=[[(350, 172), (334, 173), (318, 172)], [(340, 186), (316, 190), (292, 190)], [(334, 202), (312, 210), (288, 215)]]),
        "side", points=48, count=2, side=(.95, -.24, 0), tilt=-.12, thick=.10, swing=None, deg=5)
    put("breast", "Side", (512, 944, 160, 80), feathers(([(384, 266), (340, 284), (296, 300), (252, 314)], 18), shift=.26, edge=.055), "side", root=[(386, 250), (380, 262)], points=34, count=3, side=(.78, -.60, .02), tilt=-.25)
    put("hanging", "Wing", (128, 512, 128, 160), feathers(([(376, 280), (366, 330), (340, 376), (284, 399)], 22), ([(372, 282), (340, 322), (314, 346), (288, 369)], 17), shift=.20, folds=[[(356, 312), (336, 338), (322, 356)]]), "side", root=[(366, 276), (386, 268)], points=46, count=3, side=(1, -.10, 0), tilt=-.50)
    for b_ in rig.bones:
        n, e, i = b_["name"][:4], 1 if b_["name"][4:5] == "L" else -1, int(b_["name"][-1]) - 1 if b_["name"][-1].isdigit() else 0
        if n == "Side":
            b_["swing"] = [turn(q) for q in (((0, 0, e), 13 - 2 * i, 1, 0, .8 * i + (e < 0) * 1.6, 7 * (not i)), ((-e, 0, 0), 11, 1, 0, 1.5 + .8 * i + (e < 0) * 1.6), (Y, 5, 1, 0, .6 + .8 * i + (e < 0) * 1.6))]
        elif n == "Wing":
            b_["swing"] = [turn(q) for q in (((e, 0, 0), 9, 1, 0, 1.8 + .7 * i + (e < 0) * .7), (Y, 7, 1, 0, 1.4 + .8 * i + (e < 0) * .7))]
    f.eyes(grow=1.10, turn=.45)
    # the water pushes the tall and the hanging fins back when it swims; on its picture they stand as on the icon. trail: how much
    # further they fold back while it glides. The far hanging fin reaches further forward, so both show.
    for name, live, more in (("Plume{}1", -20, -5), ("Plume{}2", -9, -4), ("PlumeB{}1", -13, -4), ("PlumeB{}2", -5, -3), ("PlumeC{}1", -5, -2), ("TailB{}1", -20, -3), ("Tail1", -8, 0), ("Fin1", -20, -8), ("Fin2", -10, -6), ("Fin3", -5, -5), ("Wing{}1", 5, 14), ("Wing{}2", 5, 9), ("Side{}1", 0, -6)):
        for b_ in rig.bones:
            if b_["name"] in (name.format("L"), name.format("R")):
                b_["live"], b_["trail"] = [0, live, 0], [0, more, 0]
    for b_ in rig.bones:
        if b_["name"] == "WingR1":
            b_["still"] = [0, -44, 0]
        elif b_["name"] == "WingL1":
            b_["still"] = [0, -12, 0]
    rig.extra = {**(rig.extra or {}), "flames": [q for q in f.s.flames if not q[0].startswith(("Ruff", "Crown"))]}
    return f.done()


SCULPTED = {**SCULPTED, "crystal-marlin": crystal_marlin, "storm-swordfish": storm_swordfish, "sakura-bream": sakura_bream, "phoenix-fish": phoenix_fish}
