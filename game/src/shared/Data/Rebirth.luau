--!strict
-- Rebirth: slows progress and gates the biggest aquariums (Data/Tanks). The first five are the month's road
-- to the Ocean dome; each asks more than the last, and it never stops, for players who want to go on.

local COSTS = { 500_000_000, 1_500_000_000, 4_000_000_000, 10_000_000_000, 25_000_000_000 }
local COST_GROWTH = 2.5 -- each one after the list
local FIRST_SPECIES, SPECIES_STEP = 30, 5
local MOST_SPECIES = 55 -- never asks for every Legendary and Mythic

return table.freeze({
	REQUIRED_ROD = "rod-trident",
	PEARLS_PER_REBIRTH = 3, -- premium currency (was gems)

	-- Coins and species the next rebirth asks for, for a player who has done N.
	cost = function(rebirths: number): number
		return COSTS[rebirths + 1] or COSTS[#COSTS] * COST_GROWTH ^ (rebirths + 1 - #COSTS)
	end,
	species = function(rebirths: number): number
		return math.min(MOST_SPECIES, FIRST_SPECIES + SPECIES_STEP * rebirths)
	end,

	-- Coin multiplier after N rebirths (index = rebirth count, 0 = none).
	coinMult = function(rebirths: number): number
		return 1 + 0.25 * rebirths
	end,

	-- What survives a rebirth.
	KEEPS = table.freeze({ "tank fish", "index", "passes", "skins", "pearls", "spirits" }),
	RESETS = table.freeze({
		"coins",
		"rods",
		"rides",
		"bait",
		"bag fish",
		"tank coins not collected",
	}),
})
