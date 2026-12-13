--!strict
-- Draws (Brain/Design/Draws.md): three banners paid in Pearls. Every banner shows its odds, the
-- Legendary pity, and duplicate refunds. Players in places where paid random items are not
-- allowed (PolicyService) can't draw; spirits can still be bought directly on the Spirits tab.

local Types = require(script.Parent.Parent.Types)
local Spirits = require(script.Parent.Spirits)

export type Prize = Types.Reward & {
	rarity: string,
	weight: number,
	name: string,
}

export type Banner = {
	id: string,
	name: string,
	tagline: string,
	icon: string,
	cost1: number, -- pearls for one draw
	cost10: number, -- pearls for ten
	pity: number?, -- a Legendary or better is guaranteed within this many draws
	prizes: { Prize },
}

-- Owning a prize already turns it into pearls instead.
local DUPE_REFUND: { [string]: number } = {
	Common = 10,
	Uncommon = 30,
	Epic = 20,
	Legendary = 60,
	Mythic = 150,
}

local spiritPrizes: { Prize } = {}
for _, s in Spirits.list do
	table.insert(spiritPrizes, {
		kind = "spirit",
		id = s.id,
		amount = 1,
		label = s.text,
		icon = s.id,
		name = s.name,
		rarity = s.rarity,
		weight = if s.rarity == "Common" then 16 else 12,
	})
end

local banners: { Banner } = {
	{
		id = "spirits",
		name = "Spirits",
		tagline = "Sea-spirit companions",
		icon = "spirit-bubble-wisp",
		cost1 = 25,
		cost10 = 225,
		prizes = spiritPrizes,
	},
	{
		id = "rods",
		name = "Limited Rods",
		tagline = "Only from draws. Kept on Rebirth.",
		icon = "rod-galaxy",
		cost1 = 50,
		cost10 = 450,
		pity = 60,
		prizes = {
			{
				kind = "coins",
				amount = 2_000_000,
				label = "2M",
				icon = "coins-pouch",
				name = "2M Coins",
				rarity = "Common",
				weight = 60,
			},
			{
				kind = "bait",
				id = "bait-golden-lure",
				amount = 3,
				label = "×3",
				icon = "bait-golden-lure",
				name = "Golden Lure ×3",
				rarity = "Rare",
				weight = 30,
			},
			{
				kind = "rod",
				id = "rod-sakura",
				amount = 1,
				label = "6 km · +15% luck",
				icon = "rod-sakura",
				name = "Sakura Rod",
				rarity = "Epic",
				weight = 7,
			},
			{
				kind = "rod",
				id = "rod-magma",
				amount = 1,
				label = "7.5 km · +20% luck",
				icon = "rod-magma",
				name = "Magma Rod",
				rarity = "Legendary",
				weight = 2.5,
			},
			{
				kind = "rod",
				id = "rod-galaxy",
				amount = 1,
				label = "9 km · +30% luck · shiny",
				icon = "rod-galaxy",
				name = "Galaxy Rod",
				rarity = "Mythic",
				weight = 0.5,
			},
		},
	},
	{
		id = "boards",
		name = "Limited Boards",
		tagline = "Only from draws. Kept on Rebirth.",
		icon = "ride-galaxy-board",
		cost1 = 50,
		cost10 = 450,
		pity = 60,
		prizes = {
			{
				kind = "coins",
				amount = 2_000_000,
				label = "2M",
				icon = "coins-pouch",
				name = "2M Coins",
				rarity = "Common",
				weight = 60,
			},
			{
				kind = "boost",
				id = "luck",
				amount = 30,
				label = "30 min",
				icon = "boost-luck",
				name = "2× Luck 30 min",
				rarity = "Rare",
				weight = 30,
			},
			{
				kind = "ride",
				id = "ride-shark-board",
				amount = 1,
				label = "×2 ramp coins",
				icon = "ride-shark-board",
				name = "Shark Board",
				rarity = "Epic",
				weight = 7,
			},
			{
				kind = "ride",
				id = "ride-rainbow-board",
				amount = 1,
				label = "×2.5 ramp coins",
				icon = "ride-rainbow-board",
				name = "Rainbow Board",
				rarity = "Legendary",
				weight = 2.5,
			},
			{
				kind = "ride",
				id = "ride-galaxy-board",
				amount = 1,
				label = "×3.25 ramp coins",
				icon = "ride-galaxy-board",
				name = "Galaxy Board",
				rarity = "Mythic",
				weight = 0.5,
			},
		},
	},
}

local byId: { [string]: Banner } = {}
for _, b in banners do
	byId[b.id] = b
end

local Draws = {}
Draws.banners = banners
Draws.byId = byId
Draws.DUPE_REFUND = DUPE_REFUND
Draws.PITY_RARITIES = { Legendary = true, Mythic = true } :: { [string]: boolean }

function Draws.total(banner: Banner): number
	local sum = 0
	for _, p in banner.prizes do
		sum += p.weight
	end
	return sum
end

-- Chance of one prize in percent, for the odds panel.
function Draws.percent(banner: Banner, prize: Prize): number
	return prize.weight / Draws.total(banner) * 100
end

-- Whether the player already owns this prize, so a draw would refund pearls instead.
function Draws.owned(profile: any, prize: Prize): boolean
	if prize.kind == "spirit" then
		return profile.spirits[prize.id] == true
	elseif prize.kind == "rod" then
		return profile.ownedRods[prize.id] == true
	elseif prize.kind == "ride" then
		return profile.ownedRides[prize.id] == true
	end
	return false
end

-- Pearl refund for a duplicate (0 for prizes that just stack, like coins).
function Draws.refund(prize: Prize): number
	if prize.kind == "spirit" or prize.kind == "rod" or prize.kind == "ride" then
		return DUPE_REFUND[prize.rarity] or 0
	end
	return 0
end

return table.freeze(Draws)
