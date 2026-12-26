# Fish models

How the 3D fish are made. Scripts are in `tools/fish/`. Status on 2026-12-26: all 64 base game fish are on the design board and wait for Kiel's approval. Nothing is uploaded to Roblox or in the game. Each model beside its icon: ![[fish-all-64-2026-12-26.jpg]]

## Order of work
1. Model from the painted icon in `assets/art/icons/`.
2. Put the models and their animation on the design board, section 6 of [Bait & Ride Concepts](https://claude.ai/artifact/1YmpfBMHSMyYhpsT4GqkBQ).
3. Wait for approval. Only then upload (each upload needs its own yes) and touch the game.

## Next: build from the icon art
Kiel wants every fish 1 to 1 with its icon, mouth included, and rejected the parts-built models (reviewers: 3.1 out of 10 on average). The plan waits for Kiel's go: [Plan: fish that match their icons 1 to 1](https://claude.ai/artifact/CG6eU817BcPLqnz83EL22a). ![[fish-from-icon-test-2026-12-27.jpg]]
- Fit a symmetric 3D body to the icon's outline from the icon's own camera angle, then project the icon's paint on it and mirror it to the unseen side. A flat relief mirrored front to back gives three-quarter icons four eyes, so do not use it.
- `tools/fish/trace/icons.json` holds, for each fish, the review, the view and rough outlines of body, fins, eyes, cheeks and mouth in icon pixels. `trace/proto.py` is the throwaway test for the clownfish and great white, with hand input in `fishdef.py`. `trace/pairs.js` draws the review pictures.
- A side-view icon gives no front of the face; projecting it splits the mouth in two. Design that part by hand.
- 14 icons have see-through holes in the animal (octopus, kraken, crystal marlin and sakura bream worst). Repair them before using their paint.

## Looking like the icon
Kiel must recognise every fish from its icon at a glance. Put the model beside its icon, at the icon's angle, and fix whatever differs before showing it.
- **Shape and pose first**, then colour, then pattern. A straight, stiff fish does not read as a curled icon.
- `Rig.arch(turns)` curls the finished straight fish in side view, from (x, degrees) points. Every fish has a gentle resting curl; the whales, eels and billfish have a strong one. Fins turn with their root (`rooted`, `rig.hold`, `rig.at`).
- **Dark outline**: `build.py` adds a slightly larger, inside-out copy of the mesh, coloured from the fish's own hue (`rig.ink` overrides it, `rig.rim` sets the thickness). It is part of the same mesh, needs back faces hidden (Roblox's default), and doubles the triangles.
- Face: small eyes well forward, big cheeks, a high bright smile.
- `board/looks.json` holds each fish's icon angle (`yaw, pitch, lean, still`). The stills use it, and the close-up opens at it.
- Loosest matches so far: the sea serpent's sails, the cuttlefish's skirt and arms, the giant squid's pose, the wings of the manta and stingray, and the sawfish's side fins.

## What makes a fish feel alive
- The eyes blink at uneven times and look around. The mouth moves all the time, with a big gulp now and then.
- The body bends along a spine. Fins and tips follow late, so nothing swings as a stiff plate.
- Speed comes in bursts and glides, and the body curves into turns.
- **Fins and tail follow the real swimming speed.** They beat faster and wider when the fish speeds up and slow down when it coasts or turns. Never run them on the clock.
- A Mythic has to look special in its shape, not only its colour: layered fins, a crown, plumes, a glow.

## How it is built
- `fishkit.py` has the shape, bone and paint helpers, `parts.py` the shared face, fins and tails, `species.py`, `reef.py`, `sea.py` and `giants.py` the fish, and `build.py` builds and exports them. It needs Python 3.13 with `bpy`, numpy, scipy and Pillow.
- `python build.py OUT [--fish a,b] [--glb NAME] [--board FILE]`. It stops on faces that point inward.
- Each fish is one mesh with bones, 1 unit to a stud, +x forward. Each has a 256 px cell, 15 fish to a 1024 px sheet, so five sheets hold all 64.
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

## Size
With the outline a fish has about 2,050 to 7,250 triangles and 16 to 61 bones. The plan was 1,500 for a normal fish and 3,000 for a Legendary or Mythic, so most are over. If full tanks lag in Roblox, drop the outline there first: that halves the count.

## Not proven yet
- That the bones survive the Roblox import.
- The frame rate in Roblox with full tanks.
- That the outline looks right under Roblox lighting.

## Board tools
- `board/make.py OUT_DIR urls.json` writes the three board pages, and `board/shots.js BOARD_JSON OUT_DIR` takes the still pictures.
- The board calls `componentDidUpdate` with the old props only, never the old state. Code that compared the old state never switched fish. Test clicks with the board's own runtime (`artifact-type/dc-runtime.js` served as `support.js`), not a stand-in: click every fish and check that the picture changes, not only the name.
- Read the board's live version just before saving, because other work edits the same board.

See also [[Painted 3D models]], [[Asset pipeline]] and [[Art style]].
