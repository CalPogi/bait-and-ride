"""The windows. Each has its own colour. Numbers come from game/src/shared/Data."""
from kit import *
SEA = "#BFE3FF"
def window(*a, **k): return phone("bg-dock", sides(), panel(*a, **k), dim=.35)
def soft(inner, lip=7, **k): return slab(inner, "#2F6FAE", "#15406F", lip=lip, plain=True, **k)

# ---- shops: one column that scrolls, like Grow a Garden ------------------------------------------------------------
TABS = [("rod-bamboo", "Rods"), ("bait-worm", "Bait"), ("ride-surfboard", "Boards")]
def shop(name, on, rows, right, pos):
    def line(pic, n, r, facts, price, state="buy"):
        act = row(icon("ui-check", 54), text("Owned", 36), gap=6, width=226, justify_content="center") if state == "own" else button(price, *((GREEN, GREEN2) if state == "buy" else (GREY, GREY2)), pic="coin", w=226, h=92, s=42)
        return slab(tile(pic, 126, *RARITY[r]) + col(text(n, 44), row(rarity(r), text(facts, 29, SEA), gap=14), gap=6) + box(flex=1) + act, "#173F6E", "#0D2748", lip=6, r=26, plain=True, height=148, display="flex", align_items="center", gap=18, padding="0 16px 4px 9px")
    body = row(col(*[line(*q) for q in rows], gap=12, flex=1, min_width=0, height=560), scroll(.4, pos, 500), gap=14, align_items="flex-start")
    tabs = "".join(tab(p, l, TEAL, TEAL2, l == on) for p, l in TABS)
    return window(name, "ui-shop", body, TEAL, TEAL2, w=880, h=640, x=440, right=right, tabs=tabs)
cash = row(icon("coin", 58), text("113M", 46, MONEY), gap=6, margin_right=6)
stock = row(text("New bait in 4:30", 32, "#FFF3B8"), gap=6, margin_right=4)
screen("UiShopRods", "Shop: rods", shop("Shop", "Rods", [("rod-carbon", "Carbon Rod", "Rare", "5.7 km, luck +10%", "", "own"), ("rod-pearl", "Pearl Rod", "Rare", "6.5 km, luck +15%", "", "own"), ("rod-trident", "Trident Rod", "Epic", "7.7 km, luck +15%", "150M", "far"), ("rod-storm", "Storm Rod", "Legendary", "8.2 km, luck +20%", "2B", "far")], cash, .35))
screen("UiShopBait", "Shop: bait", shop("Shop", "Bait", [("bait-bread", "Bread Dough", "Common", "Luck +5%", "5K"), ("bait-pellets", "Fish Pellets", "Common", "Luck +10%", "15K"), ("bait-spinner", "Spinner", "Uncommon", "Luck +15%", "30K"), ("bait-fly", "Feather Fly", "Rare", "Luck +20%", "100K")], stock, .1))
screen("UiShopBoards", "Shop: boards", shop("Shop", "Boards", [("ride-surfboard", "Surfboard", "Uncommon", "Style only", "", "own"), ("ride-wakeboard", "Wakeboard", "Rare", "Style only", "5M"), ("ride-shark-board", "Shark Board", "Epic", "Style only", "80M"), ("ride-galaxy-board", "Galaxy Board", "Mythic", "Style only", "1B", "far")], cash, .3))

# ---- Robux store ---------------------------------------------------------------------------------------------------
STORE = [("ui-ticket", "Passes"), ("boost-luck", "Boosts"), ("pearl", "Pearls"), ("coins", "Coins")]
def robux(n, w=206): return button(f"R$ {n}", w=w, h=88, s=44)
def banner(pic, n, what, price, c, d, h=150, s=150, t=52):
    faint = at(500, -40, icon(pic, 260, opacity=.16, transform="rotate(18deg)"))
    return slab(faint + icon(pic, s, margin="-14px 0 -8px", position="relative") + col(text(n, t, w=12), text(what, 31), gap=4, position="relative") + box(flex=1) + box(robux(price), position="relative"), c, d, r=28, height=h, position="relative", overflow="hidden", display="flex", align_items="center", gap=16, padding="0 20px 6px 14px")
def store(on, rows, pos):
    body = row(col(*rows, gap=12, flex=1, min_width=0, height=560), scroll(.45, pos, 500), gap=14, align_items="flex-start")
    return window("Store", "ui-store", body, PURPLE, PURPLE2, w=880, h=640, x=440, tabs="".join(tab(p, l, PURPLE, PURPLE2, l == on) for p, l in STORE))
screen("UiStorePasses", "Store: passes", store("Passes", [banner("pass-vip", "VIP", "Gold name, +10% coins", 499, YELLOW, ORANGE2, 216, 164, 84), banner("pass-2x-coins", "2x Coins", "Double from every fish", 399, ORANGE, RED2), banner("pass-lucky-charm", "Lucky Charm", "Luck +25%", 299, GREEN, GREEN2), banner("pass-auto-collect", "Auto-Collect", "", 199, RED, RED2)], 0))
screen("UiStorePearls", "Store: pearls", store("Pearls", [banner("pearls-chest", "600", "20% extra", 625, PINK, PINK2, 216, 210, 96), banner("pearls-treasure", "1,300", "Best value, 30% extra", 1250, PURPLE, PURPLE2, t=62), banner("pearls-pouch", "110", "10% extra", 125, BLUE, BLUE2, t=62), banner("pearls-handful", "20", "", 25, TEAL, TEAL2, t=62)], 0))

# ---- rebirth: what you get, what it takes, one button --------------------------------------------------------------
def gain(pic, a, b, c, d): return slab(icon(pic, 168, margin="-26px 0 -12px -6px") + col(text(a, 74, w=14), text(b, 32), gap=0), c, d, r=28, width=402, height=142, display="flex", align_items="center", gap=10, padding="0 0 4px 8px")
def need(pic, a, ok): return slab(icon(pic, 104, margin_left=-4) + text(a, 34) + box(flex=1) + icon("ui-check" if ok else "ui-close", 62), "#2F6FAE", "#15406F", plain=True, width=402, height=104, display="flex", align_items="center", gap=8, padding="0 14px 4px 6px")
rebirth = col(row(gain("coins", "x1.5", "coins forever", YELLOW, ORANGE2), gain("pearl", "+3", "pearls", PINK, PINK2), gap=14),
              row(need("rod-trident", "Trident Rod", False), need("ui-index", "45 / 35 fish", True), gap=14),
              row(icon("coin", 70, margin_right=-30, z_index=1, position="relative"), bar(.075, 776, 60, label="113M / 1.5B", s=42), gap=0),
              button("Rebirth", GREY, GREY2, pic="ui-lock", w=818, h=96, s=58),
              text("You lose coins, rods, bait and the fish in your Bag", 28, "#FFD0CC"), gap=13, align_items="center")
screen("UiRebirth", "Rebirth", window("Rebirth 2", "ui-rebirth", rebirth, PURPLE, PINK2, w=872, h=650, pad=18))

# ---- daily ---------------------------------------------------------------------------------------------------------
DT = [("ui-daily", "Gifts"), ("ui-bounties", "Bounties")]
def daily(on, inner, t): return window("Daily", "ui-daily", inner, RED, RED2, w=960, h=640, x=420, tabs="".join(tab(p, l, RED, RED2, l == on, "!") for p, l in DT), right=row(icon("ui-clock", 62), text(t, 42), gap=6, margin_right=6))
def day(n, pic, what, state):
    c, d = {"done": ("#3D6C9B", "#1E4268"), "now": (GREEN, GREEN2), "next": (BLUE, BLUE2)}[state]
    foot = button("Claim", YELLOW, ORANGE2, w=188, h=66, s=38, margin_bottom=4) if state == "now" else text(what, 32)
    return slab(text(f"Day {n}", 32) + icon(pic, 128, margin="-2px 0", opacity=.45 if state == "done" else 1) + foot + (icon("ui-check", 92, position="absolute", left=56, top=70) if state == "done" else ""), c, d, r=24, width=206, height=234, position="relative", display="flex", flex_direction="column", align_items="center", justify_content="space-between", padding="2px 0 14px")
week = row(box(day(1, "coins", "500K", "done") + day(2, "bait-bread", "x10", "done") + day(3, "fish-narwhal", "", "now") + day(4, "coins-pouch", "2.5M", "next") + day(5, "bait-spinner", "x10", "next") + day(6, "boost-luck", "2x Luck", "next"), display="grid", grid_template_columns="repeat(3, 206px)", gap=12),
           slab(text("Day 7", 44) + icon("fish-golden-turtle", 252) + text("Golden", 46) + text("Turtle", 46, margin_top=-8) + rarity("Legendary", 32), YELLOW, ORANGE2, r=28, width=250, height=480, display="flex", flex_direction="column", align_items="center", justify_content="space-evenly"), gap=12)
screen("UiDailyGifts", "Daily gifts", daily("Gifts", week, "7:12:40"))
def bounty(pic, t, a, b, c, d, rp, rw, done=False):
    return slab(icon(pic, 112, margin="-4px 0") + col(text(t, 36), bar(a / b, 372, 40, GREEN, GREEN2, f"{a} / {b}", 32), gap=6) + box(flex=1) + col(icon(rp, 82, margin_bottom=-18), text(rw, 32), gap=0, align_items="center", width=112) + (button("Claim", YELLOW, ORANGE2, w=172, h=84, s=42) if done else box(width=172)), c, d, height=113, display="flex", align_items="center", gap=14, padding="0 14px 5px 8px")
bounties = col(bounty("fish-red-snapper", "Red Snapper over 26 kg", 1, 1, GREEN, GREEN2, "coins", "1.5M", True), bounty("fish-lionfish", "Catch 4 Rare fish", 2, 4, ORANGE, ORANGE2, "bait-fly", "x5"), bounty("ride-surfboard", "Jump 6 ramps", 3, 6, RED, RED2, "boost-weight", "2x 15m"),
               slab(icon("treasure-chest", 112, margin="-10px 0 -4px") + col(text("Do all 3", 40), text("1 / 3", 34, MONEY), gap=0) + box(flex=1) + "".join(col(icon(p, 82, margin_bottom=-18), text(t, 32), gap=0, align_items="center", width=104) for p, t in (("coins", "5M"), ("bait-golden-lure", "x2"), ("pearl", "+1"))) + button("Open", GREY, GREY2, w=172, h=84, s=42), PURPLE, PURPLE2, height=113, display="flex", align_items="center", gap=12, padding="0 14px 5px 8px"), gap=10)
screen("UiDailyBounties", "Daily bounties", daily("Bounties", bounties, "7:12:40"))

# ---- fish index: big cards in the colour of their rarity -----------------------------------------------------------
def card(f, n, r, on=True):
    c, d = RARITY[r] if on else ("#2A527E", "#173353")
    return slab(icon("fish-" + f, 118, margin="0 0 -12px", **({} if on else dict(filter="brightness(0)", opacity=.45))) + text(n if on else "???", 27 if len(n) < 10 else 24), c, d, plain=True, r=22, width=157, height=146, display="flex", flex_direction="column", align_items="center", padding=0)
def shelf(r, t, fs): return col(row(rarity(r, 32), text(t, 32), gap=12), box("".join(card(f, n, r, o) for f, n, o in fs), display="grid", grid_template_columns="repeat(5, 157px)", gap=10), gap=6)
index = col(row(col(shelf("Rare", "11 / 16", [("angelfish", "Angelfish", 1), ("lionfish", "Lionfish", 1), ("hammerhead", "Hammerhead", 1), ("lanternfish", "Lanternfish", 1), ("bluefin-tuna", "", 0)]), shelf("Epic", "4 / 11", [("narwhal", "Narwhal", 1), ("orca", "Orca", 1), ("octopus", "", 0), ("great-white", "", 0), ("sawfish", "", 0)]), gap=10, height=396, overflow="hidden"), scroll(.2, .5, 396), gap=12),
            slab(icon("treasure-chest", 88, margin="-10px 0 -4px") + bar(45 / 66, 480, 48, YELLOW, ORANGE, "45 / 66", 36) + box(flex=1) + text("21 to find", 36), BLUE, BLUE2, lip=6, height=86, display="flex", align_items="center", gap=10, padding="0 18px 4px 10px"), gap=12)
def locked(pic, l): return tab(pic, l, BLUE, BLUE2).replace("</button>", icon("ui-lock", 54, position="absolute", right=4, top=2) + "</button>")
screen("UiIndex", "Fish Index", window("Fish Index", "ui-index", index, BLUE, BLUE2, w=922, h=650, x=430, pad=18, tabs=tab("tab-base", "Base", BLUE, BLUE2, True) + locked("tab-fjord", "Fjord") + locked("tab-trench", "Trench")))

# ---- settings ------------------------------------------------------------------------------------------------------
def line(pic, n, ctl): return soft(icon(pic, 92) + text(n, 46) + box(flex=1) + ctl, r=24, height=116, display="flex", align_items="center", gap=14, padding="0 16px 6px 12px")
def slider(v): return f'<div style="{st(position="relative", width=330, height=66, display="flex", align_items="center")}">{bar(v, 330, 40)}{at(round(330 * v) - 33, 0, slab("", "#FFFFFF", "#AFC3DC", r=33, plain=True, width=66, height=66))}</div>'
def switch(on): return button("On" if on else "Off", *((GREEN, GREEN2) if on else (RED, RED2)), w=180, h=84, s=46)
screen("UiSettings", "Settings", window("Settings", "ui-settings", col(line("ui-music", "Music", slider(.6)), line("ui-sound", "Sounds", slider(.82)), line("ui-graphics", "Low graphics", switch(False)), line("ui-camera", "Camera shake", switch(True)), gap=10), "#7D93B2", "#44587A", w=800, h=650))

# ---- claim a plot, once --------------------------------------------------------------------------------------------
claim = at(0, 0, slab("", "#58C8FF", "#1C7FE0", lip=0, r=34, line=7, width=620, height=500), w=620) + at(110, -70, icon("ui-island", 400)) + at(0, 282, text("Your island!", 70, w=15, transform="rotate(-2deg)", display="block"), w=620, text_align="center") + at(110, 378, button("Claim", w=400, h=112, s=64))
screen("UiClaim", "Claim your plot, once", phone("bg-dock", sides(), at(490, 142, claim, w=620, h=500), dim=.35))

# ---- loading -------------------------------------------------------------------------------------------------------
w, v = 1000, .68
logo = at(0, 20, row(text("Bait", 168, w=30, transform="rotate(-4deg)"), text("&amp;", 120, YELLOW, w=24), text("Ride", 168, w=30, transform="rotate(4deg)"), gap=34, justify_content="center"), w=1600)
loading = logo + at(300, 560, bar(v, w, 76, YELLOW, ORANGE, None)) + at(300 + round(w * v) - 110, 488, icon("fish-clownfish", 200)) + at(1316, 566, text("68%", 60)) + at(0, 650, text("Fish in your tank earn coins while you are away", 34), w=1600, text_align="center")
screen("UiLoading", "Loading", phone("bg-wave", loading))

# ---- the catch -----------------------------------------------------------------------------------------------------
shade = at(0, 0, "", w=1600, h=720, background="linear-gradient(rgba(20,8,50,.25) 0%, rgba(20,8,50,0) 30%, rgba(20,8,50,0) 62%, rgba(20,8,50,.6) 100%)")
new = slab(text("New!", 40), RED, RED2, lip=0, r=14, line=5, plain=True, padding="0 16px", transform="rotate(-5deg)")
reveal = shade + at(0, 0, text("Epic!", 140, "#D08CFF", w=26, transform="rotate(-3deg)", display="inline-block", margin_top=22), w=1600, text_align="center") + at(0, 498, row(new, text("Orca", 78, w=15), text("3,420 kg", 56, YELLOW), gap=24, justify_content="center"), w=1600)
reveal += at(0, 598, row(button("Put in tank", pic="ui-tank", w=430, h=104, s=50), button("Keep", ORANGE, ORANGE2, pic="ui-bag", w=300, h=104, s=50), gap=24, justify_content="center"), w=1600) + at(1434, 20, button("Skip", "#4A6A92", "#263F60", w=146, h=84, s=40))
screen("UiReveal", "The catch", phone("bg-reveal", reveal))
