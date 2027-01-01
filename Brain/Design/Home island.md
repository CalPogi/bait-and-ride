# Home island

The layout of the eight player islands. Status on 2026-12-27: **approved** by Kiel from the design board (section 8): "I like the new one, apply it to every island". Uploaded (asset 86455881782750, also in `island-ids.json`) and built into the Studio place (saved as version 142, not published).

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

## In the game (2026-12-27)
![[home-island-after-dock-2026-12-27.jpg]]
![[home-island-tank-24-fish-2026-12-27.jpg]]

Before: ![[home-island-before-dock-2026-12-27.jpg]] From above, before and after: ![[home-island-before-above-2026-12-27.jpg]] ![[home-island-after-above-2026-12-27.jpg]] Off the bridge: ![[home-island-off-the-bridge-2026-12-27.jpg]]

Island 1 in a playtest, from `Stats` (`SceneTriangleCount` / `SceneDrawcallCount`, not the measure used in [[World textures]]; new map measured twice):

| View (camera, looking at) | Old | New |
|---|---|---|
| Dock end (163, 11, 193.5), (119.5, 11, 144) | 1,288K / 577 | 1,130K / 570 |
| Above (165, 105, 196), (119.5, 5, 144) | 864K / 502 | 767-772K / 494-512 |
| Hub behind (190, 40, 225), (119.5, 8, 144) | 1,360K / 659 | 1,151K / 569 |

- All eight islands match piece for piece; only the bridges differ, since each reaches another spot on the hub.
- Walked on islands 1 and 8: hub, bridge, path, dock end and back, up to the glass, round the table. Nothing blocks. Feet are at most 0.04 studs under the highest plank.
- The Tank prompt, the HUD's Tank button and the "hold to cast" hint at the dock end work. No full cast was made.
- With 6 and with 24 fish, the largest kinds included, every body bone stayed at least 1 stud inside the water, and 24 fish use 22.6 of its 25 studs of height. `JawYB` on the megalodon goes 0.26 outside, but it is a helper bone with nothing to see. The skin itself was not measured.
- The water at 0.8 transparency, with six fish: ![[home-island-clear-water-2026-12-27.jpg]]
- Not tested: a phone, two players, script time.

## Bigger islands (2026-12-31)
Kiel, 2026-12-31 (passed on from another chat): "I also need bigger islands per player or it gets big as they progress". Every island is now 2.2 times this one: [[Bigger islands]]. The numbers above are the first size.

See also [[World map]], [[Building the map]] and [[World textures]].
