# Asset loading

What a player has to download, and in which order. Code: `Controllers/Preload.luau`, `FishModel.fetch`, `Kit.retryImage`.

## What was slow (found in the code, 2026-12-27)
- On joining, `init.client.luau` asked for all 336 page pictures at once (43.6 megapixels), in no order. The HUD uses about 25 of them. The HUD, the map and the fish waited in the same queue.
- The item icons (129 in `Layers`, more in `Icons`) were never fetched early, so the Bag and the Index filled in one by one.
- Tank fish were shown before their picture had arrived, so they were grey first.
- `Kit.retryImage` blanked and restarted a picture that was still on its way after 2 seconds.

## Order now
1. The island picker (it opens on every visit, since a plot is kept only until you leave) and the HUD.
2. The map's texture sheets (few, shared by nearly every model).
3. Fish in the player's own tank. Any tank fish shows only once its mesh and picture are here, or after 20 seconds. A fish picture that fails is asked for up to 4 times (`FishModel.fetch`).
4. Page art, then item icons, 12 at a time. A short queue means a page opened meanwhile gets its own pictures next.
5. Anything that failed, once more.

The fish on the line is fetched during the fight (`FishModel.preload`).

## Rules
- Never hand `PreloadAsync` everything at once, and never call it once per picture in a loop that waits: one is a jam, the other goes one at a time ([forum](https://devforum.roblox.com/t/preloadasync-taking-forever-despite-each-image-only-being-10kb/4552060)).
- Pass pictures as ImageLabels, never as text ids. Tested in Studio 2026-12-27: with text ids `PreloadAsync` returned in 0.1 to 0.3 s and called all 20 pictures a failure while they were still loading; with ImageLabels it waited 1.1 to 1.3 s and all 20 succeeded.
- Roblox never loads a picture with `ImageTransparency` 1. To fade one in, start at 0.99. Tested 2026-12-28: at 1 nothing in 5 s, at 0.99 in 0.5 s.
- Map shapes near the player are asked for all at once: 17 batches of 12, one after the other, took 13 s; 291 shapes at once took 0.7 s (on disk already, 2026-12-28).
- The engine error "No asset content representation found" does not mean a fish has no picture: tiger-shark, sawfish and phoenix-fish log it and still show theirs. All 66 fish loaded (2026-12-28).
- For a mesh, pass the MeshPart ([forum](https://devforum.roblox.com/t/contentproviderpreloadasync-has-an-extremely-high-failure-rate-when-using-content-strings/2660912)).
- `SurfaceAppearance` can't be preloaded; use `TextureID` ([Roblox docs](https://create.roblox.com/docs/reference/engine/classes/ContentProvider)).
- Roblox advises 512 px or less for most pictures and streaming for large maps ([Roblox docs](https://create.roblox.com/docs/projects/performance-optimization/load-times)). Streaming is on in our place: min radius 128, target 600 (2026-12-27).

## Measuring
In Studio, `[Preload] ... ready after N s` lines in the output give the time of each step. Studio keeps downloads on disk, so only the first run after clearing that cache shows what a new player sees.

Timed in Studio with a warm cache (2026-12-27, two runs each way):
- Opening a page for the first time took 0.5 to 1.6 s before and 0.6 to 1.3 s after: no clear gain. A fully preloaded page that had not been shown yet still took about 1 s; a page shown before took about 0.05 s.
- The first page after joining (the island picker), all pictures in, three runs each, version 186 with the new map: new order 4.10, 3.34, 4.66 s (average 4.0), old code 4.64, 4.61, 4.34 s (average 4.5). The runs overlap: not slower, but not a proven gain.
- The first version (c7e471b) had made that page slower (7.5 and 7.0 s against 4.0 and 5.7). Asking for the picker's art before anything else (38a083e) came after that.
- Not measured: a new player with an empty cache or a slow connection.
- `GetAssetFetchStatus` can say Failure for a picture that is on the screen, so time pages with `IsLoaded` on the visible pictures. `load_probe.luau` does this for the first page and prints when it opened and when its last picture came in.
