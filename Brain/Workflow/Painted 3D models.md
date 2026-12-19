# Painted 3D models

How to make map models that match the painted Boardwalk art. Found by testing on 2026-12-17, after the user rejected the flat-colour map ("I dont like half baked map", "even the assets ur generating", "I want something more better than the mock map").

## The method
1. **Paint a target first.** Ask ChatGPT for a picture of the scene with `hud-ref-a2-boardwalk.png` attached as the style. The map target is `concepts/map/targets/map-1.png`.
2. **Paint shared sheets, not one texture per model.** One 1024 px sheet of full-width rows dresses everything:
   - `assets/art/textures/trim-wood.png`: four planks, rope, post, red and white paint, log and beam ends, brass, iron, striped cloth
   - `assets/art/textures/trim-nature.png`: cliff rock, grass, sand, palm leaf, thatch, broad leaf
3. **Snap the rows.** ChatGPT keeps the order of the rows but moves them, by up to 68 px. Ask for a thin black divider between rows, find the dividers by darkness, then resize each row into its slot and cross-fade the ends so it tiles (`registerA.py`, `registerB.py`).
4. **Model with `tools/forge/forge.js`** in Baku. It has planks, posts, rope, rocks, grass caps, palms, leaves, barrels, crates, lanterns, awnings and a shop. Each piece already maps itself to the right row.

## What makes it look right
- Put the detail in the shape: bevelled edges, uneven ends, slight warp, small chips. Rope is a real coil.
- Map the bevels to the light, worn edge painted along each plank row.
- Give every plank its own random start along the row, so no two match.
- Rocks are boxes cut by random planes. They are convex, so a hull collision fits them exactly.
- Shift a row's colour by adding. Multiplying turns the highlights green.
- Signs use the game's own icons.

## Numbers
- Pier and cliff scene: 10,600 triangles. Shop, deck and cliffs: 28,500, of which 24,100 is wood.
- Roblox allows 20,000 triangles per mesh, so split the wood.

## Not proven yet
- Nothing made this way has been in Roblox yet. Check that sheet rows repeat past the edge, that colours hold under Studio's light, and speed on a phone.
- Painting one texture per model was not tested. The row shifting above suggests small pieces would miss their spots.

## Traps
- Roblox's importer turns every mesh half a turn inside its part: add `CFrame.Angles(0, math.pi, 0)` when placing.
- Studio draws nothing while its window is minimised, so captures come back dark.
- Brave asks where to save each ChatGPT picture, which stops the download until someone answers.

Related: [[Building the map]], [[World map]], [[Asset pipeline]], [[Generating UI layers]]
