# Building the map

1. **Look:** `concepts/map/map.html` holds the approved layout. Its numbers are map units; 1 unit = 100/38 studs.
2. **Models:** `tools/map/kit.js` (Saltwind Harbor kit) and `tools/map/custom.js` (our own pieces) run in Baku and write two GLB libraries to `assets/art/models/`, each with a manifest (sizes, centres, collision) and a layout (positions).
3. **Upload:** one Model upload per library, not one per piece. Uploads are permanent and go on the user's account.
4. **Pieces in Studio:** `ServerStorage.MapKit` holds every piece as a MeshPart named like its manifest entry.
5. **Build:** `python tools/map/make-build.py <out.luau>`, then run the result with `execute_luau` in Edit mode. It replaces `workspace.Map` every time, so never hand edit inside that folder: change the script.

## Baku
- `C:/Users/titus/Tools/baku/current/bin/ba.exe --session <name> script file.js`. Docs: `current/skills/baku/SKILL.md`.
- Start with `ba.session.reset`. `wm.read_homefile` is refused.
- The Windows build has no high quality GPU rendering on AMD cards yet; the normal preview renderer is enough for checks.

## Lessons
- A piece walks only if it has `solids`; mesh collision is off by default. Walk every bridge and stair in a playtest before calling the map done.
- Cliff columns must stay out of stair footprints: `STAIRS` and `stairCap` in `tools/forge/layout.js` cap the rock height along each stair.
- Beams run the texture's vertical axis along their length, and a positive `TextureSpeed` moves the texture from Attachment0 to Attachment1. A beam's width runs along the attachments' secondary axis.
- A newly uploaded image shows as plain colour in Edit mode until it loads; judge beam textures in a playtest.

Related: [[World map]], [[Testing in Studio]], [[Asset pipeline]]
