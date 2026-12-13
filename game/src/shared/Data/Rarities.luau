--!strict
-- Rarity ladder and the water bands they live in (distances are the exaggerated ×100 scale).
-- Base game: Common → Mythic. Update 1 adds Divine, Update 2 adds Secret.
-- baseValue / tankIncome are first-pass numbers for the economy sheet; tune after playtests.

local Types = require(script.Parent.Parent.Types)

type Rarity = Types.Rarity

local list: { Rarity } = {
	{
		id = "Common",
		order = 1,
		color = Color3.fromRGB(184, 195, 205),
		minKm = 0,
		maxKm = 1,
		baseValue = 40_000,
		tankIncome = 1_000,
	},
	{
		id = "Uncommon",
		order = 2,
		color = Color3.fromRGB(143, 215, 127),
		minKm = 1,
		maxKm = 2.5,
		baseValue = 200_000,
		tankIncome = 4_000,
	},
	{
		id = "Rare",
		order = 3,
		color = Color3.fromRGB(108, 188, 242),
		minKm = 2.5,
		maxKm = 4,
		baseValue = 900_000,
		tankIncome = 12_000,
	},
	{
		id = "Epic",
		order = 4,
		color = Color3.fromRGB(190, 152, 242),
		minKm = 4,
		maxKm = 5.5,
		baseValue = 4_000_000,
		tankIncome = 40_000,
	},
	{
		id = "Legendary",
		order = 5,
		color = Color3.fromRGB(247, 204, 90),
		minKm = 5.5,
		maxKm = 7.5,
		baseValue = 20_000_000,
		tankIncome = 150_000,
	},
	{
		id = "Mythic",
		order = 6,
		color = Color3.fromRGB(255, 143, 184),
		minKm = 7.5,
		maxKm = 9,
		baseValue = 100_000_000,
		tankIncome = 600_000,
	},
	{
		id = "Divine",
		order = 7,
		color = Color3.fromRGB(150, 240, 255),
		minKm = 9,
		maxKm = 10,
		baseValue = 500_000_000,
		tankIncome = 2_500_000,
	},
	{
		id = "Secret",
		order = 8,
		color = Color3.fromRGB(60, 40, 90),
		minKm = 10,
		maxKm = 12,
		baseValue = 2_500_000_000,
		tankIncome = 10_000_000,
	},
}

local byId: { [string]: Rarity } = {}
for _, r in list do
	table.freeze(r)
	byId[r.id] = r
end

return table.freeze({
	list = table.freeze(list),
	byId = table.freeze(byId),
})
