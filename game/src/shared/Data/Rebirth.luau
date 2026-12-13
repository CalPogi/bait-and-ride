--!strict
-- Rebirth: slows progress and gates aquarium slots. Rebirthing unlocks the next slot to BUY.

return table.freeze({
	COST_COINS = 500_000_000,
	REQUIRED_ROD = "rod-trident",
	REQUIRED_SPECIES = 30,
	PEARLS_PER_REBIRTH = 3, -- premium currency (was gems)

	-- Coin multiplier after N rebirths (index = rebirth count, 0 = none).
	coinMult = function(rebirths: number): number
		return 1 + 0.25 * rebirths
	end,

	BASE_TANK_SLOTS = 8,
	-- Slots unlocked by rebirth count, with their coin price.
	slotUnlocks = table.freeze({
		table.freeze({ rebirth = 1, slot = "Slot 9", price = 25_000_000 }),
		table.freeze({ rebirth = 2, slot = "Slot 10", price = 50_000_000 }),
		table.freeze({ rebirth = 3, slot = "Slot 11", price = 75_000_000 }),
		table.freeze({ rebirth = 4, slot = "Slot 12", price = 100_000_000 }),
		table.freeze({ rebirth = 5, slot = "Deep Tank", price = 250_000_000 }),
		table.freeze({ rebirth = 10, slot = "Mythic Tank", price = 1_000_000_000 }),
	}),

	-- What survives a rebirth.
	KEEPS = table.freeze({ "tank fish", "index", "passes", "skins", "pearls", "spirits" }),
	RESETS = table.freeze({ "coins", "rods", "rides", "bait", "bag fish" }),
})
