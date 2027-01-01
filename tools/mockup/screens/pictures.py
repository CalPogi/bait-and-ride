"""Fills img/ with the icons and the fish the screens use. Run it after drawing icons."""
import glob, os
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__)); A = H + "/../../../assets/art/"
FISH = "kraken golden-turtle blue-whale crystal-marlin dragon-arowana leafy-seadragon sea-serpent phoenix-fish sakura-bream storm-swordfish narwhal clownfish blue-tang salmon red-snapper pufferfish cowfish seahorse octopus cuttlefish moray-eel stingray moon-jelly butterflyfish moorish-idol triggerfish angelfish lionfish hammerhead lanternfish bluefin-tuna orca".split()
def put(src, name, s):
    im = Image.open(src).convert("RGBA"); im.thumbnail((s, s), Image.LANCZOS); im.save(f"{H}/img/{name}.png")
for p in glob.glob(A + "icons-v2/*.png"): put(p, os.path.basename(p)[:-4], 320)
for f in FISH: put(f"{A}icons/{f}.png", "fish-" + f, 400)
