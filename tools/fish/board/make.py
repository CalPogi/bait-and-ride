"""Write the three design board artboards: python make.py OUT_DIR urls.json fish-core.json  (urls.json: file name -> uploaded address)"""
import json
import os
import sys

here = os.path.dirname(os.path.abspath(__file__))
out, urls = sys.argv[1], json.load(open(sys.argv[2]))
os.makedirs(out, exist_ok=True)
engine = open(f"{here}/engine.js").read()
logic = open(f"{here}/logic.js").read()
looks = json.dumps(json.load(open(f"{here}/looks.json")), separators=(",", ":"))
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


def live(tank, draw, yaw, pitch, clamp, low):
    s = logic
    files = json.dumps({k: v for k, v in urls.items() if k.startswith("fish-")})
    for k, v in {"__FILES__": files, "__TANK__": tank, "__LOOKS__": looks, "__DRAW__": draw, "__YAW__": yaw, "__PITCH__": pitch, "__CLAMP__": clamp, "__LOW__": low}.items():
        s = s.replace(k, v)
    return engine + s


BTN = "font: 600 24px Fredoka, sans-serif; min-height: 52px; padding: 0 22px; white-space: nowrap; border: 0; border-radius: 26px; cursor: pointer"
ROOT = "position: relative; width: 1600px; height: 900px; overflow: hidden; background: #cfe6f4; color: #173a47; font-family: Fredoka, sans-serif"
LAYER = "position: absolute; inset: 0; width: 1600px; height: 900px"


def stage(poster, alt):
    return f"""<img src="{urls[poster]}" alt="{alt}" style="{LAYER}">
<canvas ref="{{{{ hold }}}}" onPointerDown="{{{{ down }}}}" onPointerMove="{{{{ drag }}}}" onPointerUp="{{{{ up }}}}" onPointerCancel="{{{{ up }}}}" aria-hidden="true" style="{LAYER}; background: #cfe6f4; opacity: 0; touch-action: none; cursor: grab"></canvas>"""


PRESS = 'type="button" onClick="{{{{ {0} }}}}"'
tank = f"""<div style="{ROOT}">
{stage("poster-tank.webp", "Six of the fish swimming in the island tank")}
<div style="position: absolute; left: 40px; right: 40px; bottom: 32px; display: flex; gap: 14px; align-items: center">
<button {PRESS.format("back")} style="{BTN}; background: #ffffff; color: #173a47">Back</button>
<button {PRESS.format("next")} style="{BTN}; background: #0f5f73; color: #ffffff">Next fish</button>
<p style="margin: 0; padding: 11px 24px; border-radius: 26px; background: #ffffff; font-size: 20px; line-height: 30px; font-weight: 500; white-space: nowrap; pointer-events: none">{{{{ count }}}}: {{{{ who }}}}</p>
</div>
</div>"""
close = f"""<div style="{ROOT}">
{stage("poster-close.webp", "The Phoenix Fish trailing fire in deep water")}
<div style="position: absolute; left: 40px; right: 40px; top: 32px; display: flex; gap: 12px; align-items: center">
<sc-for list="{{{{ rarities }}}}" as="tab" hint-placeholder-count="6">
<button {PRESS.format("tab.pick")} aria-pressed="{{{{ tab.pressed }}}}" style="{BTN}; background: {{{{ tab.look.background }}}}; color: {{{{ tab.look.color }}}}">{{{{ tab.id }}}}</button>
</sc-for>
<button {PRESS.format("slow")} aria-pressed="{{{{ slowOn }}}}" style="{BTN}; margin-left: auto; background: {{{{ slowLook.background }}}}; color: {{{{ slowLook.color }}}}">Slow motion</button>
</div>
<div style="position: absolute; left: 40px; top: 104px; color: {{{{ hint }}}}; pointer-events: none">
<h2 style="margin: 0; font-size: 44px; line-height: 52px; font-weight: 600">{{{{ name }}}}</h2>
<p style="margin: 0; font-size: 24px; line-height: 32px; font-weight: 500">{{{{ note }}}}</p>
</div>
<div style="position: absolute; left: 40px; right: 40px; bottom: 32px; display: flex; flex-wrap: wrap; gap: 10px">
<sc-for list="{{{{ tabs }}}}" as="tab" hint-placeholder-count="4">
<button {PRESS.format("tab.pick")} aria-pressed="{{{{ tab.pressed }}}}" style="{BTN}; background: {{{{ tab.look.background }}}}; color: {{{{ tab.look.color }}}}">{{{{ tab.label }}}}</button>
</sc-for>
</div>
</div>"""

# every fish beside its icon: one picture a rarity, six to a row, each cell 300 x 200 with the icon on the left
info = json.load(open(sys.argv[3]))["fish"]
rows, H = "", 0
for rarity in ("Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"):
    names = [n for n, f in info.items() if f["rarity"] == rarity]
    lines = -(-len(names) // 6)
    cells = "".join(f'<p style="margin: 0; height: 40px; padding-top: 160px; text-align: center; font-size: 24px; line-height: 30px; font-weight: 500">{info[n]["name"]}</p>' for n in names)
    rows += f"""<h2 style="margin: 0 0 4px; font-size: 32px; line-height: 36px; font-weight: 600">{rarity}</h2>
<div role="img" aria-label="{rarity} fish, each icon beside its 3D model" style="width: 1800px; height: {lines * 200}px; margin-bottom: 14px; border-radius: 28px; background: #e4f2fa url(\'{urls[f"all-{rarity.lower()}.webp"]}\') 0 0 / 1800px {lines * 200}px no-repeat; display: grid; grid-template-columns: repeat(6, 300px); grid-auto-rows: 200px">
{cells}
</div>
"""
    H += 36 + 4 + lines * 200 + 14
H += 84
sheet = f"""<div style="width: 1880px; height: {H}px; box-sizing: border-box; padding: 40px; background: #cfe6f4; color: #173a47; font-family: Fredoka, sans-serif">
{rows}</div>"""

open(f"{out}/FishModels.dc.html", "w").write(page("All the base game fish beside their icons", sheet, "class Component extends DCLogic {\nrenderVals() { return {}; }\n}", 1880, H))
open(f"{out}/FishTank.dc.html", "w").write(page("Swimming in the island tank", tank, live("true", "drawTank(this.v, this.t, this.yaw, this.pitch, this.lanes);", ".28", ".16", "Math.max(-1.1, Math.min(1.1, a - (e.clientX - x) * .005))", "-.05")))
open(f"{out}/FishClose.dc.html", "w").write(page("Each fish up close", close, live("false", "drawClose(this.v, this.shown[0], this.t, this.yaw, this.pitch);", ".6", ".18", "a - (e.clientX - x) * .008", "-.8")))
print("6.1 is", H, "high")
