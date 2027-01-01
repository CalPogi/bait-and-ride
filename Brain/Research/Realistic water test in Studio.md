# Realistic water test in Studio, 2027-01-01
What pictures and meshes made at runtime (EditableImage, EditableMesh) can do for the sea in [[Surf wave]]. Measured with `tools/studio-tests/water/probe.luau` in an empty local place, Edit mode, on the laptop. Shots: `tools/studio-tests/water/shots/`. Not tested: Play, a live game, a phone.

| Sheet | Navy to green | White spots | Bumps | See-through |
|---|---|---|---|---|
| A plain mesh | yes | none set | none set | no |
| B `TextureContent` | yes | **no**, looks like A | none set | no |
| C SurfaceAppearance, Overlay | yes | yes | yes, soft | no |
| D SurfaceAppearance, Transparency | **no**, gaps are holes | yes | faint, on the spots only | holes only |
| E as C, part Transparency 0.3 | yes, paler | yes | yes, faint | yes, water and foam alike |

- Vertex colour does show under an Overlay SurfaceAppearance. This corrects the "likely ignores" in [[Surf wave in Roblox]].
- Sky and spray: an editable picture gives no error but never draws. Solved in step 2.
- Script time per frame to rewrite positions, UVs and normals: 0.94 ms for 4,096 vertices, 1.90 ms for 8,100 (filling the tables included). Drawing time is not in this.
- `Lighting.Technology` cannot be read through the MCP.

## Step 2: the film's sea and wave, 2027-01-01
`water.client.luau`, built with `pack.py`, in Play on the laptop. Side by side with the film: `shots/step2-pairs-1.jpg` and `-2.jpg`; ride: `shots/step2-ride.mp4`. **The look is reachable, at high graphics quality only.**

Limits met, and what worked:
- **A mesh may be 2,048 studs across.** The sheets (8,600 x 6,000) are cut into tiles of up to 1,950, each centred on its own part.
- **Client memory budget for editable things.** A growable EditableMesh reserves about 10 MB whatever its size. A copy from `CreateEditableMeshAsync(content, { FixedSize = true })` takes about 1 MB for 2,000 points and can still be reshaped.
- **Sky and spray need fixed pictures, water needs editable ones.** `CreateDataModelContentAsync` pictures draw on `Sky` and `ParticleEmitter`; `CreateSurfaceAppearanceAsync` refuses them, and goes grey when its editable picture is destroyed.
- Seen from inside, Roblox's sky has left and right swapped and its top a quarter turn round.
- **Ripples and sun glitter switch off at low graphics quality.** Automatic chose level 1 to 4 here, which leaves flat navy water (`shots/step2-33.5-low-quality.jpg`). The step 2 shots are at level 21.
- A new place has its own Bloom and ColorGrading, which wash the sky out. `TonemapperPreset.Retro` keeps the whites white.
- `LightingStyle` in the .rbxlx is ignored. Realistic was set by hand for the shots; the glitter came from the quality level.

Speed in the ride (laptop, a second Studio open, little free memory; not a phone figure):

| | level 21 | Automatic |
|---|---|---|
| frames a second | 25 | 24 |
| script, fill + send | 11.9 + 2.1 ms | 12.6 + 2.0 ms |
| drawing (GPU) | 11.4 ms | 12.6 ms |
| triangles, draw calls | 15,617, 28 | 15,629, 28 |
| memory, whole client | 718 MB | 692 MB |

The fill maths is the biggest single cost, and slow frames are probably also what pushes Automatic down to the levels without glitter. Cut it first.

Still different from the film: the open sea is greyer, foam is a net of cells where the film has torn streaks, glints on the near wall are large blobs, the horizon haze stops at a visible edge, the green glow reaches less far down the face, and there is less loose spray.

Not tested: a phone, a live server, more than one player.

## Step 3: the lighter version, 2027-01-01
`water-light.client.luau`, built with `pack.py --light`. Film, low and level 21 side by side: `shots/step3-sheet-1.jpg` and `-2.jpg`; rides: `shots/step3-ride-low.mp4`, `shots/step3-ride-high.mp4`. Low is level 3. **The sea now keeps its glitter, foam and green at low graphics, and runs about twice as fast as the first version.**

Ride on the laptop, measured 10 s or more after WaterReady over 6 s, 1302 x 596 view. The same few minutes for both versions; Bait & Ride was open in a second Studio but not playing (it still used more than a processor core), 0.8 GB memory free:

| | light, level 3 | light, level 21 | first, level 3 | first, level 21 |
|---|---|---|---|---|
| frames a second | 47 | 50 | 27 | 25 |
| slowest frame | 35 ms | 28 ms | 71 ms | 93 ms |
| script, fill + send | 1.7 + 1.0 ms | 1.6 + 1.0 ms | 12.5 + 2.1 ms | 11.6 + 1.7 ms |
| drawing (GPU) | 0.8 ms | 2.4 ms | 3.3 ms | 7.2 ms |
| triangles, draw calls | 6,773, 18 | 3,867, 12 | 11,382, 16 | 10,765, 16 |
| memory, whole client | 650 MB | 678 MB | 1,135 MB | 1,224 MB |

Triangles and draw calls change with the view, so compare them loosely. Memory drifts between runs (the first version read 718 MB in step 2). The light version was measured before the two small changes marked * below; fill and send afterwards read 1.9 + 1.0 ms.

Changed while tuning:
- The far edge of the sheet is pulled in from 4,100 to 3,600 studs: one cell was wider than the 2,048 limit.
- **A strong sun (`Lighting.Brightness` 2.2) lays a grey-purple sheen over smooth water at low graphics.** 0.7 with a brighter ambient gives clean navy.
- Fog starts at 220 instead of 60, glitter is narrower, navy is lighter, hardly any white spots on the open sea, more foam in the tube, fainter dark strokes on the green.
- * All colours are repainted at once at a camera cut. With a third of the rows a frame, old glitter stayed for two frames after a cut.
- * The wake is drawn 6% nearer the eye. This did not cure the fault below.

Still wrong:
- **The wake drops out for up to about 0.4 s at certain moments**, at both levels, for example near film second 34. It comes back when the water is hidden. Lead, not tested: its part stays a flat 2 x 39 box at sea level, inside the wave, so Roblox may skip it as hidden. Centre the part on the wake.
- The horizon edge is visible. Near-camera foam is large, flat and blocky. Foam in the tube is white patches where the film has a thin blue-grey sheet. Glitter is blue-white, the film's is warm. At level 21, glints close to the camera are brown-grey blobs.
- The green on the near wall reaches less far down than in the film.

Not tested: a phone, a live server, more than one player. The stills were taken before the two * changes.
