#!/usr/bin/env python3
"""Draws the blank pieces of the menus (windows, buttons, tabs, cards, rows, bars ...) after the screens Kiel
approved (/mnt/project-files/ui-v3), one picture each, no words: assets/art/ui/pieces/ui-*.png, 2 px to a page px.

Each is cut in nine (Ui/Pieces.luau says where): the corners keep their size, the middle stretches. Colours are
read off the approved screens. Run: python3 tools/ui_pieces.py   (also writes Ui/Pieces.luau)
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = ROOT + "/assets/art/ui/pieces/"
S, AA = 2, 3  # picture px to a page px; extra samples for smooth edges
Q = S * AA
SLICES = {}


def rgb(h):
    return np.array([int(h[i : i + 2], 16) for i in (0, 2, 4)], float)


class Art:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.c = np.zeros((int(h * Q), int(w * Q), 3))
        self.a = np.zeros(self.c.shape[:2])
        self.y, self.x = (np.mgrid[: self.c.shape[0], : self.c.shape[1]] + 0.5) / Q

    def box(self, x, y, w, h, r, soft=0.17):
        """How much each px is inside a rounded box."""
        if not isinstance(r, tuple):
            r = (r, r)  # top, bottom
        rr = np.where(self.y < y + h / 2, r[0], r[1])
        dx = np.abs(self.x - x - w / 2) - w / 2 + rr
        dy = np.abs(self.y - y - h / 2) - h / 2 + rr
        d = np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - rr
        return np.clip(0.5 - d / soft, 0, 1)

    def pill(self, cx, cy, long, thick, deg, soft):
        t = np.deg2rad(deg)
        u = (self.x - cx) * np.cos(t) + (self.y - cy) * np.sin(t)
        v = -(self.x - cx) * np.sin(t) + (self.y - cy) * np.cos(t)
        d = np.hypot(np.maximum(np.abs(u) - long / 2, 0), v) - thick / 2
        return np.clip(0.5 - d / soft, 0, 1)

    def paint(self, m, colour):
        if isinstance(colour, str):
            colour = rgb(colour)
        out = m + self.a * (1 - m)
        k = (m / np.maximum(out, 1e-6))[..., None]
        self.c, self.a = colour * k + self.c * (1 - k), out

    def down(self, stops, y0, y1):
        """A colour that runs from top to bottom: [(0..1, hex), ...]"""
        t = np.clip((self.y - y0) / (y1 - y0), 0, 1)
        return np.stack([np.interp(t, [s[0] for s in stops], [rgb(s[1])[i] for s in stops]) for i in range(3)], -1)

    def save(self, name, l, t, r, b):
        """l, t, r, b: how wide the corners are, in page px."""
        im = Image.fromarray(np.dstack([self.c, self.a * 255]).round().astype("uint8"), "RGBA")
        im.convert("RGBa").resize((int(self.w * S), int(self.h * S)), Image.BOX).convert("RGBA").save(OUT + name + ".png")
        SLICES[name] = (int(self.w), int(self.h), l, t, r, b)


# outline, lower lip, low, high, rim along the top, glint
BUTTON = {
    "green": ("06351a", "068a2c", "17c246", "3ddb4e", "73f06c", "c4ffb4"),
    "red": ("4d0716", "b00f22", "f52b36", "ff5046", "ff857c", "ffd4c8"),
    "yellow": ("5c2303", "d87606", "ffab14", "ffc528", "ffe273", "fff8cf"),
    "orange": ("501604", "c44d04", "fa7a14", "ff9826", "ffc067", "ffedc8"),
    "blue": ("071f5c", "0a53c4", "1a86f5", "35a6ff", "74cdff", "d8f4ff"),
    "grey": ("23202f", "615a68", "88838f", "9f9ba5", "bfbcc4", "e0dee4"),
    "purple": ("2c0b5e", "6a20b8", "9f43ee", "ba62fa", "d996ff", "f6dcff"),
    "pink": ("5c1248", "c43680", "f55ca0", "ff82b8", "ffb0d5", "ffe8f4"),
    "teal": ("063f44", "06827e", "14b5a8", "30d3c4", "7beee0", "d6fff8"),
}


def button(name, p):
    W, H, R = 116, 94, 33
    a = Art(W, H)
    a.paint(a.box(0, 0, W, H, R), p[0])
    o = 5.5
    a.paint(a.box(o, o, W - 2 * o, H - 2 * o, R - o), p[1])
    body = a.box(o, o, W - 2 * o, H - 2 * o - 9, R - o)
    a.paint(body, a.down([(0, p[3]), (0.46, p[3]), (0.56, p[2]), (1, p[2])], o, H - 15))
    a.paint(body * (1 - a.box(o, o + 6, W - 2 * o, H, R - o, 2.2)) * np.clip(1.25 - a.y / 34, 0, 1), p[4])
    a.paint(body * a.pill(25, 20, 10, 7.5, -36, 2.4) * 0.8, p[5])
    a.save(name, 50, 42, 44, 46)


# outline, lower lip, low, high, rim, glint
TILE = {
    "blue": ("0b57b5", "0768dc", "1d8ffc", "2aa3ff", "66d2ff", "d2f8ff"),
    "yellow": ("94600f", "ef9410", "ffb60e", "ffdc22", "fff08a", "fffbe0"),
    "orange": ("7a2c10", "d9480f", "f97316", "ff8f22", "ffc27a", "ffeed2"),
    "green": ("0c6a30", "10953a", "3ccb42", "44d640", "b0f783", "edffd8"),
    "purple": ("4c10a0", "6d1fd0", "9a35f2", "b34cf8", "d37aff", "f2d2ff"),
    "violet": ("200b58", "34128c", "4f1fb4", "6a35d2", "9866f0", "dcc8ff"),
    "pink": ("5a2380", "d04496", "f35d9b", "ff85b9", "ffc2dd", "fff0f6"),
    "teal": ("0a5f6a", "0b8a8c", "18b4ae", "31cfc4", "8af0e2", "e0fffa"),
    "leaf": ("0c6a30", "10853a", "2fb53e", "52cc46", "a8ee86", "e8ffd8"),
    "red": ("7a0f1c", "b51226", "ec2f3a", "ff5b50", "ff9a90", "ffe0d8"),
    "deep": ("0a3182", "0c47b0", "1660d8", "2a80f0", "62b0ff", "cde8ff"),
    "night": ("071f58", "0a2c6c", "0d4488", "12498f", "1f5ba2", "2f6cb2"),
    "sky": ("2c86cf", "3aa5ee", "66c8fb", "8ddcff", "c4f2ff", "ffffff"),
    "grey": ("4c5664", "69747f", "8f9aa6", "aab4c0", "cdd5de", "eef2f6"),
}


def tile(name, p):
    W, H, R = 108, 108, 28
    a = Art(W, H)
    a.paint(a.box(0, 0, W, H, R), p[0])
    o = 3.6
    a.paint(a.box(o, o, W - 2 * o, H - 2 * o, R - o), p[1])
    body = a.box(o, o, W - 2 * o, H - 2 * o - 6.5, R - o, 1.4)
    a.paint(body, a.down([(0, p[3]), (1, p[2])], 8, H - 14))
    a.paint(body * (1 - a.box(o + 4, o + 5, W - 2 * o - 6, H, R - o - 2, 2.4)) * np.clip(1.15 - a.y / 62, 0.12, 1), p[4])
    a.paint(body * a.pill(19, 16.5, 9, 5, -38, 3) * 0.85, p[5])
    a.save(name, 40, 36, 34, 36)


def row():
    W, H, R = 120, 114, 32
    a = Art(W, H)
    a.paint(a.box(0, 0, W, H, R), "1274cc")
    a.paint(a.box(2.6, 2.6, W - 5.2, H - 5.2, R - 2.6), "1583e2")
    body = a.box(2.6, 2.6, W - 5.2, H - 8.6, R - 2.6, 1.2)
    a.paint(body, a.down([(0, "4cbbff"), (1, "38a4fb")], 8, H - 12))
    a.paint(body * (1 - a.box(7.5, 9, W - 13, H, R - 7, 2)) * np.clip(1.1 - a.y / 80, 0.15, 1), "8fe2ff")
    a.save("ui-row", 42, 40, 40, 40)


# header: high, low, rim, glint
HEAD = {
    "purple": ("c153fb", "a53fec", "e59bff", "ffe9ff"),
    "green": ("4fe04f", "27c33a", "9cf787", "e9ffdc"),
    "red": ("fb3f45", "dd1f31", "ff8a86", "ffe2dc"),
    "blue": ("2f93fb", "126bea", "6fc8ff", "ddf6ff"),
    "deep": ("2f93fb", "126bea", "6fc8ff", "ddf6ff"),
    "steel": ("6e88cb", "4f69b4", "9fb4ea", "e4ecff"),
    "orange": ("ff9a30", "f2720f", "ffc780", "fff1dc"),
    "teal": ("35d8c8", "14ada4", "90f4e6", "e4fffa"),
    "pink": ("ff85b9", "ee559a", "ffc2dd", "fff0f6"),
    "yellow": ("ffd63a", "ffae12", "fff08a", "fffbe0"),
}


def window(name, p):
    W, H, R, HEADER = 200, 260, 70, 104
    a = Art(W, H)
    ink, o = "06104a", 6
    a.paint(a.box(0, 0, W, H, R), ink)
    full = a.box(o, o, W - 2 * o, H - 2 * o, R - o)
    a.paint(full, a.down([(0, p[0]), (0.5, p[0]), (0.56, p[1]), (1, p[1])], o, HEADER))
    a.paint(full * (1 - a.box(o + 2, o + 7, W - 2 * o - 4, H, R - o - 2, 2.2)) * np.clip(1.2 - a.y / 78, 0, 1), p[2])
    a.paint(full * a.pill(36, 31, 11, 6, -43, 4) * 0.8, p[3])
    # the body lies over the title bar with round corners of its own, and throws a soft shadow up onto it
    a.paint(full * a.box(o - 2, HEADER - 9, W - 2 * o + 4, H, 58, 12) * 0.3, ink)
    a.paint(full * a.box(o - 1, HEADER - 3, W - 2 * o + 2, H, 56), "1c4fa8")
    low = a.box(o, HEADER + 1, W - 2 * o, H - HEADER - 1 - o, (53, R - o))
    a.paint(low, "27a5fb")
    body = a.box(o, HEADER + 1, W - 2 * o, H - HEADER - 1 - o - 15, (53, R - 2), 1.2)
    a.paint(body, "66dcff")
    a.paint(body * (1 - a.box(o + 4, HEADER + 7, W - 2 * o - 8, H, (50, R), 2.4)) * np.clip(1.5 - (a.y - HEADER) / 60, 0, 1) * 0.8, "aef2ff")
    a.save(name, 92, 172, 92, 84)


def cross():
    a = Art(56, 56)
    for c, t in (("8c1023", 23), ("ffffff", 14.5)):
        m = np.maximum(a.pill(28, 28, 31, t, 45, 0.17), a.pill(28, 28, 31, t, -45, 0.17))
        a.paint(m, c)
    a.save("ui-x", 0, 0, 0, 0)


def bars():
    for name, edge, low, high in (("ui-bar", "0c1030", "4a2d25", "523129"), ("ui-slide", "06246a", "0f55bd", "1a62cc")):
        a = Art(80, 52)
        a.paint(a.box(0, 0, 80, 52, 26), edge)
        a.paint(a.box(5, 5, 70, 42, 21), a.down([(0, low), (0.3, high), (1, high)], 5, 47))
        a.save(name, 30, 25, 30, 25)
    for name, p in (("ui-bar-fill", ("ffe22e", "ffc40f", "f9a208", "fff7b0")), ("ui-slide-fill", ("55d2ff", "1f97ff", "0f70ee", "c8f6ff"))):
        a = Art(70, 42)
        m = a.box(0, 0, 70, 42, 21)
        a.paint(m, a.down([(0, p[0]), (0.46, p[1]), (0.54, p[1]), (0.84, p[1]), (0.92, p[2]), (1, p[2])], 0, 42))
        a.paint(m * a.pill(17, 10, 8, 4.5, -32, 3) * 0.9, p[3])
        a.save(name, 30, 20, 24, 20)
    a = Art(76, 76)
    a.paint(a.box(0, 0, 76, 76, 38), "0a1a52")
    a.paint(a.box(6, 6, 64, 64, 32), "c9cbe6")
    a.paint(a.box(6, 6, 64, 64, 32) * a.box(3, 0, 66, 62, 32, 3), "ffffff")
    a.save("ui-knob", 0, 0, 0, 0)
    a = Art(28, 80)
    a.paint(a.box(0, 0, 28, 80, 14), "0a4cae")
    a.paint(a.box(4.5, 4.5, 19, 71, 9.5), "0a6ce4")
    a.save("ui-scroll", 13, 20, 13, 20)
    a = Art(20, 60)
    a.paint(a.box(0, 0, 20, 60, 10), a.down([(0, "3cc6ff"), (1, "22b2ff")], 0, 60))
    a.paint(a.box(0, 0, 20, 60, 10) * (1 - a.box(2, 3, 16, 60, 8, 2)) * 0.8, "9aeaff")
    a.save("ui-thumb", 9, 16, 9, 16)


def chips():
    """A pill in grey steps that the game colours: rim and words' ground. And the dark one in a title bar."""
    a = Art(70, 40)
    a.paint(a.box(0, 0, 70, 40, 20), "cfcfcf")
    a.paint(a.box(2.5, 2.5, 65, 35, 17.5), a.down([(0, "ffffff"), (1, "ececec")], 2, 38))
    a.save("ui-chip", 24, 19, 24, 19)
    for k, (edge, fill) in {"green": ("075f12", "127a16"), "dark": ("7d0d1e", "96142a"), "night": ("0c2a78", "153f97"), "purple": ("4c139a", "6324b8")}.items():
        a = Art(100, 66)
        a.paint(a.box(0, 0, 100, 66, 33), edge)
        a.paint(a.box(3.5, 4, 93, 59, 29.5, 2), fill)
        a.save("ui-pill-" + k, 42, 32, 42, 32)


def ribbon():
    W, H, k = 150, 66, Q
    im = Image.new("RGBA", (W * k, H * k))
    d = ImageDraw.Draw(im)
    def poly(pts, fill, grow=0):
        pts = [(x * k, y * k) for x, y in pts]
        d.polygon(pts, fill=fill)
        if grow:
            d.line(pts + [pts[0], pts[1]], fill=fill, width=int(grow * 2 * k), joint="curve")
    fold = [(6, 46), (30, 46), (30, 58), (10, 58)]
    body = [(6, 7), (142, 7), (132, 27), (142, 47), (6, 47)]
    poly(fold, "#7a0715", 3)
    poly(fold, "#a80d1e")
    poly(body, "#7a0715", 3)
    poly(body, "#f0202c")
    m = Image.new("L", im.size); ImageDraw.Draw(m).polygon([(x * k, y * k) for x, y in body], fill=255)
    for y0, y1, c in ((7, 11, "#ff7c78"), (38, 47, "#cc1222")):
        s = Image.new("L", im.size); ImageDraw.Draw(s).rectangle([0, y0 * k, W * k, y1 * k], fill=255)
        s = s.filter(ImageFilter.GaussianBlur(k * 0.6))
        im.paste(Image.new("RGBA", im.size, c), (0, 0), Image.composite(s, Image.new("L", im.size), m))
    im.convert("RGBa").resize((W * S, H * S), Image.BOX).convert("RGBA").save(OUT + "ui-ribbon.png")
    SLICES["ui-ribbon"] = (W, H, 40, 30, 28, 30)


def bubble():
    a = Art(90, 90)
    ring = a.box(2, 2, 86, 86, 43, 1)
    a.paint(ring * 0.34, "ffffff")
    a.paint(ring * (1 - a.box(6, 6, 78, 78, 39, 2)) * 0.8, "eafaff")
    a.save("ui-bubble", 0, 0, 0, 0)


def light():
    """White light that the game colours: a burst of rays and a four-pointed sparkle."""
    n = 512
    y, x = (np.mgrid[: n * 2, : n * 2] + 0.5) / 2 - n / 2
    d, t = np.hypot(x, y) / (n / 2), np.arctan2(y, x)
    a = np.zeros_like(d)
    rng = np.random.RandomState(4)
    for i in range(22):
        at = 2 * np.pi * (i + rng.uniform(-0.18, 0.18)) / 22
        wide = rng.uniform(0.045, 0.085)
        off = np.abs(np.angle(np.exp(1j * (t - at))))
        a = np.maximum(a, np.clip((wide - off) / 0.012 * np.maximum(d, 0.1), 0, 1) * rng.uniform(0.55, 1) * np.clip(1 - d / rng.uniform(0.8, 1), 0, 1) ** 0.8)
    a = np.maximum(a, np.clip(1 - d / 0.5, 0, 1) ** 1.6)
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).resize((n, n), Image.BOX)
    Image.merge("RGBA", [Image.new("L", (n, n), 255)] * 3 + [im]).save(OUT + "ui-rays.png")
    n = 96
    y, x = np.abs((np.mgrid[: n * 4, : n * 4] + 0.5) / 4 - n / 2) / (n / 2)
    a = np.clip((1 - np.sqrt(x) - np.sqrt(y)) * 9, 0, 1) + np.clip(0.5 - np.hypot(x, y), 0, 1) ** 2 * 0.9
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).resize((n, n), Image.BOX)
    Image.merge("RGBA", [Image.new("L", (n, n), 255)] * 3 + [im]).save(OUT + "ui-sparkle.png")


if __name__ == "__main__":
    light()
    os.makedirs(OUT, exist_ok=True)
    for k, p in BUTTON.items():
        button("ui-button-" + k, p)
    for k, p in TILE.items():
        tile("ui-tile-" + k, p)
    for k, p in HEAD.items():
        if k != "deep":
            window("ui-window-" + k, p)
    row(); cross(); bars(); chips(); ribbon(); bubble()
    with open(ROOT + "/game/src/client/Ui/Pieces.luau", "w") as f:
        f.write("--!strict\n-- GENERATED by tools/ui_pieces.py. Do not edit by hand.\n-- The blank pieces of the menus: size in page px, then how wide the corners are (left, top, right, bottom).\n-- Their pictures hold 2 px for each page px. Ui/Glossy draws them.\n\n")
        f.write("local Pieces: { [string]: { number } } = {\n" + "".join(f'\t["{n}"] = {{ {", ".join(map(str, v))} }},\n' for n, v in sorted(SLICES.items())) + "}\n\nreturn Pieces\n")
