# Sound

What the game sounds like and where it lives. In code since 2026-12-27 with a first pick of recordings. Kiel said "put them in" (2026-12-28) and will judge them while playing. Not in Studio yet.

- **Source:** real recordings from Roblox's own audio library. Nothing generated ([[Decisions]], 2026-12-27) and nothing uploaded. Kiel hears each one before it goes in. Effects are by Pro Sound Effects, music and win sounds by APM; both are free to use in Roblox games. Search them at `apis.roblox.com/toolbox-service/v1/marketplace/3?keyword=…&creatorTargetId=…&creatorType=1` (Pro Sound Effects 7462895450, APM 7462718749), details at `…/items/details?assetIds=`. Avoid the Distrokid music: some of it looks machine-made.
- **The list:** `client/Sounds.luau`, one line per sound with its asset ids, volume and pitch wander. No id means silent.
- **Listen:** `https://create.roblox.com/store/asset/<id>`.
- **The player:** `client/Audio.luau`: `play`, `loop`, `place` (in the world) and `music`. Three groups: Music, Ambience, Effects.
- **When:** `Controllers/Soundscape.luau` decides. The catch gives its moments through `Show.onCue`, the ride through the fight's own events. Buttons and pages play theirs in `Ui/Kit`, `Ui/Canvas` and `Ui/Router`, the draw in `Ui/DrawReveal`.

## Music follows the moment
1. Calm on the islands, in menus and while waiting for a bite.
2. Ride music from the hook until the fish gives up.
3. None during the pulls and the catch, so the burst out of the water and the win sound stand alone.

## Rules
- Coins picked up in a row climb half a semitone each.
- The win sound grows with rarity: Common and Uncommon, Rare and Epic, Legendary and up.
- A scene the player skips is not heard.
- Sounds nothing on screen explains are left out: rain and thunder wait until weather can be seen.
- Only the player's own ride is heard, not other riders'.

Related: [[UI motion]], [[Gameplay in the game]], [[Ride and catch]]
