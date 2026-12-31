"""Write the design board's section on bigger player islands: python board.py OUT_DIR urls.json canvas.json NUMBER

urls.json: name -> uploaded address, for island (pack.py's file), wood, nature, sea, one sheet per swimming fish, poster, over-<size>,
dock-now, dock-big, map-now and map-mix. canvas.json: the board's own index, read just before; only this section is touched."""
import json
import pathlib
import re
import sys

here = pathlib.Path(__file__).parent
out, urls, index, NO = pathlib.Path(sys.argv[1]), json.load(open(sys.argv[2])), pathlib.Path(sys.argv[3]), sys.argv[4]
page = re.search(r"^def page.*?^\"\"\"\n", (here.parent / "island/board.py").read_text("utf-8"), re.S | re.M)[0]
exec(page)
c = json.loads(index.read_text("utf-8"))
foot = max(b["y"] + b["h"] for k, b in c["boards"].items() if not k.startswith("BigIsland"))
top = c["notes"]["tBigIsland"]["y"] if "tBigIsland" in c["notes"] else foot + 260
c["notes"]["tBigIsland"] = {"kind": "title1", "text": f"{NO} · Bigger islands: option A or B (proposal)", "x": 0, "y": top, "w": 240, "maxW": 4880}
if "tBigIsland" not in c["noteOrder"]:
    c["noteOrder"].append("tBigIsland")
IDLE = "class Component extends DCLogic {\nrenderVals() { return {}; }\n}"
FONT = "background: #cfe6f4; color: #173a47; font-family: Fredoka, sans-serif"


def add(name, html, x, y, w, h, title, **more):
    (out / name).write_text(html, "utf-8")
    c["boards"][name] = {"x": x, "y": top + 260 + y, "w": w, "h": h, "title": title, **more}
    if name not in c["order"]:
        c["order"].append(name)


def pic(key, alt, w):
    return f'<img src="{urls[key]}" alt="{alt}" style="display: block; width: {w}px; height: {w * 9 // 16}px; border-radius: 20px">'


def shot(key, title, text, alt, w):
    return f"""<div style="width: {w}px; display: flex; flex-direction: column; gap: 14px">
<h2 style="margin: 0; font-size: 36px; line-height: 44px; font-weight: 600">{title}</h2>
{pic(key, alt, w)}
<p style="margin: 0; font-size: 26px; line-height: 36px; font-weight: 500">{text}</p>
</div>
"""


def row(shots, w, h):
    return f'<div style="width: {w}px; height: {h}px; box-sizing: border-box; padding: 32px; display: flex; gap: 32px; {FONT}">\n{"".join(shots)}</div>'


BUTTON = 'type="button" onClick="{{{{ {0}.go }}}}" aria-pressed="{{{{ {0}.on }}}}" style="font: 600 22px Fredoka, sans-serif; min-height: 52px; padding: 0 20px; white-space: nowrap; border: 0; border-radius: 26px; cursor: pointer; background: {{{{ {0}.back }}}}; color: {{{{ {0}.ink }}}}"'
files = {k: v for k, v in urls.items() if not k.startswith(("over-", "dock-", "map-")) and k != "poster"}
script = (here / "view.js").read_text("utf-8") + f"const FILES = {json.dumps(files)};\n" + (here / "logic.js").read_text("utf-8")
add("BigIslandView.dc.html", page("Watch the island grow", f"""<div style="position: relative; width: 1600px; height: 900px; overflow: hidden; {FONT}">
<img src="{urls['poster']}" alt="The first size of the growing island: aquarium on the left, plank path from the dock to the bridge, open sand" style="position: absolute; inset: 0; width: 1600px; height: 900px">
<canvas ref="{{{{ hold }}}}" onPointerDown="{{{{ down }}}}" onPointerMove="{{{{ drag }}}}" onPointerUp="{{{{ up }}}}" onPointerCancel="{{{{ up }}}}" aria-hidden="true" style="position: absolute; inset: 0; width: 1600px; height: 900px; opacity: 0; touch-action: none; cursor: grab"></canvas>
<div style="position: absolute; left: 40px; top: 32px; display: flex; gap: 12px">
<sc-for list="{{{{ spots }}}}" as="spot" hint-placeholder-count="3"><button {BUTTON.format('spot')}>{{{{ spot.label }}}}</button></sc-for>
</div>
<p style="position: absolute; right: 40px; top: 32px; margin: 0; padding: 11px 24px; border-radius: 26px; background: #ffffff; font-size: 20px; line-height: 30px; font-weight: 500; pointer-events: none">Drag to turn</p>
<div style="position: absolute; left: 40px; right: 40px; bottom: 32px; display: flex; gap: 12px; align-items: center">
<button {BUTTON.format('play')}>{{{{ play.label }}}}</button>
<sc-for list="{{{{ stages }}}}" as="stage" hint-placeholder-count="6"><button {BUTTON.format('stage')}>{{{{ stage.label }}}}</button></sc-for>
</div>
</div>""", script, 1600, 900), 0, 0, 1600, 900, f"{NO}.1 · Watch it grow (3D)", is_interactive=True)


def option(key, name, tag, lines, alt):
    items = "".join(f"<li>{t}</li>\n" for t in lines)
    chip = f'<span style="padding: 6px 18px; border-radius: 20px; background: #0f5f73; color: #ffffff; font-size: 24px; line-height: 32px; font-weight: 600">{tag}</span>' if tag else ""
    return f"""<div style="width: 1152px; display: flex; flex-direction: column; gap: 18px">
<div style="display: flex; gap: 20px; align-items: center; height: 48px"><h2 style="margin: 0; font-size: 40px; line-height: 48px; font-weight: 600">{name}</h2>{chip}</div>
{pic(key, alt, 1152)}
<ul style="margin: 0; padding-left: 32px; font-size: 28px; line-height: 42px; font-weight: 500">
{items}</ul>
</div>
"""


add("BigIslandOptions.dc.html", page("Two options", row([
    option("over-big", "A: big from the start", "", ["Everyone gets 2.2 times the sand they have now, from day one.", "One new thing on it: a fire pit with three benches.", "Simple, but the island never changes after that."], "Option A: one large island with a fire pit"),
    option("over-s4", "B: grows as you progress", "Recommended", ["Starts with 1.3 times the sand of now, and grows at rebirths 1, 3 and 5 to 2.2 times.", "Each step adds one thing: fire pit, hammock, string lights.", "Same rebirths that unlock the next aquarium. Everyone on the same step has the same island."], "Option B at its last size, with fire pit, hammock and string lights"),
], 2400, 976), IDLE, 2400, 976), 1680, 0, 2400, 976, f"{NO}.2 · The two options")
add("BigIslandSteps.dc.html", page("Option B, step by step", row([
    shot("over-now", "Now", "The island in the game today.", "The island in the game now", 780),
    shot("over-s1", "B: start", "1.3 times the sand.", "Option B, first size", 780),
    shot("over-s2", "B: rebirth 1", "1.6 times, with a fire pit. About day 5 for a regular player (estimate).", "Option B after one rebirth, with a fire pit", 780),
    shot("over-s3", "B: rebirth 3", "1.9 times, with a hammock. About day 16.", "Option B after three rebirths, with a hammock", 780),
    shot("over-s4", "B: rebirth 5", "2.2 times, with string lights. About day 37.", "Option B after five rebirths, with string lights", 780),
], 4092, 648), IDLE, 4092, 648), 0, 1080, 4092, 648, f"{NO}.3 · Option B, step by step")
add("BigIslandDock.dc.html", page("From your dock", row([
    shot("dock-now", "Now", "From the end of your dock.", "The island now, seen from its dock", 1152),
    shot("dock-big", "Biggest size", "The way to the bridge stays clear, and the aquarium keeps its size.", "The largest island, seen from its dock", 1152),
], 2400, 846), IDLE, 2400, 846), 0, 1850, 2400, 846, f"{NO}.4 · From your dock")
add("BigIslandMap.dc.html", page("All eight from above", row([
    shot("map-now", "Now", "All eight islands today.", "All eight islands now, from above", 1152),
    shot("map-mix", "Option B, players on different steps", "Even at the biggest size there is open water between neighbours.", "Eight islands at mixed sizes, from above", 1152),
], 2400, 846), IDLE, 2400, 846), 2480, 1850, 2400, 846, f"{NO}.5 · All eight from above")
index.write_text(json.dumps(c, indent=1, ensure_ascii=False), "utf-8")
print("section starts at", top)
