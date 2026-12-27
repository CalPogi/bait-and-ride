# Texture audit 2026-12-27

Kiel asked for "textures that still doesnt match our art style". All 105 map pieces (map of commit `82ac351`) were rendered up close with the live sheets and outlines and compared with the style in [[World textures]]; sky, sand, effects and code-made parts were checked in Studio pictures and `tools/forge/build.luau`. All 12 are redone in the repo (below), not uploaded and not in Studio yet.

![[texture-audit-2026-12-27.jpg]]

| # | What | Why it is off | Cause |
|---|---|---|---|
| 1 | Sky | soft, photo-like clouds | Roblox `Clouds` and default sky |
| 2 | Grass mounds (`Grass1-3`, tops of `SeaRock`, `SeaArch`) | two greens in hard square patches, leaves blown up | `grassMat` picks a sheet row per face (`dk`) and stretches it |
| 3 | Mangrove tops | pattern crushed into zigzags, dark "turtle shell" caps | texture mapping in `lib-sea.js` |
| 4 | Snow mountains (`IcePeak1-2`) | blank jagged snow, rock like a brick wall | small rock tiles on a huge model |
| 5 | Coral, three kinds | stretched spots, sharp edges, no outline | mapping, few sides, on the no-outline list |
| 6 | Barrels (also at the stalls and on the ferry) | brown smudges, no planks | `barrelB` runs the plank row round the barrel |
| 7 | Market and crate fish | blocky, no faces, tails poke through the crate | simple shapes from before the fish models |
| 8 | Wreck sails | grey ones smudged with wood grain, white ones blank | sails use the wood rows `grey` and `white` |
| 9 | Rowboat floor | realistic wood | `Enum.Material.Wood` in `build.luau` |
| 10 | Red flowers | flat colour, no shading or outline | `L` mesh without a sheet; the cave pool has the same problem |
| 11 | Plant boxes | flat green disc, thin leaves with a scale pattern | mapping in `lib-deco.js` |
| 12 | Tanks with no owner | flat fish pictures beside 3D fish | `floating` in `build.luau` |

Smaller: the pink lump on each island's sand (a shell with no shell marks), and the waterfall mist, which uses Roblox's realistic smoke picture (seen in the code only).

Left out: the sea (being replaced with the gameplay work) and the stall keepers (Roblox avatars; Kiel rejected own-made ones).

## The redo (2026-12-27)
![[texture-redo-2026-12-27.jpg]]

The three sheets did not change: everything was fixed with texture mapping and shape, so no sheet needs a new upload and loading order is not affected.
- 30 pieces are in `assets/art/models/painted/style-2026-12-27.glb`, outlines included; `map-data.json` and `outline-data.json` match it. The map goes from 881K to 898K triangles, plus 4K of outline kinds.
- The sky is `sky-a.png`, `sky-b.png` and `sky-up.png` (`tools/world/sheet_sky.py`), about 70 KB each. `build.luau` removes Roblox's `Clouds`, so the clouds no longer drift.
- `build.luau`: the rowboat's floor parts are invisible (the model has the planks) and unowned tanks stay empty.
- The extra bush on each plant box is gone from `layout.js`; the box has its own.
- The cave pool (`CaveSpring`) lost its neon and is painted water now.

**Uploaded 2026-12-27** (Kiel typed "yes"), approved by Roblox, never upload again: `sky-a` 93293880078682, `sky-b` 112101876692313, `sky-up` 96974858186623 (`fish-style/ids.json`), model 133200908935299 (`painted/style-ids.json`).

**To put it in Studio:** stock the GLB with `tools/map/stock.luau`, build, and run `ride-kit.luau` again on branches that have it. Check the sky's sides, the horizon against the new sea, and that `Flower_L` and `CaveSpring_L` are gone.

**Weak spots:** the wreck hulls have always been inside out (drawn two-sided, so only their light is off); the baskets at the market still have smudged wood; the waterfall mist and the pink shell on the sand are untouched. 

**Lessons**
- Take a clean column of a sheet row for a body's gradient and add markings as their own small shapes. Never stretch a row with spots.
- The `grass` row also repeats upwards: between lines 412 and 546 with a shift of 128 px.
- Round forms need at least 11 sides to shade smoothly.

## Coral, second try
The first redo of the pink and violet coral looked like hands. Pink is now open tube cups, violet two ruffled fans.

![[coral-redo-2026-12-27.jpg]]

**Lesson:** the game draws pieces two-sided, so an inside-out face still shows but is lit from the wrong side. Render with back faces in a loud colour before an upload; this caught the violet fans and the mangrove leaves, both fixed.

## In Studio (2026-12-27)
Built and saved as place version 186, not published. Pictures: `assets/art/studio-shots/style-2026-12-27/`. Checked: 1,432 placements and none missing, sky, pictures, walks, console; triangles up about 1%. Not checked: a full ride, an owned tank, phones.

Still open:
- All 125 corals sat more than half in the sand, before this work too. A first fix trusted the fill sizes in `build.luau` and failed. The end of `layout.js` now uses the sand measured in Studio and moves coral off the shallow island banks. Built and saved as place version 203, not published: all 125 stand on the sand, at most half a stud into it (pictures 9 and 10).
- The clouds read light grey (their white tops out below full white in Roblox).
- Under water, dark blue stripes showed near the horizon: the sea plates of `Water.luau` lay 0 to 0.05 studs above the terrain's water and flickered through it. Fixed 2026-12-28 by making the plates 0.01 thick (`THICK`), so their underside stays clear of it. `LEVEL` stays 0.05: at 0.2 the sea hid the ride's pools, fish shadow and rings, which lie from 0.10 up, and at 0.15 it hid most of them.

**Lesson:** Roblox terrain snaps to 4-stud steps. Measure the ground with a raycast in Studio; don't work it out from the fills. Sand (2026-12-27): -6 on the shelf within 305 studs of the middle, -2 on the bank within 52 of a home island, mostly -14 from 310 to 345.
