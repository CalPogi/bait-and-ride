# Home island

The layout of the eight player islands. Status on 2026-12-27: **approved** by Kiel from the design board (section 8): "I like the new one, apply it to every island". Files are ready; the Roblox upload and the Studio build come next.

![[home-island-tall-tank-2026-12-27.jpg]]

## The idea
- **The aquarium itself is twice as high**, on the same ground as before: 25 studs of water (was 12.4), about 31 with its lanterns. It stands straight on the sand.
- **It stands sideways along the left**, with its long glass to the path (turned 1.31 rad, 75 degrees). Kiel, 2026-12-27: "and maybe standing sideways so the way isnt really blocked".
- **No hill, no stairs.** The first version put a slightly bigger tank on a rocky hill with steps. Kiel, 2026-12-27: "thats not what I meant, I mean higher or bigger aquarium via height, not a stone with a stair".
- **One plank path** runs from the dock past the glass to the bridge. Nothing stands on it.
- **The rest is open sand.** Three palms, five plants, four shore rocks, two lamps, one table with a sunshade. A plot had 61 pieces and 44,000 triangles; it now has 27 and 26,000.
- All eight islands stay the same (user rule 2026-12-21). The rectangle tank with corner lanterns stays (Kiel, 2026-12-21), clear and empty (2026-12-26).

## The tank
Inside: 24.8 long, 13.2 deep, 25 of water. Fish swim in layers, the big ones at different heights. The longest is the Tidecaller Serpent at 10.6 studs, the widest the Royal Kraken at 6.8.

## Where it is in the code
- `tools/forge/lib-plot.js`: `IslePath`. `lib-tank.js`: `TankReef`. `layout.js`: `TANK` holds the aquarium's place and turn.
- `tools/forge/node-export.mjs` with `tools/world/pieces.py` exports pieces and map data without Baku. On the old layout it gave exactly the committed `map-data.json`.
- `tools/world/scene.py --map GLB DATA` renders a layout that is not in the game; `--only Plot1` is quick.
- `tools/world/island/`: the board's 3D view (`pack.py`, `view.js`, `logic.js`) and its pages (`board.py`).

## To put it in Studio
1. Upload `assets/art/models/painted/island-2026-12-27.glb` once, as one Model. It holds `Isle`, `IslePath` and `TankReef`, and the tank's dark outlines.
2. Stock it with `tools/map/stock.luau`, then build with `make-build.py`. `build.luau` no longer adds brass collars; they are in the model.
3. Walk it in a playtest: dock to bridge and back, up to the glass.

New pieces and their outlines come from `node-export.mjs` and then `tools/world/pieces.py IN.json OUT.glb map-data.json outline-data.json`; no Baku needed.

See also [[World map]], [[Building the map]] and [[World textures]].
