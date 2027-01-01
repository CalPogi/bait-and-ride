"""Open sea fish of the base game: shoals, billfish, sharks and the odd shapes between them."""
from parts import *


def cod(sheet, cell):
    body = body5(-2.1, 1.75, [.22, .5, .78, .86, .62], [.22, .5, .72, .78, .56], [.14, .4, .62, .68, .56], nose=2.8, tail=5)
    dots = scatter(9, .010, .022, v=(.04, .52), t=(.08, .9))

    def skin(t, v, p):
        c = tones(v, "a8742c", "d6a24c", "fff2dc", .64, .14)
        c = mix(c, hexc("7a5a2c"), spots(t, v, dots, .15) * .85)
        c = mix(c, hexc("fff0d0"), band(v, .44 - .06 * np.sin(t * 3), .010, .010) * (1 - step(.66, .7, t)) * .9)
        return shade(gill(c, t, v, .69, "80602e", .8), v, .08)
    k = Kit(sheet, cell, body, skin, [fin("b8843a", "f0c880", "7a5a2c", None, 6), fin("c8984a", "f4d490", "80602e", None, 5), fin("c8a868", "f0e0c0")], 1.15, 2.8, (4, 15), 7, 4, mouth=(.45, .4, 1.8), blink=3.4, glide=.5, rings=16)
    k.crest("Fin", .56, .76, hump(.6), .6, m=7)
    k.crest("FinB", .34, .52, hump(.5), .6, m=7)
    k.crest("FinC", .32, .50, hump(.42), .6, m=7, bottom=True)
    k.crest("FinD", .14, .28, hump(.36), .6, m=5, bottom=True)
    k.tail(.95, 1.3, A, dip=.2)
    k.pecs(.58, -.15, .72, B)
    k.pecs(.64, -.62, .5, B, 14, 1, .9, (-.7, .35, -1), name="Belly", across=X, m=4)
    k.tube("Whisk", [(1.42, 0, -.45), (1.42, 0, -.7), (1.3, 0, -.9)], .06, C_, Y, 2, lambda i: [(Y, 12, 1, 0, .8 * i)], 5)
    return k.face((1.06, .2, .29), (1.6, -.2, .46, .34))


def sardine(sheet, cell):
    body = body5(-1.9, 1.7, [.2, .48, .7, .74, .6], [.2, .5, .76, .78, .58], [.12, .34, .52, .58, .5], nose=2.7, tail=5)

    def skin(t, v, p):
        c = tones(v, "2f6298", "74a8d4", "f4f9ff", .52, .2)
        c = scales(c, t, v, "5a8cc0", 14, 9, .4, t1=.64)
        c = mix(c, hexc("e6f1fb"), step(.66, .72, t) * step(.12, .3, v) * .9)
        c = mix(c, hexc("d8f0ff"), spots(t, v, [(.62, .1, .03, .035), (.52, .09, .03, .035), (.42, .09, .03, .035)]))
        return shade(c, v, .1, .05)
    k = Kit(sheet, cell, body, skin, [fin("7f9cb8", "bcd0e2", "5a7894", None, 5), fin("9cb8d0", "d8e6f2", "6c8caa", None, 5)], 1.8, 3.4, (3, 15), 9, 4, mouth=(.45, .4, 2.8), blink=2.6, glide=.6)
    k.crest("Fin", .42, .62, hump(.62), .7, m=7)
    k.crest("FinC", .20, .38, hump(.36), .6, m=6, bottom=True)
    k.fork(.95, back=1.0, w=.62)
    k.pecs(.62, -.32, .72, B)
    k.pecs(.50, -.66, .45, B, 14, 1, .9, (-.7, .35, -1), name="Belly", across=X, m=4)
    return k.face((1.0, .16, .30), (1.52, -.16, .42, .32))


def mackerel(sheet, cell):
    body = body5(-2.2, 1.8, [.13, .42, .7, .78, .6], [.13, .42, .7, .74, .56], [.1, .34, .56, .62, .52], fat=1.1, nose=2.8, tail=5)

    def skin(t, v, p):
        c = mix(flat(t, "2e7fd0"), hexc("52b4f2"), step(.1, .4, v))
        w = (t * 13 + .8 * np.sin(v * 9)) % 1
        c = mix(c, hexc("17457e"), band(w, .5, .2, .08) * (1 - step(.34, .42, v)) * (1 - step(.70, .74, t)))
        c = mix(c, hexc("f7fbff"), np.maximum(step(.50, .54, v), step(.70, .74, t) * step(.2, .28, v)))
        return shade(gloss(c, t, v, "d8f2ff"), v, .1, .04)
    k = Kit(sheet, cell, body, skin, [fin("2c68b0", "4f98e0", "1c4a86", None, 5), fin("9cc4ea", "dcecfa", "6c9acc", None, 5)], 1.7, 3.8, (4, 15), 7, 3, mouth=(.45, .4, 2.6), blink=3.0, glide=.6, rings=16)
    k.crest("Fin", .54, .74, swept(.72), .7, m=8)
    k.crest("FinB", .28, .40, hump(.36), .7, m=5)
    k.crest("FinC", .28, .40, hump(.36), .7, m=5, bottom=True)
    k.fork(1.1, back=1.0, w=.55)
    k.pecs(.60, -.18, .62, B)
    k.pecs(.62, -.62, .5, B, 14, 1, .9, (-.7, .35, -1), name="Belly", across=X, m=4)
    return k.face((1.05, .16, .29), (1.62, -.17, .42, .32))


def lanternfish(sheet, cell):
    body = body5(-1.8, 1.6, [.24, .56, .84, .94, .76], [.24, .54, .78, .88, .72], [.16, .42, .64, .72, .62], nose=2.6, tail=5)
    lights = [(.62 - .1 * i, .34 + .012 * i, .022 - .002 * i, .034 - .003 * i) for i in range(6)] + [(.62 - .1 * i, .70 - .02 * i, .022 - .002 * i, .034 - .003 * i) for i in range(6)]

    def skin(t, v, p):
        c = tones(v, "2a2c86", "23246e", "2e2f8c", .7, .2)
        c = mix(c, hexc("4a4cb0"), step(.68, .72, t) * .5)
        c = mix(c, hexc("2a9ae8"), spots(t, v, [(a, b, 2 * q, 2 * w) for a, b, q, w in lights], .6) * .8)
        c = mix(c, hexc("d4ffff"), spots(t, v, lights, .3))
        c = gill(c, t, v, .67, "3aa8e8", .7)
        return gloss(c, t, v, "a8b8ff", .7)
    k = Kit(sheet, cell, body, skin, [fin("2a6ad0", "58dcf0", "1c3a90", None, 6), fin("3a5cc8", "7a6cf0", "223a90", None, 6), lambda a, b: mix(mix(flat(a, "2a4ab8"), hexc("3f9ae8"), a), hexc("dcffff"), step(.70, .74, a))], 1.4, 2.2, (3, 15), 8, 4, mouth=(.45, .4, 2.4), blink=2.9, glide=.55)
    k.crest("Fin", .24, .52, hump(.78), .6, m=8)
    k.crest("FinC", .20, .40, hump(.5), .6, m=7, bottom=True)
    k.tail(1.05, 1.5, A, dip=.3)
    k.pecs(.55, -.3, .8, A)
    k.pecs(.66, -.7, .5, A, 14, 1, .9, (-.6, .35, -1), name="Belly", across=X, m=4)
    p = k.p(.66)
    k.tube("Lure", [p + (0, 0, -.1), p + (.02, 0, .6), p + (.35, 0, 1.0), p + (.85, 0, .95), p + (1.12, 0, .55)], lambda a: .075, (192, 128, 40, 128), Y, 4, lambda i: [(Y, 7, 0, 1.5, .7 * i), (X, 7, 1, 0, .7 * i)])
    tip = p + (1.14, 0, .42)
    k.ball(tip, .19, C_, "Lure4", 5, 8, u=(.8, 1))
    k.rig.extra = {"glow": [["Lure4", tip.tolist(), .95, 4, .9]]}
    return k.face((.92, .22, .31), (1.44, -.18, .46, .36))


def flying_fish(sheet, cell):
    body = body5(-2.4, 1.85, [.12, .32, .48, .56, .46], [.12, .34, .5, .56, .44], [.1, .28, .44, .5, .42], fat=1.35, nose=3, tail=5)

    def skin(t, v, p):
        c = tones(v, "1f62d8", "3f98f2", "f2f8ff", .52, .08)
        c = scales(c, t, v, "1a4cb0", 20, 9, .4)
        c = mix(c, hexc("f2f8ff"), step(.74, .8, t) * step(.38, .48, v))
        return shade(gloss(c, t, v, "c0e6ff"), v, .1, .05)

    def feather(a, b):
        c = mix(flat(a, "2a5cf0"), hexc("5aa8ff"), step(.1, .5, a))
        c = mix(c, hexc("c4a4ff"), step(.30, .55, a) * .85)
        c = mix(c, hexc("ffc8c4"), step(.58, .86, a))
        return mix(c, hexc("e4f2ff"), rays(b, 6, .12) * step(.05, .2, a) * .85)
    k = Kit(sheet, cell, body, skin, [feather, fin("2a62d8", "7ab8ff", "1c46a8", None, 5)], 1.4, 4.2, (4, 14), 6, 3, mouth=(.4, .35, 2.4), blink=3.0, glide=.65, rings=16)
    for s in (1, -1):
        side = "LR"[s < 0]
        for name, t, z, path, w, deg, lag in (("Wing", .66, .16, [(-.7, .45, .9), (-1.9, .85, 1.8), (-3.3, 1.0, 2.5)], 1.75, 15, 0), ("Belly", .36, -.2, [(-.15, .3, -.6), (-.5, .5, -1.2), (-1.0, .55, -1.7)], .95, 13, 1)):
            at = k.side(t, z, s)
            P = [at] + [at + np.array(q) * (1, s, 1) for q in path]
            k.leaf(name + side, P, lambda a, w=w: w * (.42 + .58 * math.sin(PI * min(1, .1 + a * .75))) * (1 - a ** 5), A, (.7, 0, .7) if name == "Wing" else X, .08, 7, 5, 3, lambda i, s=s, deg=deg, lag=lag: [((s, 0, 0), deg, 1, 0, lag + .8 * i, 4 if not i else 0), (Y, 6, 1, 0, lag + 1.2 + .8 * i, 0)])
    k.crest("Fin", .16, .32, hump(.45), .8, B, m=6)
    k.crest("FinC", .14, .28, hump(.34), .8, B, m=5, bottom=True)
    k.fork(.62, 1.05, 1.0, .5, B)
    return k.face((1.12, .1, .28), (1.7, -.12, .5, .42), arch=[(1, 10), (-.5, 20), (-2, 30)])


def mahi(sheet, cell):
    body = body5(-2.4, 1.6, [.14, .36, .62, .92, .98], [.14, .34, .52, .66, .62], [.1, .28, .46, .58, .52], nose=3.4, tail=5)
    dots = scatter(15, .008, .017, v=(.05, .66), t=(.12, .84))

    def skin(t, v, p):
        c = mix(flat(t, "1fae8a"), hexc("5cc83a"), step(.06, .28, v))
        c = mix(c, hexc("ffe02a"), step(.34, .62, v + .25 * step(.7, 1, t)))
        c = mix(c, hexc("1f8ae8"), spots(t, v, dots, .15) * .9)
        c = gill(c, t, v, .72, "c8a010", .7)
        return shade(gloss(c, t, v, "d8ffe0"), v, .1, .05)
    k = Kit(sheet, cell, body, skin, [fin("22b0c8", "1f56d8", "123a9a", None, 14), fin("ffd42a", "ffe85a", "d8a010", None, 5)], 1.55, 4.2, (4, 15), 6, 3, mouth=(.45, .4, 2.0), blink=3.3, glide=.6, rings=16)
    k.crest("Fin", .14, .93, lambda b: .25 * (1 - b) + .72 * math.sin(PI * min(1, b * .85 + .12)) ** .6, .35, n=2, m=16, flow=3)
    k.crest("FinC", .14, .44, hump(.32, .5), .5, B, n=2, m=9, bottom=True)
    k.fork(1.35, back=1.15, w=.5, box=B)
    k.blades("Side", .68, -.12, [(-.4, .4, -.08), (-.8, .55, -.18), (-1.15, .55, -.2)], .42, B, 12, .5, chord=Z)
    k.blades("Belly", .72, -.5, [(-.2, .15, -.4), (-.6, .25, -.75)], .34, B, 11, 1, lag=1)
    return k.face((.96, .2, .29), (1.5, -.12, .5, .4))


def barracuda(sheet, cell):
    body = body5(-2.7, 2.35, [.15, .36, .48, .52, .5, .3], [.15, .36, .48, .52, .48, .34], [.1, .3, .44, .48, .44, .28], fat=1.25, nose=6, tail=6)

    def skin(t, v, p):
        c = tones(v, "5b86ad", "8fb4d2", "eef4fa", .56, .14)
        w = (t * 14 + v * 1.2) % 1
        c = mix(c, hexc("2c4a6e"), band(w, .5, .17, .07) * (1 - step(.36, .44, v)) * (1 - step(.62, .66, t)))
        c = gill(c, t, v, .68, "5a7c9c", .9)
        return shade(gloss(c, t, v, "dcecf8", .6), v, .1, .05)
    k = Kit(sheet, cell, body, skin, [fin("48708f", "86a9c4", "2c4a6e", None, 5), fin("6f94b2", "b4ccde", "3c5c80", None, 5)], 1.35, 4.6, (5, 15), 6, 3, mouth=(.6, .4, 1.5), blink=3.7, glide=.7, rings=18, sides=12)
    k.crest("Fin", .50, .62, swept(.55), .9, m=6)
    k.crest("FinB", .20, .32, swept(.5), .9, m=6)
    k.crest("FinC", .20, .32, swept(.45), .9, m=6, bottom=True)
    k.fork(1.1, back=1.0, w=.6)
    k.pecs(.60, -.1, .62, B)
    k.blades("Belly", .50, -.4, [(-.2, .12, -.3), (-.55, .2, -.5)], .34, B, 11, 1, lag=1)
    return k.face((1.1, .16, .26), (2.16, -.08, .72, .74, (1, 0, -.25)), teeth=4, cheek=(.95, -.2), grin=1.05)


def salmon(sheet, cell):
    body = body5(-2.3, 1.8, [.24, .5, .74, .78, .58], [.24, .5, .72, .74, .52], [.16, .4, .6, .64, .52], nose=2.8, tail=5)
    dots = scatter(17, .007, .013, v=(.04, .45), t=(.08, .9))

    def skin(t, v, p):
        c = mix(flat(t, "56688e"), hexc("f07fa8"), step(.20, .34, v))
        c = mix(c, hexc("ffb4cc"), step(.42, .56, v))
        c = mix(c, hexc("f6f4fc"), step(.60, .72, v))
        c = mix(c, mix(flat(t, "6b7c9e"), hexc("dfe6f2"), step(.25, .55, v)), step(.72, .78, t))
        c = mix(c, hexc("3a3f62"), spots(t, v, dots, .2) * .85)
        return shade(gill(c, t, v, .72, "a0688c", .8), v, .08, .05)
    k = Kit(sheet, cell, body, skin, [fin("6a5a86", "a87ca8", "4a3f68", None, 6), fin("e8628e", "ffa8c4", "b84470", None, 6)], 1.35, 3.6, (4, 15), 7, 4, mouth=(.45, .4, 2.0), blink=3.2, glide=.6, rings=16)
    k.crest("Fin", .44, .62, hump(.68), .6, m=7)
    k.crest("FinB", .20, .27, hump(.24), .9, m=4, count=1)
    k.crest("FinC", .22, .36, hump(.46), .6, B, m=6, bottom=True)
    k.tail(1.0, 1.35, B, dip=.25)
    k.pecs(.62, -.28, .66, B)
    k.pecs(.44, -.6, .46, B, 14, 1, .9, (-.7, .35, -1), name="Belly", across=X, m=4)
    return k.face((1.16, .18, .27), (1.68, -.16, .42, .32))


def bill(k, L, r=.13, z=0.0, box=C_, droop=.1, saw=False, base=None):
    """The long sword: a thin cone off the nose."""
    x = k.body.x1 - .28 if base is None else base
    z0 = float(k.body.mid(.96)) + z
    C = [(x + (L + .28) * a, 0, z0 + droop * a) for a in np.linspace(0, 1, 9)]
    tube(k.rig, k.cell, box, np.array(C), lambda a: r * (1 - a) ** .8 + .02, Y, 7, lambda a, p: {"Body": 1.0})


def sailfish(sheet, cell):
    body = body5(-2.7, 1.55, [.12, .3, .46, .56, .42], [.12, .3, .46, .52, .38], [.1, .26, .42, .48, .38], fat=1.4, nose=3, tail=5)

    def skin(t, v, p):
        c = mix(flat(t, "1a3cc8"), hexc("2f7cf0"), step(.05, .3, v))
        w = (t * 13) % 1
        c = mix(c, hexc("162a92"), band(w, .5, .15, .06) * (1 - step(.34, .42, v)) * (1 - step(.72, .76, t)))
        c = mix(c, hexc("ffc82a"), step(.42, .45, v))
        c = mix(c, hexc("eef2ff"), step(.55, .60, v))
        c = mix(c, hexc("3a86f0"), step(.80, .86, t) * (1 - step(.42, .5, v)))
        return shade(c, v, .1, .05)

    def sail(a, b):
        c = mix(flat(a, "2478f0"), hexc("2a22c8"), step(.1, .8, a + .4 * (b - .5)))
        c = mix(c, hexc("4fb0ff"), spots(a, b, scatter(2, .02, .035, 200, t=(.2, .9), v=(.05, .95), tall=.8)) * .7)
        return mix(c, hexc("150f78"), rays(b, 11, .09) * .8)
    k = Kit(sheet, cell, body, skin, [sail, fin("1f4cd8", "3f88f5", "142a90", None, 5), fin("2f62d8", "16308e")], 1.5, 5.2, (5, 14), 5, 3, mouth=(.45, .4, 2.0), blink=3.5, glide=.7, rings=18, sides=12)
    k.crest("Fin", .22, .84, lambda b: 1.85 * math.sin(PI * min(1, b * .80 + .14)) ** .5 * (1 - .20 * abs(math.cos(PI * 6 * b))), .30, deg=6, n=4, m=22, thick=.09, flow=4)
    k.crest("FinB", .10, .18, hump(.26), .8, B, m=4, count=1)
    k.crest("FinC", .20, .34, swept(.4), .8, B, m=5, bottom=True)
    k.fork(1.25, back=1.05, w=.46, box=B)
    k.blades("Side", .70, -.16, [(-.35, .35, -.15), (-.75, .5, -.4), (-1.05, .5, -.6)], .34, B, 12, .5)
    k.blades("Belly", .68, -.42, [(-.2, .08, -.5), (-.5, .12, -.95)], .2, B, 11, 1, lag=1)
    bill(k, 2.0, .085)
    return k.face((.98, .14, .28), (1.36, -.20, .50, .42, (.8, 0, -.7)), arch=[(.8, 14), (-.3, 32), (-1.5, 62), (-2.6, 78)])


def swordfish(sheet, cell):
    body = body5(-2.5, 1.6, [.14, .4, .64, .72, .5], [.14, .4, .6, .64, .44], [.1, .32, .52, .58, .44], fat=1.3, nose=2.9, tail=5)

    def skin(t, v, p):
        c = mix(flat(t, "1a56c8"), hexc("2f88f2"), step(.05, .32, v))
        w = (t * 9 + v * 1.5) % 1
        c = mix(c, hexc("ffd23a"), band(w, .5, .06, .03) * step(.2, .26, v) * (1 - step(.52, .56, v)) * (1 - step(.62, .66, t)))
        c = mix(c, hexc("fbf6f4"), step(.54, .58, v - .08 * step(.7, .9, t)))
        return shade(gloss(c, t, v, "a8dcff"), v, .1, .05)

    def sail(a, b):
        c = mix(flat(a, "2478ea"), hexc("ffd42e"), step(.0, .1, .30 + .16 * np.sin(b * 34) - np.abs(a - .32)))
        return mix(c, hexc("1648a8"), rays(b, 7, .1) * .7)
    k = Kit(sheet, cell, body, skin, [sail, fin("1f5cd0", "4a9cf5", "143c94", None, 4), fin("3f8ae8", "1a4cae")], 1.4, 5.0, (4, 14), 5, 3, mouth=(.45, .4, 1.9), blink=3.4, glide=.7, rings=16)
    k.crest("Fin", .34, .80, lambda b: 1.25 * math.sin(PI * min(1, (1 - b) * .8 + .12)) ** .7 * (1 - .12 * abs(math.cos(PI * 6 * b))) * (.4 + .6 * (1 - b)), .7, deg=7, n=3, m=13)
    k.crest("FinB", .10, .24, spiky(.34, 3), .7, m=6)
    k.crest("FinC", .22, .36, swept(.45), .8, B, m=6, bottom=True)
    k.fork(1.3, back=1.05, w=.55, box=B)
    k.blades("Side", .68, -.28, [(-.3, .4, -.3), (-.7, .55, -.7), (-1.0, .5, -.95)], .46, B, 12, .5)
    bill(k, 2.2, .11)
    return k.face((.92, .16, .34), (1.38, -.22, .52, .44, (.8, 0, -.6)), arch=[(.8, 14), (-.3, 32), (-1.4, 62), (-2.4, 80)])


def sunfish(sheet, cell):
    body = body5(-1.8, 1.75, [1.1, 1.38, 1.42, 1.25, .8], [1.1, 1.38, 1.4, 1.2, .74], [.26, .46, .58, .6, .5], nose=2.5, tail=3)
    dots = scatter(23, .012, .035, v=(.04, .9), t=(.06, .7))

    def skin(t, v, p):
        c = tones(v, "4c6ca4", "6f8dbe", "a4badc", .62, .25)
        c = mix(c, hexc("e0ebf8"), step(.55, .75, v + .5 * (t - .62) + .03 * np.sin(t * 40) + .02 * np.sin(v * 50)) * step(.45, .6, t))
        c = mix(c, hexc("cfe0f4"), spots(t, v, dots, .15) * .8)
        return shade(gloss(c, t, v, "e8f4ff"), v, .1, .05)
    k = Kit(sheet, cell, body, skin, [fin("48659c", "6d8cbe", "34507f", None, 7), fin("7f9ccc", "b4c9e6", "5a78a8", None, 6), fin("b8cce8", "e6f0fb", "8aa4c8", None, 6)], .6, 1.7, (2, 6), 5, 6, mouth=(.5, .35, 1.6), blink=3.8, glide=.35, bob=.14, rings=15)
    # the two tall fins scull together from side to side
    for s, name in ((1, "Fin"), (-1, "FinC")):
        q = k.p(.26, 0 if s > 0 else PI)
        k.leaf(name, [q - (0, 0, s * .15), q + (-.05, 0, s * .8), q + (-.35, 0, s * 1.55)], lambda a: .95 * (1 - a ** 2.2) ** .6 + .05, A, thick=.2, n=6, count=2, swing=lambda i, s=s: [(X, s * 20 * (1 + .3 * i), 1, 0, .8 * i), (Z, 12, 1, 0, 1 + .8 * i)])
    at = np.array((-1.62, 0, 0))
    ch = k.rig.chain("Tail", [at, at - (.6, 0, 0)], 1, lambda i: [(Z, 14, 1, 0, 1.6)])
    n, m = 3, 20
    b = np.linspace(-1, 1, m + 1)
    g = b * 1.12
    edge = .30 + .15 * np.abs(np.sin(b * PI * 3.5))
    P = np.stack([np.stack([-.85 - (.62 + edge * a) * np.cos(g) * 1.2, 0 * g, (1.18 + edge * a * .6) * np.sin(g)], -1) for a in np.linspace(0, 1, n + 1)])
    plate(k.rig, P, cell, B, .26, ch)
    k.pecs(.46, .05, .62, C_, 26, 2)
    return k.face((.82, .30, .28), (1.68, .02, .4, .36, (1, 0, -.2)), arch=None)


def anglerfish(sheet, cell):
    body = body5(-1.6, 1.5, [.35, .9, 1.22, 1.25, 1.05], [.4, .95, 1.2, 1.2, 1.05], [.3, .78, 1.08, 1.15, 1.0], nose=2.8, tail=4)
    dots = scatter(31, .014, .036, 500, v=(.05, .7), t=(.08, .78))

    def skin(t, v, p):
        c = tones(v, "7a3150", "8f3a50", "8f3a50", .9)
        c = mix(c, hexc("f58a2a"), step(.62, .66, v + .025 * np.sin(t * 24)))
        c = mix(c, hexc("b45a78"), spots(t, v, dots, .2) * .6)
        return shade(gloss(c, t, v, "e8a0b8", .6), v, .1, .05)
    k = Kit(sheet, cell, body, skin, [fin("e86a14", "ffa92e", "b0420c", None, 6), fin("d85a18", "ff9a2a", "a03c10", None, 5), lambda a, b: mix(mix(flat(a, "8f3048"), hexc("d85a48"), a), mix(flat(a, "ffd23a"), hexc("fffbe0"), step(.8, .95, a)), step(.70, .74, a))], .85, 1.5, (2, 13), 8, 5, mouth=(.62, .38, 1.4), blink=3.3, glide=.4, bob=.12, sides=16)
    k.crest("Fin", .16, .44, hump(.75), .6, m=8)
    k.crest("FinC", .16, .32, hump(.42), .6, m=6, bottom=True)
    k.tail(.95, 1.6, A)
    k.pecs(.42, -.25, .68, A)
    k.pecs(.56, -1.0, .45, B, 14, 1, 1.1, (-.5, .4, -1), name="Belly", across=X, m=4)
    p = k.p(.66)
    k.tube("Lure", [p + (0, 0, -.12), p + (-.02, 0, .6), p + (.35, 0, 1.12), p + (1.0, 0, 1.1), p + (1.32, 0, .68)], lambda a: .115 - .04 * a, (192, 128, 40, 128), Y, 4, lambda i: [(Y, 7, 0, 1.4, .7 * i), (X, 7, 1, 0, .7 * i)])
    tip = p + (1.34, 0, .46)
    k.ball(tip, .27, C_, "Lure4", 6, 9, u=(.8, 1))
    k.rig.extra = {"glow": [["Lure4", tip.tolist(), 1.25, 3, 1.0]]}
    return k.face((.80, .60, .30), (1.42, -.22, 1.6, 1.3, (1, 0, -.05)), look=(.8, .9, .3), cheek=(.66, .10), teeth=4, grin=1.2)


# ---- sharks

def shark(sheet, cell, skin, paint, L=(-2.3, 1.9), h=.86, w=.84, up=1.25, down=.8, back=1.05, pec=1.55, dorsal=1.0, eye=(1.12, .16, .25), mouth=(1.68, -.16, .86, .60, (1, 0, -.25)), teeth=4, beat=.95, cruise=4.2, spine=(5, 14), nose=2.7, twidth=.72, snout=.5, fat=1.18, **move):
    body = body5(L[0], L[1], [.14, .42, .82, .96, snout + .12], [.14, .42, .78, .88, snout], [.12, .38, .82, .92, snout + .16], fat=fat, nose=nose, tail=6)
    for q in ("up", "down"):
        setattr(body, q, (lambda f, h=h: (lambda t: f(t) * h))(getattr(body, q)))
    body.wide = (lambda f: (lambda t: f(t) * w))(body.wide)
    move = {"mouth": (.55, .4, 1.4), "blink": 3.8, "glide": .5, "bob": .1, **move}
    k = Kit(sheet, cell, body, skin, paint, beat, cruise, spine, 8, 5, rings=18, **move)
    q = k.p(.56)
    k.leaf("Fin", [q + (.25, 0, -.32), q + (.1, 0, dorsal * .45), q + (-.25, 0, dorsal * .9), q + (-.8, 0, dorsal * 1.2)], blade(1.1), A, (1, 0, .55), .2, 7, swing=sway(6, lag=1))
    for name, t, s, z in (("FinB", .20, 1, .32), ("FinC", .20, -1, .30)):
        q = k.p(t, 0 if s > 0 else PI)
        k.leaf(name, [q - (-.08, 0, s * .06), q + (-.1, 0, s * z * .6), q + (-.4, 0, s * z)], blade(.34), A, thick=.1, n=3, count=1)
    k.blades("Side", .64, -.34, [(-.10, pec * .36, -.34), (-.30, pec * .62, -.72), (-.62, pec * .74, -1.05)], .95, A, 11, .5, .2, 6, shape=blade, chord=(1, 0, .1), rest=3)
    k.blades("Belly", .32, -.38, [(-.15, .2, -.2), (-.45, .3, -.36)], .36, A, 9, 1, .1, 3, 1, shape=blade, lag=2)
    k.fork(up, down, back, twidth, A, .17, 12, 7, shape=blade)
    return k, dict(eye=eye, mouth=mouth, teeth=teeth)


def shark_skin(back, side, belly, line=.57, gills="1f3358", extra=None, face=.0):
    def skin(t, v, p):
        e = line + .02 * np.sin(t * 16) + .14 * (1 - step(.08, .34, t)) - face * step(.74, .95, t)
        c = mix(mix(flat(t, back), hexc(side), step(.05, .4, v)), hexc(belly), 0)
        if extra:
            c = extra(c, t, v, p)
        c = mix(c, hexc(belly), step(e - .014, e + .014, v))
        for g in (.63, .66, .69):
            c = mix(c, hexc(gills), (1 - step(.004, .009, np.abs(t - g + .03 * (v - .45)))) * step(.34, .38, v) * (1 - step(.54, .58, v)))
        return shade(gloss(c, t, v, "ffffff", .3), v, .1, .05)
    return skin


def great_white(sheet, cell):
    k, f = shark(sheet, cell, shark_skin("3f6596", "5580b2", "fff6ee", .55, face=.08), [fin("3f6596", "5a86b8", "2f5080", None, 4, k=.3)])
    return k.face(**f, arch=[(.8, 6), (-.6, 16), (-2, 20)])


def tiger_shark(sheet, cell):
    def bars(c, t, v, p):
        w = (t * 13 + v * 1.4 + .25 * np.sin(v * 12)) % 1
        return mix(c, hexc("34435f"), band(w, .5, .19, .07) * (1 - step(.62, .66, t)) * (1 - step(.46, .56, v)))
    k, f = shark(sheet, cell, shark_skin("6b7e9e", "8b9cb8", "f8f4f2", .56, "3a4a66", bars), [fin("63769a", "8c9dba", "46587a", None, 4, k=.35)], up=1.3, down=.95, snout=.58, teeth=0, mouth=(1.72, -.10, .64, .50, (1, 0, -.25)), beat=.85, cruise=3.8, blink=3.5)
    return k.face(**f, arch=[(.8, 6), (-.6, 16), (-2, 20)])


def thresher_shark(sheet, cell):
    k, f = shark(sheet, cell, shark_skin("2456a0", "3a7cc8", "f6f8ff", .56, "1a3a78"), [fin("2456a0", "4a90d8", "1a4486", None, 4, k=.35), lambda a, b: mix(mix(flat(a, "2456a0"), hexc("3a7cc8"), a), hexc("e6eeff"), step(.72, .78, b) * (1 - step(.3, .5, a)))], L=(-2.2, 1.8), h=.74, w=.72, up=.3, down=.75, back=.7, twidth=.4, pec=1.5, dorsal=.85, eye=(1.12, .12, .24), teeth=0, mouth=(1.66, -.10, .56, .44, (1, 0, -.25)), beat=1.0, cruise=4.4)
    at = k.p(.05) * (1, 0, 0)  # the whip: the top half of its tail, as long as the rest of it
    C = through([at + q for q in ((.15, 0, .04), (-.75, 0, .35), (-1.35, 0, 1.25), (-1.2, 0, 2.3), (-.3, 0, 3.0), (1.2, 0, 3.3), (2.8, 0, 3.3), (4.1, 0, 3.05))], 18)
    k.tube("Whip", C, lambda a: .27 * (1 - a) ** .75 + .035, B, Y, 6, lambda i: [(Z, 5 + i, 1, 0, k.end + .45 * i), (Y, 2.5, 0, .8, .6 * i)], 7)
    return k.face(**f, arch=[(.8, 6), (-.6, 16), (-2, 20)])


def whale_shark(sheet, cell):
    body = body5(-2.7, 1.9, [.18, .50, .92, 1.06, .92], [.18, .50, .92, 1.04, .90], [.16, .50, 1.02, 1.26, 1.18], nose=4, tail=6)
    dots = [(a, b, .009 + .003 * ((i + j) % 2), .02 + .007 * ((i + j) % 2)) for i, a in enumerate(np.linspace(.10, .92, 19)) for j, b in enumerate(np.linspace(.05 + .04 * (i % 2), .52, 6))]

    def skin(t, v, p):
        c = tones(v, "33559c", "4470bc", "4470bc", .9)
        c = mix(c, hexc("6a90d0"), band((t * 17) % 1, .5, .07, .05) * (1 - step(.66, .72, t)) * .7)
        c = mix(c, hexc("f0f6ff"), spots(t, v, dots, .2) * .95)
        c = mix(c, hexc("fdf8f4"), step(.60, .63, v))
        return shade(c, v, .1, .04)
    fd = scatter(6, .04, .06, 200, t=(.2, .9), v=(.1, .9), tall=.8)
    k = Kit(sheet, cell, body, skin, [fin("33559c", "5580c8", None, None, dots=fd, dot="e4eeff")], .55, 2.6, (5, 13), 6, 4, mouth=(.55, .35, 1.1), blink=4.0, glide=.4, bob=.12, rings=18, sides=16)
    for name, t, h in (("Fin", .48, .85), ("FinB", .22, .4)):
        q = k.p(t)
        k.leaf(name, [q + (.3, 0, -.12), q + (.05, 0, h * .5), q + (-.3, 0, h * .9), q + (-.6, 0, h * 1.1)], blade(h * .95), A, thick=.18, n=5)
    k.blades("Side", .66, -.3, [(-.15, .7, -.2), (-.5, 1.15, -.4), (-1.0, 1.5, -.6)], .85, A, 11, .5, .2, 6, shape=blade, chord=(1, 0, .1), rest=3)
    k.blades("Belly", .32, -.36, [(-.15, .2, -.2), (-.45, .3, -.36)], .36, A, 9, 1, .1, 3, 1, shape=blade, lag=2)
    k.fork(1.35, .85, 1.1, .7, A, .18, 12, 7, shape=blade)
    return k.face((1.40, .26, .34), (1.86, .10, .95, .62, (1, 0, -.05)), look=(.9, 1, .1), cheek=(1.45, -.16), grin=1.1, arch=[(.8, 2), (-.6, -6), (-2.2, -26)])


def sawfish(sheet, cell):
    body = body5(-3.0, 1.5, [.14, .36, .56, .56, .32], [.12, .3, .4, .36, .24], [.12, .36, .74, .9, .5], fat=1.3, nose=2.6, tail=6)
    dots = scatter(41, .008, .016, v=(.05, .5), t=(.1, .8))

    def skin(t, v, p):
        c = tones(v, "a8825c", "c69e74", "ffeed8", .56, .06)
        c = mix(c, hexc("80603e"), spots(t, v, dots, .2) * .7 * (1 - step(.5, .54, v)))
        return shade(gloss(c, t, v, "f0dcc0", .4), v, .1, .05)
    k = Kit(sheet, cell, body, skin, [fin("a8825c", "dcb88e", "80603e", None, 4, k=.3), fin("c69e74", "f0d8b4"), fin("d8b48a", "b08a62")], .8, 3.0, (5, 14), 7, 4, mouth=(.4, .4, 1.7), blink=3.6, glide=.45, rings=18)
    for name, t, h in (("Fin", .44, .8), ("FinB", .22, .62)):
        q = k.p(t)
        k.leaf(name, [q + (.25, 0, -.12), q + (.02, 0, h * .5), q + (-.3, 0, h * .9), q + (-.6, 0, h * 1.1)], blade(h * .85), A, thick=.15, n=5)
    k.blades("Side", .74, -.06, [(-.25, .6, -.06), (-.75, 1.05, -.12), (-1.3, 1.25, -.18)], 1.0, A, 11, .5, .15, 6, shape=blade, rest=2)
    k.blades("Belly", .42, -.1, [(-.2, .35, -.08), (-.6, .6, -.14)], .6, A, 10, 1, .1, 4, 1, shape=blade, lag=1.5)
    k.fork(1.2, .45, 1.2, .6, A, .16, 12, 7, shape=blade)
    # the saw: a flat board with teeth down both edges
    x = np.linspace(1.15, 3.7, 8)
    w = np.interp(x, [1.15, 1.6, 3.5, 3.7], [.34, .24, .17, .08])
    P = np.stack([np.stack([x, w * q, np.full(8, .02)], -1) for q in (-1, 0, 1)], 1)
    plate(k.rig, np.concatenate([P]), cell, B, .15, lambda a, p: {"Body": 1.0})
    for s in (1, -1):
        for i in range(9):
            q = 1.72 + i * .21
            k.cone((q, s * (np.interp(q, x, w) - .05), .02), (.25, s, 0), .06, .24, B, 4)
    return k.face((.88, .2, .29), (1.24, -.20, .50, .38, (.8, 0, -.7)), look=(.7, 1, .3), cheek=(.95, -.12), arch=[(.9, 16), (.0, 8), (-1.2, -14), (-2.6, -62)])


SEA = {"cod": cod, "sardine": sardine, "mackerel": mackerel, "lanternfish": lanternfish, "flying-fish": flying_fish, "mahi-mahi": mahi, "barracuda": barracuda, "salmon": salmon, "sailfish": sailfish,
       "swordfish": swordfish, "sunfish": sunfish, "anglerfish": anglerfish, "great-white": great_white, "tiger-shark": tiger_shark, "thresher-shark": thresher_shark, "whale-shark": whale_shark, "sawfish": sawfish}
