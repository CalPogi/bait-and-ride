# Sound

What the game sounds like and where it lives. In code since 2026-12-27 with a first pick of recordings. Kiel said "put them in" (2026-12-28) and will judge them while playing. In Studio since 2026-12-28 (saved version 210, not published), with volumes set from measurements, not by ear.

- **Source:** real recordings from Roblox's own audio library. Nothing generated ([[Decisions]], 2026-12-27) and nothing uploaded. Kiel hears each one before it goes in. Effects are by Pro Sound Effects, music and win sounds by APM; both are free to use in Roblox games. Search them at `apis.roblox.com/toolbox-service/v1/marketplace/3?keyword=…&creatorTargetId=…&creatorType=1` (Pro Sound Effects 7462895450, APM 7462718749), details at `…/items/details?assetIds=`. Avoid the Distrokid music: some of it looks machine-made.
- **The list:** `client/Sounds.luau`, the asset ids, volume and pitch wander of each sound. No id means silent. `takes` cuts a single recording (`from`, `to`) or evens it out (`level`).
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
- One picture, one sound: the catch card is a page, so it plays `open` and nothing else.
- Coins won in a draw are paid at once, before the reveal, so they stay quiet: the sound would give the prize away.

## Loudness (measured 2026-12-28)
- `Sound.PlaybackLoudness` (0 to 1000) ignores `Volume`, so what is heard is loudness × volume × the group's volume. Volumes over 1 are for quiet recordings.
- Short sounds need fine sampling: Studio gave about 15 samples a second, which missed the peak of clicks. Playing at `PlaybackSpeed` 0.2 fixed that.
- Loudness of the recordings, before volume: calm songs average 94 to 189, ride songs 213 to 252, sea 52, waterfall 143, campfire 6. Peaks of effects run from 16 (`coins`) to 791 (one `ramp`).
- Aimed for, as peak × volume before the group: buttons and pages 50 to 65, coins, buying and casting 75 to 125, hits and pulls 100 to 180, leap out of the water, burst and win sounds 180 to 250. Music averages about 40 (calm) and 60 (ride) before its group.
- Silence or a weak start was cut from 26 recordings, up to 4.6 s (`draw-open`). All 60 recordings loaded.

## Learned
- `PreloadAsync` alone is not enough: a recording that no live Sound holds is let go, and its next play starts about 0.5 s late. `Audio.fetch` keeps one voice per effect.
- `Play()` on a playing Sound restarts it but does not fire `Played`, so a log of `Played` misses repeats.
- The sound work costs about 0.02 ms a frame.
- Not heard in a test yet: `smash`, `bump`, `away`, and `win-medium` after a Rare or Epic catch.

Related: [[UI motion]], [[Gameplay in the game]], [[Ride and catch]]
