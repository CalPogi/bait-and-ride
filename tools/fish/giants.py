"""Rays, turtles, whales, squid, jellyfish and serpents of the base game, and its Legendary and Mythic fish."""
from parts import *
from sea import bill, shark, shark_skin

GOLD, DEEP = "ffcf3a", "c8840e"


def flower(c, u, v, x, y, r, tall=1.0, spin=0.0, petal="fff4f8", rim="ff9cc4"):
    """A five petal cherry blossom painted at (x, y)."""
    dx, dy = (u - x) / r, (v - y) / (r * tall)
    d, a = np.hypot(dx, dy), np.arctan2(dy, dx) + spin
    edge = .50 + .50 * np.abs(np.cos(2.5 * a)) ** .55 - .10 * np.exp(-((np.abs(np.sin(2.5 * a))) / .12) ** 2)
    c = mix(c, hexc(rim), 1 - step(edge - .02, edge + .08, d))
    c = mix(c, hexc(petal), 1 - step(edge - .20, edge - .08, d))
    c = mix(c, hexc("ff8ab8"), (1 - step(.22, .46, d)) * .8)
    return mix(c, hexc("ffc830"), 1 - step(.12, .20, d))


def star(c, u, v, x, y, r, tall=1.0, col="ffe9a0"):
    """A four pointed glint painted at (x, y)."""
    dx, dy = np.abs(u - x) / r, np.abs(v - y) / (r * tall)
    return mix(c, hexc(col), 1 - step(.85, 1.1, np.sqrt(dx) + np.sqrt(dy)))


# ---- rays

def ray(sheet, cell, back, deep, belly, spots_, span=3.0, chord=2.5, rise=.5, horns=False, L=(-1.45, 1.35), beat=.55, cruise=2.6, tail=3.0, eye=(.92, .30, .36)):
    body = body5(*L, [.18, .56, .86, .94, .82], [.14, .46, .72, .80, .74], [.34, .90, 1.22, 1.30, 1.16], nose=2.8, tail=3)

    def skin(t, v, p):
        c = mix(flat(t, back), hexc(deep), (1 - step(.0, .35, v)) * .6)
        c = mix(c, hexc("d8e4ff"), spots(t, v, [(.42, .22, .03, .05), (.30, .30, .022, .04), (.52, .10, .02, .035), (.34, .08, .022, .04), (.60, .24, .018, .03)]) * .9)
        c = mix(c, hexc(belly), step(.60, .65, v))
        return shade(gloss(c, t, v, "ffffff", .3), v, .08, .05)

    def top(a, b):
        c = mix(flat(a, back), hexc(deep), step(.2, .95, a) * .7)
        c = mix(c, hexc("d8e4ff"), spots(a, b, spots_, .15) * .9)
        return mix(c, hexc(belly), step(.64, .68, b + .04 * np.sin(a * 9)))  # the pale front edge that shows from ahead

    def low(a, b):
        return mix(mix(flat(a, belly), hexc("c9c4ea"), step(.45, 1, a) * .7), hexc(deep), step(.44, .48, np.abs(b - .5)) * .5)
    k = Kit(sheet, cell, body, skin, [top, low, fin(back, deep)], beat, cruise, (0, 0), glide=.35, bob=.1, mouth=(.5, .4, 1.5), blink=3.5, sides=18)
    k.rig.bones[0]["swing"] = [[list(map(float, Y)), 3.5, 1, 0, 1.2, 0], [list(map(float, X)), 4, 0, .9, 0, 0]]
    k.rig.bones[0]["slide"].append([[0, 0, 1], .13, 1, 0, 2.6])
    for s in (1, -1):  # broad wings that beat from the shoulder, the tip last
        at = np.array((-.12, s * .55, .02))
        P = [at, at + (.05, s * span * .38, -rise * .1), at + (.0, s * span * .78, rise * .1), at + (-.25, s * span * .84, rise * 2.7)]
        k.leaf("Wing" + "LR"[s < 0], P, lambda a: chord * (1 - a ** 2.6) ** .75 + .04, A, (1, 0, -.35), .46, 10, 6, 4, lambda i, s=s: [((s, 0, 0), (13, 13, 15, 17)[i], 1, 0, .62 * i, (4, 0, 0, 0)[i]), (Y, 4, 1, 0, 1.3 + .62 * i, 0)], under=B)
    e = L[0] + .22
    k.tube("Tail", [(e, 0, .04), (e - tail * .35, 0, .10), (e - tail * .7, 0, -.05), (e - tail, 0, .12)], lambda a: .17 * (1 - a) ** .7 + .03, C_, Y, 4, lambda i: [(Z, 8 + 4 * i, 0, 1.1, .8 * i), (Y, 6 + 2 * i, 1, 0, 1.5 + .7 * i)], 6)
    q = k.p(.30)
    k.leaf("Fin", [q + (.25, 0, -.12), q + (.0, 0, .2), q + (-.35, 0, .48)], blade(.5), C_, thick=.12, n=4)
    if horns:  # the two scoops beside the mouth, curling in
        for s in (1, -1):
            at = np.array((L[1] - .30, s * .72, -.32))
            k.leaf("Horn" + "LR"[s < 0], [at, at + (.45, s * .20, -.05), at + (.75, s * .12, -.45), at + (.62, -s * .30, -.75)], lambda a: .50 * (1 - a ** 2.4) ** .6 + .03, B, Y, .3, 6, 3, 2, lambda i, s=s: [((0, 0, s), 8, 0, 1.3, .8 * i, 0), (Y, 6, 0, 1.0, .8 * i, 0)], under=B)
    return k, k.face(eye, (L[1] - .06, .06, .56, .48, (1, 0, .05)), look=(1, .42, .15), cheek=(eye[0] + .2, eye[1] - eye[2] * 1.2), turn=.3)


def stingray(sheet, cell):
    dots = [(.32, .3, .05, .07), (.45, .52, .06, .08), (.58, .34, .05, .07), (.62, .62, .045, .06), (.74, .48, .04, .055), (.28, .66, .045, .06)]
    return ray(sheet, cell, "6a4fb4", "4c3690", "fff0e6", dots, 2.6, 3.2, .62)[1]


def manta_ray(sheet, cell):
    dots = [(.3, .32, .04, .06), (.42, .54, .05, .07), (.52, .3, .04, .06), (.6, .56, .05, .065), (.7, .4, .04, .055), (.78, .58, .035, .05), (.26, .66, .04, .055), (.48, .74, .035, .05)]
    return ray(sheet, cell, "2f4596", "1f2f74", "f6f4ff", dots, 3.2, 2.7, .72, True, (-1.45, 1.45), .45, 2.8, 2.4)[1]


# ---- turtles

def turtle(sheet, cell, shell, rim, seam, plate_, skin_, patch, pale, gems=False):
    body = Loft(-1.75, 1.25, up=[(0, .5), (.35, 1.22), (.65, 1.30), (1, .75)], down=[(0, .22), (.4, .38), (1, .3)], wide=[(0, .8), (.45, 1.36), (.75, 1.32), (1, .9)], nose=2.4, tail=2.6)
    cells = [(.18, .0), (.40, .0), (.64, .0), (.86, .0), (.08, .22), (.29, .25), (.52, .25), (.75, .25), (.95, .22)]

    def paint(t, v, p):
        d = np.sort(np.stack([np.hypot((t - x) * 1.35, (v - y) * 1.0) for x, y in cells]), 0)
        c = mix(flat(t, plate_), hexc(shell), step(.02, .16, d[0]))
        c = mix(c, hexc(seam), 1 - step(.012, .030, d[1] - d[0]))
        if gems:
            for x, y in cells[4:]:
                q = np.hypot((t - x) * 1.35, v - y)
                c = mix(mix(c, hexc("7a5cf0"), 1 - step(.055, .07, q)), hexc("4fd8ff"), 1 - step(.02, .05, q))
                c = star(c, t, v, x, y, .05, 1.3, "f0fbff")
        c = mix(c, hexc(seam), band(v, .385, .012, .008))
        r = mix(flat(t, rim), hexc(seam), (1 - step(.03, .08, np.abs((t * 11) % 1 - .5))) * .8)
        c = mix(c, r, step(.385, .395, v))
        c = mix(c, hexc(pale), step(.53, .55, v))
        c = mix(c, hexc("ffffff"), spots(t, v, [(.66, .1, .04, .03), (.58, .13, .015, .02)]) * .55)
        return shade(c, v, .1, .03)
    dots = scatter(5, .06, .11, 900, t=(.08, .92), v=(.08, .92), tall=1.0, gap=.03)
    flip = lambda a, b: mix(mix(flat(a, pale), hexc(skin_), .45), hexc(patch), spots(a, b, dots, .2) * .95)
    k = Kit(sheet, cell, body, paint, [lambda a, b: flat(a, skin_), flip, fin(pale, pale)], .55, 2.0, (0, 0), glide=.4, bob=.12, mouth=(.5, .4, 1.7), blink=3.3, rings=15, sides=18)
    k.rig.bones[0]["swing"] = [[list(map(float, Y)), 5, 1, 0, 1.6, 0], [list(map(float, X)), 4, 0, .9, 0, 0]]
    k.rig.bone("Head", "Body", (1.0, 0, .2), [(Y, 5, 1, 0, .4), (Z, 7, 0, .7, 0)])
    head = body5(.55, 2.6, [.46, .82, .96, .88], [.40, .70, .80, .74], [.50, .92, 1.08, 1.0], [.16, .42, .54, .54], nose=2.7, tail=5)
    hd = scatter(9, .035, .06, 300, t=(.1, .85), v=(.02, .34), tall=1.4)
    head.paint(sheet, cell, lambda t, v, p: gloss(mix(mix(flat(t, skin_), hexc(pale), step(.62, .72, v) * .9), hexc(patch), spots(t, v, hd, .2) * .9), t, v, "ffffff", .5), A)
    keep, k.rig.skin = k.rig.skin, lambda p: {"Head": 1.0}
    head.add(k.rig, cell, 11, 14, box=A)
    for s in (1, -1):
        at = np.array((.55, s * .95, -.12))
        k.leaf("Flip" + "LR"[s < 0], [at, at + (.40, s * .75, -.08), at + (.30, s * 1.40, -.45), at + (-.55, s * 1.95, -.95)], lambda a: 1.55 * math.sin(PI * min(1, .26 + .72 * a ** .8)) ** .6 + .02, B, X, .3, 8, 3, 3, wing(s, 21, 1, 0, 4))
        at = np.array((-1.25, s * .72, -.16))
        k.leaf("Hind" + "LR"[s < 0], [at, at + (-.35, s * .45, -.08), at + (-.95, s * .85, -.45)], lambda a: .85 * math.sin(PI * min(1, .3 + .66 * a)) ** .7 + .02, B, (.6, -s * .8, 0), .18, 5, 2, 2, wing(s, 12, 1, 1.8))
    k.cone((-1.62, 0, -.08), (-1, 0, -.15), .16, .42, C_)
    if gems:  # a cluster of crystals on the back and gold studs round the rim
        for x, y, h, r, lean in ((-.2, 0, .62, .30, (-.15, 0, 1)), (.22, .22, .42, .22, (.2, .3, 1)), (.2, -.24, .40, .22, (.2, -.35, 1)), (-.62, .20, .42, .22, (-.5, .3, 1)), (-.60, -.22, .40, .22, (-.5, -.35, 1))):
            z = float(np.interp(x, [-1, -.2, .5], [1.08, 1.27, 1.16]))
            k.cone((x, y, z - .1), lean, r, h + .1, C_, 6)
    f = Face(k.rig)
    k.rig.skin = lambda p: {"Head": 1.0}
    for s in (1, -1):
        f.eye((2.22, s * .66, .70), (.95, s * .55, .1), .27, turn=.4)
        f.sticker("cheek", (2.2, s * .82, .26), (.8, s * .75, -.05), .40, .28, n=8, m=2)
    f.sticker("mouth", (2.55, 0, .44), (1, 0, -.05), .66, .58)
    for b in k.rig.bones:  # the face turns with the head
        if b["parent"] == "Body" and b["name"].startswith(("Eye", "Lid", "Jaw")):
            b["parent"] = "Head"
    return k.rig


def sea_turtle(sheet, cell):
    return turtle(sheet, cell, "3f9a3c", "c6d83a", "e6e88a", "2a7a34", "a8cc3e", "5f9a2c", "f4ecb0")


def golden_turtle(sheet, cell):
    r = turtle(sheet, cell, "f0a818", "ffd23e", "fff0a0", "c87808", "ffcb34", "f0a012", "ffe99a", True)
    sheet.paint(cell, C_, lambda a, b: mix(mix(flat(a, "9a7cf8"), hexc("8ee6ff"), a), hexc("f4fbff"), step(.55, .75, np.abs((b * 3) % 1 - .5) * 2)))
    return r


# ---- whales: the tail goes up and down, the flukes lie flat

def whale(sheet, cell, skin, paint, L=(-2.7, 1.8), up=(.14, .4, .78, 1.02, .82), down=(.14, .4, .78, .96, .74), wide=(.12, .36, .74, .96, .82), mid=(.25, .08, 0, 0, 0), fluke=1.05, dorsal=.9, pec=1.3, pw=.62, beat=.75, cruise=3.4, spine=(4, 12), nose=2.5, under=None, fw=.72, fin=.46, **move):
    body = body5(*L, up, down, wide, mid, nose=nose, tail=6)
    move = {"mouth": (.5, .4, 1.6), "blink": 3.6, "glide": .5, "bob": .12, **move}
    k = Kit(sheet, cell, body, skin, paint, beat, cruise, spine, 5, 3, rings=17, sides=16, axis=Y, **move)
    if dorsal:
        q = k.p(fin)
        k.leaf("Fin", [q + (.25, 0, -.30), q + (.1, 0, dorsal * .45), q + (-.2, 0, dorsal * .9), q + (-.75, 0, dorsal * 1.15)], blade(dorsal * 1.1), A, (1, 0, .55), .2, 7, swing=sway(5))
    k.blades("Side", .60, -.38, [(-.02, pec * .30, -.30), (-.22, pec * .52, -.68), (-.48, pec * .58, -1.05)], pw, A, 13, .5, .24, 6, shape=lambda w: (lambda a: w * math.sin(PI * min(1, .26 + .70 * a)) ** .6 + .01), chord=(1, 0, .15), rest=4, under=under)
    k.fork(fluke, back=.85, w=fw, axis=Y, thick=.2, deg=13, shape=lambda w: (lambda a: w * math.sin(PI * min(1, .30 + .66 * a)) ** .6 + .01), wide=.05, under=under)
    return k


def dolphin(sheet, cell):
    def skin(t, v, p):
        c = tones(v, "3f82d8", "5ea4ee", "5ea4ee", .9)
        c = mix(c, hexc("fdf4ea"), step(.60, .63, v + .05 * step(.5, 1, t) - .10 * (1 - step(.1, .4, t))))
        return shade(gloss(c, t, v, "cfe8ff"), v, .1, .05)
    k = whale(sheet, cell, skin, [fin("3f82d8", "66a8f0", k=0), fin("5ea4ee", "8cc4fa"), lambda a, b: mix(flat(a, "5ea4ee"), hexc("fdf4ea"), 0)], (-2.7, 1.5), (.16, .44, .84, 1.04, .86), (.16, .42, .80, .92, .74), (.14, .40, .76, .94, .82), beat=1.05, cruise=4.6, dorsal=.80, pec=1.15, pw=.72, fluke=1.15, fw=.95, fin=.52, spine=(4, 9))
    beak = body5(1.0, 2.12, [.30, .30, .26, .22], [.34, .34, .30, .24], [.46, .46, .40, .34], [-.20, -.18, -.14, -.10], nose=2.6, tail=6)
    beak.paint(sheet, cell, lambda t, v, p: mix(flat(t, "5ea4ee"), hexc("fdf4ea"), step(.60, .66, v)), C_)
    beak.add(k.rig, cell, 8, 10, box=C_)
    return k.face((.92, .22, .34), (2.0, -.36, .54, .46, (1, 0, -.9)), cheek=(.92, -.22), grin=1, arch=[(.6, 4), (-.4, 30), (-1.5, 68), (-2.4, 74), (-2.7, 50)])


def narwhal(sheet, cell):
    dots = scatter(8, .012, .026, 700, t=(.08, .82), v=(.03, .5))

    def skin(t, v, p):
        c = mix(flat(t, "7a5cc0"), hexc("6a7ed8"), step(.05, .45, t))
        c = mix(c, hexc("8ea0ea"), step(.2, .5, v) * .6)
        c = mix(c, hexc("e4e0ff"), spots(t, v, dots, .2) * .85)
        c = mix(c, hexc("fff2dc"), step(.58, .63, v - .10 * (1 - step(.1, .4, t))))
        return shade(gloss(c, t, v, "e4e8ff"), v, .1, .05)
    horn = lambda a, b: mix(mix(flat(a, "f0c078"), hexc("fff4d8"), step(0, .8, a)), hexc("c88a44"), band((a * 6 + b * 1.0) % 1, .5, .10, .06) * .8)
    k = whale(sheet, cell, skin, [fin("6474cc", "9aa8f0", k=0), fin("8a5cc8", "b48aea"), horn], (-2.0, 1.7), (.16, .56, 1.16, 1.36, 1.14), (.16, .52, 1.06, 1.22, 1.0), (.14, .5, 1.04, 1.26, 1.12), dorsal=0, fluke=1.0, fw=.95, pec=1.15, pw=.84, beat=.7, cruise=3.0, spine=(4, 7))
    q = k.p(.90)
    k.cone(q - (.12, 0, .24), (1, 0, .80), .27, 1.9, C_, 8, rows=5)
    return k.face((1.12, .16, .37), (1.70, -.06, .52, .46, (1, 0, 0)), cheek=(1.12, -.30), arch=[(.4, 2), (-.4, 34), (-1.2, 78), (-2.1, 70)])


def orca(sheet, cell):
    def skin(t, v, p):
        c = mix(flat(t, "262650"), hexc("35356a"), step(.0, .35, v) * (1 - step(.45, .6, v)))
        w = "fdf4ee"
        line = np.interp(t, [0, .1, .28, .36, .46, .6, .8, 1], [.70, .74, .56, .52, .72, .68, .58, .56])
        c = mix(c, hexc(w), step(line - .012, line + .012, v))
        c = mix(c, hexc(w), spots(t, v, [(.62, .32, .088, .088)], .08))
        return shade(gloss(c, t, v, "8a8ac8", .8), v, .1, .03)
    under = lambda a, b: mix(flat(a, "fdf4ee"), hexc("262650"), step(.36, .42, np.abs(b - .5)))
    k = whale(sheet, cell, skin, [fin("262650", "383870", k=0), under, fin("262650", "383870")], (-2.4, 1.7), (.18, .52, 1.02, 1.22, 1.0), (.18, .50, .96, 1.10, .90), (.16, .48, .94, 1.14, 1.02), dorsal=1.12, fluke=1.2, fw=1.0, pec=1.2, pw=.86, cruise=3.8, beat=.8, under=B, fin=.52, spine=(4, 7))
    return k.face((1.16, .10, .35), (1.70, -.12, .50, .44, (1, 0, -.05)), cheek=(1.16, -.34), arch=[(.5, 2), (-.4, 36), (-1.3, 80), (-2.2, 88), (-2.5, 70)])


def beluga(sheet, cell):
    def skin(t, v, p):
        c = mix(flat(t, "fdf8f6"), hexc("d4d6f2"), step(.62, .95, v) * .9)
        return shade(gloss(c, t, v, "ffffff", 1), v, .06, 0)
    k = whale(sheet, cell, skin, [fin("e8e8f8", "fdfaf8", k=0), fin("ffffff", "ffffff"), fin("ffffff", "ffffff")], (-2.7, 1.55), (.24, .62, 1.0, 1.10, 1.24), (.24, .50, 1.06, 1.12, .70), (.15, .46, .98, 1.12, 1.0), dorsal=0, fluke=1.1, fw=.95, pec=1.3, pw=.95, beat=.65, cruise=2.6, nose=3.0, spine=(4, 8))
    snout = body5(.7, 1.98, [.36, .36, .30, .22], [.34, .34, .30, .22], [.62, .60, .50, .40], [-.20, -.20, -.18, -.16], nose=2.4, tail=6)
    snout.paint(sheet, cell, lambda t, v, p: shade(flat(t, "fdf8f6"), v, .06, 0), C_)
    snout.add(k.rig, cell, 8, 12, box=C_)
    k.rig.ink = "4a2440"
    return k.face((.98, .16, .33), (1.86, -.22, .72, .46, (1, 0, -.3)), cheek=(1.0, -.26), grin=1.05, arch=[(.6, 6), (-.3, -4), (-1.2, -40), (-2.1, -84), (-2.7, -84)])


def crown(k, t, r, h, n=7, gem=None, box=B, tilt=0.0):
    """A gold band with points, sitting on the body at t."""
    q = k.p(t)
    base = q - (0, 0, .18)
    th = np.linspace(0, 2 * PI, 2 * n + 1)
    top = np.where(np.arange(2 * n + 1) % 2, h, h * .45)
    ring = lambda rr, z: np.stack([base[0] + rr * np.cos(th) - tilt * z, base[1] + rr * np.sin(th), base[2] + z], -1)
    out = np.stack([ring(np.full(2 * n + 1, r), np.zeros(2 * n + 1)), ring(np.full(2 * n + 1, r * 1.08), np.full(2 * n + 1, .25 * h)), ring(np.full(2 * n + 1, r * 1.2), top), ring(np.full(2 * n + 1, r * .98), np.full(2 * n + 1, .25 * h)), ring(np.full(2 * n + 1, r * .9), np.zeros(2 * n + 1)), ring(np.full(2 * n + 1, r), np.zeros(2 * n + 1))])
    a = np.repeat(np.array([0, .35, 1, .35, 0, 0])[:, None], 2 * n + 1, 1)
    own = k.rig.skin(q)
    k.rig.grid(out, a, np.repeat((np.arange(2 * n + 1) / (2 * n))[None], 6, 0), k.cell, box, weigh=lambda i, j, p: own)
    if gem:
        k.cone(q + (0, 0, -.05), (-tilt, 0, 1), r * .5, h * 1.7, gem, 6)
        k.cone(q + (0, 0, -.05), (-tilt, .5, 1), r * .35, h * 1.1, gem, 5)
        k.cone(q + (0, 0, -.05), (-tilt, -.5, 1), r * .35, h * 1.1, gem, 5)


gold = lambda a, b: mix(mix(flat(a, "d88a10"), hexc(GOLD), step(.05, .5, a)), hexc("fff4b0"), step(.65, 1, a) * .8)
icy = lambda a, b: mix(mix(flat(a, "2a6af0"), hexc("5fd0ff"), step(.1, .7, a)), hexc("f0fcff"), step(.6, .9, np.abs((b * 3) % 1 - .5) * 2) * .8)


def swirls(c, t, v, col, k=.95):
    """Gold curls along the flank."""
    for x0, y0, r, w in ((.52, .30, .11, .014), (.36, .36, .10, .013), (.22, .42, .08, .012), (.44, .16, .07, .011)):
        dx, dy = (t - x0) * 1.6, v - y0
        a = np.arctan2(dy, dx)
        d = np.hypot(dx, dy)
        c = mix(c, hexc(col), band(d, r * (1 + .35 * a / PI), w * (1.2 + a / PI), .008) * step(-2.4, -1.9, a) * (1 - step(1.6, 2.6, a)) * k)
    return c


def blue_whale(sheet, cell):
    stars = [(.62, .16, .03), (.48, .40, .03), (.30, .22, .028), (.70, .34, .024), (.16, .3, .022), (.56, .08, .02)]

    def skin(t, v, p):
        c = tones(v, "28409c", "3a62cc", "3a62cc", .9)
        c = swirls(c, t, v, "ffdc78")
        for x, y, r in stars:
            c = star(c, t, v, x, y, r, 1.6)
        b = mix(flat(t, "f2f6ff"), hexc("8cb4f0"), band((v * 26) % 1, .5, .12, .08) * step(.3, .4, t))
        c = mix(c, b, step(.52, .54, v + .04 * step(.6, 1, t) - .12 * (1 - step(.05, .35, t))))
        return shade(gloss(c, t, v, "a8ccff"), v, .08, .05)

    def flip(a, b):
        c = mix(flat(a, "3a62cc"), hexc("ffe9b0"), step(.25, .95, a))
        c = mix(c, hexc("ffd45a"), band((b * 3 + .5 * np.sin(a * 6)) % 1, .5, .07, .05) * step(.1, .3, a))
        return mix(c, hexc(GOLD), step(.42, .46, np.abs(b - .5)))
    k = whale(sheet, cell, skin, [flip, gold, icy], (-3.3, 2.1), (.18, .46, .92, 1.12, .78), (.18, .50, 1.10, 1.44, 1.16), (.16, .46, 1.0, 1.30, 1.12), dorsal=0, fluke=1.5, pec=1.75, pw=1.25, beat=.5, cruise=2.8, spine=(5, 8), fw=1.15)
    crown(k, .80, .40, .46, 7, C_, tilt=.15)
    for i, t in enumerate((.70, .60, .50, .41)):  # a golden mane behind the crown
        q = k.p(t)
        h = .85 - .12 * i
        k.leaf(f"Mane{i}", [q + (.15, 0, -.12), q + (-.05, 0, h * .55), q + (-.45, 0, h * .6), q + (-.85, 0, h * .95)], lambda a, h=h: h * .55 * (1 - a) ** .7 + .02, B, thick=.13, n=5, swing=sway(8, 1, .5 + .4 * i))
    return k.face((1.2, .06, .34), (2.04, .10, 1.05, .5, (1, 0, .1)), cheek=(1.14, -.40), grin=1.1, arch=[(1.0, 16), (-.2, 0), (-1.4, -38), (-2.6, -84), (-3.3, -84)])


# ---- squid, kraken and jellyfish

SHAPES = [[(.50, -.55), (1.05, -.80), (1.6, -1.35), (2.2, -1.7), (2.75, -1.45), (2.85, -.9), (2.5, -.6), (2.2, -.85)],
          [(.50, -.55), (.9, -1.0), (1.2, -1.7), (1.7, -2.3), (2.3, -2.25), (2.55, -1.75), (2.25, -1.4), (1.95, -1.6)],
          [(.50, -.55), (1.2, -.85), (2.0, -.6), (2.4, .2), (2.2, 1.0), (2.55, 1.5), (2.95, 1.15), (2.65, .85)]]


def arms(rig, sheet, cell, back, light, pale, cup, n=8, size=1.0, thick=.50, box=(0, 128, 172, 128), long=1.0, up=()):
    def arm(u, v):
        c = mix(mix(flat(u, back), hexc(light), step(.3, 1, u) * .7), hexc(light), spots(u, v, [(.30, .12, .03, .1), (.42, .28, .02, .07), (.56, .12, .022, .08)]) * .8)
        return mix(c, hexc(pale), step(.60, .66, v))

    def ring(u, v):
        d = np.hypot(u - .5, v - .5) * 2
        c = mix(flat(u, "fff3e6"), hexc(cup), 1 - step(.42, .54, d))
        return mix(c, hexc(pale), step(.86, 1, d))
    sheet.paint(cell, box, arm)
    sheet.paint(cell, C_, ring)
    for i in range(n):
        w = (i + .5) / n * 2 * PI
        o, side = np.array([math.cos(w), math.sin(w), 0]), np.array([math.sin(w), -math.cos(w), 0])
        C = through([(o * (.5 + (a - .5) * long) + np.array([0, 0, z])) * size for a, z in SHAPES[2 if i in up else i % 2]], 12)
        lag = [0, 1.9, 3.6, .8, 2.7, 4.4, 1.3, 5.1][i % 8]
        ch = rig.chain(f"Arm{i + 1}_", C, 5, lambda k, side=side, lag=lag: [(side, [15, 9, 6, 6, 8][k], 1, 0, .55 * k, 0), (side, [4, 8, 12, 17, 22][k], 0, 1.25, lag + .75 * k, 0), (Z, [5, 7, 9, 10, 10][k], 0, .9, lag * 1.7 + .8 * k, 0)], "Body")
        tube(rig, cell, box, C, lambda a: (thick * (1 - a) ** .62 + .09) * size, side, 7, ch, (C_, [.38, .53, .67]))


def upright(beat, cruise, **move):
    rig = Rig(beat, cruise, **move)
    rig.bones[0]["swing"] = [[[0, 1, 0], 5, 0, .8, 0, 0], [[1, 0, 0], 5, 0, 1.1, 1, 0], [[0, 0, 1], 6, 0, .5, 0, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .16, 1, 0, 1.2])
    rig.bone("Top", "Body", (0, 0, .75), [(Y, 6, 0, .8, 1.1), (X, 6, 0, 1.1, 2.2), (Y, 3, 1, 0, 1.6)], [(Z, .13, 1, 0, 2.4)])
    rig.skin = lambda p: (lambda k: {"Body": 1 - k, "Top": k})(float(step(.8, 1.9, p[2])))
    return rig


def look_out(rig, eye, cheek, mouth, wm, hm, r):
    f = Face(rig)
    for s in (1, -1):
        f.eye((eye[0], s * eye[1], eye[2]), (.95, s * .4, .02), r * .86, turn=.3)
        f.sticker("cheek", (cheek[0], s * cheek[1], cheek[2]), (.8, s * .62, 0), r * 1.1, r * .75, n=8, m=2)
    f.sticker("mouth", (mouth[0], 0, mouth[1] + .06), (1, 0, -.05), wm * 1.2, hm * 1.3)
    return rig


def giant_squid(sheet, cell):
    head = Loft(-.9, 3.6, up=[(0, .8), (.16, 1.0), (.34, .98), (.42, 1.08), (.7, .82), (1, .30)], down=[(0, .8), (.16, .98), (.34, .96), (.42, 1.06), (.7, .8), (1, .30)],
                wide=[(0, .84), (.16, 1.06), (.34, 1.02), (.42, 1.14), (.7, .86), (1, .32)], mid=[(0, 0), (.35, 0), (.6, -.45), (1, -1.9)], nose=4, tail=5, axis="z")

    def skin(t, v, p):
        c = mix(flat(t, "e8432c"), hexc("ff6a44"), step(.0, .5, 1 - v) * .6)
        c = mix(c, hexc("c22a1c"), step(.36, .40, t) * (1 - step(.40, .47, t)) * .9)
        c = mix(c, hexc("ffb49a"), spots(t, v, [(.60, .14, .05, .06), (.70, .30, .025, .04), (.78, .12, .03, .05), (.54, .38, .02, .035), (.66, .55, .025, .04), (.82, .4, .02, .04), (.5, .7, .025, .04)]) * .85)
        return c
    head.paint(sheet, cell, skin)
    rig = upright(.5, 2.2, glide=.35, mouth=(.68, .3, 1.9), bob=.14, blink=3.4)
    head.add(rig, cell, 16, 18)
    finp = (0, 128, 172, 70)  # the plain part of the arms' paint
    for s in (1, -1):  # the two fins at the top of the mantle ripple
        at = np.array((-1.0, s * .22, 2.6))
        P = [at, at + (-.05, s * .8, .0), at + (.1, s * 1.7, -.55)]
        ch = rig.chain("Fin" + "LR"[s < 0], P, 2, lambda i, s=s: [(Z, s * 16, 1, 0, .8 * i), ((s, 0, 0), 9, 1, 0, 1 + .8 * i)], "Top")
        leaf(rig, cell, finp, P, lambda a: 2.2 * (1 - a ** 1.4) ** .9 + .04, (-.62, 0, 1), .16, 5, 4, ch=ch)
    arms(rig, sheet, cell, "d83422", "ff6a44", "ffc4a0", "f07a50", 8, 1.05, .32, long=1.15)
    return look_out(rig, (1.0, .52, .36), (.95, .82, -.06), (1.05, .04), .42, .40, .34)


def kraken(sheet, cell):
    head = Loft(-1.0, 3.0, up=[(0, 1.05), (.2, 1.35), (.45, 1.45), (.72, 1.25), (1, .4)], down=[(0, 1.05), (.2, 1.35), (.45, 1.5), (.72, 1.35), (1, .4)],
                wide=[(0, 1.1), (.2, 1.42), (.45, 1.55), (.72, 1.36), (1, .4)], mid=[(0, 0), (.45, -.05), (.75, -.25), (1, -.6)], nose=2.6, tail=5, axis="z")

    def skin(t, v, p):
        c = mix(flat(t, "8a86b8"), hexc("b4b2da"), step(.15, .6, t))
        c = mix(c, hexc("5a3a9c"), step(.50, .56, t) * step(.30, .5, v) * .9)
        edge = .52 + .15 * np.maximum(0, np.cos(v * PI * 3)) ** 3
        c = mix(c, hexc("c2c0e4"), step(edge, edge + .01, t) * (1 - step(.18, .32, v)))
        c = mix(c, hexc("c8820c"), band(t, edge, .060, .008))
        c = mix(c, hexc(GOLD), band(t, edge, .046, .008))
        c = star(c, t, v, .75, .0, .10, 1.5, "ffd23a")
        c = star(c, t, v, .67, .20, .04, 1.4, "ffd23a")
        c = mix(c, hexc("7a5cf0"), spots(t, v, [(.545 + .10, .0, .018, .05)], .2))
        return c
    head.paint(sheet, cell, skin)
    rig = upright(.42, 1.6, glide=.3, mouth=(.68, .3, 1.7), bob=.16, blink=3.6)
    head.add(rig, cell, 16, 20)
    arms(rig, sheet, cell, "8683b4", "b8b6de", "ffc2b8", "f58a72", 8, 1.12, .50, long=1.1, up=(2, 5))
    k = Kit.__new__(Kit)
    k.cell, k.rig, k.body = cell, rig, head
    sheet.paint(cell, (176, 128, 16, 128), gold)  # a strip of the arms' box: gold for the crown's points
    for i, w in enumerate(np.linspace(-1.9, 1.9, 7)):
        th = abs(w)
        p = head.at(np.array(.60 + (.05 if i == 3 else 0)), np.array(th)) * (1, 1 if w >= 0 else -1, 1)
        o = np.array((p[0] * .35, p[1] * .35, 1.0))
        k.cone(p * (.93, .93, 1) - (0, 0, .15), o, .30, 1.05 if i == 3 else .75, (176, 128, 16, 128), 5)
    return look_out(rig, (1.10, .62, .52), (1.12, .95, .02), (1.28, .16), .50, .44, .39)


def moon_jelly(sheet, cell):
    dome = Loft(-.72, 1.95, up=[(0, 1.55), (.12, 1.72), (.4, 1.62), (.8, 1.5), (1, 1.4)], down=[(0, 1.55), (.12, 1.72), (.4, 1.62), (.8, 1.5), (1, 1.4)],
                wide=[(0, 1.6), (.12, 1.78), (.4, 1.68), (.8, 1.56), (1, 1.45)], nose=2.1, tail=9, axis="z")

    def skin(t, v, p):
        a = np.arctan2(p[..., 1], p[..., 0])
        c = mix(flat(t, "ff9cc8"), hexc("ffc4de"), step(.30, .75, t))
        c = mix(c, hexc("fbe0f2"), step(.7, 1, t) * .6)
        r = np.hypot(p[..., 0], p[..., 1])
        lobe = .50 + .22 * np.abs(np.cos(2 * a))  # the four rings that every moon jelly has on top
        c = mix(c, hexc("ff8ab4"), (1 - step(lobe - .05, lobe + .02, r)) * step(.6, .7, t) * .55)
        c = mix(c, hexc("fff0f8"), band(r, lobe, .06, .03) * step(.6, .7, t))
        hem = .20 + .05 * np.abs(np.cos(4 * a))
        c = mix(c, hexc("ffe0ee"), 1 - step(hem - .02, hem + .01, t))
        c = mix(c, hexc("ff8cba"), band(t, hem, .010, .008) * .8)
        c = mix(c, hexc("d8f0ff"), spots(t, v, [(.62, .36, .06, .05), (.48, .42, .03, .025), (.70, .75, .05, .05)]) * .8)
        return c
    dome.paint(sheet, cell, skin)
    arm = lambda u, v: mix(mix(flat(u, "ff9cc8"), hexc("ffe4d8"), step(.05, .8, u)), hexc("fff4ee"), spots(u, v, [(.3, .2, .05, .12), (.55, .35, .04, .1), (.75, .15, .04, .1)]) * .8)
    sheet.paint(cell, A, arm)
    rig = Rig(.5, 1.0, glide=.3, mouth=(.68, .3, 1.8), bob=.2, blink=3.6)
    rig.bones[0]["swing"] = [[[0, 1, 0], 5, 0, .7, 0, 0], [[1, 0, 0], 5, 0, .9, 1, 0], [[0, 0, 1], 5, 0, .5, 0, 0]]
    rig.bones[0]["slide"].append([[0, 0, 1], .28, 1, 0, 1.5])
    for i in range(8):  # the rim closes and opens with every stroke
        w = i / 8 * 2 * PI
        rig.bone(f"Rim{i}", "Body", (1.35 * math.cos(w), 1.38 * math.sin(w), .35), [((math.sin(w), -math.cos(w), 0), -17, 1, 0, 0, -4)])

    def skins(p):
        k = 1 - float(step(-.35, .45, p[2]))
        q = (math.atan2(p[1], p[0]) / (2 * PI) * 8) % 8
        i, r = int(q) % 8, q % 1
        k *= min(1.0, math.hypot(p[0], p[1]) / 1.0)
        out = {"Body": 1 - k}
        out[f"Rim{i}"] = k * (1 - r)
        out[f"Rim{(i + 1) % 8}"] = out.get(f"Rim{(i + 1) % 8}", 0) + k * r
        return {b: x for b, x in out.items() if x > .004} or {"Body": 1.0}
    rig.skin = skins
    dome.add(rig, cell, 15, 24)
    rig.skin = lambda p: {"Body": 1.0}
    for i in range(8):
        w = (i + .5) / 8 * 2 * PI
        o, side = np.array([math.cos(w), math.sin(w), 0]), np.array([math.sin(w), -math.cos(w), 0])
        far = .95 if i % 2 else .55
        C = through([o * far * a + np.array((0, 0, z)) for a, z in ((1, -.55), (1.25, -1.15), (1.15, -1.75), (1.45, -2.25 - .3 * (i % 2 == 0)), (1.8, -2.4 - .3 * (i % 2 == 0)))], 9)
        ch = rig.chain(f"Arm{i}_", C, 4, lambda k, side=side, i=i: [(side, 8 + 4 * k, 1, 0, 1.0 + .7 * k), (side, 4 + 4 * k, 0, 1.1, i * 1.7 + .8 * k), (Z, 6, 0, .8, i * 2.3 + .8 * k)], "Body")
        tube(rig, cell, A, C, lambda a: .27 * (1 - a) ** .45 + .09, side, 7, ch)
    return look_out(rig, (1.42, .62, .55), (1.46, .90, .10), (1.62, .24), .62, .52, .38)


# ---- serpents

def oarfish(sheet, cell):
    body = body5(-13.0, 2.0, [.10, .34, .50, .60, .66, .74, .62], [.10, .34, .50, .58, .64, .70, .54], [.06, .20, .30, .38, .44, .52, .46], nose=8, tail=8)

    def skin(t, v, p):
        c = tones(v, "a4b8dc", "d4def2", "f4f7ff", .6, .2)
        c = mix(c, hexc("7a94c4"), band((t * 30) % 1, .5, .12, .08) * (1 - step(.55, .7, v)) * (1 - step(.76, .80, t)) * .75)
        c = gill(c, t, v, .82, "8aa0c8", .9)
        back = np.clip(v * 7, 0, 1)
        f = mix(mix(flat(t, "ff5a34"), hexc("d81e1e"), step(.2, .9, back)), hexc("a01216"), (1 - step(.08, .2, np.abs((t * 60) % 1 - .5))) * .7)
        c = mix(c, f, (1 - step(.92, 1, back)) * (1 - step(.86, .90, t)))
        return shade(gloss(c, t, v, "ffffff", .5), v, .1, .04)
    red = lambda a, b: mix(mix(flat(a, "d81e1e"), hexc("ff5a2c"), step(.1, .7, a)), hexc("ff9a3c"), step(.75, 1, a))
    k = Kit(sheet, cell, body, skin, [fin("e02a20", "ff6a3a", "a81618", None, 5), red, red], .5, 2.2, (8, 11), 6, 4, 50, 14, .72, back=[.3, -1.3, -3.0, -4.7, -6.4, -8.1, -9.8, -11.5], ridge=lambda t: .55 * step(0, .08, t) * (1 - step(.80, .92, t)), even=.8, mouth=(.45, .4, 1.6), blink=3.5, glide=.35, bob=.1)
    for i in range(1, 9):
        k.rig.bones[i]["swing"].append([[0, 1, 0], 6, 0, .7, .6 * i, 0])
    for i in range(6):  # the crown of long red plumes
        q = k.p(.90 - .022 * i)
        s = (-1) ** i * (.10 + .05 * i)
        k.tube(f"Plume{i}", [q - (0, 0, .1), q + (-.05 - .12 * i, s * .5, .9 - .06 * i), q + (-1.0 - .1 * i, s * 1.6, 1.55 - .16 * i), q + (-2.6 - .15 * i, s * 2.4, 1.35 - .24 * i)], lambda a: .085 - .035 * a, B, Y, 4, lambda j, i=i: [(Y, 6 + 3 * j, 0, 1.1, .7 * j + .5 * i), (X, 7, 1, 0, .7 * j + .4 * i)], 5)
    for s in (1, -1):
        q = k.side(.80, -.45, s)
        k.tube("Belly" + "LR"[s < 0], [q, q + (-.35, s * .35, -.8), q + (-1.1, s * .6, -1.35), q + (-1.9, s * .7, -1.3)], lambda a: .07 - .025 * a, B, Y, 3, lambda j, s=s: [(Y, 8 + 3 * j, 0, 1.0, .8 * j + s), (X, 7, .5, 0, .8 * j)], 5)
    k.pecs(.78, -.10, .55, A)
    return k.face((1.20, .18, .34), (1.90, -.12, .56, .46), arch=[(1.0, 2), (.2, 10), (-3.8, 192), (-5.6, 192), (-8.8, 4), (-11.0, -4), (-13, -30)])


def sea_serpent(sheet, cell):
    teal, dark, gold_ = "2fae9e", "147468", "ffdf8a"
    body = body5(-12.4, 2.2, [.12, .42, .66, .80, .84, .84, 1.0, .78], [.12, .42, .66, .80, .84, .82, .90, .68], [.10, .38, .60, .74, .78, .78, .98, .80], nose=6, tail=8, fat=1.22)

    def skin(t, v, p):
        c = mix(flat(t, dark), hexc(teal), step(.05, .4, v))
        c = scales(c, t, v, "0f5e58", 44, 8, .55, .02, .86, "5fd8c0")
        seg = mix(flat(t, "b8f0dc"), hexc("5fc8b4"), 1 - step(.05, .16, np.abs((t * 40) % 1 - .5)))
        c = mix(c, seg, step(.62, .65, v))
        c = mix(c, hexc(GOLD), band(v, .635, .012, .008) * .9)
        c = mix(c, mix(flat(t, "3cc0aa"), hexc("8ae8d0"), step(.3, .6, v)), step(.86, .89, t))
        return shade(gloss(c, t, v, "e0fff4", .6), v, .08, .04)

    def web(a, b):
        c = mix(mix(flat(a, "1f9a8c"), hexc("7ad8bc"), step(.1, .5, a)), hexc("fff0b8"), step(.5, .95, a))
        return mix(c, hexc("e8b030"), rays(b, 5, .1) * .9)
    k = Kit(sheet, cell, body, skin, [web, gold, fin("ffcf3a", "fff0b0")], .5, 3.0, (8, 11), 6, 5, 48, 14, .72, back=[.1, -1.4, -2.9, -4.4, -5.9, -7.4, -8.9, -10.4], even=.82, mouth=(.45, .4, 1.8), blink=3.4, glide=.4, bob=.12)
    for i in range(1, 9):
        k.rig.bones[i]["swing"].append([[0, 1, 0], 8, .5, 0, .7 * i, 0])
    for i, t in enumerate((.74, .50, .22)):  # sail fins down the back
        q = k.p(t)
        h = 2.7 - .3 * i
        k.leaf(f"Fin{i}", [q + (.5, 0, -.12), q + (.2, 0, h * .6), q + (-.2, 0, h * .95), q + (-.9, 0, h * 1.15)], lambda a, h=h: h * 1.3 * math.sin(PI * min(1, .14 + .80 * a ** .8)) ** .8 * (1 - a) ** .25 + .02, A, thick=.12, n=6, m=4, swing=sway(9, 1, .8 + .7 * i))
    k.blades("Wing", .72, .20, [(-.5, .7, .45), (-1.2, 1.35, .75), (-2.0, 1.7, .5)], 1.25, A, 16, 1, .12, 6, 3, shape=blade, m=4, rest=5)
    k.blades("Belly", .40, -.1, [(-.4, .5, -.25), (-.9, .85, -.5)], .7, A, 12, 1, .1, 4, 2, shape=blade, lag=2, m=3)
    k.fork(1.5, 1.3, 1.9, 1.3, A, .12, 14, 7, shape=lambda w: (lambda a: w * math.sin(PI * min(1, .25 + .74 * a)) ** .8 + .01))
    for s in (1, -1):
        q = k.p(.90, .55) * (1, s, 1)
        k.tube("Horn" + "LR"[s < 0], [q - (0, 0, .1), q + (-.35, s * .16, .45), q + (-1.0, s * .30, .70), q + (-1.65, s * .36, 1.25)], lambda a: .15 * (1 - a) ** .8 + .015, C_, Y, 1, lambda i: [(Y, 0, 0, 0, 0)], 6)
        for j, (z, up) in enumerate(((.30, .7), (-.02, .1), (-.34, -.5))):  # finned ears
            p = k.side(.87, z, s)
            k.leaf(f"Ear{'LR'[s < 0]}{j}", [p, p + (-.4, s * .38, up * .5), p + (-1.15, s * .65, up)], blade(.62), A, (0, 0, 1), .09, 4, 2, 1, lambda i, s=s, j=j: [((0, 0, -s), 10, 0, 1.4, .5 * j, 5)])
    return k.face((1.42, .26, .38), (2.1, -.06, .70, .54, (1, 0, -.15)), cheek=(1.36, -.24), arch=[(1.1, -2), (.3, 6), (-3.4, 178), (-4.8, 178), (-8.2, -8), (-9.4, -8), (-12.2, 130)])


# ---- Legendary and Mythic fish

def megalodon(sheet, cell):
    def bits(c, t, v, p):
        return mix(c, hexc("8fb4d8"), spots(t, v, scatter(3, .008, .02, 200, t=(.1, .6), v=(.05, .4)), .2) * .5)
    k, f = shark(sheet, cell, shark_skin("26426e", "3a5f92", "fff2ea", .52, "14274a", bits, face=.05), [fin("26426e", "3f689c", "18305a", None, 4, k=.3)], L=(-2.4, 2.1), h=1.02, w=1.05, up=1.45, down=1.05, back=1.15, twidth=.85, pec=1.85, dorsal=1.15, eye=(1.05, .28, .27), mouth=(1.86, -.16, 1.05, .74, (1, 0, -.12)), beat=.75, cruise=4.4, snout=.72, nose=3.2)
    return k.face(**f, cheek=(.9, -.02), grin=1.3, arch=[(.8, 8), (-.6, 20), (-2, 24)])


def coelacanth(sheet, cell):
    body = body5(-2.0, 1.8, [.46, .62, .78, .86, .66], [.44, .6, .74, .8, .62], [.24, .42, .6, .68, .58], nose=2.8, tail=4)
    marks = scatter(12, .014, .026, 700, t=(.06, .62), v=(.05, .72), tall=1.9)

    def skin(t, v, p):
        c = tones(v, "1f4a9c", "2f68c4", "3f7cd4", .7, .2)
        c = scales(c, t, v, "1a3a84", 17, 9, .4, .02, .66)
        for a, b, r, h in marks:
            for q in range(5):
                c = mix(c, hexc("e8eeff"), spots(t, v, [(a + .8 * r * math.cos(q * PI * .4 + a * 9), b + .8 * h * math.sin(q * PI * .4 + a * 9), r * .56, h * .56)], .2) * .95)
        c = gill(c, t, v, .69, "8ab8f4", .9, .15, .85)
        return shade(gloss(c, t, v, "bcd8ff"), v, .1, .05)
    lobed = fin("2a5cb8", "8a7cf0", "1c3f90", None, 7)
    k = Kit(sheet, cell, body, skin, [lobed, fin("2458b4", "6f8cf4", "1a3a88", None, 9), fin("2f68c4", "8a9cf4")], 1.0, 2.6, (3, 14), 7, 5, mouth=(.5, .4, 1.6), blink=3.6, glide=.45, rings=16)
    k.crest("Fin", .56, .74, hump(.85), .55, m=8)
    k.crest("FinB", .26, .42, hump(.72), .7, m=8)
    k.crest("FinC", .24, .38, hump(.62), .7, m=7, bottom=True)
    k.tail(1.15, 2.5, B, root=.44, m=12)
    k.pecs(.60, -.35, .95, A, 26, .75, 1.2, (-.7, .6, -.55), .18)
    k.pecs(.46, -.62, .8, A, 22, .75, 1.1, (-.6, .4, -1), .16, name="Belly", across=X, m=5)
    return k.face((1.12, .20, .31), (1.72, -.04, .70, .56, (1, 0, -.15)), arch=[(1, 5), (-.6, 14), (-2, 18)])


def sakura_bream(sheet, cell):
    body = body5(-1.75, 1.65, [.26, .72, 1.12, 1.16, .74], [.24, .64, .98, 1.0, .68], [.16, .42, .66, .74, .60], nose=2.6, tail=4.5)

    def skin(t, v, p):
        c = tones(v, "ff9cc6", "ffbcd8", "fff0f4", .64, .22)
        c = scales(c, t, v, "f07cb0", 12, 8, .35, .04, .64, "ffe4f0")
        face = step(.66, .68, t + .02 * np.cos(v * 20))
        c = mix(c, mix(flat(t, "ffc8de"), hexc("fff2f6"), step(.25, .6, v)), face)
        for x, y, r, s in ((.54, .22, .075, .3), (.38, .34, .085, 1.1), (.24, .26, .06, 2.0), (.50, .50, .055, .7), (.30, .56, .05, 1.6)):
            c = flower(c, t, v, x, y, r, 1.55, s)
        return shade(gloss(c, t, v, "ffffff", .8), v, .06, .05)

    def petals(a, b):
        c = mix(mix(flat(a, "f06aa6"), hexc("ffb0d2"), step(.05, .5, a)), hexc("fff0f6"), step(.5, 1, a))
        c = mix(c, hexc("f58cba"), rays(b, 6, .10) * (1 - step(.5, .9, a)) * .6)
        return c

    def bloom(a, b):
        return flower(flower(petals(a, b), a, b, .56, .5, .24, 1.0, .5), a, b, .82, .24, .13, 1.0, 1.4)
    k = Kit(sheet, cell, body, skin, [bloom, petals, petals], 1.15, 3.2, (4, 13), 7, 5, mouth=(.5, .4, 1.8), blink=3.3, glide=.35, bob=.14, rings=16)
    lick = lambda w: (lambda a: w * math.sin(PI * min(1, .16 + .82 * a ** .75)) ** .75 + .02)

    def flow(lag, deg=11, axis=Z):
        return lambda i: [(axis, deg * (1 + .35 * i), 1, 0, lag + .75 * i), (X, 7, 0, 1.2, lag + i)]
    at = np.array((-1.62, 0, .02))
    for i, (g, ln, w, box) in enumerate(((48, 2.0, .95, B), (18, 2.45, 1.15, A), (-14, 2.45, 1.15, A), (-46, 2.1, .95, B))):  # a tail of four great petals
        d = np.array((-math.cos(math.radians(g)), 0, math.sin(math.radians(g))))
        k.leaf(f"Tail{i}", [at, at + d * ln * .4 + (0, .06 * (-1) ** i, 0), at + d * ln * .75, at + d * ln + (-.1, .15 * (-1) ** i, 0)], lick(w), box, (0, 0, 1), .10, 7, 4, 3, flow(k.end + .2 * i, 13))
    for i, (t, g, ln, w, box) in enumerate(((.68, 74, 1.25, .8, B), (.56, 60, 1.75, 1.05, A), (.42, 46, 1.75, 1.0, B), (.28, 34, 1.4, .85, A))):
        q, d = k.p(t), np.array((-math.cos(math.radians(g)), 0, math.sin(math.radians(g))))
        k.leaf(f"Fin{i}", [q - d * .15, q + d * ln * .4, q + d * ln * .8, q + d * ln + (-.15, 0, -.05)], lick(w), box, (1, 0, .3), .11, 6, 4, 2, flow(.8 + .5 * i, 8, X))
    for i, (t, g, ln, w) in enumerate(((.42, 62, 1.25, .7), (.28, 44, 1.3, .7))):
        q, d = k.p(t, PI), np.array((-math.cos(math.radians(g)), 0, -math.sin(math.radians(g))))
        k.leaf(f"FinU{i}", [q - d * .15, q + d * ln * .5, q + d * ln], lick(w), B, (1, 0, -.3), .10, 5, 3, 2, flow(1.4 + .5 * i, 8, X))
    for j, (z, dz, ln, w) in enumerate(((-.12, -.10, 1.15, .62), (-.36, -.55, 1.05, .56))):
        k.blades(f"Wing{j}", .57 - .03 * j, z, [(-.35 * ln, .5 * ln, dz * .4), (-.75 * ln, .75 * ln, dz)], w, B, 18, 1, .09, 5, 2, (0, 0, 1), lick, .4 * j, 3, 5)
    k.blades("Belly", .60, -.78, [(-.2, .15, -.5), (-.55, .28, -1.05)], .55, B, 13, .5, .1, 5, 2, X, lick, 1, 3)
    k.rig.ink = "6e1440"
    return k.face((.98, .26, .33), (1.55, -.02, .56, .50, (1, 0, -.1)), arch=[(.8, 6), (-.4, 16), (-1.7, 34)])


def crystal_marlin(sheet, cell):
    body = body5(-2.5, 1.6, [.14, .40, .64, .72, .5], [.14, .38, .56, .62, .44], [.1, .3, .5, .58, .46], fat=1.12, nose=2.9, tail=5)

    def facets(u, v, seed, n):
        """Flat panes of slightly different pale colours, as cut crystal has."""
        rng = np.random.default_rng(seed)
        P, tint = rng.uniform(0, 1, (n, 2)), rng.integers(0, 5, n)
        d = np.stack([np.hypot(u - x, (v - y) * .8) for x, y in P])
        near, two = np.argmin(d, 0), np.sort(d, 0)
        c = np.array([hexc(q) for q in ("fbf0ff", "dcc0ff", "ffc4ee", "c4ecff", "f4fbff")])[tint[near]]
        return mix(c, hexc("ffffff"), (1 - step(.006, .02, two[1] - two[0])) * .95)

    def skin(t, v, p):
        c = mix(facets(t, v, 4, 46), hexc("d8a8f4"), (1 - step(.05, .35, v)) * .45)
        c = mix(c, hexc("fdf6ff"), step(.60, .72, v) * .7)
        c = mix(c, hexc("fbeaff"), step(.70, .74, t) * .6)
        return shade(gloss(c, t, v, "ffffff", .9), v, .07, .0)

    def pane(seed):
        return lambda a, b: mix(mix(facets(a, b, seed, 13), hexc("c89cf4"), (1 - step(.0, .45, a)) * .6), hexc("f4b0ea"), step(.40, .46, np.abs(b - .5)) * .6)
    k = Kit(sheet, cell, body, skin, [pane(7), pane(9), lambda a, b: mix(flat(a, "e8c4fa"), hexc("ffffff"), a)], 1.35, 5.2, (4, 13), 5, 3, mouth=(.45, .4, 1.9), blink=3.4, glide=.35, bob=.12, rings=18)
    shard = lambda w: (lambda a: w * min(1, .55 + a * 1.8) * min(1, (1 - a) * 2.4) + .015)  # straight sided, with a cut point
    for i, (t, g, ln, w) in enumerate(((.74, 78, 1.0, .72), (.65, 66, 1.6, .95), (.54, 54, 2.0, 1.1), (.42, 43, 2.0, 1.05), (.29, 33, 1.65, .85))):
        q, d = k.p(t), np.array((-math.cos(math.radians(g)), 0, math.sin(math.radians(g))))
        for s in (1, -1):  # two leaning layers, so the sail has depth
            o = q + (0, s * .05, -.14)
            e = o + (d + (0, s * .13, 0)) * ln * (1 if s > 0 else .72)
            k.leaf(f"Fin{i}{'ab'[s < 0]}", [o, (o + e) / 2, e], shard(w), A if (i + s) % 2 else B, (1, 0, .4), .15, 5, 2, 1, sway(8, 1, .7 + .45 * i + .2 * s))
    at = np.array((-2.35, 0, 0))
    for i, (g, ln, w) in enumerate(((52, 1.8, .95), (24, 1.3, .7), (-24, 1.3, .7), (-52, 1.8, .95))):
        d = np.array((-math.cos(math.radians(g)), 0, math.sin(math.radians(g))))
        k.leaf(f"Tail{i}", [at, at + d * ln * .5, at + d * ln], shard(w), (A, B)[i % 2], (1, 0, .2), .16, 5, 2, 2, lambda j, i=i: [(Z, 12, 1, 0, k.end + .5 * j)])
    k.blades("Side", .66, -.2, [(-.45, .5, -.35), (-.95, .85, -.75)], .75, A, 14, .5, .13, 5, 2, X, shard, 0, 2, 4)
    k.blades("Belly", .50, -.5, [(-.3, .22, -.4), (-.65, .35, -.85)], .38, B, 11, .5, .12, 4, 1, X, shard, 1)
    q = k.p(.30, PI)
    k.leaf("FinU", [q + (0, 0, .1), q + (-.35, 0, -.45), q + (-.7, 0, -.9)], shard(.5), B, thick=.13, n=4, count=1)
    bill(k, 2.3, .115)
    k.rig.ink = "8a2f78"
    return k.face((.96, .16, .34), (1.42, -.24, .60, .50, (.8, 0, -.6)), arch=[(.8, 14), (-.3, 34), (-1.4, 68), (-2.4, 84)])


def bolt(c, u, v, pts, w, col="8ff0ff", core="ffffff"):
    """A lightning flash painted through pts."""
    d = np.full(np.shape(u), 9.0)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        dx, dy = x1 - x0, y1 - y0
        q = np.clip(((u - x0) * dx + (v - y0) * dy) / (dx * dx + dy * dy), 0, 1)
        d = np.minimum(d, np.hypot(u - x0 - q * dx, v - y0 - q * dy))
    c = mix(c, hexc("2f8cff"), 1 - step(w, w * 2.6, d))
    c = mix(c, hexc(col), 1 - step(w * .8, w * 1.2, d))
    return mix(c, hexc(core), 1 - step(w * .25, w * .6, d))


def storm_swordfish(sheet, cell):
    body = body5(-2.6, 1.6, [.14, .42, .66, .74, .5], [.14, .40, .60, .64, .44], [.1, .32, .52, .60, .46], fat=1.12, nose=2.9, tail=5)

    def skin(t, v, p):
        c = mix(flat(t, "3a22a8"), hexc("5a48e0"), step(.05, .4, v))
        c = mix(c, hexc("1a1470"), (1 - step(.0, .5, t)) * .5)
        c = mix(c, hexc("f0ecff"), step(.58, .62, v - .06 * step(.7, .9, t)))
        c = bolt(c, t, v, [(.62, .30), (.52, .22), (.54, .36), (.42, .27), (.44, .42), (.30, .34), (.32, .46), (.16, .42)], .014)
        return shade(gloss(c, t, v, "c8c0ff"), v, .08, .04)

    def sail(a, b):
        c = mix(mix(flat(a, "2a1a90"), hexc("6a3ae0"), step(.1, .6, a)), hexc("b06af8"), step(.6, 1, a))
        c = mix(c, hexc("1a1068"), rays(b, 4, .08) * .6)
        return bolt(c, a, b, [(.10, .42), (.38, .62), (.40, .42), (.66, .60), (.68, .44), (.92, .54)], .022)
    k = Kit(sheet, cell, body, skin, [sail, fin("3a22b0", "a468f8", "1f1480", "6fd8ff", 4, .9), fin("6a5af0", "2a1a90")], 1.4, 5.4, (4, 13), 5, 3, mouth=(.45, .4, 1.9), blink=3.2, glide=.35, bob=.12, rings=18)
    hooky = lambda w: (lambda a: w * (1 - a) ** .62 * min(1, .6 + 2 * a) + .015)
    for i, (t, h, w, back) in enumerate(((.72, 1.95, 1.7, 1.5), (.56, 1.65, 1.5, 1.7), (.40, 1.25, 1.25, 1.6), (.27, .85, .9, 1.3))):  # a torn sail
        q = k.p(t)
        k.leaf(f"Fin{i}", [q + (.25, 0, -.15), q + (.05, 0, h * .55), q + (-back * .45, 0, h * .95), q + (-back, 0, h)], hooky(w), A if i < 2 else B, thick=.13, n=7, m=3, swing=sway(8, 1, .7 + .5 * i))
    k.fork(1.6, back=1.35, w=1.0, box=B, shape=hooky)
    for j, (z, ln, dz, w) in enumerate(((.02, 1.5, .15, .75), (-.18, 1.6, -.35, .8), (-.36, 1.3, -.8, .7))):
        k.blades(f"Wing{j}", .64 - .04 * j, z, [(-.45 * ln, .45 * ln, dz * .4), (-1.0 * ln, .72 * ln, dz)], w, B, 15, 1, .1, 5, 2, (0, 0, 1), hooky, .4 * j, 2, 5)
    q = k.p(.30, PI)
    k.leaf("FinU", [q + (.1, 0, .12), q + (-.2, 0, -.5), q + (-.8, 0, -1.0)], hooky(.6), B, thick=.12, n=5)
    bill(k, 2.3, .115)
    k.rig.ink = "150f4a"
    return k.face((.96, .18, .34), (1.42, -.24, .60, .50, (.8, 0, -.6)), arch=[(.8, 14), (-.3, 34), (-1.4, 68), (-2.4, 80)])


GIANTS = {"stingray": stingray, "manta-ray": manta_ray, "sea-turtle": sea_turtle, "golden-turtle": golden_turtle, "dolphin": dolphin, "narwhal": narwhal, "orca": orca, "beluga": beluga, "blue-whale": blue_whale,
          "giant-squid": giant_squid, "kraken": kraken, "moon-jelly": moon_jelly, "oarfish": oarfish, "sea-serpent": sea_serpent, "megalodon": megalodon, "coelacanth": coelacanth,
          "sakura-bream": sakura_bream, "crystal-marlin": crystal_marlin, "storm-swordfish": storm_swordfish}
