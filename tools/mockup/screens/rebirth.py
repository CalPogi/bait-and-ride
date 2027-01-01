"""The Rebirth page, for a player going for Rebirth 2.
Gains and losses are what game/src/server/Systems/Inventory.luau does (onRebirth), not what the old page said."""
from kit import *
from shop import page, money

SOFT = "#6B5644"
def half(title, rows, w, **k):
    return col(text(title, 34), *rows, gap=6, width=w, height=280, padding="12px 18px", background=PAPER, border=f"4px solid {LINE}", border_radius=28, flex_shrink=0, **k)

def gain(pic, what, note):
    return row(box(icon(pic, 86), width=96, display="flex", justify_content="center", flex_shrink=0), col(text(what, 42), text(note, 27, SOFT), gap=2), gap=16, height=100)

def need(pic, what, under, done):
    mark = icon("ui-check", 48) if done else box(width=40, height=40, border_radius=20, border=f"5px solid {GREY}", margin="0 4px", flex_shrink=0)
    return row(icon(pic, 60), col(text(what, 29), under, gap=3, flex=1), mark, gap=12, height=64)

def line(head, c, words):
    return row(text(head, 28, c, width=64), text(words, 27, SOFT), gap=12)

def stop(pic, name, when, done=False, here=False):
    mark = at(40, 30, icon("ui-check" if done else "ui-lock", 36)) if not here else ""
    inner = box(icon(pic, 70 if not here else 52) + mark, position="relative", width=76, height=76, display="flex", align_items="center", justify_content="center", flex_shrink=0)
    return row(inner, col(text(name, 27), text(when, 24, SOFT), gap=0), gap=10, flex_shrink=0, **(dict(padding="0 14px 0 4px", background="#FFE2A3", border=f"4px solid {ORANGE2}", border_radius=24) if here else {}))

def link(done=False): return box(flex=1, height=10, border_radius=5, background=GREEN if done else LINE, min_width=16)

def body():
    gets = half("You get, for good", [
        gain("coins", "×1.5 coins", "now ×1.25"),
        gain("pearl", "+3 pearls", "you have 1.42K"),
    ], 420)
    needs = half("You need", [
        need("coins", "1.5B coins", row(bar(113 / 1500, 250, 24), text("113M", 24, SOFT), gap=10), False),
        need("rod-trident", "Own the Trident Rod", text("150M in the rod shop", 24, SOFT), False),
        need("ui-index", "35 fish in the Index", text("You have 45", 24, "#2F7A1F"), True),
    ], 576)
    kept = col(line("Keep", "#2F7A1F", "Tank fish, Index, pets, boards, passes and pearls"),
               line("Lose", RED2, "Coins, rods, bait and the fish in your Bag"), gap=4, padding="0 8px", height=60, justify_content="center")
    lock = row(icon("ui-lock", 54), col(big("Rebirth", 34), big("Need 1.39B more coins and the Trident Rod", 26, w=5), gap=0), gap=16)
    btn = f'<button disabled style="{st(font_family="inherit", box_sizing="border-box", width=1008, height=88, flex_shrink=0, display="flex", align_items="center", justify_content="center", background=GREY, border=f"5px solid {INK}", border_radius=28, box_shadow=f"inset 0 -9px 0 {GREY2}", padding="0 0 6px")}">{lock}</button>'
    road = row(stop("tank-4-reef", "Reef tank", "Rebirth 1", done=True), link(True),
               stop("ui-rebirth", "Rebirth 2", "next up", here=True), link(),
               stop("tank-5-deep", "Deep tank", "Rebirth 3"), link(),
               stop("tank-6-dome", "Ocean dome", "Rebirth 5"), gap=8, height=78, width=1008)
    return col(row(gets, needs, gap=12), kept, btn, road, gap=8, margin="-4px 0 0", width=1008)

if __name__ == "__main__":
    screen("UiRebirth", "Rebirth: what you get, what you need", page("Rebirth 2", "ui-rebirth", body(), w=1060, x=372, right=money(), h=684, pad=20))
