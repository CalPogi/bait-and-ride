from iconkit import *

# ---------------------------------------------------------------- rods
PATH = [(-.72, -.74), (-.2, -.14), (.36, .46), (.98, .8)]
POLE = curve([(x, 0, z) for x, z in PATH])
TIP = (.98, .8)

def at(t):
    """Point on the pole (0 = handle end, 1 = tip), its direction and its back (up-left) normal."""
    i = min(int(t * (len(POLE) - 1)), len(POLE) - 2); f = t * (len(POLE) - 1) - i
    a, b = np.array(POLE[i]), np.array(POLE[i + 1]); d = (b - a) / np.linalg.norm(b - a)
    return a + (b - a) * f, d, np.array((-d[2], 0, d[0]))

def off(t, out=0, front=0):
    p, d, n = at(t); q = p + n * out; return (q[0], -front, q[2])

def angle(t):
    d = at(t)[1]; return math.degrees(math.atan2(d[2], d[0]))

def band(t, color, r=.21, w=.13):
    p, d, n = at(t)
    tube([tuple(p - d * w / 2), tuple(p + d * w / 2)], r, color=color)

def rad(t): return float(np.interp(t, [0, .5, 1], [.21, .175, .13]))

def base(pole, grip, cap, reel=None, hub=None, lure="bobber", lc=RED, lc2=WHITE, line=WHITE, custom_reel=None, tip=None, radii=(.21, .175, .13)):
    tube(POLE, list(radii), color=pole, group="pole")
    tube([(-1.03, 0, -1.07), (-.66, 0, -.66)], .27, color=grip)
    tube([(-1.09, 0, -1.135), (-1.0, 0, -1.04)], .3, color=cap)
    # reel
    tube([(-.22, 0, -.14), (.02, -.08, -.45)], .11, color=cap)
    if custom_reel: custom_reel()
    else:
        cyl(.43, .3, loc=(.06, -.14, -.52), rot=(90, 0, 0), color=reel, bevel=.1)
        cyl(.22, .2, loc=(.06, -.34, -.52), rot=(90, 0, 0), color=hub, bevel=.08)
        tube([(.06, -.45, -.52), (.3, -.47, -.72)], .07, color=cap, group="crank")
        ball(.13, loc=(.31, -.48, -.73), color=cap, group="crank")
    # line and what hangs on it
    x, z = tip or TIP
    tube(curve([(x, -.05, z), (x + .14, -.05, z - .25), (x + .12, -.05, z - .7)]), .045, color=line, group="line")
    bx, bz = x + .12, z - .9
    if lure == "bobber":
        ball((.23, .23, .25), loc=(bx, -.05, bz), color=lc2, group="bob")
        lathe([(.24 * math.cos(a), .262 * math.sin(a)) for a in np.linspace(0, math.pi / 2, 12)], loc=(bx, -.05, bz), color=lc, group="bob2")
    elif lure == "gem":
        extrude(soften([(0, .3), (.21, 0), (0, -.3), (-.21, 0)], .06), .22, loc=(bx, -.05, bz), color=lc)
    elif lure == "drop":
        ball(.22, loc=(bx, -.05, bz), color=lc)
    elif lure == "bolt":
        extrude(bolt(.34), .18, loc=(bx, -.08, bz - .02), color=lc, bevel=.05)

def leaf(loc, ang, s=1, color=GREEN):
    o = [(0, 0), (.25, .2), (.55, .2), (.85, 0), (.55, -.2), (.25, -.2)]
    extrude(loop([(x * s, z * s) for x, z in o]), .12, loc=loc, rot=(0, -ang, 0), color=color, bevel=.05)

@icon("rod-bamboo")
def bamboo():
    base("9BD63C", ROPE, DARKWOOD, reel=WOOD, hub=CREAM)
    for t in (.22, .52, .8): band(t, LEAF, rad(t) + .05, .07)
    p = off(.54, .12, .05)
    leaf(p, 140, .9, GREEN); leaf(p, 92, .72, LEAF)

@icon("rod-driftwood")
def driftwood():
    base(WOOD, ROPE, DARKWOOD, reel=DARKWOOD, hub=ROPE, lc=ORANGE, lc2=CREAM, line=CREAM, radii=(.22, .2, .15))
    # one forked twig stub and a knot
    a = off(.5, .05); b = off(.56, .42); c = off(.68, .6)
    tube([a, b, c], [.15, .12, .1], color=WOOD, group="pole")
    tube([b, (b[0] - .3, 0, b[2] + .04)], [.11, .085], color=WOOD, group="pole")
    for q in (c, (b[0] - .3, 0, b[2] + .04)): ball((.09, .09, .09), loc=(q[0], -.05, q[2]), color=CREAM)
    ball((.12, .06, .08), loc=off(.3, .02, .18), rot=(0, -angle(.3), 0), color=DARKWOOD)
    for t in (.04, .11): band(t + .03, ROPE, .25, .07)

@icon("rod-fiberglass")
def fiberglass():
    base(BLUE, WHITE, BLUE, reel=WHITE, hub=BLUE, lc=BLUE, lc2=WHITE)
    for t in (.2, .3): band(t, WHITE, rad(t) + .025, .07)
    # two small steel line guides: short feet with narrow loops, seen almost side on
    for t in (.52, .84):
        p, d, n = at(t)
        foot = p + n * rad(t) * .7; mid = p + n * (rad(t) + .25)
        tube([tuple(foot), tuple(p + n * (rad(t) + .08))], .07, color=GREY, group=f"g{t}")
        pts = [tuple(mid + n * .17 * math.sin(a) + d * .095 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 40, endpoint=False)]
        tube(pts, .06, color=GREY, closed=True, group=f"g{t}")

def branch(t, h, lean, color):
    a = np.array(off(t, .05)); n = at(t)[2]; d = at(t)[1]
    m = a + n * h * .55 + d * lean * .3; e = a + n * h + d * lean
    tube([tuple(a), tuple(m), tuple(e)], [.13, .11, .095], color=color, group="c")
    s = m - d * .28 + n * .2
    tube([tuple(m), tuple(s)], [.1, .085], color=color, group="c")
    s2 = m + d * .3 + n * .1
    tube([tuple(m), tuple(s2)], [.095, .085], color=color, group="c")

@icon("rod-coral")
def coral():
    base(CORAL, TEAL, ORANGE, reel=ORANGE, hub=CREAM, lure="drop", lc=PINK)
    branch(.36, .56, -.05, CORAL)
    branch(.74, .5, .12, CORAL)

@icon("rod-carbon")
def carbon():
    base("332E3D", "332E3D", RED, reel=RED, hub="332E3D", lure="gem", lc=RED, line=STEEL, radii=(.2, .17, .12))
    for t in (.2, .9): band(t, RED, rad(t) + .025, .1)
    # two swept blades on the back
    for t, s in [(.46, 1), (.7, .82)]:
        p = off(t, .08)
        o = [(-.26, 0), (.26, 0), (-.5, .56)]
        extrude(soften([(x * s, z * s) for x, z in o], .03), .16, loc=p, rot=(0, -angle(t), 0), color=RED, bevel=.04)
    for z0 in (-.95, -.82):
        tube([(z0 - .1, -.25, z0 + .11), (z0 + .1, -.25, z0 - .1)], .035, color=RED)

def scallop(r):
    pts = [(0, -.62 * r)]
    for i in range(6):
        for u in np.linspace(0, 1, 8):
            a = math.radians(170 - (i + u) * 160 / 6); k = 1 + .14 * math.sin(math.pi * u)
            pts.append((r * k * math.cos(a), r * k * math.sin(a) - .1 * r))
    return pts

def shell_reel():
    c = (.08, -.16, -.55)
    extrude(scallop(.52), .26, loc=c, color="FF9CC4", bevel=.08)
    for a in (-48, 0, 48):
        q = math.radians(a)
        tube([(c[0], c[1] - .14, c[2] - .25), (c[0] + .42 * math.sin(q), c[1] - .14, c[2] - .1 + .44 * math.cos(q))], .04, color=WHITE)
    box((.42, .34, .17), loc=(c[0], c[1], c[2] - .34), color=GOLD, bevel=.07)

@icon("rod-pearl")
def pearl():
    base(WHITE, "FF9CC4", GOLD, custom_reel=shell_reel, lure="drop", lc=PEARL, line=PEARL)
    for t, r in [(.3, .2), (.52, .23), (.74, .2), (.95, .17)]:
        ball(r, loc=off(t, rad(t) + r * .55), color="FFD9EC", gloss=.85)
    for t in (.14, .63): band(t, GOLD, rad(t) + .025, .07)

@icon("rod-trident")
def trident():
    tipx = off(.9)
    base(TEAL, GOLD, TEAL, reel=GOLD, hub=TEAL, lure="gem", lc=SKY, tip=(tipx[0] + .02, tipx[2] - .08))
    for t in (.24, .55): band(t, GOLD, rad(t) + .03, .1)
    # trident head, drawn pointing up then turned along the pole
    n0 = len(parts())
    tube(curve([(-.45, 0, .62), (-.44, 0, .2), (-.3, 0, .03), (0, 0, -.02), (.3, 0, .03), (.44, 0, .2), (.45, 0, .62)]), .11, color=GOLD, group="t")
    tube([(0, 0, -.2), (0, 0, .76)], .12, color=GOLD, group="t")
    for x, z in [(-.45, .66), (0, .82), (.45, .66)]:
        extrude(soften([(-.19, -.1), (0, .36), (.19, -.1), (0, -.02)], .03), .2, loc=(x, 0, z), color=GOLD, bevel=.05, group="t")
    ball(.11, loc=(0, -.12, 0), color=SKY)
    p, d, n = at(1)
    head = parts()[n0:]
    bpy.context.view_layer.update()
    m = Matrix.Translation((p[0], 0, p[2])) @ Euler((0, math.radians(90 - 45), 0)).to_matrix().to_4x4()
    for o in head: o.matrix_world = m @ o.matrix_world

@icon("rod-storm")
def storm():
    base(NAVY, NAVY, YELLOW, reel=NAVY, hub=YELLOW, lure="drop", lc=SKY, line=SKY)
    for t in (.24, .86): band(t, YELLOW, rad(t) + .025, .09)
    p = off(.56, .42, .02)
    extrude(soften([(x * .76, z * .76) for x, z in [(.02, 1), (-.62, -.02), (-.14, -.02), (-.3, -1), (.6, .24), (.08, .24), (.55, 1)]], .05), .26, loc=p, rot=(0, 14, 0), color=YELLOW, bevel=.07)

def eye_reel():
    c = (.08, -.16, -.54)
    cyl(.47, .3, loc=c, rot=(90, 0, 0), color="6E35C4", bevel=.12)
    ball((.34, .15, .34), loc=(c[0], c[1] - .14, c[2]), color=YELLOW, gloss=.75)
    ball((.075, .06, .27), loc=(c[0], c[1] - .28, c[2]), color=INK, group="pupil")
    ball(.06, loc=(c[0] - .12, c[1] - .31, c[2] + .12), color=WHITE)

@icon("rod-leviathan")
def leviathan():
    base(PURPLE, "6E35C4", TEAL, custom_reel=eye_reel, lure="gem", lc=TEAL, radii=(.23, .2, .14))
    for t, s in [(.2, .78), (.4, 1), (.6, .96), (.79, .84), (.96, .66)]:
        p = off(t, rad(t) - .04)
        o = [(-.22, 0), (.22, 0), (-.2, .48)]
        extrude(soften([(x * s, z * s) for x, z in o], .04), .18, loc=p, rot=(0, -angle(t), 0), color="2EE6C8", bevel=.05)

def blossom(loc, r, color="FFC2DC", spin_=0):
    for i in range(5):
        a = math.radians(90 + spin_ + 72 * i)
        ball((r * .56, r * .24, r * .56), loc=(loc[0] + r * .56 * math.cos(a), loc[1], loc[2] + r * .56 * math.sin(a)), color=color)
    ball(r * .28, loc=(loc[0], loc[1] - r * .25, loc[2]), color=YELLOW)

@icon("rod-sakura")
def sakura():
    base("F0609A", DARKWOOD, PINK, reel=PINK, hub="FFC2DC", lure="drop", lc="F0609A", line=CREAM)
    blossom(off(.4, .3, .15), .37)
    blossom(off(.82, .24, .12), .33, spin_=30)
    blossom((.06, -.5, -.52), .24, color=WHITE)

FLAME = [(0, -.3), (.26, -.14), (.24, .12), (.1, .24), (.08, .08), (0, .28), (-.2, .56), (-.14, .22), (-.28, .06), (-.24, -.18)]

@icon("rod-magma")
def magma():
    rock = "4B2E38"
    base(rock, rock, ORANGE, reel=rock, hub=YELLOW, lure="drop", lc=ORANGE, line=ORANGE, radii=(.29, .27, .19))
    # two fat flames on the back: orange with a yellow heart
    for t, s, a in [(.38, 1.8, 20), (.75, 1.55, 10)]:
        p = off(t, rad(t) + .24 * s)
        g = f"fl{t}"
        extrude(loop([(x * s * 1.15, z * s) for x, z in FLAME], 6), .24, loc=(p[0], .04, p[2]), rot=(0, -a, 0), color="FF6A10", glow=.45, bevel=.08, group=g)
        extrude(loop([(x * s * .68, z * s * .62) for x, z in FLAME], 6), .16, loc=(p[0] + .02, -.14, p[2] - .08 * s), rot=(0, -a, 0), color=YELLOW, glow=.75, bevel=.05, group=g)
    # wide glowing lava cracks along the pole
    pts = [off(t, k * rad(t), rad(t) * .9) for t, k in [(.08, -.1), (.22, .6), (.36, -.55), (.5, .55), (.64, -.55), (.78, .5), (.94, -.1)]]
    tube(pts, [.12, .14, .14, .14, .13, .11, .075], color="FFAA0C", glow=.8, group="crack")
    tube([(-1.0, -.3, -.93), (-.86, -.3, -.96), (-.82, -.3, -.77), (-.68, -.3, -.76)], .1, color="FFAA0C", glow=.8, group="crack")

def planet_reel():
    c = np.array((.08, -.2, -.55))
    ball(.4, loc=tuple(c), color=ORANGE)
    ball((.405, .405, .09), loc=(c[0], c[1], c[2] + .17), color=YELLOW, group="stripe")
    m = Euler((math.radians(22), math.radians(-18), 0)).to_matrix()
    pts = [tuple(c + np.array(m @ Vector((.6 * math.cos(a), .6 * math.sin(a), 0)))) for a in np.linspace(0, 2 * math.pi, 64, endpoint=False)]
    tube(pts, .075, color="5CE1FF", closed=True)

@icon("rod-galaxy")
def galaxy():
    deep = "3D2391"
    base(deep, deep, PINK, custom_reel=planet_reel, lure="gem", lc=PINK, line="B9A4FF", tip=(.93, .72))
    for t in (.22, .6): band(t, PINK, rad(t) + .025, .08)
    for t, k in [(.34, .3), (.47, -.25), (.75, .2)]:
        ball(.055, loc=off(t, rad(t) * k, rad(t) * .95), color=WHITE, glow=.6)
    extrude(star(.46, .5, soft=.1), .24, loc=(1.02, -.12, .9), rot=(0, 12, 0), color=YELLOW, bevel=.08, glow=.15)


# ---------------------------------------------------------------- tanks
GLASS, FOAM, DEEP = "5FD4F2", "C9F4FF", "2490D6"

def sprig(x, z, h, color, y, s=1):
    """A fat simple coral: a short trunk that fans out into forked arms with knob tips."""
    g = f"cor{x}{z}"; k = h * .9
    def arm(pts, r=.075):
        P = [(x + a * k, y, z + b * h) for a, b in pts]
        tube(curve(P), r * s, color=color, group=g)
        ball(r * 1.3 * s, loc=P[-1], color=color, group=g)
    tube([(x, y, z), (x, y, z + h * .3)], .115 * s, color=color, group=g)
    arm([(0, .22), (-.3, .46), (-.54, .72)], .085)
    arm([(-.3, .46), (-.24, .82)])
    arm([(0, .22), (.04, .62), (-.02, 1.0)], .085)
    arm([(0, .24), (.32, .42), (.56, .62)], .085)
    arm([(.32, .42), (.3, .76)])

def weed(x, z, h, color, y, r=.1):
    tube(curve([(x, y, z), (x - .1, y, z + h * .33), (x + .1, y, z + h * .66), (x - .02, y, z + h)]), [r * 1.15, r, r * .85], color=color)

def fish(x, y, z, s=1):
    ball((.23 * s, .11 * s, .17 * s), loc=(x, y, z), color=ORANGE, group="f")
    extrude(soften([(0, 0), (.2, .17), (.2, -.17)], .04), .09, loc=(x + .17 * s, y, z), color=ORANGE, bevel=.03, group="f")
    ball(.045 * s, loc=(x - .1 * s, y - .11 * s, z + .04 * s), color=INK)

def glint(x, z, h, y):
    tube([(x, y, z), (x, y, z - h)], .055, color=FOAM, group="g")
    ball(.055, loc=(x, y, z - h - .18), color=FOAM, group="g")

def block(w, h, water=GLASS, d=.9):
    """Solid water with a lighter surface band and a sand floor. Spans x -w/2..w/2, z 0..h. Front face at y = -d/2."""
    box((w, d, h), loc=(0, 0, h / 2), color=water, bevel=.1)
    box((w + .015, d + .015, .15), loc=(0, 0, h - .16), color=FOAM, bevel=.05)
    box((w + .05, d + .05, .3), loc=(0, 0, .15), color=SAND, bevel=.1)

@icon("tank-1-fishbowl")
def t1():
    R = 1.0
    def prof(r, a0, a1): return [(r * math.cos(a), r * math.sin(a)) for a in np.linspace(a0, a1, 24)]
    top = math.asin(.74)
    lathe([(0, -.88)] + prof(R, math.asin(-.88), top) + [(0, .74)], color=GLASS)
    lathe([(0, -.9)] + prof(R * 1.015, math.asin(-.89), math.asin(-.52)) + [(0, -.515)], color=SAND)
    lathe([(.62, .7), (.8, .7), (.82, .84), (.76, .93), (.64, .93), (.6, .84), (.62, .7)], color=BLUE)
    weed(-.42, -.55, .66, GREEN, -.9, .09)
    fish(.22, -1.05, .02, 1.15)
    tube(curve([(-.72, -.66, .36), (-.84, -.55, .05), (-.76, -.62, -.2)]), .06, color=FOAM)

@icon("tank-2-small")
def t2():
    w, h = 1.7, 1.45
    block(w, h)
    for z in (-.04, h + .03): box((w + .16, 1.06, .2), loc=(0, 0, z), color=STEEL, bevel=.08)
    weed(-.45, .28, .72, GREEN, -.5, .11)
    fish(.22, -.55, .72, 1.1)
    glint(-.67, 1.12, .34, -.47)

@icon("tank-3-big")
def t3():
    # wide and plain: wooden rim, one plant, one fish
    w, h = 2.9, 1.45
    block(w, h)
    box((w + .22, 1.12, .32), loc=(0, 0, -.1), color=WOOD, bevel=.1)
    box((w + .22, 1.12, .3), loc=(0, 0, h + .09), color=WOOD, bevel=.1)
    weed(-.85, .18, 1.02, GREEN, -.52, .15)
    fish(.38, -.55, .72, 1.5)
    glint(-1.24, 1.08, .34, -.47)

@icon("tank-4-reef")
def t4():
    # taller, gold corners, crowded with big red and purple corals
    w, h = 2.4, 2.15
    block(w, h)
    for z in (-.1, h + .1): box((w + .22, 1.12, .32), loc=(0, 0, z), color=WOOD, bevel=.1)
    for x in (-w / 2 - .03, w / 2 + .03):
        box((.2, 1.06, h + .1), loc=(x, 0, h / 2), color=GOLD, bevel=.07, gloss=.75)
        for z in (-.1, h + .1): box((.48, 1.22, .48), loc=(x, 0, z), color=GOLD, bevel=.14, gloss=.75)
    sprig(-.52, .26, 1.4, RED, -.54, 1.4)
    sprig(.54, .26, 1.08, PURPLE, -.57, 1.4)
    fish(.46, -.56, 1.68, 1.1)
    glint(-.92, 1.82, .26, -.47)

@icon("tank-5-deep")
def t5():
    w, h = 2.15, 2.25
    block(w, h, water=DEEP)
    wood = DARKWOOD
    for x in (-w / 2 - .05, w / 2 + .05): box((.26, 1.08, h + .2), loc=(x, 0, h / 2), color=wood, bevel=.1)
    for z in (-.12, h + .1): box((w + .46, 1.16, .34), loc=(0, 0, z), color=wood, bevel=.12)
    for x in (-w / 2 - .05, w / 2 + .05):
        for z in (.26, h - .26):
            for dz in (-.08, .08): box((.33, 1.14, .14), loc=(x, 0, z + dz), color=ROPE, bevel=.06)
    # lantern on top
    box((.66, .5, .12), loc=(0, 0, h + .33), color=GOLD, bevel=.05)
    box((.48, .4, .42), loc=(0, 0, h + .58), color=YELLOW, glow=.8, bevel=.08)
    lathe([(0, h + .76), (.42, h + .76), (.2, h + .98), (0, h + 1.0)], color=GOLD, bevel=.04)
    ring(.13, .055, loc=(0, 0, h + 1.08), color=GOLD)
    sprig(-.42, .28, .98, PINK, -.52, 1.05)
    sprig(.42, .28, .7, PURPLE, -.53)
    weed(.66, .28, 1.3, GREEN, -.47)
    fish(.1, -.56, 1.52)
    glint(-.68, 1.85, .38, -.47)

@icon("tank-6-dome")
def t6():
    R, H = 1.75, 2.15
    lathe([(0, 0)] + [(R * math.cos(a), H * math.sin(a)) for a in np.linspace(0, math.pi / 2, 30)], color=GLASS)
    lathe([(0, 0), (R * 1.012, 0), (R * .985, .3), (0, .34)], color=SAND)
    # low gold base
    lathe([(0, -.34), (1.86, -.34), (1.92, -.2), (1.9, -.02), (1.8, .06), (0, .06)], color=GOLD, gloss=.7, bevel=.03)
    ring(1.9, .055, loc=(0, 0, -.15), rot=(90, 0, 0), color=RED)
    # knob on top
    lathe([(0, H - .03), (.52, H - .06), (.46, H + .13), (.2, H + .22), (0, H + .23)], color=GOLD, bevel=.03)
    ball(.23, loc=(0, 0, H + .4), color=GOLD, gloss=.75)
    sprig(-.82, .3, .94, PINK, -1.62, 1.35)
    sprig(.72, .3, .74, PURPLE, -1.65, 1.25)
    weed(1.24, .3, .98, GREEN, -1.3, .12)
    for x, z, r in [(-.18, .42, .22), (.17, .4, .18), (0, .58, .16)]: ball(r, loc=(x, -1.74, z), color=YELLOW)
    fish(.1, -1.6, 1.4, 1.6)
    tube(curve([(-1.32, -1.0, 1.0), (-1.1, -1.0, 1.55), (-.68, -1.02, 1.9)]), .08, color=FOAM)

if __name__ == "__main__": main()
