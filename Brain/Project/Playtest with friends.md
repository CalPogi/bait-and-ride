# Playtest with friends

Readiness check for Kiel's first playtest with friends, 2026-12-27. Read from the code (`377581a`); no test with two players or on a phone has been done yet.

## Before inviting anyone
- Set the place's maximum players to 8. There are 8 islands, and a player without an island cannot fish.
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
- No sound or music. The Store cannot sell anything, the group chest cannot open, and some weather and perk texts do nothing yet.
- Progress may be reset when prices change ([[What the game needs]]).

Related: [[Testing in Studio]], [[Gameplay in the game]]
