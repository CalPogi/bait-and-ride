"""Write the design board's before and after frames (section 7): python board.py OUT_DIR urls.json canvas.json

urls.json: picture name (such as hub-now, hub-new) -> its uploaded address. canvas.json: the board's own index, read
just before; it is changed in place, and only section 7 is touched. See Brain/Workflow/Updating the design board.md."""
import json
import pathlib
import sys

out, urls, index = pathlib.Path(sys.argv[1]), json.load(open(sys.argv[2])), pathlib.Path(sys.argv[3])
FRAMES = [
    ("hub", "The plaza", "the plaza with the waterfall, stalls, stairs and lighthouse"),
    ("tank", "Fish in the island tank", "seven of the fish models in the island tank"),
    ("shop", "Rod shop", "the rod shop on the plaza deck"),
    ("market", "Fish market", "the fish market stalls and the stairs"),
    ("island", "Your island", "a player's island with its tank, palms, rocks and bridge"),
    ("sea", "Out at sea", "kraken arms in a whirlpool in front of the crystals and snow peaks"),
]
W, H = 2400, 772
c = json.loads(index.read_text("utf-8"))
foot = max(b["y"] + b["h"] for k, b in c["boards"].items() if not k.startswith("World7"))
c["notes"]["tWorld7"] = {"kind": "title1", "text": "7 · World in the fish style (proposal)", "x": 0, "y": foot + 260, "w": 240, "maxW": 2 * W + 80}
if "noteOrder" in c and "tWorld7" not in c["noteOrder"]:
    c["noteOrder"].append("tWorld7")
for i, (key, title, alt) in enumerate(FRAMES):
    sides = "".join(
        f"""<div style="display: flex; flex-direction: column; gap: 16px">
<h2 style="margin: 0; font-size: 36px; line-height: 44px; font-weight: 600">{label}</h2>
<img src="{urls[f'{key}-{s}']}" alt="{label}: {alt}" style="display: block; width: 1152px; height: 648px; border-radius: 20px">
</div>
""" for s, label in (("now", "Now"), ("new", "New look")))
    page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}, now and new</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600&amp;display=swap">
<style>body{{margin:0}}</style>
</helmet>
<div style="width: {W}px; height: {H}px; box-sizing: border-box; padding: 32px; display: flex; gap: 32px; background: #cfe6f4; color: #173a47; font-family: Fredoka, sans-serif">
{sides}</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{W},"height":{H}}}}}'>
class Component extends DCLogic {{
renderVals() {{ return {{}}; }}
}}
</script>
</body>
</html>
"""
    name = f"World7{key.capitalize()}.dc.html"
    (out / name).write_text(page, "utf-8")
    c["boards"][name] = {"x": i % 2 * (W + 80), "y": foot + 520 + i // 2 * (H + 80), "w": W, "h": H, "title": f"7.{i + 1} · {title}"}
    if name not in c["order"]:
        c["order"].append(name)
index.write_text(json.dumps(c, indent=1, ensure_ascii=False), "utf-8")
print("section 7 starts at", foot + 260)
