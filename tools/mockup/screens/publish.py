"""python3 publish.py ASSETS.json CANVAS.json UPLOADS OUT: turns out/*.dc.html into board files that use uploaded pictures, and adds them to canvas.json.
ASSETS.json is the answer of list_assets, CANVAS.json the live project/canvas.json, UPLOADS a folder with the uploaded files and map.json."""
import sys, os, re, json, glob, hashlib
assets, canvas, up, out = sys.argv[1:]
url = {a["sha256"]: a["url"] for a in json.load(open(assets))["assets"]}
pic = {}
for i, name in json.load(open(up + "/map.json")).items():
    f = [p for p in glob.glob(f"{up}/{i}.*")][0]
    pic[name] = url[hashlib.sha256(open(f, "rb").read()).hexdigest()]
ROWS = [[("UiHud", "Play screen: new buttons, new Run and Jump"), ("UiRods", "Tap the rod slot: swap on the spot"), ("UiBait", "Tap the bait slot: swap on the spot"), ("UiWeather", "Tap the weather: what is up now")],
        [("UiLoading", "Loading screen"), ("UiClaim", "Claim a plot, shown only once"), ("UiReveal", "The catch, without Sell"), ("UiSettings", "Settings")],
        [("UiShopRods", "Shop: rods, coins only"), ("UiShopBait", "Shop: bait"), ("UiShopBoards", "Shop: boards, style only"), ("UiRebirth", "Rebirth")],
        [("UiStorePasses", "Store: passes"), ("UiStorePearls", "Store: pearls"), ("UiDailyGifts", "Daily: gifts"), ("UiDailyBounties", "Daily: bounties")],
        [("UiIndex", "Fish Index"), ("UiWeathers", "All eight weathers")]]
c = json.load(open(canvas)); Y = 28851; n = 1
assert not any(v["y"] + v["h"] > Y - 300 for k, v in c["boards"].items() if not k.startswith("Ui")), "something else is there now"
os.makedirs(out + "/project", exist_ok=True)
def add(name, title, x, y, w, h, page):
    f = name + ".dc.html"; open(f"{out}/project/{f}", "w").write(page)
    c["boards"][f] = dict(x=x, y=y, w=w, h=h, title=title)
    if f not in c["order"]: c["order"].append(f)
src = lambda name: re.sub(r'\.\./img/([^"]*)', lambda m: pic[m[1]], open(f"out/{name}.dc.html").read())
H = 3400
sheet = re.sub(r"</helmet>.*</x-dc>", f'</helmet>\n<img src="{pic["ICONS"]}" alt="All new icons, with fish icons next to new ones on top" style="display: block; width: 1600px; height: {H}px">\n</x-dc>', open("out/UiIcons.dc.html").read(), flags=re.S)
add("UiIcons", "15.1 · All icons, now in the style of the fish icons", 0, Y, 1600, H, sheet)
for r, line in enumerate(ROWS):
    for i, (name, title) in enumerate(line):
        n += 1; add(name, f"15.{n} · {title}", 1680 + i * 1680, Y + r * 840, 2400, 924, src(name)) if name == "UiWeathers" else add(name, f"15.{n} · {title}", 1680 + i * 1680, Y + r * 840, 1600, 720, src(name))
c["notes"]["tUi15"] = dict(kind="title1", text="15 · New icons, play screen, shops and menus (version 2, waiting for okay)", x=0, y=Y - 260, w=240, maxW=8320)
if "tUi15" not in c["noteOrder"]: c["noteOrder"].append("tUi15")
json.dump(c, open(out + "/project/canvas.json", "w"), ensure_ascii=False)
print(len(c["boards"]), n)
