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
7. **Cheaper outlines**: they are more than a third of the map's triangles. Far islands could go without, or have them painted on.
8. **More of the smoke trick**: what spray, a flash or a card covers can be rough or paused, like the map behind the fish card.
9. **One budget test for each change**: 30 frames a second on a cheap phone, and no steady growth of memory over ten catches.

Added 2027-01-02, after Kiel asked for a brainstorm (ideas, none measured yet):
- **Outlines**: about 0.59 of the map's 1.5 million triangles. Far islands could do without them, or have the line painted into their picture.
- **Simple far islands**: a rough version far away, the full one up close. Ours or Roblox's SLIM (step 5).
- **The same trick as behind the mist, elsewhere**: whatever spray, flash or blur covers can be rough or paused, such as the map while the fish card is open.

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

## Where the rest of the frame goes (2027-01-01, place version 295, Studio, on the charger)
Measured with Roblox's script profiler (`ScriptProfilerService`) and frame profiler (LibMP), without filming.

- **Most of a frame is `Present`**, handing the finished picture to Windows: 19 of 35 ms on the dock. The graphics card's own work on it was only about 5 ms.
- All scripts: 9.3 ms a frame on the dock (sea 5.1), 14.3 in the ride (sea 7.2, the catch's show 3.0). About 3 ms of both was our own test scripts.
- With the sea's sums and the whole HUD off, and graphics level 1, a frame still took 33 to 34 ms. Studio's automatic graphics level is already about 1 (level 10: 56 ms, level 21: 94 ms).
- During these tests Studio's window was **behind the browser**. The NVIDIA card ran at 210 of 2,100 MHz and the processor at about half its base speed. Whether the game is faster with the window in front is not measured.
- Frames over 75 ms in the ride: in those caught, `Present` was the largest part (24 to 29 ms) and everything else was slower too. No single function, and not memory being cleaned up (0.4 ms a frame).
- Memory after catches 1 to 4: every category of the game stays the same (scripts 298 MB, pictures about 130, map about 125), so no leak was seen. Studio itself holds 5.4 GB on an 8 GB laptop.
- **Slow frames do not lose fish.** The same fight played by the test pilot at 8 to 100 ms a frame is caught every time; a beginner snaps the line in 23 % of fights at 17 ms and 31 % at 100 ms. "It got away" means that nobody steered.

## The lighter sea, before and after (2027-01-01, Studio, no filming, the same programs open)
Typical frame in ms, the average of five catches. Window behind the browser. The laptop itself changes speed between runs (the dock alone ranged from 21 to 42 ms with the same code), so only large differences mean something.

| | dock | ride | the "?" | card |
|---|---|---|---|---|
| version 295 | 37 | 45 | 48 | 43 |
| lighter sea (43f0913) | 36 | 43 | 49 | 43 |
| the same with both repairs below | 29 | 40 | 44 | 37 |

Two faults found in it, both repaired:
- **A thin gap in the far water on the wave.** Far pieces stay put until their turn, and the ones ahead and at the sides had different turns, so one frame of travel opened between them. On the wave those two now go together (`Sheet.joined`): they never differ.
- **The map's flat water showing through the far swell.** It streams out and in again during a ride, back at its old height, and waited up to a minute for its turn to be lowered. Now one point of each block is looked at all the time and a raised block is lowered at once (`risen` in `Sea/init.luau`). Blocks still high between 320 and 640 studs in the ride: at most 9, was 50. None within 320 in the ride. Right after the ride, back at the dock, about 50 blocks stand high for some 5 seconds, was more than 14.

**Finding raised water with lines** (`Sea/Sink.luau`, replaces the single points and the rounds of whole blocks): two lines through the top layer are read each frame, one cell wide and as long as the area. At rest that is 2 reads and about 1,200 cells a frame, against 40 single reads plus up to 4 whole blocks of 1,280 cells. A block is read whole only when a line found high water in it. Checked with `tools/studio-tests/sea_sink_test.luau` on a made-up map that streams in and out.

A line is read again only when the camera has moved 3 to 4 blocks, while high water keeps turning up, or after 10 to 20 seconds (2027-01-01, not in Studio yet). On the made-up map that is 0.09 reads a frame at rest instead of 1; in a ride it stays near one. Water that comes back while the camera stands still is found in 3 to 5 seconds, a thin strip along a shore within 30.

## The light sea in Studio (2027-01-02, Kiel's laptop, window behind the browser)
- **Switching while playing** (`TestSmooth` 0 to 2): ready again within 5 s, 203 meshes become 61, one frame of 118 ms, no errors.
- **Frames per second** at the dock, in the ride, at the "?" and at the card: full sea 39 / 28 / 27 / 28, light sea 35 to 40 / 33 / 37 / 31 to 40. It helps in the ride and the reveal, not on the dock.
- **Our own memory is small**: 14 to 25 MB of Lua on the client, measured by a script inside the game. The 925 MB of LuaHeap that the statistics show belong to Studio. Pictures take about 25 MB less with the light sea.
- **Kiel's laptop goes to the light sea by itself** within the first minute or two. So pictures taken at `TestSmooth` 0 show more than this laptop shows in play.
- **Phone** (emulator, Galaxy A06): starts at level 1 with the light sea, pages show their pictures, a whole catch runs. The emulator still runs on the laptop's processor, so it says nothing about a real phone's speed.
- **Clicking in the emulator through the MCP**: x counts from the left of the whole screen, y starts below the top bar (57 px on the A06). Buttons in the top bar need a negative y.

## Reading the map's water is slow to start, not slow per cell (2027-01-02)
One `ReadVoxelChannels` took about 1 ms on average, for 1,216 studs as for 3,520: the middle one takes 0.1 to 0.4 ms, but one in ten waits 3 ms or more. Two lines a frame cost 3.9 ms on the dock, more than the whole rest of the sea's sums. So count the reads, not the cells. `Sea/Sink.luau` now reads one line a frame, and one every second frame on the light sea. On the dock that is 1.6 ms instead of 3.9. In the ride at most 17 blocks between 320 and 640 studs stand high for a moment, none within 320; after the ride they are down within about 3 s.

Version 305 (full sea, five catches, average ms a frame): dock 32, ride 41, the "?" 45, card 39. Version 295: 37, 45, 48, 43.

## Roblox drops far water when its graphics level falls (2027-01-02)
With the automatic graphics level and few frames per second, Roblox stops drawing far meshes, ours and the islands. Seen from high up (75 studs) the sea raised to the horizon (`rise` in `Sea/Calm.luau`) then shows hills and valleys; with a fixed level 10 it is clean. Larger pieces or a shorter sea at low levels would help. Open.

## The Low graphics switch (Settings)
Draft, 2027-01-02, not in the place yet. The switch puts `Smooth` at its last level for good (everything in the section above), and `client/LowGraphics` also turns off, for that player only: sun shadows (`Lighting.GlobalShadows`), lamp shadows (lamps still shine), bloom, sun rays and depth of field, and particles, fire, smoke and sparkles inside `workspace.Map`, such as the fire pit embers. It leaves the menus' blur, the colour grade, beams (the waterfall is one) and effects that the ride and the sea make themselves, since those already follow `Stage.share` and the sea's own levels. Turning it off puts each thing back as it was.
- Settings are checked by one set of rules on both sides, `shared/SettingsRules`: sliders in 5% steps from 0 to 100%, switches true or false. A save with a missing or broken setting gets that setting's default on join.
- Offline check: `lune run tools/studio-tests/settings_test.luau`.
- Still to see in Studio: shadows and embers going away and coming back, and the frame time with it on.
