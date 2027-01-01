--!strict
-- Pets and the eggs they hatch from (Brain/Design/Pets.md). A proposal until Kiel okays it: nothing uses it yet.

export type Pet = {
	id: string, -- also the picture's id, after "pet-"
	name: string,
	rarity: string,
	percent: number, -- chance in its egg
	perk: string, -- what the UI shows
}
export type Egg = {
	id: string,
	name: string,
	tab: string,
	cost1: number, -- pearls
	cost10: number,
	sure: number, -- an Epic or better at the latest in this many eggs
	pets: { Pet },
	soon: string?, -- not out yet: what the page says instead
}

local function pet(id: string, name: string, rarity: string, percent: number, perk: string): Pet
	return { id = id, name = name, rarity = rarity, percent = percent, perk = perk }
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
			pet("fox", "Tide Fox", "Legendary", 3, "+20% luck"),
			pet("dragon", "Coral Dragon", "Epic", 4, "+15% luck"),
			pet("parrot", "Pirate Parrot", "Epic", 4, "+20% sell value"),
			pet("axolotl", "Bubble Axolotl", "Rare", 5.5, "+10% luck"),
			pet("capybara", "Captain Capy", "Rare", 5.5, "+15% tank coins"),
			pet("redpanda", "Surf Panda", "Rare", 5.5, "+15% wave coins"),
			pet("gull", "Snack Gull", "Uncommon", 9.5, "+10% sell value"),
			pet("otter", "Clam Otter", "Uncommon", 9.5, "+10% tank coins"),
			pet("cat", "Snorkel Cat", "Uncommon", 9.5, "Fish tire 10% faster"),
			pet("duck", "Puddle Duck", "Common", 11, "+5% wave coins"),
			pet("hermit", "Shelly Crab", "Common", 11, "+5% sell value"),
			pet("frog", "Lily Frog", "Common", 11, "10% free bait"),
			pet("pup", "Beach Pup", "Common", 11, "+5% fish weight"),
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

local byId: { [string]: Pet } = {}
for _, egg in eggs do
	for _, p in egg.pets do
		byId[p.id] = p
	end
end

return table.freeze({
	eggs = eggs,
	byId = byId,
	-- pearls back for a pet the player already has
	AGAIN = table.freeze({ Common = 5, Uncommon = 8, Rare = 12, Epic = 25, Legendary = 60 }) :: {
		[string]: number,
	},
})
