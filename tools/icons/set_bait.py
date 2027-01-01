"""Baits, passes, the starter pack and the boost bottles.  python3 set_bait.py [--draft] [names...]"""
from iconkit import *


# ---- shared bits -----------------------------------------------------------
def hook(top, s=1.0, color=STEEL, r=.085, treble=False, group="h"):
    """A fat hook hanging from `top` (its eye). treble = a two-pronged anchor shape."""
    x, y, z = top
    ring(.13 * s, r * .8, loc=(x, y, z - .1 * s), color=color, group=group)
    if treble:
        tube([(x, y, z - .2 * s), (x, y, z - .72 * s)], r, color=color, group=group)
        for d in (-1, 1):
            p = curve([(x, y, z - .72 * s), (x + d * .2 * s, y, z - .84 * s), (x + d * .38 * s, y, z - .7 * s), (x + d * .36 * s, y, z - .46 * s)])
            tube(p, list(np.linspace(r, r * .55, 8)), color=color, group=group)
    else:
        p = curve([(x, y, z - .2 * s), (x, y, z - .75 * s), (x - .24 * s, y, z - 1.0 * s), (x - .5 * s, y, z - .8 * s), (x - .48 * s, y, z - .52 * s)])
        tube(p, [r, r, r, r, r * .6], color=color, group=group)


def body(profile, color, lo=None, hi=None, grow=1.0, **k):
    """A lure body along z from a list of (radius, height); lo/hi cut a band out of it."""
    zs = [z for _, z in profile]
    lo = zs[0] if lo is None else lo
    hi = zs[-1] if hi is None else hi
    cut = [lo] + [z for z in zs if lo < z < hi] + [hi]
    R = [r for r, _ in profile]
    return lathe([(float(np.interp(z, zs, R)) * grow, z) for z in cut], color=color, **k)


def eye(x, y, z, r=.15):
    ball((r, r * .5, r), loc=(x, y, z), color=WHITE, group="eyew" + str(x))
    ball((r * .62, r * .4, r * .62), loc=(x + r * .08, y - r * .4, z), color=DARK, group="eyeb" + str(x))
    ball(r * .2, loc=(x - r * .08, y - r * .82, z + r * .25), color=WHITE, gloss=.3, glow=.4, group="eyeb" + str(x))


# ---- baits -----------------------------------------------------------------
@icon("bait-worm")
def worm():
    p = curve([(.95, 0, -.6), (.45, 0, -.92), (-.25, 0, -.82), (-.72, 0, -.35), (-.55, 0, .15), (-.02, 0, .12), (.3, 0, .4), (.32, -.02, .72)])
    n = len(p)
    tube(p, [.13, .24, .29, .3, .3, .3, .3, .3], color=PINK, group="w")
    for i in (int(n * .16), int(n * .3), int(n * .44), int(n * .58), int(n * .72)):
        a, b = np.array(p[i - 2]), np.array(p[i + 2])
        t = b - a; t /= np.linalg.norm(t)
        rad = float(np.interp(i / (n - 1), np.linspace(0, 1, 8), [.13, .24, .29, .3, .3, .3, .3, .3]))
        tube([tuple(np.array(p[i]) - t * .035), tuple(np.array(p[i]) + t * .035)], rad * 1.02, color=CORAL, group="w")
    ball((.58, .5, .52), loc=(.36, -.06, .95), color=PINK, group="w")
    eye(.16, -.52, 1.04, .165)
    eye(.62, -.5, 1.04, .165)
    for x, y in ((-.02, -.47), (.8, -.42)):
        ball((.11, .05, .07), loc=(x, y, .82), color=CORAL)
    tube(curve([(.27, -.55, .8), (.4, -.57, .72), (.53, -.54, .8)]), .045, color=DARK)


@icon("bait-bread")
def bread():
    dough = "FFD98A"
    for x, y, z, r in [(0, 0, -.25, (.85, .7, .68)), (-.55, 0, -.45, (.5, .5, .46)), (.55, 0, -.42, (.52, .5, .48)), (-.35, -.05, .12, (.48, .48, .44)),
                       (.32, .02, .18, (.5, .48, .46)), (.05, -.35, -.55, (.55, .45, .38))]:
        ball(r, loc=(x, y, z), color=dough, gloss=.35, group="d")
    # the hook: shank comes out of the top, the point curls back out of the front
    p = curve([(.55, -.35, 1.22), (.3, -.45, .7), (.1, -.62, .15), (-.18, -.72, -.08), (-.42, -.72, .1), (-.4, -.68, .42)])
    tube(p, [.11, .11, .11, .11, .1, .05], color=STEEL, group="h")
    ring(.18, .085, loc=(.63, -.33, 1.38), color=STEEL, group="h")
    tube([(.49, -.37, 1.07), (.38, -.42, .87)], .15, color=ORANGE)


@icon("bait-pellets")
def pellets():
    lathe([(0, -.62), (1.0, -.62), (1.04, -.55), (1.04, .25), (.9, .25), (.9, .05), (0, .05)], color=SKY, gloss=.65)
    for z in (-.56, .25):
        ring(.99, .085, loc=(0, 0, z), rot=(90, 0, 0), color=GOLD)
    rng = np.random.RandomState(4)
    spots = [(0, 0)] + [(.34 * math.cos(a), .34 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 7)[:-1]] + [(.68 * math.cos(a), .68 * math.sin(a)) for a in np.linspace(.2, 2 * math.pi + .2, 13)[:-1]]
    for i, (x, y) in enumerate(spots):
        rr = math.hypot(x, y)
        cyl(.19, .22, loc=(x, y, .42 - .28 * rr * rr), rot=tuple(rng.uniform(-35, 35, 3)), color=[WOOD, "A85A24"][i % 2], bevel=.08)
    # the lid, peeled open and standing at the back
    cyl(.82, .14, loc=(.42, .86, .86), rot=(55, 22, 0), color=STEEL, bevel=.06, gloss=.75, metal=.4)
    ring(.6, .06, loc=(.4, .77, .91), rot=(-35, 22, 0), color=WHITE)
    ring(.2, .075, loc=(.72, .62, 1.38), rot=(-35, 22, 0), color=GREY)
    # the fish on the label
    a = math.radians(-78)
    x, y = 1.05 * math.cos(a), 1.05 * math.sin(a)
    extrude(loop([(-.5, 0), (-.25, .24), (.1, .2), (.27, .04), (.52, .24), (.47, 0), (.52, -.24), (.27, -.04), (.1, -.2), (-.25, -.24)], 6), .12,
            loc=(x, y, -.17), rot=(0, 0, 12), color=WHITE, bevel=.03)
    ball(.055, loc=(x - .28, y - .12, -.12), color=NAVY)


@icon("bait-spinner")
def spinner():
    a = 45
    # a big silver spoon blade, up and left of the wire
    ball((.62, .16, .98), loc=(-.38, 0, .38), rot=(0, a, 0), color=STEEL, gloss=.85, metal=.75, group="blade")
    ball((.34, .08, .64), loc=(-.42, -.14, .42), rot=(0, a, 0), color="E4F2FF", gloss=.85, metal=.4, group="blade")
    ball((.08, .05, .2), loc=(-.62, -.22, .52), rot=(0, a, 0), color=WHITE, glow=.5, group="blade")
    tube([(-.62, -.02, -.92), (.93, -.02, .93)], .085, color=GREY, group="wire")
    ring(.2, .09, loc=(1.02, 0, 1.05), color=GOLD)
    ball(.4, loc=(.1, -.16, -.12), color=RED, gloss=.75)
    for t in (-.5, .56):
        cyl(.22, .22, loc=(.1 + t * .62, -.12, -.12 + t * .79), rot=(0, 38, 0), color=GOLD)
    hook((-.64, -.04, -.76), 1.0, treble=True, r=.105)


@icon("bait-fly")
def fly():
    def feather(ang, length, w, color, y):
        # leaf shape with a notched edge, hanging from the head then swung by `ang`
        o = [(.06, 0), (-w * .55, -length * .22), (-w * .95, -length * .5), (-w * .6, -length * .56), (-w * .92, -length * .72), (-w * .15, -length),
             (w * .5, -length * .76), (w * .28, -length * .68), (w * .82, -length * .48), (w * .55, -length * .22)]
        extrude(soften(o, .09), .16, loc=(.34, y, .36), rot=(0, ang, 0), color=color, bevel=.07)
        d = (-math.sin(math.radians(ang)), -math.cos(math.radians(ang)))
        tube([(.34, y - .09, .36), (.34 + d[0] * length * .7, y - .09, .36 + d[1] * length * .7)], .03, color=CREAM)
    # a fat fan of feathers, back to front
    feather(108, 1.5, .42, BLUE, .24)
    feather(8, 1.45, .4, BLUE, .18)
    feather(86, 1.75, .46, ORANGE, .08)
    feather(32, 1.65, .44, ORANGE, .0)
    feather(59, 1.9, .5, YELLOW, -.12)
    # head: red thread wraps and a gold bead
    tube([(.2, -.16, .22), (.58, -.16, .6)], .27, color=RED)
    ring(.27, .05, loc=(.38, -.16, .4), rot=(0, -45, 90), color=YELLOW)
    ball(.34, loc=(.75, -.16, .77), color=GOLD, gloss=.8, metal=.3)
    ring(.16, .085, loc=(1.04, -.16, 1.08), color=STEEL)
    p = curve([(.45, .0, .3), (.82, .0, -.1), (.92, .0, -.62), (.68, .0, -.94), (.36, .0, -.82), (.34, .0, -.5)])
    tube(p, [.1, .1, .1, .1, .095, .05], color=STEEL)


CRANK = [(0, -1.05), (.24, -1.0), (.4, -.82), (.5, -.55), (.52, -.3), (.5, 0), (.42, .35), (.29, .68), (.16, .92), (.1, 1.05), (0, 1.1)]


@icon("bait-crankbait")
def crankbait():
    rot = (0, 56, 0)
    body(CRANK, YELLOW, rot=rot, gloss=.75, group="b")
    body(CRANK, BLUE, lo=-.28, hi=-.02, grow=1.025, rot=rot, gloss=.75)
    body(CRANK, BLUE, lo=.22, hi=.48, grow=1.035, rot=rot, gloss=.75)
    body(CRANK, BLUE, lo=.72, grow=1.05, rot=rot, gloss=.75)
    ax = np.array([math.sin(math.radians(56)), 0, math.cos(math.radians(56))])
    up = np.array([-ax[2], 0, ax[0]])
    # tail fin
    extrude(soften([(0, 0), (.42, .36), (.3, 0), (.42, -.36)], .12), .16, loc=tuple(ax * 1.03), rot=(0, -34, 0), color=BLUE, bevel=.06)
    # diving lip under the nose
    c = -ax * 1.0 - up * .38
    ball((.3, .24, .5), loc=tuple(c + np.array([0, 0, 0])), rot=(0, 20, 0), color="BDEBFF", gloss=.9)
    e = -ax * .6 + up * .14
    eye(float(e[0]), -.5, float(e[2]), .2)
    for t, sh in ((-.2, .42), (.78, .2)):
        q = ax * t - up * sh
        hook((float(q[0]), -.12, float(q[2]) - .02), .8, treble=True, r=.09, group="h%d" % int(t * 10))


POP = [(0, -.85), (.36, -.85), (.6, -1.02), (.66, -.95), (.6, -.6), (.54, -.2), (.45, .2), (.3, .62), (.14, .92), (0, 1.0)]


@icon("bait-popper")
def popper():
    rot = (0, 66, 34)
    # built standing up (mouth down), then laid over
    before = len(parts())
    lathe(POP[3:], color=WHITE, gloss=.75, group="b")
    body(POP[3:], RED, lo=-.95, hi=.0, grow=1.025, gloss=.75)
    body(POP[3:], RED, lo=.38, grow=1.035, gloss=.75)
    # the cupped mouth: a fat red lip round a dark hollow
    ring(.57, .12, loc=(0, 0, -.98), rot=(90, 0, 0), color=RED, gloss=.8)
    cyl(.5, .1, loc=(0, 0, -.99), color="9E1F1F", bevel=.04, gloss=.3)
    spin(parts()[before:], rot)
    M = np.array(Euler([math.radians(v) for v in rot]).to_matrix())
    ax = M @ np.array([0, 0, 1])
    e = -ax * .36
    eye(float(e[0]) + .06, float(e[1]) - .55, float(e[2]) + .14, .2)
    for t, sh in ((-.2, .5), (.7, .25)):
        q = ax * t
        hook((float(q[0]), float(q[1]) - .12, float(q[2]) - sh), .8, treble=True, r=.09, group="h%d" % int(t * 10))


@icon("bait-chum")
def chum():
    lathe([(0, -.9), (.72, -.9), (.8, -.82), (1.0, .35), (.88, .35), (.82, .1), (0, .1)], color=WOOD, gloss=.45)
    for r, z in ((.82, -.66), (.95, .08)):
        ring(r, .095, loc=(0, 0, z), rot=(90, 0, 0), color=GREY)
    for a in (-128, -106, -84, -62, -40):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        tube([(.84 * c, .84 * s, -.62), (.95 * c, .95 * s, .02)], .022, color=DARKWOOD)
    ball((.9, .9, .34), loc=(0, 0, .28), color=PINK, gloss=.45, group="c")
    rng = np.random.RandomState(7)
    for i in range(16):
        a, r = rng.uniform(0, 6.28), rng.uniform(.15, .74)
        x, y = r * math.cos(a), r * math.sin(a)
        ball(rng.uniform(.13, .2), loc=(x, y, .28 + .34 * math.sqrt(max(0, 1 - (r / .9) ** 2))), color=[PINK, CORAL, PINK][i % 3], group="c")
    # a wooden scoop dug into the chum: open face to the viewer, side walls, handle up to the right
    before = len(parts())
    extrude(soften([(-.4, -.45), (.4, -.45), (.46, .36), (-.46, .36)], .14), .16, color=DARKWOOD, bevel=.06, group="sc")
    tube([(-.42, -.14, -.42), (-.45, -.14, .26), (-.3, -.1, .38), (.3, -.1, .38), (.45, -.14, .26), (.42, -.14, -.42)], .095, color=SAND, group="sc")
    tube([(0, -.02, .38), (0, -.02, 1.02)], .13, color=SAND, group="sc")
    ball(.19, loc=(0, -.02, 1.07), color=SAND, group="sc")
    for x, z, r in ((-.18, -.24, .2), (.17, -.22, .22), (0, -.03, .2)):
        ball(r, loc=(x, -.14, z), color=CORAL, group="top")
    spin(parts()[before:], (0, 38, 0))
    for o in parts()[before:]:
        o.matrix_world = Matrix.Translation((.2, -.62, .66)) @ o.matrix_world


@icon("bait-jig")
def jig():
    lime, hot = "8CF02A", "E4FF3A"
    base = np.array([-.3, 0, .2])
    for i, (ang, ln, y) in enumerate([(98, 1.3, .2), (80, 1.55, .05), (62, 1.65, -.12), (44, 1.6, -.2), (26, 1.5, -.06), (8, 1.25, .14)]):
        a = math.radians(ang)
        d = np.array([math.sin(a), 0, -math.cos(a)])
        side = np.array([d[2], 0, -d[0]])
        pts = [base + [0, y, 0], base + d * ln * .45 + side * .1 + [0, y, 0], base + d * ln * .75 + [0, y, 0], base + d * ln - side * .12 + [0, y, 0]]
        tube(curve([tuple(q) for q in pts]), [.13, .13, .11, .05], color=[lime, hot][i % 2], glow=.12)
    cyl(.34, .34, loc=(-.34, -.02, .24), rot=(0, -45, 0), color=LEAF, bevel=.1)
    ball(.55, loc=(-.62, -.05, .5), color=lime, gloss=.85, glow=.22)
    eye(-.7, -.56, .58, .2)
    ring(.16, .08, loc=(-.72, 0, 1.12), color=STEEL)
    p = curve([(-.2, 0, .34), (.35, 0, .78), (.72, 0, 1.12), (1.08, 0, 1.05), (1.14, 0, .7), (.98, 0, .46)])
    tube(p, [.095, .095, .095, .095, .09, .05], color=STEEL)


@icon("bait-golden-lure")
def golden():
    a = (0, 45, 0)
    # a fat pointed spoon
    leaf = loop([(0, 1.18), (.45, .7), (.62, .05), (.42, -.65), (0, -.98), (-.42, -.65), (-.62, .05), (-.45, .7)], 8)
    extrude(leaf, .36, loc=(.14, 0, .16), rot=a, color=GOLD, bevel=.16, gloss=.8, metal=.45, group="s")
    extrude([(x * .68, z * .72 + .03) for x, z in leaf], .14, loc=(.14, -.19, .16), rot=a, color=YELLOW, bevel=.06, gloss=.8, metal=.25)
    # big red gem in a gold setting
    ball((.37, .12, .5), loc=(.14, -.29, .16), rot=a, color=ORANGE, gloss=.7, metal=.3)
    ball((.28, .18, .4), loc=(.14, -.34, .16), rot=a, color=RED, gloss=.9)
    ball((.07, .04, .12), loc=(.02, -.52, .24), rot=a, color=WHITE, glow=.6)
    ring(.2, .095, loc=(1.04, 0, 1.06), color=GOLD)
    # red feather tuft and hook
    for ang, ln in ((22, 1.0), (-20, .85), (64, .88)):
        o = [(0, 0), (-.2, -ln * .55), (0, -ln), (.2, -ln * .55)]
        extrude(loop(o, 8), .14, loc=(-.56, .14, -.54), rot=(0, ang, 0), color=RED, bevel=.06, group="t")
    ring(.16, .08, loc=(-.62, -.06, -.6), color=GOLD)
    hook((-.6, -.12, -.6), .9, color=STEEL, r=.1)


# ---- passes ----------------------------------------------------------------
@icon("pass-vip")
def vip():
    # velvet cap
    ball((.86, .86, .8), loc=(0, 0, .0), color=RED, gloss=.3, group="v")
    lathe([(.9, -.7), (1.02, -.62), (1.04, -.2), (.94, -.12), (.82, -.2), (.82, -.7)], color=GOLD, gloss=.75, metal=.35, group="g")
    ring(1.0, .1, loc=(0, 0, -.66), rot=(90, 0, 0), color=YELLOW)
    # points with balls
    for a in range(-90, 270, 60):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        extrude(soften([(-.34, -.1), (.34, -.1), (0, .66)], .07), .16, loc=(.93 * c, .93 * s, -.12), rot=(0, 0, a + 90), color=GOLD, gloss=.75, metal=.35, bevel=.05, group="g")
        ball(.15, loc=(.93 * c, .93 * s, .58), color=YELLOW, gloss=.8)
    # arches and top knob
    for yaw in (30, 150):
        c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        pts = [(.86 * math.cos(t) * c, .86 * math.cos(t) * s, .9 * math.sin(t)) for t in np.linspace(.25, math.pi - .25, 24)]
        tube(pts, .085, color=GOLD, gloss=.75, metal=.35, group="arch")
    ball(.22, loc=(0, 0, 1.0), color=GOLD, gloss=.8, metal=.35)
    ball(.12, loc=(0, 0, 1.25), color=RED, gloss=.85)
    for a, col in ((-90, RED), (-138, SKY), (-42, SKY)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        ball((.17, .1, .2), loc=(1.04 * c, 1.04 * s, -.4), rot=(0, 0, a + 90), color=col, gloss=.9)


def bigcoin(x, y, z, emblem):
    cyl(1, .3, loc=(x, y, z), rot=(90, 0, 0), color=GOLD, bevel=.1)
    ring(.8, .07, loc=(x, y - .15, z), color=YELLOW)
    if emblem:  # the anchor of the coin icon
        ring(.13, .055, loc=(x, y - .18, z + .36), color=ORANGE, group="a")
        tube([(x, y - .18, z + .2), (x, y - .18, z - .42)], .07, color=ORANGE, group="a")
        tube([(x - .22, y - .18, z + .08), (x + .22, y - .18, z + .08)], .06, color=ORANGE, group="a")
        ring(.4, .07, loc=(x, y - .18, z - .05), start=195, turn=150, color=ORANGE, group="a")


@icon("pass-2x-coins")
def coins2():
    bigcoin(.55, .35, .5, False)
    bigcoin(-.3, -.15, -.25, True)


@icon("pass-lucky-charm")
def lucky():
    half = [(0, 0), (.3, .12), (.62, .48), (.58, .92), (.28, 1.02), (0, .8), (-.28, 1.02), (-.58, .92), (-.62, .48), (-.3, .12)]
    leaf = loop(half, 7)
    big = [(x * 1.13, z * 1.13 - .03) for x, z in leaf]
    for a in (45, 135, 225, 315):
        extrude(big, .26, loc=(0, .06, 0), rot=(0, a, 0), color=GOLD, bevel=.09, gloss=.75, metal=.35, group="rim")
    for a in (45, 135, 225, 315):
        extrude(leaf, .28, loc=(0, -.1, 0), rot=(0, a, 0), color=GREEN, bevel=.12, gloss=.7)
        r = math.radians(a)
        tube([(0, -.27, 0), (.6 * math.sin(r), -.27, .6 * math.cos(r))], .035, color=LEAF)
    ball(.14, loc=(0, -.26, 0), color=YELLOW, gloss=.8)
    tube(curve([(.02, .1, -.5), (.02, .1, -1.0), (.2, .1, -1.32), (.45, .1, -1.45)]), .12, color=LEAF)


@icon("pass-auto-collect")
def magnet():
    before = len(parts())
    u = [(.72 * math.cos(t), 0, .72 * math.sin(t)) for t in np.linspace(0, math.pi, 30)]
    tube([(.72, 0, -.45)] + u + [(-.72, 0, -.45)], .31, color=RED, gloss=.7, group="m")
    for x in (-.72, .72):
        cyl(.34, .48, loc=(x, 0, -.82), color=STEEL, bevel=.08, gloss=.75, metal=.5)
    spin(parts()[before:], (0, 45, 0))
    # two coins flying into the poles
    for x, z, r in ((-.95, -.42, .45), (-.22, -1.12, .4)):
        cyl(r, .18, loc=(x, -.25, z), rot=(90, 0, 0), color=GOLD, bevel=.07)
        ring(r * .62, .055, loc=(x, -.35, z), color=ORANGE)


@icon("pass-bigger-bag")
def bag():
    ring(.34, .11, loc=(0, .1, .86), color=NAVY, start=0, turn=180)
    box((1.8, .95, 1.85), loc=(0, 0, -.1), color=BLUE, bevel=.45, gloss=.4)
    for x in (-.92, .92):
        box((.34, .66, .9), loc=(x, .02, -.52), color=NAVY, bevel=.15, gloss=.4)
    box((1.88, 1.04, .8), loc=(0, -.02, .47), color=SKY, bevel=.33, gloss=.45)
    box((1.24, .3, .68), loc=(0, -.54, -.6), color=NAVY, bevel=.14, gloss=.4)
    box((.3, .14, .66), loc=(0, -.57, .2), color=DARKWOOD, bevel=.05)
    extrude(rect(.52, .44, .1), .16, loc=(0, -.66, .08), holes=[rect(.24, .17, .04)], color=GOLD, bevel=.05, gloss=.8, metal=.4)
    tube([(0, -.75, .19), (0, -.75, .03)], .04, color=GOLD)


@icon("pass-fast-reel")
def reel():
    # foot and stem
    box((1.25, .34, .24), loc=(.1, .15, 1.12), color=NAVY, bevel=.11)
    tube([(.1, .15, 1.05), (.25, .12, .55), (.35, .1, .1)], .15, color=NAVY, group="s")
    ball((.62, .45, .58), loc=(.36, .08, -.08), color=BLUE, gloss=.75, group="s")
    # spool, facing forward and left
    before = len(parts())
    cyl(.78, .16, loc=(0, 0, .34), color=GOLD, bevel=.06, gloss=.8, metal=.35)
    cyl(.58, .52, loc=(0, 0, .02), color=SKY, bevel=.04)
    for z in (-.1, .1):
        ring(.575, .03, loc=(0, 0, z), rot=(90, 0, 0), color=WHITE)
    cyl(.78, .16, loc=(0, 0, -.3), color=GOLD, bevel=.06, gloss=.8, metal=.35)
    cyl(.26, .2, loc=(0, 0, .48), color=BLUE, bevel=.07)
    spin(parts()[before:], (90, 0, -38))
    spin(parts()[before:], (0, 0, 0))
    for o in parts()[before:]:
        o.matrix_world = Matrix.Translation((-.34, -.42, -.12)) @ o.matrix_world
    # crank and knob
    tube([(.6, -.3, -.1), (1.02, -.45, -.55), (1.05, -.5, -.82)], .11, color=STEEL, gloss=.75, metal=.4)
    cyl(.22, .5, loc=(1.05, -.55, -.98), rot=(0, 72, 0), color=GOLD, bevel=.18, gloss=.75)
    ball(.2, loc=(.6, -.38, -.1), color=GOLD, gloss=.8)


@icon("pack-starter")
def starter():
    # things standing in the crate
    tube([(-.3, .25, .1), (.95, .2, 1.45)], .09, color=NAVY)
    tube([(-.05, .25, .37), (.3, .22, .75)], .15, color=DARKWOOD)
    ring(.1, .055, loc=(.99, .2, 1.49), color=GOLD)
    cyl(.46, .16, loc=(-.52, .1, .62), rot=(90, 0, -8), color=GOLD, bevel=.06)
    ring(.3, .05, loc=(-.53, .0, .62), color=ORANGE)
    ball((.27, .24, .46), loc=(.22, -.1, .66), rot=(0, 28, 0), color=SKY, gloss=.8)
    ball((.28, .25, .15), loc=(.34, -.1, .89), rot=(0, 28, 0), color=WHITE, group="lw")
    ball(.08, loc=(.3, -.34, .76), color=DARK)
    # crate
    box((2.0, 1.1, 1.05), loc=(0, 0, -.28), color=WOOD, bevel=.08, gloss=.4)
    for z in (-.72, .2):
        box((2.12, 1.22, .24), loc=(0, 0, z), color=DARKWOOD, bevel=.08, gloss=.4)
    # red band and bow
    box((.26, 1.26, 1.2), loc=(0, 0, -.27), color=RED, bevel=.05)
    for d in (-1, 1):
        extrude(loop([(0, 0), (d * .3, .3), (d * .66, .26), (d * .7, -.12), (d * .36, -.22)], 7), .24, loc=(0, -.74, .14), color=RED, bevel=.1, group="bow")
        extrude(soften([(d * .02, 0), (d * .42, -.56), (d * .24, -.52), (d * .1, -.66), (-d * .06, -.05)], .04), .12, loc=(0, -.7, .08), color=RED, bevel=.04, group="tail")
    ball((.19, .18, .19), loc=(0, -.88, .13), color=CORAL)


def bottle(liquid):
    glass = "CFF3FF"
    ball((1.0, .82, .95), loc=(0, 0, -.2), color=liquid, gloss=.85, glow=.06)
    lathe([(.42, .6), (.4, 1.02)], color=glass, gloss=.85, group="neck")
    ring(.43, .1, loc=(0, 0, 1.05), rot=(90, 0, 0), color=glass, gloss=.85, group="neck")
    lathe([(0, 1.08), (.3, 1.08), (.37, 1.5), (.3, 1.56), (0, 1.56)], color=WOOD, gloss=.25, bevel=.05)
    ring(.45, .075, loc=(0, 0, .72), rot=(90, 0, 0), color=ROPE)
    ball((.17, .06, .09), loc=(-.52, -.62, .34), rot=(0, -42, -35), color=WHITE, glow=.5)
    ball((.07, .05, .07), loc=(-.7, -.56, .08), color=WHITE, glow=.5)
    # paper label
    cyl(.6, .2, loc=(.04, -.78, -.24), rot=(90, 0, 0), color=CREAM, bevel=.08)


@icon("boost-luck")
def luck():
    bottle(GREEN)
    half = [(0, 0), (.16, .06), (.24, .26), (.14, .4), (0, .28), (-.14, .4), (-.24, .26), (-.16, .06)]
    leaf = [(x, z) for x, z in loop(half, 6)]
    for a in (45, 135, 225, 315):
        extrude(leaf, .12, loc=(.04, -.9, -.2), rot=(0, a, 0), color=LEAF, bevel=.04, group="c")
    tube([(.04, -.92, -.24), (.14, -.92, -.62)], .045, color=LEAF, group="c")


@icon("boost-weight")
def weight():
    bottle(ORANGE)
    # a scale weight: fat trapezoid with a ring handle
    extrude(soften([(-.4, -.55), (.4, -.55), (.27, .02), (-.27, .02)], .08), .2, loc=(.04, -.92, -.04), color=DARK, bevel=.07, group="k")
    ring(.15, .065, loc=(.04, -.92, .09), color=DARK, group="k")


if __name__ == "__main__":
    main()
