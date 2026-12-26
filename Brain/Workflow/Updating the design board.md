# Updating the design board

The board is the design canvas linked in [[Bait & Ride]]. It must show what is in the game now, so refresh a frame when its part of the game changes.

- **Check against the data, not memory.** Fish names, rarities and counts come from `game/src/shared/Data/Fish.luau`, gear from `Gear.luau`, offers from `Store.luau`, weather from `Weather.luau`.
- **Rosters (3.1 to 3.3) use the game's own icons** in `assets/art/icons/<fish id>.png`. When a fish icon is redrawn (see [[Off-style assets]]), redo its roster. On 2026-12-26 they still had the art from before the redraw.
- **Prefer real screenshots** for the HUD, prompts and plaza, and pictures of the current map for section 2.
- **Keep replaced work, but label it.** The first World row (2.1 to 2.5) says "old version (replaced)".
- **Read the layout file again right before saving.** Other work edits the same board, such as section 6 with the 3D fish.

Still old as of 2026-12-26: 1.2 to 1.5 (bite, tow, jump, catch). They need in-game captures.
