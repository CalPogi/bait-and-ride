"""Rides, weather and page tabs."""
from iconkit import *

# ---------------------------------------------------------------- boards
# A board is drawn standing up (long axis z, deck to the viewer), then everything is spun so it lies bottom left to top right.

def outline(pts, n=8):
    """pts: the right half [(half width, z), ...] from tail to nose -> a smooth closed outline."""
    return loop([(w, z) for w, z in pts] + [(-w, z) for w, z in pts[::-1]], n)

def inset(poly, m):
    P = np.array(poly, float); P = P[np.linalg.norm(P - np.roll(P, 1, 0), axis=1) > 1e-4]
    T = np.roll(P, -1, 0) - np.roll(P, 1, 0); T /= np.linalg.norm(T, axis=1)[:, None]
    area = np.sum(P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1])
    N = np.c_[T[:, 1], -T[:, 0]] * (1 if area > 0 else -1)
    return [tuple(q) for q in P - N * m]

def hull(pts):
    P = sorted(set((round(float(x), 5), round(float(z), 5)) for x, z in pts))
    def half(Q):
        h = []
        for p in Q:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]) <= 0: h.pop()
            h.append(p)
        return h[:-1]
    return half(P) + half(P[::-1])

def core(shape, m):
    """The inset outline without the little loops it makes at tight tips: safe to clip with."""
    S = np.array(shape, float)
    return hull([p for p in inset(shape, m) if np.linalg.norm(S - p, axis=1).min() > m * .9])

def clip(subject, convex):
    """The part of `subject` inside the convex polygon (Sutherland-Hodgman)."""
    C = [np.array(p, float) for p in convex]
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(C, C[1:] + C[:1])) < 0: C = C[::-1]
    out = [np.array(p, float) for p in subject]
    for a, b in zip(C, C[1:] + C[:1]):
        side = lambda p: (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        src, out = out, []
        for p, q in zip(src, src[1:] + src[:1]):
            sp, sq = side(p), side(q)
            if sp >= 0: out.append(p)
            if (sp >= 0) != (sq >= 0): out.append(p + (q - p) * sp / (sp - sq))
        if not out: return []
    res = []
    for p in out:
        if not res or np.linalg.norm(p - res[-1]) > .012: res.append(p)
    if len(res) > 1 and np.linalg.norm(res[0] - res[-1]) <= .012: res.pop()
    return [tuple(p) for p in res]

def deck(shape, piece, color, x=0, depth=.3, m=.07, lift=0, group="pat", thick=.08):
    """A flat pattern piece on the deck of a board whose outline is `shape`, cut to stay inside it."""
    q = clip(piece, core(shape, m))
    if len(q) > 2: extrude(q, thick, loc=(x, -depth / 2 - lift, 0), color=color, bevel=.02, group=group)

def diag(a=45): spin(parts(), (0, a, 0))

def wave(z, s=1.0):
    """A cresting wave: water fills everything below, the curl rolls over to the left."""
    p = [(-1.2, -.25), (-.7, -.05), (-.42, .34), (-.05, .55), (.34, .47), (.46, .2), (.28, .04), (.1, .14), (.14, .27),
         (.0, .3), (-.14, .14), (-.08, -.1), (.2, -.2), (.6, -.08), (1.2, .12), (1.2, -2.5), (-1.2, -2.5)]
    return [(x * s, y * s + z) for x, y in loop(p, 5)]

def band(z, h, amp=.14, phase=0, slope=0, freq=4.0):
    xs = np.linspace(-1.2, 1.2, 40)
    f = lambda x: z + amp * math.sin(freq * x + phase) + slope * x
    return [(x, f(x) - h / 2) for x in xs] + [(x, f(x) + h / 2) for x in xs[::-1]]

@icon("ride-bodyboard")
def bodyboard():
    s = soften([(-.62, -1.2), (.62, -1.2), (.8, .35), (.52, 1.12), (0, 1.24), (-.52, 1.12), (-.8, .35)], .42, 10)
    extrude(s, .34, color=BLUE, bevel=.15)
    deck(s, wave(-.18, 1.05), WHITE, depth=.34)
    deck(s, band(-.92, .24, .1, 1.0), SKY, depth=.34, lift=.02, group="p2")
    diag(42)

@icon("ride-skimboard")
def skimboard():
    s = outline([(.3, -1.3), (.68, -.95), (.86, -.2), (.82, .55), (.55, 1.1), (.2, 1.32)])
    extrude(s, .26, color=WOOD, bevel=.11)
    for x in (-.36, .36): deck(s, [(x - .07, .2), (x + .07, .2), (x + .07, 1.5), (x - .07, 1.5)], DARKWOOD, depth=.26, group="grain")
    deck(s, wave(-.2, 1.12), TEAL, depth=.26, lift=.025)
    deck(s, band(-.78, .2, .1, 2.2), CREAM, depth=.26, lift=.05, group="p2")
    diag(43)

def pointy(w=.66, L=1.7):
    return outline([(.2, -L), (w * .72, -L * .74), (w * .97, -L * .3), (w, L * .08), (w * .82, L * .52), (w * .55, L * .8), (.3, L * .93), (.12, L)])

@icon("ride-surfboard")
def surfboard():
    s = pointy(.76, 1.8)
    extrude(soften([(.36, -.85), (.36, -1.55), (1.18, -1.8), (.92, -1.15)], .14), .14, loc=(0, .12, 0), color=RED, bevel=.05)
    extrude(s, .3, color=YELLOW, bevel=.13)
    deck(s, [(-.23, -2), (.23, -2), (.23, 2), (-.23, 2)], RED)
    for x in (-.47, .47): deck(s, [(x - .07, -2), (x + .07, -2), (x + .07, 2), (x - .07, 2)], WHITE, group="w")
    diag(43)

@icon("ride-paddleboard")
def paddleboard():
    s = outline([(.32, -1.95), (.52, -1.62), (.6, -.5), (.58, .7), (.47, 1.5), (.29, 1.88), (.12, 1.96)])
    extrude(s, .3, color=TEAL, bevel=.13)
    deck(s, band(1.36, 1.1, .08, 0, 0, 3), CREAM)
    deck(s, rect(.66, 1.2, .16), NAVY, lift=.01, group="pad")
    deck(s, band(-1.3, .3, .1, 0), WHITE)
    before = len(parts())
    tube([(0, 0, -1.0), (0, 0, 1.6)], .09, color=WOOD, group="pole")
    tube([(-.24, 0, 1.65), (.24, 0, 1.65)], .11, color=DARK, group="grip")
    extrude(soften([(-.12, -.8), (.12, -.8), (.38, -1.25), (.3, -1.82), (-.3, -1.82), (-.38, -1.25)], .2), .16, color=ORANGE, bevel=.06)
    new = parts()[before:]
    spin(new, (0, -9, 0)); 
    bpy.context.view_layer.update()
    for o in new: o.matrix_world = Matrix.Translation((.58, -.36, -.05)) @ o.matrix_world
    diag(43)

def boot(x, z, a=0, w=.82, y=-.22, strap=TEAL):
    """A foot binding: a fat dark sole plate with a high bright strap over its upper half."""
    before = len(parts())
    box((w, .22, .66), loc=(x, y, z), color=DARK, bevel=.22)
    tube(curve([(x - w * .36, y - .1, z + .08), (x, y - .46, z + .14), (x + w * .36, y - .1, z + .08)]), .19, color=strap)
    spin(parts()[before:], (0, a, 0), about=(x, 0, z))

@icon("ride-wakeboard")
def wakeboard():
    s = outline([(.46, -1.55), (.62, -1.2), (.68, -.3), (.68, .3), (.62, 1.2), (.46, 1.55)])
    extrude(s, .3, color=TEAL, bevel=.13)
    deck(s, [(-2, -2), (2, -2), (2, -1.05), (-2, -.65)], NAVY)
    deck(s, [(-2, .65), (2, 1.05), (2, 2), (-2, 2)], NAVY)
    deck(s, band(0, .2, .09, 0, .15), WHITE)
    boot(0, -.58, -14, w=1.02, strap=ORANGE); boot(0, .58, 14, w=1.02, strap=ORANGE)
    diag(43)

@icon("ride-water-skis")
def skis():
    s = outline([(.27, -1.62), (.31, -1.0), (.31, .8), (.33, 1.15), (.27, 1.48), (.17, 1.68), (.07, 1.75)])
    for i, (x, dz) in enumerate([(-.43, .1), (.43, -.1)]):
        before = len(parts())
        extrude(s, .22, color=RED, bevel=.09, group=f"ski{i}")
        for z, h in [(.95, .3), (-1.12, .26)]:
            deck(s, [(-1, z - h / 2 - .18), (1, z - h / 2 + .18), (1, z + h / 2 + .18), (-1, z + h / 2 - .18)], WHITE, depth=.22, m=.05, group=f"w{i}")
        boot(0, -.1, 0, w=.62, y=-.19, strap=STEEL)
        for o in parts()[before:]: o.location.x += x; o.location.z += dz
    diag(40)

@icon("ride-jet-board")
def jetboard():
    s = outline([(.5, -1.15), (.74, -.75), (.76, .1), (.62, .8), (.44, 1.24), (.26, 1.46), (.11, 1.53)])
    extrude(s, .46, color=DARK, bevel=.2)
    for side in (-1, 1):
        extrude(soften([(side * .5, -.3), (side * 1.14, -1.2), (side * .5, -1.05)], .12), .16, loc=(0, .1, 0), color=TEAL, bevel=.06)
    deck(s, [(-1, -.1), (0, .25), (1, -.1), (1, 2), (-1, 2)], TEAL, depth=.46, m=.11)
    deck(s, rect(.86, .82, .2) and [(x, z - .55) for x, z in rect(.86, .82, .2)], "2B2735", depth=.46, lift=.01, group="pad")
    for z in (-.76, -.5): deck(s, [(-.3, z - .06), (.3, z - .06), (.3, z + .06), (-.3, z + .06)], STEEL, depth=.46, lift=.05, group=f"g{z}")
    tube(curve([(-.28, -.24, .5), (-.24, -.5, .56), (.24, -.5, .56), (.28, -.24, .5)], 6), .1, color=STEEL)
    cyl(.34, .5, loc=(0, .02, -1.36), color=STEEL, bevel=.1, r2=.3)
    cyl(.42, .2, loc=(0, .02, -1.62), color=TEAL, bevel=.08)
    cyl(.29, .14, loc=(0, .02, -1.74), color=DARK, bevel=.04)
    ball((.2, .2, .14), loc=(0, .02, -1.8), color=SKY, glow=1.2)
    diag(45)

@icon("ride-hydrofoil")
def hydrofoil():
    s = outline([(.3, -1.5), (.52, -1.15), (.58, -.2), (.52, .7), (.4, 1.2), (.24, 1.46), (.11, 1.53)])
    extrude(s, .32, color=WHITE, bevel=.14, group="board")
    deck(s, [(-.2, -2), (.2, -2), (.2, .55), (0, .95), (-.2, .55)], BLUE, depth=.32)
    deck(s, rect(.86, .75, .2) and [(x, z - .85) for x, z in rect(.86, .75, .2)], NAVY, depth=.32, lift=.015, group="pad")
    spin(parts(), (-28, 0, 0)); spin(parts(), (0, 68, 0))
    extrude(soften([(-.17, -.02), (.17, -.02), (.12, -1.55), (-.17, -1.55)], .05), .18, loc=(.05, .12, 0), color=STEEL, bevel=.07)
    before = len(parts())
    extrude(soften([(-1.1, -.16), (-.6, .14), (.6, .24), (1.12, 0), (.96, -.2), (0, -.12), (-.96, -.32)], .1), .6, loc=(.02, .1, -1.6), color=BLUE, bevel=.12)
    spin(parts()[before:], (-12, 8, 0), about=(.02, .1, -1.6))

@icon("ride-shark-board")
def shark():
    # head up, snout at the top; the belly is on the right, which ends up underneath
    body = loop([(-.14, -1.2), (-.56, -.5), (-.66, .35), (-.5, 1.05), (-.2, 1.5), (.04, 1.66), (.3, 1.54), (.48, 1.22), (.66, .55), (.62, -.25), (.3, -1.0), (.14, -1.22)], 8)
    extrude(soften([(-.45, .55), (-1.34, -.1), (-1.22, -.36), (-.45, -.42)], .12), .2, color=GREY, bevel=.08, group="shark")
    extrude(soften([(0, -1.02), (-.82, -1.82), (-.36, -1.76), (0, -1.45), (.42, -1.78), (.68, -1.66), (.16, -1.02)], .1), .22, color=GREY, bevel=.08, group="shark")
    extrude(body, .38, color=GREY, bevel=.17, group="shark")
    def on(piece, color, lift=0, group="belly"):
        extrude(piece, .08, loc=(0, -.19 - lift, 0), color=color, bevel=.02, group=group)
    inner = core(body, .08)
    belly = [p for p in loop([(.2, 1.35), (-.02, .7), (.02, -.1), (.12, -.95)], 8)]
    side = [p for p in inner if p[0] > .05 and -.95 < p[1] < 1.35]
    side.sort(key=lambda p: p[1])
    on(soften(belly + side, .03, 2), WHITE)
    mouth = [(-.02, 1.02), (.9, 1.08), (.9, .34), (.4, .5)]
    mouth = clip(soften(mouth, .1), core(body, .05))
    on(mouth, "B81F2E", .025, "mouth")
    for a, b, c in [((.1, 1.04), (.32, 1.05), (.24, .78)), ((.34, 1.05), (.56, 1.06), (.45, .76)), ((.2, .7), (.38, .57), (.38, .86)), ((.4, .56), (.58, .5), (.52, .8))]:
        on(soften([a, b, c], .025), WHITE, .06, "teeth")
    ball((.17, .08, .17), loc=(-.08, -.23, 1.13), color=WHITE, group="eye")
    ball((.1, .06, .1), loc=(-.06, -.3, 1.14), color=INK, group="pupil")
    for z in (.45, .13, -.19):
        tube(curve([(-.42, -.22, z + .1), (-.28, -.23, z), (-.18, -.22, z - .12)], 6), .045, color=DARK, group=f"gill{z}")
    diag(47)

@icon("ride-rainbow-board")
def rainbow():
    s = pointy(.66, 1.75)
    extrude(s, .3, color=WHITE, bevel=.13)
    for i, c in enumerate([RED, ORANGE, YELLOW, GREEN, SKY, PURPLE]):
        a, b = -.6 + i * .2, -.6 + (i + 1) * .2
        if i == 0: a = -2
        if i == 5: b = 2
        xs = lambda x, z: x + .2 * math.sin(z * 1.6)
        zs = np.linspace(-1.9, 1.9, 40)
        deck(s, [(xs(b, z), z) for z in zs] + [(xs(a, z), z) for z in zs[::-1]], c, m=.075, group=f"c{i}")
    diag(43)

@icon("ride-galaxy-board")
def galaxy():
    s = pointy(.72, 1.75)
    extrude(s, .3, color="4B2A9E", bevel=.13)
    deck(s, band(-.85, .75, .24, 1.3, .55, 3.4), PURPLE, group="neb")
    deck(s, band(-.85, .24, .24, 1.3, .55, 3.4), PINK, lift=.012, group="neb2")
    ball((.38, .14, .38), loc=(0, -.18, .22), color=ORANGE, group="planet")
    before = len(parts())
    ring(.57, .075, loc=(0, -.27, .22), color=YELLOW, group="ring")
    for o in parts()[before:]:
        o.scale = (1, 1, .34); o.rotation_euler = (0, math.radians(-60), 0)
    for x, z, r in [(-.08, 1.08, .28), (.3, -.45, .2), (-.24, -1.0, .25)]:
        deck(s, [(px + x, pz + z) for px, pz in star(r, .45, 4, .1)], WHITE, m=.05, lift=.02, group="star")
    diag(43)

# ---------------------------------------------------------------- weather

def cloud(color=WHITE, x=0, z=0, s=1, y=0, group="cloud"):
    for cx, cz, r in [(-.72, -.02, .42), (-.25, .3, .58), (.38, .22, .5), (.78, -.06, .38)]:
        ball((r * s, r * s * .72, r * s), loc=(x + cx * s, y, z + cz * s), color=color, group=group)
    box((1.55 * s, .6 * s, .55 * s), loc=(x, y, z - .18 * s), color=color, bevel=.27 * s, group=group)

@icon("wx-sunny")
def sunny():
    for i in range(8):
        a = i * 45
        before = len(parts())
        extrude(soften([(-.23, .82), (.23, .82), (.1, 1.42), (-.1, 1.42)], .1), .24, color=ORANGE, bevel=.09)
        spin(parts()[before:], (0, a, 0))
    cyl(.82, .42, rot=(90, 0, 0), color=YELLOW, bevel=.19)
    for x in (-.27, .27): ball((.09, .06, .13), loc=(x, -.23, .12), color=INK, group="eye")
    tube(curve([(-.28, -.23, -.17), (0, -.23, -.34), (.28, -.23, -.17)]), .055, color=INK, group="mouth")

@icon("wx-rain")
def rain():
    cloud(STEEL, z=.45, s=1.12)
    # plain teardrop: a round bottom drawn up into one point
    R = .28
    low = [(R * math.sin(t), -R * math.cos(t)) for t in np.linspace(0, math.radians(120), 14)]
    tip = [(R * .866 * (1 - u) ** 1.15, R * .5 + u * R * 1.6) for u in np.linspace(0, 1, 8)[1:]]
    for x, z in [(-.68, -.66), (0, -.86), (.68, -.66)]:
        lathe(low + tip, loc=(x, -.08, z), color=SKY)

@icon("wx-storm")
def storm():
    cloud("635A80", z=.45, s=1.12)
    extrude(bolt(.93), .32, loc=(.02, -.5, -.42), color=YELLOW, bevel=.09)

@icon("wx-fog")
def fog():
    cloud(WHITE, z=.55, s=1.0, y=.1)
    for x0, x1, z in [(-1.18, .82, -.08), (-.78, 1.18, -.48), (-1.08, .7, -.88)]:
        tube([(x0, -.4, z), (x1, -.4, z)], .15, color=GREY)

@icon("wx-aurora")
def aurora():
    # three flat ribbons of light waving together, side by side; the tops step up and down like folds of a curtain
    def curtain(x, top, color, light, y, w=.62):
        sway = lambda z: x + .24 * math.sin(3.4 * z + .5) + .12 * z
        half = lambda z: w / 2 * (.78 + .22 * (z + .6) / (top + .6))
        zs = np.linspace(-.6, top - .16, 9)
        t = top - .16
        hem = [(sway(top) + half(top) * .55, top - .02), (sway(top), top - .04), (sway(top) - half(top) * .55, top + .1)]
        pts = [(sway(z) + half(z), z) for z in zs] + hem + [(sway(z) - half(z), z) for z in zs[::-1]]
        extrude(loop(pts, 6), .16, loc=(0, y, 0), color=color, bevel=.05, glow=.12, group=f"ray{x}")
        tube([(sway(z) - .05, y - .09, z) for z in np.linspace(-.5, top - .22, 30)], .055, color=light, glow=.25, group=f"ray{x}")
    curtain(-.66, 1.05, GREEN, "B6F7A8", -.02)
    curtain(0, 1.45, TEAL, "9FF2E6", .06)
    curtain(.66, 1.2, PURPLE, "D9BCFF", -.02)
    hill = loop([(-1.25, -.8), (-.72, -.4), (-.2, -.5), (.38, -.22), (.95, -.46), (1.25, -.8), (.7, -.98), (0, -1.0), (-.7, -.98)], 8)
    extrude(hill, .5, loc=(0, -.28, 0), color=WHITE, bevel=.1)

@icon("wx-blood-moon")
def bloodmoon():
    ball((1.05, .6, 1.05), loc=(0, .15, .25), color="E8362C")
    for x, z, r in [(-.45, .7, .23), (.35, .55, .3), (-.3, .1, .16), (.6, -.0, .14), (.18, 1.0, .12)]:
        u, v = x / 1.05, (z - .25) / 1.05
        y = .15 - .6 * math.sqrt(max(.01, 1 - u * u - v * v))
        ball((r, .07, r), loc=(x, y + .02, z), rot=(v * 30, 0, u * 40), color="A3182A", group="crater")
    cloud("4F3D6B", x=-.22, z=-.55, s=.98, y=-.66)

@icon("wx-golden-hour")
def golden():
    for a in (-72, -36, 0, 36, 72):
        before = len(parts())
        extrude(soften([(-.17, .98), (.17, .98), (.08, 1.45), (-.08, 1.45)], .08), .22, loc=(0, .05, -.4), color=YELLOW, bevel=.08)
        spin(parts()[before:], (0, a, 0), about=(0, 0, -.4))
    half = [(.95 * math.cos(t), .95 * math.sin(t)) for t in np.linspace(0, math.pi, 40)] + [(-.95, -.2), (.95, -.2)]
    extrude(half, .36, loc=(0, 0, -.4), color=ORANGE, bevel=.15)
    top = [(-1.45, -.5), (-1.08, -.3), (-.72, -.52), (-.36, -.3), (0, -.52), (.36, -.3), (.72, -.52), (1.08, -.3), (1.45, -.5)]
    extrude(curve([(x, 0, z) for x, z in top], 6) and [(p[0], p[2]) for p in curve([(x, 0, z) for x, z in top], 6)] + [(1.3, -.95), (.8, -1.12), (-.8, -1.12), (-1.3, -.95)], .5, loc=(0, -.2, 0), color=BLUE, bevel=.16)
    tube(curve([(-.85, -.46, -.78), (-.45, -.46, -.68), (-.05, -.46, -.8)]), .07, color=YELLOW)
    tube(curve([(.2, -.46, -.86), (.55, -.46, -.76), (.9, -.46, -.86)]), .07, color=YELLOW)

@icon("wx-meteor")
def meteor():
    def flame(pts, color, y, d):
        extrude(loop(pts, 6), d, loc=(0, y, 0), color=color, bevel=.09, glow=.15)
    flame([(-.95, -.15), (-.35, .5), (.45, .95), (1.4, 1.42), (.95, .72), (1.45, .62), (.9, .15), (1.15, -.12), (.55, -.45), (.0, -.95), (-.7, -.75)], RED, .2, .3)
    flame([(-.8, -.2), (-.25, .3), (.3, .6), (.95, .98), (.55, .35), (.85, .2), (.3, -.25), (-.05, -.75), (-.65, -.7)], ORANGE, -.02, .24)
    flame([(-.75, -.3), (-.2, .08), (.45, .45), (.15, -.12), (-.15, -.62), (-.6, -.65)], YELLOW, -.2, .2)
    rock = ball(.6, loc=(-.55, -.4, -.55), color="7A5A55", gloss=.35)
    for v in rock.data.vertices:
        d = v.co.normalized()
        v.co *= 1 + .1 * math.sin(5 * d.x + 1) * math.sin(5 * d.y + 2) + .08 * math.sin(6 * d.z + d.x * 4)
    for x, z, r in [(-.76, -.4, .15), (-.45, -.76, .13), (-.3, -.42, .09)]:
        ball((r, .08, r), loc=(x, -.99, z), color="4E3438", group="pit")

# ---------------------------------------------------------------- page tabs

@icon("tab-base")
def base():
    def br(pts, r): tube(curve(pts, 8), r, color=CORAL, group="coral")
    br([(0, 0, -.75), (-.03, 0, -.1), (.05, 0, .5), (0, 0, 1.08)], .2)
    br([(0, 0, -.5), (-.45, 0, -.15), (-.74, 0, .25), (-.76, 0, .72)], .18)
    br([(-.6, 0, .05), (-.96, 0, .1), (-1.05, 0, .26)], .16)
    br([(0, 0, -.3), (.48, 0, .0), (.72, 0, .4), (.74, 0, .92)], .18)
    br([(.64, 0, .24), (.98, 0, .34), (1.05, 0, .52)], .15)
    br([(.02, 0, .35), (-.3, 0, .62), (-.34, 0, .82)], .15)
    ball((1.15, .65, .38), loc=(0, 0, -.82), color=SAND)
    for x, z, r in [(-.55, -.68, .16), (.6, -.72, .2)]:
        ball((r, r, r * .7), loc=(x, -.55, z), color=WHITE)

@icon("tab-fjord")
def fjord():
    def peak(x, z0, w, h, y, rock, g):
        tri = soften([(x - w, z0), (x + w, z0), (x, z0 + h)], .2)
        extrude(tri, .4, loc=(0, y, 0), color=rock, bevel=.14, group=g)
        k = .46
        a, b, top = x - w * k, x + w * k, z0 + h
        zc = top - h * k
        cap = [(x, top), (a, zc), (x - w * .22, zc + .16), (x - w * .04, zc - .1), (x + w * .18, zc + .15), (b, zc)]
        cap = clip(soften(cap, .07, 4), inset(tri, .04))
        extrude(cap, .12, loc=(0, y - .2, 0), color=WHITE, bevel=.04, group=g + "snow")
    peak(.6, -.8, .8, 1.45, .3, "5C86C4", "back")
    peak(-.2, -.8, 1.12, 2.05, -.1, BLUE, "front")
    box((2.55, .9, .36), loc=(.1, -.1, -.9), color=TEAL, bevel=.17)
    tube([(-.7, -.57, -.9), (-.2, -.57, -.9)], .05, color=WHITE)
    tube([(.35, -.57, -.93), (.85, -.57, -.93)], .05, color=WHITE)

@icon("tab-trench")
def trench():
    def sponge(x, z, h, r, lean, y, g):
        before = len(parts())
        lathe([(r * .7, 0), (r * .86, h * .35), (r * .8, h * .65), (r, h * .94), (r * 1.14, h), (r * 1.06, h + .1), (r * .72, h + .08)], loc=(x, y, z), color=PURPLE, group=g)
        lathe([(r * .74, h + .08), (r * .55, h - .06), (0, h - .1)], loc=(x, y, z), color="3D1C6E", group=g + "in")
        for a, t, s in [(-.25, .3, .09), (.3, .55, .11)]:
            ball((s, .05, s), loc=(x + a * r, y - r * .84, z + h * t), color="C79BFF", group=g + "dot")
        spin(parts()[before:], (0, lean, 0), about=(x, y, z))
    sponge(.08, -.75, 1.82, .38, 3, .18, "a")
    sponge(-.48, -.75, 1.08, .34, -24, -.15, "b")
    sponge(.55, -.75, .9, .32, 28, -.2, "c")
    for x, y, r in [(-.62, -.25, .42), (.02, -.4, .48), (.68, -.3, .4)]:
        ball((r, r * .75, r * .6), loc=(x, y, -.8), color=GREY, group="rock")

if __name__ == "__main__": main()
