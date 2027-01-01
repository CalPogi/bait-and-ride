# World textures

How the 3D world gets the look of the fish models. Scripts are in `tools/world/`. Status on 2026-12-27: uploaded and built into the Studio place with the outline (saved as version 132, not published).

![[world-fish-style-2026-12-27.jpg]]

## The idea
Three sheets dress every map model: `trim-wood`, `trim-nature` and `trim-sea` (see [[Painted 3D models]]). The new sheets keep every row in its place, so no model needs new texture mapping. The new files are in `assets/art/textures/fish-style/`; the map build uses these; the old ones are one folder up.

## The style, read off the fish
- Strong clean colour with one soft light-to-dark gradient.
- Few, deliberate markings: a knot, some grain lines, a crease. No brush strokes, scratches or noise.
- A dark outline in a deep shade of the thing's own colour, never black.
- Small white shine marks.
- Rock is blue-grey like the shark and the salmon's back. Grass is overlapping rounded blades, like scales.

## How it is built
- `sheet_wood.py`, `sheet_nature.py`, `sheet_sea.py` and `sheet_falls.py` (waterfall streaks) draw the sheets as vector art with `svgkit.py`, then Chromium renders them. Run one with an output path. They need no downloaded art.
- `scene.py OUT --tex FOLDER [--ink] [--fish a.glb]` draws the real map in Blender from `map-data.json` and the painted GLBs, with any set of sheets. It needs `pip install bpy`. Use it for before and after pictures.
- `--ink` adds the outline: a slightly larger inside-out copy of each solid piece. Plants, floors, corals and far scenery go without; leaves and boards have it painted on their edges.

## Lessons
- Boards take the outer tenth of a wood row on their bevels, so a dark line there outlines every plank for free.
- White boards are stretched into signs: keep that row plain, or the grain turns into a smear. Sand is stretched over the island too: no shells in the row.
- Slivers of the beam-end tiles show between deck boards. Keep them close to the plank colour, or the deck gets bright dashes.
- In a render, let the outline shell pass light, or it darkens everything inside it.

## Cost
The map has about 0.95 million triangles in these pictures. The outline adds about 0.66 million, so it is the part to watch on phones. The sheets alone cost nothing extra.

## In the game (2026-12-27)
Uploads, approved by Kiel: `trim-wood` 96085237744506, `trim-nature` 127736311162004, `trim-sea` 114354811832764, `falls` 82078491382830 (also in `fish-style/ids.json`), and the outline Model 77465137179410 (107 meshes).

![[world-look-before-after-2026-12-27.jpg]]

Measured in a playtest from fixed cameras (opaque triangles / draw calls, terrain and shadows apart):

| View | Before | After |
|---|---|---|
| Plaza, front | 414K / 139 | 631K / 213 |
| Plaza, above | 628K / 149 | 966K / 238 |
| Rod shop | 136K / 79 | 205K / 125 |
| Island 1, hub behind | 803K / 168 | 1,172K / 267 |
| Wrecks | 29K / 8 | 53K / 15 |
| Whale bones | 9K / 4 | 16K / 8 |

- Script time did not change in a clear direction (0.3 to 0.8 ms a frame both times). Frame time in Studio was too noisy to judge. Not tested on a phone.
- Checked: no missing pieces, no grey textures, outlines sit on their pieces and do not shine, the waterfall scrolls, all six keepers and their prompts are there. Walked from the spawn to the rod shop, the fish market and the cave pier; opened the rod keeper's talk.
- Island rocks, docks and posts share pieces with the hub, so they do have the outline.
- Seen up close, the outline is thick, and under the rod shop awning the beam's outline covers part of the hanging cloth edge.
- Studio must not be minimized: a minimized window draws nothing, so captures fail and triangle counts are wrong.

The stall keepers are Roblox avatars with catalog clothes, so the sheets do not touch them.

See also [[Fish models]], [[Building the map]] and [[Art style]].
