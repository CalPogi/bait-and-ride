# Bigger islands

Kiel, 2026-12-31 (passed on from another chat): "I also need bigger islands per player or it gets big as they progress". Two options went on the design board (section 10). Kiel's answer, passed on the same day: "Big by default". So **every island is 2.2 times its first sand from day one, with a fire pit, and does not change.** Builds on [[Home island]].

**Status 2026-12-31: in the code, tested offline. The path model is uploaded (asset 138029572844607, never again). Not in Studio, not published.**

![[bigger-islands-2026-12-31.jpg]] (the picture shows the growing option at its last size; the hammock and the lights are not in the chosen one)

## What changed
- The uploaded sand is stretched, 1.4 across and 1.6 along. The aquarium keeps its size and stays sideways.
- New on the sand: a fire pit with three benches, pieces the hub already has.
- The bridge stays where it is. The island reaches out to sea and its dock ends 31 studs farther out (281 from the middle).
- Every plot is the same island (user rule 2026-12-21).

## Room
| | First | Now |
|---|---|---|
| Open water between neighbours | 53 studs | 32 |
| Island to the party deck (plot 8, the tightest) | 16 | 6 |
| Triangles on one plot | 25,900 | 31,200 |
| Island 1 with the hub behind, level 0, monitor (`detail_test`; the camera moved out with the dock) | 699K | 734K |

## Where it is in the code
- `tools/forge/layout.js`: `BIG`, `MID`, `OUT`. `lib-plot.js`: the longer path. `build.luau`: sand banks under the islands, 82 and 98 wide.
- `client/Controllers/Ride.luau`: a lane starts at its own throwing line (`LINE_AT`), not at the middle of the map. So `Ride/Show` and `shared/Fight` keep their numbers, and buoys and whale bones moved out 31 studs with the docks. Which water a cast reaches is the server's sum and did not change.
- `lib-isle.js`: the boxes players walk on follow the sand in 24 strips, and the shore rocks are solid. Before, feet sank more than half a stud at 272 of 1,235 places on the first island too. Check with `python3 tools/world/checks/ground.py`.
- The board's growing 3D view and the option that was not chosen are in git at 19fb97c.

## To put it in Studio
1. Done: `path-2026-12-31.glb` (one mesh, `IslePath_W`) is asset 138029572844607, also in `island-ids.json`. Never upload it again.
2. Put it in `ServerStorage.MapKit` in place of the old `IslePath_W`, then build with `make-build.py`, and push `Ride.luau`.
3. Walk islands 1 and 8, dock to bridge and round the shore; cast, ride and catch once; look for boats or coral on the new sand.

## Paused before the Studio build (2026-12-31)
Kiel wants the fishing gameplay and the wave first. The path model is uploaded (138029572844607); nothing of this is in the place, which was not changed or saved. Read-only checks of the open place:
- All 176 game scripts match: the six security files as in dd2f2d2, the rest as in c5579bb.
- The mesh counts per group match the build script of 8206f3c, apart from Spots, which was not counted. A part-by-part comparison was run in memory, but its totals were cut off. The differences seen in the part that was read: outline `Ink` 0.092 against 0.093, and keepers whose limbs stand about 0.06 studs apart and whose hair hangs on another kind of joint. No hand-made part was seen, but run it again and read the totals before building.
- Terrain: 22,801 columns sampled inside 1,500 studs. 22 differ from a rough sum, all at the rim of the 420-stud shelf or the edge of a sea tile. Only sand, water and air.
- `TestSave` was still on in the open place. Remove it before the next save.
