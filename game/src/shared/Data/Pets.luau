--!strict
-- Pets and the eggs they hatch from (Brain/Design/Pets.md; Kiel's okay 2027-01-02). Eggs are hatched on Draws
-- (server/Systems/DrawSystem), one or two pets come along (server/Systems/PetSystem).

export type PerkKind =
	"luck"
	| "rampCoins"
	| "towTime"
	| "weight"
	| "sellValue"
	| "tankIncome"
	| "baitSave"

export type Pet = {
	id: string, -- also the picture's id, after "pet-"
	name: string,
	rarity: string,
	percent: number, -- chance in its egg
	perk: string, -- what the UI shows
	kind: PerkKind,
	amount: number, -- fraction: 0.05 = 5%
}
export type Egg = {
	id: string,
	name: string,
	tab: string,
	cost1: number, -- pearls; 0: never sold, only won
	cost10: number,
	sure: number, -- an Epic or better at the latest in this many eggs
	pets: { Pet },
	won: string?, -- where an egg that is never sold comes from
	soon: string?, -- not out yet: what the page says instead
	again: boolean?, -- holds pets of another egg: no page of its own in the index
}

local function pet(
	id: string,
	name: string,
	rarity: string,
	percent: number,
	perk: string,
	kind: PerkKind,
	amount: number
): Pet
	return {
		id = id,
		name = name,
		rarity = rarity,
		percent = percent,
		perk = perk,
		kind = kind,
		amount = amount,
	}
end

local eggs: { Egg } = {
	{
		id = "egg-reef",
		name = "Reef Egg",
		tab = "Reef",
		cost1 = 25,
		cost10 = 225,
		sure = 50,
		pets = {
			pet("fox", "Tide Fox", "Legendary", 3, "+20% luck", "luck", 0.2),
			pet("dragon", "Coral Dragon", "Epic", 4, "+15% luck", "luck", 0.15),
			pet("parrot", "Pirate Parrot", "Epic", 4, "+20% sell value", "sellValue", 0.2),
			pet("axolotl", "Bubble Axolotl", "Rare", 5.5, "+10% luck", "luck", 0.1),
			pet("capybara", "Captain Capy", "Rare", 5.5, "+15% tank coins", "tankIncome", 0.15),
			pet("redpanda", "Surf Panda", "Rare", 5.5, "+15% wave coins", "rampCoins", 0.15),
			pet("gull", "Snack Gull", "Uncommon", 9.5, "+10% sell value", "sellValue", 0.1),
			pet("otter", "Clam Otter", "Uncommon", 9.5, "+10% tank coins", "tankIncome", 0.1),
			pet("cat", "Snorkel Cat", "Uncommon", 9.5, "Fish tire 10% faster", "towTime", 0.1),
			pet("duck", "Puddle Duck", "Common", 11, "+5% wave coins", "rampCoins", 0.05),
			pet("hermit", "Shelly Crab", "Common", 11, "+5% sell value", "sellValue", 0.05),
			pet("frog", "Lily Frog", "Common", 11, "10% free bait", "baitSave", 0.1),
			pet("pup", "Beach Pup", "Common", 11, "+5% fish weight", "weight", 0.05),
		},
	},
	{
		-- only an Epic or better, in the same shares as in the Reef Egg
		id = "egg-storm",
		name = "Storm Egg",
		tab = "Storm",
		cost1 = 0,
		cost10 = 0,
		sure = 1,
		won = "Win it in Kraken Hunt",
		again = true,
		pets = {
			pet("fox", "Tide Fox", "Legendary", 28, "+20% luck", "luck", 0.2),
			pet("dragon", "Coral Dragon", "Epic", 36, "+15% luck", "luck", 0.15),
			pet("parrot", "Pirate Parrot", "Epic", 36, "+20% sell value", "sellValue", 0.2),
		},
	},
	{
		id = "egg-frost",
		name = "Frost Egg",
		tab = "Frost",
		cost1 = 25,
		cost10 = 225,
		sure = 50,
		pets = {},
		soon = "Comes with Frozen Fjord",
	},
	{
		id = "egg-abyss",
		name = "Abyss Egg",
		tab = "Abyss",
		cost1 = 25,
		cost10 = 225,
		sure = 50,
		pets = {},
		soon = "Comes with Abyssal Trench",
	},
}

local list: { Pet } = {} -- every pet once, the best first
local byId: { [string]: Pet } = {}
local eggById: { [string]: Egg } = {}
for _, egg in eggs do
	eggById[egg.id] = egg
	for _, p in egg.pets do
		if not byId[p.id] then
			byId[p.id] = p
			table.insert(list, p)
		end
	end
end

-- The seven spirits of before 2027-01-02 and the pet with the same bonus, as large or larger.
local SPIRITS: { [string]: string } = {
	["spirit-bubble-wisp"] = "axolotl",
	["spirit-driftwood-sprite"] = "redpanda",
	["spirit-foam-puff"] = "cat",
	["spirit-pebble-pal"] = "pup",
	["spirit-sand-swirl"] = "gull",
	["spirit-coral-flame"] = "otter",
	["spirit-fog-ghostlight"] = "frog",
}

local Pets = {}
Pets.eggs = eggs
Pets.eggById = eggById
Pets.list = list
Pets.byId = byId
Pets.SPIRITS = SPIRITS
Pets.SECOND_SLOT_REBIRTH = 3
Pets.SURE = { Epic = true, Legendary = true } :: { [string]: boolean } -- what the guarantee gives
-- pearls back for a pet the player already has
Pets.AGAIN = table.freeze({ Common = 5, Uncommon = 8, Rare = 12, Epic = 25, Legendary = 60 }) :: {
	[string]: number,
}
-- Chance that a landed fish brings pearls, and how many
Pets.PEARL_CHANCE = 0.05
Pets.PEARLS = table.freeze({
	Rare = 1,
	Epic = 2,
	Legendary = 5,
	Mythic = 10,
	Divine = 10,
	Secret = 10,
}) :: { [string]: number }

-- How many pets come along.
function Pets.slots(rebirths: number): number
	return if rebirths >= Pets.SECOND_SLOT_REBIRTH then 2 else 1
end

-- Sum of one bonus over the pets that came along.
function Pets.perk(profile: any, kind: PerkKind): number
	local total = 0
	for _, id in profile.petsOut or {} do
		local p = byId[id]
		if p and p.kind == kind then
			total += p.amount
		end
	end
	return total
end

return table.freeze(Pets)
