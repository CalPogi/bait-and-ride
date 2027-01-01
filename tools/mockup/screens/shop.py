from kit import *
TINT = {"Common": "#E4E8EC", "Uncommon": "#D7F0D0", "Rare": "#D3E7FA", "Epic": "#E6DAFB", "Legendary": "#FCE7B8", "Mythic": "#FBD8E8"}

def item(pic, name, r, facts, right, h=136):
    """One line of a shop: picture, name and rarity, what it does, and the one button."""
    return row(box(icon(pic, h - 32), width=h - 16, height=h - 28, background=TINT[r], border=f"4px solid {RARITY[r]}", border_radius=22, display="flex", align_items="center", justify_content="center", flex_shrink=0),
               col(row(text(name, 36), rarity(r), gap=14), row(*[text(f, 27, "#6B5644") for f in facts], gap=26), gap=8, flex=1),
               right, gap=20, height=h, padding="0 16px 0 10px", background=PAPER, border=f"4px solid {LINE}", border_radius=28, flex_shrink=0)
def price(t, can=True, pic="coin"): return button(t, *(() if can else (GREY, GREY2)), pic=pic, w=230)
def owned(): return row(icon("ui-check", 48), text("Owned", 32, "#2F7A1F"), gap=8, width=230, justify_content="center", flex_shrink=0)
def soldout(): return box(text("Sold out", 30, "#8A7A66"), width=230, text_align="center", flex_shrink=0)
def money(c="113M"): return row(icon("coin", 52), big(c, 42, YELLOW), gap=8)
def listing(rows, pos=0, part=.36, shift=0): return row(col(*rows, gap=12, flex=1, margin_top=-shift), scroll(part, pos, 506), gap=16, align_items="flex-start")
TABS = [("rod-bamboo", "Rods"), ("bait-worm", "Bait"), ("ui-surf", "Boards")]
def tabs(on): return "".join(tab(p, l, l == on) for p, l in TABS)
def page(*a, **k):
    """An open page hides the play buttons; only what Roblox draws stays. Keep x at 370 or more, or start below y 110."""
    return phone("bg-dock", sides(), panel(*a, **k), dim=.5)
def shop(on, rows, right, **k): return page("Boards" if on == "Boards" else "Rod & Bait", "ui-surf" if on == "Boards" else "ui-shop", listing(rows, **k), w=1060, x=372, right=right, tabs=tabs(on))

if __name__ == "__main__":
    screen("UiShopRods", "Rod shop, one column", shop("Rods", [
        item("rod-coral", "Coral Rod", "Uncommon", ["Reach 4.7 km", "Luck +10%"], owned()),
        item("rod-carbon", "Carbon Rod", "Rare", ["Reach 5.7 km", "Luck +10%"], owned()),
        item("rod-pearl", "Pearl Rod", "Rare", ["Reach 6.5 km", "Luck +15%"], price("60M")),
        item("rod-trident", "Trident Rod", "Epic", ["Reach 7.7 km", "Luck +15%"], price("150M", False)),
    ], money(), pos=.3))
    screen("UiShopBait", "Bait, with the restock timer", shop("Bait", [
        item("bait-worm", "Worm", "Common", ["Never runs out"], owned()),
        item("bait-spinner", "Spinner x10", "Uncommon", ["Luck +15%", "6 left"], price("300K")),
        item("bait-fly", "Feather Fly x10", "Rare", ["Luck +20%", "3 left"], price("1M")),
        item("bait-golden-lure", "Golden Lure x10", "Legendary", ["Luck +60%"], soldout()),
    ], row(icon("ui-clock", 52), big("Restock 4:30", 34), gap=8), part=.7))
    screen("UiShopBoards", "Boards, style only", shop("Boards", [
        item("ride-surfboard", "Surfboard", "Uncommon", ["Style only"], owned()),
        item("ride-wakeboard", "Wakeboard", "Rare", ["Style only"], price("5M")),
        item("ride-shark-board", "Shark Board", "Epic", ["Style only"], price("80M")),
        item("ride-galaxy-board", "Galaxy Board", "Mythic", ["Style only"], price("1B", False)),
    ], money(), pos=.4, part=.34))
