"""The six test fish. Each function paints its cell and returns its rig."""
from fishkit import *

A, B, C_ = AREAS["a"], AREAS["b"], AREAS["c"]


def rays(b, n, w=0.1):
    """Soft lines fanning out from a fin's root."""
    k = b * n
    return 1 - step(w * 0.4, w * 1.6, np.abs(k - np.round(k)))


def shade(c, v, dark=0.16, light=0.10):
    """Lighter towards the back, a touch darker under the belly."""
    c = mix(c, np.ones(3), light * (1 - step(0.0, 0.45, v)))
    return mix(c, c * np.array([0.62, 0.52, 0.66]), dark * 2 * step(0.68, 1.0, v))


X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def paddle(s, deg, rate=1.0, speed=0.0, rest=0.0):
    """A side fin's motion: the root rows, the tip follows late. s = +1 on the fish's left."""
    return lambda i: [((0, 0, s), deg * (0.75 if i else 1), rate, speed, 0.9 * i + (0.5 if s > 0 else 0), rest * (not i)),
                      ((-s, 0, 0), deg * 0.7, rate, speed, 1.2 + 0.9 * i, 0)]


def sway(deg, rate=1.0, lag=0.0, speed=0.0, axis=X):
    """An upright fin that bends from side to side, more towards the tip."""
    return lambda i: [(axis, deg * (1 + 0.5 * i), rate, speed, lag + 0.8 * i)]


def clownfish(sheet, cell):
    orange, deep, white, ink = hexc("ff8a14"), hexc("f26a08"), hexc("fffaf3"), hexc("4a1c12")
    body = Loft(-1.5, 1.45, up=[(0, .5), (.3, 1.0), (.62, 1.18), (1, 1.12)], down=[(0, .48), (.3, .92), (.62, 1.05), (1, 1.0)],
                wide=[(0, .3), (.3, .74), (.65, .98), (1, .96)], mid=[(0, .05), (.6, 0), (1, -.05)], nose=2.3, tail=3.4)

    def skin(t, v, p):
        x, z = p[..., 0], p[..., 2]
        c = mix(np.broadcast_to(orange, x.shape + (3,)), deep, step(.55, 1, v) * .7)
        for x0, w, bow in ((.18, .27, .2), (-.72, .19, -.1), (-1.36, .13, 0)):
            d = np.abs(x - (x0 + bow * (1 - (z / 1.1) ** 2)))
            c = mix(c, ink, 1 - step(w + .055, w + .085, d))
            c = mix(c, mix(white, hexc("e2d8ee"), step(.55, 1, v)), 1 - step(w - .015, w + .015, d))
        c = mix(c, hexc("ffd9a0"), spots(t, v, [(.83, .13, .035, .07), (.77, .2, .018, .04)]))
        return shade(c, v, .1)
    body.paint(sheet, cell, skin)

    def fin(a, b):
        c = mix(np.broadcast_to(deep, a.shape + (3,)), hexc("ffa030"), step(0, .7, a))
        c = mix(c, hexc("e05a06"), rays(b, 6) * step(.1, .3, a) * .8)
        edge = np.maximum(step(.74, .78, a), step(.41, .44, np.abs(b - .5)) * step(.15, .5, a))
        return mix(c, ink, edge)
    sheet.paint(cell, A, fin)

    rig = Rig(1.25, glide=.55, mouth=(.45, .4, 2.6), bob=.10, blink=2.9)
    rig.spine([.05, -.55, -1.05], [9, 13, 15], .55, head=9, roll=4)
    body.add(rig, cell, 14, 16)
    top = rig.chain("Fin", [(.3, 0, 1.0), (0, 0, 1.9)], 2, sway(7, lag=.6))
    back = rig.chain("FinB", [(-.8, 0, .7), (-1.2, 0, 1.4)], 2, sway(9, lag=1.4))
    low = rig.chain("FinC", [(-.8, 0, -.7), (-1.2, 0, -1.3)], 2, sway(-9, lag=1.4))
    crest(rig, cell, A, body, .74, .40, lambda b: .72 * math.sin(PI * min(1, b * .9 + .1)) ** .55, lean=.3, thick=.2, ch=top)
    crest(rig, cell, A, body, .42, .12, lambda b: .66 * math.sin(PI * min(1, b * .9 + .1)) ** .55, lean=.55, thick=.18, ch=back)
    crest(rig, cell, A, body, .40, .14, lambda b: .6 * math.sin(PI * min(1, b * .9 + .1)) ** .55, lean=.55, thick=.18, bottom=True, ch=low)
    tail = rig.chain("Tail", [(-1.3, 0, .05), (-2.45, 0, .05)], 3, lambda i: [(Z, 17, 1, 0, 2.2 + .6 * i)])
    fan(rig, cell, A, (-1.3, 0, .05), (-1, 0, 0), (0, 0, 1), 1.9, 1.12, root=.24, thick=.24, n=5, m=8, ch=tail)
    for s in (1, -1):
        side = "L" if s > 0 else "R"
        at, out = np.array((-.12, s * .86, -.28)), np.array((-.8, s * .62, -.12))
        fan(rig, cell, A, at, out, (0, 0, 1), 1.9, .92, root=.14, thick=.17, ch=rig.chain("Side" + side, [at, at + out * .9], 2, paddle(s, 26, 1.5, 0, 12)))
        at, out = np.array((.35, s * .4, -.88)), np.array((-.45, s * .3, -1))
        fan(rig, cell, A, at, out, (1, 0, 0), 1.3, .62, root=.14, thick=.16, n=3, m=6, ch=rig.chain("Belly" + side, [at, at + out * .55], 1, lambda i: [((s, 0, 0), 16, 1, 0, 1), (Y, 12, 1, 0, 2)]))
    f = Face(rig)
    for s in (1, -1):
        f.eye((1.0, s * .5, .2), (.85, s * .62, .06), .34)
        f.sticker("cheek", (.95, s * .62, -.24), (.6, s * .8, -.05), .36, .25, n=8, m=2)
    f.sticker("mouth", (1.3, 0, -.3), (1, 0, -.35), .46, .32)
    return rig


def bluefin_tuna(sheet, cell):
    body = Loft(-2.1, 2.1, up=[(0, .13), (.18, .36), (.5, .84), (.75, .86), (1, .6)], down=[(0, .13), (.18, .36), (.5, .84), (.75, .84), (1, .6)],
                wide=[(0, .1), (.18, .28), (.5, .66), (.78, .7), (1, .52)], mid=[(0, 0), (1, .02)], nose=2.6, tail=6)
    navy, blue, sky, yel, pale = map(hexc, ("0d3f9e", "1f6fe0", "59a8ff", "ffd21a", "e8f3fb"))

    def skin(t, v, p):
        line = .43 - .05 * np.sin(t * PI)
        c = mix(np.broadcast_to(navy, t.shape + (3,)), blue, step(.12, .3, v))
        c = mix(c, sky, spots(t, v, [(.68, .16, .07, .035), (.79, .15, .018, .03)]) * .9)
        c = mix(c, yel, step(line - .012, line + .008, v) * step(.10, .16, t))
        c = mix(c, pale, step(line + .075, line + .095, v))
        low = step(line + .1, line + .12, v)
        ribs = np.abs(((t * 11 + v * 1.6) % 1) - .5)
        c = mix(c, hexc("bcd6ea"), low * (1 - step(.07, .13, ribs)) * step(.18, .28, t) * (1 - step(.58, .62, t)) * (1 - step(.7, .82, v)))
        gill = np.abs(t - (.70 - .035 * ((v - .52) / .3) ** 2))
        c = mix(c, hexc("7fa9cf"), (1 - step(.004, .010, gill)) * step(.3, .34, v) * (1 - step(.76, .8, v)))
        c = mix(c, navy, 1 - step(.06, .13, t))
        return shade(c, v, .12, .06)
    body.paint(sheet, cell, skin)

    def fin(a, b):
        c = mix(np.broadcast_to(hexc("f5b400"), a.shape + (3,)), hexc("ffe04a"), step(.1, .8, a))
        return mix(c, hexc("d98d00"), rays(b, 4) * .55 * step(.05, .25, a) * (1 - step(.8, .95, a)))

    def bluefin(a, b):
        c = mix(np.broadcast_to(navy, a.shape + (3,)), blue, step(.1, .5, a))
        c = mix(c, yel, step(.42, .8, a) * step(.25, .6, b))
        return mix(c, hexc("0a2f7c"), rays(b, 4) * .4 * (1 - step(.7, .9, a)))
    sheet.paint(cell, A, fin)
    sheet.paint(cell, B, bluefin)

    rig = Rig(1.55, glide=.6, mouth=(.35, .35, 3.1), bob=.06, blink=3.7)
    rig.spine([.35, -.35, -.95, -1.45, -1.85], [2.5, 5, 9, 13, 15], .5, head=5, roll=3)
    body.add(rig, cell, 17, 14)
    taper = lambda w, p=.8: (lambda a: w * (1 - a) ** p + .02)
    for s in (1, -1):
        side = "L" if s > 0 else "R"
        path = [(-1.85, 0, s * .02), (-2.25, 0, s * .35), (-2.45, 0, s * .85), (-2.95, 0, s * 1.35)]
        leaf(rig, cell, B, path, taper(.62), (-1, 0, 0), .16, 6, 2, ch=rig.chain("TailT" if s > 0 else "TailB", path, 2, lambda i: [(Z, 9, 1, 0, 2.9 + .5 * i), (X, s * 7, 1, 0, 2.9 + .5 * i)]))
        path = [(.5, s * .42, -.12), (.1, s * .95, -.2), (-.35, s * 1.15, -.35), (-.75, s * 1.2, -.42)]
        leaf(rig, cell, B, path, taper(.42), (0, 0, 1), .12, 5, 2, ch=rig.chain("Side" + side, path, 2, lambda i: [((s, 0, 0), 14, .5, 0, .8 * i, 0), ((0, 0, s), 9, .5, 0, 1 + .8 * i, 0)]))
        path = [(.6, s * .3, -.68), (.4, s * .42, -1.0), (.1, s * .5, -1.25)]
        leaf(rig, cell, A, path, taper(.4), (1, 0, 0), .12, 4, 2, ch=rig.chain("Belly" + side, path, 1, lambda i: [((s, 0, 0), 11, .5, 0, 1.2)]))
    for name, path, w, d in (("Fin", [(.52, 0, .7), (.35, 0, 1.15), (.0, 0, 1.45), (-.1, 0, 1.62)], taper(.85, .7), 7),
                             ("FinB", [(-.35, 0, .6), (-.6, 0, 1.0), (-.95, 0, 1.25), (-1.35, 0, 1.42)], taper(.6), 9),
                             ("FinC", [(-.35, 0, -.6), (-.6, 0, -1.0), (-.95, 0, -1.25), (-1.35, 0, -1.42)], taper(.6), -9)):
        leaf(rig, cell, A, path, w, (1, 0, 0), .15, 5, 2, ch=rig.chain(name, path, 2, sway(d, lag=1.2)))
    for s in (1, -1):
        for i in range(5):
            x = -.78 - i * .2
            z = float(body.at(np.array((x + 2.1) / 4.2), np.array(0.0))[2])
            leaf(rig, cell, A, [(x, 0, s * (z - .08)), (x - .06, 0, s * (z + .08)), (x - .16, 0, s * (z + .19))], taper(.2), (1, 0, 0), .1, 2, 2)
    f = Face(rig)
    for s in (1, -1):
        f.eye((1.22, s * .5, .2), (.35, s, .1), .27)
        f.sticker("cheek", (1.12, s * .6, -.2), (.25, s, -.05), .32, .22, n=8, m=2)
    f.sticker("mouth", (1.8, 0, -.26), (1, 0, -.7), .5, .36)
    return rig


def hammerhead(sheet, cell):
    top, topl, belly, ink = map(hexc, ("5663c4", "7f8ce6", "fff1ea", "2c2a6a"))
    body = Loft(-2.1, 1.75, up=[(0, .15), (.2, .42), (.55, .86), (.8, .74), (1, .44)], down=[(0, .15), (.2, .4), (.55, .78), (.8, .66), (1, .42)],
                wide=[(0, .1), (.2, .36), (.55, .8), (.8, .74), (1, .5)], mid=[(0, .05), (.55, 0), (1, .02)], nose=4, tail=6)

    def skin(t, v, p):
        line = .60 + .025 * np.sin(t * 9) + .16 * (1 - step(.1, .35, t))
        c = mix(np.broadcast_to(topl, t.shape + (3,)), top, step(.02, .32, v))
        c = mix(c, hexc("98a4f2"), spots(t, v, [(.62, .2, .02, .045), (.56, .27, .016, .035), (.51, .18, .02, .04), (.44, .25, .014, .035), (.38, .17, .014, .04), (.68, .3, .012, .03)]) * .9)
        c = mix(c, belly, step(line - .012, line + .012, v))
        for g in (.70, .735, .77):
            c = mix(c, ink, (1 - step(.004, .009, np.abs(t - g + .03 * (v - .45)))) * step(.36, .39, v) * (1 - step(.52, .55, v)))
        return shade(c, v, .1, .05)
    body.paint(sheet, cell, skin)

    def fin(a, b):
        c = mix(np.broadcast_to(top, a.shape + (3,)), topl, step(.1, .9, a) * .6)
        return mix(c, hexc("4450aa"), rays(b, 4) * .25)

    # head: u = middle to end, v = top round the front to the bottom
    def head(u, v):
        line = .40 + .10 * np.cos(u * PI * 2.0) - .05 * u
        c = mix(np.broadcast_to(topl, u.shape + (3,)), top, step(.0, .3, v))
        c = mix(c, hexc("a9b3f6"), spots(u, v, [(.25, .14, .16, .05)]) * .8)
        c = mix(c, belly, step(line - .012, line + .012, v))
        return shade(c, v, .08, .04)
    sheet.paint(cell, A, fin)
    sheet.paint(cell, B, head)

    rig = Rig(.72, glide=.45, mouth=(.4, .4, 1.5), bob=.12, blink=4.1)
    rig.spine([.3, -.35, -.95, -1.45, -1.85], [5, 8, 11, 13, 14], .55, head=11, roll=6)
    body.add(rig, cell, 16, 14)
    # the hammer: a rounded bar across the front
    k, sides = 12, 12
    y = np.sin(np.linspace(-1, 1, k + 1) * PI / 2)
    th = np.linspace(0, 2 * PI, sides + 1)
    Y, H = np.meshgrid(y, th, indexing="ij")
    cap = np.sqrt(np.clip(1 - np.abs(Y) ** 5, 0, 1))
    swell = 1 + .14 * np.abs(Y) ** 2
    P = np.stack([1.72 - .16 * Y**2 + .46 * np.sin(H) * cap * swell, 1.42 * Y, .04 + .47 * np.cos(H) * cap * swell], -1)
    V = np.where(H <= PI, H / PI, (2 * PI - H) / PI * .3)  # behind the bar stays blue
    rig.grid(P, np.abs(Y), V, cell, B, weigh=lambda i, j, p: {"Body": 1})

    taper = lambda w, p=.75: (lambda a: w * (1 - a**1.7) ** p + .01)
    def fin(name, path, w, chord, thick, n, swing, count=2):
        leaf(rig, cell, A, path, w, chord, thick, n, 2, ch=rig.chain(name, path, count, swing))
    fin("Fin", [(.25, 0, .55), (.0, 0, 1.0), (-.3, 0, 1.35), (-.62, 0, 1.55)], taper(.95), (1, 0, 0), .22, 5, sway(7, lag=1))
    for s in (1, -1):
        side = "L" if s > 0 else "R"
        fin("Side" + side, [(.55, s * .5, -.32), (.4, s * .95, -.6), (.1, s * 1.3, -.85), (-.2, s * 1.45, -1.05)], taper(.66), (1, 0, .1), .2, 6,
            lambda i: [((s, 0, 0), 13 + 4 * i, .5, 0, .9 * i, 5), ((0, 1, 0), 8, .5, 0, 1.3 + .9 * i, 0)])
        fin("Belly" + side, [(-1.3, s * .12, -.18), (-1.45, s * .3, -.36), (-1.65, s * .38, -.5)], taper(.3), (1, 0, 0), .1, 3, lambda i: [((s, 0, 0), 10, 1, 0, 2)], 1)
    fin("TailT", [(-1.95, 0, .05), (-2.3, 0, .4), (-2.55, 0, .85), (-2.95, 0, 1.3)], taper(.62), (-1, 0, 0), .2, 6, lambda i: [(Z, 12, 1, 0, 3.2 + .6 * i), (X, 8, 1, 0, 3.2 + .6 * i)])
    fin("TailB", [(-1.95, 0, .05), (-2.2, 0, -.25), (-2.35, 0, -.5), (-2.6, 0, -.8)], taper(.5), (-1, 0, 0), .18, 5, lambda i: [(Z, 12, 1, 0, 3.2 + .6 * i), (X, -8, 1, 0, 3.2 + .6 * i)])
    f = Face(rig)
    for s in (1, -1):
        f.eye((1.9, s * 1.12, .1), (.9, s * .42, .06), .29, open=130, tuck=(-.25, -s * .95, -.05))
        f.sticker("cheek", (2, s * .7, -.16), (1, s * .1, -.15), .3, .2, n=8, m=2)
    f.sticker("mouth", (2.1, 0, -.16), (1, 0, -.3), .5, .34)
    return rig


def moray_eel(sheet, cell):
    olive, dark, spot, cream = map(hexc, ("9aa81e", "6d7f1c", "e6e02c", "f2e79a"))
    L0, L1 = -5.4, 2.1
    body = Loft(L0, L1, up=[(0, .18), (.2, .42), (.6, .64), (.84, .78), (1, .62)], down=[(0, .18), (.2, .42), (.6, .62), (.84, .72), (1, .62)],
                wide=[(0, .08), (.2, .3), (.6, .52), (.86, .70), (.95, .6), (1, .5)], mid=[(0, 0), (.8, 0), (1, 0)], nose=9, tail=8)
    rng = np.random.default_rng(4)
    # spots spread evenly by keeping the ones that have room
    pts = []
    for _ in range(4000):
        t, v = rng.uniform(.02, .95), rng.uniform(.02, .66)
        r = rng.uniform(.012, .021)
        if all(((t - q[0]) / (r + q[2] + .010)) ** 2 + ((v - q[1]) / ((r + q[2]) * 3.2 + .035)) ** 2 > 1 for q in pts):
            pts.append((t, v, r, r * 3.2))

    def skin(t, v, p):
        c = mix(np.broadcast_to(dark, t.shape + (3,)), olive, step(.0, .5, v) * .7 + step(.72, .95, t) * .5)
        c = mix(c, spot, spots(t, v, pts, .1))
        # the back fin is the body's own top line pulled up, so it bends without gaps
        back = np.clip(v * 7, 0, 1)
        fin = mix(mix(np.broadcast_to(spot, t.shape + (3,)), dark, step(.16, .24, back)), olive, step(.3, 1, back) * .5)
        fin = mix(fin, hexc("566616"), (1 - step(.05, .16, np.abs((t * 46) % 1 - .5))) * step(.2, .3, back) * .8)
        c = mix(c, fin, (1 - step(.92, 1.0, back)) * (1 - step(.74, .80, t)))
        c = mix(c, cream, step(.71, .74, v))
        c = mix(c, hexc("5c6b18"), (1 - step(.003, .007, np.abs(t - .80 - .02 * ((v - .45) / .15) ** 2))) * step(.3, .33, v) * (1 - step(.57, .6, v)))
        return shade(c, v, .1, .05)
    body.paint(sheet, cell, skin)

    def ridge(t):
        return .62 * step(.0, .10, t) * (1 - step(.66, .84, t))

    rig = Rig(.5, glide=.35, mouth=(.5, .5, 1.3), bob=.10, blink=3.9)
    xs = [.7, -.1, -.9, -1.7, -2.5, -3.3, -4.1, -4.75]
    rig.spine(xs, [11, 14, 16, 17, 18, 20, 22, 24], .72, head=12, roll=5)
    for i in range(1, len(xs) + 1):  # a slower wave up and down, so it curls in every direction
        rig.bones[i]["swing"].append([[0, 1, 0], 4.5, 0, .7, .6 * i, 0])
    body.add(rig, cell, 30, 14, ridge=ridge, even=.65)
    f = Face(rig)
    for s in (1, -1):
        f.eye((1.34, s * .5, .28), (.6, s, .15), .31)
        f.sticker("cheek", (1.36, s * .6, -.13), (.35, s, 0), .34, .23, n=8, m=2)
    f.sticker("mouth", (1.95, 0, -.17), (1, 0, -.3), .7, .46)
    return rig


def octopus(sheet, cell):
    purple, light, deep, pink = map(hexc, ("9b7be0", "c9b2fb", "7450c0", "ffa9c4"))
    head = Loft(-1.0, 1.85, up=[(0, 1.0), (.2, 1.18), (.55, 1.5), (1, 1.5)], down=[(0, 1.0), (.2, 1.18), (.55, 1.5), (1, 1.48)],
                wide=[(0, 1.02), (.2, 1.24), (.55, 1.62), (1, 1.6)], nose=2.3, tail=5, axis="z")

    def skin(t, v, p):
        c = mix(np.broadcast_to(purple, t.shape + (3,)), light, step(.45, 1.0, t) * .75)
        c = mix(c, deep, 1 - step(.02, .24, t))
        c = mix(c, hexc("e6dafe"), spots(t, v, [(.90, .30, .035, .12), (.80, .44, .045, .06), (.70, .53, .03, .04), (.86, .60, .045, .07), (.72, .68, .04, .05), (.60, .78, .035, .045), (.82, .84, .045, .08), (.60, .60, .022, .03), (.50, .70, .022, .03)]) * .95)
        return c
    head.paint(sheet, cell, skin)

    def arm(u, v):
        c = mix(np.broadcast_to(deep, u.shape + (3,)), purple, step(.0, .25, u))
        c = mix(c, light, step(.35, 1, u) * .8)
        c = mix(c, hexc("e6dafe"), spots(u, v, [(.30, .12, .03, .1), (.38, .3, .02, .07), (.50, .1, .022, .08), (.62, .24, .018, .06)]) * .8)
        return mix(c, mix(pink, hexc("ffc6d4"), step(.8, 1, v)), step(.60, .66, v))

    def cup(u, v):
        d = np.hypot(u - .5, v - .5) * 2
        c = mix(np.broadcast_to(hexc("fff3ec"), u.shape + (3,)), hexc("f2809f"), 1 - step(.42, .54, d))
        return mix(c, hexc("ffb9c6"), step(.86, 1, d))
    sheet.paint(cell, (0, 128, 192, 128), arm)
    sheet.paint(cell, C_, cup)

    rig = Rig(.42, glide=.3, mouth=(.55, .4, 2.1), bob=.16, blink=3.2)
    rig.bones[0]["swing"] = [[[0, 1, 0], 5, 0, .8, 0, 0], [[1, 0, 0], 5, 0, 1.1, 1, 0], [[0, 0, 1], 6, 0, .5, 0, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .16, 1, 0, 1.2])
    # the soft top of the head trails behind and squashes with every stroke
    rig.bone("Top", "Body", (0, 0, .75), [(Y, 6, 0, .8, 1.1), (X, 7, 0, 1.1, 2.2), (Y, 3, 1, 0, 1.6)], [(Z, .13, 1, 0, 2.4)])
    rig.skin = lambda p: (lambda k: {"Body": 1 - k, "Top": k})(float(step(.75, 1.7, p[2])))
    head.add(rig, cell, 13, 20)
    rig.skin = lambda p: {"Body": 1.0}
    # arms: out, down, and up into a curl. (how far out, height)
    shapes = [[(.55, -.55), (1.15, -.78), (1.75, -1.25), (2.4, -1.5), (3.0, -1.2), (3.12, -.62), (2.72, -.3), (2.36, -.55), (2.55, -.82)],
              [(.55, -.55), (1.0, -.95), (1.35, -1.6), (1.95, -2.1), (2.6, -1.98), (2.85, -1.45), (2.5, -1.08), (2.14, -1.28), (2.3, -1.56)]]
    for i in range(8):
        w = (i + .5) / 8 * 2 * PI
        o, side = np.array([math.cos(w), math.sin(w), 0]), np.array([math.sin(w), -math.cos(w), 0])
        C = through([o * a + np.array([0, 0, z]) for a, z in shapes[i % 2]], 13)
        lag = [0, 1.9, 3.6, .8, 2.7, 4.4, 1.3, 5.1][i]

        def swing(k):
            # every arm strokes together at the shoulder; past it each one curls and drifts in its own time
            return [(side, [15, 9, 6, 6, 8][k], 1, 0, .55 * k, 0), (side, [4, 8, 12, 17, 22][k], 0, 1.25, lag + .75 * k, 0), (Z, [5, 7, 9, 10, 10][k], 0, .9, lag * 1.7 + .8 * k, 0)]
        ch = rig.chain(f"Arm{i + 1}_", C, 5, swing, "Body")
        tube(rig, cell, (0, 128, 192, 128), C, lambda a: .54 * (1 - a) ** .62 + .10, side, 7, ch, (C_, [.36, .51, .65, .77]))
    f = Face(rig)
    for s in (1, -1):
        f.eye((1.2, s * .66, .58), (.9, s * .5, .02), .40, turn=.1)
        f.sticker("cheek", (1.2, s * .98, .10), (.8, s * .62, 0), .44, .30, n=8, m=2)
    f.sticker("mouth", (1.4, 0, .28), (1, 0, -.05), .48, .42)
    return rig


def phoenix_fish(sheet, cell):
    red, orange, gold, cream = map(hexc, ("e02a0c", "ff6a10", "ffbf1f", "fff3b8"))
    body = Loft(-2.1, 1.5, up=[(0, .16), (.3, .42), (.68, .80), (1, .72)], down=[(0, .16), (.3, .42), (.68, .74), (1, .66)],
                wide=[(0, .12), (.3, .34), (.72, .66), (1, .62)], mid=[(0, .1), (.35, .02), (1, 0)], nose=2.6, tail=5)

    def skin(t, v, p):
        c = mix(np.broadcast_to(red, t.shape + (3,)), orange, step(.1, .55, v))
        c = mix(c, gold, step(.6, .88, v))
        # scales with a gold rim
        row = np.floor(v * 9)
        x = (t * 15 + (row % 2) * .5) % 1 - .5
        y = v * 9 - row
        d = np.hypot(x * 1.05, y - .1)
        on = step(.05, .12, t) * (1 - step(.60, .64, t)) * (1 - step(.80, .92, v))
        c = mix(c, hexc("b81606"), step(.30, .62, d) * on * .55)
        c = mix(c, hexc("ffd24a"), (1 - step(.05, .11, np.abs(d - .60))) * on * .95)
        face = step(.63, .655, t + .02 * np.cos(v * 24))
        c = mix(c, mix(hexc("ff8a1c"), cream, step(.30, .58, v)), face)
        c = mix(c, hexc("ffe6a0"), spots(t, v, [(.84, .13, .035, .05), (.79, .17, .014, .03)]))
        return shade(c, v, .08, .05)
    body.paint(sheet, cell, skin)

    def flame(hot, mid, tip, end):
        def fn(a, b):
            e = np.abs(b - .5) * 2
            tongue = np.maximum(0, np.cos((b - .5) * 6 * PI)) ** 2 * (1 - step(.3, .95, a))  # streaks that lick up from the root
            k = a + .22 * e**2 - .20 * tongue
            c = mix(np.broadcast_to(hexc(hot), a.shape + (3,)), hexc(mid), step(.14, .42, k))
            c = mix(c, hexc(tip), step(.46, .74, k))
            c = mix(c, hexc(end), step(.82, 1.02, k))
            return mix(c, hexc(end), step(.86, .93, e) * step(.3, .6, a) * .8)  # a bright rim
        return fn

    def plume(a, b):
        e = np.abs(b - .5) * 2
        c = mix(np.broadcast_to(hexc("ff5a10"), a.shape + (3,)), hexc("ffc62a"), step(.1, .7, a))
        for r, col in ((.115, "fff3b8"), (.088, "ff4a12"), (.056, "ffd23a"), (.028, "8c1206")):
            c = mix(c, hexc(col), 1 - step(.94, 1.06, np.hypot((a - .86) / r, e / (r / .115 * .8))))
        return c
    sheet.paint(cell, A, flame("b80d10", "ea2a0a", "ff7a12", "ffb52a"))
    sheet.paint(cell, B, flame("f23a0a", "ff8412", "ffbe26", "ffdc7a"))
    sheet.paint(cell, C_, plume)

    rig = Rig(.6, glide=.5, mouth=(.45, .4, 1.6), bob=.16, blink=3.5)
    rig.spine([.35, -.4, -1.1, -1.7], [6, 9, 11, 12], .6, head=8, roll=6)
    body.add(rig, cell, 17, 16)
    lick = lambda w: (lambda a: w * 1.12 * math.sin(PI * min(1, .2 + .8 * a ** .8)) ** 1.15 + .012)

    def lobe(root, d, up, length, w, hook, box, ch, thick=.10, n=8, m=4, out=0.0):
        """One flame: runs along d, dips, then hooks its tip towards `up`."""
        root, d, up = (np.array(q, float) for q in (root, d, up))
        d /= np.linalg.norm(d)
        up = up - d * up.dot(d)
        up /= np.linalg.norm(up)
        path = [root, root + d * length * .4 - up * hook * .9, root + d * length * .85 - up * hook * 1.1, root + d * length * .92 + up * hook * .9, root + d * length * 1.12 + up * hook * 2.1]
        path = [p + np.array((0, out * q, 0)) for p, q in zip(path, (0, .1, .6, 1, .8))]
        leaf(rig, cell, box, path, lick(w), up, thick, n, m, ch=ch)

    def flow(deg, lag, axis=Z, twist=6):
        return lambda i: [(axis, deg * (1 + .35 * i), 1, 0, lag + .75 * i), (X, twist, 0, 1.3, lag + i), (Y, 7 + 3 * i, .5, 1.1, lag * 1.6 + .9 * i)]
    ray = lambda deg: np.array((-math.cos(deg * PI / 180), 0, math.sin(deg * PI / 180)))

    # the tail: a wide fan of flames in two layers, with two long plumes
    root = np.array((-1.9, 0, .1))
    parts = [rig.chain(f"Tail{k + 1}", [root, root + ray(g) * 3], 3, flow(14, 2.4 + .35 * k)) for k, g in enumerate((52, 16, -20, -52))]
    for i, (g, ln, w, k) in enumerate(((58, 2.5, 1.2, 0), (34, 3.3, 1.4, 0), (10, 3.7, 1.45, 1), (-14, 3.5, 1.4, 2), (-40, 2.8, 1.25, 3))):
        lobe(root, ray(g), (0, 0, 1 if g > -10 else -1), ln, w, .62, A, parts[k], out=.35 * (-1) ** i)
    for g, ln, w, k in ((46, 2.1, .8, 0), (22, 2.6, .85, 1), (-2, 2.7, .85, 1), (-28, 2.2, .8, 3)):
        for s in (1, -1):
            lobe(root + (.05, s * .07, 0), ray(g + 5 * s) + (0, s * .12, 0), (0, 0, 1 if g > -10 else -1), ln, w, .45, B, parts[k], .07, 6, 2, out=.25 * s)
    for s in (1, -1):
        path = [root + (0, s * .06, 0), (-3.2, s * .5, .9 * s + .1), (-4.6, s * .5, 1.25 * s), (-5.6, s * .3, .55 * s), (-6.9, s * .35, 1.0 * s + .2)]
        ch = rig.chain("PlumeL" if s > 0 else "PlumeR", path, 5, lambda i: [(Z, 11, 1, 0, 2.6 + .7 * i), (Y, 8, 0, 1.0, .8 * i + s)])
        leaf(rig, cell, C_, path, lambda a: .10 + .52 * math.exp(-((a - .86) / .085) ** 2) * (a < 1) + .02 * (1 - a), (0, 0, 1), .07, 16, 2, ch=ch)

    # the back: a tall sail of flames
    backs = [rig.chain(f"Fin{k + 1}", [(x, 0, .5), np.array((x, 0, .5)) + ray(g) * 2.4], 3, flow(11, 1.0 + .5 * k, twist=11)) for k, (x, g) in enumerate(((.25, 66), (-.35, 42), (-1.0, 26)))]
    for i, (x, g, ln, w, k) in enumerate(((.42, 66, 1.9, 1.0, 0), (.02, 50, 2.7, 1.25, 0), (-.4, 36, 3.0, 1.3, 1), (-.85, 24, 2.6, 1.15, 2))):
        z = float(body.at(np.array((x + 2.1) / 3.6), np.array(0.0))[2]) - .16
        lobe((x, 0, z), ray(g), (.2, 0, 1), ln, w, .6, A, backs[k], out=.3 * (-1) ** i)
    for x, g, ln, w, k in ((.22, 57, 1.6, .7, 0), (-.2, 41, 1.9, .78, 1), (-.65, 28, 1.7, .72, 2)):
        z = float(body.at(np.array((x + 2.1) / 3.6), np.array(0.0))[2]) - .18
        for s in (1, -1):
            lobe((x, s * .08, z), ray(g + 5 * s) + (0, s * .14, 0), (.2, 0, 1), ln, w, .4, B, backs[k], .07, 6, 2, out=.2 * s)

    # the crown
    for k, (x, g, ln, w) in enumerate(((1.02, 74, .75, .3), (.86, 52, 1.0, .36), (.66, 36, .95, .34))):
        z = float(body.at(np.array((x + 2.1) / 3.6), np.array(0.0))[2]) - .1
        p = np.array((x, 0, z))
        lobe(p, ray(g), (.3, 0, 1), ln, w, .2, B, rig.chain(f"Crown{k + 1}", [p, p + ray(g) * ln], 2, sway(8, .5, .6 * k, 1.1)), .12, 5, 2)

    for s in (1, -1):
        side = "L" if s > 0 else "R"
        # side fins open like wings
        p = np.array((.42, s * .5, -.2))
        out, back = np.array((0, s * .92, -.18)), np.array((-1.0, s * .12, -.12))
        wings = [rig.chain(f"Wing{side}{k + 1}", [p, p + (out * math.cos(g) + back * math.sin(g)) * 2], 3,
                           lambda i: [((s, 0, 0), (24, 15, 17)[i], .5, 0, .85 * i + .3 * k, (8, 0, 0)[i]), ((0, 0, s), 8, .5, 0, 1.2 + .8 * i, 0)]) for k, g in enumerate((.65, 1.2))]
        for g, ln, w, k in ((.42, 2.1, .62, 0), (.72, 2.15, .7, 0), (1.02, 1.95, .7, 1), (1.32, 1.6, .62, 1)):
            lobe(p, out * math.cos(g) + back * math.sin(g), back * -math.cos(g) + out * math.sin(g), ln, w, .26, A, wings[k], .09, 6, 2)
        for g, ln, w, k in ((.58, 1.35, .42, 0), (.9, 1.35, .45, 1), (1.2, 1.15, .42, 1)):
            lobe(p + (.04, 0, .07), out * math.cos(g) + back * math.sin(g) + (0, 0, .07), back * -math.cos(g) + out * math.sin(g), ln, w, .18, B, wings[k], .08, 5, 2)
        # belly fins
        q = np.array((-.35, s * .2, -.42))
        ch = rig.chain("Belly" + side, [q, q + (-.8, s * .3, -1.1)], 2, lambda i: [((s, 0, 0), 11, .5, 0, 1 + .8 * i, 0), (Y, 9, 1, 0, 1.5 + .8 * i, 0)])
        lobe(q, (-.55, s * .28, -1), (-1, 0, -.4), 1.5, .6, .26, A, ch, .1, 6, 2)
        lobe(q + (-.25, 0, .06), (-1, s * .22, -.8), (-1, 0, -.4), 1.25, .5, .22, B, ch, .09, 5, 2)
        # feathers round the cheeks
        for k, (z, g, ln) in enumerate(((.36, .35, .72), (.05, .1, .85), (-.26, -.2, .75))):
            y = float(np.interp(abs(z), [0, .4, .7], [.60, .5, .2]))
            lobe((.42, s * (y - .06), z), (-1, s * .42, g), (0, 0, 1), ln, .3, .12, B, rig.chain(f"Cheek{side}{k + 1}", [(.4, s * y, z), (-.3, s * y, z)], 1, lambda i: [((0, 0, -s), 9, 0, 1.6, .5 * k, 6)]), .09, 4, 2)
    f = Face(rig)
    for s in (1, -1):
        f.eye((1.0, s * .45, .2), (.6, s * .8, .1), .29, open=165, tuck=.75)
        f.sticker("cheek", (.97, s * .5, -.19), (.5, s * .85, -.05), .32, .21, n=8, m=2)
    f.sticker("mouth", (1.32, 0, -.27), (1, 0, -.5), .4, .3)
    return rig


FISH = {
    "clownfish": clownfish,
    "bluefin-tuna": bluefin_tuna,
    "hammerhead": hammerhead,
    "moray-eel": moray_eel,
    "octopus": octopus,
    "phoenix-fish": phoenix_fish,
}
