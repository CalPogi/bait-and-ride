from iconkit import *

@icon("coin")
def coin():
    cyl(1, .3, rot=(90, 0, 0), color=GOLD, bevel=.1)
    ring(.8, .07, loc=(0, -.15, 0), color=YELLOW)
    ring(.13, .055, loc=(0, -.18, .36), color=ORANGE, group="a")
    tube([(0, -.18, .2), (0, -.18, -.42)], .07, color=ORANGE, group="a")
    tube([(-.22, -.18, .08), (.22, -.18, .08)], .06, color=ORANGE, group="a")
    ring(.4, .07, loc=(0, -.18, -.05), start=195, turn=150, color=ORANGE, group="a")

@icon("ui-daily")
def daily():
    box((1.9, .5, 1.75), color=CREAM, bevel=.16)
    box((1.96, .56, .55), loc=(0, 0, .68), color=RED, bevel=.16)
    for x in (-.5, .5): cyl(.11, .5, loc=(x, -.05, 1.0), color=STEEL)
    extrude(soften([(-.55, 0), (-.35, .2), (-.12, -.05), (.4, .5), (.6, .3), (-.12, -.45)], .07), .22, loc=(0, -.32, -.27), color=GREEN)

@icon("egg")
def egg():
    lathe([(0, -1)] + [(.82 * math.sin(t) * (1 + .16 * math.cos(t)), -math.cos(t) * 1.02) for t in np.linspace(.08, math.pi - .08, 30)] + [(0, 1.02)], color=CREAM)
    for x, z, r in [(-.35, .35, .2), (.3, .05, .24), (-.25, -.4, .22), (.2, .62, .13), (.45, -.5, .14), (-.62, -.05, .12)]:
        y = -math.sqrt(max(.01, 1 - (z / 1.02) ** 2 - (x / .84) ** 2)) * .78
        ball((r, .06, r), loc=(x, y, z), rot=(-z * 35, 0, x * 55), color=TEAL, group="s")

@icon("rod-bamboo")
def rod():
    p = curve([(-.95, 0, -.95), (-.2, 0, -.15), (.5, 0, .7), (.95, 0, 1.05)])
    tube(p, [.13, .11, .08, .045], color=GREEN)
    tube([(-1.0, 0, -1.0), (-.62, 0, -.58)], .17, color=DARKWOOD)
    cyl(.27, .3, loc=(-.18, -.12, -.42), rot=(90, 0, 0), color=STEEL); cyl(.12, .42, loc=(-.18, -.14, -.42), rot=(90, 0, 0), color=RED)
    tube(curve([(.95, 0, 1.05), (.98, 0, .5), (.9, 0, .1)]), .035, color=WHITE)
    ball(.14, loc=(.9, 0, -.02), color=RED)

if __name__ == "__main__": main()
