"""The moments around play: loading, claiming the island, settings and the catch reveal.

Pictures of its own in img/: bg-wave and bg-reveal are frames 28.5 s and 44 s of the whole-catch film (tools/mockup/catch),
taken at 1600 x 720 with its words and its striped rays switched off; ui-island-big is the 512 px icon.
"""
import math, random
from kit import *
from shop import page

PLANKS = f"linear-gradient({WOOD} 0 49%, {WOOD2} 49% 51%, {WOOD} 51% 100%)"

# ---------------- loading ----------------
def nail(x, y): return at(x, y, "", w=20, h=20, border_radius=10, background=INK, box_shadow="inset 3px 3px 0 #A9A096")
def woodsign():
    ropes = "".join(at(x, -10, "", w=16, h=70, background="#D9B77A", border=f"4px solid {INK}", border_radius=8) for x in (530, 1046))
    title = row(big("Bait", 124, w=22), big("&amp;", 96, YELLOW, w=20), big("Ride", 124, w=22), gap=30, justify_content="center", height="100%")
    return ropes + at(430, 40, title + nail(22, 22) + nail(686, 22) + nail(22, 148) + nail(686, 148), w=740, h=202, box_sizing="border-box", background=PLANKS,
                      border=f"8px solid {INK}", border_radius=44, box_shadow=f"inset 0 -14px 0 {WOOD2}, 0 14px 0 rgba(20,30,50,.25)")
def loading(part=.68):
    x, y, w = 250, 532, 960
    fill = round((w - 16) * part)
    track = at(x, y, box(box(height=14, margin="6px 16px 0", background="rgba(255,255,255,.4)", border_radius=7), width=fill, height="100%", background=GREEN, border_radius=30, box_shadow=f"inset 0 -12px 0 {GREEN2}"),
               w=w, h=72, box_sizing="border-box", background=CREAM, border=f"8px solid {INK}", border_radius=36)
    fish = at(x + fill - 92, y - 72, icon("fish-clownfish", 190, transform="rotate(-8deg)", filter="drop-shadow(0 8px 0 rgba(30,20,10,.25))"), w=190, h=190)
    pct = at(x + w + 24, y, big(f"{round(part * 100)}%", 56, w=12), h=72, display="flex", align_items="center")
    tip = at(0, 630, row(icon("coin", 44), text("Fish in your tank earn coins, even while you are away.", 30), gap=12, padding="8px 28px 8px 18px", background=CREAM, border=f"5px solid {INK}", border_radius=34),
             w=1600, display="flex", justify_content="center")
    return phone("bg-wave", woodsign(), track, fish, pct, tip)

# ---------------- claim ----------------
def claim():
    card = col(box(icon("ui-island-big", 320), height=300, display="flex", align_items="center"),
               text("This island is yours", 56),
               text("Your tank, your dock, your coins.", 30, "#6B5644"),
               button("Claim it", w=480, h=112, s=52, margin_top=16),
               gap=10, align_items="center", justify_content="center", height="100%")
    return phone("bg-dock", sides(), at(440, 40, card, w=720, h=640, box_sizing="border-box", background=CREAM, border=f"6px solid {INK}", border_radius=44, box_shadow="0 16px 0 rgba(10,30,48,.3)"), dim=.25)

# ---------------- settings ----------------
def slider(part):
    w = 390
    knob = at(round(part * (w - 64)), 12, "", w=64, h=64, box_sizing="border-box", border_radius=32, background=PAPER, border=f"6px solid {INK}", box_shadow="inset 0 -7px 0 #E3CDA2")
    track = at(0, 30, box(width=f"{part * 100:g}%", height="100%", background=GREEN, border_radius=14), w=w, h=28, box_sizing="border-box", background="#D9C7A4", border=f"4px solid {INK}", border_radius=14)
    return box(track + knob, position="relative", width=w, height=88, flex_shrink=0)
def switch(on):
    word = at(20 if on else 86, 0, big("On" if on else "Off", 30, w=7), w=60, h=78, display="flex", align_items="center", justify_content="center")
    knob = at(88 if on else 6, 6, "", w=66, h=66, box_sizing="border-box", border_radius=33, background=PAPER, border=f"5px solid {INK}", box_shadow="inset 0 -7px 0 #E3CDA2")
    return f'<button role="switch" aria-checked="{str(on).lower()}" style="{st(position="relative", font_family="inherit", box_sizing="border-box", width=170, height=88, padding=0, background=GREEN if on else GREY, border=f"5px solid {INK}", border_radius=44, flex_shrink=0)}">{word}{knob}</button>'
def setting(pic, name, control, note=""):
    return row(icon(pic, 92), col(text(name, 38), text(note, 25, "#6B5644") if note else "", gap=4, flex=1), control,
               gap=20, height=116, padding="0 24px 0 14px", background=PAPER, border=f"4px solid {LINE}", border_radius=28, flex_shrink=0)
def settings():
    return page("Settings", "ui-settings", col(
        setting("ui-music", "Music", slider(.6)),
        setting("ui-sound", "Sounds", slider(.85)),
        setting("ui-graphics", "Low graphics", switch(False), "Smoother on older phones"),
        setting("ui-camera", "Camera shake", switch(True)), gap=12), w=900, x=370)

# ---------------- reveal ----------------
FX, FY = 1030, 330   # the middle of the fish
def circle(x, y, r, bg, blur=0, **k):
    if blur: k["filter"] = f"blur({blur}px)"
    return at(x - r, y - r, "", w=2 * r, h=2 * r, border_radius="50%", background=bg, **k)
def specks():
    """Light rising around the fish: small sharp ones near it, big soft ones further out."""
    r, out = random.Random(7), []
    for n, rmin, rmax, blur, reach in ((34, 3, 6, 0, 360), (16, 7, 11, 2, 430), (7, 18, 30, 8, 500)):
        for i in range(n):
            a, d = r.uniform(0, 2 * math.pi), r.uniform(190, reach)
            x, y, s = round(FX + math.cos(a) * d * 1.15), round(FY + math.sin(a) * d * .75), r.randint(rmin, rmax)
            if not 40 < y < 580: continue
            c = r.choice(["255,255,255", "255,244,190", "232,204,255"])
            out.append(circle(x, y, s, f"radial-gradient(circle, rgba({c},1) 0%, rgba({c},.85) 35%, rgba({c},0) 72%)", blur))
            if not blur and i % 3 == 0:   # a short tail under it, so it reads as rising
                out.append(at(x - 2, y + s, "", w=4, h=s * 6, border_radius=2, background=f"linear-gradient(rgba({c},.8), rgba({c},0))"))
    return "".join(out)
def reveal():
    """The film's own frame (the real 3D fish and its soft round glow), with no striped sun and no bars: nothing can miss the edges."""
    shade = at(0, 0, "", w=1600, h=720, background="linear-gradient(rgba(20,8,50,.25) 0%, rgba(20,8,50,0) 30%, rgba(20,8,50,0) 62%, rgba(20,8,50,.6) 100%)")
    epic = at(300, 2, big("EPIC!", 138, "#C58BFF", w=26, letter_spacing="3px"), w=1000, text_align="center")
    new = row(icon("ui-index", 52), text("New in your Index", 28), gap=8, padding="4px 20px 4px 10px", background=CREAM, border=f"5px solid {INK}", border_radius=34)
    name = at(300, 512, row(big("Orca", 66, w=14), big("3,420 kg", 48, YELLOW, w=11), new, gap=28, justify_content="center"), w=1000)
    buttons = at(0, 604, row(button("Place in tank", pic="ui-tank", w=430, h=96, s=42), button("Sell 4.2M", ORANGE, ORANGE2, pic="coin", w=310, h=96, s=40), button("Keep", WOOD, WOOD2, pic="ui-bag", w=220, h=96, s=40), gap=24, justify_content="center"), w=1600)
    skip = f'<button style="{st(position="absolute", left=1432, top=20, width=144, height=88, padding=0, font_family="inherit", background="rgba(20,22,28,.55)", border=f"4px solid {CREAM}", border_radius=44)}">{big("Skip", 34, w=7)}</button>'
    return phone("bg-reveal", shade, specks(), epic, name, buttons, skip)

if __name__ == "__main__":
    screen("UiLoading", "Loading", loading())
    screen("UiClaim", "First join: claim your island", claim())
    screen("UiSettings", "Settings", settings())
    screen("UiReveal", "The catch reveal", reveal())
