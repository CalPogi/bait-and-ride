from paint import *

# --- rods: one shape for all, each in its own material -------------------------------------------------------------
def rod(pole, c2=None, grip=None, reel="D9E2EC", core="FF7A3C", ring="FFC93C", float_="FF4B3E", float2="FFFFFF", cord="FFFFFF", over="", under="", inside="", mark="", bobber=None, lumps=None, hub="", pts=None, line_="D5DEE8"):
    """pole: its colour. inside(limb): marks on the pole; over(limb), under(limb): things on it; mark: on the reel's face."""
    L = Limb(pts or [(62, 438), (190, 270), (318, 132), (430, 84)], lumps or [40, 35, 29, 23, 16]); f = lambda q: q(L) if callable(q) else q
    tip = L.at(1); s = wire(f"M{tip[0]:.0f} {tip[1] + 4:.0f}C{tip[0] + 26:.0f} {tip[1] + 60:.0f} {tip[0] + 6:.0f} 170 442 232", cord, 5, 6, None)
    s += f(under) + part(L.d, pole, c2, inside=f(inside), shines=[])
    if grip: s += part(Limb([L.at(t) for t in (0, .05, .1, .15, .2)], [44, 43, 41]).d, grip, shines=[])
    s += "".join(part(ell(*[round(v) for v in L.at(t, -1.35)], r), ring, line=9) + fill(ell(*[round(v) for v in L.at(t, -1.35)], r * .42), INK[0]) for t, r in ((.62, 14), (.84, 12)))
    p = L.at(.3, -1.0); cx, cy = p[0] + 46, p[1] + 50
    s += part(Limb([L.at(.3), (cx, cy)], [20, 20]).d, ring)
    s += part(Limb([(cx + 8, cy + 4), (cx + 62, cy + 62)], [9, 9]).d, ring, line=11) + part(ell(cx + 74, cy + 74, 21), core, shines=[(cx + 67, cy + 66, 6, 5)])
    s += part(ell(cx, cy, 68), reel, shines=[(cx - 32, cy - 36, 13, 8, -45), (cx - 13, cy - 50, 5)]) + part(ell(cx, cy, 39), core, line=9, shines=[(cx - 14, cy - 18, 8, 5, -40)]) + (mark and g(mark, cx - 256, cy - 256)) + hub
    s += f(over)
    s += "".join(shine(*L.at(t, .42), rx, 6, L.angle(t), .8) for t, rx in ((.43, 20), (.5, 6)))
    if bobber: return s + bobber
    s += wire("M442 322v26a24 24 0 1 1 -46 10", line_, 8, 7)
    return s + part(ell(442, 276, 42), float2, inside=fill("M380 276h124v-60h-124z", float_) + stroke("M396 276h92", None, 9), shines=[(424, 256, 11, 8, -35)])

@icon("rod-bamboo", "3A2A10")
def _(): 
    leaf = lambda x, y, a, k=1: g(part("M256 256C282 214 330 204 366 214C348 252 306 276 256 256z", "5BC236", inside=stroke("M262 254Q310 244 350 220", "2F8A24", 6)), x - 256, y - 256, a, k)
    return rod("E9BE4E", "D99A2C", reel="C98B4A", core="7ED348", ring="8FCF3F", inside=lambda L: "".join(fill(L.band(t, .018), "B5741D") + fill(L.band(t + .02, .02), "FBE08C") for t in (.12, .28, .44, .6, .76, .9)), over=lambda L: leaf(*L.at(.66, .5), -95) + leaf(*L.at(.67, .5), -20, .8) + leaf(*L.at(.66, .5), -165, .85))

def reel_at(L): p = L.at(.3, -1.0); return p[0] + 46, p[1] + 50
def merged(limbs, c, c2=None, shines=()):
    """Several bars as one shape: one outline round them all."""
    return "".join(stroke(q.d, None, 2 * LINE) for q in limbs) + "".join(part(q.d, c, c2, line=0, rim=False) for q in limbs) + "".join(shine(*q) for q in shines)
def bands(L, ts, c, w=.035, line=7): return "".join(part(L.band(t, w, 1.12), c, line=line, rim=False) for t in ts)

@icon("rod-driftwood", "4A2E1C")
def _():
    twigs = lambda L: merged([Limb([L.at(.52), (150 + 20, 150), (150, 100)], [22, 16, 13]), Limb([(172, 152), (122, 142)], [13, 11]), Limb([L.at(.8), (326, 62), (352, 40)], [17, 13, 11])], "D9B48A", "B88A62")
    rope = lambda L: bands(L, (.07, .125, .18, .235), "FFE7A8", .05, 9)
    return rod("D9B48A", "A97C56", reel="B9804E", core="E8C48A", ring="AAB6C2", float_="FF5A3C", lumps=[41, 33, 33, 22, 18], under=twigs, over=rope,
               inside=lambda L: stroke(blob([L.at(t, .1 if i % 2 else -.15) for i, t in enumerate((.36, .45, .54, .62))], False), "8A5E3C", 8) + fill(ell(*[round(v) for v in L.at(.72, .15)], 11, 11), "7A4E30"))

@icon("rod-fiberglass", "0E2A5C")
def _():
    return rod("2E9BFF", "1670E0", grip="F4F9FF", reel="F4F9FF", core="2E9BFF", ring="BFD8F0", float_="2E9BFF", cord="FFFFFF",
               bobber=wire("M442 334v18a23 23 0 1 1 -44 10", "D5DEE8", 8, 7) + part("M442 204C458 236 486 260 486 296A44 44 0 0 1 398 296C398 260 426 236 442 204z", "2E9BFF", "1260D0", inside=fill("M390 290q52 22 104 0v22q-52 22 -104 0z", "FFFFFF"), shines=[(422, 274, 9, 15, 35)]),
               inside=lambda L: fill(L.band(.27, .09), "FFFFFF") + fill(L.band(.39, .03), "FFFFFF") + fill(L.band(.72, .05), "FFFFFF") + fill(L.band(.93, .07), "FFFFFF"))

@icon("rod-coral", "6E1730")
def _():
    def arms(L):
        A = lambda t, dx, dy, r=19: Limb([L.at(t), (L.at(t, .5)[0] + dx * .4, L.at(t, .5)[1] + dy * .6), (L.at(t, .5)[0] + dx, L.at(t, .5)[1] + dy)], [r, r * .85, r * .8])
        a, b, c = A(.43, -80, -46, 23), A(.65, -26, -88, 21), A(.86, -10, -62, 17)
        twig = lambda q, t, dx, dy: Limb([q.at(t), (q.at(t)[0] + dx, q.at(t)[1] + dy)], [14, 13])
        return merged([a, b, c, twig(a, .5, -4, -54), twig(b, .45, -50, -22), twig(b, .6, 36, -30), twig(c, .4, 38, -26)], "FF6B78", "F4485F")
    star_ = lambda L: part(star(*L.at(.12, .2), 52, 5, .52, 12), "FFB52E", line=9, shines=[])
    return rod("FF6B78", "F4485F", reel="FFB52E", core="FF6B78", ring="FFD466", float_="FF8A3D", under=arms, over=star_,
               inside=lambda L: "".join(fill(ell(*[round(v) for v in L.at(t, s)], 8), "FFB3B8") for t, s in ((.27, .2), (.37, -.35), (.56, .2), (.74, -.2))))

@icon("rod-carbon", "12121C")
def _():
    fin = lambda L: part(poly([L.at(.02, .7), (28, 372), L.at(.2, .8)], 8) , "FF3048", line=10) + part(poly([L.at(.38, .6), (L.at(.4)[0] - 62, L.at(.4)[1] - 30), L.at(.56, .6)], 8), "FF3048", line=10)
    dia = wire("M442 332v22a22 22 0 1 1 -42 10", "D5DEE8", 8, 7) + part(poly([(442, 214), (480, 276), (442, 340), (404, 276)], 14), "FF3048", shines=[(430, 250, 7, 14, 35)])
    return rod("525868", "2B2F3C", grip="FF3048", reel="474D5E", core="FF3048", ring="FF3048", lumps=[34, 28, 21, 16, 12], under=fin, bobber=dia,
               inside=lambda L: "".join(fill(L.band(t, w), "FF3048") for t, w in ((.44, .1), (.57, .025), (.93, .07))))

@icon("rod-pearl", "6B2E5C")
def _():
    def pearl(x, y, r): return part(ell(round(x), round(y), r), "FFFFFF", "F2BEE6", line=9, shade=(-7, -9), shines=[(x - r * .35, y - r * .4, r * .22)])
    def shell(L):
        x, y = reel_at(L); pts = [(x, y + 58)]
        a = [math.radians(v) for v in np.linspace(-112, 112, 6)]
        rim = [(x + 82 * math.sin(v), y - 74 * math.cos(v) + 4) for v in a]
        d = f"M{x - 26:.0f} {y + 66:.0f}L{rim[0][0]:.0f} {rim[0][1]:.0f}" + "".join(f"A26 26 0 0 1 {p[0]:.0f} {p[1]:.0f}" for p in rim[1:]) + f"L{x + 26:.0f} {y + 66:.0f}Q{x:.0f} {y + 76:.0f} {x - 26:.0f} {y + 66:.0f}z"
        ribs = "".join(stroke(f"M{x:.0f} {y + 58:.0f}L{(p[0] + q[0]) / 2:.0f} {(p[1] + q[1]) / 2 - 22:.0f}", "E58CC4", 9) for p, q in zip(rim, rim[1:]) ) 
        ribs = "".join(stroke(f"M{x:.0f} {y + 60:.0f}L{p[0]:.0f} {p[1]:.0f}", "E070B8", 9) for p in rim[1:-1])
        return part(d, "FFC4E4", "FF93C9", inside=ribs, shines=[(x - 46, y - 32, 12, 7, -45)]) + pearl(x, y + 46, 27)
    beads = lambda L: "".join(pearl(*L.at(t, .85), r) for t, r in ((.1, 31), (.47, 37), (.68, 30), (.87, 23)))
    return rod("FFF0F6", "F0B8DC", reel="FFB0D8", core="FFFFFF", ring="FFC93C", over=lambda L: beads(L) + shell(L),
               bobber=wire("M442 318v28a24 24 0 1 1 -46 10", "D5DEE8", 8, 7) + pearl(442, 276, 45))

@icon("rod-trident", "5A2E08")
def _():
    def head(L):
        x, y = L.at(1)
        prong = lambda p, r: Limb(p, r).d
        tip = lambda px, py, a, k=1: g(poly([(256, 196), (292, 262), (256, 248), (220, 262)], 8), px - 256, py - 240, a, k)
        bars = [Limb([(0, 20), (0, -118)], [17, 15]), Limb([(0, 8), (-55, -8), (-68, -50), (-66, -88)], [19, 17, 15, 13]), Limb([(0, 8), (55, -8), (68, -50), (66, -88)], [19, 17, 15, 13])]
        barbs = [poly([(px, py - 58), (px + 32, py + 8), (px, py - 5), (px - 32, py + 8)], 7) for px, py in ((0, -116), (-66, -86), (66, -86))]
        s = "".join(stroke(q.d, None, 2 * LINE) for q in bars) + "".join(stroke(d, None, 2 * LINE) for d in barbs)
        s += "".join(part(q.d, "FFCE2E", "F2A200", line=0, rim=False) for q in bars) + "".join(part(d, "FFE056", "FFB300", line=0) for d in barbs)
        s += part(ell(0, 8, 27), "35D6F0", line=10, shines=[(-9, -2, 7, 5, -40)])
        return f'<g transform="translate({x + 14:.0f} {y - 8:.0f}) rotate(48) scale(1.08)">{s}</g>'
    return rod("2F8FF0", "1A5FC8", grip="FFC93C", reel="FFC93C", core="35D6F0", ring="FFC93C", float_="35D6F0", pts=[(62, 438), (170, 295), (268, 190), (352, 130)], over=head,
               inside=lambda L: "".join(fill(L.band(t, .035), "FFC93C") for t in (.42, .53, .93)))

@icon("rod-storm", "141B4E")
def _():
    bolt = lambda pts: part(poly(pts, 7), "FFE43A", "FFB300", line=11)
    big = lambda L: g(bolt([(236, 20), (128, 160), (188, 160), (138, 272), (280, 112), (214, 112), (286, 20)]), 16, 10)
    def cloud(L):
        x, y = L.at(.12); cs = [(x - 36, y + 2, 34), (x, y - 30, 42), (x + 38, y - 34, 30), (x + 14, y + 8, 34)]
        return "".join(stroke(ell(a, b, r), None, 2 * LINE) for a, b, r in cs) + "".join(f'<path d="{ell(a, b, r)}" fill="#E4EEFF"/>' for a, b, r in cs) + shine(x - 8, y - 48, 16, 9, -30, 1)
    zap = wire("M442 330v22a23 23 0 1 1 -44 10", "D5DEE8", 8, 7) + bolt([(438, 214), (396, 292), (434, 290), (414, 356), (492, 262), (448, 264), (482, 214)])
    return rod("5A6CF0", "3340B0", reel="8FA4FF", core="FFE43A", ring="FFE43A", under=big, over=cloud, bobber=zap, inside=lambda L: "".join(fill(L.band(t, .03), "FFE43A") for t in (.5, .92)))

@icon("rod-leviathan", "06333A")
def _():
    def sail(L):
        s = ""
        for t0, t1, h in ((.04, .32, 104), (.34, .6, 128), (.62, .82, 104), (.83, .98, 76)):
            a, b = L.at(t0, .4), L.at(t1, .4); m = L.at(t0 + .02, 1); n = L.N[L.i(t0)]; v = L.T[L.i(t0)]
            tip = (m[0] + n[0] * h - v[0] * 30, m[1] + n[1] * h - v[1] * 30); mid = L.at((t0 + t1) / 2, 1); c = (mid[0] + n[0] * h * .18, mid[1] + n[1] * h * .18)
            s += part(f"M{a[0]:.0f} {a[1]:.0f}Q{m[0] + n[0] * h * .5:.0f} {m[1] + n[1] * h * .5:.0f} {tip[0]:.0f} {tip[1]:.0f}Q{c[0]:.0f} {c[1]:.0f} {b[0]:.0f} {b[1]:.0f}z", "C55CF0", "8E34D0", line=11,
                      inside=stroke(f"M{a[0]:.0f} {a[1]:.0f}L{tip[0]:.0f} {tip[1]:.0f}", "F0B8FF", 8))
        return s
    butt = lambda L: part(blob([(70, 414), (104, 450), (82, 466), (58, 486), (54, 458), (26, 458), (46, 436), (48, 416)], t=.5), "C55CF0", "8E34D0", line=11)
    return rod("20C4A8", "0E8C86", reel="20C4A8", core="FFD93A", ring="C55CF0", float_="C55CF0", under=lambda L: sail(L) + butt(L),
               inside=lambda L: "".join(stroke(f"M{L.at(t, -.9)[0]:.0f} {L.at(t, -.9)[1]:.0f}Q{L.at(t + .06, 0)[0]:.0f} {L.at(t + .06, 0)[1]:.0f} {L.at(t, .9)[0]:.0f} {L.at(t, .9)[1]:.0f}", "86F0D0", 8) for t in (.1, .22, .36, .47, .58, .69, .8)),
               mark=fill("M256 222C270 250 270 262 256 290C242 262 242 250 256 222z", "5A1E90"))

@icon("rod-magma", "3A0E0C")
def _():
    def rocks(L):
        s = ""
        for t, side, r, a in ((.44, 1.35, 60, 40), (.7, 1.4, 42, 5), (.92, 1.2, 30, 30)):
            x, y = L.at(t, side); pts = [(x + r * k * math.cos(math.radians(a + d)), y + r * k * math.sin(math.radians(a + d))) for d, k in ((0, 1.15), (62, .85), (125, 1.05), (185, .9), (245, 1.15), (305, .85))]
            s += part(poly(pts, 9), "A8605A", "733640", line=12, inside=stroke(f"M{x - r * .5:.0f} {y + r * .1:.0f}L{x - r * .05:.0f} {y - r * .15:.0f}L{x + r * .1:.0f} {y + r * .3:.0f}L{x + r * .6:.0f} {y + r * .05:.0f}", "FFC22E", 14))
        return s
    def boulder(L):
        x, y = L.at(.1, -.1); pts = [(x - 74, y - 10), (x - 44, y - 66), (x - 4, y - 40), (x + 36, y - 60), (x + 66, y - 8), (x + 40, y + 24), (x + 50, y + 54), (x - 8, y + 64), (x - 62, y + 44)]
        return part(poly(pts, 11), "A8605A", "733640", inside=stroke(f"M{x - 60:.0f} {y + 6:.0f}L{x - 22:.0f} {y - 10:.0f}L{x - 4:.0f} {y + 16:.0f}L{x + 26:.0f} {y - 6:.0f}L{x + 60:.0f} {y + 8:.0f}", "FF8A14", 22) + stroke(f"M{x - 60:.0f} {y + 6:.0f}L{x - 22:.0f} {y - 10:.0f}L{x - 4:.0f} {y + 16:.0f}L{x + 26:.0f} {y - 6:.0f}L{x + 60:.0f} {y + 8:.0f}", "FFE24A", 9), shines=[(x - 20, y - 32, 13, 7, -25)])
    def cracks(L):
        d = "M" + "L".join(f"{L.at(t, s)[0]:.0f} {L.at(t, s)[1]:.0f}" for t, s in ((.0, 0), (.1, -.35), (.18, .4), (.27, -.3), (.36, .35), (.45, -.4), (.54, .3), (.63, -.35), (.72, .35), (.81, -.3), (.9, .25), (1, 0)))
        return stroke(d, "FF7A12", 20) + stroke(d, "FFE24A", 8)
    return rod("94453F", "662A32", reel="A8605A", core="FF8A1F", ring="FF8A1F", float_="FF7A12", float2="FFE24A", under=rocks, inside=cracks, over=boulder, lumps=[42, 34, 32, 22, 18],
               mark=fill("M256 224C262 244 284 250 282 268C282 296 230 298 230 270C230 258 238 252 242 244C246 254 250 254 252 252C248 242 250 232 256 224z", "FFE24A"))

def blossom(x, y, r, a=0):
    petal = f"M0 0C{-r * .75:.0f} {-r * .25:.0f} {-r * .72:.0f} {-r * 1.05:.0f} {-r * .24:.0f} {-r * 1.08:.0f}L0 {-r * .88:.0f}L{r * .24:.0f} {-r * 1.08:.0f}C{r * .72:.0f} {-r * 1.05:.0f} {r * .75:.0f} {-r * .25:.0f} 0 0z"
    turn = lambda s: "".join(f'<g transform="rotate({a + 72 * i})">{s}</g>' for i in range(5))
    s = turn(stroke(petal, None, 2 * LINE)) + turn(part(petal, "FFC3DA", "FF86B5", line=4, ink="F26A9C", rim=False)) + f'<circle r="{r * .27:.0f}" fill="#FFD43A" stroke="#C2366B" stroke-width="7"/>'
    return f'<g transform="translate({x:.0f} {y:.0f})">{s}</g>'

@icon("rod-sakura", "5A1E2E")
def _():
    flowers = lambda L: blossom(*L.at(.08, .45), 50, 15) + blossom(*L.at(.58, .95), 70, -8) + blossom(*L.at(.91, 1.2), 50, 30)
    return rod("B0645A", "7E3C44", grip="FF8FBB", reel="FF9CC4", core="FFFFFF", ring="FFC93C", float_="FF6FA5", over=flowers, mark=g(blossom(256, 256, 27), 0, 0))

@icon("rod-galaxy", "1E0C4A")
def _():
    def dots(L): return "".join(fill(star(*L.at(t, s), r, 4, .38, 0, .1), c) for t, s, r, c in ((.09, -.1, 17, "FFFFFF"), (.23, .25, 12, "FFE45A"), (.44, -.1, 19, "FFE45A"), (.63, .2, 13, "FFFFFF"), (.76, -.2, 12, "7FE8FF"), (.9, .1, 10, "FFFFFF")))
    def ring_(L):
        x, y = reel_at(L); back = f"M{x - 108:.0f} {y:.0f}A108 34 0 0 1 {x + 108:.0f} {y:.0f}"; front = f"M{x + 108:.0f} {y:.0f}A108 34 0 0 1 {x - 108:.0f} {y:.0f}"
        w = lambda d: stroke(d, None, 40) + stroke(d, "FFD23F", 20)
        turn = lambda s: f'<g transform="rotate(-24 {x:.0f} {y:.0f})">{s}</g>'
        return turn(w(back)) + part(ell(x, y, 70), "FF8AD8", "A846E8", inside=stroke(f"M{x - 66} {y - 20}q66 22 132 -6", "FFC2EC", 14), shines=[(x - 30, y - 38, 14, 9, -45)]) + turn(w(front))
    big = lambda L: part(star(*L.at(.62, 1.9), 40, 5, .5, -15), "FFE45A", "FFB81F", line=10)
    return rod("7A52E8", "3E249A", reel="A846E8", core="FF8AD8", ring="7FE8FF", float_="7A52E8", float2="7FE8FF", inside=dots, over=ring_,
               bobber=wire("M442 318v28a24 24 0 1 1 -46 10", "D5DEE8", 8, 7) + part(star(442, 276, 58, 5, .52, 8), "FFE45A", "FFB81F", shines=[(426, 262, 8, 6, -35)]))

if __name__ == "__main__": main()
