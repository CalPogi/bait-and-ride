"""UiIcons: every new icon, grouped, with old and new side by side on top. Old ones come from assets/art/icons (copied to img/old-*.png)."""
from kit import *
import glob
from PIL import Image
ART = HERE + "/../../../assets/art"
NEW = sorted(os.path.basename(p)[:-4] for p in glob.glob(ART + "/icons-v2/*.png"))
GROUPS = [("Menu and buttons", "ui-"), ("Rods", "rod-"), ("Bait", "bait-"), ("Boards and rides", "ride-"), ("Tanks", "tank-"), ("Weather", "wx-"), ("Coins and pearls", ("coin", "pearl", "treasure")), ("Passes, boosts and packs", ("pass-", "boost-", "pack-")), ("Places and links", ("tab-", "soc-"))]
PAIRS = ["ui-shop", "ui-bag", "ui-index", "ui-settings", "ui-rebirth", "rod-trident", "bait-worm", "ride-surfboard", "coins-pouch", "wx-storm"]

def small(src, name, s=256):
    im = Image.open(src).convert("RGBA"); im.thumbnail((s, s), Image.LANCZOS); im.save(f"{HERE}/img/{name}.png")
def page():
    for n in NEW: small(f"{ART}/icons-v2/{n}.png", n)
    for n in PAIRS: small(f"{ART}/icons/{n}.png", "old-" + n)
    lane = lambda label, pre: row(text(label, 34, w=120, width=110), *[box(icon(pre + n, 116), width=138) for n in PAIRS], gap=0)
    out = [box(col(lane("Old", "old-"), lane("New", ""), gap=14), background="#E9D5AC", border_radius=28, padding="22px 30px")]
    for label, pre in GROUPS:
        names = [n for n in NEW if n.startswith(pre)]
        out.append(col(text(label, 34), box("".join(icon(n, 116) for n in names), display="grid", grid_template_columns="repeat(12, 1fr)", gap="16px 9px"), gap=14))
    assert sum(n.startswith(p) for n in NEW for _, p in GROUPS) == len(NEW)
    return box(col(*out, gap=40), width=1600, padding="44px 50px", background=CREAM, font_family=FONT, color=INK)
if __name__ == "__main__": screen("UiIcons", "New icons", page(), h=2520)
