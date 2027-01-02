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


def ends(d, stops):
    """A colour by how deep a px lies under an edge: {depth in page px: hex}"""
    k = sorted(stops)
    return np.stack([np.interp(d, k, [rgb(stops[i])[j] for i in k]) for j in range(3)], -1)


def slab(a, x, y, w, h, r, o, ink, top, low, glint=None):
    """An outlined body. Its colours run from top to bottom as read off the approved screens: `top` by the depth
    under the upper edge, `low` by the height over the lower one (the outline counts), a fade between them.
    Edges are followed round the corners, so rim and lip get thin there as they do on the screens."""
    a.paint(a.box(x, y, w, h, r), ink)
    rt, rl = r if isinstance(r, tuple) else (r, r)
    dx = np.minimum(a.x - x, x + w - a.x)
    def bend(q):
        k = np.clip(q - dx, 0, q - 0.01)
        return q - np.sqrt(q * q - k * k)
    up, down = a.y - y - bend(rt), y + h - a.y - bend(rl)
    t0, l0 = max(top), max(low)
    c = ends(up, top)
    mid = np.clip((up - t0) / np.maximum(up + down - t0 - l0, 1), 0, 1)[..., None]
    c = np.where((up > t0)[..., None], rgb(top[t0]) * (1 - mid) + rgb(low[l0]) * mid, c)
    c = np.where((down < l0)[..., None], ends(down, low), c)
    body = a.box(x + o, y + o, w - 2 * o, h - 2 * o, (rt - o, rl - o), 1)
    a.paint(body, c)
    if o >= 2:  # the light and the shade run on down the sides
        side = body * np.clip(1 - (dx - o) / (o * 1.1), 0, 1) * (np.minimum(up, down) > r[0] * 0.3 if isinstance(r, tuple) else 1)
        t = np.clip((a.y - y) / h, 0, 1)
        light, dark = rgb(sorted(top.items())[min(3, len(top) - 1)][1]), rgb(sorted(low.items())[len(low) // 2][1])
        a.paint(side * np.clip(0.55 - t, 0, 1) * 1.1, light)
        a.paint(side * np.clip(t - 0.45, 0, 1) * 1.1, dark)
    if glint:
        gx, gy, long, thick, colour, much = glint
        a.paint(body * a.pill(x + gx, y + gy, long, thick, -35, 2) * much, colour)


# outline; colours under the top edge; colours over the bottom edge
GREEN = ("033d14", {5: "3a9a33", 7: "67cf5a", 9: "79f16c", 11: "68f258", 13: "4de43e", 16: "39da2d", 24: "33d92c", 40: "2bd230"},
         {4: "044516", 5.5: "0c6a20", 7: "147428", 9: "08801a", 11: "088f1b", 12.5: "16a82d", 14: "1fbc38", 20: "1ac229"})
RED = ("3d0414", {4.5: "95333e", 6: "f67e82", 8: "f87f6c", 10: "ff6c5c", 12: "fd4a46", 27: "ff4140"},
       {3.5: "640f0a", 6: "9e1b23", 10: "ae1426", 12: "ca1f28", 14: "e02a35", 20: "f32633"})
YELLOW = ("51320a", {4: "9a7420", 6: "ffdb5a", 9: "ffd838", 13: "fbce28", 30: "fac020"},
          {4: "8a4010", 6: "c35c10", 8: "dd6c0c", 10: "ea8408", 13: "f99a14", 18: "fbab16"})
ORANGE = ("3a200c", {5: "7f5d27", 7: "c6a349", 9: "edc95d", 11: "fdd153", 16: "fdc43c", 20: "fdbe25", 24: "feb616", 40: "feab12"},
          {4: "5b2505", 5.5: "8a3c0d", 7: "b85711", 10: "c96408", 13: "d36d01", 14.5: "e37e07", 17: "f6950f", 22: "fc9e11"})
PURPLE = ("2d134d", {4: "8038a1", 6: "d866fe", 8: "ce50f9", 14: "bd43ea", 24: "b347f6"},
          {4: "501490", 6: "6713a7", 9: "7519b4", 11: "8a2ad0", 14: "a13af0", 20: "ab3ff6"})
GREY = ("182240", {4: "48465a", 5: "a69fad", 6.5: "c5c5ca", 10: "b9bbbf", 13: "a49ba7", 15: "95929d", 40: "8c8994"},
        {3: "3f3455", 4.5: "574563", 8: "5d616c", 10: "6d747d", 12: "7e818c", 24: "7d808d"})
BLUE = ("02235c", {4.5: "2d78b8", 6: "66c8ff", 8: "6cd0ff", 11: "4cb6ff", 16: "2b9eff", 30: "2497ff"},
        {4: "04307c", 6: "0c49ac", 10: "0a53c4", 12: "1268e0", 14.5: "1a7df2", 22: "1a86fa"})
PINK = ("4a1040", {4.5: "a85a90", 6: "ffc2e0", 8: "ffb6da", 11: "ff9fcc", 16: "ff8cc0", 30: "fd82ba"},
        {4: "7a1c5c", 6: "a82c78", 10: "c43680", 12: "de4a92", 14.5: "f05a9e", 22: "f766a6"})
TEAL = ("043c40", {4.5: "2f8f8a", 6: "8af4e6", 8: "7beee0", 11: "55e2d2", 16: "34d6c8", 30: "2acfc2"},
        {4: "045a58", 6: "067672", 10: "06827e", 12: "0d9a92", 14.5: "14b0a5", 22: "17bbaf"})
BUTTON = {"green": GREEN, "red": RED, "yellow": YELLOW, "orange": ORANGE, "blue": BLUE, "grey": GREY, "purple": PURPLE, "pink": PINK, "teal": TEAL}
CLOSE = ("400f05", {5: "83342c", 7: "dd7d71", 9: "f6967b", 11: "ffb089", 14: "ffa682", 16: "f48063", 19: "e84d3d", 24: "f3453c", 40: "fa4436"},
         {3: "4a0a08", 5: "810912", 6: "a0101c", 8: "c4181d", 10: "e12225", 12: "f52a30", 20: "fb2b33"})


def button(name, p, W=116, H=108, R=34.5, edge=5):
    """name: small corners; big-…: nearly a pill, as under a catch."""
    a = Art(W, H)
    slab(a, 0, 0, W, H, R, edge, *p, (23 + R * 0.12, 20, 13, 8, "ffffff", 0.6))
    a.save(name, int(R) + 14, max(42, int(R) + 1), int(R) + 8, max(36, int(R) + 1))


TILE = {
    "blue": ("0254ba", {4: "046ec4", 5: "1c9fee", 7: "35d1ff", 10: "23ccfe", 12: "14b6f8", 14: "12a8f8", 18: "1aa0fe"},
             {3: "0143c1", 5: "044fd1", 7: "025de0", 9: "0067ea", 11: "0773f2", 13: "107df8", 18: "1a86fb"}),
    "day": ("0c62b2", {4: "2f8fd0", 6: "60c6f9", 8: "6ad0ff", 11: "55bcfd", 14: "42a6f6", 20: "3ea1fc"},
            {3: "085dc2", 5: "1368cf", 7: "1b71d6", 9: "247de0", 12: "358ff1", 17: "409efc"}),
    "yellow": ("b0690f", {4: "c8963a", 5.5: "f5d779", 7: "faf484", 11: "fef06a", 13: "fbe23a", 16: "f8d424", 22: "fdcb1a"},
               {3: "c4640f", 4.5: "e07510", 6: "f48b06", 8: "f59b05", 10: "fcb410", 13: "ffbe16", 20: "fcc010"}),
    "orange": ("8a3a14", {3: "c07a30", 4.5: "ffc561", 7: "ffb950", 9: "f9a035", 11: "f28f20", 14: "fd8b18"},
               {3: "a8420f", 4.5: "c8500c", 6: "d9580f", 8: "e8650f", 11: "f5750f", 20: "fb7d14"}),
    "green": ("12603a", {3: "5f9365", 4.5: "d3fdab", 6: "d0ff9c", 8: "a1ec71", 10: "5dd04a", 12: "47ca3a", 24: "4bd03c"},
              {3: "06744f", 5: "138e50", 7: "0b9a4b", 9: "1ab854", 11: "2cc856", 14: "3bc74f", 20: "44cc46"}),
    "purple": ("3f1498", {4: "7c19c5", 5.5: "a840e6", 7: "c35cfe", 9: "c058fd", 12: "ae45f4", 16: "a746fa"},
               {3: "4d11aa", 5: "621ebf", 7: "6c22c9", 9: "7e1fd6", 12: "8d30e4", 18: "953bec"}),
    "violet": ("200b58", {4: "4a2a9a", 6: "8a5ae8", 8: "8a5cea", 11: "7444da", 16: "6a35d2"}, {3: "2a0c70", 5: "34128c", 8: "3c169a", 11: "4a1cae", 18: "5424bc"}),
    "pink": ("5e3a78", {4: "c49ac1", 5.5: "fde0ef", 8: "fed1ed", 11: "fabfe2", 14: "f8b2dc", 22: "fdabd8"},
             {3: "8a3484", 5: "b0468f", 7: "d056a0", 9: "e562aa", 12: "f56eae", 20: "f878b0"}),
    "rose": ("4c1232", {3: "8b415d", 4.5: "f0b4c4", 6: "f398a7", 8: "fc97a4", 10: "ff8290", 12: "fd6075", 24: "ff5a72"},
             {3: "7a1040", 5: "b4174b", 7: "cf1149", 9: "e52457", 11: "f13563", 14: "f9426a"}),
    "storm": ("02124a", {5: "5452a0", 7: "6a66b4", 9: "5a56a8", 13: "4a48a0", 20: "4442a2"}, {3: "112469", 5: "2d398b", 7: "3e439e", 9: "4a42a2", 12: "453e9c", 18: "3b3c94"}),
    "teal": ("0a5f6a", {4: "3aa8a8", 6: "90f4e8", 8: "80eee0", 11: "52dccf", 16: "34d0c5"}, {3: "08757a", 5: "0b8a8c", 8: "0e9a9a", 11: "15aca8", 18: "18b8b2"}),
    "leaf": ("145a2c", {4: "54ae58", 6: "a4f591", 8: "adf48e", 11: "84e070", 16: "5ed050"}, {3: "1c7a34", 5: "299a3f", 7: "34a437", 9: "46b840", 12: "52c448", 20: "56cc4c"}),
    "red": ("6a1414", {3: "a8402c", 4.5: "fc7a5c", 6: "fb6450", 8: "f04436", 10: "ee2c2a", 14: "f7262a"}, {3: "8a0c18", 5: "a81020", 7: "b81222", 9: "cc1726", 12: "e01c2a", 20: "ee2230"}),
    "deep": ("0a3182", {4: "2c62b4", 6: "66b4ff", 8: "5caaff", 11: "3c90f8", 16: "2a80f0"}, {3: "0a3c9c", 5: "0c47b0", 8: "0f50c0", 11: "155cd2", 18: "1a68de"}),
    "night": ("012064", {4: "0f3478", 6: "1d488e", 8: "1a4b92", 11: "0f488f", 18: "0e4a90"}, {3: "05226a", 5: "05296e", 8: "022e78", 11: "0a377e", 14: "0b3f86", 20: "0c448c"}),
    "sky": ("2c86cf", {4: "7cc4f0", 6: "d8f8ff", 8: "cdf6ff", 11: "a6e6ff", 16: "90deff"}, {3: "3094da", 5: "3aa5ee", 8: "4cb4f6", 11: "60c4fb", 18: "70cdfd"}),
    "grey": ("4c5664", {4: "98a2ae", 6: "dfe5ec", 8: "d6dde5", 11: "bac4ce", 16: "adb7c3"}, {3: "5c6672", 5: "69747f", 8: "76818c", 11: "858f9b", 18: "929da9"}),
}


def tile(name, p):
    W, H, R = 108, 108, 33
    a = Art(W, H)
    slab(a, 0, 0, W, H, R, 4, *p)
    a.save(name, 40, 36, 40, 34)


def rows():
    for name, top, mid, low in (("ui-row", "94e9fd", "5ac5fd", "51bafe"), ("ui-row-deep", "84e8ff", "42b4fc", "38a5f7")):
        W, H, R = 120, 114, 36
        a = Art(W, H)
        slab(a, 0, 0, W, H, R, 2.6, "0f80d2", {2: "45a7e9", 3.5: "7ad5ff", 5.5: top, 8: "74dcf8", 11: "58c8fb", 15: mid, 30: mid}, {2.5: "1388d1", 4: "2292e2", 6: low, 12: low})
        a.save(name, 44, 40, 44, 40)


# the title bar. Depths count from the window's top edge; the step in the middle is at 64
HEAD = {
    "green": {6: "37623f", 7.5: "83ba84", 9: "acf0a6", 11: "9af788", 13: "8efd75", 15: "72ea64", 20: "60e85a", 62: "58e352", 67: "35d149", 104: "2aca4c"},
    "red": {6: "a25c61", 8: "e1898c", 10: "fb8c86", 12: "f67166", 15: "ed5650", 18: "fe474c", 55: "fb3a43", 59: "f32634", 104: "dc1b34"},
    "blue": {7: "003d6c", 9: "2179a8", 11: "45cefc", 15: "43cbff", 18: "28acf2", 22: "1f9afd", 62: "2191ff", 66: "1280fd", 104: "116ef0"},
    "steel": {6: "3c4876", 8: "8794c6", 9.5: "a1b2e6", 11: "96b0eb", 15: "86a5e1", 18: "6886c2", 64: "5f7dbc", 68: "5173b2", 104: "486cad"},
    "purple": {5: "693a84", 7: "be81d9", 9: "de94fa", 12: "df87fc", 15: "c96bf1", 20: "c255f8", 64: "b64df4", 84: "ac4bf4", 104: "923ae2"},
    "pink": {5: "87378c", 6.5: "d870d2", 8: "f27ff3", 11: "fe6df9", 13: "fb5cf0", 15: "ed4de9", 50: "e14be8", 70: "ce43e4", 104: "bb3ce0"},
    "orange": {5: "8a4a14", 7: "e0a050", 9: "ffd08a", 12: "ffbe62", 15: "fb9a34", 20: "ff9426", 62: "fd8c20", 67: "f5760f", 104: "ec6a0c"},
    "teal": {5: "0c5a58", 7: "50b0a8", 9: "a0faec", 12: "84f2e2", 15: "3cd6c8", 20: "34d8c8", 62: "2ed0c0", 67: "16b2a8", 104: "12a49c"},
    "yellow": {5: "8a5a10", 7: "e0b848", 9: "fff49a", 12: "ffee70", 15: "fdd83c", 20: "ffd438", 62: "ffcc2c", 67: "ffb416", 104: "fca810"},
}


def window(name, p):
    """The whole window in its title bar's colour. The body (ui-body) lies on it."""
    W, H, R, o = 190, 220, 66, 6
    a = Art(W, H)
    slab(a, 0, 0, W, H, (R, 56), o, "04131f", p, {o: p[104], 60: p[104]}, (37, 30, 13, 7, "ffffff", 0.3))
    a.save(name, 84, 112, 84, 60)


def body():
    """The light blue sheet under the title bar: 8 px of shadow above it, then a thin dark line round its top."""
    W, H, R, up = 170, 180, 52, 8
    a = Art(W, H)
    a.paint(a.box(0, up - 4, W, H, R, 7) * 0.45, "003a5e")
    a.paint(a.box(0, up - 3, W, H - up + 3, (R, 50)), "04566e")
    slab(a, 0, up, W, H - up, (R, 50), 0, "65ddff", {0: "3a9cc4", 1: "71cff4", 2.5: "7ae0ff", 5: "6ce2f8", 9: "65ddff"},
         {0: "1a6a98", 1: "2b84b6", 2.5: "36a0df", 4: "2db1f8", 6: "27bdf4", 7.5: "3accfb", 9.5: "5cdcff", 14: "65ddff"})
    a.save("ui-body", 64, 72, 64, 62)


def cross():
    a = Art(70, 70)
    for c, t in (("5a0a16", 27), ("ffffff", 18)):
        m = np.maximum(a.pill(35, 35, 41, t, 45, 0.17), a.pill(35, 35, 41, t, -45, 0.17))
        a.paint(m, a.down([(0, "ffffff"), (0.72, "ffffff"), (1, "e4d3d6")], 9, 61) if t < 20 else c)
    a.save("ui-x", 0, 0, 0, 0)


def bars():
    for name, ink, c in (("ui-bar", "281a12", ("3e231a", "4b2b22", "552f26", "4b2b22")), ("ui-slide", "022a66", ("0d3f7a", "124f9e", "1456b4", "114ea0"))):
        a = Art(80, 56)
        slab(a, 0, 0, 80, 56, 28, 4.5, ink, {4.5: c[0], 8: c[1], 12: c[2]}, {4.5: c[3], 9: c[2]})
        a.save(name, 32, 27, 32, 27)
    for name, ink, top, low, glint in (
        ("ui-bar-fill", "3b2608", {4.5: "8a7020", 6: "f2dd44", 8: "fbe337", 12: "ffd628", 16: "fec50d", 30: "ffc30d"}, {3.5: "833c09", 5: "bc6012", 7: "df7614", 10: "ec8204", 13: "f69d17", 20: "fdac0a"}, "fffbd8"),
        ("ui-slide-fill", "022a66", {4.5: "297aa0", 6: "50b5d6", 7.5: "5dd0f3", 11: "48d0ff", 14: "2db6f5", 18: "25aefc", 25: "22a2fd", 27: "1693f6"}, {3.5: "094398", 5: "0f5bbe", 8: "0667d7", 11: "0f75e6", 15: "0c84fd", 24: "0c86ff"}, "e8fbff"),
    ):
        a = Art(80, 56)
        slab(a, 0, 0, 80, 56, 28, 4.5, ink, top, low, (19, 15, 8, 4.5, glint, 0.75))
        a.save(name, 32, 27, 32, 27)
    a = Art(78, 78)
    slab(a, 0, 0, 78, 78, 39, 5, "0a1a48", {5: "ffffff", 45: "f8f9fc"}, {5: "bbbadc", 14: "c2c5e0", 17: "d8ddee", 21: "eff3fd", 28: "f6f8fb"})
    a.save("ui-knob", 0, 0, 0, 0)
    a = Art(38, 90)
    a.paint(a.box(0, 0, 38, 90, 19), "005bb0")
    a.paint(a.box(3, 3, 32, 84, 16, 3), "026ddb")
    a.save("ui-scroll", 18, 22, 18, 22)
    a = Art(24, 64)
    a.paint(a.box(0, 0, 24, 64, 12), "1d84ce")
    a.paint(a.box(1.5, 1.5, 21, 61, 10.5, 2), "77e9ff")
    a.paint(a.box(4, 3.5, 17.5, 58.5, 8.5, 4), "60d8fb")
    a.save("ui-thumb", 11, 16, 11, 16)


def chips():
    """A pill in grey steps that the game colours: rim and words' ground. And the dark one in a title bar."""
    a = Art(70, 40)
    a.paint(a.box(0, 0, 70, 40, 20), "cfcfcf")
    a.paint(a.box(2.5, 2.5, 65, 35, 17.5), a.down([(0, "ffffff"), (1, "ececec")], 2, 38))
    a.save("ui-chip", 24, 19, 24, 19)
    for k, (edge, fill) in {"green": ("08690b", "147a16"), "dark": ("8c0f1e", "a01523"), "night": ("0c2a78", "153f97"), "purple": ("4c139a", "6324b8")}.items():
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
        if k in ("green", "orange", "yellow", "purple", "blue", "red"):
            button("ui-big-" + k, p, 148, 124, 58)
    button("ui-close", CLOSE, 102, 100, 23, 5)
    for k, p in TILE.items():
        tile("ui-tile-" + k, p)
    for k, p in HEAD.items():
        window("ui-window-" + k, p)
    body(); rows(); cross(); bars(); chips(); ribbon(); bubble()
    with open(ROOT + "/game/src/client/Ui/Pieces.luau", "w") as f:
        f.write("--!strict\n-- GENERATED by tools/ui_pieces.py. Do not edit by hand.\n-- The blank pieces of the menus: size in page px, then how wide the corners are (left, top, right, bottom).\n-- Their pictures hold 2 px for each page px. Ui/Glossy draws them.\n\n")
        f.write("local Pieces: { [string]: { number } } = {\n" + "".join(f'\t["{n}"] = {{ {", ".join(map(str, v))} }},\n' for n, v in sorted(SLICES.items())) + "}\n\nreturn Pieces\n")
