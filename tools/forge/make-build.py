"""Fill build.luau with the map data. Usage: python tools/forge/make-build.py <out.luau>"""
import json, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[2]
data = json.loads((root / "assets/art/models/painted/map-data.json").read_text("utf-8"))
icons = json.loads((root / "assets/art/icon-asset-ids.json").read_text("utf-8"))
used = {q["icon"] for p in data["pieces"].values() for q in p.get("pics", [])}
assert used <= icons.keys(), f"pictures without an uploaded icon: {used - icons.keys()}"
data["icons"] = icons
# uploaded sheets: trim-wood, trim-nature, trim-sea and falls (vertical streaks: a beam runs the image's V along its length)
data["sheets"] = json.loads((root / "assets/art/textures/fish-style/ids.json").read_text("utf-8"))
lost = {"trim-wood", "trim-nature", "trim-sea", "falls", "sky-a", "sky-b", "sky-up"} - data["sheets"].keys()
assert not lost, f"pictures not uploaded yet: {lost}"
data["ink"] = json.loads((root / "assets/art/models/painted/outline-data.json").read_text("utf-8"))
text = json.dumps(data, separators=(",", ":"))
assert "]==]" not in text
src = (root / "tools/forge/build.luau").read_text("utf-8")
line = "local DATA: any = nil --DATA--"
assert src.count(line) == 1
out = src.replace(line, 'local DATA: any = game:GetService("HttpService"):JSONDecode([==[' + text + "]==])")
falls = (root / "tools/forge/waterfall.luau").read_text("utf-8").replace("__FLOW__", data["sheets"]["falls"])
assert out.count("--WATERFALL--") == 1
out = out.replace("--WATERFALL--", falls)
pathlib.Path(sys.argv[1]).write_text(out, "utf-8")
print(len(data["list"]), "placements,", len(data["pieces"]), "pieces,", len(out) // 1024, "KB")
