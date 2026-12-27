"""Write the design board's section 8, the home island: python board.py OUT_DIR urls.json canvas.json

urls.json: name -> uploaded address, for island (pack.py's file), wood, nature, sea, one sheet per swimming fish, poster, and
dock/over/bridge/top each with -now and -new. canvas.json: the board's own index, read just before; only section 8 is touched."""
import json
import pathlib
import sys

here = pathlib.Path(__file__).parent
out, urls, index = pathlib.Path(sys.argv[1]), json.load(open(sys.argv[2])), pathlib.Path(sys.argv[3])
W, H = 2400, 772
PAIRS = [
    ("dock", "From your dock", "the island from the end of its dock at a player's height"),
    ("over", "The whole island", "the island from above the sea"),
    ("bridge", "Coming off the bridge", "the island from its bridge at a player's height"),
    ("top", "The layout from above", "the island straight from above"),
]
LABELS = [("Bridge", 735, 18), ("Aquarium on a hill", 30, 130), ("Viewing deck", 405, 298), ("Plank path", 742, 236), ("Open sand", 335, 470), ("Your dock", 635, 586)]


def page(title, body, script, w, h):
    return f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600&amp;display=swap">
<style>body{{margin:0}}</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
{script}
</script>
</body>
</html>
"""


c = json.loads(index.read_text("utf-8"))
foot = max(b["y"] + b["h"] for k, b in c["boards"].items() if not k.startswith("Island8"))
top = c["notes"]["tIsland8"]["y"] if "tIsland8" in c["notes"] else foot + 260
c["notes"]["tIsland8"] = {"kind": "title1", "text": "8 · Your island, new layout (proposal)", "x": 0, "y": top, "w": 240, "maxW": 2 * W + 80}
if "tIsland8" not in c["noteOrder"]:
    c["noteOrder"].append("tIsland8")


def add(name, html, x, y, w, h, title, **more):
    (out / name).write_text(html, "utf-8")
    c["boards"][name] = {"x": x, "y": y, "w": w, "h": h, "title": title, **more}
    if name not in c["order"]:
        c["order"].append(name)


files = {k: v for k, v in urls.items() if not k.endswith(("-now", "-new")) and k != "poster"}
script = (here / "view.js").read_text("utf-8") + f"const FILES = {json.dumps(files)};\n" + (here / "logic.js").read_text("utf-8")
add("Island8View.dc.html", page("Your island in 3D", f"""<div style="position: relative; width: 1600px; height: 900px; overflow: hidden; background: #cfe6f4; color: #173a47; font-family: Fredoka, sans-serif">
<img src="{urls['poster']}" alt="The new island: the aquarium stands on a rocky hill with steps, a plank path runs from the bridge to the dock" style="position: absolute; inset: 0; width: 1600px; height: 900px">
<canvas ref="{{{{ hold }}}}" onPointerDown="{{{{ down }}}}" onPointerMove="{{{{ drag }}}}" onPointerUp="{{{{ up }}}}" onPointerCancel="{{{{ up }}}}" aria-hidden="true" style="position: absolute; inset: 0; width: 1600px; height: 900px; opacity: 0; touch-action: none; cursor: grab"></canvas>
<div style="position: absolute; left: 40px; right: 40px; bottom: 32px; display: flex; gap: 14px; align-items: center">
<sc-for list="{{{{ spots }}}}" as="spot" hint-placeholder-count="5">
<button type="button" onClick="{{{{ spot.go }}}}" aria-pressed="{{{{ spot.on }}}}" style="font: 600 24px Fredoka, sans-serif; min-height: 52px; padding: 0 22px; white-space: nowrap; border: 0; border-radius: 26px; cursor: pointer; background: {{{{ spot.back }}}}; color: {{{{ spot.ink }}}}">{{{{ spot.label }}}}</button>
</sc-for>
<p style="margin: 0 0 0 auto; padding: 11px 24px; border-radius: 26px; background: #ffffff; font-size: 20px; line-height: 30px; font-weight: 500; white-space: nowrap; pointer-events: none">Drag to turn</p>
</div>
</div>""", script, 1600, 900), 0, top + 260, 1600, 900, "8.1 · Your island in 3D", is_interactive=True)

for i, (key, title, alt) in enumerate(PAIRS):
    sides = ""
    for s, label in (("now", "Now"), ("new", "New")):
        tags = "".join(f'<p style="position: absolute; left: {x}px; top: {y}px; margin: 0; padding: 6px 16px; border-radius: 20px; background: #ffffff; font-size: 22px; line-height: 28px; font-weight: 600; white-space: nowrap">{t}</p>\n' for t, x, y in LABELS) if (key, s) == ("top", "new") else ""
        sides += f"""<div style="display: flex; flex-direction: column; gap: 16px">
<h2 style="margin: 0; font-size: 36px; line-height: 44px; font-weight: 600">{label}</h2>
<div style="position: relative; width: 1152px; height: 648px">
<img src="{urls[f'{key}-{s}']}" alt="{label}: {alt}" style="display: block; width: 1152px; height: 648px; border-radius: 20px">
{tags}</div>
</div>
"""
    body = f'<div style="width: {W}px; height: {H}px; box-sizing: border-box; padding: 32px; display: flex; gap: 32px; background: #cfe6f4; color: #173a47; font-family: Fredoka, sans-serif">\n{sides}</div>'
    x, y = [(1680, 0), (0, 1020), (W + 80, 1020), (0, 1020 + H + 120)][i]
    add(f"Island8{key.capitalize()}.dc.html", page(f"{title}, now and new", body, "class Component extends DCLogic {\nrenderVals() { return {}; }\n}", W, H), x, top + 260 + y, W, H, f"8.{i + 2} · {title}")
index.write_text(json.dumps(c, indent=1, ensure_ascii=False), "utf-8")
print("section 8 starts at", top)
