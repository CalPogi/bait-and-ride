#!/usr/bin/env python3
"""Converts the page's background, frame, button and font layers into project/art/.
Pet, egg and pearl pictures come ready-made from the art side and are not touched here.
Run again any time: python3 -I /tmp/board/convert.py"""
import pathlib, shutil
from PIL import Image

BOARD = pathlib.Path("/tmp/board")
REPO = pathlib.Path("/home/user/bait-and-ride")
ART, OUT, UI = BOARD / "art", BOARD / "project/art", REPO / "assets/art/ui"
OUT.mkdir(parents=True, exist_ok=True)


def save(im, name, box=None, q=90):
    if box:
        im.thumbnail(box, Image.LANCZOS)
    im.save(OUT / f"{name}.webp", quality=q)


save(Image.open(UI / "draws/bg-boards.png").convert("RGB"), "bg-boards", (1600, 720))
for name, w in {"panel-border": 1502, "title-sign": 640, "wallet-plank": 420, "close-button": 200, "rv-btn-orange": 440,
                "rv-btn-cream": 430, "btn-grey": 430, "rw-lock": 118, "check": 120, "rv-new": 300}.items():
    save(Image.open(UI / f"layers/{name}.png").convert("RGBA"), name, (w, 4000))
shutil.copy(REPO / "tools/mockup/draws/fredoka-one.woff2", OUT / "fredoka-one.woff2")

