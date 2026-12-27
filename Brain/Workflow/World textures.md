# World textures

How the 3D world gets the look of the fish models. Scripts are in `tools/world/`. Status on 2026-12-27: on the design board (section 7) only, waiting for Kiel's look. Nothing is uploaded to Roblox or changed in the game.

![[world-fish-style-2026-12-27.jpg]]

## The idea
Three sheets dress every map model: `trim-wood`, `trim-nature` and `trim-sea` (see [[Painted 3D models]]). The new sheets keep every row in its place, so no model needs new texture mapping. The new files are in `assets/art/textures/fish-style/`; the game still uses the ones one folder up.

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

## Before it can go in the game
1. Kiel's yes to the look, with or without the outline.
2. Roblox uploads, which are permanent and need their own yes: four images, and one model file if the outline is in.
3. Point the map pieces at the new images, retint the sea and the plain-coloured parts in `build.luau`, then check in a playtest.

Not proven yet: how the sheets look under Studio's light, and the frame rate with the outline. The stall keepers are Roblox avatars with catalog clothes, so the sheets do not touch them.

See also [[Fish models]], [[Building the map]] and [[Art style]].
