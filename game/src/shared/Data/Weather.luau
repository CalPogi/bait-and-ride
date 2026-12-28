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
		effect = "+30% Epic odds, rough tows",
	},
	{
		id = "fog",
		name = "Fog",
		event = false,
		durationSec = 180,
		mutation = "Shadow",
		mutationChance = 0.06,
		effect = "Mystery bites, +weight",
	},
	{
		id = "golden-hour",
		name = "Golden Hour",
		event = true,
		durationSec = 600,
		mutation = "Gold",
		mutationChance = 0.05,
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
		effect = "Mythic odds ×2",
	},
	{
		id = "aurora",
		name = "Aurora",
		event = true,
		durationSec = 480,
		mutation = "Frozen",
		mutationChance = 0.05,
		effect = "Divine water opens",
	},
	{
		id = "meteor",
		name = "Meteor Shower",
		event = true,
		durationSec = 300,
		mutation = "Celestial",
		mutationChance = 0.02,
		effect = "Stars hit the sea",
	},
}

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
	list = table.freeze(weathers),
	byId = table.freeze(byId),
	mutationMult = table.freeze(mutationMult),
})
