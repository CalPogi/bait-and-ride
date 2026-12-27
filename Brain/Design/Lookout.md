# Lookout

The hangout deck on the main island's hilltop, west of the lighthouse. Status on 2026-12-27: approved by Kiel ("thats better", "yes upload it bro"), uploaded (asset 106660827463297, `assets/art/models/painted/lookout-ids.json`; do not upload it again) and built into the Studio place.

![[lookout-before-after-2026-12-27.jpg]]
![[lookout-views-2026-12-27.jpg]]

## The idea
- The overgrown hilltop is cut down to one deck, flush with the lighthouse deck, so players walk straight across from the stairs they already use.
- **Two views:** a nose over the waterfall's stream looks down on the plaza, pier and sea; the back rail faces the open sea and the islands.
- **18 seats:** three curved benches round a campfire (9), two benches on the nose (6), a hanging swing (2), a hammock (1). Plus a telescope and string lights.
- Palms that stood in the view are gone; four new ones frame the deck from the sides.

## Where it is in the code
- `tools/forge/lib-look.js`: the deck. `lib-chill.js`: the furniture. `layout.js`: `inLook`, `LOOKH` and the "hill round the lookout" block.
- The old mountain loop still draws its random numbers under the lookout, so nothing else on the map moves. Keep it that way.
- `pieces.js` has a new option `seats`; `build.luau` turns each into a `Seat`, and a `fire` spot into sparks.
- `tools/world/scene.py --hubcam name:x,y,z:x,y,z:lens` films any spot on the hub.

## In Studio (2026-12-27)
Built and saved as version 145, not published. Asset 106660827463297.

![[lookout-studio-front.jpg]]
![[lookout-studio-fire.jpg]]
![[lookout-studio-nose.jpg]]

- **Walked in a playtest:** plaza, right stairs, terrace, landing and lighthouse deck to the lookout, round the fire, telescope, hammock and back down. The surf shack, cave and gift hut are still reachable.
- **Seats:** all 18 take a player by touch and face the right way. Space gets you up, tried on one seat of each kind; you end up standing on the seat.
- **Ropes:** they stop a walk on every side and corner. A jump can clear them, as on the other decks; you land on the grass below.
- **Fixed after the first build:** the flame was yellow (Neon washes a light orange out, so its colour is now a deeper 1, .37, .05), and the invisible floor reached past the cut corners, so a player who jumped the rope stood on air. The floor now follows the planks.
- The player islands, fish models and scripts were compared before and after the build: the same, apart from the tank water (below).

Same cameras before and after, in a playtest (opaque triangles / draw calls, terrain and shadows apart):

| View (camera, looking at) | Old hill | Lookout |
|---|---|---|
| Plaza, walking (0, 14, 62), (0, 20, -30) | 250K / 121 | 256K / 134 |
| Plaza, high (0, 95, 62), (5, 42, -45) | 592K / 202 | 657K / 236 |
| Hill from behind (-13, 75, -125), (-13, 46, -66) | 642K / 213 | 632K / 218 |
| On the deck to the plaza (-13, 55, -62), (-10.5, 14, 60) | inside the old hill | 303K / 144 |

Script time at the spawn: 0.7 to 0.9 ms a frame before, 0.5 to 0.7 after, so no clear change. These cameras are not the ones in [[World textures]].

**Tank water:** at 0.86 transparency the tank read as empty glass, so it is 0.8 now. It is only a little more visible; see ![[lookout-studio-tank.jpg]]

Not tested: a phone, two players at once, frame rate.

## Spacing fixes (2026-12-27, evening)
Kiel, on four Studio screenshots: "these are too low. fix this as well. fix the spacing".
- The two front benches ran through the ropes. They now stand along the ropes, facing each other.
- The string lights hung 8 studs up, in the camera's way. They now hang about 13.5 up; each pole stands on a pier post as a footing.
- A grass patch and a palm came through the planks behind the swing. Both are gone, and the grass and rocks along the edges are lower.
- The lighthouse moved 1.3 studs forward, so there is the same room in front and behind. Swing, hammock and campfire stand at least 2 studs apart from everything else.
- Rule: nothing may cross a rope or come through the planks, and lights hang above the player's camera.
- No new models, only places in `layout.js`, so no upload.
- In Studio: saved as version 149, not published. Two plant boxes that still crossed the ropes were made smaller and moved in; walks and one seat per bench, swing and hammock work. ![[lookout-spacing-studio-benches.jpg]] ![[lookout-spacing-studio-fire.jpg]] ![[lookout-spacing-studio-swing.jpg]] ![[lookout-spacing-studio-lighthouse.jpg]]

## Later
- The telescope is only a model. A look-through zoom would need client code.

See also [[World map]], [[Building the map]] and [[World textures]].
