# Surf wave in Roblox: research, 2026-12-31
How the wave in [[Surf wave]] could be built.

C = confirmed, L = likely, U = unknown

> **2027-01-01: written for the first, cartoon wave (8,184 triangles, 24 studs).** The wave is now 60 studs high with a realistic look ([[Surf wave]]). Open again: triangle count and size of the pieces, the light shining through the crest (no custom shaders; try vertex colour and SurfaceAppearance), foam with holes, and the sky (Sky and Atmosphere). Not researched yet.

## Verdict
The base of the plan works: a few uploaded meshes, moved by CFrame, height from a formula. **The weak point is UV scrolling.** `Texture` offset is projected from a part face, not along the mesh's UVs (L). Design the flow around that, and test it first. Two changes are needed: the board trail cannot be a `Trail`, and the wave's position must depend on server time, not on each rider.

## Answers
**Textures**
- `Texture` projects from a face, ignoring UVs (L: [user](https://devforum.roblox.com/t/how-can-a-mesh-texture-be-animated/1707980), [request](https://devforum.roblox.com/t/allow-decalstextures-to-read-meshpart-uv-maps/1978587)). `OffsetStudsU/V` is scriptable ([docs](https://create.roblox.com/docs/parts/textures-decals)). Coverage on curled surfaces and cost: U.
- New `Decal.UVOffset/UVScale` ([docs source](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/Decal.yaml)): staff said in Aug 2026 it "should just be out" ([thread](https://devforum.roblox.com/t/decal-uv-scale-displays-incorrectly-in-studio-broken-live-broken-by-packages/4492233)). Users report [live failures](https://devforum.roblox.com/t/decal-offset-only-working-within-studio-but-not-live-game/4331786) and [heavy overdraw](https://devforum.roblox.com/t/decal-uvoffset-uvscale-causes-significant-performance-impact/4802916). Follows mesh UVs: U.
- Layers: two Textures with `ZIndex` (C: [docs](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/Decal.yaml)).
- `SurfaceAppearance` follows UVs but scripts cannot change its maps; no offset (C: [docs](https://create.roblox.com/docs/art/modeling/surface-appearance)). `AnimatedImage` is GUI-only Studio beta ([post](https://devforum.roblox.com/t/studio-beta-animatedimage-bring-your-2d-animations-to-roblox/5012654)). I found no released mesh UV-scroll or shader feature.
- See-through meshes sort badly (C: [staff reply](https://devforum.roblox.com/t/texture-with-complex-meshpart/2925144)). Keep the wave opaque ([docs advise 0 or 1](https://create.roblox.com/docs/performance-optimization/design)).
- `DoubleSided` adds cost ([users](https://devforum.roblox.com/t/meshpart-doublesided/864664?page=3)). Not needed (my reading of the mockup): the profile has separate lip top and underside, all facing air.
- Vertex colour: use for the teal gradient (L). Vertex alpha needs EditableMesh ([users](https://devforum.roblox.com/t/support-per-vertex-transparency-in-meshparts/1476120), L). SurfaceAppearance likely ignores vertex colour ([request](https://devforum.roblox.com/t/vertex-coloring-support-for-surfaceappearance/3981469)). Tested 2027-01-02 in Studio: with a see-through SurfaceAppearance made in code, both vertex colour and vertex alpha are ignored; `SurfaceAppearance.Color` works.
- Skinned mesh: 4 bones per vertex ([docs](https://create.roblox.com/docs/art/modeling/specifications)); bones don't scroll textures. Not needed.
- EditableMesh: needs the "Mesh / Image APIs" setting, ID verification, 13+ ([users](https://devforum.roblox.com/t/editablemesh-api-not-working-on-my-account/3313204)); strict client memory ([docs](https://create.roblox.com/docs/en-us/reference/engine/classes/EditableImage)). Stay off it.

**Meshes**
- 20,000 triangles per mesh (C: [docs](https://create.roblox.com/docs/art/modeling/specifications)); 2048 studs per axis (C: [docs source](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/BasePart.yaml)). 460 studs fits.
- Automatic LOD steps down at 250 and 500 studs ([docs](https://create.roblox.com/docs/parts/meshes)): use Precise.
- Moving under 10 anchored parts should cost almost nothing (L); [BulkMoveTo](https://create.roblox.com/docs/reference/engine/classes/WorldRoot#BulkMoveTo). GPU overdraw is the risk. No phone figures found.
- Client-cloned parts don't stream out (C: [docs](https://create.roblox.com/docs/workspace/streaming)). Shadows off ([docs](https://create.roblox.com/docs/performance-optimization/improve)).

**Effects**
- Emitter cap 400/s, 100/s on mobile; size and overlap cost fill ([docs](https://create.roblox.com/docs/en-us/effects/particle-emitters)). A [user](https://devforum.roblox.com/t/particleemitters-render-at-unlimited-distance-ignore-atmosphere-by-stacking-effects-and-dont-lower-rate-at-low-graphics-quality/5042042) says low graphics quality doesn't cut emission: cut it yourself.
- [Beam](https://create.roblox.com/docs/reference/engine/classes/Beam) scrolls by itself (`TextureSpeed`) and curves (C). Cost figures: none found.

## Recipe
1. **4 meshes, ~8,200 triangles** (mockup: 8,184): approach (swell + wall), lip/barrel, closing, foam/tail. Export from wave.js with shared seam normals, vertex colours, box-friendly shape.
2. Anchored; CanCollide/Query/Touch and shadows off; RenderFidelity Precise; one `BulkMoveTo` per frame. Keep the trough above the sea web (y ≈ 0.07) or z-fighting will show.
3. **Flow:** one 1024 foam/streak tile with alpha, as `Texture` on the faces that test 1 shows are needed (at most 2 layers, offset modulo tile). Projection along the crest axis suits the main flow. Fallback: 8–12 Beams on formula points.
4. Lip threads: 4–6 Beams.
5. **Board trail:** `Trail` stays in world space while the wave moves on, so it would leave the surface (my inference). Store history in wave coordinates; draw 8 short Beams.
6. **Spray:** 3 emitters (lip impact, crest, foam), total ≤150 particles/s on phones.
7. **Quality (`Smooth.level`):** 0 = 2 layers, 12 Beams, 150/s; 1 = 1 layer, 8 Beams, 80/s; 2 = 1 layer on the barrel only, 4 Beams, 30/s, no crest spray.
8. Hide the islands while surfing: the map is already heavy ([[Performance]]).

## Server of 8
`anchorZ = z0 + speed * (workspace:GetServerTimeNow() - t0)`; server sends `z0, t0, speed` once. It is monotonic, smoothed, within 0.6% of local clock rate (C: [docs source](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/Workspace.yaml)). Error is reportedly a few ms to ~50 ms ([users](https://devforum.roblox.com/t/about-how-accurate-is-getservertimenow/3926695)); at 40 studs/s, 50 ms = 2 studs. So replicate riders **in wave coordinates**, not world positions.

## Others
- "Barreling wave" threads: [The Surfing Experience](https://devforum.roblox.com/t/roblox-barreling-ocean-wave-feeback/4460622) (EditableMesh, about a year's work, lag replicating through remotes, no fps figures); [mesh deformation](https://devforum.roblox.com/t/help-making-barreling-wave-using-mesh-deformation/3848509), [recreate](https://devforum.roblox.com/t/does-anyone-know-how-i-could-recreate-this-barreling-wave-system-from-this-post/3707514), [EditableMesh waves](https://devforum.roblox.com/t/wondering-how-i-could-create-this-surfing-wave-system-using-editable-meshes/3681761) (questions, no working barrel). Also [Free Surf](https://www.roblox.com/games/73131242494513), technique unknown.
- Kiel's reference is **likely** [Surf Giant Wave](https://www.roblox.com/games/103768140718781/Surf-Giant-Wave) (Rampit Studio): a [fan wiki](https://surfgiantwave.wiki/) describes an "IN THE TUBE" timer and turquoise wave. The official page mentions neither; its technique is unknown.

## Try in Studio first (about 10 minutes each, after import)
1. **Texture on a curled mesh:** import the barrel piece; add Textures on Right, Top, Bottom; tween offsets. Pass: no missing patches, seams or bad stretching from the ride camera.
2. **Phone:** private publish, full wave + layers + emitters, camera in the barrel; compare frame time on/off.
3. **Beam fallback and trail:** 12 Beams on formula points, moving; check twisting and sorting.
4. **Import:** vertex colours, scale 460, seams, LOD.
5. **Decal.UVOffset** on the same mesh, in the live client on a phone: does it follow UVs?
6. **Two clients:** compare anchor positions.

## Needed from Kiel
About **8 uploads**, under the experience owner's account: 4 meshes, 1 flow tile, 1 Beam strip, 1 foam/spray sprite, 1 test or spare. Plus 10 minutes with a real phone. No ID-gated API needed.

Tested since, with corrections: [[Realistic water test in Studio]].
