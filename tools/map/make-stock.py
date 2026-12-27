"""Fill stock.luau with the collision kind of every mesh in the map. Usage: python tools/map/make-stock.py <out.luau>"""
import json, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[2]
pieces = json.loads((root / "assets/art/models/painted/map-data.json").read_text("utf-8"))["pieces"]
kinds = {f"{n}_{k}": m["collide"] for n, p in pieces.items() for k, m in p["meshes"].items()}
src = (root / "tools/map/stock.luau").read_text("utf-8")
line = "local COLLIDE: { [string]: string } = {}"
assert src.count(line) == 1
table = ", ".join(f'{n} = "{c}"' for n, c in sorted(kinds.items()))
pathlib.Path(sys.argv[1]).write_text(src.replace(line, line[:-1] + " " + table + " }"), "utf-8")
print(len(kinds), "meshes", sorted(set(kinds.values())))
