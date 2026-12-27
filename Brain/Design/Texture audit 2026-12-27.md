# Texture audit 2026-12-27

Kiel asked for "textures that still doesnt match our art style". All 105 map pieces (map of commit `82ac351`) were rendered up close with the live sheets and outlines and compared with the style in [[World textures]]; sky, sand, effects and code-made parts were checked in Studio pictures and `tools/forge/build.luau`. Nothing is fixed yet. Studio itself was not opened.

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

Fixing 9 and 12 needs only the build script. The rest needs new model or picture uploads, which are permanent and need Kiel's typed yes.
