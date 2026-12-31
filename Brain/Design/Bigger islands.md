# Bigger islands

Kiel, 2026-12-31 (passed on from another chat): "I also need bigger islands per player or it gets big as they progress", and "Make sure to show it to me in the design board before it goes to the game". **Status: proposal on the design board, waiting for Kiel's choice. Nothing is in the game, in Studio or uploaded.** Builds on [[Home island]].

The board's section 10 ("Bigger islands") has a 3D view that grows. Option B at its last size: ![[bigger-islands-2026-12-31.jpg]]

## The two options
| | Sand, against now | What stands on it besides the old things |
|---|---|---|
| A: big from the start | 2.2 times | fire pit |
| B: start | 1.3 times | nothing |
| B: rebirth 1 | 1.6 times | fire pit |
| B: rebirth 3 | 1.9 times | and a hammock |
| B: rebirth 5 | 2.2 times | and string lights |

**Recommended: B.** A new player already gets more room than now, and each growth is something to look forward to. Rebirths 1, 3 and 5 are also when the next aquarium unlocks ([[Progression]]).

- **"Every plot is identical" (Kiel, 2026-12-21) holds:** everyone on the same step has the same island. Nobody gets a landmark of their own.
- The aquarium keeps its size and stays sideways; the way from dock to bridge stays clear.
- The bridge stays where it is. An island grows sideways and out to sea, so the dock moves out by up to 31 studs.
- Which water a cast reaches does not change: the server counts power times the rod's reach.

## Room (checked by script)
| | Now | Biggest |
|---|---|---|
| Open water between neighbours | 53 studs | 32 |
| Island to the party deck (plot 8, the tightest) | 16 | 6 |
| Triangles on one plot | 25,900 | 37,200 (A: 31,200) |

Nothing stands on the path or in the bridge's or dock's mouth. Left to fix when building: at the biggest size a palm's leaves reach 1 stud into a string light post.

## Where it is
- `tools/forge/layout.js`: `SIZES`. Without sizes the export is byte for byte the game's layout. `node tools/forge/node-export.mjs OUT.json --isles=s4,s2,s1,s3,s1,s2,s1,s3` gives each plot a size.
- `tools/world/growth/`: the board's 3D view that grows, and its pages (`board.py`).

## To build it, after Kiel's yes
- Only the longer plank paths are new models (`IslePath1` to `4`): one small upload, needs Kiel's typed yes. The ground is the uploaded one, stretched. The other pieces are in the game.
- The ride draws from a fixed dock: `DOCK = 247` in `client/Ride/Show.luau` and `start = 262` in `shared/Fight.luau`. The biggest dock ends at 281, so the fish would start behind the player. Keep the sea where it is and move only the standing place and the start.
- Terrain sand banks in `build.luau` are as wide as the island now; widen them.
- Option B also needs a size for each player: a table of rebirths to sizes, the plot rebuilt on claim, on rebirth and on leaving (server, `Plots.luau`), with its walls, `Water`, prompts and `ThrowingLine` moved along.
