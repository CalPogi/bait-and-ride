"""The nature sheet: rock, grass, sand, palm leaf, thatch and broad leaf. python sheet_nature.py OUT.png"""
import math
import sys

from svgkit import W, Sheet, oval, shape, shine, smooth, stroke, taper

s = Sheet()


def rounded(p, k):
    """Path of a polygon whose corners are rounded by up to k px."""
    d, m = "", len(p)
    for i in range(m):
        a, b, c = p[i - 1], p[i], p[(i + 1) % m]
        e = []
        for q in (a, c):
            L = math.hypot(q[0] - b[0], q[1] - b[1]) or 1
            f = min(k, L * .45) / L
            e.append((b[0] + (q[0] - b[0]) * f, b[1] + (q[1] - b[1]) * f))
        d += f"{'L' if i else 'M'}{e[0][0]:.1f} {e[0][1]:.1f}Q{b[0]:.1f} {b[1]:.1f} {e[1][0]:.1f} {e[1][1]:.1f}"
    return d + "Z"


# ---- rock: big rounded blocks, pale on top, blue at the foot. The mesh has its own facets, so the paint stays broad
INK, CREASE = "#2b3a63", "#6076a6"
r = s.row("rock", 0, 384)
r.fill((0, "#bac8e0"), (.4, "#8c9fc2"), (1, "#5c719f"))
tops = [("#e9f0fa", "#b3c2db", "#8c9fc2"), ("#ccd8ec", "#9aadcf", "#7489b4"), ("#adbedd", "#8296be", "#5c719f")]


def block(x, y, w, h, tone, seed):
    """One block: a front face, a paler top face and a darker right side, all with soft corners."""
    q = [math.sin(seed * 7.1 + i * 2.7) for i in range(8)]
    lid = 26 + 6 * q[0]
    a, b, c, e = (x + 8 * q[1], y + lid + 8 * q[2]), (x + w * .66 + 12 * q[3], y + lid + 10 + 6 * q[4]), (x + w, y + lid * .7 + 8 * q[5]), (x + w * .26 + 10 * q[6], y)
    top, face, low = tops[tone]
    front = s.gradient([(0, face), (1, low)])
    d = rounded([a, e, (x + w * .8, y + 4 * q[7]), c, (x + w + 4, y + h), (x - 4, y + h)], 24)
    r.add(shape(d, f"url(#{front})", CREASE, 4)
          + shape(rounded([(b[0], b[1]), (c[0] - 3, c[1] + 4), (x + w + 1, y + h), (b[0] + 14, y + h)], 14), low, opacity=.55)
          + shape(rounded([(a[0] + 5, a[1]), (e[0], e[1] + 4), (x + w * .8, y + 5 + 4 * q[7]), (c[0] - 5, c[1] + 2), b], 13), top, opacity=.92))
    r.add(shine(x + w * .3, y + lid + 22, 1.15, -8, .75))


for tone, y, h, row in ((0, 10, 260, [(-30, 330, 0), (290, 396, 10), (676, 324, -2)]),
                        (1, 176, 260, [(110, 370, 0), (470, 300, 12), (760, 384, -4)])):
    for i, (x, w, dy) in enumerate(row):
        block(x, y + dy, w, h, tone * 2 if tone else 0, i + tone * 9 + 1)
# a few clean pen cracks
for p in ([(196, 98), (208, 122), (199, 146)], [(585, 92), (572, 118), (584, 142)], [(400, 296), (413, 322), (404, 348)], [(850, 290), (837, 316), (848, 342)]):
    r.add(taper(p, 7, INK, .8, (.9, .1)))


# ---- grass: blades overlap like fish scales, tips up (the tips hang over the rim of a cap)
r = s.row("grass", 384, 576)
r.fill((0, "#3f9a2c"), (1, "#5fbe33"))
greens = [("#c9f25e", "#8fd83c", "#55b030"), ("#b4ea50", "#7bcb36", "#48a42e")]
fills = [s.gradient([(0, a), (.45, b), (1, c)]) for a, b, c in greens]
for j in range(6):
    m = 16
    for i in range(m):
        x = (i + (j % 2) / 2) * W / m
        y = -4 + j * 34 + r.r.uniform(-5, 5)
        w, h, lean = 37 + r.r.uniform(-2, 3), 82, r.r.uniform(-9, 9)
        d = f"M{x - w:.1f} {y + h}C{x - w:.1f} {y + h * .45:.1f} {x - w * .5 + lean:.1f} {y + 8:.1f} {x + lean:.1f} {y:.1f}C{x + w * .5 + lean:.1f} {y + 8:.1f} {x + w:.1f} {y + h * .45:.1f} {x + w:.1f} {y + h}Z"
        r.add(shape(d, f"url(#{fills[(i * 5 + j * 3) % 7 % 2]})", "#2f8a2c", 3.6) + taper([(x + lean * .8, y + 14), (x + lean * .4, y + 30), (x, y + 48)], 3.4, "#4aa52f", .8, (.2, .4)))
        if (i * 3 + j * 5) % 8 == 0:
            r.add(oval(x + lean - 9, y + 15, 7, 3, "#fff", -42, .7))


# ---- sand: smooth and warm. An island mound runs up and down this row, so everything here is soft
r = s.row("sand", 576, 704)
r.fill((0, "#ffe9b6"), (.5, "#ffe2a4"), (1, "#fbd790"))
for y, a, k, ph in ((34, 7, 2, .4), (84, 8, 3, 2.1)):
    r.raw(f'<path d="{smooth(r.wave(y, a, k, ph, 2.5, 5))}" fill="none" stroke="#f0c47c" stroke-width="13" opacity=".38" filter="url(#{s.blur(5)})"/>')
for i in range(26):
    r.add(oval(r.r.uniform(0, W), r.r.uniform(12, 118), r.r.uniform(1.6, 2.8), 1.8, "#dca45a", 0, .6))


# ---- leaves: a bright midrib with rays, like a fin, and a dark rim along both edges
def leaf(name, y0, y1, light, base, deep, ink, rib, rays, slant, rim):
    r = s.row(name, y0, y1)
    h, m = r.h, r.h / 2
    r.fill((0, deep), (.2, base), (.49, light), (.51, base), (.82, base), (1, deep))
    for i in range(rays):
        x = i * W / rays
        for up in (1, -1):
            c = [(x, m), (x + slant * .45, m - up * m * .42), (x + slant, m - up * m * .96)]
            r.add(taper(c, h * .045 + 1.5, deep, .85, (.9, .2)) + taper([(a + W / rays * .42, b) for a, b in c], h * .03 + 1.5, light, .75, (.4, .1)))
    r.band(m - h * .05, h * .1, deep, .55)
    r.band(m - h * .032, h * .064, rib)
    r.band(0, rim, ink)
    r.band(h - rim, rim, ink)
    return r


leaf("palm", 704, 832, "#b5ec4c", "#6fcb38", "#36962f", "#14552c", "#e6ff8c", 16, 60, 8)

# ---- thatch: rounded straw tufts in two layers, tips down
r = s.row("thatch", 832, 960)
r.fill((0, "#e0a03c"), (1, "#8a5218"))
straw = [s.gradient([(0, a), (.55, b), (1, c)]) for a, b, c in (("#f2c04e", "#ffdc74", "#fff0a4"), ("#e6ac42", "#f9cb5c", "#ffe48a"))]
for j, (y, h, off) in enumerate(((-30, 152, 0), (-60, 128, 16), (-80, 92, 6))):
    for i in range(32):
        x, L, k = i * 32 + off, h + r.r.uniform(-11, 9), r.r.uniform(-5, 5)
        d = f"M{x - 17} {y}L{x + 17} {y}C{x + 20:.1f} {y + L * .6:.1f} {x + 13 + k:.1f} {y + L * .92:.1f} {x + k:.1f} {y + L:.1f}C{x - 13 + k:.1f} {y + L * .92:.1f} {x - 20:.1f} {y + L * .6:.1f} {x - 17} {y}Z"
        r.add(shape(d, f"url(#{straw[(i + j) % 2]})", "#a5651f", 3) + taper([(x + k * .3, y + L * .55), (x + k * .7, y + L * .72), (x + k, y + L * .88)], 3, "#d08f34", .85))
r.band(0, 5, "#8a5218", .8)

leaf("leaf", 960, 1024, "#8fe05a", "#3fb84a", "#1f8a44", "#0c4a30", "#d2ff9a", 16, 40, 5)

if __name__ == "__main__":
    s.save(sys.argv[1])
