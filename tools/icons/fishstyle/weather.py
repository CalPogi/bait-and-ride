from paint import *

# --- weather -------------------------------------------------------------------------------------------------------
CLOUD = "M122 372C54 374 24 320 38 270C50 230 82 214 110 218C100 142 160 84 236 88C286 90 326 118 342 164C404 142 466 184 456 246C494 262 498 318 470 348C450 370 420 372 388 372z"

def brows(x, y, s, gap, k):
    """Slanted brows, low in the middle: mischief or grit."""
    return "".join(stroke(f"M{x + sx * (gap / 2 - 20) * s} {y - 27 * s}L{x + sx * (gap / 2 + 20) * s} {y - 43 * s}", k, 11 * s) for sx in (-1, 1))

def bolt(x, y, k): return g(part(poly([(282, 190), (188, 336), (248, 336), (214, 470), (354, 288), (284, 288), (336, 190)], 12), "FFD83A", "FFA91F"), x, y, 0, k)

@icon("wx-storm", "1F1B4D")
def _():
    s = bolt(50, 62, 1.06) + bolt(-112, 54, .84)
    s += g(part(CLOUD, "938DF0", "544CC2", shines=[(170, 136, 30, 15, -32), (130, 174, 10, 9, -40), (396, 190, 18, 10, 20)]), 0, -36, 0, 1.04)
    return s + face(258, 196, 1.3, 104, mouth="cross", ink="1F1B4D")

@icon("wx-sunny", "6E2E07")
def _():
    s = "".join(g(part(blob([(218, 128), (226, 58), (256, 32), (286, 58), (294, 128), (256, 146)]), "FFB02A", "FF8A1E"), 0, 0, a) for a in range(0, 360, 45))
    s += part(ell(256, 256, 154), "FFE14A", "FFB524", shines=[(184, 166, 34, 17, -40), (150, 214, 11, 10, 0)])
    return s + face(256, 232, 1.45, 100, ink="4A1A08", blush="FF7D7D")

def drop(x, y, k=1):
    d = f"M{x} {y - 58 * k}C{x + 14 * k} {y - 26 * k} {x + 40 * k} {y - 4 * k} {x + 40 * k} {y + 22 * k}C{x + 40 * k} {y + 74 * k} {x - 40 * k} {y + 74 * k} {x - 40 * k} {y + 22 * k}C{x - 40 * k} {y - 4 * k} {x - 14 * k} {y - 26 * k} {x} {y - 58 * k}z"
    return part(d, "4FD0FF", "1C86EC", shines=[(x - 17 * k, y + 14 * k, 9 * k, 15 * k, 20)], ink="0E3A74")

@icon("wx-rain", "123E72")
def _():
    s = g(part(CLOUD, "C4E8FF", "6FBAF2", shines=[(170, 136, 30, 15, -32), (130, 174, 10, 9, -40), (396, 190, 18, 10, 20)]), 0, -52, 0, 1.03)
    s += drop(126, 402) + drop(258, 420, 1.08) + drop(390, 402)
    return s + face(258, 178, 1.3, 104, mouth="soft", ink="0E2C5C")

def band(x, y, w, h, c, c2):
    r = h / 2; d = f"M{x + r} {y}C{x + w * .3} {y - 22} {x + w * .4} {y + 20} {x + w * .62} {y + 8}S{x + w - r * 2} {y - 10} {x + w - r} {y}C{x + w + r * .35} {y + 4} {x + w + r * .35} {y + h - 4} {x + w - r} {y + h}C{x + w * .7} {y + h - 20} {x + w * .6} {y + h + 20} {x + w * .38} {y + h - 2}S{x + r * 2} {y + h + 10} {x + r} {y + h}C{x - r * .35} {y + h - 4} {x - r * .35} {y + 4} {x + r} {y}z"
    return part(d, c, c2, shines=[(x + h * .7, y + h * .3, h * .4, h * .15, -8)])

@icon("wx-fog", "453B66")
def _():
    s = g(part(CLOUD, "EDE8FA", "BBB0DE", shines=[(170, 136, 30, 15, -32), (130, 174, 10, 9, -40)]), 0, -36, 0, 1.0)
    s += face(256, 196, 1.35, 104, mouth="sleepy", ink="352C56") + stroke("M240 232q16 14 32 0", "352C56", 10)
    return s + band(22, 300, 372, 74, "DCEBF8", "A9C2E6") + band(112, 392, 380, 74, "D4CBF0", "9F90CC")

@icon("wx-golden-hour", "6E2205")
def _():
    ray = blob([(228, 112), (222, 52), (256, 22), (290, 52), (284, 112), (256, 132)])
    rays = "".join(g(part(ray, "FFD23F", "FFA51E"), 0, 36, a, 1, 256, 276) for a in (-68, -34, 0, 34, 68))
    s = rays + part("M92 390C92 252 164 152 256 152C348 152 420 252 420 390z", "FF8F2B", "F8481F", shines=[(170, 218, 32, 16, -46), (140, 266, 10, 9, 0)])
    s += face(256, 238, 1.3, 104, ink="4A1505", blush="FF5E6E")
    wave = "M26 370C70 320 134 326 180 358C224 388 276 386 322 352C378 312 446 318 486 370C500 440 458 482 390 482H122C54 482 14 440 26 370z"
    return s + part(wave, "FFE65A", "FFBA1F", ink="6E2205", inside=stroke("M64 420C104 390 146 398 184 420C228 444 282 444 332 416C372 394 412 396 450 418", "FFF8C4", 24), shines=[(92, 368, 26, 10, -26)])

@icon("wx-blood-moon", "3D0612")
def _():
    crater = lambda x, y, rx, ry: fill(ell(x, y, rx, ry), "9E0F2A", .85) + stroke(f"M{x - rx * .7} {y + ry * .55}q{rx * .7} {ry * .7} {rx * 1.4} 0", "FF7A72", 8)
    marks = crater(150, 150, 40, 34) + crater(362, 128, 24, 22) + crater(414, 240, 30, 34) + crater(92, 262, 20, 22)
    s = part(ell(256, 232, 200), "FF4D52", "C4142F", inside=marks, shines=[(226, 66, 36, 14, -14), (166, 88, 11, 10, 0)])
    s += face(264, 214, 1.4, 106, ink="33040C", blush="FF8A8A") + brows(264, 214, 1.4, 106, "33040C")
    cloud = "M92 478C40 478 22 434 44 406C60 384 90 384 108 392C112 344 166 324 204 346C220 356 230 368 236 384C268 362 316 372 326 410C362 402 392 424 384 450C378 470 360 478 334 478z"
    return s + g(part(cloud, "7A4A80", "3F2352", shines=[(134, 372, 20, 10, -32)], ink="24102E"), -6, 4)

def curtain(x, c, c2, top, lean):
    """A fat hanging fold of light: wavy sides, round top."""
    pts = [(x - 58, 420), (x - 40, 300), (x - 66 + lean, 190), (x - 40 + lean, top + 24), (x + 8 + lean, top), (x + 58 + lean, top + 30), (x + 36 + lean, 196), (x + 66, 300), (x + 48, 420)]
    return part(blob(pts), c, c2, ink="10204A", inside="".join(stroke(f"M{x + o + lean} {top + 44}C{x + o - 30 + lean} 190 {x + o + 26} 260 {x + o} 340", "FFFFFF", 16, .5) for o in (-6,)))

@icon("wx-aurora", "10204A")
def _():
    wave = lambda y, k=1: [(20, y), (110, y - 58 * k), (210, y - 4 * k), (310, y + 30 * k), (400, y - 30 * k), (492, y - 74 * k)]
    def veil(y, h, c, c2, k):
        top, low = wave(y, k), wave(y + h, k)[::-1]
        d = blob(top, False) + "L" + blob(low, False)[1:] + "z"
        rays = "".join(stroke(f"M{x} {y - 90}V{y + h + 90}", "FFFFFF", 16, .28) for x in (70, 160, 262, 356, 446))
        return part(d, c, c2, inside=rays)
    s = veil(104, 120, "FF9BDC", "C45BE0", 1) + veil(190, 120, "5CF3E4", "22AEDD", .9) + veil(272, 130, "8BFA96", "27C983", .8)
    hill = "M30 452C34 384 92 330 150 338C180 300 226 290 262 294C312 298 342 322 360 350C430 336 478 384 482 452C482 472 458 480 430 480H82C54 480 30 472 30 452z"
    return s + part(hill, "5A74DC", "2C3D96", shines=[(188, 326, 26, 11, -30), (92, 386, 14, 9, -40)]) + face(256, 384, 1.25, 108, mouth="soft", ink="0A1238", blush="FF86B4")

@icon("wx-meteor", "3B1A12")
def _():
    tail = "M30 42C110 40 170 62 216 92C222 70 240 56 258 50C262 92 296 112 344 140C420 190 452 276 430 350L190 420C110 360 92 286 118 240C90 236 72 222 60 206C94 200 112 188 118 172C82 140 46 96 30 42z"
    s = part(tail, "FF8A24", "FF5A1F", ink="7A1E05", shines=[(104, 82, 30, 11, 30)])
    s += part("M108 112C180 126 250 142 320 190C390 240 410 310 380 370L220 380C160 330 150 280 178 240C144 226 118 180 108 112z", "FFE04A", "FFB01F", line=0, rim=False)
    rock = blob([(190, 250), (268, 190), (376, 202), (462, 280), (474, 376), (414, 458), (308, 484), (212, 446), (168, 350)])
    crater = lambda x, y, r: fill(ell(x, y, r, r * .85), "7A4232") + stroke(f"M{x - r * .7} {y + r * .5}q{r * .7} {r * .6} {r * 1.4} 0", "D99A7A", 8)
    s += part(rock, "C07A5C", "7E4436", inside=crater(420, 250, 26) + crater(214, 414, 24) + crater(436, 418, 18), shines=[(236, 244, 30, 14, -38), (204, 286, 10, 9, 0)])
    return s + face(320, 318, 1.35, 104, mouth="soft", ink="33100A") + brows(320, 318, 1.35, 104, "33100A")

if __name__ == "__main__": main()
