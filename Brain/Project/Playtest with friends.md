# Playtest with friends

Readiness check for Kiel's first playtest with friends, 2026-12-27. Read from the code (`377581a`); the full test followed on 2026-12-28.

## Before inviting anyone
- Maximum players is 8 (Kiel set it, 2026-12-27). There are 8 islands, and a player without an island cannot fish.
- Finish the open Studio turns, then do one full test as a new player.
- Join with a second player and with a phone: both islands, a ride next to a ride, leave and rejoin (coins and fish still there), reset in the middle of a cast.
- Publish. A live server saves for real; Studio playtests without `TestSave` use the same save.

## Fixed for it (needs a look in Studio)
- One "403" error from Roblox turned saving off for the whole server. Now only Studio gives up (`PlayerData.isPermanent`).
- After a crash a player could not load their save for 30 minutes. Now 5.
- Closing the "Your Plot" page left a returning player with no island and no way to fish. It opens again after 12 seconds while an island is free. `PlotsFree` now counts.
- A cast the server refused (full Bag, too quick) could leave the player stuck on the cast camera.
- A character reset while waiting for a bite could lock fishing for up to 4 minutes.

## Tell friends it is not finished
- The Store cannot sell anything, the group chest cannot open, and some weather and perk texts do nothing yet.
- Progress may be reset when prices change ([[What the game needs]]).

## To repeat before friends play (2027-01-01)
The place is at version 343 (`2729a34`), with a new wave ride, whirlpool, wipeout, sounds and menus. The test below was of the old ride, so it no longer counts. Repeat: two players riding at once, a phone size with touch, a gamepad, leaving and resetting in the middle of a ride. A real phone is still untried.

## Full test, 2026-12-28 (place version 232, `c5579bb`)
Passed in Studio: tutorial to first fish, ten casts in a row, full Bag and resets, rebirth, a tank with light and very heavy fish, two players fishing and riding at once, one leaving mid-ride. Not tested: a real phone, real internet lag, a first join with nothing downloaded, the automatic quality level, saving on a live server.

Small things found, not fixed: small fish cut off and tall fish over the face in the catch scene; film bars short of the edges on iPhone 17 Pro; tiny text on the tank cards and the rebirth page on phones; a cast within 0.4 s of the last one is ignored.

Written since, not in Studio yet: larger words on the tank's fish cards and the Rebirth page on phones (`Canvas.isPhone`; most words are 26 board px or more there, the requirement rows and road tags are unchanged), and the catch scene, film bars and cast limit (`4fda293`). Version 232 was never published as far as the notes show.

![[playtest-2026-12-28-two-players-carried-fish.jpg]]

Related: [[Testing in Studio]], [[Gameplay in the game]]
