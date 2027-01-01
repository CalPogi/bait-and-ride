"""Daily: two tabs, the 7 day gift path and the bounties. Rewards and rules from Data/Daily.luau."""
from kit import *
from shop import TINT, page

W = 1212
def tabs(on): return "".join(tab(p, l, l == on, "!") for p, l in [("ui-daily", "Gifts"), ("ui-bounties", "Bounties")])
def timer(t): return row(icon("ui-clock", 52), big(t, 34), gap=8)
def daily(on, inner, right, **k): return page("Daily", "ui-daily", inner, w=W, x=372, right=right, tabs=tabs(on), pad=20, **k)

# ---- the gift path -------------------------------------------------------
def stop(day, pic, what, more="", done=False):
    """A small day on the path."""
    foot = icon("ui-check", 52) if done else col(text(what, 28), text(more, 24, "#6B5644") if more else "", gap=0, align_items="center")
    return col(text(f"Day {day}", 24, "#6B5644"), icon(pic, 82, opacity=.4 if done else 1), box(foot, height=62, display="flex", align_items="center", justify_content="center"),
               gap=8, width=108, height=228, padding="14px 0 10px", align_items="center", background="#E9F5DF" if done else PAPER,
               border=f"4px solid {'#8FCB7E' if done else LINE}", border_radius=26, position="relative", flex_shrink=0)

def gifts():
    today = col(text("Today · Day 3", 32), icon("fish-narwhal", 238, margin="-8px 0 -14px"), row(text("Narwhal", 40), rarity("Epic"), gap=12),
                text("A free fish", 26, "#6B5644"), button("Claim", w=268, h=100, s=46, margin_top=8),
                gap=6, width=320, height=492, padding="18px 0 0", align_items="center", background=TINT["Epic"],
                border=f"7px solid {INK}", border_radius=34, position="relative", flex_shrink=0)
    prize = col(text("Day 7", 32), icon("fish-golden-turtle", 214, margin="0"), text("Golden Turtle", 30), rarity("Legendary", 28),
                gap=14, width=240, height=420, padding="18px 0 0", align_items="center", background=TINT["Legendary"],
                border=f"7px solid {RARITY['Legendary']}", border_radius=34, position="relative", flex_shrink=0)
    # the path behind the days: walked up to today in green
    road = at(60, 238, "", w=330, h=24, background=GREEN, border=f"5px solid {INK}", border_radius=12, box_sizing="border-box")
    road += at(380, 238, "", w=680, h=24, background="#D9C7A4", border=f"5px solid {INK}", border_radius=12, box_sizing="border-box")
    days = row(stop(1, "coins", "", done=True), stop(2, "bait-bread", "", done=True), today,
               stop(4, "coins-pouch", "2.5M"), stop(5, "bait-spinner", "×10", "Spinner"), stop(6, "boost-luck", "2× Luck", "30 min"), prize,
               gap=0, justify_content="space-between", position="relative", height=500)
    return box(road + days, position="relative")

# ---- bounties ------------------------------------------------------------
def framed(pic, s=96, c=PAPER, edge=LINE):
    return box(icon(pic, s - 14), width=s, height=s, background=c, border=f"4px solid {edge}", border_radius=22, display="flex", align_items="center", justify_content="center", flex_shrink=0)
def reward(pic, amount, more="", s=76):
    return row(icon(pic, s), col(text(amount, 32), text(more, 24, "#6B5644") if more else "", gap=0), gap=8)

def bounty(pic, title, level, c, done, of, rew, claim=False):
    mid = col(text(title, 30), row(chip(level, c, width=96, text_align="center"), bar(done / of, w=300, h=36, label=f"{done} / {of}"), gap=16), gap=10, flex=1)
    end = box(button("Claim", w=190) if claim else "", width=190, flex_shrink=0)
    return row(framed(pic), mid, box(rew, width=228, flex_shrink=0), end, gap=18, height=116, padding="0 14px 0 10px",
               background=PAPER, border=f"4px solid {GREEN if claim else LINE}", border_radius=28, flex_shrink=0)

def bounties():
    rows = [bounty("fish-red-snapper", "Catch a Red Snapper over 26.8 kg", "Easy", "#2C7F26", 1, 1, reward("coins", "1.5M"), True),
            bounty("fish-salmon", "Catch 4 Rare fish", "Medium", ORANGE2, 2, 4, reward("bait-fly", "×5", "Feather Fly")),
            bounty("ride-surfboard", "Land 6 ramp jumps on the tow", "Hard", "#A8231A", 3, 6, reward("boost-weight", "2× Weight", "15 min"))]
    chest = row(icon("treasure-chest", 132, margin="-10px 0 -6px"), col(text("Finish all 3", 40), text("1 of 3 done", 26, "#6B5644"), gap=4, width=250),
                box(flex=1), reward("coins", "5M", s=84), reward("bait-golden-lure", "×2", "Golden Lure", s=84), reward("pearl", "+1", "Pearl", s=72),
                gap=26, height=130, padding="0 26px 0 14px", background=TINT["Legendary"], border=f"5px solid {RARITY['Legendary']}", border_radius=28, margin_top=4)
    return col(*rows, chest, gap=10, margin_top=-4)

screen("UiDailyGifts", "Daily gifts, the 7 day path", daily("Gifts", gifts(), timer("Next in 7:12:40")))
screen("UiDailyBounties", "Daily bounties and the chest", daily("Bounties", bounties(), timer("New in 7:12:40")))
