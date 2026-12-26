"""Write the three design board artboards: python make.py OUT_DIR urls.json  (urls.json: file name -> uploaded address)"""
import json
import os
import sys

here = os.path.dirname(os.path.abspath(__file__))
out, urls = sys.argv[1], json.load(open(sys.argv[2]))
os.makedirs(out, exist_ok=True)
engine = open(f"{here}/engine.js").read()
logic = open(f"{here}/logic.js").read()
FONT = '<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fredoka:wght@500;600&amp;display=swap">'


def page(title, body, script, w=1600, h=900):
    pre = json.dumps({"$preview": {"width": w, "height": h}})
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
{FONT}
<style>body{{margin:0}}</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{pre}'>
{script}
</script>
</body>
</html>
"""


def live(draw, yaw, pitch, clamp, low):
    s = logic
    for k, v in {"__DATA__": urls["fish-board.json"], "__DRAW__": draw, "__YAW__": yaw, "__PITCH__": pitch, "__CLAMP__": clamp, "__LOW__": low}.items():
        s = s.replace(k, v)
    return engine + s


BTN = "font: 600 24px Fredoka, sans-serif; min-height: 56px; padding: 0 26px; border: 0; border-radius: 28px; cursor: pointer"
ROOT = "position: relative; width: 1600px; height: 900px; overflow: hidden; background: #cfe6f4; color: #173a47; font-family: Fredoka, sans-serif"
LAYER = "position: absolute; inset: 0; width: 1600px; height: 900px"


def stage(poster, alt):
    return f"""<img src="{urls[poster]}" alt="{alt}" style="{LAYER}">
<canvas ref="{{{{ hold }}}}" onPointerDown="{{{{ down }}}}" onPointerMove="{{{{ drag }}}}" onPointerUp="{{{{ up }}}}" onPointerCancel="{{{{ up }}}}" aria-hidden="true" style="{LAYER}; background: #cfe6f4; opacity: 0; touch-action: none; cursor: grab"></canvas>"""


tank = f"""<div style="{ROOT}">
{stage("poster-tank.webp", "The six fish swimming in the island tank")}
<p style="position: absolute; left: 40px; bottom: 32px; margin: 0; padding: 12px 24px; border-radius: 999px; background: #ffffff; font-size: 24px; font-weight: 500; pointer-events: none">Drag to look around</p>
</div>"""
close = f"""<div style="{ROOT}">
{stage("poster-close.webp", "The Phoenix Fish trailing fire in deep water")}
<div style="position: absolute; left: 40px; right: 40px; bottom: 32px; display: flex; gap: 14px; align-items: center">
<sc-for list="{{{{ tabs }}}}" as="tab" hint-placeholder-count="6">
<button type="button" onClick="{{{{ tab.pick }}}}" aria-pressed="{{{{ tab.pressed }}}}" style="{BTN}; background: {{{{ tab.look.background }}}}; color: {{{{ tab.look.color }}}}">{{{{ tab.label }}}}</button>
</sc-for>
<button type="button" onClick="{{{{ slow }}}}" aria-pressed="{{{{ slowOn }}}}" style="{BTN}; margin-left: auto; background: {{{{ slowLook.background }}}}; color: {{{{ slowLook.color }}}}">Slow motion</button>
</div>
<p style="position: absolute; left: 40px; top: 32px; margin: 0; font-size: 26px; font-weight: 500; color: {{{{ hint }}}}; pointer-events: none">Pick a fish, then drag to turn it</p>
</div>"""

NAMES = {"clownfish": "Clownfish", "bluefin-tuna": "Bluefin Tuna", "hammerhead": "Hammerhead", "moray-eel": "Moray Eel", "octopus": "Octopus", "phoenix-fish": "Phoenix Fish"}
cards = ""
for n, label in NAMES.items():
    small = "".join(f'<img src="{urls[f"{n}-{v}.webp"]}" alt="{label} from the {w}" style="width: 150px; height: 120px">' for v, w in (("side", "side"), ("face", "front"), ("back", "back")))
    cards += f"""<div style="box-sizing: border-box; padding: 20px 24px; border-radius: 28px; background: #e4f2fa; display: flex; flex-direction: column; gap: 6px">
<h2 style="margin: 0; font-size: 32px; font-weight: 600; line-height: 40px">{label}</h2>
<div style="display: flex; align-items: center; gap: 12px">
<img src="{urls[f"{n}-icon.webp"]}" alt="{label} icon" style="width: 150px; height: 150px; object-fit: contain">
<img src="{urls[f"{n}-front.webp"]}" alt="{label} 3D model" style="width: 300px; height: 240px">
</div>
<div style="display: flex; gap: 6px">{small}</div>
</div>
"""
sheet = f"""<div style="width: 1600px; height: 1000px; box-sizing: border-box; padding: 40px; background: #cfe6f4; color: #173a47; font-family: Fredoka, sans-serif; display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 24px">
{cards}</div>"""

open(f"{out}/FishModels.dc.html", "w").write(page("Six test fish beside their icons", sheet, "class Component extends DCLogic {\nrenderVals() { return {}; }\n}", 1600, 1000))
open(f"{out}/FishTank.dc.html", "w").write(page("Swimming in the island tank", tank, live("drawTank(this.v, this.t, this.yaw, this.pitch);", ".28", ".16", "Math.max(-1.1, Math.min(1.1, a - (e.clientX - x) * .005))", "-.05")))
open(f"{out}/FishClose.dc.html", "w").write(page("Each fish up close", close, live("drawClose(this.v, this.state.fish, this.t, this.yaw, this.pitch);", ".6", ".18", "a - (e.clientX - x) * .008", "-.8")))
