"""The sea sheet: three corals, bone, crystal, kraken skin, two bricks, falling water and snow. python sheet_sea.py OUT.png

These rows also dress small shop goods (fish on ice, boxes, bottles), so each one has to read well in any small crop.
"""
import math
import sys

from svgkit import W, Sheet, oval, shape, smooth, stroke, taper

s = Sheet()


def coral(name, y0, light, base, deep, ink, bud, seed):
    """Smooth coral skin with round polyps. The row wraps once round each thin branch, so top and bottom stay close in colour."""
    r = s.row(name, y0, y0 + 96, seed)
    R = r.r
    r.fill((0, light), (.22, base), (.75, base), (1, deep))
    g = s.glow([(0, bud), (1, light)], .4, .3, .75)
    for i in range(16):  # an even, slightly shaken pattern never shows clumps when it repeats
        x = (i + .5) * W / 16 + R.uniform(-5, 5)
        y = (26 if i % 2 else 66) + R.uniform(-4, 4)
        q = R.uniform(9, 12)
        r.add(oval(x, y + 2.5, q + 2, q, deep, 0, .8))
        r.add(oval(x, y, q, q * .9, f"url(#{g})", 0, 1, ink, 2.4))
        r.add(oval(x, y + 1, q * .4, q * .32, ink, 0, .8) + oval(x - q * .42, y - q * .46, q * .26, q * .16, "#fff", -28, .95))
        for dx, dy, k in ((30, 12, 4), (36, -9, 2.6), (8, 38 if i % 2 else -38, 3.4)):
            r.add(oval(x + dx, y + dy, k, k * .9, bud, 0, .85))


coral("coralpink", 0, "#ff9dbb", "#ff6f9b", "#e24680", "#7d1445", "#ffd3e0", 2)
coral("coralorange", 96, "#ffb55a", "#ff9130", "#e96a18", "#7c2c08", "#ffe09a", 3)
coral("coralviolet", 192, "#cda2ff", "#a873f5", "#7f48d8", "#3a1680", "#ecd8ff", 4)

# bone: warm ivory with a few soft grooves along its length
r = s.row("bone", 288, 384)
r.fill((0, "#fffdf2"), (.4, "#fbeed2"), (.72, "#f0d9b0"), (1, "#dcb988"))
for x0, y, L, k in ((40, 34, 250, 5), (380, 58, 300, 5.5), (740, 30, 230, 5), (180, 74, 210, 4.5), (820, 72, 260, 4.5), (560, 22, 120, 4)):
    r.add(taper([(x0 + L * j / 10, y + 5 * math.sin(j * .55 + x0)) for j in range(11)], k, "#cfa470", .8))
    r.add(taper([(x0 + 12 + L * .8 * j / 10, y + 6 + 5 * math.sin(j * .55 + x0)) for j in range(11)], 3, "#ffffff", .8))
for x, y in ((335, 30), (700, 66), (1000, 48)):
    r.add(oval(x, y, 6, 4.5, "#cfa470", 0, .85) + oval(x + 15, y + 7, 3.4, 2.8, "#cfa470", 0, .85))
r.band(8, 5, "#ffffff", .8, 1.2)

# crystal: big flat panes, light at the tip (top of the row) and deep at the foot, with bright edges between them
r = s.row("crystal", 384, 512)
r.fill((0, "#f4c8ff"), (.35, "#c97bff"), (.7, "#9a4df0"), (1, "#6c2bd0"))
pa = s.gradient([(0, "#ffe6ff"), (.5, "#e3a0ff"), (1, "#b265fa")])
pb = s.gradient([(0, "#d391ff"), (.5, "#a052f2"), (1, "#5f22bf")])
xs = [0, 92, 190, 262, 380, 470, 556, 668, 742, 850, 936]
tops = [x + d for x, d in zip(xs, (30, 44, 16, 50, 26, 46, 20, 40, 28, 48, 22))]
for i, x in enumerate(xs):
    x2, t2 = (xs[i + 1], tops[i + 1]) if i + 1 < len(xs) else (W, tops[0] + W)
    if i % 2 == 0:
        r.add(shape(f"M{tops[i]} -4L{t2} -4L{x2} 132L{x} 132Z", f"url(#{pa})", opacity=.62))
    elif i % 4 == 1:
        r.add(shape(f"M{tops[i]} -4L{t2} -4L{x2} 132L{x} 132Z", f"url(#{pb})", opacity=.75))
for i, x in enumerate(xs):
    x2, t2 = (xs[i + 1], tops[i + 1]) if i + 1 < len(xs) else (W, tops[0] + W)
    if i % 3 == 0:  # a cut corner at the foot of some panes
        a, b = (x + (tops[i] - x) * .42, 132 - 136 * .42), (x2 + (t2 - x2) * .2, 132 - 136 * .2)
        r.add(shape(f"M{a[0]} {a[1]}L{b[0]} {b[1]}L{x2} 132L{x} 132Z", "#5a1fb8", opacity=.45) + stroke(f"M{a[0]} {a[1]}L{b[0]} {b[1]}", "#f6d6ff", 2.6, .9))
    r.add(stroke(f"M{tops[i]} -4L{x} 132", "#4a1796", 6, .35) + stroke(f"M{tops[i] - 1} -4L{x - 1} 132", "#fff0ff", 3, .95))
for i in (0, 3, 6, 8):
    r.add(taper([(tops[i] + 20, 14), (tops[i] + 15, 32), (tops[i] + 10, 50)], 8, "#fff", .9) + oval(tops[i] + 6, 64, 3, 4, "#fff", 0, .9))

# kraken: skin in the top half (the arm shows y 3 to 58, mirrored), suckers in the lower half.
# Every sucker cup is cut from the one at x 490, y 97 with a reach of 38 px, so that one must stay exactly there.
r = s.row("kraken", 512, 640)
r.fill((0, "#b08cf2"), (.2, "#8f63e0"), (.45, "#6f43c6"), (1, "#54309f"))
# Going round a thick arm the skin is stretched about eight times, so the round spots are drawn wide and low here.
for i in range(8):
    x, y = i * W / 8 + 30 + r.r.uniform(-9, 9), (16, 37, 26)[i % 3] + r.r.uniform(-2, 2)
    r.add(oval(x, y, r.r.uniform(30, 40), r.r.uniform(5, 6.5), "#5a32ad", 0, .85) + oval(x + 62, y + 11, 15, 2.8, "#5a32ad", 0, .8) + oval(x + 58, y - 7, 10, 2, "#d2bbff", 0, .85))
r.band(5, 5, "#fff", .4, 1.5)
cup = s.glow([(0, "#ffe9f1"), (.7, "#ffb3cd"), (1, "#f58bb4")], .4, .3, .8)
for i in range(-5, 6):
    x = 490 + i * W / 11
    r.add(oval(x, 97, 37, 34, "#3a1c7a") + oval(x, 97, 31, 29, f"url(#{cup})") + oval(x, 98, 15, 14, "#c4527f", 0, 1, "#8e2c5c", 3) + oval(x - 15, 80, 7, 3.6, "#fff", -30, .95))


def bricks(name, y0, light, base, deep, mortar, shade):
    """Two courses of plump rounded bricks. The mortar line at the bottom closes against the next repeat."""
    r = s.row(name, y0, y0 + 96)
    r.fill((0, mortar), (1, mortar))
    g = s.gradient([(0, light), (.35, base), (.72, base), (1, deep)])
    step = W / 5
    for row in (0, 1):
        for i in range(5):
            x, y = (i + row * .5) * step + 3, row * 48 + 3
            r.add(f'<rect x="{x}" y="{y + 2}" width="{step - 7}" height="42" rx="11" fill="{shade}"/>'
                  f'<rect x="{x}" y="{y}" width="{step - 7}" height="40" rx="11" fill="url(#{g})"/>')
            r.add(oval(x + 27, y + 9, 13, 3.2, "#fff", 0, .85) + oval(x + 48, y + 9, 4, 2.8, "#fff", 0, .85))
            if (i + row) % 3 == 0:
                r.add(taper([(x + 104 + 9 * k, y + 26 + 2 * math.sin(k)) for k in range(8)], 4, deep, .8))


bricks("brickwhite", 640, "#ffffff", "#fff6e6", "#efd8b8", "#c99f78", "#a5764f")
bricks("brickred", 736, "#ff8268", "#f2493f", "#ca2a32", "#8c2028", "#5c0f1a")

# falling water: smooth ribbons that run down the row, white foam at its foot
r = s.row("falls", 832, 960)
r.fill((0, "#7be9fb"), (.4, "#35cdf0"), (.8, "#16a9dc"), (1, "#0f8ec6"))
for i in range(16):
    x, dark = i * 64 + r.r.uniform(-8, 8), i % 2
    wide, y2 = r.r.uniform(15, 24), r.r.uniform(92, 122)
    pts = [(x + 13 * math.sin(k / 9 * 2.4 + .3), -14 + (y2 + 14) * k / 9) for k in range(10)]
    r.add(taper(pts, wide, "#0f8ec6" if dark else "#c9f8ff", .55 if dark else .8, (1, .1)))
    if not dark and i % 4 == 0:
        r.add(taper([(a + 3, b * .75) for a, b in pts], 7, "#ffffff", .95, (1, .1)))
foam = [(i * W / 24, 113 + (6 if i % 2 else -4) + (3 if i % 3 else -2)) for i in range(-2, 27)]
r.raw(shape(smooth(foam) + "V140H-90Z", "#9feafa"))
for i in range(24):
    x, y = i * W / 24 + 12, 125 + (i % 3) * 2
    q = (15, 11, 13)[i % 3]
    r.add(oval(x, y, q, q * .92, "#ffffff"))
for i in range(9):
    x = i * W / 9 + 30
    r.add(oval(x, 96 + (i % 3) * 4, 4.4, 4.4, "#ffffff", 0, .95) + oval(x + 13, 88 + (i % 2) * 6, 2.8, 2.8, "#ffffff", 0, .95))

# snow and crushed ice: soft mounds, pale blue in the hollows
r = s.row("snow", 960, 1024)
r.fill((0, "#f4faff"), (.5, "#dcedff"), (1, "#a9cdf2"))
hill = s.gradient([(0, "#ffffff"), (.35, "#dff0ff"), (1, "#a9cdf2")])
for y, k, ph in ((24, 4, 0), (42, 5, 2.2)):
    d = smooth(r.wave(y, 5, k, ph, 2, 2 * k + 1))
    r.raw(shape(d + "V90H-40Z", f"url(#{hill})"))
for i in range(8):
    x = i * 128 + 44
    r.add(oval(x, 12 + (i % 3) * 3, 11, 2.8, "#fff") + oval(x + 50, 51 + (i % 2) * 5, 3.4, 2.8, "#fff", 0, .95))

if __name__ == "__main__":
    s.save(sys.argv[1])
