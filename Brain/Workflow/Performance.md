# Performance

What keeps the game smooth, and how to check it. Written 2026-12-28. Everything runs on the player's own device; the server has no loop faster than once a minute.

## What costs the most
The graphics card, not the scripts: about half of a frame on the laptop is `Present` (see [[Testing in Studio]]). The map is 0.9 million triangles and its dark outlines are another 0.59 million.

## What is left out, and when
`Controllers/Detail.luau` hides, for this player only:
- a dark outline whose line is thinner than about half a pixel. The build writes the thickness on each one (attribute `Ink`).
- coral and other things wholly under the sea while the camera is above it: the sea is opaque.
- a piece only a few pixels large.

It counts in pixels, so a phone leaves out more than a monitor. Triangles in front of the camera, from `lune run tools/studio-tests/detail_test.luau` (Roblox's own coarser meshes and the shadows not counted):

| View | Monitor before | Monitor now | Phone before | Phone now |
|---|---|---|---|---|
| Plaza, walking | 764K | 625K | 785K | 475K |
| Main pier | 999K | 688K | 1045K | 588K |
| Island 1, hub behind | 1186K | 699K | 1199K | 641K |
| Far out, looking back | 1299K | 701K | 1311K | 598K |

## The water's web
Drawn as curves it took about 1,800 of the 2,200 draw calls. Since place version 216 it is one uploaded picture, tiled: `assets/art/textures/water/web.png`, id in `ids.json` beside it, made by `tools/world/sheet_web.py`. Never upload it twice. Setting `PICTURE` in `Controllers/Water.luau` to "" brings the curves back.

## Measured in Studio, 2026-12-28
Kiel's laptop, one player, median frame:

| Where | Map drawn as before | Now |
|---|---|---|
| Dock, on the charger | 48.8 ms, 1118K triangles | 41.1 ms, 732K triangles |
| Plaza, on the charger | 41.7 ms | 40.2 ms (within the noise) |

- The picture cut draw calls from about 2,200 to 450. It saved about 4 ms looking out to sea, and nothing measurable on the plaza or looking back from the dock.
- On battery every frame took about twice as long, so compare only runs with the same power. With the HUD, map, sea and characters all hidden, a frame there still took about 84 ms: most of that time was not the game's drawing.
- The two-part catch (three Legendary ones, on the charger): 34.6 ms while reeling and 34.5 ms while being dragged, about 29 frames a second, with 300 to 350 draw calls. Neither the savings nor the water make a measurable difference there (1 to 2 ms, both ways). The game's scripts take about 1.5 ms of it, from one profile.
- Open: `Smooth` stayed at level 0 for 3 minutes on the dock at 35 to 42 ms a frame, though it should go down above 31 ms. It ignores frames while the game's window is in the background, and that was probably so; not proven. Check it with the window in front: the triangle count should drop within half a minute after the loading screen. The levels set by hand work: 607K, 561K and 540K triangles at the spawn.
- Not measured: a phone, two players.

## Devices that cannot keep up
`Controllers/Smooth.luau` measures frames. When the usual frame of 4 seconds is longer than 1/32 s it goes down a level (0, 1, 2), and comes back after a good while under 1/50 s. Lower levels: outlines and tiny things go sooner, the soft glow under the water's web goes, then its faint rim, fewer tanks hold fish and fewer drops fly. Nothing of the ride's rules changes.

## Low end phones, laptops and PCs
Kiel, 2027-01-01: "I want it to be able to play at low end phones and laptops or pcs". About 60% of Roblox's Android players have 2 to 4 GB of memory ([Roblox docs](https://create.roblox.com/docs/performance-optimization/test-on-hardware)), and too much memory closes the game ([docs](https://create.roblox.com/docs/performance-optimization/design)), so frame rate alone is not enough.
- Phones and tablets start at level 1 and go up when they keep up (`Smooth.small`). A frame over 1/20 s goes straight to level 2. Spray follows the level (`Stage.share`).
- Level 0 is the approved look and stays as it is.
- The light sea (`Sea.start(true)`): a third of the points, 6 instead of 36 MB of pictures, about a third of the script time in the offline bench (0.44 / 0.69 ms calm / wave against 1.4 / 2.5). Phones and tablets start with it; any other device gets it once it falls to level 2 (`Controllers/Water`, follow).
- Studio's device emulator says nothing about memory (same docs), so this needs a real phone.

### Plan (2027-01-01)
Most gain first. Nothing here changes the approved look on a device that keeps up.
1. **The sea**, the largest known cost: near water every frame, the rest in turns (43f0913), and a light sea for weak devices, with a simple wave behind the mist (Kiel's idea).
2. **Profile the laptop**: 22 to 39 ms a frame are not in the sea, and not explained yet. Everything below is a guess until then.
3. **Menu pictures**: 295, 60 megapixels, were fetched for everyone after joining. Phones and tablets now get them when a page opens (`Preload`). 76 are larger than the 512 px Roblox advises: make those smaller for small screens, pack the small ones into sheets.
4. **Streaming**: radius 600 now. Try less on phones, and check what pops in.
5. **SLIM** ([docs](https://create.roblox.com/docs/workspace/streaming/slim)): Roblox makes light versions of far models by itself. Only for models that never move, needs Team Create and an upload to Roblox, so Kiel's yes.
6. **Fewer things every frame**: about 20 client scripts run each frame. Sleep while their thing is not on screen; drive slow ones from a timer.
7. **One budget test for each change**: 30 frames a second on a cheap phone, and no steady growth of memory over ten catches.

Roblox itself skips what is outside the picture and what is hidden behind other things ([docs](https://create.roblox.com/docs/performance-optimization/improve)), so more hiding by script brings little.

## Scripts
- Boats and buoys move in one call, only in front of the camera; the 90 lane buoys only during a ride.
- In a ride, a part that is already out of sight is not moved again, and a `Highlight` is on only while its thing shows: each costs a pass over the screen, seen or not.
- Tank fish smaller than about 2 pixels are neither drawn nor posed.
- `--!native` on a client script only helps on Android ([Roblox docs](https://create.roblox.com/docs/luau/native-code-gen)), so it is kept to the files with heavy sums.

## Rules for new work
- A new map piece that is placed many times: few triangles, and no outline when it is a plant or lies flat.
- No shadow on small or flat things ([Roblox docs](https://create.roblox.com/docs/performance-optimization/improve)).
- Set `LocalTransparencyModifier` on map parts only in `Detail`: it would undo yours.

## Checking
- Workspace attribute `TestSmooth` (Studio only): -1 draws everything as before, 0 to 2 fix a level.
- `tools/studio-tests/frame_cost.luau` switches between these in one Play and compares.
- After building the map with an older `build.luau`: run `tools/forge/detail.luau` in Edit mode, then save.

## What the new sea costs (2027-01-01, Kiel's laptop, Studio)
Measured with `tools/studio-tests/sea_cost.luau`: one thing left out at a time, two runs in Studio (two catches, one of them lost early, then three). Middle frame time in ms.

| Left out | Calm, run 1 | Calm, run 2 | Wave, run 1 | Wave, run 2 |
|---|---|---|---|---|
| nothing | 31.3 | 41.8 | 42.0 | 48.9 |
| working out the sea | 22.3 | 31.4 | 34.4 | 38.7 |
| sending the sea's points | 27.1 | 39.8 | 35.4 | 43.9 |
| spray | 30.7 | 44.8 | 39.1 | 52.6 |
| map | 30.9 | 40.6 | 44.6 | 50.6 |

- **Working out the sea is the only thing that clearly counts: about 8 to 10 ms a frame**, on the calm sea as much as on the wave. Hiding the sea, the map, the spray or the HUD changes little.
- Without it frames still take 22 to 39 ms here, so the rest of that time is not in any of these parts.
- The wave rows rest on few frames (17 to 126 each), so differences under 5 ms there mean nothing.
