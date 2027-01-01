"""Draws icons in the style of the fish icons: flat bright colour that deepens downward, a darker crescent along the lower edge,
pale oval shines at the top, a thick outline in a dark shade of the icon's own colour, and a white sticker border.

    from paint import *
    @icon("bait-worm", ink="5A1630")
    def worm(): return part(path, "F58FA8", shines=[...]) + face(300, 180)
    python3 items.py [names]   ->  out/NAME.png (512 px, see-through) and out/_items.png (all of them, each also at phone size)

Canvas 512 x 512, y down. Every function returns SVG text; later text lies on top.
"""
import math, os, sys, json, subprocess, colorsys, base64
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = HERE + "/../../.."
LINE = 13
_icons, _n, INK = {}, [0], ["4A1A14"]

def icon(name, ink="4A1A14"):
    def w(f): _icons[name] = (f, ink); return f
    return w
def _id(): _n[0] += 1; return f"i{_n[0]}"
def mix(a, b, t):
    A, B = [[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in (a, b)]
    return "".join(f"{round(x + (y - x) * t):02X}" for x, y in zip(A, B))
def deep(c, k=.16):
    """The same colour, deeper and a little warmer or cooler: never grey."""
    h, l, s = colorsys.rgb_to_hls(*[int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    h += (-.018 if h < .2 or h > .85 else .02) * (k / .16); l *= 1 - k; s = min(1, s * 1.12)
    return "".join(f"{round(v * 255):02X}" for v in colorsys.hls_to_rgb(h % 1, l, s))

def part(d, c, c2=None, inside="", shines=(), line=LINE, shade=(-9, -13), k=.17, ink=None, rim=True, turn=0):
    """One piece: the closed SVG path d in colour c (c2 at the bottom). inside: marks, cut off at its edge. shines: (x, y, rx, ry, turn)."""
    i = _id(); ink = ink or INK[0]; c2 = c2 or deep(c, .07)
    s = f'<defs><linearGradient id="{i}g" x1="0" y1="0" x2="{.25 if not turn else turn}" y2="1"><stop offset=".15" stop-color="#{c}"/><stop offset="1" stop-color="#{c2}"/></linearGradient><clipPath id="{i}c"><path d="{d}"/></clipPath>'
    s += f'<mask id="{i}m" maskUnits="userSpaceOnUse" x="-50" y="-50" width="620" height="620"><rect x="-50" y="-50" width="620" height="620" fill="#fff"/><path d="{d}" fill="#000" transform="translate({shade[0]} {shade[1]})"/></mask>'
    s += f'<mask id="{i}r" maskUnits="userSpaceOnUse" x="-50" y="-50" width="620" height="620"><rect x="-50" y="-50" width="620" height="620" fill="#fff"/><path d="{d}" fill="#000" transform="translate(-3 9)"/></mask></defs>'
    s += f'<path d="{d}" fill="url(#{i}g)"/><g clip-path="url(#{i}c)">{inside}<path d="{d}" fill="#{deep(c, .5)}" opacity="{k * 2.2:.2f}" mask="url(#{i}m)"/>'
    if rim: s += f'<path d="{d}" fill="#fff" opacity=".38" mask="url(#{i}r)"/>'
    s += "".join(shine(*q) for q in shines) + "</g>"
    return s + (f'<path d="{d}" fill="none" stroke="#{ink}" stroke-width="{line}" stroke-linejoin="round" stroke-linecap="round"/>' if line else "")
def shine(x, y, rx, ry=None, a=0, o=.82): return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry or rx}" transform="rotate({a} {x} {y})" fill="#fff" opacity="{o}"/>'
def fill(d, c, o=1, w=0, sc=None): return f'<path d="{d}" fill="#{c}" opacity="{o}"' + (f' stroke="#{sc or INK[0]}" stroke-width="{w}" stroke-linejoin="round"' if w else "") + "/>"
def stroke(d, c=None, w=8, o=1): return f'<path d="{d}" fill="none" stroke="#{c or INK[0]}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{o}"/>'
def wire(d, c, w=10, line=9, hi="FFFFFF", ink=None):
    """A bent wire or cord with an outline and a light line on it: hooks, rings, ropes, fishing line."""
    return stroke(d, ink, w + 2 * line) + stroke(d, c, w) + (f'<g transform="translate({-w * .16:.1f} {-w * .2:.1f})">{stroke(d, hi, w * .28, .65)}</g>' if hi else "")
def g(s, x=0, y=0, a=0, k=1, cx=256, cy=256): return f'<g transform="translate({x} {y}) rotate({a} {cx} {cy}) translate({cx} {cy}) scale({k}) translate({-cx} {-cy})">{s}</g>'

# outlines
def ell(x, y, rx, ry=None): ry = ry or rx; return f"M{x - rx} {y}a{rx} {ry} 0 1 1 {2 * rx} 0a{rx} {ry} 0 1 1 {-2 * rx} 0z"
def rrect(x, y, w, h, r=16): return f"M{x + r} {y}h{w - 2 * r}a{r} {r} 0 0 1 {r} {r}v{h - 2 * r}a{r} {r} 0 0 1 {-r} {r}h{-(w - 2 * r)}a{r} {r} 0 0 1 {-r} {-r}v{-(h - 2 * r)}a{r} {r} 0 0 1 {r} {-r}z"
def blob(pts, closed=True, t=1):
    """A smooth line through points."""
    p = list(pts); n = len(p); P = lambda i: p[i % n] if closed else p[max(0, min(n - 1, i))]; s = f"M{p[0][0]:.1f} {p[0][1]:.1f}"
    for i in range(n if closed else n - 1):
        a, b, c, d = P(i - 1), P(i), P(i + 1), P(i + 2)
        s += f"C{b[0] + (c[0] - a[0]) / 6 * t:.1f} {b[1] + (c[1] - a[1]) / 6 * t:.1f} {c[0] - (d[0] - b[0]) / 6 * t:.1f} {c[1] - (d[1] - b[1]) / 6 * t:.1f} {c[0]:.1f} {c[1]:.1f}"
    return s + ("z" if closed else "")
def poly(pts, r=10):
    """A polygon with soft corners."""
    s = ""; n = len(pts)
    for i in range(n):
        a, b, c = [np.array(pts[(i + j) % n], float) for j in (-1, 0, 1)]
        u, v = a - b, c - b; q = min(r, np.hypot(*u) * .45, np.hypot(*v) * .45); p, e = b + u / np.hypot(*u) * q, b + v / np.hypot(*v) * q
        s += f"{'L' if s else 'M'}{p[0]:.1f} {p[1]:.1f}Q{b[0]:.1f} {b[1]:.1f} {e[0]:.1f} {e[1]:.1f}"
    return s + "z"
def star(x, y, r, n=5, q=.5, a=0, soft=.16): return poly([(x + math.sin(math.pi * i / n + math.radians(a)) * r * (1 if i % 2 == 0 else q), y - math.cos(math.pi * i / n + math.radians(a)) * r * (1 if i % 2 == 0 else q)) for i in range(2 * n)], soft * r)
def line_pts(pts, n=40):
    p = [np.array(q, float) for q in pts]; p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]; o = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            o.append(.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return np.array(o + [p[-2]])
class Limb:
    """A tapering bar along points: .d is its outline, .at(t, side) a point on it (side -1 to 1), .band(t, w) a stripe across it."""
    def __init__(s, pts, radii):
        s.P = line_pts(pts); s.L = np.r_[0, np.cumsum(np.hypot(*np.diff(s.P, axis=0).T))]; s.L /= s.L[-1]
        T = np.gradient(s.P, axis=0); T /= np.hypot(*T.T)[:, None]; s.T = T; s.N = np.c_[T[:, 1], -T[:, 0]]
        s.R = np.interp(s.L, np.linspace(0, 1, len(radii)), radii)
        a, b = s.P + s.N * s.R[:, None], (s.P - s.N * s.R[:, None])[::-1]
        f = lambda q: " ".join(f"{x:.1f} {y:.1f}" for x, y in q[::4])
        r1, r0 = s.R[-1], s.R[0]
        s.d = f"M{f(a)} {a[-1][0]:.1f} {a[-1][1]:.1f}A{r1:.1f} {r1:.1f} 0 0 1 {b[0][0]:.1f} {b[0][1]:.1f}L{f(b)} {b[-1][0]:.1f} {b[-1][1]:.1f}A{r0:.1f} {r0:.1f} 0 0 1 {a[0][0]:.1f} {a[0][1]:.1f}z".replace("M", "M", 1)
    def i(s, t): return int(np.argmin(abs(s.L - t)))
    def at(s, t, side=0): i = s.i(t); return tuple(s.P[i] + s.N[i] * s.R[i] * side)
    def angle(s, t): v = s.T[s.i(t)]; return math.degrees(math.atan2(v[1], v[0]))
    def band(s, t, w=.05, out=1.0, bend=.35):
        """A stripe that bends with the round bar; out > 1 stands out from it."""
        e = []
        for q, sg in ((t, 1), (t + w, -1)):
            i = s.i(q); c = s.P[i] + s.T[i] * s.R[i] * bend; A, B = s.P[i] + s.N[i] * s.R[i] * out, s.P[i] - s.N[i] * s.R[i] * out
            e.append((A, c, B) if sg > 0 else (B, c, A))
        (a, c, b), (b2, c2, a2) = e; f = lambda p: f"{p[0]:.1f} {p[1]:.1f}"
        return f"M{f(a)}Q{f(c)} {f(b)}L{f(b2)}Q{f(c2)} {f(a2)}z"
def face(x, y, s=1, gap=86, look=0, mouth="smile", ink=None, blush="FF8FA0", sad=False, squash=.86):
    """The fish's face: two big glossy eyes, blush and an open smile. gap: between the eyes."""
    k = ink or "3A1210"; o = ""
    for sx, q in ((-1, 1), (1, squash)):
        ex = x + sx * gap / 2 * s; w, h = 21 * s * q, 25 * s
        o += f'<ellipse cx="{ex + sx * 7 * s}" cy="{y + 33 * s}" rx="{17 * s * q}" ry="{12 * s}" fill="#{blush}" opacity=".9"/>'
        if mouth == "sleepy": o += stroke(f"M{ex - w} {y}q{w} {h * .7} {2 * w} 0", k, 7 * s); continue
        o += f'<ellipse cx="{ex}" cy="{y}" rx="{w}" ry="{h}" fill="#{k}"/>' + shine(ex + 5 * s * q, y - 9 * s, 8 * s * q, 9 * s, 0, 1) + shine(ex - 7 * s * q, y + 9 * s, 4 * s, 4 * s, 0, 1)
        if mouth == "cross": o += stroke(f"M{ex - sx * 20 * s} {y - 22 * s}L{ex + sx * 20 * s} {y - 36 * s}", k, 9 * s)
    if mouth == "smile": o += f'<path d="M{x - 15 * s} {y + 14 * s}q{15 * s} {7 * s} {30 * s} 0q{1 * s} {28 * s} {-15 * s} {29 * s}q{-16 * s} {-1 * s} {-15 * s} {-29 * s}z" fill="#{k}" stroke="#{k}" stroke-width="{3 * s}" stroke-linejoin="round"/><ellipse cx="{x}" cy="{y + 35 * s}" rx="{9 * s}" ry="{7 * s}" fill="#F7766F"/>'
    elif mouth == "oh": o += f'<ellipse cx="{x}" cy="{y + 25 * s}" rx="{8 * s}" ry="{10 * s}" fill="#{k}"/>'
    elif mouth: o += stroke(f"M{x - 12 * s} {y + 21 * s}q{12 * s} {-10 * s if mouth == 'cross' else 9 * s} {24 * s} 0", k, 7 * s)
    return o
def sparkle(x, y, r, c="FFD95A", line=7): return fill(f"M{x} {y - r}Q{x + r * .16} {y - r * .16} {x + r} {y}Q{x + r * .16} {y + r * .16} {x} {y + r}Q{x - r * .16} {y + r * .16} {x - r} {y}Q{x - r * .16} {y - r * .16} {x} {y - r}z", c, 1, line)
def fish(name, x, y, w, a=0, flip=False):
    """A real fish icon, without its white border, for the tanks."""
    import io
    from scipy.ndimage import label
    im = np.asarray(Image.open(f"{ROOT}/assets/art/icons/{name}.png").convert("RGBA")).copy()
    pale = (im[..., 3] < 250) | (im[..., :3].min(-1) > 170); pale = np.pad(pale, 1, constant_values=True); l, _ = label(pale); im[(l == l[0, 0])[1:-1, 1:-1], 3] = 0
    f = io.BytesIO(); Image.fromarray(im).save(f, "PNG"); b = base64.b64encode(f.getvalue()).decode()
    return f'<image href="data:image/png;base64,{b}" x="{-w / 2}" y="{-w / 2}" width="{w}" height="{w}" transform="translate({x} {y}) rotate({a}) scale({-1 if flip else 1} 1)"/>'

def main(out=HERE + "/out"):
    from scipy.ndimage import distance_transform_edt as edt
    tag = os.path.basename(sys.argv[0])[:-3]; os.makedirs(out, exist_ok=True); names = sys.argv[1:] or list(_icons); svgs = {}
    for n in names:
        f, INK[0] = _icons[n]; svgs[n] = f'<svg xmlns="http://www.w3.org/2000/svg" width="1240" height="1240" viewBox="-54 -54 620 620">{f()}</svg>'
    json.dump(svgs, open(f"{out}/_{tag}.json", "w")); subprocess.run(["node", HERE + "/shot.js", out, tag], check=True)
    for n in names:
        a = np.asarray(Image.open(f"{out}/{n}.raw.png").convert("RGBA")).astype(float); os.remove(f"{out}/{n}.raw.png")
        al = a[..., 3] / 255; ys, xs = np.where(al > .1); m = 24
        a = np.pad(a, ((m, m), (m, m), (0, 0))); al = a[..., 3] / 255; y0, y1, x0, x1 = ys.min(), ys.max() + 2 * m, xs.min(), xs.max() + 2 * m
        a, al = a[y0:y1, x0:x1], al[y0:y1, x0:x1]; W = 21 * max(al.shape) / 1024                 # the white border, even on every icon
        d = edt(al < .5); w = np.clip(W - d + .5, 0, 1); w[al >= .5] = 1
        from scipy.ndimage import binary_fill_holes
        rgb = a[..., :3] * al[..., None] + 255 * (1 - al[..., None]); k = np.dstack([rgb, np.maximum(w, al) * 255]).clip(0, 255).astype("uint8")
        im = Image.fromarray(k, "RGBA"); im = im.crop(im.getbbox()); s = 508 / max(im.size); im = im.resize([round(v * s) for v in im.size], Image.LANCZOS)
        q = Image.new("RGBA", (512, 512), (255, 255, 255, 0)); q.paste(im, ((512 - im.width) // 2, (512 - im.height) // 2)); q.save(f"{out}/{n}.png")
    c = min(6, len(names)); S = Image.new("RGB", (c * 330, (len(names) + c - 1) // c * 290), "#FFF3DA")
    for i, n in enumerate(names):
        q = Image.open(f"{out}/{n}.png"); b = q.resize((270, 270), Image.LANCZOS); x, y = i % c * 330, i // c * 290; S.paste(b, (x + 6, y + 8), b); b = q.resize((44, 44), Image.LANCZOS); S.paste(b, (x + 280, y + 220), b)
    S.save(f"{out}/_{tag}.png")
