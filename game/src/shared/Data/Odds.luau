--!strict
-- How rare each rarity is, by the water the cast lands in (Brain/Design/Progression.md).
-- Every row is a chance in percent before luck (rows are scaled to 100, so near enough is fine). A far cast makes rare fish likelier, never certain:
-- the water's own rarity is the prize, and every water has a sliver of something better.
-- Luck multiplies the rare end: +25% luck is 1.25 times the chance of Epic and up, and half of that for
-- Rare. Rarities of an update that is not out yet drop out, and the others share their place.

local Types = require(script.Parent.Parent.Types)

type RarityId = Types.RarityId

local waters: { [RarityId]: { [RarityId]: number } } = {
	Common = { Common = 88, Uncommon = 11, Rare = 0.9, Epic = 0.1 },
	Uncommon = { Common = 62, Uncommon = 34, Rare = 3.7, Epic = 0.3 },
	Rare = { Common = 46, Uncommon = 39, Rare = 14, Epic = 1, Legendary = 0.04 },
	Epic = { Common = 38, Uncommon = 39, Rare = 19, Epic = 3.8, Legendary = 0.2, Mythic = 0.01 },
	Legendary = { Common = 32, Uncommon = 38, Rare = 23, Epic = 6, Legendary = 0.9, Mythic = 0.03 },
	Mythic = { Common = 27, Uncommon = 37, Rare = 26, Epic = 8, Legendary = 1.5, Mythic = 0.15 },
	-- Update 1 (9 km and out) and Update 2 (10 km and out)
	Divine = {
		Common = 25,
		Uncommon = 35,
		Rare = 27.5,
		Epic = 9.5,
		Legendary = 2.7,
		Mythic = 0.25,
		Divine = 0.03,
	},
	Secret = {
		Common = 23,
		Uncommon = 33,
		Rare = 29,
		Epic = 11,
		Legendary = 3.5,
		Mythic = 0.4,
		Divine = 0.05,
		Secret = 0.01,
	},
}

-- Luck from the rod, bait, spirit, pass and boost adds up. Up to this much counts in full, and what is over
-- it counts half, so stacking everything still helps but never makes rare fish common.
local FULL_LUCK = 1
local OVER_SHARE = 0.5

local function felt(luck: number): number
	return math.min(luck, FULL_LUCK) + math.max(0, luck - FULL_LUCK) * OVER_SHARE
end

-- How much of the luck each rarity feels.
local luckShare: { [RarityId]: number } = {
	Rare = 0.5,
	Epic = 1,
	Legendary = 1,
	Mythic = 1,
	Divine = 1,
	Secret = 1,
}

for _, row in waters do
	table.freeze(row)
end

return table.freeze({
	waters = table.freeze(waters),
	luckShare = table.freeze(luckShare),
	felt = felt,
})
