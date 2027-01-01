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
