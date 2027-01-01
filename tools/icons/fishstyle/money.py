from paint import *

# --- money, shop and social icons ---------------------------------------------------------------------------------
GI = "6A2E05"   # gold ink

def anchor(x, y, k=1, c="C66A0A"):
    d = "M0 -34V62M-30 -10H30M-58 20C-52 82 52 82 58 20M-68 36L-58 18L-40 30M68 36L58 18L40 30"
    ring = f'<circle cx="0" cy="-52" r="17" fill="none" stroke="#{c}" stroke-width="17"/>'
    return f'<g transform="translate({x} {y}) scale({k})"><g transform="translate(0 7)" opacity=".7">{stroke(d, "FFF3A0", 20)}</g>{ring}{stroke(d, c, 20)}</g>'

def coin(x, y, r, a=0, mark=True):
    """A thick gold coin facing us, a little turned."""
    e = r * .16
    s = part(ell(x + e, y + e * .5, r, r), "E8920F", "C86E08", ink=GI)
    s += part(ell(x, y, r, r), "FFE04A", "FFB11F", ink=GI, shines=[(x - r * .52, y - r * .56, r * .2, r * .1, -45)])
    s += fill(ell(x, y, r * .7, r * .7), "FFC52A", 1, max(6, r * .055), "C66A0A")
    if mark: s += anchor(x, y + r * .02, r / 150)
    s += shine(x - r * .42, y - r * .34, r * .13, r * .07, -45)
    return g(s, 0, 0, a, 1, x, y)

def slab(x, y, rx, ry=None, h=52):
    """A coin lying flat."""
    ry = ry or rx * .42
    side = f"M{x - rx} {y}v{h}a{rx} {ry} 0 0 0 {2 * rx} 0v{-h}z"
    s = part(side, "F0A012", "D67C08", ink=GI, inside="".join(stroke(f"M{x + rx * i / 4} {y}v{h + ry}", "B86206", 8) for i in (-3, -1, 1, 3)))
    return s + part(ell(x, y, rx, ry), "FFE452", "FFC022", ink=GI) + stroke(ell(x, y, rx * .64, ry * .6), "D6820C", 8)

def pearl(x, y, r, c="FFF6FB", c2="E7B8E6", ink="5E2A5C"):
    return part(ell(x, y, r, r), c, c2, ink=ink, k=.13, shines=[(x - r * .38, y - r * .42, r * .25, r * .17, -40), (x - r * .58, y - r * .08, r * .08, r * .08, 0)])

def gem(x, y, rx, ry, c, ink): return part(ell(x, y, rx, ry), c, ink=ink, line=9, shines=[(x - rx * .35, y - ry * .4, rx * .28, ry * .2, -35)])

@icon("coin", GI)
def _(): return coin(248, 252, 214, -8)

@icon("coins", GI)
def _():
    s = coin(340, 190, 140, 12)
    s += slab(190, 372, 158) + slab(210, 312, 158) + slab(184, 252, 158)
    return s + coin(374, 378, 104, 14)

def pouch(c, c2, ink, tie, tie2, mark):
    back = "M166 150C130 104 112 66 140 48C170 40 190 66 214 62C232 30 282 30 298 62C322 68 344 40 374 50C402 68 382 110 346 150z"
    body = "M186 150C88 200 34 300 52 378C70 454 150 482 256 482C362 482 442 454 460 378C478 300 424 200 326 150z"
    s = part(back, c, c2, ink=ink) + part(body, c, c2, ink=ink, shines=[(132, 262, 22, 44, 36), (96, 340, 10, 11, 0)])
    s += stroke("M200 190q-14 30 -40 48M314 190q14 30 40 48", ink, 9)
    return s + part(rrect(156, 128, 200, 56, 28), tie, tie2, ink=ink, shines=[(196, 146, 20, 7)]) + mark

@icon("coins-pouch", "46200A")
def _(): return pouch("C9823E", "8E4F22", "46200A", "FF5A48", "D82F2F", coin(256, 326, 100)) + coin(412, 420, 66, 16, False) + coin(100, 428, 58, -18, False)

WOOD, WOOD2, WI = "C77A38", "8F4D20", "431C08"
def straps(y0, y1, xs=(112, 366)): return "".join(part(rrect(x, y0, 34, y1 - y0, 8), "FFD23F", "E8920F", ink=WI, line=9) for x in xs)
def chest(heap):
    """An open chest with heap() standing in it."""
    lid = "M68 236C52 120 100 54 180 52H332C412 54 460 120 444 236z"
    s = part(lid, WOOD, WOOD2, ink=WI, shines=[(132, 100, 28, 12, -36)]) + part("M104 236C94 140 128 96 188 94H324C384 96 418 140 408 236z", "6B3517", "4A220C", ink=WI, line=9)
    s += heap
    s += part(rrect(50, 274, 412, 196, 34), WOOD, WOOD2, ink=WI, inside=stroke("M50 372H462", "7A3E18", 9))
    s += straps(280, 466) + part(rrect(38, 256, 436, 54, 24), "FFD23F", "F09A12", ink=WI, shines=[(86, 272, 26, 7)])
    return s + part(rrect(214, 284, 84, 96, 24), "FFE04A", "F0A012", ink=WI) + fill(ell(256, 322, 14, 14), WI) + stroke("M256 326v26", WI, 14)

@icon("coins-chest", WI)
def _():
    h = coin(146, 220, 66, -14, False) + coin(372, 218, 66, 14, False) + coin(214, 168, 66, -6, False) + coin(304, 174, 70, 8) + coin(258, 236, 70, 0, False) + coin(176, 264, 56, -8, False) + coin(344, 264, 56, 10, False)
    return chest(h)

def shell(d, c, c2, ribs, ink="6E1E46", shines=()): return part(d, c, c2, ink=ink, inside="".join(stroke(r, deep(c2, .16), 11) for r in ribs), shines=shines)
def clam(heap, c="FF9CC0", c2="EE5C96", lining="FFD8E8", ink="6E1E46"):
    top = "M92 306C40 262 20 206 46 166C68 140 96 146 112 154C104 108 140 74 190 92C200 46 312 46 322 92C372 74 408 108 400 154C416 146 444 140 466 166C492 206 472 262 420 306z"
    s = shell(top, c, c2, ["M160 300L70 180", "M208 290L156 104", "M256 286V72", "M304 290L356 104", "M352 300L442 180"], ink, [(122, 130, 20, 10, -40)])
    s += part("M116 300C84 262 78 220 100 190C150 128 362 128 412 190C434 220 428 262 396 300z", lining, deep(lining, .1), ink=ink, line=8, rim=False)
    s += heap
    bot = "M34 306C90 340 150 320 180 342C206 318 306 318 332 342C362 320 422 340 478 306C472 396 404 456 326 466L312 484H200L186 466C108 456 40 396 34 306z"
    return s + shell(bot, c, c2, ["M180 350L214 468", "M332 350L298 468", "M100 342L150 440", "M412 342L362 440"], ink, [(84, 362, 12, 24, -32)])

@icon("pearl", "6E1E46")
def _(): return clam(pearl(256, 282, 92, "FFFFFF", "DDB8F0"))

@icon("pearls-handful", "5E2A5C")
def _(): return pearl(256, 158, 128) + pearl(136, 352, 124, "FFF0F4", "F5A8C8") + pearl(370, 356, 122, "F0FAFF", "A9CDF4")

@icon("pearls-pouch", "2E1252")
def _(): return pouch("A86BEA", "6A35B4", "2E1252", "FFD23F", "F09A12", pearl(256, 326, 92)) + pearl(416, 422, 62) + pearl(100, 430, 56)

@icon("pearls-chest", WI)
def _():
    h = "".join(pearl(x, y, r) for x, y, r in ((150, 228, 62), (366, 228, 62), (214, 166, 64), (306, 172, 66), (260, 232, 68), (178, 266, 50), (346, 266, 50)))
    return chest(h)

@icon("pearls-treasure", "3D1560")
def _():
    h = "".join(pearl(x, y, r) for x, y, r in ((256, 160, 62), (184, 214, 62), (330, 214, 62), (122, 276, 58), (390, 276, 58), (256, 252, 76), (188, 306, 56), (326, 306, 56)))
    return clam(h, "B884F4", "7A44C8", "5E2A8E", "3D1560")

@icon("treasure-chest", WI)
def _():
    lid = "M40 250C36 128 106 66 190 66H322C406 66 476 128 472 250z"
    s = part(lid, WOOD, WOOD2, ink=WI, inside=stroke("M40 168H472", "7A3E18", 9), shines=[(122, 112, 34, 14, -34), (84, 150, 10, 9, 0)])
    s += straps(70, 250) + part(rrect(50, 244, 412, 216, 34), WOOD, WOOD2, ink=WI, inside=stroke("M50 354H462", "7A3E18", 9)) + straps(250, 456)
    s += part(rrect(32, 220, 448, 58, 24), "FFD23F", "F09A12", ink=WI, shines=[(86, 238, 28, 8)])
    return s + part(rrect(204, 244, 104, 118, 30), "FFE04A", "F0A012", ink=WI) + fill(ell(256, 292, 18, 18), WI) + stroke("M256 298v34", WI, 18)

@icon("pass-vip", GI)
def _():
    body = poly([(72, 404), (40, 150), (162, 248), (256, 82), (350, 248), (472, 150), (440, 404)], 30)
    s = part(body, "FFE04A", "FFAE1F", ink=GI, shines=[(104, 260, 12, 34, -14), (238, 158, 10, 26, 28)])
    s += "".join(part(ell(x, y, 34, 34), "FFE04A", "F5A415", ink=GI, shines=[(x - 11, y - 12, 10, 7, -40)]) for x, y in ((44, 140), (256, 70), (468, 140)))
    s += part(rrect(60, 358, 392, 98, 36), "FFC82E", "E88A0C", ink=GI, shines=[(110, 380, 28, 9)])
    return s + gem(256, 300, 40, 50, "FF4458", GI) + gem(150, 408, 30, 28, "3FA8FF", GI) + gem(256, 408, 38, 30, "FF4458", GI) + gem(362, 408, 30, 28, "3FA8FF", GI)

@icon("pass-2x-coins", GI)
def _(): return coin(182, 182, 152, -12) + coin(320, 320, 158, 8)

@icon("pass-lucky-charm", "0F4318")
def _():
    leaf = "M256 252C228 226 156 196 150 130C146 76 188 46 222 58C242 64 252 78 256 96C260 78 270 64 290 58C324 46 366 76 362 130C356 196 284 226 256 252z"
    s = wire("M262 262C268 360 296 424 356 466", "3FB944", 30, 12, "B8F58A", "0F4318")
    for a in (-45, 45, 135, 225): s += g(part(leaf, "7BE04F", "2FAE3E", inside=stroke("M256 230V118", "2C9A38", 12), shines=[(192, 94, 24, 12, -40)]), 0, 0, a, 1.04, 256, 252)
    return s + fill(ell(256, 252, 24), "2C9A38", 1, 9)

def arc(cx, cy, r0, r1): return f"M{cx - r1} {cy}A{r1} {r1} 0 0 1 {cx + r1} {cy}V{cy + 116}H{cx + r0}V{cy}A{r0} {r0} 0 0 0 {cx - r0} {cy}V{cy + 116}H{cx - r1}z"
@icon("pass-auto-collect", "5A0A12")
def _():
    tips = "".join(part(rrect(x, 292, 112, 84, 12), "F2F7FF", "B4C6DE", ink="5A0A12") for x in (60, 244))
    mag = part(arc(208, 196, 36, 148), "FF5347", "D21F30", ink="5A0A12", shines=[(100, 128, 34, 16, -52), (78, 200, 10, 14, 0)]) + tips
    s = g(mag, -2, -6, 22, 1.08, 208, 230)
    s += "".join(stroke(d, "5A0A12", 20) for d in ("M196 408q24 20 54 22", "M158 440q30 30 72 34"))
    return s + coin(382, 390, 100, 10)

@icon("pass-bigger-bag", "0F2A63")
def _():
    I = "0F2A63"
    s = wire("M196 98C196 30 316 30 316 98", "2E6BD8", 28, 12, "8FD0FF", I)
    s += "".join(part(rrect(x, 240, 90, 190, 42), "2F7BE8", "1B4CB0", ink=I) for x in (28, 394))
    body = "M74 250C74 132 152 76 256 76C360 76 438 132 438 250V424C438 462 408 482 372 482H140C104 482 74 462 74 424z"
    s += part(body, "4DB4FF", "2466D6", ink=I, shines=[(148, 142, 32, 15, -40), (112, 196, 10, 12, 0)])
    s += stroke("M98 250C160 200 352 200 414 250", I, 10)
    s += part(rrect(124, 290, 264, 150, 48), "3E98F5", "1E57BE", ink=I, shines=[(168, 314, 22, 8)])
    return s + stroke("M160 338H352", I, 11) + part(rrect(232, 328, 48, 66, 20), "FFD83A", "F09A12", ink=I, line=9)

@icon("pass-fast-reel", "10285C")
def _():
    I = "10285C"
    # the foot that clamps to the rod, and its leg
    s = part(poly([(132, 268), (188, 96), (250, 96), (236, 268)], 22), "3E98F5", "1E57BE", ink=I)
    s += part(rrect(70, 50, 300, 62, 31), "55BCFF", "2266D4", ink=I, shines=[(122, 70, 30, 9)])
    # spool with line, capped in gold
    s += part(rrect(262, 190, 170, 208, 30), "F4FBFF", "BFD8EC", ink=I, inside="".join(stroke(f"M262 {y}Q348 {y + 22} 432 {y}", "7FA8CC", 9) for y in (226, 262, 298, 334, 370)))
    s += part(rrect(416, 160, 62, 268, 30), "FFE04A", "F09A12", ink=I, shines=[(436, 206, 9, 26, 0)])
    s += part(ell(196, 300, 146), "4DB4FF", "2060CE", ink=I, shines=[(112, 224, 30, 16, -42), (86, 276, 10, 10, 0)])
    s += part(ell(196, 300, 80), "FFE04A", "F5A415", ink=I)
    s += wire("M196 300L132 420", "DCE8F5", 36, 12, "FFFFFF", I) + part(ell(196, 300, 34), "FFE04A", "F09A12", ink=I, shines=[(184, 288, 10, 7, -40)])
    return s + part(rrect(46, 396, 152, 86, 42), "FF5347", "C81E2E", ink=I, shines=[(88, 418, 22, 9, -10)])

def lure(x, y, a, k=1):
    body = "M-92 0C-70 -52 10 -60 54 -20L96 -48C88 -16 88 16 96 48L54 20C10 60 -70 52 -92 0z"
    return f'<g transform="translate({x} {y}) rotate({a}) scale({k})">' + part(body, "5BE05A", "1FA84A", ink="0F4318", inside=fill("M-100 8Q-10 40 70 8V70H-100z", "FFE04A"), shines=[(-40, -28, 20, 9, -20)]) + fill(ell(-56, -8, 14), "10240F") + shine(-52, -13, 5, 5, 0, 1) + "</g>"

@icon("pack-starter", WI)
def _():
    s = coin(378, 166, 88, 12) + coin(296, 196, 74, -6, False) + wire("M150 150c-60 10 -90 60 -50 84c22 10 44 -6 38 -26", "D5DEE8", 13, 10, None, WI) + lure(172, 122, 38, 1.3)
    s += part(rrect(52, 224, 408, 252, 30), "E8A85A", "B8702F", ink=WI, inside=stroke("M52 308H460M52 392H460", "9A5A24", 10), shines=[(92, 250, 20, 9)])
    s += "".join(part(rrect(x, 232, 40, 236, 10), "C98440", "965522", ink=WI, line=9) for x in (78, 394))
    s += part(rrect(228, 224, 56, 252, 8), "FF5A48", "D0252E", ink="5A0A12", line=10)
    bow = lambda sx: part(blob([(256, 240), (256 + sx * 60, 176), (256 + sx * 122, 190), (256 + sx * 118, 262), (256 + sx * 60, 276)]), "FF6A58", "DA2A32", ink="5A0A12", shines=[(256 + sx * 82, 204, 16, 8, sx * 20)])
    tail = lambda sx: part(poly([(256, 250), (256 + sx * 90, 338), (256 + sx * 46, 332), (256 + sx * 30, 372), (246 + sx * 0, 262)], 10), "F2453C", "C81E2E", ink="5A0A12", line=10)
    return s + tail(-1) + tail(1) + bow(-1) + bow(1) + part(rrect(222, 214, 68, 70, 28), "FF6A58", "DA2A32", ink="5A0A12")

def potion(c, c2, ink, mark):
    flask = "M196 116V196C114 222 66 286 66 354C66 436 150 482 256 482C362 482 446 436 446 354C446 286 398 222 316 196V116z"
    liquid = fill("M0 250Q64 228 128 250T256 250T384 250T512 250V520H0z", c) + fill("M0 400Q140 450 256 440T512 390V520H0z", c2)
    s = part(flask, "E8FAFF", "C4EAFA", ink=ink, inside=liquid, k=.13, shines=[(112, 316, 14, 38, 24), (106, 390, 9, 10, 0)])
    s += part(rrect(174, 92, 164, 48, 22), "BFEAFF", "8CCDF0", ink=ink) + part(rrect(196, 30, 120, 74, 22), "D9944E", "A05E26", ink=ink, shines=[(226, 50, 18, 8)])
    return s + mark

@icon("boost-luck", "0F4318")
def _():
    heart = "M256 352C238 332 196 320 200 282C206 250 246 250 256 278C266 250 306 250 312 282C316 320 274 332 256 352z"
    clover = stroke("M260 360q4 50 36 70", "F4FFE8", 20) + "".join(g(fill(heart, "F4FFE8", 1, 9, "0F4318"), 0, 0, a, 1.1, 256, 354) for a in (-45, 45, 135, 225))
    return potion("5FE04A", "2BA838", "0F4318", clover)

@icon("boost-weight", "6E2205")
def _():
    I = "3A1505"
    w = wire("M222 300C208 236 304 236 290 300", "FFF1DC", 22, 10, None, I)
    w += part(poly([(190, 288), (322, 288), (362, 428), (150, 428)], 26), "FFF1DC", "E8C090", ink=I, shines=[(208, 320, 16, 9, -30)])
    return potion("FF9A26", "E8600F", "6E2205", w)

@icon("soc-discord", "2E1266")
def _():
    bubble = "M256 48C392 48 478 128 478 238C478 348 392 428 256 428C228 428 204 425 182 419C152 456 108 478 60 476C90 446 100 416 100 384C58 346 34 296 34 238C34 128 120 48 256 48z"
    s = part(bubble, "A77BFF", "6A3FD8", shines=[(128, 118, 36, 17, -38), (82, 176, 11, 11, 0)])
    pad = "M168 166C204 148 226 172 256 172C286 172 308 148 344 166C384 188 404 296 378 318C350 340 326 282 300 282H212C186 282 162 340 134 318C108 296 128 188 168 166z"
    s += part(pad, "FFFFFF", "E2D8FF", k=.12)
    return s + stroke("M182 200v48M158 224h48", "4A22A8", 20) + fill(ell(326, 204, 16), "FF4E7A") + fill(ell(352, 240, 16), "2FC8A8")

@icon("soc-group", "063F46")
def _():
    I = "063F46"
    s = part(rrect(56, 60, 46, 422, 23), "E8A85A", "A8642A", ink="431C08") + part(ell(79, 58, 38), "FFE04A", "F09A12", ink=GI, shines=[(66, 46, 10, 7, -40)])
    flag = "M96 92C170 52 236 70 290 96C350 124 412 124 472 94C488 160 482 248 468 318C408 356 340 350 284 322C228 294 164 292 96 326z"
    s += part(flag, "3FE0D0", "10A0A8", ink=I, shines=[(148, 108, 34, 11, -14)])
    return s + fill("M180 208C216 138 318 140 352 188L402 154C392 190 392 226 402 262L352 228C318 278 216 280 180 208z", "FFFFFF", 1, 10, I) + fill(ell(222, 196, 13), I)

@icon("soc-like", "0F2A63")
def _():
    I = "0F2A63"
    hand = "M168 238C222 214 250 164 256 92C260 50 296 36 326 52C364 74 362 138 342 202H426C470 202 486 250 458 278C480 298 476 340 446 354C462 380 450 416 420 424C428 458 402 478 368 478H268C224 478 200 458 168 448z"
    s = part(hand, "5CC2FF", "2470E0", ink=I, shines=[(290, 88, 13, 30, 14), (212, 258, 22, 10, -38)])
    s += stroke("M374 278H454M368 354H444M360 424H414", I, 11)
    return s + part(rrect(34, 222, 132, 254, 34), "3E8EF0", "1B48A8", ink=I, shines=[(70, 258, 12, 24, 0)]) + fill(ell(100, 428, 19), "BFE6FF")

@icon("soc-tiktok", "07070F")
def _():
    s = part(rrect(100, 30, 312, 452, 66), "4A4A66", "1E1E30", shines=[(144, 82, 13, 28, 28)])
    s += part(rrect(130, 66, 252, 380, 36), "2A2A44", "12121F", line=8, rim=False)
    def note(c): return stroke("M274 336V166C290 210 320 228 352 228", c, 38) + fill(ell(232, 340, 54, 46), c)
    s += g(note("2FE8E0"), -11, -8) + g(note("FF3F6E"), 11, 8) + note("FFFFFF")
    return s + fill(rrect(212, 78, 88, 20, 10), "07070F")

SAND = "M30 416C70 360 160 356 256 372C356 388 438 358 482 416C490 458 456 482 406 482H106C56 482 22 458 30 416z"
@icon("tab-base", "6E1420")
def _():
    I = "6E1420"
    arms = [([(236, 420), (230, 300), (244, 180), (234, 64)], [46, 40, 36, 32]), ([(236, 330), (140, 290), (110, 210), (104, 134)], [36, 32, 30, 28]), ([(240, 290), (336, 250), (372, 180), (392, 100)], [36, 32, 30, 28]), ([(350, 226), (432, 228), (450, 190)], [27, 26, 25]), ([(122, 250), (62, 236), (52, 196)], [25, 24, 23])]
    ds = [Limb(*a).d for a in arms]
    s = "".join(stroke(d, I, 26) for d in ds) + "".join(part(d, "FF7A6E", "EE3E58", line=0, rim=False) for d in ds)
    s += "".join(shine(*q) for q in ((222, 92, 9, 22, 4), (94, 160, 8, 16, 4), (384, 126, 8, 16, 16)))
    return s + part(SAND, "FFE08A", "F2B44A", ink="6A3A0A", shines=[(90, 402, 26, 9, -14)]) + part(ell(374, 420, 38, 28), "FFA8C8", "EE6C9E", ink="6E1E46", line=10) + part(ell(138, 434, 32, 22), "FFF1DC", "E8C090", ink="6A3A0A", line=10)

@icon("tab-fjord", "123A6B")
def _():
    I = "123A6B"
    def peak(pts, cap, c, c2): return part(poly(pts, 30), c, c2, ink=I, inside=fill(cap, "F4FCFF"))
    s = peak([(190, 420), (346, 100), (500, 420)], "M250 60H450V230L404 198L374 236L340 196L304 228L250 200z", "6FB8F0", "3668B8")
    s += peak([(12, 420), (190, 36), (370, 420)], "M60 0H320V200L258 168L226 214L184 166L140 210L60 190z", "8AD0FF", "3F7CCC")
    water = "M28 398C70 372 120 380 160 394C210 412 270 372 330 386C390 400 440 370 484 398C490 450 456 480 400 480H112C56 480 22 450 28 398z"
    return s + part(water, "4FD0F8", "1C7AD0", ink=I, inside=stroke("M92 434h90M292 438h120", "D4F6FF", 18))

@icon("tab-trench", "1E0A40")
def _():
    I = "1E0A40"
    def vent(x, top, w, base):
        d = poly([(x - w * .55, top), (x + w * .55, top), (x + w, base), (x - w, base)], 22)
        return part(d, "9A5CD8", "4E248C", ink=I, shines=[(x - w * .3, top + 80, 10, 30, 12)]) + part(ell(x, top, w * .72, 30), "C48CF4", "9A5CD8", ink=I) + fill(ell(x, top, w * .4, 14), "FF7A3D", 1, 8, I)
    bub = lambda x, y, r: part(ell(x, y, r), "D8B8FF", "A878EC", ink=I, line=10, shines=[(x - r * .35, y - r * .38, r * .25, r * .18, -40)])
    s = vent(372, 236, 82, 440) + vent(170, 162, 98, 440) + bub(188, 84, 44) + bub(264, 44, 26) + bub(390, 158, 34) + bub(438, 92, 20)
    rock = blob([(36, 440), (70, 378), (140, 392), (224, 366), (296, 406), (372, 380), (452, 398), (480, 446), (410, 478), (256, 482), (100, 478)])
    return s + part(rock, "6A3AA8", "34146A", ink=I, shines=[(90, 402, 22, 9, -20)])

if __name__ == "__main__": main()
