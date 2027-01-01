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
- Sky: setting made pictures on `Sky` gives no error, but the default sky stays.
- Spray: a made picture on a `ParticleEmitter` gives no error, but nothing draws. The default particle in the same spot does.
- Script time per frame to rewrite positions, UVs and normals: 0.94 ms for 4,096 vertices, 1.90 ms for 8,100 (filling the tables included). Drawing time is not in this.
- `Lighting.Technology` cannot be read through the MCP.
