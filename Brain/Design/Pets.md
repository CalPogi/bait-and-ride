# Pets

**Status 2027-01-02: okayed by Kiel ("Yes, all of them") and built.** Code: `shared/Data/Pets`, `server/Systems/PetSystem` and `DrawSystem`, `Screens/Draws` (hatching), `Screens/Pets` (index), the Pets tab in `Screens/Bag`, `Controllers/PetFollow`. Test: `tools/studio-tests/pets_test.luau`. Numbers are Claude's.

Built so far: Reef Egg (13 pets), Storm Egg (Epic or better, won in Kraken Hunt, never sold). Frost and Abyss eggs show as coming. Epic or better is sure within 50 eggs. A pet hatched twice pays pearls.

Pets replace the seven [[Spirits]]. Draws becomes egg hatching with pearls ([[Pearls]]); rods leave it.

## Where the work is
- Shared numbers, roster, perks, rules: `tools/mockup/pets/PETS.md` (its "Updates" part wins). Simulation: `numbers.md` beside it, script `tools/pets/pearl_sim.luau`.
- Pictures: `assets/art/pets/`. Sculpts: `tools/pets/` (`python3 render.py duck --size 480 --turn`).
- Eight screens and boards ready for the design board: `tools/mockup/pets/board/*.dc.html`. Pictures in `board/art` must be uploaded to the board first and the `./art/` paths swapped. **Not yet looked over by the main thread.**
- Every place the game says spirit: `tools/mockup/pets/spirit-grep.txt` (172 lines).

## Findings to keep
- A guaranteed Epic at egg 50 helps about 1 in 300 players, because Epic or better is 11% an egg. A guaranteed Legendary at egg 80 would help 1 in 11.
- Luck: over +100% counts half today. The proposal adds a ceiling of +160%, which equals today's best stack.
- Weather picks give a fish a bigger share of its own rarity, so they never add to luck. Only 10 launch fish are Legendary or higher.
- Roblox: pearls can be bought, so each pet's % must show before paying, add up to 100%, and explain the guarantee. Luck that can be bought must show the player's true odds while it is on. Players with `ArePaidRandomItemsRestricted` can still hatch eggs earned free ([source](https://create.roblox.com/docs/production/monetization/paid-random-items)). Inviters and new friends may both be rewarded, through `ReferredByPlayerId` ([source](https://create.roblox.com/docs/production/promotion/referral-system)).

Related: [[Draws]], [[Progression]], [[Decisions]]
