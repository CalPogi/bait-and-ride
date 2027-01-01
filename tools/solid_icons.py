"""Fills fish pictures that were cut out badly: the purple of the body went see-through with the background.
Puts shaded body colour under every see-through part that lies inside the dark outline; gaps between the arms
(edged by the white sticker rim) stay open.   python3 tools/solid_icons.py   (rewrites assets/art/icons, run once)"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
ICONS = os.path.join(os.path.dirname(__file__), "../assets/art/icons/")
BODY = {  # light at the top, dark at the bottom
    "octopus": ("c3a6f7", "8a63d8"), "kraken": ("b79be8", "6b4bb0"), "abyssal-leviathan": ("6a45c8", "2e1670"),
    "goblin-shark": ("f3c6e0", "c58fc8"), "void-fish": ("6a35c9", "24104f"), "gulper-eel": ("7a58cf", "3b2285"),
    "moon-jelly": ("ffc4e0", "f08fc0"), "loosejaw": ("7a4a9c", "47235f"), "blobfish": ("fbc3d3", "e193ae"),
    "parrotfish": ("5fd0e0", "3b9bd0"), "snailfish": ("d3c0f5", "a78fe0"), "angler-king": ("5a3f9c", "2a1a5c"),
}
FORCE = {"gulper-eel": True, "angler-king": False}
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
if __name__ == "__main__":
    for name, (top, low) in BODY.items():
        im = np.asarray(Image.open(ICONS + name + ".png").convert("RGBA")).astype(float)
        c, a = im[..., :3], im[..., 3] / 255
        solid = a > .5
        inside = nd.binary_fill_holes(nd.binary_closing(a > .05, iterations=1))
        holes, n = nd.label(inside & ~solid)
        for k in range(1, n + 1):  # a gap between arms has the white rim all round it
            hole = holes == k
            edge = nd.binary_dilation(hole, iterations=4) & solid
            gap = edge.any() and np.median(c[edge].min(1)) > 205 and a[hole].mean() < .2
            if name in FORCE:  # what the rule gets wrong: True = all gaps are filled, False = clear ones stay open
                gap = not FORCE[name] and np.median(a[hole]) < .05 and hole.sum() > 300
            if hole.sum() > 30 and gap:
                inside &= ~hole
        deep = nd.distance_transform_edt(inside)
        h, w = a.shape
        t = np.linspace(0, 1, h)[:, None] * .75 + .25 * (1 - np.clip(deep / (.16 * w), 0, 1))
        under = rgb(top) * (1 - t[..., None]) + rgb(low) * t[..., None]
        mix = c * a[..., None] + under * (1 - a[..., None])
        # the soft outer edge keeps its own softness
        core = nd.binary_erosion(inside, iterations=2)
        out = np.where(core[..., None], mix, c)
        alpha = np.where(core, 1, a)
        Image.fromarray(np.dstack([out, alpha * 255]).round().clip(0, 255).astype("uint8")).save(ICONS + name + ".png")
