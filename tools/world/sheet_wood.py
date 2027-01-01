"""The wood sheet: planks, rope, posts, painted wood, log ends, brass, iron and awning cloth. python sheet_wood.py OUT.png"""
import math
import sys

from svgkit import W, Sheet, oval, shape, shine, smooth, stroke, taper

s = Sheet()


def plank(name, y0, y1, light, base, deep, ink, knots, grain=7, seed=1):
    """A clean board. The mesh puts the outer tenth of the row on the board's bevels, so ink there outlines every board."""
    r = s.row(name, y0, y1, seed)
    h, R = r.h, r.r
    r.fill((0, light), (.3, base), (.72, base), (1, deep))
    ks = [(x * W, y * h, k * h) for x, y, k in knots]
    for i in range(grain):  # grain lines run along the board and swing round the knots
        y = h * (.2 + .62 * (i + .5) / grain) + R.uniform(-2, 2)
        x, ph = R.uniform(0, 200), R.uniform(0, 6)
        while x < W - 90:
            L = min(R.uniform(150, 380), W + 60 - x)
            pts = []
            for j in range(15):
                px = x + L * j / 14
                py = y + 2.4 * math.sin(px / 70 + ph)
                for kx, ky, kr in ks:
                    for wrap in (-W, 0, W):
                        d = (px - kx - wrap) / (kr * 1.7)
                        py += math.copysign(kr * .75, y - ky) * math.exp(-d * d) * max(0, 1 - abs(y - ky) / (h * .6))
                pts.append((px, py))
            dark = R.random() < .68
            r.add(taper(pts, R.uniform(3, 5), deep if dark else light, .75 if dark else .8))
            x += L + R.uniform(40, 120)
    for kx, ky, kr in ks:
        r.add(oval(kx, ky, kr * 1.15, kr * .62, base, 0, 1, deep, 3.5) + oval(kx, ky, kr * .66, kr * .34, deep, 0, .9) + oval(kx - kr * .12, ky - kr * .06, kr * .26, kr * .12, ink, 0, .8))
    r.band(h * .12, h * .055, "#fff", .33, 1.2)
    for x in (.13, .47, .81):
        r.add(oval(x * W + R.uniform(-40, 40), h * .19, 26, h * .02 + 1, "#fff", 0, .4))
    r.band(0, h * .075, ink)
    r.band(h * .925, h * .075, ink)


plank("tan", 0, 128, "#ffdf9e", "#f7bd6c", "#dc8f42", "#6b3416", [(.72, .5, .2)], 6)
plank("brown", 128, 256, "#f6a765", "#dd7c40", "#b65528", "#54220f", [(.27, .52, .2)], 6)
plank("dark", 256, 384, "#b0683f", "#8c4728", "#69301c", "#34130c", [(.85, .5, .19)], 6)
plank("grey", 384, 512, "#dbe6f4", "#aebfd8", "#8296b8", "#364264", [(.24, .5, .19)], 6)

# rope: fat, evenly twisted strands. 16 strands in 1024 px
r = s.row("rope", 512, 576)
r.fill((0, "#6b3a14"), (1, "#6b3a14"))
g = s.gradient([(0, "#ffeab0"), (.45, "#f6c469"), (1, "#cf8a38")])
for i in range(16):
    x = i * 64
    d = f"M{x - 34} 62C{x - 22} 40 {x + 4} 8 {x + 34} 2C{x + 58} -1 {x + 84} 1 {x + 88} 7C{x + 72} 22 {x + 52} 56 {x + 26} 62C{x + 4} 65 {x - 24} 65 {x - 34} 62Z"
    r.add(shape(d, f"url(#{g})", "#6b3a14", 3.6) + stroke(f"M{x + 2} 50C{x + 18} 42 {x + 34} 24 {x + 46} 14", "#c98538", 2.6, .8) + oval(x + 46, 9, 12, 2.8, "#fff", -10, .75))

# posts and trunks: soft rings like a palm's, seen on round wood
r = s.row("bark", 576, 704)
r.fill((0, "#c67a48"), (.35, "#a65d34"), (1, "#7c3d22"))
for i in range(8):
    x = i * 128 + 20
    c = [(x + 9 * math.sin(k / 8 * math.pi), 128 * k / 8) for k in range(9)]
    r.add(taper([(a, b * 1.1 - 6) for a, b in c], 7, "#54230f", .85, (.6, .3)) + taper([(a + 7, b * .85 + 6) for a, b in c], 4, "#e2a06c", .7))
    for y in (34, 78):
        q = x + 34 + r.r.uniform(0, 26)
        r.add(taper([(q + 9 * k, y + r.r.uniform(-2, 2) + 3 * math.sin(k)) for k in range(6)], 4, "#7c3d22", .8))
r.band(9, 6, "#ffd2a4", .5, 1.5)


def painted(name, y0, y1, light, base, deep, ink):
    r = s.row(name, y0, y1)
    r.fill((0, light), (.35, base), (.7, base), (1, deep))
    for x0, y in ((60, 40), (330, 26), (560, 44), (800, 31)) if name == "red" else ():  # the white boards are stretched into signs: keep them plain
        r.add(taper([(x0 + 24 * k, y + 1.6 * math.sin(k * .9)) for k in range(9)], 3.4, deep, .75))
    r.band(9, 4, "#fff", .45, 1)
    for x in (150, 480, 905):
        r.add(oval(x, 13, 24, 2.6, "#fff", 0, .8))
    r.band(0, 4.5, ink)
    r.band(59.5, 4.5, ink)


painted("red", 704, 768, "#ff7a62", "#f2453c", "#c4262f", "#5c0f1a")
painted("white", 768, 832, "#ffffff", "#fff5e2", "#ecd2ac", "#8a5a34")

# eight 128 px tiles: three log ends, three beam ends, brass, iron. The mesh uses the middle 120 px of each
r = s.row("tiles", 832, 960)
wood = s.glow([(0, "#ffe6ad"), (.6, "#f8c274"), (1, "#e39a4c")])
sawn = s.glow([(0, "#f3a866"), (.6, "#dc8448"), (1, "#bd6432")])
for i in range(8):
    x = i * 128
    r.raw(f'<rect x="{x}" width="128" height="128" fill="{["#54230f", "#6b3416"][i > 2] if i < 6 else ("#7a4a08", "#1f2742")[i - 6]}"/>')
    if i < 3:
        r.raw(oval(x + 64, 64, 57, 57, f"url(#{wood})"))
    elif i < 6:  # deeper than the logs: slivers of these ends show between the boards of every deck
        r.raw(f'<rect x="{x + 7}" y="7" width="114" height="114" rx="16" fill="url(#{sawn})"/>')
    if i < 6:
        cx, cy = x + 64 + (i % 3 - 1) * 5, 64 + (i % 2) * 5
        for q, k in enumerate((42, 28, 14)):
            r.raw(oval(cx, cy, k, k * (.94 + .03 * q), "none", 20 * i, .9, "#d98b42" if i < 3 else "#b35c2c", 4))
        r.raw(oval(cx, cy, 4.5, 4.5, "#b8682c"))
        a = 1.1 + i * 1.9
        r.raw(taper([(cx + math.cos(a) * k, cy + math.sin(a) * k) for k in (50, 40, 30, 20)], 6, "#8f4a1e", .9, (1, 0)))
        r.raw(oval(x + 40, 26, 13, 4, "#fff", -28, .7))
brass = s.gradient([(0, "#fff2a0"), (.45, "#ffc93c"), (1, "#e08c12")])
iron = s.gradient([(0, "#9fb0d2"), (.45, "#5f6f98"), (1, "#3d4870")])
for i, g in ((6, brass), (7, iron)):
    x = i * 128
    r.raw(f'<rect x="{x + 7}" y="7" width="114" height="114" rx="16" fill="url(#{g})"/>')
    r.raw(shine(x + 34, 28, 1.3, -25, .9))
    r.raw(oval(x + 88, 98, 20, 5, "#fff", -25, .22))

# awning cloth: 64 px stripes, plump, each with its own shade
r = s.row("cloth", 960, 1024)
red, cream = s.gradient([(0, "#ff7a62"), (.4, "#f2453c"), (1, "#c4262f")]), s.gradient([(0, "#ffffff"), (.5, "#fff5e2"), (1, "#f0d6ae")])
for i in range(16):
    x = i * 64
    r.raw(f'<rect x="{x}" width="64" height="64" fill="url(#{red if i % 2 == 0 else cream})"/>')
    r.raw(stroke(f"M{x + 14} 6V40", "#fff", 5, .4 if i % 2 == 0 else .9))
    r.raw(f'<rect x="{x + 54}" width="10" height="64" fill="{"#a81c28" if i % 2 == 0 else "#dcb98c"}" opacity=".45"/>')
r.band(58, 6, "#5c0f1a")

if __name__ == "__main__":
    s.save(sys.argv[1])
