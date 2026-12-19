"""Fill build.luau with the map data. Usage: python tools/forge/make-build.py <out.luau>"""
import json, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[2]
data = json.loads((root / "assets/art/models/painted/map-data.json").read_text("utf-8"))
icons = json.loads((root / "assets/art/icon-asset-ids.json").read_text("utf-8"))
used = {q["icon"] for p in data["pieces"].values() for q in p.get("pics", [])}
assert used <= icons.keys(), f"pictures without an uploaded icon: {used - icons.keys()}"
data["icons"] = icons
text = json.dumps(data, separators=(",", ":"))
assert "]==]" not in text
src = (root / "tools/forge/build.luau").read_text("utf-8")
line = "local DATA: any = nil --DATA--"
assert src.count(line) == 1
out = src.replace(line, 'local DATA: any = game:GetService("HttpService"):JSONDecode([==[' + text + "]==])")
pathlib.Path(sys.argv[1]).write_text(out, "utf-8")
print(len(data["list"]), "placements,", len(data["pieces"]), "pieces,", len(out) // 1024, "KB")
