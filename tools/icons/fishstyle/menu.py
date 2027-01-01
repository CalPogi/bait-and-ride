from paint import *

def P(pts, c, c2=None, r=16, **k): return part(poly(pts, r), c, c2, **k)
def B(pts, c, c2=None, **k): return part(blob(pts), c, c2, **k)
def R(x, y, w, h, r, c, c2=None, **k): return part(rrect(x, y, w, h, r), c, c2, **k)
def E(x, y, rx, ry, c, c2=None, **k): return part(ell(x, y, rx, ry), c, c2, **k)
def turned(s, a, cx=256, cy=256): return f'<g transform="rotate({a} {cx} {cy})">{s}</g>'

GOLD, GOLD2 = "FFD534", "FFA318"
def coin(x, y, rx=104, h=46):
    """One fat coin lying flat."""
    ry = rx * .36
    side = f"M{x - rx} {y}v{h}a{rx} {ry} 0 0 0 {2 * rx} 0v{-h}z"
    return part(side, "F5A51C", "E08610") + E(x, y, rx, ry, "FFE04A", "FFC22A") + stroke(ell(x, y, rx * .62, ry * .55), "E8950F", 9)
def face_coin(x, y, r):
    return E(x, y, r, r, GOLD, GOLD2) + part(ell(x, y, r * .66), "FFE873", "FFC42C", line=8, rim=False) + part(star(x, y + 2, r * .42, q=.52), "FFA318", line=7) + shine(x - r * .6, y - r * .52, r * .2, r * .1, -40)
def check_path(x, y, k=1):
    return poly([(x + a * k, y + b * k) for a, b in ((-190, 6), (-118, -70), (-52, -6), (118, -164), (192, -88), (-50, 146))], 30 * k)
def arrow_up(x, top, w, sw, head, bot, c="5FE04A", c2="22A92C", ink="0F4A1C"):
    return P([(x, top), (x + w, top + head), (x + sw, top + head), (x + sw, bot), (x - sw, bot), (x - sw, top + head), (x - w, top + head)], c, c2, r=30, ink=ink,
             shines=[(x - w * .46, top + head * .68, 30, 12, -42), (x - w * .14, top + head * .34, 9, 8, 0)])

# --- the five that have to be right --------------------------------------------------------------------------------
@icon("ui-shop", "5A1A10")
def _():
    s = R(86, 130, 44, 270, 14, "B86A2E", "8E4A1C") + R(368, 130, 44, 270, 14, "B86A2E", "8E4A1C")
    s += fill("M120 190H384V330H120z", "7A3A1C")
    s += P([(408, 318), (470, 286), (470, 424), (408, 476)], "C9762F", "9C5420", r=14)
    s += R(54, 310, 356, 166, 22, "F0A345", "C9742A", inside=stroke("M172 350V480M292 350V480", "A85A1E", 10))
    s += P([(40, 296), (100, 266), (482, 266), (420, 306)], "FFCB6A", "F2A943", r=16) + R(36, 296, 390, 48, 20, "FFC45C", "E89A38", shines=[(86, 312, 30, 8)])
    for x, y, c in ((170, 272, "FF8A1E"), (342, 272, "FFD23F"), (256, 268, "4CC94A")):
        s += E(x, y, 44, 44, c, line=11, shines=[(x - 15, y - 15, 10, 7, -40)])
    up = s; s = ""
    top = [(104, 58), (414, 58), (470, 178), (44, 178)]
    def stripes(h):
        o = fill("M0 0H512V300H0z", "FFF8EC")
        for i in (0, 2, 4):
            a, b = 104 + 62 * i, 44 + 85.2 * i
            o += fill(f"M{a} 40L{a + 62} 40L{b + 85.2} {h}L{b} {h}z", "F23B2F")
        return o
    for i in range(5):
        x = 44 + 85.2 * i; c = ("F23B2F", "C9241E") if i % 2 == 0 else ("FFF8EC", "EAD9C4")
        s += part(f"M{x} 166H{x + 85.2}V196C{x + 85.2} 252 {x} 252 {x} 196z", *c)
    s += P([(414, 58), (448, 44), (490, 158), (470, 178)], "C9241E", "A81A18", r=12)
    s += part(poly(top, 24), "FFF8EC", "F6E6D0", inside=stripes(178), shines=[(122, 100, 12, 30, 28)])
    return up + g(s, 0, -24)

@icon("ui-tank", "10315C")
def _():
    front = rrect(40, 134, 356, 300, 38)
    s = P([(372, 140), (470, 96), (472, 372), (388, 430)], "1C86C8", "146AA6", r=30)
    s += P([(46, 150), (130, 82), (466, 92), (392, 150)], "BDEFFF", "8AD8F8", r=30)
    water = fill("M0 192Q64 172 128 192T256 192T384 192T512 192V512H0z", "2FB4F2") + fill("M0 192Q64 172 128 192T256 192T384 192T512 192V214Q448 194 384 214T256 214T128 214T0 214z", "C9F3FF")
    water += fill("M0 392Q130 340 256 372T512 366V520H0z", "FFDD8A") + fill("M0 412Q130 366 256 398T512 392V520H0z", "F5B84C")
    water += weed(346, 408, 170) + weed(88, 398, 104) + fish("clownfish", 208, 292, 238)
    s += part(front, "D6F6FF", "BCEBFC", inside=water, shines=[(74, 252, 12, 44, 0), (74, 318, 9, 11, 0)], k=.08)
    s += R(24, 112, 388, 62, 26, "3A5BD0", "24409E", shines=[(66, 132, 34, 8)]) + P([(396, 120), (468, 74), (484, 92), (484, 112), (406, 168)], "24409E", "1B3180", r=18)
    s += P([(30, 122), (116, 66), (478, 76), (404, 122)], "5B82F0", "3F63D8", r=22)
    return s + R(30, 420, 374, 52, 22, "3A5BD0", "24409E") 
def weed(x, y, h, c="4CC94A"): return part(Limb([(x, y), (x - 14, y - h * .35), (x + 14, y - h * .7), (x - 2, y - h)], [17, 19, 16, 10]).d, c, line=9)

@icon("ui-sell", "6A3405")
def _():
    s = arrow_up(336, 30, 150, 66, 168, 392)
    s += coin(166, 398, 128, 46) + coin(180, 336, 128, 46) + coin(160, 274, 128, 46) + coin(174, 212, 128, 46)
    return s + face_coin(362, 370, 106)

@icon("ui-run", "5C1208")
def _():
    sole = "M102 364C170 378 250 380 320 378C386 374 440 358 476 328C506 334 506 384 480 416C450 450 392 456 320 456H166C112 456 88 422 102 364z"
    up = "M110 382C86 320 84 210 112 160C126 134 158 140 174 166C196 200 236 206 264 176C278 158 306 158 318 180C340 236 376 262 434 278C486 294 502 330 480 356C444 392 374 400 296 400C222 400 156 396 110 382z"
    inside = fill("M408 262C386 312 392 356 416 420H520V262z", "FFB020") + stroke("M132 352C220 362 290 330 336 262", "FFFFFF", 36) + stroke("M190 390C274 390 340 366 392 312", "FFD23F", 22)
    s = part(up, "FF5A32", "E0281E", inside=inside, shines=[(442, 316, 22, 9, 20)])
    s += turned(E(218, 180, 50, 22, "8E1810", "A82214", line=11, rim=False), 4, 218, 180)
    for x, y in ((306, 206), (340, 248), (386, 274)): s += turned(R(x - 33, y - 14, 64, 28, 14, "FFFFFF", "DCE6F2", line=10), -50, x, y)
    s += part(sole, "FFFFFF", "D5DEEC", inside=stroke("M86 412C230 424 390 428 510 354", "B7C4DA", 13))
    # one big wing on the heel: its root lies over the back of the shoe, its feathers sweep back and up
    w = "M184 336C120 346 66 322 52 284C78 288 94 282 102 272C60 258 32 224 30 182C56 200 82 204 98 196C60 166 48 118 56 70C156 82 232 184 232 288C234 320 212 338 184 336z"
    wing = part(w, "FFFFFF", "CFE4FA", ink="23406E", shines=[(96, 114, 10, 24, -36)]) + stroke("M102 272Q142 272 172 290M98 196Q142 210 172 240", "9DBCE4", 11)
    return turned(s + g(wing, -44, 2, 4, 1.04, 200, 320), -9)

@icon("ui-jump", "0F3F22")
def _():
    # a squashed spring seen from the side: a zigzag with daylight between the turns
    L, R_, ys = 150, 362, (268, 336, 404)
    W = lambda d, c, hi: wire(d, c, 32, 12, hi, "14264F")
    s = "".join(W(f"M{R_} {y + 30}L{L} {y + 68}", "4F74B0", None) for y in ys[:2])
    s += "".join(W(f"M{L} {y}L{R_} {y + 30}", "BFE0FF", "FFFFFF") for y in ys)
    s += R(104, 444, 304, 46, 23, "6C90D0", "3A5796", ink="14264F")
    s += R(104, 228, 304, 50, 25, "8FB6F0", "5C82C8", ink="14264F", shines=[(150, 246, 24, 7)])
    return s + arrow_up(256, 14, 204, 92, 142, 232)

# --- the rest of the buttons ---------------------------------------------------------------------------------------
@icon("ui-index", "0E2466")
def _():
    s = P([(112, 92), (440, 52), (462, 400), (134, 460)], "2452C4", "183A98", r=30)
    s += P([(100, 112), (428, 74), (452, 422), (122, 464)], "FFF6DC", "E8D3A4", r=20, inside=stroke("M120 446L452 402M120 424L452 380", "C9A96E", 8))
    s += P([(52, 98), (384, 46), (420, 392), (88, 452)], "3B8BFF", "1F5AD8", r=34, inside=stroke("M108 80L146 460", "1B47B0", 20), shines=[(174, 112, 34, 11, -10)])
    f = part("M300 248L376 188C392 230 394 276 384 322z", "FF9A1E", line=11) + part(blob([(134, 270), (180, 200), (260, 188), (326, 248), (272, 320), (186, 328)]), "FFC02E", "FF8A14", line=11,
        inside=stroke("M262 180Q236 250 272 332", "FFFFFF", 30))
    return s + turned(f, -9, 256, 256)

@icon("ui-daily", "5A1414")
def _():
    s = R(52, 80, 408, 394, 52, "FFFDF6", "E9E2D4", inside=fill("M0 0H512V200H0z", "F5463A") + stroke("M0 200H512", "B8231C", 12), shines=[(92, 122, 26, 10, -18)])
    for x in (156, 356): s += R(x - 25, 32, 50, 112, 25, "C9D6EA", "8FA3C4", ink="2A3654", line=11, shines=[(x - 8, 58, 6, 16)])
    return s + part(check_path(256, 340, .78), "5FE04A", "22A92C", ink="0F4A1C")

@icon("ui-rewards", "5E0E14")
def _():
    s = P([(396, 246), (466, 208), (464, 412), (396, 472)], "C71F28", "A0141E", r=20)
    s += R(68, 240, 336, 234, 26, "F7434A", "D62830", inside=fill("M196 200H276V500H196z", "FFD23F"))
    s += P([(420, 176), (488, 138), (488, 218), (420, 264)], "D8262E", "B01A22", r=16)
    s += P([(48, 178), (122, 140), (488, 140), (426, 180)], "FF7A74", "F75A58", r=18)
    s += R(42, 176, 388, 90, 26, "FF5A58", "E63038", inside=fill("M196 150H276V300H196z", "FFE04A"), shines=[(88, 198, 28, 9)])
    for d in ("M238 162C170 176 86 150 92 94C98 34 196 48 244 150z", "M256 162C324 176 408 150 402 94C396 34 298 48 250 150z"):
        s += part(d, GOLD, GOLD2, ink="6A3405")
    s += E(166, 106, 28, 20, "D98410", line=8, rim=False, ink="6A3405") + E(328, 106, 28, 20, "D98410", line=8, rim=False, ink="6A3405")
    return s + R(206, 116, 82, 68, 30, "FFE04A", "FFAE1F", ink="6A3405", shines=[(228, 134, 12, 7, -30)])

@icon("ui-pets", "6A3A14")
def _():
    EGG = "M256 34C356 34 446 178 446 300C446 410 362 480 256 480C150 480 66 410 66 300C66 178 156 34 256 34z"
    low = "M60 282L124 318L186 276L256 320L326 274L392 318L452 280V512H60z"
    top = "M60 0H452V236L392 262L326 222L256 262L186 222L124 260L60 232z"
    spots = lambda q: "".join(fill(ell(x, y, rx, ry), c) for x, y, rx, ry, c in q)
    clip = lambda i, d, s: f'<clipPath id="{i}"><path d="{d}"/></clipPath><g clip-path="url(#{i})">{s}</g>'
    inner = E(256, 270, 180, 100, "4A2410", "2E1408", line=0, rim=False)
    for x in (194, 318):
        inner += E(x, 258, 40, 44, "FFFFFF", line=10) + fill(ell(x + 4, 262, 27, 31), "2A1006") + shine(x - 7, 248, 11) + shine(x + 13, 276, 5)
    def half(d, sp, i):
        body = part(EGG, "FFF3D6", "F7D9A0", inside=spots(sp), shines=[(150, 150, 18, 36, 34)] if i == "egt" else [], line=20)
        return clip(i, d, body) + clip(i + "e", EGG, stroke(d, None, 13))
    s = inner + half(low, [(124, 396, 36, 32, "5CC8F2"), (276, 428, 44, 34, "FF8FB4"), (398, 370, 30, 34, "7ED957")], "egb")
    return s + g(half(top, [(320, 112, 34, 30, "FF8FB4"), (196, 182, 27, 24, "7ED957"), (400, 196, 30, 34, "5CC8F2")], "egt"), -4, -50, -9, 1, 256, 180)

def ring_arrow(a0, a1, c, c2, ink, ro=226, ri=142, cx=256, cy=256):
    q = lambda r, a: (cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a)))
    f = lambda p: f"{p[0]:.1f} {p[1]:.1f}"
    m = (ro + ri) / 2; tip = q(m - 4, a1 + 42)
    d = f"M{f(q(ro, a0))}A{ro} {ro} 0 0 1 {f(q(ro, a1))}L{f(q(ro + 30, a1 - 2))}L{f(tip)}L{f(q(ri - 30, a1 - 2))}L{f(q(ri, a1))}A{ri} {ri} 0 0 0 {f(q(ri, a0))}A{(ro - ri) / 2} {(ro - ri) / 2} 0 0 1 {f(q(ro, a0))}z"
    return part(d, c, c2, ink=ink)
@icon("ui-rebirth", "3A1266")
def _():
    s = ring_arrow(178, 298, "B05CFF", "7A2CE0", "2E0F66") + ring_arrow(-2, 118, "FF6FC0", "E8338F", "6A0F45")
    s += part(star(256, 264, 112, q=.56), GOLD, GOLD2, ink="6A3405", shines=[(226, 232, 15, 9, -40)])
    return s + shine(108, 160, 24, 10, -55) + shine(402, 356, 24, 10, -55)

def gem(x, y, k, c="4FE3F5", c2="17A9DC", ink="0B3F66"):
    p = lambda q: [(x + a * k, y + b * k) for a, b in q]
    d = poly(p([(-62, -74), (62, -74), (112, -20), (0, 96), (-112, -20)]), 14 * k)
    ins = fill(poly(p([(-52, -20), (0, -80), (52, -20), (0, 100)]), 2), "9BF4FF") + stroke("M%.0f %.0fH%.0f" % (x - 120 * k, y - 20 * k, x + 120 * k), "FFFFFF", 9, .85)
    return part(d, c, c2, inside=ins, ink=ink, shines=[(x - 52 * k, y - 46 * k, 18 * k, 9 * k, -35)])
@icon("ui-store", "33105E")
def _():
    s = wire("M174 206C166 20 346 20 338 206", "C98BFF", 32, 11)
    s += P([(396, 166), (458, 196), (476, 434), (412, 474)], "7B2FD0", "5E1FA8", r=24)
    s += P([(80, 164), (418, 164), (442, 478), (56, 478)], "B25CFF", "8430E0", r=40, shines=[(108, 208, 12, 30, 8)])
    for x in (174, 338): s += E(x, 208, 22, 22, "5E1FA8", line=9, rim=False)
    return s + gem(248, 340, 1.18)

@icon("ui-settings", "12294A")
def _():
    pts = []
    for i in range(8):
        for da, r in ((-15, 172), (-11, 228), (11, 228), (15, 172)):
            a = math.radians(i * 45 + da + 12); pts.append((256 + r * math.cos(a), 256 + r * math.sin(a)))
    s = P(pts, "8FC0EE", "4674B4", r=20, shines=[(142, 160, 30, 13, -46)])
    s += part(ell(256, 256, 112), "B4DAFA", "6C9AD4", line=10)
    return s + E(256, 256, 58, 58, "2C4E80", "3F679E", line=11, rim=False)

@icon("ui-bag", "3E1C0A")
def _():
    s = wire("M196 112C190 22 322 22 316 112", "A8601F", 28, 11)
    for x in (88, 424): s += R(x - 44, 250, 88, 178, 38, "B86C2C", "8C4A18")
    s += part("M96 244C96 128 168 78 256 78C344 78 416 128 416 244V430C416 462 394 478 362 478H150C118 478 96 462 96 430z", "D98A3A", "A85E20", shines=[(150, 150, 16, 34, 40)])
    s += R(136, 304, 240, 142, 40, "F0A84C", "C77A2C") + stroke("M150 348H362", "8C4A18", 11)
    s += part("M104 200C120 110 180 78 256 78C332 78 392 110 408 200C408 262 340 276 256 276C172 276 104 262 104 200z", "C2742C", "9E5A1E", shines=[(176, 128, 30, 11, -24)])
    for x in (186, 326): s += R(x - 22, 232, 44, 96, 16, "8C4A18", "6E3710", line=10) + R(x - 30, 270, 60, 44, 12, GOLD, GOLD2, line=10)
    return s

@icon("ui-check", "0F4A1C")
def _(): return part(check_path(255, 265, 1.15), "6BE94E", "1FA32C", shines=[(104, 246, 28, 12, -44), (382, 112, 30, 13, -44)])

@icon("ui-close", "5E0A10")
def _():
    s = E(256, 256, 220, 220, "FF5148", "D8202A", shines=[(112, 142, 38, 18, -45), (82, 206, 10, 10, 0)])
    k = [(-34, -150), (34, -150), (34, -34), (150, -34), (150, 34), (34, 34), (34, 150), (-34, 150), (-34, 34), (-150, 34), (-150, -34), (-34, -34)]
    return s + turned(P([(256 + x, 256 + y) for x, y in k], "FFFFFF", "E4E9F4", r=28), 45)

def lock(open_):
    sh = "M152 280V176C152 40 360 40 360 176V280"
    s = wire(sh, "C9D6EA", 54, 13, "FFFFFF", "2A3654")
    if open_: s = turned(wire("M152 280V150C152 14 360 14 360 150V168", "C9D6EA", 54, 13, "FFFFFF", "2A3654"), -30, 152, 236)
    s += R(72, 226, 368, 254, 62, GOLD, "F79A14", shines=[(128, 272, 30, 14, -35), (108, 318, 8, 10, 0)])
    return s + part("M256 288C292 288 312 328 292 356L286 362L300 416Q302 428 290 428H222Q210 428 212 416L226 362L220 356C200 328 220 288 256 288z", "7A3E08", "5A2A04", line=9, rim=False)
@icon("ui-lock", "6A3405")
def _(): return lock(False)
@icon("ui-unlock", "6A3405")
def _(): return lock(True)

@icon("ui-clock", "5E0A10")
def _():
    s = ""
    for a, x in ((-38, 122), (38, 390)):
        s += turned(part(f"M{x - 78} 132C{x - 78} 26 {x + 78} 26 {x + 78} 132z", "FF5148", "D8202A"), a, x, 110)
    for x0, x1 in ((150, 104), (362, 408)): s += wire(f"M{x0} 420L{x1} 466", "D8202A", 28, 11)
    s += wire("M256 120V58", "C9D6EA", 20, 10) + E(256, 52, 30, 22, GOLD, GOLD2)
    s += E(256, 280, 190, 190, "FF5148", "D8202A", shines=[(110, 208, 14, 28, 32)])
    s += E(256, 280, 140, 140, "FFFDF6", "E6EAF4", line=11, rim=False)
    for a in range(0, 360, 90): s += turned(stroke("M256 162V180", "8A93AC", 14), a, 256, 280)
    return s + stroke("M256 190V280L322 318", "2A1A2E", 28) + fill(ell(256, 280, 24), "2A1A2E")

@icon("ui-star", "6A3405")
def _(): return part(star(256, 272, 246, q=.56), GOLD, GOLD2, inside=fill(star(256, 272, 150, q=.56), "FFE76A", .8), shines=[(190, 210, 30, 15, -42), (158, 248, 9, 9, 0)])

@icon("ui-trophy", "6A3405")
def _():
    for_ = ""
    s = wire("M134 100C40 88 40 244 176 268", GOLD, 34, 12) + wire("M378 100C472 88 472 244 336 268", GOLD, 34, 12)
    s += R(218, 292, 76, 104, 22, "F5A51C", "DB860E")
    s += R(136, 380, 240, 96, 26, "B86A2E", "85431A", ink="3E1C0A") + R(190, 408, 132, 42, 12, "FFE04A", "FFB322", line=9)
    s += part("M112 56H400C404 220 352 326 256 326C160 326 108 220 112 56z", GOLD, GOLD2, shines=[(156, 128, 14, 40, 8)])
    s += R(92, 36, 328, 54, 26, "FFE45A", "FFBE26")
    return s + part(star(256, 184, 66, q=.54), "FFF3B0", "FFE06A", line=9)

@icon("ui-ticket", "6A3405")
def _():
    d = "M62 112H450Q478 112 478 140V206C418 206 418 306 478 306V372Q478 400 450 400H62Q34 400 34 372V306C94 306 94 206 34 206V140Q34 112 62 112z"
    s = part(d, GOLD, GOLD2, shines=[(86, 148, 26, 10, -20)], inside=stroke("M132 100V420M380 100V420", "E08A0E", 12).replace('stroke-linecap="round"', 'stroke-linecap="round" stroke-dasharray="14 30"'))
    return turned(s + part(star(256, 260, 100, q=.54), "FFF6C0", "FFE05A", line=11), -16)

@icon("ui-bounties", "3E1C0A")
def _():
    s = R(68, 66, 376, 416, 48, "D98A3A", "A85E20", shines=[(96, 108, 8, 24, 10)])
    s += R(112, 118, 288, 322, 22, "FFFDF6", "ECE6D8", line=10)
    for y in (196, 286, 376):
        s += part(check_path(172, y, .24), "5FE04A", "22A92C", line=8, ink="0F4A1C") + stroke(f"M248 {y}H358", "8A93AC", 28)
    return s + R(170, 38, 172, 96, 30, "C9D6EA", "8FA3C4", ink="2A3654") + E(256, 78, 20, 20, "2A3654", line=0, rim=False)

@icon("ui-event", "6A2405")
def _():
    s = wire("M150 300L186 442", "3E5482", 46, 12, "FFFFFF", "14264F")
    s += R(48, 178, 124, 160, 44, "FF9A2E", "E86A10")
    s += part("M140 188C250 176 338 116 392 60L424 452C356 388 262 338 140 326z", "FFA726", "F2660F", shines=[(212, 210, 40, 11, -20)])
    s += E(404, 256, 70, 210, "FFF3DA", "FFD9A0") + E(412, 256, 38, 150, "E8590C", "B83E08", line=9, rim=False) + E(424, 256, 32, 56, "FFA726", line=10)
    return turned(s, -12)

@icon("ui-music", "33105E")
def _():
    d = "M166 128Q170 100 198 94L406 44Q444 38 444 78V354H384V148L226 188V404H166z"
    s = part(d, "B25CFF", "8430E0", shines=[(210, 118, 34, 9, -14)])
    for x, y in ((140, 404), (358, 356)): s += turned(E(x, y, 90, 70, "BC6CFF", "7A28D8", shines=[(x - 42, y - 30, 24, 13, -30)]), -18, x, y)
    return s

@icon("ui-sound", "083F44")
def _():
    s = R(40, 170, 130, 172, 36, "23C4C0", "109490")
    s += P([(132, 180), (286, 54), (286, 458), (132, 332)], "3FE0D6", "14A6A6", r=34, shines=[(236, 130, 12, 36, 44)])
    for d, w in (("M340 188Q384 256 340 324", 34), ("M398 120Q492 256 398 392", 38)): s += wire(d, "3FE0D6", w, 12)
    return s

@icon("ui-graphics", "12294A")
def _():
    sea = fill("M0 0H512V512H0z", "9FE4FF") + E(346, 178, 46, 46, "FFD534", "FFA318", line=0) + fill("M0 292Q90 216 190 270T380 262T512 250V512H0z", "2FB4F2") + fill("M0 366Q110 302 230 350T512 336V512H0z", "1784D0")
    s = R(34, 74, 444, 364, 60, "8FC0EE", "4674B4", shines=[(94, 100, 34, 9)])
    return s + part(rrect(86, 126, 340, 260, 28), "9FE4FF", inside=sea, line=11, rim=False, k=0)

@icon("ui-camera", "14264F")
def _():
    s = R(94, 92, 150, 90, 30, "5C7FC4", "3A5796") + R(352, 106, 80, 70, 22, "FF5148", "D8202A")
    s += R(34, 142, 444, 306, 70, "8FC0EE", "4674B4", shines=[(82, 192, 20, 11, -35)])
    s += E(264, 296, 132, 132, "E4EEFC", "AFC4E4") + E(264, 296, 90, 90, "2E5FC4", "142E70", line=11, rim=False)
    return s + shine(230, 262, 27, 19, -40) + shine(296, 328, 10, 10)

@icon("ui-island", "3E2A0A")
def _():
    s = E(256, 404, 228, 78, "35B8F2", "1784D0", ink="10315C", shines=[(96, 410, 26, 7)])
    s += part("M84 408C110 318 184 292 262 292C346 292 412 328 430 408C346 450 166 450 84 408z", "FFDD8A", "F0B04A", ink="6A3A0A")
    s += part(Limb([(258, 344), (240, 268), (252, 196), (290, 132)], [36, 28, 24, 20]).d, "C9823A", "9C5A20", inside=stroke("M200 300Q250 318 300 298M200 240Q246 258 290 240M220 188Q256 206 292 192", "7A4214", 9))
    for pts in ([(292, 130), (226, 70), (126, 76), (76, 156), (172, 128), (250, 150)], [(292, 130), (338, 54), (430, 52), (482, 120), (398, 108), (330, 150)],
                [(292, 138), (200, 140), (142, 214), (142, 268), (206, 200), (292, 164)], [(292, 134), (390, 138), (452, 204), (450, 264), (386, 196), (302, 164)],
                [(292, 130), (258, 66), (292, 30), (340, 50), (312, 88)]):
        s += B(pts, "5FD94A", "23962E", ink="0F4A1C")
    return s + E(272, 154, 27, 27, "A8601F", "7A3E10", line=10) + E(318, 152, 27, 27, "A8601F", "7A3E10", line=10)

def person(x, y, k, c, c2, ink):
    s = part(f"M{x - 112 * k} {y + 180 * k}C{x - 112 * k} {y - 4 * k} {x + 112 * k} {y - 4 * k} {x + 112 * k} {y + 180 * k}Q{x} {y + 214 * k} {x - 112 * k} {y + 180 * k}z", c, c2, ink=ink)
    return s + E(x, y - 50 * k, 80 * k, 80 * k, c, c2, ink=ink, shines=[(x - 38 * k, y - 84 * k, 22 * k, 12 * k, -40)])
@icon("ui-invite", "10315C")
def _():
    s = person(328, 174, .94, "FFA72E", "F07010", "6A2405") + person(176, 250, 1.12, "46AEFF", "1F6AD8", "10315C")
    s += E(392, 386, 94, 94, "5FE04A", "22A92C", ink="0F4A1C")
    return s + P([(370, 320), (414, 320), (414, 364), (458, 364), (458, 408), (414, 408), (414, 452), (370, 452), (370, 408), (326, 408), (326, 364), (370, 364)], "FFFFFF", "E4EEE4", r=13, line=8, ink="0F4A1C")

@icon("ui-tap", "23305A")
def _():
    # one outline for the whole glove: pointing finger, three folded knuckles, thumb
    d = ("M150 268V86C150 24 246 24 246 86V212C250 182 314 180 318 224C324 198 382 200 384 244C394 222 446 230 446 278"
         "C448 362 420 390 402 414H188C158 378 112 344 78 306C48 272 60 232 92 232C114 232 132 246 150 268z")
    s = part(d, "FFFFFF", "D3DEF2", shines=[(174, 92, 10, 30, 0)])
    s += stroke("M246 212V282M318 224V286M384 244V296M150 268V316", None, 10)
    s += R(166, 396, 260, 84, 32, "46AEFF", "1F6AD8", shines=[(200, 418, 24, 8)])
    return turned(s, -18)

if __name__ == "__main__": main()
