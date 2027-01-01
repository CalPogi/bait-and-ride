# Packs and offers (packs okayed by Kiel 2027-01-02)

Reasons and sources: [[Monetization]]. Picture: `assets/art/ui/generated/14-packs.png`, board 15.21. The packs are in `Store.luau` since 2027-01-02, not in Studio and not on sale (no product ids). The boards, rod skins and ink trail are built from plain parts in `client/Ride/Looks.luau`, nothing uploaded. Preview: `tools/looks/`. Pack icons are stand-ins (clownfish, kraken, clover). ![[pack-boards-2027-01-02.png]]

| Pack | Robux | Inside | Shown to |
|---|---|---|---|
| Starter Pack | 99 | Clownfish Board, Clownfish rod skin, 25M coins, 10 Spinners | New players, once |
| Kraken Pack | 499 | Kraken Board, Kraken rod skin, ink splash trail | Everyone, limited; a new theme each monthly update |
| Lucky Pack | 199 | 3x 2x Luck, 3x 2x Weight, 5 Golden Lures (393 one by one, so -49%) | Everyone |

- Boards and rod skins are style only. Nothing random in a pack; no fish, rarity or stronger rod is ever sold.
- Store tabs: Packs, Passes, Boosts, Pearls, Coins.
- Offers: Starter Pack once after the third catch, Bigger Bag when the bag is full, 2x Luck when a Legendary is up, coins when a rod is too expensive. No other pop-ups.
- Later: gifting, server luck 99 (Update 1), season pass (Update 2 or later).
- Starter coins stay at 25M (Kiel). They buy the Carbon Rod at once: check the early game with real players.
- The offer moments and the "Later" list are still proposals.
- In code: "new players" means before the first rebirth; Starter and Kraken are one per player; the Lucky Pack adds 45 minutes to each boost. A limited pack ends at `endsAt`.
- Pack boards are `style = true`: ramps pay like the best other board the player owns, so wearing one never costs coins.
- Rod skins and trails are put on when bought. `Equip("style", id)` puts one on or off; the button for it comes with the new Bag screen.
- Others see the board a player rides (attribute `RideLook`), but not yet the rod skin or trail.
