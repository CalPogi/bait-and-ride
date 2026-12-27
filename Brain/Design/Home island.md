# Home island

The layout of the eight player islands. Status on 2026-12-27: **proposal**, on the design board (section 8), waiting for Kiel's yes. The game still has the old layout.

![[home-island-proposal-2026-12-27.jpg]]

## The idea
- **The aquarium stands on a rocky hill**, 5.7 studs above the sand, at the back left, turned 0.3 rad (17 degrees) to the dock. Before, it stood on the sand in the middle and blocked the way across.
- **One plank path** joins the bridge, the dock and the steps. Nothing stands on it.
- **Broad steps and a viewing deck** in front of the glass. The `Tank` prompt is on the deck.
- **The rest is open sand.** Three palms, five plants, four shore rocks, two lamps, one table with a sunshade. A plot had 61 pieces and 44,000 triangles; it now has 28 and 34,000.
- All eight islands stay the same (user rule 2026-12-21). The rectangle tank with corner lanterns stays (Kiel, 2026-12-21), clear and empty (2026-12-26).

## The tank
Inside: 28.8 long, 15.8 deep, 15.4 of water (was 24.8 x 13.2 x 12.4), for fish sized by their kg. The longest is the Tidecaller Serpent at 10.6 studs, the widest the Royal Kraken at 6.8.

## Where it is in the code
- `tools/forge/lib-plot.js`: `IsleHill` and `IslePath`. `lib-tank.js`: `TankReef`. `layout.js`: `HILL` holds the hill's place and turn.
- `tools/forge/node-export.mjs` with `tools/world/pieces.py` exports pieces and map data without Baku. On the old layout it gave exactly the committed `map-data.json`.
- `tools/world/scene.py --map GLB DATA` renders a layout that is not in the game; `--only Plot1` is quick.
- `tools/world/island/`: the board's 3D view (`pack.py`, `view.js`, `logic.js`) and its pages (`board.py`).

## Left to do after a yes
1. One Roblox upload: `IsleHill`, `IslePath`, `TankReef` and `Isle` (permanent, needs its own yes).
2. `map-data.json` in `assets/art/models/painted/` is still the old layout on purpose. Replace it with the new export at that point.
3. `build.luau`: drop the brass collars (they are in the model now) and move the tank fish to the new water, which starts 2.9 above the tank's base.
4. Walk it in a playtest: bridge to dock, up the steps, along the deck.
5. Tell the threads for the fish tank view (board 6.3) and the world textures (section 7).

See also [[World map]], [[Building the map]] and [[World textures]].
