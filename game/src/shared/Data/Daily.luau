--!strict
-- Daily login streak (board 4.12) and the daily bounties.
-- Day 3 is a free Epic fish, Day 7 a free Legendary fish (design rule from the user).

local Types = require(script.Parent.Parent.Types)
local Fish = require(script.Parent.Fish)

type Reward = Types.Reward
type Bounty = Types.Bounty

local Daily = {}

local STREAK: { Reward } = {
	{ kind = "coins", amount = 500_000, label = "500K", icon = "coins" },
	{
		kind = "bait",
		id = "bait-bread",
		amount = 10,
		label = "Bread Dough ×10",
		icon = "bait-bread",
	},
	{ kind = "fish", id = "narwhal", amount = 1, label = "Free Epic fish", icon = "narwhal" },
	{ kind = "coins", amount = 2_500_000, label = "2.5M", icon = "coins-pouch" },
	{
		kind = "bait",
		id = "bait-spinner",
		amount = 10,
		label = "Spinner ×10",
		icon = "bait-spinner",
	},
	{ kind = "boost", id = "luck", amount = 30, label = "2× Luck 30 min", icon = "boost-luck" },
	{
		kind = "fish",
		id = "golden-turtle",
		amount = 1,
		label = "Free Legendary",
		icon = "golden-turtle",
	},
}

local CHEST: { Reward } = {
	{ kind = "coins", amount = 5_000_000, label = "5M", icon = "coins" },
	{
		kind = "bait",
		id = "bait-golden-lure",
		amount = 2,
		label = "Golden Lure ×2",
		icon = "bait-golden-lure",
	},
	{ kind = "pearls", amount = 1, label = "+1", icon = "pearl" },
}

Daily.STREAK = STREAK
Daily.CHEST = CHEST
Daily.BOUNTY_PEARLS = 1 -- on top of each bounty's reward

-- UTC day number; the streak and the bounties both roll over at 00:00 UTC.
function Daily.today(): number
	return os.time() // 86400
end

function Daily.secondsToRollover(): number
	return 86400 - os.time() % 86400
end

-- Three bounties per day, the same for everyone that day (seeded by the day number).
function Daily.bountiesFor(day: number): { Bounty }
	local rng = Random.new(day * 7919)
	local commons = Fish.byRarity.Common
	local species = commons[rng:NextInteger(1, #commons)]
	-- any but a Small one, so it bites about once in 20 casts
	local minKg = math.floor((species.minKg + (species.maxKg - species.minKg) * 0.2) * 10) / 10
	local rare = rng:NextInteger(2, 4)
	local ramps = rng:NextInteger(4, 8)
	return {
		{
			kind = "catchSpecies",
			param = species.id,
			minKg = minKg,
			target = 1,
			progress = 0,
			difficulty = "Easy",
			title = `Catch a {species.name} over {minKg} kg`,
			sub = "Any rod · Common water",
			icon = species.id,
			reward = { kind = "coins", amount = 1_500_000, label = "1.5M", icon = "coins" },
			claimed = false,
		},
		{
			kind = "catchRarity",
			param = "Rare",
			target = rare,
			progress = 0,
			difficulty = "Medium",
			title = `Catch {rare} Rare fish`,
			sub = "Rare water starts at 2.5 km",
			icon = "salmon",
			reward = {
				kind = "bait",
				id = "bait-fly",
				amount = 5,
				label = "Feather Fly ×5",
				icon = "bait-fly",
			},
			claimed = false,
		},
		{
			kind = "ramps",
			target = ramps,
			progress = 0,
			difficulty = "Hard",
			title = `Land {ramps} jumps on the wave`,
			sub = "Jump while you ride",
			icon = "ride-surfboard",
			reward = {
				kind = "boost",
				id = "weight",
				amount = 15,
				label = "2× Weight 15 min",
				icon = "boost-weight",
			},
			claimed = false,
		},
	}
end

return Daily
