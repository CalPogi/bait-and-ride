--!strict
-- Spirits (board section 5, Brain/Design/Spirits.md): seven sea-spirit companions, one small perk
-- each, bought directly with Pearls (no random eggs). Equip 1; a 2nd slot opens at Rebirth 3.

export type PerkKind =
	"luck"
	| "rampCoins"
	| "towTime"
	| "weight"
	| "sellValue"
	| "tankIncome"
	| "baitSave"

export type Spirit = {
	id: string, -- also the icon id
	name: string,
	rarity: "Common" | "Uncommon",
	perk: PerkKind,
	amount: number, -- fraction: 0.05 = 5%
	text: string, -- what the UI shows
	pearls: number,
}

local list: { Spirit } = {
	{
		id = "spirit-bubble-wisp",
		name = "Bubble Wisp",
		rarity = "Common",
		perk = "luck",
		amount = 0.05,
		text = "+5% luck",
		pearls = 40,
	},
	{
		id = "spirit-driftwood-sprite",
		name = "Driftwood Sprite",
		rarity = "Common",
		perk = "rampCoins",
		amount = 0.10,
		text = "+10% ramp coins",
		pearls = 40,
	},
	{
		id = "spirit-foam-puff",
		name = "Foam Puff",
		rarity = "Common",
		perk = "towTime",
		amount = 0.10,
		text = "Tows 10% shorter",
		pearls = 40,
	},
	{
		id = "spirit-pebble-pal",
		name = "Pebble Pal",
		rarity = "Common",
		perk = "weight",
		amount = 0.05,
		text = "+5% fish weight",
		pearls = 40,
	},
	{
		id = "spirit-sand-swirl",
		name = "Sand Swirl",
		rarity = "Uncommon",
		perk = "sellValue",
		amount = 0.10,
		text = "+10% sell value",
		pearls = 120,
	},
	{
		id = "spirit-coral-flame",
		name = "Coral Flame",
		rarity = "Uncommon",
		perk = "tankIncome",
		amount = 0.10,
		text = "+10% tank income",
		pearls = 120,
	},
	{
		id = "spirit-fog-ghostlight",
		name = "Fog Ghostlight",
		rarity = "Uncommon",
		perk = "baitSave",
		amount = 0.10,
		text = "10% free casts",
		pearls = 120,
	},
}

local byId: { [string]: Spirit } = {}
for _, s in list do
	byId[s.id] = s
end

local Spirits = {}
Spirits.list = list
Spirits.byId = byId
Spirits.SECOND_SLOT_REBIRTH = 3

function Spirits.slots(rebirths: number): number
	return if rebirths >= Spirits.SECOND_SLOT_REBIRTH then 2 else 1
end

-- Sum of one perk across the equipped spirits (0 when none). Works on any profile table that has
-- `spiritsEquipped` (older saves may not have it yet).
function Spirits.perk(profile: any, kind: PerkKind): number
	local total = 0
	for _, id in profile.spiritsEquipped or {} do
		local s = byId[id]
		if s and s.perk == kind then
			total += s.amount
		end
	end
	return total
end

return table.freeze(Spirits)
