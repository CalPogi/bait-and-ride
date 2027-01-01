--!strict
-- Base game rods, bait and rides (buy in shops, equip from the Bag).
-- Reach uses the exaggerated ×100 distance scale. A new water opens with Driftwood, Fiberglass, Carbon and Trident, so a
-- rod must reach past the border in Data/Rarities, not stop on it. Bait is sold in packs of 10.

local Types = require(script.Parent.Parent.Types)

type Rod = Types.Rod
type Bait = Types.Bait
type Ride = Types.Ride

local rods: { Rod } = {
	{ id = "rod-bamboo", name = "Bamboo Rod", reachKm = 2.5, luck = 0, price = 0 },
	{ id = "rod-driftwood", name = "Driftwood Rod", reachKm = 3, luck = 0.05, price = 800_000 },
	{
		id = "rod-fiberglass",
		name = "Fiberglass Rod",
		reachKm = 4.2,
		luck = 0.05,
		price = 2_500_000,
	},
	{ id = "rod-coral", name = "Coral Rod", reachKm = 4.7, luck = 0.1, price = 8_000_000 },
	{ id = "rod-carbon", name = "Carbon Rod", reachKm = 5.7, luck = 0.1, price = 25_000_000 },
	{
		id = "rod-pearl",
		name = "Pearl Rod",
		reachKm = 6.5,
		luck = 0.15,
		price = 60_000_000,
		perk = "shiny",
	},
	{ id = "rod-trident", name = "Trident Rod", reachKm = 7.7, luck = 0.15, price = 150_000_000 },
	{
		id = "rod-storm",
		name = "Storm Rod",
		reachKm = 8.2,
		luck = 0.2,
		price = 2_000_000_000,
		perk = "storm-bites-x2",
	},
	{
		id = "rod-leviathan",
		name = "Leviathan Rod",
		reachKm = 9,
		luck = 0.25,
		price = 10_000_000_000,
	},
}

-- price is for one cast. A bait about pays for itself in the water a player is in when it becomes
-- affordable; the Golden Lure costs a little more than it earns, because it is for hunting Mythics.
local baits: { Bait } = {
	{ id = "bait-worm", name = "Worm", luck = 0, price = 0, infinite = true },
	{ id = "bait-bread", name = "Bread Dough", luck = 0.05, price = 5_000 },
	{ id = "bait-pellets", name = "Fish Pellets", luck = 0.1, price = 15_000 },
	{ id = "bait-spinner", name = "Spinner", luck = 0.15, price = 30_000 },
	{ id = "bait-fly", name = "Feather Fly", luck = 0.2, price = 100_000, perk = "surface" },
	{ id = "bait-crankbait", name = "Crankbait", luck = 0.25, price = 200_000, perk = "deep" },
	{ id = "bait-popper", name = "Popper", luck = 0.35, price = 400_000 },
	{ id = "bait-chum", name = "Chum Bucket", luck = 0.15, price = 600_000, perk = "weight" },
	{ id = "bait-jig", name = "Glow Jig", luck = 0.4, price = 800_000, perk = "night-x2" },
	{
		id = "bait-golden-lure",
		name = "Golden Lure",
		luck = 0.6,
		price = 2_000_000,
		perk = "shiny",
	},
}

local rides: { Ride } = {
	{ id = "ride-bodyboard", name = "Bodyboard", rampMult = 1, price = 0 },
	{ id = "ride-skimboard", name = "Skimboard", rampMult = 1.25, price = 600_000 },
	{ id = "ride-surfboard", name = "Surfboard", rampMult = 1.5, price = 1_500_000 },
	{ id = "ride-paddleboard", name = "Paddleboard", rampMult = 1.75, price = 3_000_000 },
	{ id = "ride-wakeboard", name = "Wakeboard", rampMult = 2, price = 5_000_000 },
	{ id = "ride-water-skis", name = "Water Skis", rampMult = 2.25, price = 12_000_000 },
	{ id = "ride-jet-board", name = "Jet Board", rampMult = 2.5, price = 25_000_000 },
	{ id = "ride-hydrofoil", name = "Hydrofoil", rampMult = 3, price = 100_000_000 },
}

-- Limited gear comes from Draws (Brain/Design/Draws.md) or from a pack in the Store
-- (Brain/Design/Packs and offers.md). It is never sold in the coin shops and
-- Rebirth keeps it. Stats sit beside the shop tiers, so a draw buys style and a head start, and
-- the shop still reaches the same ceiling.
local limitedRods: { Rod } = {
	{
		id = "rod-sakura",
		name = "Sakura Rod",
		reachKm = 6,
		luck = 0.15,
		price = 0,
		rarity = "Epic",
		limited = true,
	},
	{
		id = "rod-magma",
		name = "Magma Rod",
		reachKm = 7.7,
		luck = 0.2,
		price = 0,
		rarity = "Legendary",
		limited = true,
	},
	{
		id = "rod-galaxy",
		name = "Galaxy Rod",
		reachKm = 9,
		luck = 0.3,
		price = 0,
		rarity = "Mythic",
		limited = true,
		perk = "shiny",
	},
}

local limitedRides: { Ride } = {
	{
		id = "ride-shark-board",
		name = "Shark Board",
		rampMult = 2,
		price = 0,
		rarity = "Epic",
		limited = true,
	},
	{
		id = "ride-rainbow-board",
		name = "Rainbow Board",
		rampMult = 2.5,
		price = 0,
		rarity = "Legendary",
		limited = true,
	},
	{
		id = "ride-galaxy-board",
		name = "Galaxy Board",
		rampMult = 3.25,
		price = 0,
		rarity = "Mythic",
		limited = true,
	},
	-- From packs: looks only, so no ramp bonus.
	{
		id = "ride-clownfish-board",
		name = "Clownfish Board",
		rampMult = 1,
		style = true,
		price = 0,
		rarity = "Rare",
		limited = true,
	},
	{
		id = "ride-kraken-board",
		name = "Kraken Board",
		rampMult = 1,
		style = true,
		price = 0,
		rarity = "Legendary",
		limited = true,
	},
}

local function index<T>(items: { T }, extra: { T }?): { [string]: T }
	local out: { [string]: T } = {}
	for _, item in items do
		table.freeze(item :: any)
		out[(item :: any).id] = item
	end
	for _, item in extra or {} do
		table.freeze(item :: any)
		out[(item :: any).id] = item
	end
	return table.freeze(out)
end

local rideById = index(rides, limitedRides)

-- What ramps pay on the board in use. A style board counts as the best other board the player owns, so
-- wearing one never costs coins.
local function rampMult(rideId: string, owned: { [string]: boolean }): number
	local ride = rideById[rideId]
	if ride and not ride.style then
		return ride.rampMult
	end
	local best = 1
	for id in owned do
		local other = rideById[id]
		if other then
			best = math.max(best, other.rampMult)
		end
	end
	return best
end

return table.freeze({
	rampMult = rampMult,
	rods = table.freeze(rods),
	baits = table.freeze(baits),
	rides = table.freeze(rides),
	limitedRods = table.freeze(limitedRods),
	limitedRides = table.freeze(limitedRides),
	rodById = index(rods, limitedRods),
	baitById = index(baits),
	rideById = rideById,
	BAIT_PACK = 10,
	STARTER_ROD = "rod-bamboo",
	STARTER_BAIT = "bait-worm",
	STARTER_RIDE = "ride-bodyboard",
})
