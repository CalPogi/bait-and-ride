--!strict
-- Server-wide weather and the mutations it brings. Normal weathers rotate; events are rare
-- and announced ahead with a HUD countdown.

local Types = require(script.Parent.Parent.Types)

type Weather = Types.Weather
type MutationId = Types.MutationId

local weathers: { Weather } = {
	{
		id = "sunny",
		name = "Sunny",
		event = false,
		durationSec = 300,
		mutationChance = 0,
		effect = "Normal odds",
	},
	{
		id = "rain",
		name = "Rain",
		event = false,
		durationSec = 240,
		mutation = "Wet",
		mutationChance = 0.15,
		fish = { "leafy-seadragon", "dragon-arowana", "sea-serpent" },
		effect = "+15% bites",
	},
	{
		id = "storm",
		name = "Storm",
		event = false,
		durationSec = 180,
		mutation = "Electric",
		mutationChance = 0.08,
		odds = { Epic = 1.3 },
		fish = { "storm-swordfish", "kraken", "sea-serpent" },
		effect = "+30% Epic odds, rough tows",
	},
	{
		id = "fog",
		name = "Fog",
		event = false,
		durationSec = 180,
		mutation = "Shadow",
		mutationChance = 0.06,
		fish = { "blue-whale", "kraken", "leafy-seadragon" },
		effect = "Mystery bites, +weight",
	},
	{
		id = "golden-hour",
		name = "Golden Hour",
		event = true,
		durationSec = 600,
		mutation = "Gold",
		mutationChance = 0.05,
		fish = { "golden-turtle", "dragon-arowana", "sakura-bream" },
		effect = "+50% coins",
	},
	{
		id = "blood-moon",
		name = "Blood Moon",
		event = true,
		durationSec = 480,
		mutation = "Blood",
		mutationChance = 0.04,
		odds = { Mythic = 2 },
		fish = { "phoenix-fish", "kraken", "dragon-arowana" },
		effect = "Mythic odds x2",
	},
	{
		id = "aurora",
		name = "Aurora",
		event = true,
		durationSec = 480,
		mutation = "Frozen",
		mutationChance = 0.05,
		fish = { "crystal-marlin", "blue-whale", "sakura-bream" },
		effect = "Frozen fish, worth x4",
	},
	{
		id = "meteor",
		name = "Meteor Shower",
		event = true,
		durationSec = 300,
		mutation = "Celestial",
		mutationChance = 0.02,
		fish = { "phoenix-fish", "crystal-marlin", "blue-whale" },
		effect = "Celestial fish, worth x10",
	},
}

-- Each weather brings this many of its `fish` up (Legendary or rarer): they bite this many times as often as the
-- other fish of their own rarity. The rarity itself bites no more often, so it never adds to luck.
local PICKS, PICK_WEIGHT = 2, 3

-- Multiplies sell value and tank income. A fish has at most one mutation.
local mutationMult: { [MutationId]: number } = {
	Wet = 1.5,
	Electric = 3,
	Shadow = 4,
	Frozen = 4,
	Gold = 5,
	Blood = 6,
	Celestial = 10,
}

local byId: { [string]: Weather } = {}
for _, w in weathers do
	table.freeze(w)
	byId[w.id] = w
end

return table.freeze({
	PICKS = PICKS,
	PICK_WEIGHT = PICK_WEIGHT,
	list = table.freeze(weathers),
	byId = table.freeze(byId),
	mutationMult = table.freeze(mutationMult),
})
