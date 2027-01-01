from kit import *

def hudicon(pic, label, note=""):
    return f'<button aria-label="{label}" style="{st(position="relative", font_family="inherit", width=116, height=124, padding=0, background="none", border=0, display="flex", flex_direction="column", align_items="center", gap=0)}">{icon(pic, 90)}{big(label, 26, margin_top=-10)}{badge(note, right=2, top=-2) if note else ""}</button>'
def sign(pic, label):
    return f'<button style="{st(font_family="inherit", box_sizing="border-box", height=84, padding="0 20px 0 8px", display="flex", align_items="center", gap=6, background=WOOD, border=f"5px solid {INK}", border_radius=22, box_shadow=f"inset 0 -8px 0 {WOOD2}")}">{icon(pic, 72)}{big(label, 32)}</button>'
def slot(pic, num="", foot="", c=PAPER, edge=INK, s=100, up=0):
    return f'<div style="{st(position="relative", box_sizing="border-box", width=s, height=s, background=c, border=f"5px solid {edge}", border_radius=20, display="flex", align_items="center", justify_content="center", flex_shrink=0, margin_top=-up)}">{icon(pic, s - 30) if pic else ""}{at(8, 2, big(num, 24)) if num else ""}{at(0, s - 42, big(foot, 24), w=s - 10, text_align="center") if foot else ""}</div>'
GLASS = "rgba(255,250,238,.80)"
def hotbar(held="rod"):
    gear = row(slot("rod-pearl", "1", "6.5 km", c="#FFE2A3" if held == "rod" else PAPER), slot("bait-spinner", "2", "x10", c="#FFE2A3" if held == "bait" else PAPER), gap=10, padding=10, background="rgba(59,35,20,.55)", border_radius=28)
    fish = row(*[slot(p, n, k, c=GLASS, s=88) for p, n, k in [("fish-salmon", "3", "5.1 kg"), ("fish-clownfish", "4", "0.4 kg"), ("fish-blue-tang", "5", "0.6 kg"), (None, "6", ""), (None, "7", "")]], gap=8)
    bag = f'<div style="position: relative">{slot("ui-bag", s=100, c=GLASS)}{at(0, -16, big("29/40", 24), w=100, text_align="center")}</div>'
    return at(350, 590, row(gear, fish, bag, gap=24), w=900, display="flex", justify_content="center")
def top(weather="wx-sunny", left="2:10"):
    money = at(1030, 14, row(icon("coin", 46), big("113M", 40, YELLOW), gap=6) + row(big("+4.31K/s", 26, "#B9F59C"), icon("pearl", 36), big("1.42K", 28, "#FFD6F0"), gap=8, margin_top=-4), w=310)
    wx = f'<button aria-label="Weather" style="{st(position="absolute", left=1362, top=10, width=100, height=110, padding=0, font_family="inherit", background="none", border=0, display="flex", flex_direction="column", align_items="center")}">{icon(weather, 80)}{big(left, 26, margin_top=-8)}</button>'
    gear = at(1482, 14, roundbtn("ui-settings", 84, .72, label="Settings"))
    return sides() + at(400, 12, row(sign("ui-shop", "Shop"), sign("ui-tank", "Tank"), sign("ui-sell", "Sell"), gap=14)) + money + wx + gear
def side():
    return at(24, 132, col(hudicon("ui-index", "Index"), hudicon("ui-daily", "Daily", "!"), hudicon("ui-rewards", "Rewards"), gap=12)) + at(1466, 132, col(hudicon("ui-pets", "Pets"), hudicon("ui-rebirth", "Rebirth"), hudicon("ui-store", "Store"), gap=12))
def moves(): return at(1250, 552, row(roundbtn("ui-run", 148, .68, label="Run"), roundbtn("ui-jump", 148, .66, label="Jump"), gap=18))
def stick(): return at(110, 560, box(box(width=56, height=56, border_radius=28, background="rgba(255,255,255,.55)"), width=130, height=130, border_radius=65, background="rgba(255,255,255,.18)", border="3px solid rgba(255,255,255,.4)", display="flex", align_items="center", justify_content="center"))
def hud(held="rod", **k): return top(**k) + side() + stick() + moves() + hotbar(held)

def swap(kind):
    """The panel above the rod and bait: every one you own, tap to hold it."""
    if kind == "rod":
        items = [("rod-bamboo", "Bamboo", "2.5 km"), ("rod-driftwood", "Driftwood", "3 km"), ("rod-fiberglass", "Fiberglass", "4.2 km"), ("rod-coral", "Coral", "4.7 km"), ("rod-carbon", "Carbon", "5.7 km"), ("rod-pearl", "Pearl", "6.5 km")]; on = 5; t = "Your rods"; px = 396
    else:
        items = [("bait-worm", "Worm", "Endless"), ("bait-bread", "Bread", "x24"), ("bait-spinner", "Spinner", "x10"), ("bait-fly", "Fly", "x5"), ("bait-golden-lure", "Golden Lure", "x2")]; on = 2; t = "Your bait"; px = 506
    cards = "".join(f'<button style="{st(font_family="inherit", box_sizing="border-box", width=150, height=178, padding="6px 0 0", display="flex", flex_direction="column", align_items="center", background="#FFE2A3" if i == on else PAPER, border=f"5px solid {ORANGE2 if i == on else LINE}", border_radius=22)}">{icon(p, 96)}{text(n, 25)}{text("In hand" if i == on else f, 24, "#8A4B06" if i == on else "#6B5644")}</button>' for i, (p, n, f) in enumerate(items))
    w = 150 * len(items) + 12 * (len(items) - 1) + 52
    x = max(180, px + 50 - w // 2)
    return at(x, 306, row(text(t, 32), box(flex=1), text("Tap one to hold it", 24, "#6B5644"), margin="0 4px 8px") + row(cards, gap=12), w=w, h=258, box_sizing="border-box", padding="14px 20px", background=CREAM, border=f"6px solid {INK}", border_radius=32) + at(px + 30, 552, "", w=34, h=34, background=CREAM, transform="rotate(45deg)", clip_path="polygon(100% 100%, -25% 100%, 100% -25%)", border_right=f"6px solid {INK}", border_bottom=f"6px solid {INK}")

def fishup(p, n, r):
    return col(row(box(icon(p, 84), width=96, height=96, background=PAPER, border=f"5px solid {RARITY[r]}", border_radius=20, display="flex", align_items="center", justify_content="center", flex_shrink=0), rarity(r), gap=12), text(n, 27), gap=6, width=262)
def weather():
    """Ends above Run and Jump, so both stay in reach."""
    body = row(icon("wx-storm", 92), col(text("Storm", 40), text("Ends in 2:10", 25, "#6B5644"), gap=0), box(flex=1), col(chip("Epic fish +30%", "#7A3FD1"), chip("Electric fish sell for 3x", "#9A6200"), gap=6, align_items="flex-end"), gap=12)
    body += text("Biting more right now", 28, display="block", margin="8px 0 8px") + row(fishup("fish-storm-swordfish", "Storm Swordfish", "Mythic"), fishup("fish-kraken", "Royal Kraken", "Legendary"), gap=16)
    body += row(icon("ui-event", 52), text("Weekend event", 26), box(flex=1), text("Starts Saturday", 25, "#6B5644"), gap=12, margin_top=12, padding="4px 16px", background="#FFE2A3", border_radius=18)
    return at(852, 136, body, w=604, h=400, box_sizing="border-box", padding="14px 24px", background=CREAM, border=f"6px solid {INK}", border_radius=32) + at(1394, 122, "", w=34, h=34, background=CREAM, transform="rotate(45deg)", clip_path="polygon(0 0, 125% 0, 0 125%)", border_left=f"6px solid {INK}", border_top=f"6px solid {INK}")

if __name__ == "__main__":
    screen("UiHud", "The play screen", phone("bg-dock", hud()))
    screen("UiRods", "Tap the rod: swap on the spot", phone("bg-dock", hud("rod"), swap("rod")))
    screen("UiBait", "Tap the bait: same panel", phone("bg-dock", hud("bait"), swap("bait")))
    screen("UiWeather", "Tap the weather", phone("bg-dock", hud(weather="wx-storm", left="2:10"), weather()))
