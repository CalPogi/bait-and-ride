--!strict
-- Rebirth: slows progress and gates the biggest aquariums (Data/Tanks).

return table.freeze({
	COST_COINS = 500_000_000,
	REQUIRED_ROD = "rod-trident",
	REQUIRED_SPECIES = 30,
	PEARLS_PER_REBIRTH = 3, -- premium currency (was gems)

	-- Coin multiplier after N rebirths (index = rebirth count, 0 = none).
	coinMult = function(rebirths: number): number
		return 1 + 0.25 * rebirths
	end,

	-- What survives a rebirth.
	KEEPS = table.freeze({ "tank fish", "index", "passes", "skins", "pearls", "spirits" }),
	RESETS = table.freeze({ "coins", "rods", "rides", "bait", "bag fish" }),
})
