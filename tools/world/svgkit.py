"""Draws the world's three texture sheets as clean vector art, in the style of the fish models.

Style, read off the fish: strong clean colour, one soft light-to-dark gradient, few and deliberate markings,
a dark outline in a deep shade of the thing's own colour (never black), and small white shine marks.
No brush strokes, no noise, no scratches.

A sheet is 1024 x 1024 px of full-width rows that repeat sideways. The rows stay exactly where they were
(BAND and TILE in tools/forge/forge.js), so every model in the game takes the new sheet with no change to its mesh.
"""
import math
import pathlib
import random
import subprocess
import tempfile

W = 1024


def n(x):
    return f"{x:.2f}".rstrip("0").rstrip(".")


class Row:
    """One row of a sheet, y0 to y1 px from the top. Draw with y from 0 to self.h; x wraps round at 1024."""

    def __init__(self, sheet, name, y0, y1, seed=1):
        self.sheet, self.name, self.y0, self.h = sheet, name, y0, y1 - y0
        self.r = random.Random(f"{name}{seed}")
        self.parts = []

    def raw(self, svg):
        """SVG drawn once. Use it only for things that already repeat, such as a full-width band."""
        self.parts.append(svg)

    def add(self, svg):
        """SVG drawn three times, a sheet width apart, so that it carries on over the left and right edge."""
        self.parts.append("".join(f'<g transform="translate({dx} 0)">{svg}</g>' for dx in (-W, 0, W)))

    def fill(self, *stops):
        """Top-to-bottom gradient behind the row: (offset 0..1, colour), ..."""
        g = self.sheet.gradient(stops)
        self.raw(f'<rect width="{W}" height="{self.h}" fill="url(#{g})"/>')

    def band(self, y, h, colour, opacity=1.0, soft=0):
        f = f' filter="url(#{self.sheet.blur(soft)})"' if soft else ""
        self.raw(f'<rect x="-60" y="{n(y)}" width="{W + 120}" height="{n(h)}" fill="{colour}" opacity="{opacity}"{f}/>')

    def wave(self, y, amp, periods, phase=0.0, amp2=0.0, periods2=0, steps=128):
        """Points of a line that meets itself at the sheet's edge."""
        return [(x, y + amp * math.sin(2 * math.pi * periods * x / W + phase) + amp2 * math.sin(2 * math.pi * periods2 * x / W + phase * 2.3))
                for x in (i * W / steps for i in range(-2, steps + 3))]


def smooth(points, closed=False):
    """Path data for a smooth curve through the points."""
    p = list(points)
    m = len(p)
    get = (lambda i: p[i % m]) if closed else (lambda i: p[max(0, min(m - 1, i))])
    d = [f"M{n(p[0][0])} {n(p[0][1])}"]
    for i in range(m if closed else m - 1):
        a, b, c, e = get(i - 1), get(i), get(i + 1), get(i + 2)
        d.append(f"C{n(b[0] + (c[0] - a[0]) / 6)} {n(b[1] + (c[1] - a[1]) / 6)} {n(c[0] - (e[0] - b[0]) / 6)} {n(c[1] - (e[1] - b[1]) / 6)} {n(c[0])} {n(c[1])}")
    return "".join(d) + ("Z" if closed else "")


def stroke(d, colour, width, opacity=1.0, extra=""):
    return f'<path d="{d}" fill="none" stroke="{colour}" stroke-width="{n(width)}" stroke-linecap="round" stroke-linejoin="round" opacity="{opacity}" {extra}/>'


def shape(d, fill, ink=None, width=0, opacity=1.0, extra=""):
    s = f' stroke="{ink}" stroke-width="{n(width)}" stroke-linejoin="round"' if ink else ""
    return f'<path d="{d}" fill="{fill}"{s} opacity="{opacity}" {extra}/>'


def taper(points, wide, colour, opacity=1.0, ends=(0.0, 0.0)):
    """A pen line: thickest in the middle, thin at the ends, like the rays on a fin."""
    left, right, m = [], [], len(points)
    for i, (x, y) in enumerate(points):
        a, b = points[max(0, i - 1)], points[min(m - 1, i + 1)]
        L = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
        t = i / (m - 1)
        e = ends[0] * (1 - t) + ends[1] * t
        w = wide / 2 * (e + (1 - e) * math.sin(math.pi * t) ** 0.7)
        nx, ny = -(b[1] - a[1]) / L * w, (b[0] - a[0]) / L * w
        left.append((x + nx, y + ny))
        right.append((x - nx, y - ny))
    return shape(smooth(left + right[::-1], True), colour, opacity=opacity)


def oval(x, y, rx, ry, fill, turn=0, opacity=1.0, ink=None, width=0, extra=""):
    s = f' stroke="{ink}" stroke-width="{n(width)}"' if ink else ""
    return f'<ellipse cx="{n(x)}" cy="{n(y)}" rx="{n(rx)}" ry="{n(ry)}" fill="{fill}"{s} opacity="{opacity}" transform="rotate({n(turn)} {n(x)} {n(y)})" {extra}/>'


def shine(x, y, s=1.0, turn=-20, opacity=.85):
    """The fish's shine mark: one white oval and a small dot after it."""
    a = math.radians(turn)
    return oval(x, y, 9 * s, 4.2 * s, "#fff", turn, opacity) + oval(x + math.cos(a) * 16 * s, y + math.sin(a) * 16 * s, 3.4 * s, 2.8 * s, "#fff", turn, opacity)


class Sheet:
    def __init__(self, width=W, height=W, clear=False):
        """clear: keep the empty parts see-through."""
        self.defs, self.rows, self.count = [], [], 0
        self.width, self.height, self.clear = width, height, clear

    def row(self, name, y0, y1, seed=1):
        self.rows.append(Row(self, name, y0, y1, seed))
        return self.rows[-1]

    def gradient(self, stops, flat=False, box=True):
        """Id of a gradient, top to bottom (flat: left to right) over the shape that uses it. Fill with url(#id)."""
        self.count += 1
        i = f"g{self.count}"
        x2, y2 = (1, 0) if flat else (0, 1)
        self.defs.append(f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}">' + "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops) + "</linearGradient>")
        return i

    def glow(self, stops, cx=.35, cy=.3, r=.8):
        """Id of a round gradient, lit from the top left."""
        self.count += 1
        i = f"g{self.count}"
        self.defs.append(f'<radialGradient id="{i}" cx="{cx}" cy="{cy}" r="{r}">' + "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops) + "</radialGradient>")
        return i

    def blur(self, s):
        i = "b" + n(s).replace(".", "_")
        d = f'<filter id="{i}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="{s}"/></filter>'
        if d not in self.defs:
            self.defs.append(d)
        return i

    def svg(self):
        body = ""
        for r in self.rows:
            self.defs.append(f'<clipPath id="clip-{r.name}"><rect width="{W}" height="{r.h}"/></clipPath>')
            body += f'<g transform="translate(0 {r.y0})"><g clip-path="url(#clip-{r.name})">{"".join(r.parts)}</g></g>\n'
        return f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.width}" height="{self.height}" viewBox="0 0 {self.width} {self.height}" color-interpolation-filters="sRGB"><defs>{"".join(self.defs)}</defs>\n{body}</svg>'

    def save(self, png):
        """Render with the Chromium that Playwright brings."""
        png = pathlib.Path(png).resolve()
        with tempfile.TemporaryDirectory() as t:
            page = pathlib.Path(t) / "sheet.html"
            page.write_text(f"<!doctype html><style>body{{margin:0}}svg{{display:block}}</style>{self.svg()}", "utf-8")
            js = ("const{chromium}=require('playwright');(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:+process.argv[3],height:+process.argv[4]}});"
                  "await p.goto('file://'+process.argv[1]);await p.screenshot({path:process.argv[2],omitBackground:process.argv[5]==='1'});await b.close()})()")
            subprocess.run(["node", "-e", js, str(page), str(png), str(self.width), str(self.height), "1" if self.clear else "0"], check=True)
        print(png)
