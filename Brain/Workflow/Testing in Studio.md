# Testing in Studio

The user wants all testing done **through the Roblox Studio MCP**, never by clicking on their screen.

## Push code
- `rojo serve` only connects in Edit mode, and it sometimes crashes.
- Fallback push scripts are in the scratchpad: `push-all.ps1` writes `push-all.luau`, which sets every ModuleScript's Source. Run it in Edit mode with `run.ps1 -Steps stop, lua:Edit:push-all.luau, play`.
- `tools/studio-tests/push.ps1 -Studio <id> <files>` sets the Source of the given scripts (Edit mode only). The Studio id changes at every launch. It does not cover `init.client.luau`.
- From a script, give `push.ps1` its files as an array (`[string[]]$f = ...; push.ps1 @f -Studio <id>`). One string with all names makes junk folders in the place. (2027-01-02)
- Lint before pushing: `stylua src; selene src` (in `game/`). Both must be clean.

## Open screens in Play
`PlayerGui.Screens.TestOpen:Invoke(name, args)` is a Studio-only hook. `""` closes the open screen.

## Visual checks
- `tools/studio-tests/capture-screens.ps1 -Studio <id> -Out <folder>` opens and saves every canvas screen in Play. Compare each with `assets/art/ui/layers/_mock-<name>.png`.
- Capture with `screen_capture`, then zoom 2–3× with `crop.ps1` (scratchpad).
- Look at corners, borders, seams, text wraps and glyphs. The user notices single pixels.
- Compare each screen with its board on the canvas (`#artboard-UiXxx`).

## Gotchas
- `ScaleType.Slice` on our bars crops them and leaves a seam. `Canvas.capped` draws three pieces instead, with the middle reaching 2 px under both ends; without that overlap a hairline shows.
- Studio's own graphics level can drop to 1 to 4 on the laptop, which hides ripple maps and sun glitter. To raise it for a shot, set `settings().Rendering.QualityLevel`; to put it back, call `StudioDeviceSimulatorService:SetSimulatorControlAsync("Performance", "graphics-mode", "Selected device")`. Writing Automatic alone is undone within a second. (2027-01-01)
- Scripts sent through the MCP must escape non-ASCII characters (`tools/ui-match/mcp.ps1` does). Otherwise symbols such as the infinity sign arrive garbled.
- New mock art: add it to `tools/ui-match/layer-paths.txt`, then `make-layers.ps1 -Prepare`, `upload.ps1`, `make-layers.ps1 -Lua`.
- PowerShell 5: read files with `[IO.File]::ReadAllText`, not `Get-Content -Raw`.
- Roblox downsizes images over 1024 px. The 9-slice uses SliceCenter (170,163,847,463) at SliceScale 0.63.
- A UIGradient multiplies BackgroundColor3, so set the base to white.
- FredokaOne and Gotham have no "✓" glyph. Use `Kit.check`.
- UIGridLayout can't centre a partial last row. Build rows instead.
- UIGridLayout rounds its cells, so a row that exactly fills its frame can wrap at some panel scales (Draws' three cards ran off the panel). Place such cards by Position and Size. (2026-12-28)
- `UITextSizeConstraint.MinTextSize` counts real screen px, after UIScale: a floor of 12 cuts words off on a phone. Check every tab at phone size. (2026-12-28)
- ClipsDescendants ignores UICorner, so round the inner bands themselves.

- A ScrollingFrame's `CanvasSize` in Scale counts from its parent's size, not its own. Scroll every list to its end in a check. (2027-01-02)
- `TestPilot` has to be set on the client, and a click or key of yours clears it. (2027-01-02)
- Never `require` `Ui/Router` from the tool: it loads a second copy, whose window then covers every picture. `PlayerGui.Screens.TestOpen` is there from the start. (2027-01-02)
- Before a test catch as a new player, press "Skip tutorial" on the dock. With the guide only hidden, its lesson holds the ride still while reeling. (2027-01-02)
- To lose a ride on hearts: set `TestRarity` to Rare on the server, let `TestPilot` reel, then hold D once the player is over 120 studs out. Letting go of the keys on a Common's wave still caught the fish. (2027-01-02)

## Clicking and phone sizes
- `user_mouse_input` counts y from below Roblox's top bar: subtract 58 from the y seen in a screenshot.
- For a phone, set the device in Edit mode with `StudioDeviceSimulatorService:SetDeviceAsync`, then start Play. Call `StopSimulationAsync` afterwards.
- When Windows shows the screen at 125%, also divide by 1.25: x = shot x / 1.25, y = shot y / 1.25 - 58. (2026-12-27)
- In the device simulator the mouse tool adds the notch: on an iPhone 17 Pro click at AbsolutePosition + (62, 20), on an iPhone 7 at AbsolutePosition itself. Log `InputBegan` once to check. (2026-12-28)
- Captures in the device simulator leave out Roblox's own buttons. Read `GuiService.TopbarInset` to see what they cover. (2026-12-28)
- To turn the camera in a test, set `CameraType` to Scriptable within the same script: the default camera overrides a `CFrame` you set. The tool puts the type back when the script ends. (2026-12-28)
- The first-time tutorial hides the Fishing spot card: with `TestSave` on, rename and disable `PlayerGui.Tutorial` before testing the card. (2026-12-28)
- `make-layers.ps1 -Lua` drops `bw-wave` and `ui-ribbon` when their PNGs are not in `assets/art/icons`: check the diff of `Ui/Layers.luau` and put them back. (2026-12-28)
- A full-screen ScreenGui is still cut at a phone's safe area: set `ClipToDeviceSafeArea = false` when its lights should run on under the notch. (2026-12-28)
- Draws, quickly: `TestSave` on, Play, then on the server `TestProfile:Invoke("pearls", 5000)` and `TestProfile:Invoke("drawPity", { rods = 59 })`; the next ×1 is a sure Legendary or Mythic. Record with `video_capture` and cut frames with ffmpeg, as a pull is shorter than two captures. (2026-12-28)
- A minimised Studio window draws no 3D, only the UI on black. Restore it without giving it focus. (2026-12-27)
- `execute_luau` that is still running while the ride takes or returns the camera puts `CameraType` back to what it was. Only run quick scripts then. (2026-12-27)
- A recording stops at about 30 seconds, so record a long catch in two parts. (2026-12-27)
- Someone may be playing in the same Studio window: when the character moves by itself, wait and ask before stopping Play. (2026-12-27)
- With no `CastZone` part in the place, a click on the hotbar's spot casts. Add a temporary client-side one far away to test the hotbar.

## Measuring lag
- Frame rate read through the MCP is not reliable: Studio slows down when its window is not in front, and most of the frame is then `Present`. Compare script time instead, with LibMP (`rbx-perf-profiling` skill): `Script_Client` and `$namecall` on the main thread.
- 2026-12-26: `Script_Client` went from 5.7 ms to 1.5 ms a frame after `Bobbing` stopped moving all 94 boats and buoys. The laptop had 0.8 GB of its 7.7 GB memory free during the test, which slows Studio on its own.
- 2026-12-27, a Legendary ride on the laptop, in Studio: `Script_Client` 3.0 to 4.4 ms a frame (0.5 ms on the dock), `$namecall` 1.7 to 2.8 ms (0.5 ms). The whole frame was 39 to 51 ms (25 ms on the dock); about half is `Present`, waiting for the graphics card. Turn capture on again before each LibMP snapshot, or it can come back empty.
- 2027-01-02, new play screen on the dock, desktop: `Script_Client` 0.85 ms a frame, `$namecall` 0.67 ms. Opening a page, median of 5: Index 80 ms (60 fish found), Shop 32, Rebirth 23, Store 19, Settings 18, Bag 16, Daily 15.
- What a part of the picture costs: `tools/studio-tests/frame_cost.luau` takes the water web, the dark outlines and the spray away in turn, on the dock and in a ride, and compares. Nothing of it is in the game.
- Frame times of two Plays cannot be compared: the same thing measured 3 to 10 ms apart. Build all variants in one Play, switch between them in random order, and compare with none. Fewer draw calls is not always faster: look at triangles too. (2026-12-28)
- The console warning `203785492 … Asset type does not match` is a sound of the Rojo plugin in Studio, not ours. Players never get it.
- A minimised Studio window draws the UI on black, without the 3D world. Restore it behind the other windows (`ShowWindow` 4, then `SetWindowPos` to the bottom without activating). (2026-12-28)
- `MoveTo` walks in a straight line and gives up after 8 seconds: add waypoints round corners, and log the height, or a fall into the water looks like a blocked path.
- `Humanoid:Move` from `execute_luau` does nothing in play (the default controls override it every frame): push against walls with `MoveTo`.
- A playtest started right after a stop sometimes does not start, though the tool says "Game Started". Wait about 10 seconds and check the mode.
- Never set a seated character's CFrame: it drags the anchored Seat along. Get up first (Space through `user_keyboard_input`; a scripted `Jump` is overridden).
- Do not teleport a character into a solid, such as a bench: it is thrown out sideways, even over a rope, and looks like a hole in the rail.
- The plaza deck runs round a pool. From the plaza (0, 48) to the lookout: (31, 48), (31, -22), (62, -22.5), (65, -30), (64.5, -65), (62, -69), (44, -69), (40, -64), (16, -62), (0, -68).

- `tools/studio-tests/loop_test.luau` is out of date: stand on your own island's line first, and the client gives up rides it did not start itself. (2027-01-01)

## Testing with the real save
- Best: set the workspace attribute `TestSave` in Edit mode before Play. It plays as a new player and saves nothing. Check that coins and bag start at 0, and remove it before saving the place. (2026-12-27)
- Without it Studio loads and saves the real profile. Before a test catch, copy the `Profile` remote's table; afterwards set the changed fields back with `ServerStorage.TestProfile:Invoke(field, value)` on the server, then compare. (2026-12-27)
- The "Fishing spot" card hides when its place is behind the camera: turn the camera out to sea before calling it missing. (2026-12-27)
- Hiding `PlayerGui.Tutorial` while it still runs can freeze a ride until its 4-minute limit. Hide it before the first cast. (2026-12-28)
- Only one playtest on this laptop at a time: a second Studio window in Play spoils another thread's speed measurements. Ask the coordinator first. (2027-01-01)
- `video_capture` can answer "NoDeviceSupport". `ffmpeg -filter_complex "gfxcapture=hwnd=<Studio window>:max_framerate=30,hwdownload,format=bgra,format=yuv420p"` records the window instead. (2027-01-01)
- Lint does not see a wrong field or a removed one: play one catch after every change to the ride and read the console. (2027-01-01)
- Freezes of 1 to 3 seconds in a playtest: check free memory first. With two Studio windows open the laptop had 89 MB left. (2027-01-01)
- On a phone with a notch, `ViewportSize` leaves the notch out. `GuiService:GetInsetArea(Enum.ScreenInsets.None)` gives the whole glass. (2027-01-01)

- Roblox draws text at 100 px at most, whatever `TextSize` says. For a larger title put a `UIScale` on the label. (2027-01-02)
- After stopping Play, wait about 6 s before `SetDeviceAsync`; sooner, it fails and the test runs at desktop size. Read `GetDeviceAsync` back. (2027-01-02)
- Two players: `StudioTestService:ExecuteMultiplayerTestAsync(2)` from Edit, in `task.spawn`; `EndTest` on its server closes it. (2027-01-02)

## Comparing with the film (2027-01-01)
- The film is code: `tools/mockup/catch/show.js`, `realwater.js`, `patch-kit.py` and `tools/mockup/surf/ride-kit.js`. Read its numbers there instead of judging from pictures. Real film frames: `tools/studio-tests/water/film/`.
- `patch-kit.py` changes the ride's camera after the kit: horizon tilt 0.22, not 0.6 and 0.32. The film draws 30 pictures a second, so its "0.14 a picture" is `exp(-4.5 * dt)`.
- Throw, flight, bite, reeling, pull and ending have the film's camera formulas. The ride got them on this date ([[One whole catch]]).
- The film's spray sizes are half widths; a Roblox particle's or billboard's size is the whole width.
- A `require` from the Studio tool loads its own copy of a module, so `Sea.ready` reads false there. Look for `workspace.Sea` instead.
