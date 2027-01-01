"""Fish Index: a scrolling list by rarity and the tapped fish at the right. Fish and rarities from Data/."""
from kit import *
from shop import TINT, page

# (id, name, found)
UNCOMMON = [("butterflyfish", "Butterflyfish", 1), ("moorish-idol", "Moorish Idol", 1), ("triggerfish", "Triggerfish", 1), ("cowfish", "Cowfish", 1), ("pufferfish", "Pufferfish", 1),
            ("seahorse", "Seahorse", 1), ("frogfish", "Frogfish", 0), ("moray-eel", "Moray Eel", 1), ("octopus", "Octopus", 1), ("cuttlefish", "Cuttlefish", 1),
            ("stingray", "Stingray", 1), ("moon-jelly", "Moon Jelly", 1), ("barracuda", "Barracuda", 0), ("salmon", "Salmon", 1), ("bluefin-tuna", "Bluefin Tuna", 1)]
RARE = [("angelfish", "Angelfish", 1), ("parrotfish", "Parrotfish", 0), ("lionfish", "Lionfish", 1), ("hammerhead", "Hammerhead", 1), ("lanternfish", "Lanternfish", 1)]
TAPPED = "salmon"

def tile(i, name, found):
    on = i == TAPPED
    pic = icon(f"fish-{i}", 108) if found else icon(f"fish-{i}", 96, filter="brightness(0)", opacity=.2)
    frame = box(pic, width=152, height=100, display="flex", align_items="center", justify_content="center")
    label = box(name if found else "???", font_size=24, line_height=1.05, color=INK if found else "#8A7A66", text_align="center", width=152)
    return f'<button style="{st(font_family="inherit", box_sizing="border-box", width=162, min_height=132, padding=0, display="flex", flex_direction="column", align_items="center", background="#FFE2A3" if on else PAPER, border=f"5px solid {ORANGE2 if on else LINE}", border_radius=22, overflow="hidden", flex_shrink=0)}">{frame}{label}</button>'
def group(r, count, fish):
    return col(row(rarity(r, 28), text(count, 28, "#6B5644"), gap=14, height=40, flex_shrink=0),
               box("".join(tile(*f) for f in fish), display="flex", flex_wrap="wrap", gap=5), gap=8, flex_shrink=0)

def detail():
    fact = lambda a, b: row(text(a, 26, "#6B5644"), box(flex=1), text(b, 30), width="100%", height=44, border_top=f"3px solid {LINE}")
    return col(icon("fish-salmon", 236, margin="-4px 0 -22px"), text("Salmon", 40), rarity("Uncommon", 28),
               col(fact("Biggest", "62 kg"), fact("Caught", "12"), gap=0, width="100%", margin_top=8),
               col(text("Uncommon water", 28), text("1 to 2.5 km out", 28), gap=2, align_items="center", width="100%", padding="12px 0", background=TINT["Uncommon"], border_radius=18, margin_top=4),
               gap=8, width=300, height=540, padding="6px 18px", align_items="center", background=PAPER, border=f"5px solid {RARITY['Uncommon']}", border_radius=28, flex_shrink=0)

def locked(pic, label):
    return tab(pic, label).replace("</button>", icon("ui-lock", 48, position="absolute", right=16, top=8) + "</button>")

listing = box(col(group("Uncommon", "13 / 15 found", UNCOMMON), group("Rare", "11 / 16 found", RARE), gap=12), width=832, height=544, overflow="hidden", flex_shrink=0)
body = row(listing, scroll(.18, .46, 544), box(detail(), margin_left=-2), gap=12, align_items="flex-start")
found = row(big("45 / 66 found", 34), bar(45 / 66, w=240, h=34), gap=16, margin_right=8)

screen("UiIndex", "Fish Index", page("Fish Index", "ui-index", body, w=1212, h=680, x=372, pad=12, right=found,
       tabs=tab("tab-base", "Base", True) + locked("tab-fjord", "Fjord") + locked("tab-trench", "Trench")))
