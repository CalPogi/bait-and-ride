"""The Robux store. Names, texts and prices are game/src/shared/Data/Store.luau's."""
from kit import *
from shop import page, listing

GOLD_TINT = "#FCE7B8"
TABS = [("ui-ticket", "Passes"), ("boost-luck", "Boosts"), ("pearl", "Pearls"), ("coins", "Coins")]
def tabs(on):  # four tabs, so each is a little shorter than the shop's to stay on the screen
    return "".join(tab(p, l, l == on) for p, l in TABS).replace("height: 132px", "height: 120px")
def store(on, inner, right=""): return page("Store", "ui-store", inner, w=1060, x=372, right=right, tabs=tabs(on))
def robux(n, **k): return button(f"R$ {n:,}", w=230, **k)

def vip():
    crown = box(icon("pass-vip", 250), width=280, display="flex", justify_content="center", flex_shrink=0)
    words = col(row(chip("Best seller", YELLOW, INK, s=28)), big("VIP", 92, YELLOW), col(big("Golden name tag", 34), big("+10% coins", 34), gap=4), gap=8, flex=1)
    return row(crown, words, robux(499, h=104), gap=20, height=284, padding="0 16px 0 6px", background="#7A3FD1", border=f"8px solid {YELLOW}", border_radius=32, box_shadow=f"inset 0 0 0 5px {INK}", flex_shrink=0)

def passrow(pic, name, meta, price):
    return row(box(icon(pic, 112), width=120, height=116, background=GOLD_TINT, border=f"4px solid {LINE}", border_radius=22, display="flex", align_items="center", justify_content="center", flex_shrink=0),
               col(text(name, 38), text(meta, 27, "#6B5644"), gap=8, flex=1),
               robux(price), gap=20, height=140, padding="0 16px 0 10px", background=PAPER, border=f"4px solid {LINE}", border_radius=28, flex_shrink=0)

PASSES = [
    ("pass-2x-coins", "2× Coins", "Earn twice the coins from fishing.", 399),
    ("pass-lucky-charm", "Lucky Charm", "+25% luck: a higher chance of rare fish.", 299),
    ("pass-auto-collect", "Auto-Collect", "Automatically collects your tank coins.", 199),
    ("pass-bigger-bag", "Bigger Bag", "+40 bag space to hold more fish.", 249),
    ("pass-fast-reel", "Fast Reel", "Shorter tows: reel in fish much faster.", 149),
    ("pack-starter", "Starter Pack", "25M coins and 10 Spinners. One time.", 99),
]

def pack(pic, name, n, bonus, price, h, s, tag="", best=False):
    extra = chip(f"+{bonus}% bonus", "#C22D74", s=30 if best else 28) if bonus else ""
    label = chip("Best value", YELLOW, INK, s=28) if best else text(tag, 26, "#6B5644") if tag else ""
    return row(box(icon(pic, s), width=150, display="flex", justify_content="center", flex_shrink=0),
               col(row(text(n, 52 if best else 44), text("pearls", 30, "#6B5644"), gap=10, align_items="baseline"), text(name, 25, "#6B5644"), gap=0, width=250, flex_shrink=0),
               col(extra, label, gap=6, align_items="flex-start", flex=1),
               robux(price, h=96 if best else 88), gap=16, height=h, padding="0 16px 0 6px", background=GOLD_TINT if best else PAPER, border=f"{6 if best else 4}px solid {ORANGE if best else LINE}", border_radius=28, flex_shrink=0)

if __name__ == "__main__":
    screen("UiStorePasses", "Store: passes, VIP first", store("Passes", listing([vip()] + [passrow(*p) for p in PASSES], part=.42)))
    screen("UiStorePearls", "Store: pearl packs", store("Pearls", col(
        pack("pearls-handful", "Handful of Pearls", "20", 0, 25, 104, 84),
        pack("pearls-pouch", "Pearl Pouch", "110", 10, 125, 110, 100),
        pack("pearls-chest", "Pearl Chest", "600", 20, 625, 122, 118, tag="Popular"),
        pack("pearls-treasure", "Pearl Treasure", "1,300", 30, 1250, 148, 146, best=True),
        gap=7, margin_top=-6), right=row(icon("pearl", 56), big("1.42K", 42, "#FFD6F0"), gap=8)))
