"""Reef and shallows fish of the base game."""
from parts import *


def blue_tang(sheet, cell):
    body = body5(-1.7, 1.5, [.24, .9, 1.22, 1.15, .85], [.24, .85, 1.12, 1.05, .8], [.14, .45, .66, .7, .62], nose=2.6, tail=5)

    def skin(t, v, p):
        c = tones(v, "2f8cf5", "1c78ee", "0f62dc", .7, .2)
        dark = np.maximum(step(.55, .47, np.hypot((t - .30) / .62, (v - .30) / .56)), 0) * (1 - step(.60, .64, t))
        dark = np.maximum(dark, 1 - step(.10, .15, t))
        eye = step(1.12, .9, np.hypot((t - .42) / .085, (v - .37) / .11))
        c = mix(c, hexc("1c2a6e"), dark * (1 - eye))
        return shade(gloss(c, t, v, "a5dcff"), v, .1)
    k = Kit(sheet, cell, body, skin, [fin("ffc400", "ffe22e", "e39a00", "1c2a6e", 7), fin("ffcf12", "ffe84a", "e8a400", None, 5), fin("1c78ee", "4aa2ff", "1c2a6e", None, 5)],
            1.3, 2.7, (3, 14), 8, 4, mouth=(.45, .4, 2.3), blink=3.1, glide=.5)
    k.crest("Fin", .12, .80, hump(.55, .5), .35, n=2, m=12)
    k.crest("FinC", .12, .58, hump(.5, .5), .35, n=2, m=10, bottom=True)
    k.tail(1.0, 1.5, B, dip=.22)
    k.pecs(.54, -.15, .78, B)
    k.pecs(.64, -.85, .55, C_, 14, 1, 1.2, (-.5, .3, -1), name="Belly", across=X, m=4)
    return k.face((.88, .22, .32), (1.4, -.18, .46, .34))


def yellow_tang(sheet, cell):
    body = body5(-1.6, 1.75, [.2, .85, 1.15, 1.0, .5, .24], [.2, .8, 1.1, .95, .46, .2], [.13, .42, .6, .62, .42, .22], [0, 0, 0, 0, -.06, -.1], nose=6, tail=5)

    def skin(t, v, p):
        c = tones(v, "ffd400", "ffe21a", "ffc40a", .75, .2)
        c = mix(c, hexc("fff48a"), band(v, .34, .02, .03) * step(.1, .3, t) * (1 - step(.55, .7, t)) * .7)
        c = gill(c, t, v, .62, "e0a000", .6)
        return shade(gloss(c, t, v, "fffbd0", items=[(.66, .14, .04, .06), (.73, .17, .015, .035)]), v, .1)
    k = Kit(sheet, cell, body, skin, [fin("ffc800", "ffe640", "e8a200", None, 9), fin("ffd21a", "fff07a", "e0a000", None, 6)], 1.3, 2.7, (3, 14), 8, 4, mouth=(.4, .4, 2.6), blink=3.4, glide=.5)
    k.crest("Fin", .10, .72, hump(.72, .5), .3, n=2, m=12)
    k.crest("FinC", .10, .60, hump(.66, .5), .3, n=2, m=11, bottom=True)
    k.tail(1.0, 1.4, B, dip=.15)
    k.pecs(.55, -.15, .74, B)
    k.pecs(.60, -.85, .55, B, 14, 1, 1.0, (-.5, .3, -1), name="Belly", across=X, m=4)
    return k.face((.86, .2, .29), (1.72, -.12, .3, .24, (1, 0, -.2)))


def butterflyfish(sheet, cell):
    body = body5(-1.5, 1.95, [.22, .95, 1.2, .95, .4, .15], [.22, .85, 1.08, .85, .34, .13], [.13, .4, .56, .54, .3, .14], [0, 0, 0, -.02, -.1, -.14], nose=9, tail=5)

    def skin(t, v, p):
        x = p[..., 0] + .12 * np.sin(p[..., 2] * 2.4)
        c = tones(v, "fffdf2", "fff8e6", "ece0f2", .75, .15)
        c = mix(c, hexc("ffd22a"), 1 - step(-1.0, -.7, x))
        for x0, w in ((-.62, .13), (.02, .15), (.72, .12)):
            c = mix(c, hexc("e07c08"), band(x, x0, w + .05))
            c = mix(c, hexc("ffa51e"), band(x, x0, w))
        return shade(c, v, .1, .03)
    eye = [(.62, .62, .13, .10)]
    k = Kit(sheet, cell, body, skin, [fin("ffc21c", "ffd83c", "e39a08", None, 7, dots=eye, dot="33181e"), fin("ffc21c", "ffe88a", "f0a51a", None, 5)], 1.35, 2.5, (3, 14), 8, 4, mouth=(.4, .4, 2.8), blink=3.0, glide=.5)
    k.crest("Fin", .06, .66, hook(.80), .95, n=4, m=13)
    k.crest("FinC", .06, .50, hook(.6, .6), .7, n=3, m=9, bottom=True)
    k.tail(.95, 1.35, B)
    k.pecs(.50, -.15, .7, B)
    k.pecs(.56, -.8, .55, B, 14, 1, .9, (-.6, .3, -1), name="Belly", across=X, m=4)
    return k.face((.78, .2, .27), (1.72, -.17, .28, .2, (.6, 0, -1)))


def damselfish(sheet, cell):
    body = body5(-1.75, 1.6, [.26, .7, 1.0, 1.0, .82], [.26, .66, .92, .92, .74], [.16, .45, .68, .72, .62], nose=2.6, tail=5)

    def skin(t, v, p):
        c = mix(tones(v, "0f7cf0", "1690fb", "22a6ff", .6, .2), hexc("16c6ff"), step(.55, .9, t) * step(.15, .6, v) * .9)
        c = scales(c, t, v, "0a55c8", 13, 8, .55)
        return shade(gloss(c, t, v, "b0f0ff"), v, .1)
    k = Kit(sheet, cell, body, skin, [fin("0f6ff0", "ffc93c", "0a50c0", None, 9), fin("1a86f5", "ffd23c", "0f66d8", None, 6)], 1.45, 2.8, (3, 15), 8, 4, mouth=(.45, .4, 2.5), blink=2.8, glide=.55)
    k.crest("Fin", .15, .78, spiky(.62, 9, .3), .45, n=2, m=18)
    k.crest("FinC", .14, .46, hump(.55), .6, m=8, bottom=True)
    k.tail(1.05, 1.4, B, dip=.2)
    k.pecs(.55, -.15, .78, B)
    k.pecs(.62, -.75, .6, B, 14, 1, 1.0, (-.6, .3, -1), name="Belly", across=X, m=4)
    return k.face((.88, .2, .31), (1.45, -.16, .44, .34))


def angelfish(sheet, cell):
    body = body5(-1.6, 1.7, [.24, .9, 1.25, 1.15, .72], [.24, .85, 1.15, 1.05, .62], [.14, .42, .6, .64, .5], nose=2.8, tail=5)

    def skin(t, v, p):
        x, z = p[..., 0], p[..., 2]
        c = tones(v, "1f7fe8", "1558cf", "1a3fb0", .6, .2)
        w = (x + .32 * z + .16 * np.sin(z * 3)) * 3.1
        c = mix(c, hexc("ffd428"), band(np.abs((w % 1) - .5), 0, .15, .06) * (1 - step(.40, .52, x)) * step(-1.5, -1.3, x))
        c = mix(c, hexc("ffc81e"), 1 - step(-1.42, -1.25, x))
        face = step(.42, .52, x + .1 * z * z)
        c = mix(c, hexc("49c4f5"), face * (1 - step(.22, .34, v)))
        c = mix(c, hexc("1a2a7a"), band(x + .1 * z, .82, .26, .06))
        c = mix(c, hexc("ffd62a"), step(1.12, 1.2, x + .12 * z) * step(.30, .36, v))
        return shade(c, v, .08, .05)
    k = Kit(sheet, cell, body, skin, [fin("1f7fe8", "ffd428", "0f4ab8", None, 8), fin("ffc21c", "ffe04a", "e89a08", None, 6), fin("1f7fe8", "ffd94a", "0f4ab8", None, 5)], 1.25, 2.7, (3, 14), 8, 4, mouth=(.4, .4, 2.0), blink=3.3, glide=.45)
    k.crest("Fin", .08, .78, hook(1.15), 1.15, n=4, m=14)
    k.crest("FinC", .08, .54, hook(.95, .65), 1.25, n=4, m=11, bottom=True)
    k.tail(.95, 1.35, B)
    k.pecs(.54, -.2, .76, B)
    k.blades("Belly", .62, -.8, [(-.2, .15, -.5), (-.6, .25, -.95)], .42, C_, 12, 1, chord=X, lag=1)
    return k.face((.86, .22, .29), (1.62, -.18, .34, .28))


def moorish_idol(sheet, cell):
    body = body5(-1.65, 1.85, [.22, .95, 1.3, 1.1, .5, .22], [.22, .9, 1.2, 1.0, .42, .18], [.12, .36, .52, .54, .36, .2], [0, 0, 0, 0, -.1, -.15], nose=7, tail=5)

    def skin(t, v, p):
        x, z = p[..., 0], p[..., 2]
        s = x + .16 * np.cos(z * 1.6)
        c = tones(v, "fffdf6", "fbf6ff", "e6dcf5", .75, .15)
        c = mix(c, hexc("ffd22a"), band(s, -.36, .20) + (1 - step(-1.45, -1.35, x)))
        c = mix(c, hexc("26244a"), np.maximum(band(s, -.92, .30), band(s, .82, .34)))
        c = mix(c, hexc("6a68a0"), band(s, .60, .05, .05) * (1 - step(.3, .5, v)) * .5)
        return shade(c, v, .08, .05)
    k = Kit(sheet, cell, body, skin, [fin("fbf6ff", "ffffff", "cfc8e8", None, 5), fin("ffc41c", "ffe250", "e09a08", "2c2a50", 5, .82), fin("26244a", "3a3868", "15142e", None, 5)], 1.15, 2.4, (3, 13), 7, 4, mouth=(.4, .4, 2.3), blink=3.5, glide=.45)
    p = k.p(.52)
    k.leaf("Plume", [p + (.25, 0, -.2), p + (-.35, 0, 1.25), p + (-1.5, 0, 1.75), p + (-3.0, 0, .9)], lambda a: 1.0 * (1 - a) ** 1.5 + .07, A, thick=.1, n=9, count=4, swing=lambda i: [(X, 6, 1, 0, 1 + .7 * i), (Y, 5, .5, 0, .8 * i), (Z, 9, 1, 0, 1.4 + .7 * i)])
    k.crest("Fin", .10, .48, lambda b: .12 + .8 * (1 - b) ** 1.3, .5, C_, n=2, m=7)
    k.crest("FinC", .08, .52, hook(1.1, .62), .95, C_, n=4, m=10, bottom=True)
    k.tail(.8, 1.25, B, dip=.3)
    k.pecs(.52, -.2, .62, B)
    k.blades("Belly", .60, -.85, [(-.15, .1, -.45), (-.5, .18, -.9)], .36, C_, 12, 1, lag=1)
    return k.face((.78, .24, .27), (1.72, -.2, .28, .24, (1, 0, -.3)))


def wrasse(sheet, cell):
    body = body5(-2.3, 1.9, [.2, .42, .6, .64, .5], [.2, .42, .6, .62, .46], [.12, .3, .44, .48, .4], nose=3.2, tail=5)

    def skin(t, v, p):
        m = v + .05 * np.sin(t * 4)
        c = mix(flat(t, "ffb01e"), hexc("ff5a7a"), step(.55, .25, t) * .8)
        c = mix(c, hexc("1b2f8e"), step(.30, .33, m))
        c = mix(c, hexc("29aef5"), step(.46, .49, m))
        c = mix(c, hexc("cfe9ff"), step(.62, .75, m) * step(.2, .5, t))
        return shade(c, v, .1, .05)
    k = Kit(sheet, cell, body, skin, [fin("2a56d8", "9a7cf0", "1b2f8e", None, 10), fin("2a62e0", "4adcff", "1b3aa8", None, 6), fin("bfe6ff", "eefaff", "7cb8e8", None, 5)], 1.25, 2.9, (4, 17), 9, 4, mouth=(.45, .4, 2.6), blink=3.0, glide=.55, rings=16)
    k.crest("Fin", .16, .66, hump(.4, .45), .4, n=2, m=12)
    k.crest("FinC", .16, .46, hump(.36, .5), .4, n=2, m=8, bottom=True)
    k.tail(1.0, 1.3, B)
    k.pecs(.62, -.12, .68, C_, 30, 1.5)
    k.pecs(.66, -.5, .42, C_, 14, 1, 1.0, (-.6, .3, -1), name="Belly", across=X, m=4)
    return k.face((1.2, .14, .25), (1.74, -.12, .4, .3))


def parrotfish(sheet, cell):
    body = body5(-1.9, 1.7, [.28, .62, .88, .94, .78], [.28, .60, .82, .84, .68], [.18, .48, .7, .74, .62], nose=2.7, tail=5)

    def skin(t, v, p):
        c = mix(flat(t, "18c8c0"), hexc("2fd89a"), step(.05, .4, v))
        c = mix(c, hexc("b8e84a"), spots(t, v, [(.42, .42, .16, .20), (.56, .55, .08, .16)], .5) * .85)
        c = mix(c, hexc("38b4f0"), spots(t, v, [(.18, .42, .12, .16), (.34, .12, .12, .12)], .5) * .7)
        c = mix(c, hexc("ff9ac0"), step(.62, .80, v + .04 * np.sin(t * 22)) * (1 - step(.62, .7, t)) * .9)
        c = scales(c, t, v, "0f8a9a", 11, 7, .6, t1=.62, rim="c8fff0")
        cheek_ = step(.58, .66, t + .02 * np.sin(v * 14))
        c = mix(c, hexc("b98cf5"), cheek_ * (1 - step(.78, .86, t + .10 * v)))
        c = mix(c, hexc("52e0b4"), step(.80, .90, t + .1 * (v - .4)))
        c = mix(c, hexc("ffc42a"), step(.925, .945, t) * step(.25, .3, v))
        return shade(gloss(c, t, v, "e8fff6"), v, .1)
    k = Kit(sheet, cell, body, skin, [fin("22c8b4", "ff8ab4", "5a6ae8", None, 9), fin("6a7af4", "ff9ab8", "8a50e0", None, 6), fin("4ae0b8", "6ab0ff", "5a70e0", None, 5)], 1.2, 2.7, (3, 15), 8, 4, mouth=(.4, .4, 1.9), blink=3.4, glide=.5)
    k.crest("Fin", .16, .80, hump(.55, .42), .45, n=2, m=12)
    k.crest("FinC", .15, .48, hump(.5), .5, n=2, m=8, bottom=True)
    k.tail(1.05, 1.4, B, dip=.25)
    k.pecs(.55, -.15, .78, B)
    k.pecs(.62, -.75, .58, C_, 14, 1, 1.0, (-.6, .3, -1), name="Belly", across=X, m=4)
    return k.face((1.0, .20, .31), (1.62, -.18, .42, .34))


def triggerfish(sheet, cell):
    body = body5(-1.7, 1.75, [.22, .78, 1.12, 1.0, .55], [.22, .8, 1.15, .98, .5], [.14, .42, .64, .66, .46], [0, 0, 0, 0, -.05], nose=3.2, tail=5)
    white = [(.30, .74, .045, .09), (.40, .60, .05, .09), (.42, .84, .05, .08), (.52, .72, .055, .10), (.62, .84, .05, .08), (.64, .66, .045, .08), (.73, .78, .04, .07), (.23, .62, .03, .06), (.30, .92, .04, .05), (.53, .94, .05, .05), (.20, .80, .025, .05), (.17, .52, .02, .04), (.80, .66, .035, .06), (.74, .92, .035, .05), (.50, .55, .03, .05), (.33, .58, .025, .05), (.83, .84, .025, .04)]

    def skin(t, v, p):
        c = tones(v, "3a3850", "26253a", "1f1e32", .7, .2)
        c = mix(c, hexc("fbf8ff"), spots(t, v, white, .08))
        saddle = step(1.1, .95, np.hypot((t - .52) / .20, (v - .08) / .26))
        net = band((t * 13 + v * 3) % 1, .5, .24, .08)
        c = mix(c, mix(flat(t, "2c62d8"), hexc("ffcf2a"), net), saddle)
        c = mix(c, hexc("ffb21a"), step(.875, .895, t))
        c = mix(c, hexc("ffc42a"), 1 - step(.05, .08, t))
        return shade(c, v, .06, .05)
    k = Kit(sheet, cell, body, skin, [fin("ffb21a", "d5defa", "8a9ce0", None, 8), fin("ffb21a", "e0e6fb", "9aa8e4", "2a2940", 6), fin("2f2e46", "4a4868", "1a1930", None, 4)], 1.05, 2.3, (3, 11), 6, 4, mouth=(.4, .4, 1.8), blink=3.6, glide=.4)
    k.crest("Fin", .12, .42, hump(.7), .55, deg=14, n=3, m=8)
    k.crest("FinC", .12, .42, hump(.7), .55, deg=14, n=3, m=8, bottom=True)
    p = k.p(.62)
    k.leaf("Horn", [p + (.12, 0, -.1), p + (-.05, 0, .45), p + (-.45, 0, .85)], taper(.5), C_, thick=.16, count=1)
    k.tail(.9, 1.35, B)
    k.pecs(.56, -.12, .62, B)
    q = k.p(.52, PI)
    k.leaf("Keel", [q + (.2, 0, .1), q + (-.1, 0, -.22), q + (-.45, 0, -.42)], taper(.5), C_, thick=.16, count=1)
    return k.face((.82, .3, .28), (1.66, -.14, .34, .3, (1, 0, -.25)))


def cowfish(sheet, cell):
    body = body5(-1.5, 1.4, [.3, .8, 1.0, 1.05, .9], [.32, .85, 1.0, .95, .78], [.26, .78, 1.0, 1.0, .82], nose=4, tail=4)

    def skin(t, v, p):
        c = tones(v, "ffd51e", "ffc90e", "f5b000", .72, .15)
        # six-sided plates
        a, b = t * 7.5, v * 6 * 1.05
        row = np.floor(b)
        d = np.hypot((a + (row % 2) * .5) % 1 - .5, (b - row - .5) * .95)
        c = mix(c, hexc("e39a00"), step(.42, .52, d) * .75)
        c = mix(c, hexc("fff3b0"), step(.24, .17, d) * (1 - step(.78, .84, t)) * .95)
        return shade(gloss(c, t, v, "fffbe0"), v, .12)
    k = Kit(sheet, cell, body, skin, [fin("ffc20e", "ffe45a", "e09800", None, 6), fin("f0a800", "ffe9a0"), fin("ffc20e", "ffdc4a")], 1.5, 1.9, (2, 13), 6, 4, mouth=(.5, .4, 2.6), blink=2.9, glide=.35, bob=.12, sides=8, rings=9)
    for s in (1, -1):
        k.cone((.62, s * .5, .82), (.35, s * .28, 1), .24, 1.05, B, 7, (.22, s * .02, 0), 2)
        k.cone((-.85, s * .5, -.55), (-1, s * .35, -.35), .17, .5, B, 6)
    k.crest("Fin", .14, .36, hump(.62), .5, deg=16, m=7)
    k.crest("FinC", .14, .36, hump(.55), .5, deg=16, m=7, bottom=True)
    k.tail(1.0, 1.5, A)
    k.pecs(.48, -.2, .72, A, 30, 2)
    k.ball((1.42, 0, -.42), (.18, .22, .18), C_, "Body", 5, 8)
    return k.face((.86, .28, .33), (1.30, .02, .46, .38, (1, 0, 0)), look=(.95, .55, .08), arch=None)


def goatfish(sheet, cell):
    body = body5(-2.1, 1.75, [.24, .5, .74, .78, .56], [.22, .46, .62, .64, .46], [.14, .34, .52, .58, .46], nose=3, tail=5)

    def skin(t, v, p):
        c = tones(v, "e8263e", "ff4a58", "ffd9c8", .66, .14)
        c = scales(c, t, v, "b8142e", 16, 9, .5)
        c = mix(c, hexc("ffc93a"), band(v, .40 - .04 * t, .035, .02) * step(.08, .14, t) * (1 - step(.62, .72, t)))
        c = mix(c, hexc("ffb8a0"), step(.70, .8, t) * step(.35, .55, v) * .8)
        c = gill(c, t, v, .70, "c01c38", .8)
        return shade(gloss(c, t, v, "ffc0c0"), v, .08)
    k = Kit(sheet, cell, body, skin, [fin("e8263e", "ff9a7a", "c01a34", None, 6), fin("f03a4a", "ffb48c", "d02a40", None, 5), fin("ff8a7a", "ffd0b0")], 1.35, 2.9, (4, 15), 7, 4, mouth=(.35, .35, 2.2), blink=3.2, glide=.55, rings=16)
    k.crest("Fin", .50, .74, spiky(.72, 4, .2), .7, m=8)
    k.crest("FinB", .20, .38, hump(.5), .7, m=6)
    k.crest("FinC", .20, .36, hump(.45), .7, m=6, bottom=True)
    k.fork(.95, back=1.0, w=.5)
    k.pecs(.60, -.15, .68, B)
    k.pecs(.62, -.45, .55, B, 14, 1, .9, (-.7, .35, -1), name="Belly", across=X, m=4)
    for s in (1, -1):
        k.tube("Whisk" + "LR"[s < 0], [(1.36, s * .16, -.42), (1.22, s * .22, -.8), (.95, s * .28, -1.05), (.62, s * .3, -1.12)], .065, C_, Y, 3, lambda i: [(Y, 9 + 3 * i, 1, 0, .8 * i), (X, 8, 0, 1.7, i)], 5)
    return k.face((1.08, .16, .28), (1.62, -.2, .34, .26))


def red_snapper(sheet, cell):
    body = body5(-1.9, 1.75, [.25, .62, .98, 1.0, .68], [.24, .56, .78, .8, .58], [.16, .42, .64, .68, .54], nose=2.8, tail=5)

    def skin(t, v, p):
        c = tones(v, "e8302e", "f5524a", "ffd6c4", .66, .16)
        c = scales(c, t, v, "b81c26", 16, 9, .5)
        c = mix(c, hexc("ffc4ae"), step(.72, .84, t) * step(.4, .58, v) * .8)
        c = gill(c, t, v, .68, "c02028", .9)
        return shade(gloss(c, t, v, "ffd0c8"), v, .08)
    k = Kit(sheet, cell, body, skin, [fin("e02a2c", "ff7a66", "b01820", None, 10), fin("e8383a", "ff9a86", "c02028", None, 6)], 1.3, 3.0, (3, 15), 8, 4, mouth=(.4, .4, 1.9), blink=3.3, glide=.55)
    k.crest("Fin", .16, .78, spiky(.62, 9, .35), .5, n=2, m=18)
    k.crest("FinC", .16, .38, spiky(.5, 4, .25), .6, m=8, bottom=True)
    k.fork(1.1, back=1.0, w=.7)
    k.pecs(.56, -.18, .8, B)
    k.pecs(.60, -.62, .62, B, 14, 1, .9, (-.7, .35, -1), name="Belly", across=X, m=4)
    return k.face((1.02, .2, .30), (1.62, -.22, .4, .32))


def goby(sheet, cell):
    body = body5(-2.1, 1.45, [.24, .40, .54, .68, .70], [.22, .36, .46, .56, .58], [.18, .36, .52, .74, .78], nose=2.5, tail=5)
    dots = scatter(3, .012, .03, t=(.06, .72), v=(.05, .56))

    def skin(t, v, p):
        c = tones(v, "ffb45e", "ffd9a8", "fff4e2", .5, .2)
        c = mix(c, hexc("f58a22"), spots(t, v, dots, .15))
        return shade(gloss(c, t, v, "fffaf0"), v, .12)
    fd = [(.45, .25, .07, .05), (.6, .45, .08, .05), (.42, .65, .07, .05), (.68, .75, .07, .05)]
    k = Kit(sheet, cell, body, skin, [fin("ffd29a", "fff0da", "f5a04a", None, 5, .82, dots=fd, dot="f58a22"), fin("ffbf78", "fff0da", "f09038", None, 5, .82)], 1.5, 2.2, (4, 15), 9, 4, mouth=(.5, .4, 2.7), blink=2.6, glide=.6)
    k.crest("Fin", .54, .76, hump(.64), .5, m=8)
    k.crest("FinB", .20, .48, hump(.52), .5, m=8)
    k.crest("FinC", .20, .46, hump(.36), .5, m=7, bottom=True)
    k.tail(.95, 1.9, B)
    k.pecs(.60, -.3, .85, B, 26, 1.5, 1.8, (-.6, .75, -.45))
    k.pecs(.74, -.5, .5, B, 14, 1, 1.4, (-.2, .4, -1), name="Belly", across=X, m=5)
    return k.face((.90, .30, .35), (1.40, -.04, .50, .42, (1, 0, -.1)), look=(.9, .6, .3), arch=[(1, 6), (-1, 16), (-2, 20)])


def flounder(sheet, cell):
    body = body5(-1.8, 1.55, [.24, .8, 1.1, 1.05, .72], [.24, .8, 1.1, 1.0, .66], [.10, .22, .34, .42, .42], nose=2.6, tail=5)
    dots = scatter(8, .010, .034, v=(.06, .92))

    def skin(t, v, p):
        c = mix(flat(t, "a8622a"), hexc("8a4a1e"), spots(t, v, scatter(5, .05, .09, 300), .7) * .7)
        c = mix(c, hexc("e0a65a"), spots(t, v, dots, .15) * .9)
        c = mix(c, hexc("6e3a18"), band(v, .5 - .06 * np.sin(t * 3), .006, .008) * (1 - step(.62, .68, t)) * .7)
        c = mix(c, hexc("b87438"), step(.68, .8, t) * .5)
        c = gill(c, t, v, .69, "6e3a18", .8)
        return shade(c, v, .08, .08)
    k = Kit(sheet, cell, body, skin, [fin("a8622a", "eab866", "7a4018", None, 16), fin("b87034", "f0c47a", "7a4018", None, 6)], .95, 2.1, (4, 13), 7, 5, mouth=(.4, .4, 1.7), blink=3.5, glide=.45)
    k.crest("Fin", .10, .88, hump(.46, .4), .15, deg=11, n=2, m=18, flow=6)
    k.crest("FinC", .10, .76, hump(.46, .4), .15, deg=11, n=2, m=16, bottom=True, flow=6)
    k.tail(.9, 1.4, B)
    k.pecs(.58, -.15, .58, B)
    return k.face((.9, .26, .30), (1.42, -.12, .42, .32), look=(.7, 1, .1))


def pufferfish(sheet, cell):
    body = body5(-1.45, 1.45, [1.0, 1.25, 1.36, 1.3, 1.2], [1.0, 1.25, 1.36, 1.3, 1.2], [1.0, 1.28, 1.42, 1.38, 1.25], nose=2.2, tail=2.4)

    def skin(t, v, p):
        line = .56 + .03 * np.sin(t * 22)
        c = tones(v, "ff9a10", "ffb01e", "ffb01e", .9)
        c = mix(c, hexc("fff0cc"), step(line - .012, line + .012, v))
        c = mix(c, hexc("f58a0a"), spots(t, v, scatter(6, .02, .035, 400, v=(.03, .40)), .3) * .5)
        return shade(gloss(c, t, v, "fff0c0"), v, .12)
    k = Kit(sheet, cell, body, skin, [fin("ffa21a", "ffc648", "e07e08", None, 5), fin("ff9a10", "ffe08a"), fin("f5cf90", "fff6e0")], 1.6, 1.5, (0, 0), 0, 0, mouth=(.5, .4, 2.4), blink=2.7, glide=.3, bob=.14, rings=14, sides=18)
    k.rig.bones[0]["swing"] = [[[0, 0, 1], 6, 1, 0, 0, 0], [[1, 0, 0], 5, 0, 1.1, 1, 0], [[0, 1, 0], 5, 0, .8, 0, 0]]
    # spikes all round, kept off the face
    n = 52
    for i in range(n):
        z = 1 - 2 * (i + .5) / n
        a = i * 2.39996
        d = np.array([math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z])
        if d[0] > .55 and abs(d[2]) < .62 or d[0] < -.93:
            continue
        P = d * (1.4, 1.36, 1.3)
        r = (abs(P[0] / 1.45) ** 2.3 + (P[1] / 1.36) ** 2 + (P[2] / 1.3) ** 2) ** -.5
        k.cone(P * r * .95, d, .24, .34, B if d[2] > -.12 else C_, 5)
    k.tail(.85, 1.5, A, deg=24)
    k.pecs(.46, -.1, .62, A, 32, 2, 1.8, (-.5, 1, 0))
    return k.face((1.05, .26, .36), (1.4, -.04, .44, .40, (1, 0, 0)), look=(.95, .6, .05), arch=None)


def seahorse(sheet, cell):
    # stands upright: the trunk is a tube down an S-shaped line that ends in a curl
    line = [(.05, 0, .95), (-.30, 0, .5), (-.20, 0, -.1), (.02, 0, -.7), (-.08, 0, -1.25), (-.42, 0, -1.75), (-.45, 0, -2.35), (.0, 0, -2.8), (.62, 0, -2.62), (.72, 0, -2.05), (.32, 0, -1.8), (.05, 0, -2.08), (.25, 0, -2.32)]
    C = through(line, 34)
    head = body5(-1.0, 1.0, [.84, 1.04, 1.06, .94, .74], [.74, .92, .92, .82, .64], [.74, .94, .98, .88, .68], [1.4, 1.4, 1.4, 1.36, 1.3], nose=2.4, tail=2.4)

    def skin(t, v, p):
        return shade(gloss(tones(v, "ffc61a", "ffbe0e", "f5a800", .8, .15), t, v, "fff6c8", items=[(.55, .12, .07, .06), (.70, .16, .03, .04)]), v, .1)

    def trunk(u, v):
        c = mix(flat(u, "ffbe0e"), hexc("f29c00"), (1 - step(.10, .2, np.abs((u * 17) % 1 - .5))) * .55)
        return mix(c, hexc("ffe9a0"), step(.66, .72, v) * (1 - step(.42, .55, u)))
    sheet.paint(cell, (0, 128, 192, 128), trunk)
    sheet.paint(cell, C_, fin("f59a10", "ffd860", "d97e00", None, 5))
    head.paint(sheet, cell, skin)
    rig = Rig(1.0, 1.0, glide=.3, mouth=(.35, .3, 2.0), bob=.16, blink=3.1)
    rig.bones[0]["swing"] = [[[0, 1, 0], 5, 1, 0, 0, 0], [[1, 0, 0], 4, 0, .9, 1, 0]]
    head.add(rig, cell, 12, 14)
    k = Kit.__new__(Kit)
    k.cell, k.body, k.rig, k.L = cell, head, rig, 1.34
    ch = rig.chain("Trunk", C, 6, lambda i: [(Y, [3, 4, 6, 9, 12, 14][i], 1, 0, .8 + .6 * i), (Y, [2, 3, 4, 6, 8, 8][i], 0, .8, .5 * i), (Z, 4, 0, .7, .5 * i)], "Body")
    fat = curve([(0, .55), (.09, .74), (.18, .90), (.28, .74), (.40, .48), (.62, .32), (.85, .20), (1, .13)])
    tube(rig, cell, (0, 128, 192, 128), C, lambda a: float(fat(a)), Y, 9, ch)
    # snout: a short pipe with a bell at the end
    S = through([(.6, 0, 1.12), (1.0, 0, 1.0), (1.3, 0, .97), (1.52, 0, 1.0)], 5)
    tube(rig, cell, (0, 128, 40, 40), S, lambda a: .36 - .09 * math.sin(PI * a), Y, 8, lambda a, p: {"Body": 1.0})
    # the frill down the back and the crown
    back = lambda i: np.cross(Y, C[min(i + 1, 34)] - C[max(i - 1, 0)])
    for j in range(9):
        i = 1 + j * 2
        n = back(i) / np.linalg.norm(back(i))
        n = n if n[0] < 0 or j > 6 else -n
        r = float(fat(i / 34))
        w = ch(i / 34, C[0])
        k.cone(C[i] + n * r * .8, n + np.array((-.2, 0, .3)), .34 - .02 * j, .58 - .035 * j, C_, 4, weigh=w)
    for a in (150, 118, 88, 60):
        d = np.array((math.cos(a * PI / 180), 0, math.sin(a * PI / 180)))
        k.cone(np.array((0, 0, 1.4)) + d * .96, d, .36, .58, C_, 4)
    at = C[7] + np.array((-.72, 0, 0))
    ch2 = rig.chain("Fin", [at, at + (-.9, 0, .1)], 2, lambda i: [(Z, 22, 3, 0, .8 * i)], "Trunk2")
    fan(rig, cell, C_, at, (-1, 0, .1), Z, 1.9, 1.15, root=.16, thick=.14, n=3, m=7, ch=ch2)
    f = Face(rig)
    for s in (1, -1):
        f.eye((.46, s * .55, 1.56), (.75, s * .9, .1), .34)
        f.sticker("cheek", (.36, s * .6, 1.04), (.45, s, -.05), .42, .29, n=8, m=2)
    f.sticker("mouth", (.72, 0, .85), (.75, 0, -1), .4, .28)
    return rig


def pipefish(sheet, cell):
    body = body5(-8.4, 2.5, [.10, .18, .24, .29, .33, .37, .41, .43, .52, .18, .20], [.10, .18, .24, .29, .33, .37, .41, .43, .50, .16, .20], [.10, .17, .23, .28, .32, .36, .40, .42, .50, .16, .20], [0, 0, 0, 0, 0, 0, 0, 0, 0, .04, .08], nose=20, tail=12)

    def skin(t, v, p):
        c = tones(v, "ffb63c", "ffcf70", "fff0cc", .6, .15)
        c = mix(c, hexc("e8821a"), band((t * 24 + .5) % 1, .5, .25, .06) * (1 - step(.74, .77, t)) + band((t * 38) % 1, .5, .22, .08) * step(.86, .88, t))
        return shade(c, v, .1, .06)
    k = Kit(sheet, cell, body, skin, [fin("ffc878", "fff0d8", "f0a040", None, 6)], .7, 1.7, (8, 11), 7, 4, mouth=(.4, .3, 1.8), blink=3.3, glide=.35, rings=44, sides=10, lag=.72, even=.9)
    k.crest("Fin", .62, .71, hump(1.0), .3, deg=20, m=7)
    k.tail(1.35, 1.7, A)
    k.pecs(.745, 0, .5, A, 30, 3, 1.4, m=4)
    return k.face((.55, .16, .31), (2.36, .06, .28, .24, (1, 0, -.4)), cheek=(.50, -.20), arch=[(1.6, 16), (.6, 20), (-1.0, 50), (-2.4, 56), (-5.6, 190), (-7.4, 212)])


def mandarinfish(sheet, cell):
    body = body5(-1.8, 1.55, [.28, .52, .74, .8, .66], [.26, .48, .62, .68, .56], [.2, .42, .6, .68, .58], nose=2.7, tail=5)

    def skin(t, v, p):
        a = np.sin(t * 19 + 2.6 * np.sin(v * 9)) + np.cos(v * 15 + 2.2 * np.sin(t * 13))
        c = mix(flat(t, "1458e0"), hexc("1f86f5"), step(.3, .7, v))
        c = mix(c, hexc("0c2a90"), band(a, .3, .92, .15) * .7)
        c = mix(c, hexc("ff9e1e"), band(a, .3, .64, .1))
        c = mix(c, hexc("4fe0cc"), step(.70, .8, t) * step(.48, .58, v))
        return shade(c, v, .08, .05)

    def wavy(a, b):
        c = mix(flat(a, "1f62e8"), hexc("ff9a1e"), step(.18, .42, a))
        c = mix(c, hexc("2468f0"), band((a * 3.4 + .25 * np.cos(b * 12 * PI)) % 1, .5, .16, .08) * step(.3, .5, a))
        c = mix(c, hexc("ff5a28"), rays(b, 6) * .7 * step(.2, .4, a))
        return mix(c, hexc("1440c0"), np.maximum(step(.86, .92, a), step(.43, .47, np.abs(b - .5))))
    k = Kit(sheet, cell, body, skin, [wavy, fin("18a0e8", "ffb42a", "1440c0", "2468f0", 6, .88)], 1.25, 1.9, (3, 14), 8, 4, mouth=(.45, .4, 2.3), blink=2.9, glide=.5)
    k.crest("Fin", .22, .62, lambda b: 1.55 * math.sin(PI * min(1, b * .85 + .12)) ** .5 * (1 - .10 * abs(math.cos(PI * 5 * b))), .55, deg=12, m=15, n=4)
    p = k.p(.70)
    k.leaf("Horn", [p + (.1, 0, -.1), p + (0, 0, .4), p + (-.2, 0, .75)], petal(.36), A, count=1)
    k.crest("FinC", .16, .44, hump(.8), .6, deg=12, m=8, bottom=True)
    k.tail(1.65, 2.2, A, scallop=.12, m=12)
    k.pecs(.58, -.15, 1.15, B, 26, 1.5, 1.8, (-.75, .75, -.3))
    k.pecs(.66, -.5, .85, A, 18, 1, 1.7, (-.35, .6, -1), name="Belly", across=X, m=6)
    return k.face((.92, .22, .30), (1.46, -.14, .42, .32))


def lionfish(sheet, cell):
    body = body5(-1.6, 1.5, [.28, .58, .82, .9, .74], [.28, .55, .72, .78, .64], [.2, .44, .62, .72, .62], nose=2.6, tail=5)

    def skin(t, v, p):
        x = p[..., 0] + .12 * np.sin(p[..., 2] * 3)
        c = tones(v, "ffe6c4", "ffedd4", "fff6e8", .6, .2)
        c = mix(c, hexc("d8521e"), band((x * 2.5) % 1, .5, .27, .08) * (1 - step(.86, .92, t)) * (1 - step(.9, 1, v)))
        return shade(c, v, .1, .04)

    def quill(a, b):
        return mix(flat(a, "ffe9cc"), hexc("e8561e"), band((a * 4.2) % 1, .5, .24, .06))
    fd = [(.45, .2, .05, .05), (.62, .38, .05, .05), (.45, .55, .05, .05), (.68, .7, .05, .05), (.8, .5, .05, .05), (.5, .85, .05, .05)]
    k = Kit(sheet, cell, body, skin, [quill, fin("ffd9b4", "fff2de", "f5a878", None, 6, dots=fd, dot="f0641e")], .95, 1.6, (3, 12), 7, 4, mouth=(.45, .4, 1.9), blink=3.2, glide=.4)
    for i in range(9):  # tall separate spines along the back
        t = .82 - i * .068
        p = k.p(t)
        g = (82 - i * 6) * PI / 180
        h = 1.5 * math.sin(PI * (.28 + .5 * i / 8)) ** .8
        d = np.array((-math.cos(g), 0, math.sin(g)))
        k.leaf(f"Spine_{i}", [p - d * .1, p + d * h * .5 + (0, (-1) ** i * .1, 0), p + d * h + (-.12, (-1) ** i * .16, 0)], lambda a: .27 - .05 * a if a < .99 else .12, A, thick=.16, n=5, m=2, count=1, swing=lambda j, i=i: [(X, 6, 1, 0, .5 * i), (Y, 4, 0, 1.4, .5 * i)])
    for s in (1, -1):  # side fins: a fan of long feathers
        at = k.side(.60, -.12, s)
        for i in range(6):
            g = (-38 + i * 25) * PI / 180
            d = np.array((-math.cos(g) * .8, s * .62, -math.sin(g)))
            h = 1.65 - .10 * abs(i - 2.5)
            k.leaf(f"Side{'LR'[s < 0]}{i}", [at, at + d * h * .5, at + d * h + (-.12, 0, 0)], petal(.56), B, (math.sin(g), 0, -math.cos(g)), .1, 5, 2, 1, lambda j, s=s, i=i: [((s, 0, 0), 12, 1, 0, .35 * i, 0), ((0, 0, s), 14, 1, 0, .8 + .35 * i, 0)])
        k.leaf("Brow" + "LR"[s < 0], [(1.0, s * .3, .6), (1.15, s * .42, .95), (1.1, s * .5, 1.2)], lambda a: .17, A, thick=.12, n=3, count=1)
        k.leaf("Chin" + "LR"[s < 0], [(1.25, s * .3, -.45), (1.45, s * .42, -.75), (1.4, s * .5, -.95)], lambda a: .18, A, thick=.12, n=3, count=1)
    k.crest("FinC", .16, .38, hump(.6), .6, B, m=7, bottom=True)
    k.tail(.95, 1.6, B)
    k.pecs(.58, -.58, .7, B, 14, 1, .9, (-.4, .3, -1), name="Belly", across=X, m=4)
    return k.face((.84, .24, .30), (1.42, -.14, .4, .3))


def frogfish(sheet, cell):
    body = body5(-1.5, 1.45, [.35, .85, 1.12, 1.1, .92], [.4, .9, 1.08, 1.05, .9], [.3, .72, .95, 1.0, .85], nose=2.8, tail=4)
    dots = scatter(12, .018, .045, 900)

    def skin(t, v, p):
        c = tones(v, "ff9212", "ff8408", "ffb84a", .74, .16)
        c = mix(c, hexc("d8400e"), spots(t, v, dots, .15) * .9)
        return shade(gloss(c, t, v, "ffd890"), v, .1)
    fd = [(.45, .25, .07, .06), (.6, .55, .08, .06), (.42, .8, .07, .06)]
    k = Kit(sheet, cell, body, skin, [fin("f5760a", "ffb03a", "d8500a", None, 6, dots=fd, dot="d8400e"), fin("f57c0c", "ffa830", "d8500a", None, 4), fin("f57c0c", "ffd050")], 1.0, 1.2, (2, 12), 8, 6, mouth=(.55, .45, 1.5), blink=3.4, glide=.35, bob=.12)
    k.crest("Fin", .16, .50, lambda b: .95 * math.sin(PI * min(1, b * .9 + .1)) ** .5 * (1 - .12 * abs(math.cos(PI * 5 * b))), .5, deg=11, m=15, n=3)
    k.crest("FinC", .16, .34, hump(.45), .5, deg=11, m=6, bottom=True)
    k.tail(1.2, 1.8, A, scallop=.12, m=10)
    for s in (1, -1):  # it walks on its fins
        for name, t, z, r, lag in (("Side", .42, -.55, .62, 0), ("Belly", .72, -.75, .48, 1.5)):
            at = k.side(t, z, s)
            o = np.array((-.1, s * .55, -.9))
            ch = k.rig.chain(name + "LR"[s < 0], [at, at + o * r * 1.4], 2, lambda i, s=s, lag=lag: [(Y, 20, 1, 0, lag + (PI if s > 0 else 0) + .8 * i), ((s, 0, 0), 9, 1, 0, lag + 1 + .8 * i)])
            fan(k.rig, cell, B, at, o, X, 1.5, r * 1.75, root=.34, thick=.46, n=4, m=7, scallop=.12, ch=ch)
    p = k.p(.80)
    k.tube("Lure", [p + (0, 0, -.1), p + (.02, 0, .45), p + (.2, 0, .85), p + (.52, 0, .85)], .085, C_, Y, 3, lambda i: [(Y, 9, 0, 1.6, .7 * i), (X, 8, 1, 0, .7 * i)])
    k.ball(p + (.6, 0, .78), .17, C_, "Lure3", 5, 7, u=(.6, 1))
    return k.face((.86, .42, .31), (1.40, -.20, .80, .60, (1, 0, -.1)), look=(.7, 1, .25), cheek=(.88, -.02))


def grouper(sheet, cell):
    body = body5(-1.9, 1.75, [.32, .68, .94, 1.0, .74], [.3, .64, .86, .9, .72], [.2, .5, .72, .78, .66], nose=2.7, tail=5)
    blot = scatter(21, .03, .06, 700, gap=.004, v=(.04, .72))

    def skin(t, v, p):
        c = tones(v, "c8924a", "dca860", "ffe6b4", .74, .14)
        c = mix(c, hexc("7a4a22"), spots(t + .012 * np.sin(v * 40), v + .02 * np.sin(t * 60), blot, .12) * .92)
        c = gill(c, t, v, .68, "6a3c1a", .9)
        return shade(gloss(c, t, v, "fff0cc", .5), v, .1)
    fd = scatter(4, .05, .08, 200, t=(.35, .9), v=(.1, .9), tall=.8)
    k = Kit(sheet, cell, body, skin, [fin("8a5626", "c8924a", "5a3416", None, 10, dots=fd, dot="5a3416"), fin("a86c30", "dca860", "5a3416", None, 6, dots=fd, dot="6a3c1a")], .95, 2.4, (3, 14), 7, 4, mouth=(.5, .45, 1.4), blink=3.8, glide=.45)
    k.crest("Fin", .16, .78, spiky(.5, 9, .35), .5, n=2, m=18)
    k.crest("FinC", .16, .40, hump(.5), .5, m=8, bottom=True)
    k.tail(.95, 1.6, B)
    k.pecs(.56, -.2, .8, B)
    k.pecs(.62, -.72, .55, B, 14, 1, 1.0, (-.6, .35, -1), name="Belly", across=X, m=4)
    return k.face((.98, .34, .28), (1.66, -.24, .74, .62, (1, 0, -.1)), cheek=(.88, -.02), arch=[(1, 6), (-1, 16), (-2, 20)])


def cuttlefish(sheet, cell):
    body = body5(-2.7, 1.3, [.40, .92, 1.20, 1.08, .86], [.28, .62, .80, .84, .78], [.50, 1.05, 1.26, 1.10, .94], [0, 0, 0, 0, -.05], nose=2.6, tail=2.6)

    def skin(t, v, p):
        c = tones(v, "e07a3a", "f0a062", "ffe0ba", .62, .14)
        w = (t * 10 + .5 * np.sin(v * 16)) % 1
        c = mix(c, hexc("c04e1e"), band(w, .5, .24, .08) * (1 - step(.60, .66, t)) * (1 - step(.66, .76, v)))
        c = mix(c, hexc("ffd8a8"), step(.72, .95, t) * .6)
        return shade(gloss(c, t, v, "fff0dc", items=[(.68, .12, .035, .07), (.62, .2, .015, .035)]), v, .1)

    def arm(u, v):
        return mix(mix(flat(u, "ea8a48"), hexc("f8ae70"), step(.1, .8, u)), hexc("ffd9b0"), step(.62, .7, v))
    k = Kit(sheet, cell, body, skin, [fin("b8a8f0", "eae4ff", "8a86e0", None, 14), fin("f0a062", "ffd2a0"), arm], .8, 1.5, (3, 7), 5, 4, mouth=(.4, .3, 1.8), blink=3.1, glide=.4, bob=.12, sides=16)
    # a skirt that ripples along both sides
    n, m = 2, 26
    for s in (1, -1):
        rows = []
        for j in range(5):
            at = k.side(.10 + j * .15, -.08, s)
            rows.append(k.rig.chain(f"Skirt{'LR'[s < 0]}{j}", [at, at + (0, s * .6, -.05)], 1, lambda i, j=j, s=s: [((s, 0, 0), 26, 2, 0, 1.25 * (4 - j), 0)]))
        b = np.linspace(0, 1, m + 1)
        root = np.stack([k.side(.06 + .68 * q, -.08, s) for q in b])
        w = np.array([.85 * math.sin(PI * min(1, .12 + .82 * q)) ** .5 for q in b])
        P = np.stack([root + np.stack([-.25 * w * a, s * w * 1.25 * a, .20 * np.sin(b * 30) * a - .18 * a], -1) for a in np.linspace(0, 1, n + 1)])

        def ch(a, p, rows=rows, x0=root[0, 0], x1=root[-1, 0]):
            q = float(np.clip((p[0] - x0) / (x1 - x0) * 4, 0, 3.999))
            i, w = int(q), {}
            for r, f in ((rows[i], 1 - q % 1), (rows[i + 1], q % 1)):
                for bn, x in r(a, p).items():
                    w[bn] = w.get(bn, 0) + x * f
            return w
        plate(k.rig, P, cell, A, .10, ch)
    for i in range(8):  # short arms that hang from the face
        s = 1 if i % 2 else -1
        j = i // 2
        at = np.array((1.05 - .12 * j, s * (.14 + .18 * j), -.42 - .03 * j))
        P = [at, at + (.62, s * .08 * j, .02), at + (.92, s * .14 * j, -.60), at + (.62, s * .17 * j, -1.15 + .08 * j), at + (.98, s * .18 * j, -1.35 + .08 * j)]
        k.tube(f"Arm{i}", P, lambda a: .25 * (1 - a) ** .5 + .06, C_, Y, 3, lambda q, i=i: [(Y, 7 + 5 * q, 1, 0, .7 * q + .8 * i), (X, 5 + 3 * q, 0, 1.2, .8 * q + i)], 6, "Body")
    return k.face((.42, .34, .42), None, look=(.75, 1, .12), cheek=(.42, -.20))


REEF = {"blue-tang": blue_tang, "yellow-tang": yellow_tang, "butterflyfish": butterflyfish, "damselfish": damselfish, "angelfish": angelfish, "moorish-idol": moorish_idol,
        "wrasse": wrasse, "parrotfish": parrotfish, "triggerfish": triggerfish, "cowfish": cowfish, "goatfish": goatfish, "red-snapper": red_snapper, "goby": goby, "flounder": flounder,
        "pufferfish": pufferfish, "seahorse": seahorse, "pipefish": pipefish, "mandarinfish": mandarinfish, "lionfish": lionfish, "frogfish": frogfish, "grouper": grouper, "cuttlefish": cuttlefish}
