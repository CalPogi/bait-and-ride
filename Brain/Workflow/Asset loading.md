# Asset loading

What a player has to download, and in which order. Code: `Controllers/Preload.luau`, `FishModel.fetch`, `Kit.retryImage`.

## What was slow (found in the code, 2026-12-27; not timed yet)
- On joining, `init.client.luau` asked for all 336 page pictures at once (43.6 megapixels), in no order. The HUD uses about 25 of them. The HUD, the map and the fish waited in the same queue.
- The item icons (129 in `Layers`, more in `Icons`) were never fetched early, so the Bag and the Index filled in one by one.
- Tank fish were shown before their picture had arrived, so they were grey first.
- `Kit.retryImage` blanked and restarted a picture that was still on its way after 2 seconds.

## Order now
1. The interface that is up, before and after the profile arrives.
2. The map's texture sheets (few, shared by nearly every model).
3. Fish in the player's own tank. Any tank fish shows only once its mesh and picture are here, or after 10 seconds.
4. Page art, then item icons, 12 at a time. A short queue means a page opened meanwhile gets its own pictures next.
5. Anything that failed, once more.

The fish on the line is fetched during the fight (`FishModel.preload`).

## Rules
- Never hand `PreloadAsync` everything at once, and never call it once per picture in a loop that waits: one is a jam, the other goes one at a time ([forum](https://devforum.roblox.com/t/preloadasync-taking-forever-despite-each-image-only-being-10kb/4552060)).
- Text ids work for pictures only. For a mesh, pass the MeshPart ([forum](https://devforum.roblox.com/t/contentproviderpreloadasync-has-an-extremely-high-failure-rate-when-using-content-strings/2660912)).
- `SurfaceAppearance` can't be preloaded; use `TextureID` ([Roblox docs](https://create.roblox.com/docs/reference/engine/classes/ContentProvider)).
- Roblox advises 512 px or less for most pictures and streaming for large maps ([Roblox docs](https://create.roblox.com/docs/projects/performance-optimization/load-times)). Whether streaming is on in our place is not checked yet.

## Measuring
In Studio, `[Preload] ... ready after N s` lines in the output give the time of each step. Studio keeps downloads on disk, so only the first run after clearing that cache shows what a new player sees.
