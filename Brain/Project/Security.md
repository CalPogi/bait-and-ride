# Security

Every request a player's device can send, checked against the server code on 2026-12-31 (all 25). A cheater can send any request, at any time, with anything in it. Rule: **the device asks, the server decides.**

## Fixed on 2026-12-31 (in the Studio place since version 243, 2027-01-01, not published)
- **A Robux purchase could be granted twice.** Its receipt id is now kept in the profile beside what it bought, and Roblox hears "granted" only after that profile is saved.
- **A pass could be faked.** The server believed the "purchase finished" event, which Roblox says not to trust ([MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)). Now it asks Roblox whether the player owns the pass.
- **Saving:** a save that waited could store old coins beside a newer Bag; a late autosave could overwrite or lock a save after leaving; joining the same server again could load the save before last.
- **Pets** (still named spirits in the code) could be swapped between cast, hook and landing, so one slot gave several perks. Now only between catches. A new pet no longer raises tank income for time already gone.
- **Bait stock** was full again after leaving and rejoining the same server.

## Ramp coins
Closed since the ride is replayed (`Fight.replay`). The device sends only its button presses; the server plays the same ride again from its own seed and pays the jumps that ride made. It also refuses a ride that ended sooner than it could have been played. This is stronger than checking how near the player is to a ramp. The old hole is only on `main`.

## Known and accepted
- A program that plays perfectly can still win rides. No server check can tell it from a very good player.
- Codes can be read by anyone who opens the game's files.
- The Bag can end one fish over its limit if a tank fish is taken out in the middle of a catch.
- Changing server gives new bait stock, at full price.
- Starter Pack says "One time", but nothing stops a second purchase. Decide before it goes on sale.

## Tested in Studio, version 243
Passed: a full catch, one receipt sent twice, an unowned pass, pet swaps in a catch, bait sold out. Receipts and passes ran through a temporary copy of `StoreSystem` with made-up items, because Roblox does not let a script fire the real ones. Not tested there: saving to a real DataStore, rejoining with bait sold out, a real purchase.

Check after changing purchases, saving or pets: `lune run tools/studio-tests/purchase_test.luau`.

Related: [[What the game needs]], [[Playtest with friends]], [[Spirits]]
