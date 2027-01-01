"""The play screen and what opens on it: rods, bait, weather."""
from kit import *
DARK = "rgba(10,22,46,.58)"
def word(label, c, d, w): return button(label, c, d, w=w, h=82, s=44)
def menu(pic, label, note=""):
    return f'<button aria-label="{label}" style="{st(position="relative", font_family="inherit", width=132, height=134, padding=0, background="none", border=0, display="flex", flex_direction="column", align_items="center", gap=0)}">{icon(pic, 112)}{text(label, 32, margin_top=-20)}{badge(note, right=4, top=0) if note else ""}</button>'
def slot(pic, num="", foot="", s=96, on=False):
    edge = YELLOW if on else "rgba(255,255,255,.55)"
    return f'<div style="{st(position="relative", box_sizing="border-box", width=s, height=s, background=DARK, border=f"5px solid {edge}", border_radius=20, display="flex", align_items="center", justify_content="center", flex_shrink=0)}">{icon(pic, s - 18, margin_top=-8) if pic else ""}{at(5, 0, text(num, 24)) if num else ""}{at(-5, s - 42, text(foot, 25), w=s, text_align="center") if foot else ""}</div>'
def hotbar(held="rod"):
    gear = row(slot("rod-pearl", "1", "6.5 km", 112, held == "rod"), slot("bait-spinner", "2", "x10", 112, held == "bait"), gap=8)
    fish = row(*[slot(p, n, k, 88) for p, n, k in [("fish-salmon", "3", "5.1 kg"), ("fish-clownfish", "4", "0.4 kg"), ("fish-blue-tang", "5", "0.6 kg"), (None, "6", ""), (None, "7", "")]], gap=6)
    bag = f'<div style="position: relative">{icon("ui-bag", 104)}{at(0, 74, text("29/40", 27), w=104, text_align="center")}</div>'
    return at(330, 592, row(gear, fish, bag, gap=26, align_items="flex-end"), w=900, display="flex", justify_content="center")
def top(weather="wx-sunny", left="2:10"):
    signs = at(390, 14, row(word("Shop", RED, RED2, 168), word("Tank", GREEN, GREEN2, 168), word("Sell", YELLOW, YELLOW2, 168), gap=10))
    money = at(946, 10, row(icon("coin", 58), text("113M", 50, MONEY), gap=8) + row(icon("pearl", 46), text("1.42K", 34, "#FFC6F0"), gap=8, margin_top=-4), w=300)
    wx = f'<button aria-label="Weather" style="{st(position="absolute", left=1330, top=4, width=120, height=126, padding=0, font_family="inherit", background="none", border=0, display="flex", flex_direction="column", align_items="center")}">{icon(weather, 104)}{text(left, 30, margin_top=-16)}</button>'
    return sides() + signs + money + wx + at(1482, 10, icon("ui-settings", 96))
def side():
    return at(14, 132, col(menu("ui-index", "Index"), menu("ui-daily", "Daily", "!"), menu("ui-rewards", "Rewards"), gap=6)) + at(1454, 132, col(menu("ui-pets", "Pets"), menu("ui-rebirth", "Rebirth"), menu("ui-store", "Store"), gap=6))
def round_(pic, label, c, d, s, p):
    return f'<button aria-label="{label}" style="{st(font_family="inherit", box_sizing="border-box", width=s, height=s, border_radius="50%", padding=0, background=f"linear-gradient({c}, {d})", border=f"7px solid {INK}", box_shadow="inset 0 0 0 6px rgba(255,255,255,.9)", display="flex", align_items="center", justify_content="center", flex_shrink=0)}">{icon(pic, round(s * p))}</button>'
def moves(): return at(1262, 554, row(round_("ui-run", "Run", "#FFC94A", ORANGE, 150, .82), round_("ui-jump", "Jump", "#59C3FF", BLUE2, 150, .7), gap=14))
def stick(): return at(110, 566, box(box(width=56, height=56, border_radius=28, background="rgba(255,255,255,.55)"), width=130, height=130, border_radius=65, background="rgba(255,255,255,.18)", border="3px solid rgba(255,255,255,.4)", display="flex", align_items="center", justify_content="center"))
def hud(held="rod", **k): return top(**k) + side() + stick() + moves() + hotbar(held)

def swap(kind):
    """Opens above the slot: every one you own, tap to hold it."""
    if kind == "rod": items = [("rod-bamboo", "Bamboo", "2.5 km"), ("rod-driftwood", "Driftwood", "3 km"), ("rod-fiberglass", "Fiberglass", "4.2 km"), ("rod-coral", "Coral", "4.7 km"), ("rod-carbon", "Carbon", "5.7 km"), ("rod-pearl", "Pearl", "6.5 km")]; on = 5; px = 408
    else: items = [("bait-worm", "Worm", "Endless"), ("bait-bread", "Dough", "x24"), ("bait-spinner", "Spinner", "x10"), ("bait-fly", "Fly", "x5"), ("bait-golden-lure", "Golden", "x2")]; on = 2; px = 528
    cards = "".join(slab(icon(p, 124, margin="-2px 0 -8px") + text(n, 29) + text(f, 27, MONEY if i == on else "#BFE3FF"), YELLOW if i == on else "#3B86C8", ORANGE2 if i == on else "#1F5690", tag="button", plain=True, width=152, height=206, padding=0, display="flex", flex_direction="column", align_items="center") for i, (p, n, f) in enumerate(items))
    w = 152 * len(items) + 10 * (len(items) - 1) + 40; x = max(168, px - w // 2)
    return at(x, 330, row(cards, gap=10), w=w, h=236, box_sizing="border-box", padding="9px 14px", background="#174A80", border=f"6px solid {INK}", border_radius=30) + at(px - 18, 548, "", w=36, h=36, background="#174A80", transform="rotate(45deg)", clip_path="polygon(100% 100%, -25% 100%, 100% -25%)", border_right=f"6px solid {INK}", border_bottom=f"6px solid {INK}")

# id: name, icon, sky (top, bottom), what it does (picture, words), fish that are up
WX = {"sunny": ("Sunny", ("#4FC3FF", "#1C7FE0"), [("ui-check", "Calm sea")], [("golden-turtle", "Golden Turtle", "Legendary"), ("phoenix-fish", "Phoenix Fish", "Mythic")]),
      "rain": ("Rain", ("#6FA3D8", "#2F5F9E"), [("bait-worm", "Bites +15%")], [("leafy-seadragon", "Leafy Seadragon", "Legendary"), ("crystal-marlin", "Crystal Marlin", "Legendary")]),
      "storm": ("Storm", ("#7A6BE8", "#30277F"), [("ui-star", "Epics +30%"), ("coins", "Electric fish x3")], [("storm-swordfish", "Storm Swordfish", "Mythic"), ("kraken", "Royal Kraken", "Legendary")]),
      "fog": ("Fog", ("#A9A5D0", "#5E5A8C"), [("boost-weight", "Heavier fish"), ("coins", "Shadow fish x4")], [("kraken", "Royal Kraken", "Legendary"), ("sea-serpent", "Tidecaller Serpent", "Mythic")]),
      "golden-hour": ("Golden Hour", ("#FFB53A", "#E0531C"), [("coin", "Coins +50%"), ("coins", "Gold fish x5")], [("golden-turtle", "Golden Turtle", "Legendary"), ("dragon-arowana", "Dragon Arowana", "Legendary")]),
      "blood-moon": ("Blood Moon", ("#D92C4A", "#4B0A2A"), [("ui-star", "Mythics x2"), ("coins", "Blood fish x6")], [("phoenix-fish", "Phoenix Fish", "Mythic"), ("sea-serpent", "Tidecaller Serpent", "Mythic")]),
      "aurora": ("Aurora", ("#2BC9B4", "#3B2C9E"), [("coins", "Frozen fish x4")], [("crystal-marlin", "Crystal Marlin", "Legendary"), ("blue-whale", "Starcrown Whale", "Legendary")]),
      "meteor": ("Meteor Shower", ("#5B4BC9", "#1B1548"), [("coins", "Star fish x10")], [("blue-whale", "Starcrown Whale", "Legendary"), ("dragon-arowana", "Dragon Arowana", "Legendary")])}
def sky(i, w, h):
    """What falls or hangs in the sky of each weather."""
    import random
    r = random.Random(5); o = ""
    for n in range(26):
        x, y = r.randint(0, w), r.randint(-10, h)
        if i in ("rain", "storm"): o += at(x, y, "", w=5, h=40, background="rgba(255,255,255,.34)", border_radius=3, transform="rotate(14deg)")
        elif i in ("blood-moon", "aurora", "meteor"): s = r.choice((4, 6, 9)); o += at(x, y, "", w=s, h=s, background="rgba(255,255,255,.8)", border_radius=s)
        elif n < 7: s = r.randint(60, 170); o += at(x - 60, y - 30, "", w=s, h=s * .36, background="rgba(255,255,255,.2)", border_radius=60)
    return o
def weather(i, left="2:10", w=560, part=.7):
    """The card: its own sky, the weather as a character, what it gives, and the rare fish that are up."""
    name, (a, b), gives, fish = WX[i]
    give = row(*[row(icon(p, 50), text(t, 30), gap=6) for p, t in gives], gap=26, height=50, justify_content="center")
    head = at(0, 0, sky(i, w, 190), w=w, h=190) + at(6, 0, icon("wx-" + i, 148)) + at(172, 10, text(name, 46 if len(name) > 11 else 54, w=12)) + at(172, 82, bar(part, 358, 42, YELLOW, ORANGE, f"Ends in {left}", 29)) + at(0, 142, give, w=w - 14)
    cards = "".join(slab(icon("fish-" + f, 122, margin="-4px 0 -14px") + text(n, 27) + text(r, 26, "#FFF0A8" if r == "Legendary" else "#FFD3EA", margin_top=-3), *RARITY[r], plain=True, width=(w - 48) // 2, height=174, display="flex", flex_direction="column", align_items="center", padding=0) for f, n, r in fish)
    low = at(0, 192, col(text("Rare fish up now", 28), row(cards, gap=12), gap=0, align_items="center"), w=w - 14)
    return box(head + low, position="relative", width=w, height=414, overflow="hidden", background=f"linear-gradient({a}, {b})", border=f"7px solid {INK}", border_radius=32, flex_shrink=0)
EVENT = slab(icon("ui-event", 96, margin="-34px 0 -6px") + text("2x Pearls", 34) + text("Starts Saturday", 27), ORANGE, RED2, width=230, height=142, display="flex", flex_direction="column", align_items="center")
def drop(i, **k): return at(636, 156, EVENT) + at(880, 138, weather(i, **k)) + at(1372, 126, "", w=36, h=36, background=WX[i][1][0], transform="rotate(45deg)", clip_path="polygon(0 0, 125% 0, 0 125%)", border_left=f"7px solid {INK}", border_top=f"7px solid {INK}")

if __name__ == "__main__":
    screen("UiHud", "The play screen", phone("bg-dock", hud()))
    screen("UiRods", "Tap the rod: swap on the spot", phone("bg-dock", hud("rod"), swap("rod")))
    screen("UiBait", "Tap the bait: same panel", phone("bg-dock", hud("bait"), swap("bait")))
    screen("UiWeather", "Tap the weather", phone("bg-dock", hud(weather="wx-storm"), drop("storm")))
    screen("UiWeathers", "Every weather", box("".join(weather(i, t, part=p) for i, t, p in zip(WX, ("3:40", "2:55", "2:10", "1:30", "8:20", "6:05", "5:10", "3:15"), (.73, .7, .7, .5, .83, .76, .64, .65))), display="grid", grid_template_columns="repeat(4, 560px)", gap=32, padding=32, width=2400, height=924, background="#0E2A4A", font_family=FONT), w=2400, h=924)
