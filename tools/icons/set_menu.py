"""Menu and social icons."""
from iconkit import *
from iconkit import extrude as _extrude, _mesh, _done
from scipy.ndimage import gaussian_filter1d

def _even(pts, sigma, step=.015):
    """Evenly spaced, rounded outline: a corner tighter than the bevel makes the kit's extrude fold over itself."""
    p = np.array(pts, float); p = np.vstack([p, p[:1]])
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    t = np.linspace(0, d[-1], max(24, int(d[-1] / step)), endpoint=False)
    q = np.c_[np.interp(t, d, p[:, 0]), np.interp(t, d, p[:, 1])]
    return [tuple(v) for v in gaussian_filter1d(q, sigma / (d[-1] / len(t)), axis=0, mode="wrap")]

def extrude(outline, depth=.3, loc=(0, 0, 0), rot=(0, 0, 0), color=YELLOW, bevel=.08, holes=(), gloss=.55, group=None):
    """Like the kit's, but a solid prism with a bevel modifier: the curve bevel left dents and slits in these shapes."""
    bevel = min(bevel, depth * .45); s = max(.012, bevel * .9)
    if holes: return _extrude(_even(outline, s), depth, loc, rot, color, bevel, holes=[_even(h, s) for h in holes], gloss=gloss, group=group)
    p = _even(outline, s, .025); n = len(p)
    v = [(x, y, z) for y in (-depth / 2, depth / 2) for x, z in p]
    f = [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    return _done(_mesh(v, f), color, gloss, 0, 0, 1, loc, rot, bevel, 5, True, group)

def fish(x, y, z, s, color, eye=True, group="f", d=.14):
    """A chunky side-view fish, nose to the left."""
    extrude(soften([(.28, 0), (.66, .36), (.58, 0), (.66, -.36)], .09) if s == 1 else
            [(s * a, s * b) for a, b in soften([(.28, 0), (.66, .36), (.58, 0), (.66, -.36)], .09)], d * 1.4 * s, loc=(x, y, z), color=color, bevel=.06 * s, group=group)
    ball((.48 * s, d * s, .32 * s), loc=(x - .06 * s, y, z), color=color, group=group)
    if eye: ball(.075 * s, loc=(x - .3 * s, y - d * s * .8, z + .08 * s), color=INK)

@icon("ui-index")
def index():
    # cover, then two pages that rise to the spine
    extrude(soften([(-1.25, -.8), (-.1, -.92), (.1, -.92), (1.25, -.8), (1.25, .82), (.1, .72), (-.1, .72), (-1.25, .82)], .12), .34, loc=(0, .12, 0), color=DARKWOOD, bevel=.1)
    for s in (-1, 1):
        p = [(0, -.74), (s * .5, -.6), (s * 1.08, -.66), (s * 1.08, .72), (s * .55, .86), (0, .66)]
        extrude(soften(p, .1), .3, loc=(0, -.1, 0), color=CREAM, bevel=.08)
    for z in (.4, .05, -.3): tube([(-.82, -.27, z + .03), (-.3, -.27, z)], .07, color=DARKWOOD)
    fish(.52, -.27, .08, .72, BLUE)
    extrude(soften([(-.17, 0), (.17, 0), (.17, -.62), (0, -.46), (-.17, -.62)], .04), .14, loc=(.3, -.2, -.6), color=BLUE, bevel=.05)

@icon("ui-daily")
def daily():
    box((1.9, .5, 1.75), color=CREAM, bevel=.16)
    box((1.96, .56, .55), loc=(0, 0, .68), color=RED, bevel=.16)
    for x in (-.5, .5): cyl(.11, .5, loc=(x, -.05, 1.0), color=STEEL)
    extrude(soften([(-.55, 0), (-.35, .2), (-.12, -.05), (.4, .5), (.6, .3), (-.12, -.45)], .07), .22, loc=(0, -.32, -.27), color=GREEN)

@icon("ui-rewards")
def rewards():
    box((1.7, 1.2, 1.15), loc=(0, 0, -.3), color=RED, bevel=.1)
    box((1.92, 1.4, .42), loc=(0, 0, .42), color=RED, bevel=.12)
    box((.36, 1.26, 1.16), loc=(0, 0, -.3), color=GOLD, bevel=.05, group="r")
    box((.38, 1.46, .44), loc=(0, 0, .43), color=GOLD, bevel=.05, group="r")
    for s in (-1, 1):
        p = curve([(0, -.2, .68), (s * .35, -.2, 1.2), (s * .72, -.2, 1.15), (s * .66, -.2, .76), (0, -.2, .7)])
        tube(p, .13, color=GOLD, group=f"b{s}")
    ball((.22, .22, .2), loc=(0, -.25, .73), color=YELLOW)

@icon("ui-pets")
def pets():
    lathe([(0, -1)] + [(.82 * math.sin(t) * (1 + .16 * math.cos(t)), -math.cos(t) * 1.02) for t in np.linspace(.08, math.pi - .08, 30)] + [(0, 1.02)], color=CREAM)
    def on(x, z):
        k = math.acos(max(-1, min(1, -z / 1.02))); R = .82 * math.sin(k) * (1 + .16 * math.cos(k))
        return -math.sqrt(max(.01, R * R - x * x))
    for x, z, r in [(-.3, .5, .19), (.33, .62, .13), (-.42, -.43, .23), (.24, -.55, .2), (.6, -.12, .13)]:
        y = on(x, z)
        ball((r, .07, r), loc=(x, y + .02, z), rot=(-z * 30, 0, math.degrees(math.atan2(x, -y))), color=TEAL, group="s")
    xs = [-.78, -.52, -.26, 0, .26, .52, .78]; zs = [.0, .22, -.04, .22, -.04, .22, .02]
    pts = []
    for i in range(len(xs) - 1):
        for t in np.linspace(0, 1, 8, endpoint=False):
            x = xs[i] + (xs[i + 1] - xs[i]) * t; z = zs[i] + (zs[i + 1] - zs[i]) * t
            pts.append((x, on(x, z) - .005, z))
    tube(pts, .05, color=DARKWOOD)

@icon("ui-rebirth")
def rebirth():
    for i, s in enumerate((20, 200)):
        extrude(arc_arrow(r=1.0, w=.36, start=s, turn=118, head=.44), .42, color=CORAL, bevel=.065)
    extrude(star(.52, .56), .3, loc=(0, -.05, 0), color=GOLD, bevel=.07)

@icon("ui-store")
def store():
    extrude(soften([(-.95, -1), (.95, -1), (.76, .55), (-.76, .55)], .16), .7, color=PURPLE, bevel=.18)
    for x, y in ((0, .24), (0, -.24)):
        tube(curve([(-.4, y, .45), (-.36, y, .92), (0, y, 1.12), (.36, y, .92), (.4, y, .45)]), .1, color=GOLD)
    gem = [(-.52, .08), (-.27, .38), (.27, .38), (.52, .08), (0, -.5)]
    extrude(soften(gem, .05), .22, loc=(0, -.38, -.27), color=GOLD, bevel=.09)
    extrude(soften([(-.27, .1), (-.13, .25), (.13, .25), (.27, .1), (0, -.2)], .03), .1, loc=(0, -.5, -.27), color=YELLOW, bevel=.03, group="g")

@icon("ui-shop")
def shop():
    box((2.0, .2, 1.4), loc=(0, .35, -.25), color=DARKWOOD, bevel=.06)
    for x in (-.93, .93): box((.22, .24, 1.6), loc=(x, -.22, -.2), color=WOOD, bevel=.07)
    box((2.2, .8, .62), loc=(0, -.1, -.72), color=WOOD, bevel=.12)
    box((2.34, .92, .18), loc=(0, -.1, -.36), color=CREAM, bevel=.07)
    w = .48
    for i in range(5):
        x = (i - 2) * w; c = RED if i % 2 == 0 else WHITE
        # sloped roof stripe and its round flap
        box((w, 1.0, .2), loc=(x, -.1, .72), rot=(27, 0, 0), color=c, bevel=.05)
        extrude([(-w / 2, .2), (w / 2, .2)] + [(w / 2 * math.cos(t), -w / 2 * math.sin(t)) for t in np.linspace(0, math.pi, 20)], .18, loc=(x, -.57, .4), color=c, bevel=.06)

@icon("ui-tank")
def tank():
    box((2.3, .8, 1.5), color=SKY, bevel=.14, gloss=.7)
    box((2.44, .92, .26), loc=(0, 0, .82), color=WHITE, bevel=.09)
    box((2.44, .92, .26), loc=(0, 0, -.78), color=NAVY, bevel=.09)
    fish(.04, -.44, .1, 1.1, ORANGE)
    leaf = [(-.08, 0), (-.2, .25), (-.06, .5), (-.1, .72), (.02, .9), (.14, .66), (.06, .46), (.18, .22), (.1, 0)]
    for x, k in ((-.86, 1.0), (.9, .7)):
        extrude(loop(leaf), .14, loc=(x, -.43, -.68), color=LEAF, bevel=.05) if k == 1 else extrude(loop([(-a * k, b * k) for a, b in leaf]), .14, loc=(x, -.43, -.68), color=LEAF, bevel=.05)

@icon("ui-sell")
def sell():
    def stack(x, y, n, r=.66):
        for i in range(n):
            z = -.9 + i * .34
            cyl(r, .34, loc=(x + (.04 if i % 2 else -.02), y, z), color=GOLD, bevel=.09)
        cyl(r * .62, .08, loc=(x, y, -.9 + (n - 1) * .34 + .17), color=YELLOW, bevel=.03)
    stack(-.35, .35, 5)
    stack(.55, -.45, 2)
    arrow = [(-.24, -.55), (.24, -.55), (.24, .05), (.55, .05), (0, .7), (-.55, .05), (-.24, .05)]
    extrude(soften(arrow, .08), .34, loc=(.82, -.3, .65), color=GREEN, bevel=.11)

@icon("ui-surf")
def surf():
    before = len(parts())
    def side(z): return .66 * max(0, 1 - (z / 1.55) ** 2) ** .68 * (1 - .06 * z)
    zs = np.linspace(-1.47, 1.55, 44)
    # a red fin by the tail, well clear of the rail
    extrude(soften([(-.3, -.55), (-1.14, -1.4), (-.76, -1.46), (-.2, -1.2)], .14), .18, loc=(0, .08, 0), color=RED, bevel=.06)
    extrude([(side(z), z) for z in zs] + [(-side(z), z) for z in zs[::-1][1:]], .3, color=TEAL, bevel=.12)
    # two fat diagonal stripes, cut to the board
    for z0, c in ((-.18, ORANGE), (-.72, WHITE)):
        xs = np.linspace(-1, 1, 14)
        edge = lambda dz: [(x * side(z0 + dz + .45 * x * .6) * .9, z0 + dz + .45 * x * .6) for x in xs]
        extrude(edge(-.17) + edge(.17)[::-1], .1, loc=(0, -.15, 0), color=c, bevel=.03, group=f"d{c}")
    extrude([(-.09, -1.3), (.09, -1.3), (.09, 1.36), (-.09, 1.36)], .1, loc=(0, -.17, 0), color=YELLOW, bevel=.04)
    spin(parts()[before:], (0, 40, 0))

@icon("ui-bag")
def bag():
    tube(curve([(-.38, .05, .7), (-.3, .05, 1.14), (0, .05, 1.24), (.3, .05, 1.14), (.38, .05, .7)]), .13, color=DARKWOOD)
    extrude(soften([(-1.0, -1.0), (1.0, -1.0), (.94, .45), (.6, .88), (-.6, .88), (-.94, .45)], .3), .72, color=WOOD, bevel=.24)
    extrude(soften([(-.9, .02), (-.9, .52), (-.58, .92), (.58, .92), (.9, .52), (.9, .02), (.4, -.18), (-.4, -.18)], .2), .24, loc=(0, -.38, 0), color=DARKWOOD, bevel=.1)
    extrude(rect(1.3, .5, .16), .2, loc=(0, -.38, -.62), color=DARKWOOD, bevel=.09)
    extrude(rect(.4, .48, .08), .16, loc=(0, -.53, -.17), color=GOLD, bevel=.06, holes=[rect(.14, .18, .03)])

@icon("ui-run")
def run():
    before = len(parts())
    upper = [(-1.12, -.38), (-1.14, .55), (-.95, .72), (-.62, .5), (-.3, .62), (.1, .34), (.55, .08), (1.05, -.06), (1.25, -.3), (1.18, -.44)]
    extrude(soften(upper, .2), .72, color=BLUE, bevel=.24)
    sole = [(-1.18, -.72), (-.6, -.76), (.0, -.66), (.8, -.74), (1.22, -.62), (1.38, -.34), (1.15, -.34), (.0, -.34), (-1.18, -.3)]
    extrude(soften(sole, .14), .86, color=WHITE, bevel=.13)
    for x, z in ((-.22, .43), (.13, .22), (.48, .03)):
        tube([(x - .14, -.39, z - .2), (x + .12, -.39, z + .08)], .075, color=WHITE)
    extrude(soften([(-.98, -.22), (-.2, -.26), (.55, -.08), (.0, .04), (-.9, .08)], .2), .14, loc=(0, -.36, 0), color=ORANGE, bevel=.05)
    ball((.34, .3, .13), loc=(-.86, -.02, .6), rot=(0, 14, 0), color=NAVY)
    spin(parts()[before:], (0, -10, 0))

@icon("ui-jump")
def jump():
    arrow = [(-.48, -.75), (.48, -.75), (.48, .25), (1.18, .25), (0, 1.55), (-1.18, .25), (-.48, .25)]
    extrude(arrow, .62, color=GREEN, bevel=.14)
    for x, z, r in ((-.72, -.92, .34), (-.28, -.98, .44), (.3, -.98, .44), (.74, -.92, .34)):
        ball((r, r * .9, r * .8), loc=(x, -.08, z), color=WHITE, group="puff")

@icon("ui-settings")
def settings():
    pts = []
    for i in range(8):
        a = i * 45
        for da, r in ((-15, .88), (-10, 1.22), (10, 1.22), (15, .88)):
            t = math.radians(a + da); pts.append((r * math.cos(t), r * math.sin(t)))
    extrude(soften(pts, .08), .48, color=STEEL, bevel=.12, holes=[circle(.36)], gloss=.65)
    ring(.54, .11, loc=(0, -.23, 0), color=GREY)

@icon("ui-clock")
def clock():
    cyl(1.15, .4, rot=(90, 0, 0), color=RED, bevel=.14)
    cyl(.9, .12, loc=(0, -.19, 0), rot=(90, 0, 0), color=CREAM, bevel=.04)
    for a in range(4):
        t = math.radians(a * 90); c, s = math.cos(t), math.sin(t)
        tube([(.62 * c, -.26, .62 * s), (.73 * c, -.26, .73 * s)], .065, color=INK)
    tube([(0, -.29, 0), (0, -.29, .53)], .085, color=INK, group="h")
    tube([(0, -.29, 0), (.37, -.29, -.2)], .095, color=INK, group="h")
    ball(.13, loc=(0, -.32, 0), color=RED)

@icon("ui-cast")
def cast():
    # a very fat hook: eye, shank, wide round bend, barbed point; a big float on the shank
    before = len(parts())
    cx, R = -.32, .75
    ring(.24, .14, loc=(cx + R, 0, 1.44), color=STEEL, group="h")
    bend = [(cx + R * math.cos(t), 0, -.5 + R * math.sin(t)) for t in np.linspace(0, -math.pi, 30)]
    pts = [(cx + R, 0, z) for z in np.linspace(1.12, -.45, 14)] + bend + [(cx - R, 0, z) for z in np.linspace(-.42, .2, 8)]
    tube(pts, [.24] * 48 + [.22, .17, .09, .04], color=STEEL, group="h", gloss=.7)
    tube([(cx - R, 0, .1), (cx - R + .44, 0, -.33)], [.17, .04], color=STEEL, group="h")
    def half(a0, a1, color): lathe([(.6 * math.sin(a), -.7 * math.cos(a)) for a in np.linspace(a0, a1, 16)], loc=(cx + R, -.04, .42), color=color)
    half(0, math.pi / 2, WHITE); half(math.pi / 2, math.pi, RED)
    spin(parts()[before:], (0, 24, 0))

@icon("soc-discord")
def discord():
    extrude(soften([(-1.25, -.55), (-1.25, .85), (1.25, .85), (1.25, -.55), (-.15, -.55), (-.8, -1.05), (-.68, -.55)], .36), .42, color=PURPLE, bevel=.15)
    pad = loop([(-.92, -.12), (-.78, .38), (-.35, .5), (0, .42), (.35, .5), (.78, .38), (.92, -.12), (.72, -.33), (.35, -.08), (-.35, -.08), (-.72, -.33)])
    extrude(pad, .28, loc=(0, -.28, .1), color=WHITE, bevel=.09)
    for w, h in ((.42, .14), (.14, .42)): extrude(rect(w, h, .04), .1, loc=(-.48, -.43, .27), color=PURPLE, bevel=.03, group="d")
    for x, z in ((.37, .2), (.62, .36)): ball((.11, .08, .11), loc=(x, -.43, z), color=PURPLE)

@icon("soc-group")
def group_():
    tube([(-1.05, 0, -1.2), (-1.05, 0, 1.05)], .11, color=GOLD)
    ball(.2, loc=(-1.05, 0, 1.17), color=GOLD)
    top = [(x, .92 + .14 * math.sin((x + 1.0) * 3.0)) for x in np.linspace(-.98, 1.15, 24)]
    bot = [(x, -.42 + .14 * math.sin((x + 1.0) * 3.0)) for x in np.linspace(1.15, -.98, 24)]
    extrude(soften(top + bot, .06), .26, color=TEAL, bevel=.1)
    fish(.02, -.15, .28, .98, WHITE, d=.1)

@icon("soc-like")
def like():
    box((.5, .66, 1.12), loc=(-.82, 0, -.42), color=NAVY, bevel=.14)
    thumb = [(-.55, -.92), (-.55, .08), (-.22, .18), (.06, .62), (.08, 1.08), (.3, 1.24), (.56, 1.12), (.62, .78), (.48, .24), (.8, .2), (.8, -.92)]
    extrude(soften(thumb, .17), .58, color=BLUE, bevel=.2, group="h")
    for i, x in enumerate((.95, 1.02, .97, .86)):
        z = .07 - i * .3
        tube([(.35, -.08, z), (x, -.08, z)], .17, color=BLUE)

@icon("soc-tiktok")
def tiktok():
    before = len(parts())
    box((1.42, .34, 2.4), color=DARK, bevel=.24)
    box((1.18, .1, 2.06), loc=(0, -.17, 0), color=PINK, bevel=.04)
    for x, z in ((-.24, -.52), (.32, -.34)):
        ball((.25, .1, .19), loc=(x, -.25, z), rot=(0, -20, 0), color=WHITE, group="n")
    for x, z in ((-.05, -.52), (.51, -.34)):
        tube([(x, -.26, z), (x, -.26, z + .9)], .08, color=WHITE, group="n")
    tube([(-.05, -.26, .38), (.51, -.26, .56)], .14, color=WHITE, group="n")
    spin(parts()[before:], (0, 10, 0))

@icon("ui-tap")
def tap():
    before = len(parts())
    tube([(-.3, 0, -.2), (-.3, 0, .92)], .25, color=WHITE, group="palm")
    box((1.3, .56, .92), loc=(.1, .02, -.45), color=WHITE, bevel=.27, group="palm")
    # the curled fingers are part of the palm (bumpy top, no lines between); only the thumb gets a line
    for x, z in ((.14, .2), (.5, .1), (.82, -.08)):
        tube([(x, -.05, z - .5), (x, -.05, z)], .21, color=WHITE, group="palm")
    tube([(-.92, -.16, -.15), (-.68, -.16, -.5), (-.3, -.16, -.7)], .22, color=WHITE)
    box((1.16, .66, .42), loc=(.1, .02, -1.08), color=SKY, bevel=.12)
    spin(parts()[before:], (0, -22, 0))

@icon("ui-music")
def music():
    for x, z in ((-.62, -.82), (.66, -.56)):
        ball((.46, .3, .34), loc=(x, 0, z), rot=(0, -22, 0), color=PURPLE, group="n")
    for x, z in ((-.28, -.8), (1.0, -.54)):
        tube([(x, 0, z), (x, 0, z + 1.5)], .13, color=PURPLE, group="n")
    extrude([(-.4, .5), (1.12, .8), (1.12, 1.24), (-.4, .94)], .34, color=PURPLE, bevel=.1, group="n")

@icon("ui-sound")
def sound():
    extrude([(-.55, -.34), (.25, -.95), (.25, .95), (-.55, .34)], .56, color=TEAL, bevel=.14)
    box((.55, .62, .8), loc=(-.72, 0, 0), color=NAVY, bevel=.14)
    for r in (.48, .94):
        ring(r, .12, loc=(.3, -.05, 0), start=-48, turn=96, color=TEAL)

@icon("ui-graphics")
def graphics():
    box((2.4, .3, 1.75), color=DARK, bevel=.22)
    box((2.08, .12, 1.43), loc=(0, -.13, 0), color=SKY, bevel=.04)
    ball((.3, .1, .3), loc=(.55, -.21, .3), color=YELLOW)
    top = [(-.98, -.12), (-.62, .16), (-.3, .26), (-.04, .08), (-.3, .02), (-.3, -.18), (.05, -.3), (.45, -.12), (.98, -.22)]
    extrude(top + [(.98, -.66), (-.98, -.66)], .14, loc=(0, -.22, 0), color=WHITE, bevel=.05)

@icon("ui-event")
def event():
    before = len(parts())
    # built pointing right, then tipped up
    side = (0, 90, 0)
    lathe([(0, -.72), (.28, -.72), (.34, -.4), (.52, .25), (.86, .8), (0, .8)], rot=side, color=RED, bevel=.05)
    lathe([(.7, .68), (.98, .7), (1.02, .86), (.94, .98), (.72, .94), (.7, .68)], rot=side, color=GOLD)
    ball((.14, .46, .46), loc=(.92, 0, 0), color=DARKWOOD)
    cyl(.34, .26, loc=(-.84, 0, 0), rot=side, color=GOLD, bevel=.08)
    tube([(-.34, 0, -.28), (-.42, 0, -.95), (-.14, 0, -1.02), (-.02, 0, -.38)], .14, color=GOLD)
    spin(parts()[before:], (0, -24, 0))

@icon("ui-invite")
def invite():
    def person(x, y, z, color):
        lathe([(0, -.8), (.56, -.8), (.58, -.5), (.5, -.15), (.3, .06), (0, .12)], loc=(x, y, z), color=color, bevel=.08)
        ball(.43, loc=(x, y - .02, z + .5), color=color)
    person(.48, .5, .22, ORANGE)
    person(-.38, -.15, -.1, BLUE)
    a, b = .15, .46
    plus = [(-a, -b), (a, -b), (a, -a), (b, -a), (b, a), (a, a), (a, b), (-a, b), (-a, a), (-b, a), (-b, -a), (-a, -a)]
    extrude(plus, .3, loc=(.62, -.75, -.55), color=GREEN, bevel=.09)

@icon("ui-star")
def star_():
    extrude(star(1.2, .54), .5, color=GOLD, bevel=.16)
    extrude(star(.6, .54), .14, loc=(0, -.26, -.02), color=YELLOW, bevel=.06)

@icon("ui-camera")
def camera():
    """A film camera for the camera shake switch."""
    box((1.5, .7, 1.05), loc=(-.15, 0, -.2), color=NAVY, bevel=.2)
    cyl(.42, .3, loc=(-.55, 0, .62), rot=(90, 0, 0), color=SKY, bevel=.1); cyl(.42, .3, loc=(.28, 0, .62), rot=(90, 0, 0), color=SKY, bevel=.1)
    cyl(.14, .4, loc=(-.55, 0, .62), rot=(90, 0, 0), color=WHITE); cyl(.14, .4, loc=(.28, 0, .62), rot=(90, 0, 0), color=WHITE)
    extrude([(.55, -.35), (1.05, -.65), (1.05, .25), (.55, -.05)], .5, color=ORANGE, bevel=.06)
    cyl(.13, .2, loc=(-.6, -.36, -.2), rot=(90, 0, 0), color=RED)

if __name__ == "__main__": main()
