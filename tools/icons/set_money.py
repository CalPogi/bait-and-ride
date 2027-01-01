"""Money and UI icons: coins, pearls, chests and a few buttons. python3 set_money.py [--draft] [names...]"""
from iconkit import *

SHELL, INSIDE, BLUSH = "FF7FB0", "FFB9D6", "FFDCEE"
VELVET = "9B5CF0"
LEATHER = "A9622E"
NACRE, NACRE2 = "F7D2EA", "E9DBFF"       # pearl pink and its lilac sister

def face(x, y, z, r=1, rot=(0, 0, 0)):
    """A coin standing with its face to the viewer, turned by rot."""
    a = [cyl(r, .3 * r, loc=(x, y, z), rot=(90, 0, 0), color=GOLD, bevel=.1 * r)]
    m = [ring(.72 * r, .08 * r, loc=(x, y - .15 * r, z), color=YELLOW)]
    spin(a + m, rot, (x, y, z))

def flat(x, y, z, r=1, tilt=(0, 0, 0)):
    """A coin lying down."""
    a = [cyl(r, .3 * r, loc=(x, y, z), color=GOLD, bevel=.1 * r),
         ring(.66 * r, .07 * r, loc=(x, y, z + .15 * r), rot=(90, 0, 0), color=YELLOW)]
    spin(a, tilt, (x, y, z))

@icon("coin")
def coin():
    cyl(1, .3, rot=(90, 0, 0), color=GOLD, bevel=.1)
    ring(.8, .07, loc=(0, -.15, 0), color=YELLOW)
    ring(.13, .055, loc=(0, -.18, .36), color=ORANGE, group="a")
    tube([(0, -.18, .2), (0, -.18, -.42)], .07, color=ORANGE, group="a")
    tube([(-.22, -.18, .08), (.22, -.18, .08)], .06, color=ORANGE, group="a")
    ring(.4, .07, loc=(0, -.18, -.05), start=195, turn=150, color=ORANGE, group="a")

@icon("coins", view=(24, 0, 16))
def coins():
    flat(.45, .2, -.62, .92)
    flat(.55, .2, -.28, .92)
    flat(.42, .2, .06, .92)
    face(-.52, -.7, -.1, .82, rot=(-18, -20, 8))
    g = "anchor"
    a = [ring(.11, .045, loc=(-.52, -.87, .19), color=ORANGE, group=g),
         tube([(-.52, -.87, .05), (-.52, -.87, -.43)], .058, color=ORANGE, group=g),
         tube([(-.7, -.87, -.05), (-.34, -.87, -.05)], .05, color=ORANGE, group=g),
         ring(.32, .058, loc=(-.52, -.87, -.13), start=195, turn=150, color=ORANGE, group=g)]
    spin(a, (-18, -20, 8), (-.52, -.7, -.1))

@icon("coins-pouch", view=(18, 0, 16))
def coins_pouch():
    lathe([(0, -1.0), (.72, -.98), (1.04, -.7), (1.08, -.34), (.9, .06), (.55, .36), (.43, .5), (0, .5)], color=LEATHER)
    lathe([(.4, .42), (.55, .66), (.82, .9), (.72, .96), (.48, .8), (0, .74)], color=LEATHER, group="neck")
    face(-.3, .02, 1.05, .42, rot=(0, -20, 0))
    face(.32, .05, 1.06, .42, rot=(0, 20, 0))
    face(.0, -.18, 1.2, .46)
    ring(.49, .11, loc=(0, 0, .47), rot=(90, 0, 0), color=ROPE, group="rope")
    tube(curve([(.12, -.55, .45), (.32, -.86, .2), (.34, -1.04, -.1)]), .1, color=ROPE, group="rope")
    tube(curve([(.08, -.55, .45), (-.1, -.85, .22), (-.18, -1.02, .02)]), .1, color=ROPE, group="rope")
    flat(.98, -.62, -.86, .42)

def chest(body, trim, dark, open_=True, w=2.0, d=1.2, h=.95):
    """A chest standing on z = 0; returns nothing. The lid hinges at the back."""
    top = h
    box((w, d, h), loc=(0, 0, h / 2), color=body, bevel=.1)
    for x in (-w / 2 + .14, w / 2 - .14):
        box((.26, d + .1, h + .06), loc=(x, 0, h / 2), color=trim, bevel=.08, group="band")
    box((w + .1, d + .1, .22), loc=(0, 0, h - .08), color=trim, bevel=.08, group="band")
    half = [(d / 2 * math.cos(t), d / 2 * .9 * math.sin(t)) for t in np.linspace(0, math.pi, 30)]
    lid = [extrude(half, w, loc=(0, 0, top), rot=(0, 0, 90), color=body, bevel=.08)]
    big = [((d / 2 + .06) * math.cos(t), (d / 2 * .9 + .06) * math.sin(t)) for t in np.linspace(0, math.pi, 30)]
    for x in (-w / 2 + .14, w / 2 - .14):
        lid.append(extrude(big, .3, loc=(x, 0, top), rot=(0, 0, 90), color=trim, bevel=.07, group="lid"))
    lid.append(box((w + .1, d + .1, .16), loc=(0, 0, top + .06), color=trim, bevel=.06, group="lid"))
    if open_:
        lid.append(box((w - .42, d - .24, .08), loc=(0, 0, top - .03), color=dark, bevel=.03))
        spin(lid, (-102, 0, 0), (0, d / 2, top))

@icon("treasure-chest")
def treasure_chest():
    chest(WOOD, GOLD, DARKWOOD, open_=False)
    box((.56, .16, .62), loc=(0, -.66, .83), color=YELLOW, bevel=.07)
    cyl(.11, .1, loc=(0, -.75, .9), rot=(90, 0, 0), color=INK, bevel=.02, group="key")
    box((.09, .1, .24), loc=(0, -.75, .76), color=INK, bevel=.02, group="key")

@icon("coins-chest", view=(24, 0, 18))
def coins_chest():
    chest(WOOD, BLUE, DARKWOOD)
    ball((.86, .5, .42), loc=(0, 0, .95), color=GOLD, group="heap")
    for x, y, z, rx, ry in [(-.5, .2, 1.3, -20, -30), (.45, .22, 1.34, -15, 28), (0, .1, 1.52, -5, 4), (-.3, -.3, 1.22, 25, -14), (.4, -.32, 1.18, 30, 20)]:
        face(x, y, z, .36, rot=(rx, ry, 0))
    box((.44, .14, .42), loc=(0, -.66, .66), color=GOLD, bevel=.07)
    face(.56, -.66, .98, .3, rot=(-14, 14, 0))
    flat(-.95, -.95, .12, .36, tilt=(12, -8, 0))

def pearl_ball(x, y, z, r, color=NACRE):
    g = f"pearl{len(parts())}"
    ball(r, loc=(x, y, z), color=color, gloss=.85, group=g)
    # a soft shine sunk into the upper left
    v = np.array((-.42, -.72, .55)); v /= np.linalg.norm(v)
    ball(r * .22, loc=tuple(np.array((x, y, z)) + v * r * .86), color=WHITE, glow=1.2, group=g)

def clam(trim=None, r=1.2):
    """An open clam: the fan lid stands at the back, the scalloped bowl lies in front; the hinge is at y = .5."""
    n, a0, a1 = 7, 6, 174
    outline = []
    for t in np.linspace(0, 1, n * 12 + 1):
        a = math.radians(a0 + (a1 - a0) * t); k = r * (1 + .1 * abs(math.sin(math.pi * n * t)) ** .7)
        outline.append((k * math.cos(a), k * math.sin(a)))
    edge = list(outline)
    outline += [(-.42 * r, -.16 * r), (.42 * r, -.16 * r)]
    lid = [extrude(outline, .28, loc=(0, .55, 0), color=SHELL, bevel=.09)]
    for i in range(1, n):
        a = math.radians(a0 + (a1 - a0) * i / n)
        lid.append(tube([(.2 * r * math.cos(a), .4, .2 * r * math.sin(a)), (.88 * r * math.cos(a), .4, .88 * r * math.sin(a))], [.035, .085], color=INSIDE, group="rib"))
    if trim:
        lid.append(tube([(x, .42, z) for x, z in edge], .085, color=trim))
    spin(lid, (-10, 0, 0), (0, .55, 0))
    b = lathe([(0, -.52), (.55, -.46), (.95, -.24), (1.0, 0), (.86, .02), (.6, -.1), (0, -.16)], loc=(0, -.12, 0), color=SHELL)
    b.scale = (r * .98, r * .66, 1)
    rim = []
    for i in range(140):
        a = 2 * math.pi * i / 140; k = .95 * r * (1 + .06 * abs(math.sin(6.5 * a)))
        rim.append((k * math.cos(a), -.12 + .66 * k * math.sin(a), 0))
    tube(rim, .11 if trim else .1, closed=True, color=trim or INSIDE)
    ball((.8 * r, .5 * r, .08), loc=(0, -.12, -.1), color=BLUSH, group="bed")

@icon("pearl", view=(27, 0, 16))
def pearl():
    clam()
    pearl_ball(0, -.2, .4, .56)

@icon("pearls-handful", view=(22, 0, 18))
def pearls_handful():
    pearl_ball(.05, .42, .62, .66)
    pearl_ball(-.68, -.22, -.02, .66)
    pearl_ball(.66, -.34, -.08, .66)

@icon("pearls-pouch", view=(18, 0, 16))
def pearls_pouch():
    lathe([(0, -1.0), (.72, -.98), (1.04, -.7), (1.08, -.34), (.9, .06), (.6, .36), (.5, .5), (0, .5)], color=VELVET, gloss=.3)
    lathe([(.46, .42), (.62, .64), (.92, .86), (.82, .93), (.55, .8), (0, .74)], color=VELVET, gloss=.3, group="neck")
    for x, y, z, r in [(-.42, .12, .98, .33), (.42, .14, .99, .33), (0, .25, 1.24, .35), (-.2, -.3, 1.02, .33), (.28, -.28, 1.0, .31)]:
        pearl_ball(x, y, z, r)
    ring(.55, .11, loc=(0, 0, .47), rot=(90, 0, 0), color=GOLD, group="rope")
    tube(curve([(.12, -.6, .45), (.32, -.9, .2), (.34, -1.06, -.1)]), .1, color=GOLD, group="rope")
    tube(curve([(.08, -.6, .45), (-.1, -.9, .22), (-.18, -1.05, .02)]), .1, color=GOLD, group="rope")
    pearl_ball(.98, -.62, -.76, .28)

@icon("pearls-chest", view=(25, 0, 18))
def pearls_chest():
    chest(TEAL, GOLD, "0F8C88")
    ball((.84, .48, .26), loc=(0, 0, .95), color=BLUSH, group="heap")
    for x, y, z in [(-.56, .2, 1.2), (-.19, .24, 1.28), (.19, .24, 1.3), (.56, .2, 1.2), (-.4, -.14, 1.17), (0, -.1, 1.23), (.4, -.14, 1.17),
                    (-.57, -.38, 1.05), (-.2, -.42, 1.06), (.2, -.42, 1.06), (.57, -.38, 1.05), (-.18, .08, 1.55), (.2, .08, 1.53)]:
        pearl_ball(x, y, z, .23)
    pearl_ball(0, -.68, .6, .2)

@icon("pearls-treasure", view=(27, 0, 16))
def pearls_treasure():
    clam(trim=GOLD, r=1.45)
    ball((1.0, .6, .3), loc=(0, -.08, -.02), color=BLUSH, group="heap")
    for x, y, z in [(-.9, -.05, .16), (-.62, .24, .3), (-.3, .3, .4), (.3, .3, .4), (.62, .24, .3), (.9, -.05, .16),
                    (-.62, -.3, .2), (-.3, -.46, .18), (.04, -.52, .17), (.38, -.46, .18), (.68, -.3, .2),
                    (-.5, -.02, .45), (-.16, -.14, .5), (.18, -.14, .5), (.52, -.02, .45), (0, .2, .58),
                    (-.3, .08, .74), (.3, .08, .74)]:
        pearl_ball(x, y, z, .235 + .025 * math.sin(x * 9 + z * 7), NACRE2 if math.sin(x * 13 + z * 11) > .45 else NACRE)
    pearl_ball(0, -.04, 1.06, .42)
    for x, y, z, r in [(-1.3, -.82, -.44, .4), (1.3, -.82, -.44, .4)]:
        flat(x, y, z, r, tilt=(10, 0, 0))
        flat(x * .99, y, z + .14, r, tilt=(14, x * 6, 0))
    pearl_ball(-.74, -1.02, -.36, .25, NACRE2)
    pearl_ball(.78, -1.02, -.36, .25)
    pearl_ball(-1.3, -.86, -.04, .24)

def padlock(open_):
    box((1.9, .72, 1.45), loc=(0, 0, -.45), color=GOLD, bevel=.24)
    z, lift = .28, .42 if open_ else 0
    pts = [(-.55, 0, z - .2)] + [(-.55 * math.cos(t), 0, z + .42 + lift + .55 * math.sin(t)) for t in np.linspace(0, math.pi, 20)]
    pts += [(.55, 0, z + lift + (.12 if open_ else -.2))]
    if open_: pts = [(-.55, 0, z - .2), (-.55, 0, z + .2)] + pts[1:]
    s = tube(pts, .18, color=STEEL, gloss=.7)
    if open_: spin([s], (0, 0, -18), (-.55, 0, 0))
    cyl(.24, .14, loc=(0, -.36, -.3), rot=(90, 0, 0), color=INK, bevel=.03, group="k")
    extrude(soften([(-.09, .1), (.09, .1), (.16, -.42), (-.16, -.42)], .05), .14, loc=(0, -.36, -.35), color=INK, bevel=.02, group="k")

@icon("ui-lock")
def lock(): padlock(False)

@icon("ui-unlock")
def unlock(): padlock(True)

@icon("ui-check")
def check():
    tube([(-.85, 0, .06), (-.26, 0, -.52)], .33, color=GREEN, group="v")
    tube([(-.26, 0, -.52), (.9, 0, .66)], .33, color=GREEN, group="v")

@icon("ui-close")
def close():
    cyl(1.12, .45, rot=(90, 0, 0), color=RED, bevel=.18)
    ring(1.02, .13, loc=(0, -.17, 0), color="C9271F")
    t, L = .19, .7
    plus = [(-t, L), (t, L), (t, t), (L, t), (L, -t), (t, -t), (t, -L), (-t, -L), (-t, -t), (-L, -t), (-L, t), (-t, t)]
    extrude(soften(plus, .1), .24, loc=(0, -.29, 0), rot=(0, 45, 0), color=WHITE, bevel=.07)

@icon("ui-trophy")
def trophy():
    lathe([(0, -.2), (.2, -.16), (.52, .06), (.72, .42), (.8, 1.0), (.9, 1.04), (.9, 1.16), (.72, 1.18), (.66, 1.02), (0, .9)], color=GOLD, gloss=.7)
    for s in (-1, 1):
        ring(.34, .11, loc=(s * .78, 0, .66), start=-105 if s > 0 else 75, turn=210, color=GOLD, group="h")
    cyl(.17, .46, loc=(0, 0, -.34), color=GOLD)
    cyl(.5, .18, loc=(0, 0, -.6), color=YELLOW)
    cyl(.66, .42, loc=(0, 0, -.88), color=WOOD, bevel=.1, r2=.56)
    extrude(star(.37, .5), .16, loc=(0, -.78, .55), color=YELLOW, bevel=.05)

@icon("ui-bounties")
def bounties():
    box((1.85, .3, 2.25), color=WOOD, bevel=.14)
    box((1.48, .14, 1.78), loc=(0, -.18, -.1), color=CREAM, bevel=.06)
    box((.92, .26, .36), loc=(0, -.27, 1.04), color=STEEL, bevel=.1, group="clip")
    ring(.17, .085, loc=(0, -.25, 1.28), color=STEEL, group="clip")
    for z in (.28, -.48):
        extrude(soften([(-.55, .05), (-.33, .26), (-.14, .08), (.36, .5), (.58, .27), (-.15, -.38)], .07), .16, loc=(0, -.28, z), color=ORANGE, bevel=.05)

@icon("ui-island", view=(20, 0, 16))
def island():
    cyl(1.42, .3, loc=(0, 0, -.98), color=WATER, bevel=.14)
    ball((1.1, .95, .5), loc=(0, 0, -.9), color=SAND)
    p = curve([(-.15, 0, -.6), (.16, 0, -.05), (.18, 0, .5), (.02, 0, .95)])
    tube(p, [.2, .17, .15, .14], color=WOOD)
    top = np.array((0, -.02, 1.0))
    leaf = lambda pts: extrude(loop(pts), .16, loc=tuple(top), color=LEAF, bevel=.07)
    leaf([(0, .1), (-.55, .36), (-1.05, .14), (-1.3, -.42), (-.8, -.1), (-.3, -.14)])
    leaf([(0, .1), (.55, .36), (1.05, .14), (1.3, -.42), (.8, -.1), (.3, -.14)])
    for s in (-1, 1):
        extrude(loop([(0, -.05), (s * .08, .48), (s * .5, .8), (s * 1.0, .7), (s * .62, .42), (s * .34, .02)]), .16, loc=(0, .14, 1.0), color=GREEN, bevel=.07)
    for x in (-.19, .2):
        ball(.19, loc=(x, -.18, .84), color=DARKWOOD)

@icon("ui-ticket")
def ticket():
    w, h, n = 1.35, .85, .24
    o = [(-w, -h), (w, -h)]
    o += [(w - n * math.cos(t), n * math.sin(t)) for t in np.linspace(-math.pi / 2, math.pi / 2, 16)]
    o += [(w, h), (-w, h)]
    o += [(-w + n * math.cos(t), n * math.sin(t)) for t in np.linspace(math.pi / 2, -math.pi / 2, 16)]
    a = [extrude(o, .3, color=GOLD, bevel=.09),
         extrude(rect(1.82, 1.34, .16), .12, loc=(0, -.15, 0), color=YELLOW, bevel=.04),
         extrude(star(.56, .5), .18, loc=(0, -.24, -.02), color=ORANGE, bevel=.06)]
    spin(a, (0, -18, 0))

if __name__ == "__main__": main()
