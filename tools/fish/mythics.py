"""The sculpted Mythic fish, on top of the Rares. Its `SCULPTED` is the list the builds use."""
from rares import *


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


SCULPTED = {**SCULPTED, "crystal-marlin": crystal_marlin}
