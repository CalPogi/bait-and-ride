# Sound

What the game sounds like and where it lives. In code since 2026-12-27 with a first pick of recordings. Kiel said "put them in" (2026-12-28) and will judge them while playing. In Studio since 2026-12-28 (saved version 210, not published), with volumes set from measurements, not by ear.

- **Source:** real recordings from Roblox's own audio library. Nothing generated ([[Decisions]], 2026-12-27) and nothing uploaded. Kiel hears each one before it goes in. Effects are by Pro Sound Effects, music and win sounds by APM; both are free to use in Roblox games. Search them at `apis.roblox.com/toolbox-service/v1/marketplace/3?keyword=…&creatorTargetId=…&creatorType=1` (Pro Sound Effects 7462895450, APM 7462718749), details at `…/items/details?assetIds=`. Avoid the Distrokid music: some of it looks machine-made.
- **The list:** `client/Sounds.luau`, the asset ids, volume and pitch wander of each sound. No id means silent. `takes` cuts a single recording (`from`, `to`) or evens it out (`level`).
- **Listen:** `https://create.roblox.com/store/asset/<id>`.
- **The player:** `client/Audio.luau`: `play`, `loop`, `place` (in the world) and `music`. Three groups: Music, Ambience, Effects.
- **When:** `Controllers/Soundscape.luau` decides. The catch gives its moments through `Show.onCue`, the ride through the fight's own events. Buttons and pages play theirs in `Ui/Kit`, `Ui/Canvas` and `Ui/Router`, the draw in `Ui/DrawReveal`.

## What the catch sounds like (2027-01-02, in Studio since that day, not published)
Kiel: "sfx could be improve as well". The new catch had no sound for the big wave, the tube, white water, most of the pull off the dock, or the splash at the end, and a fall still sounded like a crash into wood. Now:

| Moment | Heard |
|---|---|
| Throw | line running off the reel until the hook lands; a small chime for a perfect cast |
| Reeling | the reel when it comes in, line running out when the fish takes it, thrashing, the rod creaking when the player pulls the wrong way |
| Line goes dead | music stops, two creaks of the dock |
| Pull off the dock | the line cracks tight and the music is back; then what that pull does: heels scraping, a hand on the post, a body on the planks, running steps, skips over the water |
| Wave | a constant roar, deeper and louder for a bigger wave; the board; spray in the turns; fizzing when white water comes close; a tumble in a fall; a heartbeat on the last heart, a chime when one comes back |
| Tube | the lip crashes over, deep hollow water, music and sea dulled as if behind a wall; a blast of spray on the way out |
| Jump | whoosh, water and wind, then a flat slap |
| "?" | everything hushed: wind, churning water, a thump for each of the fish's three kicks, air sucked in, then the burst |
| Catch | the fish flaps, a deep splash down, ticks while the kilos count up, a chime for a record |
| Lost ride | a tumble, the lip crashes down, everything muffled and bubbling while under water, a splash coming up, the fish jumping away |
| Got away | a short clarinet phrase |

- Times of the pulls: `Pulls.hits()` and `Pulls.scrapes()`. What goes on and on: `Show.heard()`. One-offs: `cues()` in `Ride/Show` and the events of the fight.
- `lune run tools/studio-tests/sound_test.luau all` plays whole catches outside Studio and lists what is heard when.
- **Chosen by name and description only.** Volumes are set from measurements, not by ear. Weakest finds: the tube (a flood and a hollow rumble), heels on wood (a log dragged over wood), running steps (thuds on wood), the fish in the "?".

## Music follows the moment
1. Calm on the islands, in menus and while waiting for a bite.
2. Ride music from the hook on, with a gap while the line is dead.
3. None during the "?" and the catch, so the burst out of the water and the win sound stand alone.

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
- 2027-01-02, the new ones: small sounds aim at 50 to 90, hits and pulls 100 to 170, water and crashes 170 to 240, chimes 80 to 120; loops as average x volume: wave and tube 70, hollow 35, wind 30, foam 45, line 35, scrape 50. All 97 recordings loaded.
- The quiet recording of `tumble` (peak 16, 9119679789) is out; it uses `water-hit`'s second recording instead. `creak` is very quiet (peak 8) and plays at volume 9. `scrape-loop` and `boil-loop` are uneven: only their fullest part is looped (4.6 s and 1.6 s).
- Silence or a weak start was cut from 26 recordings, up to 4.6 s (`draw-open`). All 60 recordings loaded.

## Learned
- `PreloadAsync` alone is not enough: a recording that no live Sound holds is let go, and its next play starts about 0.5 s late. `Audio.fetch` keeps one voice per effect.
- `Play()` on a playing Sound restarts it but does not fire `Played`, so a log of `Played` misses repeats.
- The sound work costs about 0.02 ms a frame.
- Played on 2027-01-02: one Common and three Legendary catches won, one snapped line. Not played there: the wipeout (all hearts lost on the wave), `heart-loop`, `thrash`, `away`, `win-medium`, and pulls 2, 4 and 5.
- A new player's tutorial holds the ride even when its ScreenGui is off: press "Skip tutorial" before a test catch. Holding the mouse or a key switches `TestPilot` off.

Related: [[UI motion]], [[Gameplay in the game]], [[Ride and catch]]
