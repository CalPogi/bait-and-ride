"""Packs the Draws mockup into a folder that can be served or published: python build.py SCENES_DIR OUT_DIR
SCENES_DIR holds the four pictures from shoot-scenes.js. Needs Pillow."""
import pathlib
import shutil
import sys

from PIL import Image, ImageFilter

HERE = pathlib.Path(__file__).resolve().parent
ART = HERE.parents[2] / "assets/art"
src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
(out / "art").mkdir(parents=True, exist_ok=True)


def save(im, name, w=None, q=88):
    if w and im.width > w:
        im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    im.save(out / "art" / f"{name}.webp", quality=q)


for n in ("spirits", "rods", "boards", "sky"):
    im = Image.open(src / f"{n}.png").convert("RGB")
    save(im, f"bg-{n}", q=90)
    if n != "sky":
        save(im.resize((400, round(400 * im.height / im.width))).filter(ImageFilter.GaussianBlur(5)), f"far-{n}", q=80)
for n in "spirit-bubble-wisp spirit-driftwood-sprite spirit-foam-puff spirit-pebble-pal spirit-sand-swirl spirit-coral-flame spirit-fog-ghostlight rod-sakura rod-magma rod-galaxy ride-shark-board ride-rainbow-board ride-galaxy-board coins-pouch bait-golden-lure boost-luck bw-ico-draws bw-ico-bag".split():
    save(Image.open(ART / f"icons/{n}.png").convert("RGBA"), n)
save(Image.open(ART / "ui/pearl.png").convert("RGBA"), "pearl")
for n, w in {"title-sign": 520, "close-button": 160, "wallet-plank": 420, "rv-btn-orange": 440, "rv-btn-cream": 430, "btn-grey": 427, "tag-cream": 478, "panel-border": 1502, "rv-new": 220, "rw-star": 90}.items():
    save(Image.open(ART / f"ui/layers/{n}.png").convert("RGBA"), n, w)
for f in ("index.html", "fredoka-one.woff2", "draws.css", "draws.js", "pull.js"):
    shutil.copy(HERE / f, out / f)
print(sum(f.stat().st_size for f in out.rglob("*") if f.is_file()) // 1024, "KB")
