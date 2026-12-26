# Fish models

How the 3D fish are made. Scripts are in `tools/fish/`. Status on 2026-12-26: six test fish are on the design board and wait for Kiel's approval. Nothing is uploaded to Roblox or in the game. ![[fish-models-2026-12-26.jpg]]

## Order of work
1. Model from the painted icon in `assets/art/icons/`.
2. Put the models and their animation on the design board, section 6 of [Bait & Ride Concepts](https://claude.ai/artifact/1YmpfBMHSMyYhpsT4GqkBQ).
3. Wait for approval. Only then upload (each upload needs its own yes) and touch the game.

## What makes a fish feel alive
- The eyes blink at uneven times and look around. The mouth moves all the time, with a big gulp now and then.
- The body bends along a spine. Fins and tips follow late, so nothing swings as a stiff plate.
- Speed comes in bursts and glides, and the body curves into turns.
- **Fins and tail follow the real swimming speed.** They beat faster and wider when the fish speeds up and slow down when it coasts or turns. Never run them on the clock.
- A Mythic has to look special in its shape, not only its colour: layered fins, a crown, plumes, a glow.

## How it is built
- `fishkit.py` has the shape, bone and paint helpers, `species.py` the six fish, and `build.py` builds and exports them. It needs Python 3.13 with `bpy`, numpy, scipy and Pillow.
- `python build.py OUT [--fish a,b] [--glb NAME] [--board FILE]`. It stops on faces that point inward.
- Each fish is one mesh with bones, 1 unit to a stud, +x forward. All six share one 1024 px sheet.
- Bones only turn and slide, never scale, so a script can set the same motion through `Bone.Transform` with no animation upload.
- Each bone carries its motion as numbers (`swing`, `slide`, `fold`, `shut`). `pose()` in `board/engine.js` turns them into movement and is the reference for the Luau version.
- `Rig(beat, cruise)`: tail beats a second at a cruising speed in studs a second. `pose()` takes the distance swum (in seconds of cruising) and the pace now, so studs per beat stay the same at any speed. In the game, feed it the distance the fish really moved.
- The eyeball stays still; only its highlights slide.
- A blink folds the eye itself into a curved line on the skin: `LidT` pulls the top down, `LidB` the bottom up, `LidS` sinks the bulge. **Do not use a separate eyelid ball.** It popped out of the head and its lash line floated like an eyebrow.
- The mouth lies flush on the skin, just under the nose, on a fine grid. Closing also pulls the lip inward by as much as the skin bulges, or it stands off the face.

## Mythic fire
The phoenix's fire is drawn by `mythicBack` and `mythicFire` in `board/engine.js`, not modelled. ![[phoenix-fire-2026-12-26.jpg]]
- Each fin leaves a true trail: the fire stays in the water where the fin was and does not swing along with it. The big fins leave three trails each. Up close the fish swims in place, so the water carries the fire back at the speed the fins beat for.
- Every seven seconds the fire swells and two wings of fire open from the shoulders.
- Up close it is shown in deep dark water, because glow hardly shows on light blue.
- **Do not use flame-shaped pictures, sun wheels or rings.** The first version did, and Kiel called it "fire emojis". The second had strips along the fins, and Kiel saw that "the fire follows" the fins.
- In Roblox this is the plan: a Trail on each fin's last bone and Beams for the wings, with a scrolling fire texture, one spark emitter and one PointLight. Not tried there yet.

| Fish | Triangles | Bones |
|---|---|---|
| Clownfish | 1842 | 28 |
| Bluefin Tuna | 1540 | 31 |
| Hammerhead | 1534 | 27 |
| Moray Eel | 1390 | 18 |
| Octopus | 3354 | 51 |
| Phoenix Fish | 4244 | 73 |

The plan was 1,500 for a normal fish and 3,000 for a Legendary or Mythic, so some are over.

## Not proven yet
- That the bones survive the Roblox import.
- The frame rate in Roblox with full tanks.

## Board tools
- `board/make.py OUT_DIR urls.json` writes the three board pages, and `board/shots.js BOARD_JSON OUT_DIR` takes the still pictures.
- Read the board's live version just before saving, because other work edits the same board.

See also [[Painted 3D models]], [[Asset pipeline]] and [[Art style]].
