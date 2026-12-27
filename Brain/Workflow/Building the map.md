# Building the map

1. **Look:** `concepts/map/map.html` holds the approved layout, and `concepts/map/targets/map-1.png` the painting to match.
2. **Models:** the piece libraries `tools/forge/lib-hub.js`, `lib-isle.js`, `lib-land.js`, `lib-sea.js` and `lib-yard.js` run in Baku. `tools/forge/layout.js` places them. See [[Painted 3D models]] and `tools/forge/BRIEF.md`.
3. **Export:** `tools/forge/export.js` writes one GLB per group plus `map-data.json`. Baku only writes under `--root`, so pass the output folder as `--root` and the forge folder as `--module_paths`:
   `ba.exe --session me script --root <out> --module_paths <forge> --params '{"tex":".../assets/art/textures","libs":["lib-hub.js","lib-isle.js","lib-land.js","lib-sea.js","lib-yard.js"],"groups":{"fix":[changed pieces],"rest":["*"]},"out":"<out>"}' <forge>/export.js`
4. **Upload only what changed:** put the changed pieces in their own group and upload only that GLB, as one Model asset (`open_cloud_invoke` POST `/assets/v1/assets`, contentType `model/gltf-binary`). Uploads are permanent and go on the user's account. To find what changed, compare the new `map-data.json` with the committed one (triangles and sizes per mesh); band-only changes (same size and triangles) must be added by hand.
5. **Pieces in Studio:** `insert_asset` the model as `KitImport`, then move its MeshParts into `ServerStorage.MapKit` (`tools/map/make-stock.py` fills `tools/map/stock.luau` with every collision kind), replacing the old ones of the same name.
6. **Build:** `python tools/forge/make-build.py <out.luau>`, then `tools/map/run-lua.ps1 -Studio <id> -File <out.luau>`. It replaces `workspace.Map` and the terrain sea every time, so never hand edit inside that folder: change the script.

## Baku
- Install: `irm https://anoma.ly/release/baku/cli/stable/install-ps1 | iex` (open source, github.com/anomalyco/baku). It goes into `%LOCALAPPDATA%\baku`; the exe is `%LOCALAPPDATA%\baku\current\bin\ba.exe`. Docs: `current/skills/baku/SKILL.md`.
- On this laptop PowerShell scripts are disabled, so the user runs the installer; the download is about 317 MB and looks stuck while it runs.
- Pass `--params` from bash, not PowerShell: PowerShell strips the JSON quotes.
- Start with `ba.session.reset`. `wm.read_homefile` is refused.

## Budget
- The whole map was about 0.9 million placed triangles before the 2026-12-20 fixes and about 1.0 million after. Watch pieces placed many times: a 3,000-triangle grass mat placed 36 times costs more than a building. Coral is seen only underwater, so keep it under 900.
- Roblox allows 20,000 triangles per mesh; keep each under 19,500.

## Lessons
- A piece walks only if it has `solids`; mesh collision is off by default. Walk every bridge and stair in a playtest before calling the map done.
- Cliff columns must stay out of stair footprints: `STAIRS` and `stairCap` in `tools/forge/layout.js` cap the rock height along each stair.
- Beams run the texture's vertical axis along their length, and a positive `TextureSpeed` moves the texture from Attachment0 to Attachment1. A beam's width runs along the attachments' secondary axis.
- A newly uploaded image shows as plain colour in Edit mode until it loads; judge beam textures in a playtest.
- The open sea past the inner square needs a sand floor under its water, and the Atmosphere needs `Haze` 0: either one missing draws a dark slate band at the horizon.
- The island tank (`TankReef`) gets its water from the builder: a SmoothPlastic block at 0.8 transparency (Kiel wants it clear; 0.72 paled the fish, 0.86 read as an empty tank) over a flat pale floor. The tank stays empty.
- Export runs its groups in alphabetical order of their names, so a group called `rest` takes every piece before `tank` does. Name the changed-pieces group so it sorts first, such as `a-tank`.
- Fish billboards in a tank show as nothing in an Edit-mode capture until their images load; capture again after a few seconds.
- Split work between builders by file, one owner per file; placement changes all go through the owner of `layout.js`.

Related: [[World map]], [[Testing in Studio]], [[Asset pipeline]], [[Map look audit 2026-12-19]]

- Never stretch a rock piece far off its own proportions: a Cliff block scaled into a tall pillar reads as a box. Build the tall shape from stacked rocks at scale 1 instead (see RimRock in lib-deco.js). (2026-12-21)
- Making the terrain water deeper far out barely changes its colour from above with WaterTransparency 0.55. The sea still reads as one turquoise. (2026-12-21)

## Lessons (2026-12-26)
- Inside the plot loop, give every rotation `yaw+`: a world-space `R()*6` makes plots 2-8 differ from plot 1 even with the same random stream. Check identity by comparing each piece's CFrame relative to the plot's `Isle` part.
- A stretched single rock block streaks the rock row; stack 5-7 stud stones instead (cave walls, tank reef).
- A PointLight's range over 15 tints everything near it; keep coloured lights small and deep inside.

## Lessons (2026-12-26, second pass)
- After adding a path or moving anything, walk it in a playtest: a script that calls `Humanoid:MoveTo` along waypoints and reports where it stops found a lamp in the way to the surf shack that no picture showed. Routes to test: each keeper, the summit, the ring, all eight bridges to the docks.
- Judge a stall from the player's camera (about 9 up and 14 behind the counter), not from eye level: awnings hide heads.
- A wide flat curtain (`VinesHang`) needs a flat cliff behind its whole width; measure the gap to the rock before placing it.
- To find changed pieces, export the committed forge files and the new ones with one `rest` group each and compare the mesh data per name. This catches band-only changes too.
- Render the whole map from walking height with `tools/forge/map-view.js` before an upload.
