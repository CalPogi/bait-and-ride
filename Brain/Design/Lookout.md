# Lookout

The hangout deck on the main island's hilltop, west of the lighthouse. Status on 2026-12-27: Kiel likes the look ("thats better"); and typed "yes upload it bro" for the permanent upload. The model is uploaded (asset 106660827463297, `assets/art/models/painted/lookout-ids.json`); do not upload it again. It is not in Studio yet.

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

## Checked
A script using the collision boxes finds a clear way from the lighthouse to every seat and to the telescope. Not walked in a playtest yet.

## Left to do after a yes
1. One Roblox upload: 8 models and their outlines (permanent, needs a typed yes). It adds about 37,000 triangles to the map (1.46M to 1.50M, outlines counted).
2. Upload `lookout-2026-12-27.glb` only (21 meshes, outlines included), then stock the kit. `map-data.json` and `outline-data.json` on this branch already hold the lookout and the new player islands, so the islands' models must be on Roblox before this map is built.
3. Rebuild the map in Studio, sit on every seat, walk plaza to deck, and measure lag.
4. The telescope is only a model. A look-through zoom would need client code.

See also [[World map]], [[Building the map]] and [[World textures]].
