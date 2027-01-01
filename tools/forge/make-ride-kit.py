"""Fill ride-kit.luau with the pieces it needs. Usage: python tools/forge/make-ride-kit.py <out.luau>"""
import json, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[2]
art = root / "assets/art/models/painted"
data = json.loads((art / "map-data.json").read_text("utf-8"))["pieces"]
ink = json.loads((art / "outline-data.json").read_text("utf-8"))
ids = json.loads((root / "assets/art/textures/fish-style/ids.json").read_text("utf-8"))
names = "Ramp Buoy SeaRock SeaRock2 CratesStack BarrelSet Rowboat CrystalSmall IcePeak1 Tentacle1 Tentacle2".split()
pieces = {n: {"meshes": data[n]["meshes"], "ink": {k: ink[f"{n}_{k}"] for k in data[n]["meshes"] if f"{n}_{k}" in ink}} for n in names}
text = json.dumps({"pieces": pieces, "sheets": {"W": ids["trim-wood"], "N": ids["trim-nature"], "S": ids["trim-sea"]}}, separators=(",", ":"))
src = (root / "tools/forge/ride-kit.luau").read_text("utf-8")
line = "local DATA: any = nil --DATA--"
assert src.count(line) == 1 and "]==]" not in text
pathlib.Path(sys.argv[1]).write_text(src.replace(line, "local DATA: any = HttpService:JSONDecode([==[" + text + "]==])"), "utf-8")
