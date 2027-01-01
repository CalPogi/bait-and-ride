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

## The game's own sea modules, first run (2027-01-01)

`game/src/client/Sea` in an empty place (`tools/sea/test-place.py`), on the same laptop, graphics Automatic. It ran with no script errors. Pictures: `tools/studio-tests/water/shots/sea-*.jpg`, all from commit e5eaf03.

| | dock | ride |
|---|---|---|
| frames a second | 52 | 55 |
| slowest frame in 15 s | 47 ms | 46 ms |
| script a frame (SeaMs) | 2.2 ms | 2.6 ms |
| triangles, draw calls | 4,896, 12 | 4,187, 17 |
| memory, whole client | 612 MB | 708 MB |

**Unreliable:** the Bait & Ride window was open and in Play, and free memory was not read at the time. Memory swung between 510 and 637 MB over 40 s without growing. From Play to ready: 3.3 and 4.6 s on two runs.

Learned:
- **Painted water must face away from Roblox's sun.** Its normals all point away from the sun (`Sheet.AWAY`), so the sun lays no grey-purple sheen on navy and the islands can keep a proper sun. It also saves sending normals every frame.
- **Roblox hides a mesh by the box it had when it was made.** Far pieces raised later vanished now and then; built at full height they stayed.
- **The far edge is raised to the camera's height inside the haze** (`SeaShape.rim`), so it lies on the horizon from any height.
- Two pictures side by side need the same dark tone where they meet, and the bright gaps must close over a few columns before it. Then no line shows.

Still wrong:
- **Calm to ride was a visible jump** (`sea-dock.jpg`, `sea-swap.jpg`), mostly because the test started the wave at full size. Since 3b1ba01 the wave grows out of the calm sea: at size 0 its sheet has the calm sea's shape (within 2.3 studs near the player), colour and ripple pattern. Checked offline only, not in Studio; always start and end a ride at size 0.
- The board and its trail sank at the foot of the wave while it fades (`sea-19.jpg`). By the numbers the ride was up to 0.7 studs off the drawn water, 1.3 while it fades. `SeaShape.skin` now follows the drawn points; not run in Studio yet.
- In the tube the foam streaks also cross the clear stretch, so "stay between" is hard to read at seconds 9 and 13.
- From high up the foam repeats in a grid and the haze is a flat grey band. Glitter is blue-white, the film's is warm.

## Second look: closer to the film (2027-01-01)
Kiel on the first version in the game: "still aint the same", "not even the same". Measured against whole-catch-4.mp4, then tuned outside Studio with `tools/studio-tests/water/preview-calm.py` and `preview-ride.py`, which draw the game's own `Calm.luau` and `Wave.luau` (the picture of the old calm sea matched Studio's).
- New pictures (`tex3.py`): finer, softer ripples and patches of white lace on the open water, which now repeats after 160 studs. The tube's wall is nearly smooth navy.
- Green reaches far down the face. It goes over into navy in fourteen small steps (levels a to n, all drawn from `look0`), chosen from a wider patch than the colours, so no straight-edged patches show.
- The water fades into a cool haze, warm towards the sun; fog runs from 40 to 1600 studs.
- Cannot be reached: ripples that bend the light one by one, as the film's shader does. Ours are painted, so close to the camera they stay softer, and the sun's path glitters less finely.
- Not run in Studio yet.

## Third look: how the wave moves (2027-01-01, drawn outside Studio only)
Kiel: "simulate a real wave bruh". Changed, and looked at from the side with `tools/studio-tests/water/preview-side.py`:
- The wave first rises as a low swell of full width, and only then throws its lip. Before, a tiny finished curl grew like a balloon (`SeaShape.swelling`).
- It starts breaking about 400 studs behind the rider, and the break catches up by 5 s after the wave has come in (`SeaShape.breakAt(z, pull, since)`).
- The crest's high and low places stay where they are in the sea, and the rider passes them.
- The lip falls unevenly and the white water churns (`SeaShape.lip`, `SeaShape.churn`). `SeaShape.skin` and `Wave.fill` both use them, so the board stays on the water.
- Colours after the film's formula: green only from about 0.56 of the height up, a smooth navy face without foam lace, hardly any glitter on the steep face. The green down to the foot of the "second look" came from comparing with one frame where the camera is high on the wall (0:28.5); at 0:25 and 0:34 the face is navy.

## The calculated wave fitted in (2027-01-01, drawn outside Studio only)
`WaveSkin.luau` now comes from the solved water equations (`tools/sea/breaking.py`, `tools/sea/skin.py`). What fitting it in taught:
- The lip's edge (k = 8) must be measured along the water from a fixed end, not from the highest point: that point jumps when the lip forms, and the edge then showed a spike.
- Columns belong where the water bends. Spaced evenly, the hollow of the tube had visible corners.
- `s` (the rider's height on the wall) goes in even steps along the water (`SeaShape.toK`, and `toS` back), or the board is thrown up to 30 studs in a thirtieth of a second. Now at most 9.0 (`surfing_look.luau`).
- The break moves from -20 (open wall) to 105 (tube) nearly evenly with the pull, and has caught up with the rider 3 s after the ride begins.
- Foam and ripples hang on the water itself (`LABEL`), so they are drawn up the face with it.
- From the Studio pictures of ffe79b4: the sun's glitter is now a strip under the sun, and far water has no foam lace.
- What looked like white lace with dark holes all over the wave was not foam: where lace had been thinned out, the bright base showed without its dark ripples. So the ripples are kept apart (`lookR`) and come out under the lace.
- Steps a to n of the water's picture: a to e take the lace away, f to n go to green. In front of the big wave the lace goes in five steps while the wave grows (`Sheet.bare`); around the dock it lies close by and mostly to the left, as in the film.
- All pictures now cover 40 studs. At 160 and 80 the water right in front of the camera was a blur, or a flat plane (the end of the catch).
- On the open wall the rider is 3 studs behind the break (`OPEN` in `SeaShape.luau`), and `s` ends where the upright face tips over into the shelf under the crest. There the crest climbs the screen at 50 to 70 degrees low on the wall and about 25 high on it (film: 35 to 55). At 36 studs ahead the face is a slope of 35 degrees and the crest showed at 20.
- From the Studio pictures of d8d4728: pictures made in a script have no smaller copies for the distance, so far water turns to grey grain. From 200 studs on we use pictures averaged beforehand (`Pictures.FAR`).
- Ripples are dark water with few, fine, bright points. An evenly bright picture makes the face grey. On the wave they are turned to lie along the crest (upper case steps).
- The green steps showed as straight edges on the face. Each point's colour now makes up for the difference between its picture's step and the green it should have (`Pictures.level`), so the average colour runs on smoothly. Nine steps are needed: with four the edges show again, in the ripples' strength.
- The sun's path is as narrow as the sun at the horizon, and wider close by. The calm grid leans so that its finest columns run out below the sun, and the averaged far pictures are thin (`Pictures.THIN`), or they dim the path.
- The grey water close by was Roblox's own sheen, where the meshes' normals point away from the camera. Roblox keeps one normal a point in the copy; all of them now turn with the camera (`Sheet.look`).
- The points' own colours come out at about three quarters, only the picture glows (measured against the drawings, not documented by Roblox). So white sun points and the white sun path are in the pictures: `p`, `q`, `r` below the sun (`Pictures.sunny`), and a few points in `E` to `N`. `draw.py` now dims the same way.
- Close to the camera the water hardly shows the sky (`Sheet.light`), or it turns grey.
- The calm sea shows first, the big wave is made after it. `Sea.ready` means that both are there.
- Spray in the tube's mouth stays thin and short, and is cleared before the camera gets out, or the picture goes white.
- `tools/studio-tests/water/draw.py` draws previews with the same pictures, and without smaller copies, as Studio does. Numbers by the dock against the film still need a Studio picture: the preview leaves out fog and Studio's light.
- From the Studio pictures of c9126e6 (not seen in Studio again yet): the green was a flat turquoise. It now has big dark patches with ragged edges (`Pictures.BLOTS`), painted into `F` to `N`, so they flow with the water and cost nothing per frame. The bright green keeps to just below the crest. The tube's streaks came out as even lines because the wall stretches its picture upwards: `T` is now torn sheets with navy between them.
- `tools/studio-tests/water_picture.luau` runs the game's own `Pictures.water` outside Studio. Compare it with `draw.py` after every change to either: a swapped sign in one of them did not show in the previews.
- Speed (2027-01-01). In Studio on the laptop, working out the sea took about 8 to 10 ms a frame, on calm water too; hiding the map, the spray, the HUD or the sea itself gained little (`tools/studio-tests/sea_cost.luau`). Now only the near part (170 studs round the camera, 250 ahead on the wave) is worked out every frame; ahead, behind and the sides take turns, and what lies behind the camera waits until someone looks (`Sheet.near`, `begin`, `range`). Far pieces of the wave stay where they were until their turn, or their ripples would slide to and fro.
- Outside Studio (`tools/studio-tests/sea_bench.luau`, script time only): calm 2.8 to 1.3 ms looking out to sea, wave 4.3 to 2.3 ms; less than half the values handed to Roblox. The edge between near and far is off by at most 1.5 pixels. Not measured in Studio yet.
- From the Studio pictures of 9bb0435: the patches came out as hard streaks that ran to one point. The film's green is almost even (5 to 10 levels of grain, ours had 15 to 25), with soft clouds. So the ripples fade further in the green (`tint`), the clouds are softer and half as long along the wave, and the green ends about halfway down.

## The light sea, for weak phones and PCs (2027-01-01, checked outside Studio only)
Kiel: "I want it to be able to play at low end phones and laptops or pcs". The approved full sea has not changed: outside Studio its points, colours and the pictures compared are the same to the last digit. What a real weak device does with either is not measured.

| | Full | Light |
|---|---|---|
| Points, calm / wave | 57 x 57 / 98 x 50 | 31 x 31 / 37 x 27 |
| Meshes | 108, was 203 | 61 (calm 22, wave 38, wake 1) |
| Editable pictures | 36 MB | about 6 MB |
| Script a frame, not compiled, calm / wave | 1.4 / 2.5 ms | 0.44 / 0.69 ms |
| Values handed to Roblox a frame, calm / wave | 4,264 / 8,485 | 1,251 / 2,289 |

- `Sea.start(true)` makes it. `Sea.lighter()` swaps to it while playing: it waits for a running catch, gives the big wave and its pictures back first, then makes the light calm sea, then the light wave. A catch that begins meanwhile is on flat water.
- `Sea.save(0 to 2)`: needs no rebuild. From 1 on the far parts and the near colours come half as often, at 2 the near water of the calm sea moves every second frame. The wave by the rider always moves every frame.
- The light wave keeps some rows and columns of the same calculated wave (`tools/sea/light.py` picks them, `shared/Data/WaveLight.luau`). `SeaShape.use` takes the same ones, so the board stands on what is drawn.
- Its pictures are half as wide, and one stands for two or three of the full ones (`Pictures.pick`). The far pictures, the sky and the board's trail are the same.
- From high places both seas showed a pale strip with a straight top: the haze is complete at 1,600 studs, which from the lookout lies well below the horizon. From cameras 25 to 45 studs up and higher, the calm sea now rises to the camera's height between 900 and 1,600 studs (`rise` in `Sea/Calm`). Not on the wave: its far cells are so large that the rise shows as a step.
- At a low automatic graphics level Studio left out some far pieces of the full sea, which made hills and valleys in the raised horizon. So the full calm sea also ends at about 1,900 studs now and its far pieces are as large as they can be (63 to 36 meshes; the wave's 139 to 71). Whether Roblox keeps drawing the larger ones has to be seen in Studio.
- The sun's path beside the wave was weak because the cells there were up to 800 studs wide. Full sea only: ahead, the flat columns now bend so that they run out below the sun (`bent` in `Sea/Wave`), and a brighter picture `v` lies there beyond 260 studs. Paid for by leaving out the rows beyond the haze. The horizon in the ride is level now.
- White water where the camera looks back at the dock: the calm sea's lace lies around the camera, so there is more of it on the side towards the island (`back` in `Sea/Calm`).
- Fewer meshes (123 to 61): the light sea ends at about 1,900 studs, because the haze is complete at 1,600; it has two far parts instead of three (`split` in `Sheet.near`); and each mesh takes as many cells of its picture as fit in 1,950 studs (`packed`). Drawing all far water with one picture would save only 3 more, but leaves flat patches with a hard edge.
- Checks: `sea_light_test.luau` (the swap, and that the old meshes and pictures are gone), `sea_bench.luau` (time), `surfing_look.luau light` (the ride). `SEA_LIGHT=1` in front of `preview-*.py` draws it.
- Kiel's idea (2027-01-01): hardly any wave where the mist hides it. Behind the landing the light wave keeps 6 rows of points, the full one 32, and no foam further out. Its mist there has 32 instead of 55 puffs a second, larger and denser. The full sea is as before.
