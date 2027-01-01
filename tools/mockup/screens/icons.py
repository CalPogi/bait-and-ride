"""UiIcons: fish next to the new icons, then every icon in its group."""
from kit import *
import glob
ART = HERE + "/../../../assets/art"
NEW = sorted(os.path.basename(p)[:-4] for p in glob.glob(ART + "/icons-v2/*.png"))
GROUPS = [("Rods", "rod-"), ("Bait", "bait-"), ("Boards and rides", "ride-"), ("Tanks", "tank-"), ("Weather", "wx-"), ("Menu and buttons", "ui-"), ("Coins and pearls", ("coin", "pearl", "treasure")), ("Passes, boosts and packs", ("pass-", "boost-", "pack-")), ("Places and links", ("tab-", "soc-"))]
FISH = "clownfish lionfish narwhal golden-turtle blue-tang phoenix-fish".split(); BESIDE = "rod-trident bait-worm ride-surfboard tank-4-reef wx-storm ui-run".split()
def page():
    lane = lambda t, names: row(text(t, 40, width=150), *[icon(n, 196) for n in names], gap=16)
    out = [slab(col(lane("Fish", ["fish-" + f for f in FISH]), lane("New", BESIDE), gap=14), TEAL, TEAL2, r=36, width=1500, padding="26px 34px 36px")]
    for label, pre in GROUPS:
        names = [n for n in NEW if n.startswith(pre)]
        out.append(col(text(label, 42), box("".join(icon(n, 138) for n in names), display="grid", grid_template_columns="repeat(10, 138px)", gap="16px 13px"), gap=10))
    assert sum(n.startswith(p) for n in NEW for _, p in GROUPS) == len(NEW)
    return box(col(*out, gap=34), width=1600, box_sizing="border-box", padding="44px 50px", background="linear-gradient(#2A78B8, #174A80)", font_family=FONT, color=INK)
if __name__ == "__main__": screen("UiIcons", "New icons", page(), h=int(os.environ.get("H", 3200)))
