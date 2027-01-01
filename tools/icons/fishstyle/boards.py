from paint import *

# --- boards --------------------------------------------------------------------------------------------------------
BOARD = "M84 438C52 406 74 300 170 198C270 92 400 44 440 74C470 112 416 246 312 346C210 444 116 468 84 438z"
@icon("ride-surfboard", "54160F")
def _():
    s = part("M196 398C214 440 210 470 188 494C158 476 142 444 144 412z", "FF8A2A") + part("M120 436C130 464 124 480 108 494C90 480 84 462 86 440z", "FF8A2A")
    m = stroke("M76 446L446 68", "FFFFFF", 74) + stroke("M76 446L446 68", "FF4B3E", 46)
    return s + part(BOARD, "FFD23F", "FFAE1F", inside=m, shines=[(196, 196, 32, 12, -46), (238, 156, 11, 8, -46), (400, 92, 10, 7, -30)])

# The others are drawn upright (nose up) and then laid in the surfboard's pose.
def lay(s, a=45): return g(s, a=a)
def at(x, y, a=45):
    """Where an upright point lands after lay()."""
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return 256 + (x - 256) * c - (y - 256) * s, 256 + (x - 256) * s + (y - 256) * c
def mirror(right, top, bottom):
    """An outline the same on both sides: from the top middle down the right points to the bottom middle."""
    return blob([(256, top)] + right + [(256, bottom)] + [(512 - x, y) for x, y in right[::-1]])
def wave(y, c="FFFFFF", w=46): return stroke(f"M60 {y + 30}C140 {y - 60} 230 {y - 40} 256 {y}S370 {y + 70} 460 {y - 30}", c, w)

@icon("ride-bodyboard", "0E2A66")
def _():
    d = "M256 40C340 40 390 90 398 170L412 410C414 450 390 468 356 462Q256 436 156 462C122 468 98 450 100 410L114 170C122 90 172 40 256 40z"
    m = wave(240, "FFFFFF", 72) + wave(346, "7FE0FF", 32)
    return lay(part(d, "2FA8FF", "1A6FE0", inside=m, shines=[(160, 138, 16, 44, 16), (150, 208, 9, 10)]))

@icon("ride-skimboard", "4A2008")
def _():
    d = ell(256, 256, 146, 226)
    grain = "".join(stroke(f"M{x} 20Q{x + b} 256 {x} 500", "B8661F", 9, .75) for x, b in ((176, -34), (256, 6), (336, 34)))
    edge = "M60 322C120 318 130 222 222 214C310 208 338 296 282 318C250 328 232 298 256 280C216 270 196 330 262 356C322 376 384 330 460 278"
    sea = fill(edge + "V520H60z", "19C3BE") + stroke(edge, "FFFFFF", 32) + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff"/>' for x, y, r in ((322, 214, 17), (352, 250, 10)))
    return lay(part(d, "FFC46B", "E8923A", inside=grain + sea, shines=[(160, 158, 15, 44, 24), (144, 226, 9, 10)]))

def boot(x, y, a):
    sole = part(rrect(x - 104, y - 56, 208, 112, 52), "5A6B8C", "3A4666", line=11)
    toe = part(blob([(x - 82, y - 34), (x - 10, y - 46), (x + 70, y - 38), (x + 88, y), (x + 70, y + 38), (x - 10, y + 46), (x - 82, y + 34)]), "39415E", "20253B", shines=[(x + 40, y - 22, 18, 8, 12)], line=10)
    strap = part(rrect(x - 30, y - 56, 46, 112, 20), "FFC93C", "F29A1F", line=9)
    return g(sole + toe + strap, a=a, cx=x, cy=y)
@icon("ride-wakeboard", "063F45")
def _():
    d = "M256 26C328 26 366 54 366 112C350 200 350 312 366 400C366 458 328 486 256 486C184 486 146 458 146 400C162 312 162 200 146 112C146 54 184 26 256 26z"
    m = fill("M0 0H512V96Q256 156 0 96z", "FFFFFF") + fill("M0 512H512V416Q256 356 0 416z", "FFFFFF")
    return lay(part(d, "25D3C4", "0E9FA6", inside=m, shines=[(176, 156, 10, 30, 6)]) + boot(256, 180, -12) + boot(256, 334, 12))

@icon("ride-paddleboard", "0B3F4A")
def _():
    d = mirror([(304, 54), (336, 146), (340, 310), (326, 424), (298, 478)], 10, 494)
    m = fill("M0 0H512V128Q256 196 0 128z", "18BFC0") + fill("M0 512H512V400Q256 342 0 400z", "18BFC0") + fill(rrect(228, 214, 56, 148, 28), "18BFC0")
    board = part(d, "FFF0C8", "FFD98F", inside=m, shines=[(200, 130, 10, 38, 18), (188, 196, 8, 9)])
    pole = wire("M398 86L398 372", "FFB52E", 26, 11) + wire("M366 78L430 78", "39415E", 24, 11)
    blade = part("M398 334C428 340 452 392 448 444C444 486 420 496 398 496C376 496 352 486 348 444C344 392 368 340 398 334z", "FF6A3D", "E8402C", shines=[(376, 400, 8, 24, 16)])
    return lay(g(board, x=-46) + g(pole + blade, x=-22, a=-7, cx=398, cy=300))

def ski(x, y):
    d = f"M{x} {y}C{x + 40} {y + 30} {x + 54} {y + 80} {x + 54} {y + 130}L{x + 50} {y + 420}Q{x + 48} {y + 450} {x} {y + 450}Q{x - 48} {y + 450} {x - 50} {y + 420}L{x - 54} {y + 130}C{x - 54} {y + 80} {x - 40} {y + 30} {x} {y}z"
    m = fill(f"M{x - 70} {y + 74}L{x} {y + 112}L{x + 70} {y + 74}V{y + 118}L{x} {y + 156}L{x - 70} {y + 118}z", "FFFFFF")
    s = part(d, "FF5344", "DD2B30", inside=m, shines=[(x - 26, y + 196, 8, 28, 0)])
    s += part(rrect(x - 44, y + 228, 88, 126, 38), "4A5478", "262C48", line=11, shines=[(x - 18, y + 254, 8, 14, 20)])
    return s + part(rrect(x - 52, y + 264, 104, 40, 17), "FFD23F", "FFAE1F", line=9)
@icon("ride-water-skis", "5A0F14")
def _(): return lay(ski(192, 44) + ski(320, 20))

@icon("ride-hydrofoil", "10255C")
def _():
    mast = part(poly([(232, 210), (304, 190), (300, 420), (248, 424)], 18), "5B77B8", "33477F", shines=[(258, 300, 6, 40, 4)])
    wing = part(blob([(62, 396), (150, 404), (270, 398), (390, 378), (468, 352), (440, 422), (330, 462), (220, 470), (120, 448)]), "2FA8FF", "1765D8", shines=[(150, 426, 34, 8, 8)])
    d = blob([(40, 300), (60, 236), (160, 174), (300, 108), (430, 56), (482, 70), (456, 140), (350, 216), (220, 278), (96, 324)])
    m = stroke("M20 326Q230 262 500 74", "2F8CFF", 52)
    pad = part(blob([(92, 260), (138, 206), (250, 150), (298, 166), (246, 224), (130, 278)]), "39415E", "262C48", line=10, inside="".join(stroke(f"M{x} 300l60 -170", "66718F", 12) for x in (112, 160, 208)))
    return mast + wing + part(d, "FFFFFF", "D6E9FF", inside=m, shines=[(368, 108, 30, 9, -28)]) + pad

@icon("ride-jet-board", "082F3A")
def _():
    noz = part(poly([(196, 400), (316, 400), (330, 486), (182, 486)], 24), "66718F", "3B435F") + part(ell(256, 478, 52, 22), "FFB52E", "FF7A1F", line=11)
    d = mirror([(340, 66), (390, 160), (392, 300), (368, 408), (320, 426)], 20, 428)
    pad = part(mirror([(318, 176), (334, 260), (324, 372)], 142, 392), "3E4766", "242A44", line=10, inside="".join(stroke(f"M150 {y}h220", "66718F", 12) for y in (300, 336, 372)))
    handle = part(rrect(194, 214, 30, 70, 14), "D9DFF0", "9AA6C4", line=10) + part(rrect(288, 214, 30, 70, 14), "D9DFF0", "9AA6C4", line=10) + part(rrect(160, 196, 192, 50, 25), "FFC93C", "F29A1F", line=11, shines=[(200, 210, 22, 6)])
    nose = fill("M0 0H512V100Q256 190 0 100z", "E9FBFF")
    return lay(noz + part(d, "1FD0CE", "0C8FA0", inside=nose, shines=[(160, 168, 13, 40, 22), (146, 238, 8, 9)]) + pad + handle)

@icon("ride-rainbow-board", "3B1560")
def _():
    d = mirror([(310, 62), (350, 160), (354, 296), (330, 416), (290, 478)], 8, 494)
    m = "".join(fill(f"M{x} -20h39v560h-39z", c) for x, c in zip(range(139, 373, 39), ("FF4B4B", "FF9A2E", "FFE03A", "4FD45A", "2FA8FF", "9B5CF0")))
    return lay(part(d, "FF4B4B", "FF4B4B", inside=g(m, x=0), shines=[(190, 160, 10, 40, 18), (174, 230, 7, 9)], k=.12))

@icon("ride-shark-board", "132A52")
def _():
    fin = part("M190 214C120 208 66 238 30 314C90 300 140 318 176 356z", "5E8FD0", "3F6CB0")
    rfin = part("M338 268C392 284 424 320 436 378C396 356 362 356 334 362z", "5E8FD0", "3F6CB0")
    tail = part("M232 420C204 452 160 470 118 470C142 492 152 510 156 532C196 500 228 490 256 490C284 490 316 500 356 532C360 510 370 492 394 470C352 470 308 452 280 420z", "5E8FD0", "3F6CB0")
    d = mirror([(332, 62), (384, 150), (390, 260), (352, 366), (286, 452)], 14, 466)
    belly = fill("M512 80C380 70 282 130 266 220C250 310 300 380 250 520H512z", "F4FAFF")
    gills = "".join(stroke(f"M{x} {y}q30 14 34 46", "2C4F8C", 11) for x, y in ((150, 258), (154, 300), (162, 342)))
    body = part(d, "7FB4F0", "4C7FCB", inside=belly + gills, shines=[(190, 118, 12, 36, 34), (160, 182, 8, 10)])
    s = lay(fin + rfin + tail + body)
    ex, ey = 282, 150
    s += shine(ex + 66, ey + 76, 24, 17, 0, 1).replace("#fff", "#FF8FA0")
    s += f'<ellipse cx="{ex}" cy="{ey}" rx="33" ry="38" fill="#14203F"/>' + shine(ex + 10, ey - 13, 13, 14, 0, 1) + shine(ex - 12, ey + 15, 6, 6, 0, 1)
    mouth = "M330 178Q390 190 430 106Q458 190 408 232Q362 262 330 178z"
    teeth = fill("M322 172L346 204L362 178L382 206L398 160L416 176L424 124L446 130L440 90L320 150z", "FFFFFF") + fill(ell(392, 248, 44, 30), "F7766F")
    return s + part(mouth, "7A1F33", "5A1226", inside=teeth, line=10, rim=False)

@icon("ride-galaxy-board", "1C0B45")
def _():
    d = mirror([(316, 66), (360, 164), (364, 300), (336, 420), (290, 480)], 8, 494)
    neb = fill(blob([(110, 330), (220, 290), (300, 350), (420, 300), (420, 430), (300, 500), (150, 470)]), "C44FD8", .8) + fill(blob([(170, 400), (260, 372), (360, 420), (300, 500), (200, 480)]), "FF7AC0", .85)
    s = lay(part(d, "5B36C8", "331B8A", inside=neb, shines=[(184, 166, 10, 38, 18)]))
    cx, cy = 286, 216
    ring = f"M{cx - 110} {cy + 22}C{cx - 100} {cy + 66} {cx + 120} {cy - 4} {cx + 108} {cy - 46}"
    back = g(wire(f"M{cx - 104} {cy + 20}C{cx - 130} {cy - 10} {cx + 90} {cy - 80} {cx + 108} {cy - 46}", "7FE8FF", 18, 8, None))
    s += back + part(ell(cx, cy, 66), "FFC23C", "FF7A3A", inside=stroke(f"M{cx - 80} {cy - 18}q80 30 160 -20", "FFE58A", 22), shines=[(cx - 28, cy - 34, 16, 11, -35)], line=10) + wire(ring, "7FE8FF", 18, 8, None)
    return s + "".join(part(star(x, y, r, a=t), "FFF07A", "FFD23F", line=9, rim=False) for x, y, r, t in ((196, 320, 36, 10), (398, 112, 28, -8), (150, 400, 24, 0)))

# --- tanks ---------------------------------------------------------------------------------------------------------
def weed(x, y, h, c="4CC94A"): return part(Limb([(x, y), (x - 10, y - h * .35), (x + 10, y - h * .7), (x - 2, y - h)], [12, 13, 11, 7]).d, c, line=9)
@icon("tank-1-fishbowl", "123A6B")
def _():
    bowl = "M150 96C70 140 30 210 34 288C38 400 130 470 256 470C382 470 474 400 478 288C482 210 442 140 362 96z"
    water = fill("M0 176Q64 158 128 176T256 176T384 176T512 176V512H0z", "35B8F2") + fill("M0 176Q64 158 128 176T256 176T384 176T512 176V196Q448 178 384 196T256 196T128 196T0 196z", "C9F3FF")
    water += fill("M0 420Q130 366 256 398T512 400V520H0z", "FFDD8A") + fill("M0 440Q130 392 256 424T512 424V520H0z", "F5BE55") + weed(392, 424, 130) + weed(428, 420, 84) + fish("clownfish", 226, 288, 196)
    water += "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" opacity=".75"/>' for x, y, r in ((338, 236, 10), (354, 210, 6), (330, 262, 5)))
    return part(bowl, "DDF7FF", "C4EDFC", inside=water, shines=[(86, 246, 13, 38, 18), (78, 306, 8, 11, 0)], k=.1) + part(rrect(122, 58, 268, 56, 28), "8FE0FF", "58C4F2", shines=[(176, 78, 24, 7)])

def water(top, sand, c="35B8F2", foam="C9F3FF", sc=("FFDD8A", "F5BE55")):
    s = fill(f"M0 {top}q32 -16 64 0t64 0t64 0t64 0t64 0t64 0t64 0t64 0V520H0z", c) + fill(f"M0 {top}q32 -16 64 0t64 0t64 0t64 0t64 0t64 0t64 0t64 0v20q-32 -16 -64 0t-64 0t-64 0t-64 0t-64 0t-64 0t-64 0t-64 0z", foam)
    return s + fill(f"M0 {sand}Q130 {sand - 46} 256 {sand - 12}T512 {sand - 12}V520H0z", sc[0]) + fill(f"M0 {sand + 22}Q130 {sand - 18} 256 {sand + 14}T512 {sand + 14}V520H0z", sc[1])
def bubbles(*q): return "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" opacity=".75"/>' for x, y, r in q)
def coral(x, y, s, c, c2):
    arms = [[(x, y), (x, y - 120 * s)], [(x, y - 40 * s), (x - 46 * s, y - 62 * s), (x - 52 * s, y - 100 * s)], [(x, y - 54 * s), (x + 44 * s, y - 80 * s), (x + 48 * s, y - 122 * s)]]
    d = [Limb(p, [17 * s, 15 * s]).d for p in arms]
    return "".join(stroke(p, None, 20) for p in d) + "".join(part(p, c, c2, line=0, rim=False) for p in d)

@icon("tank-2-small", "0F2F63")
def _():
    glass = rrect(70, 92, 372, 340, 34)
    w = water(164, 372) + weed(376, 390, 150) + fish("blue-tang", 232, 274, 236) + bubbles((372, 214, 11), (390, 186, 7))
    s = part(glass, "DDF7FF", "C4EDFC", inside=w, shines=[(106, 226, 12, 40, 0), (106, 292, 9, 10)], k=.1)
    return s + part(rrect(50, 58, 412, 62, 24), "4E86E8", "2C5BC4", shines=[(110, 78, 34, 8)]) + part(rrect(50, 404, 412, 62, 24), "4E86E8", "2C5BC4")

def wood(d, shines=()): return part(d, "D98B3F", "B0652A", shines=shines, ink="4A2008")
@icon("tank-3-big", "4A2008")
def _():
    w = water(182, 356) + weed(62, 380, 150) + coral(420, 392, 1.15, "FF7FA8", "F0527F") + fish("clownfish", 166, 262, 170) + fish("yellow-tang", 326, 276, 158, flip=True) + bubbles((250, 212, 10), (262, 188, 6))
    s = part(rrect(36, 134, 440, 260, 24), "DDF7FF", "C4EDFC", inside=w, shines=[(68, 236, 10, 36, 0)], k=.1)
    legs = wood(rrect(56, 398, 66, 62, 18)) + wood(rrect(390, 398, 66, 62, 18))
    return legs + s + wood(rrect(18, 106, 476, 62, 24), [(82, 126, 40, 7, 0)]) + wood(rrect(18, 368, 476, 62, 24))

def rope(x, y, a):
    """Rope wound round a corner of the frame."""
    return g("".join(part(rrect(x - 58, y + k - 17, 116, 34, 17), "FFE2A0", "E8B45C", line=10, ink="4A2008") for k in (-28, 0, 28)), a=a, cx=x, cy=y)
@icon("tank-4-reef", "4A2008")
def _():
    w = water(150, 380, "1FB6D8", "B8F4F0") + coral(146, 420, 1.35, "FF77A8", "EC4684") + coral(374, 424, 1.15, "FFA03A", "F56E22") + fish("mandarinfish", 272, 246, 206) + bubbles((160, 196, 11), (178, 170, 7))
    s = wood(rrect(58, 60, 396, 404, 44), [(140, 82, 40, 7, 0)]) + part(rrect(100, 108, 312, 312, 24), "DDF7FF", "C4EDFC", inside=w, shines=[(130, 232, 9, 32, 0)], k=.1, ink="4A2008")
    top = coral(166, 82, .72, "FF77A8", "EC4684") + coral(346, 82, .64, "FFA03A", "F56E22")
    return top + s + "".join(rope(x, y, a) for x, y, a in ((92, 94, -45), (420, 94, 45), (92, 430, 45), (420, 430, -45)))

@icon("tank-5-deep", "0C1440")
def _():
    glass = "M122 200Q122 154 256 154Q390 154 390 200V444H122z"
    w = water(190, 422, "2B4FB8", "7FA8FF", ("6B6FB8", "4D4F94")) + fill("M0 300H512V520H0z", "14205E", .45) + weed(156, 430, 112, "2FD0A8") + fish("anglerfish", 250, 308, 262) + bubbles((344, 232, 10), (356, 208, 6))
    s = part(glass, "BFD4FF", "8FA8F0", inside=w, shines=[(150, 262, 9, 42, 0)], k=.1)
    cap = part(rrect(102, 146, 308, 56, 22), "5566A8", "343F78", shines=[(154, 164, 30, 7)]) + part(rrect(102, 428, 308, 66, 24), "5566A8", "343F78")
    lamp = wire("M226 52C226 6 286 6 286 52", "F2B33A", 12, 10) + part(rrect(214, 58, 84, 68, 20), "FFF29A", "FFC93C", shines=[(236, 78, 8, 14)], line=11) + part(poly([(196, 66), (224, 30), (288, 30), (316, 66)], 14), "F2B33A", "C97E1C", line=11) + part(rrect(202, 112, 108, 28, 12), "F2B33A", "C97E1C", line=11)
    return s + cap + g(lamp, y=-1, k=1.34, cx=256, cy=140)

def gold(d, shines=(), **k): return part(d, "FFD23F", "F29A1F", shines=shines, ink="5A2A06", **k)
@icon("tank-6-dome", "5A2A06")
def _():
    dome = "M66 372V262C66 130 150 62 256 62C362 62 446 130 446 262V372z"
    w = water(160, 338) + coral(122, 356, .8, "FF77A8", "EC4684") + weed(404, 354, 120) + fish("angelfish", 252, 232, 228) + bubbles((370, 190, 10), (386, 166, 6))
    s = part(dome, "DDF7FF", "C4EDFC", inside=w, shines=[(104, 220, 13, 44, 18), (96, 292, 9, 10)], k=.1, ink="5A2A06")
    base = gold(poly([(52, 362), (460, 362), (486, 482), (26, 482)], 30)) + gold(rrect(40, 346, 432, 50, 24), [(100, 362, 34, 7)])
    shell = part(blob([(216, 468), (196, 434), (206, 408), (232, 396), (256, 390), (280, 396), (306, 408), (316, 434), (296, 468), (256, 474)]), "FFF3DC", "FFC9A0", ink="5A2A06", line=11, inside="".join(stroke(f"M256 476L{x} 390", "E89A6A", 8) for x in (204, 230, 256, 282, 308)))
    return gold(ell(256, 56, 30), [(246, 46, 9, 7)]) + s + base + shell

if __name__ == "__main__": main()
