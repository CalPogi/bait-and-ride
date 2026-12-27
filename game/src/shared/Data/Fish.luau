--!strict
-- Every catchable species (base 66 + Update 1 Frozen Fjord 24 + Update 2 Abyssal Trench 24).
-- id matches the icon file in assets/art/icons. Weight ranges are first-pass and loosely
-- realistic; a catch rolls inside them and the model scales with the weight. Minimums rise with rarity:
-- Legendary from 2,000 kg, Mythic from 10,000, Divine from 50,000, Secret from 100,000.

local Types = require(script.Parent.Parent.Types)

type Species = Types.Species
type RarityId = Types.RarityId

local list: { Species } = {}

local function add(update: number, zone: string, rarity: RarityId, rows: { { any } })
	for _, row in rows do
		table.insert(
			list,
			table.freeze({
				id = row[1] :: string,
				name = row[2] :: string,
				minKg = row[3] :: number,
				maxKg = row[4] :: number,
				rarity = rarity,
				zone = zone,
				update = update,
			})
		)
	end
end

-- Base game ------------------------------------------------------------------
add(0, "Reef", "Common", {
	{ "clownfish", "Clownfish", 0.1, 0.7 },
	{ "blue-tang", "Blue Tang", 0.2, 1 },
	{ "yellow-tang", "Yellow Tang", 0.1, 0.6 },
	{ "damselfish", "Damselfish", 0.05, 0.3 },
	{ "wrasse", "Wrasse", 0.1, 0.8 },
	{ "pipefish", "Pipefish", 0.01, 0.1 },
	{ "grouper", "Grouper", 2, 40 },
})
add(0, "Shallows", "Common", {
	{ "goatfish", "Goatfish", 0.2, 1.2 },
	{ "red-snapper", "Red Snapper", 0.5, 6 },
	{ "goby", "Goby", 0.02, 0.2 },
	{ "flounder", "Flounder", 0.3, 4 },
})
add(0, "Open sea", "Common", {
	{ "cod", "Cod", 0.5, 8 },
	{ "sardine", "Sardine", 0.05, 0.2 },
	{ "mackerel", "Mackerel", 0.2, 1.5 },
})
add(0, "Reef", "Uncommon", {
	{ "butterflyfish", "Butterflyfish", 0.1, 0.5 },
	{ "moorish-idol", "Moorish Idol", 0.1, 0.6 },
	{ "triggerfish", "Triggerfish", 0.3, 2.5 },
	{ "cowfish", "Cowfish", 0.1, 0.8 },
	{ "pufferfish", "Pufferfish", 0.3, 2 },
	{ "seahorse", "Seahorse", 0.01, 0.05 },
	{ "frogfish", "Frogfish", 0.1, 1.5 },
	{ "moray-eel", "Moray Eel", 2, 25 },
	{ "octopus", "Octopus", 1, 15 },
	{ "cuttlefish", "Cuttlefish", 0.5, 8 },
})
add(0, "Open sea", "Uncommon", {
	{ "stingray", "Stingray", 3, 60 },
	{ "moon-jelly", "Moon Jelly", 0.2, 2 },
	{ "barracuda", "Barracuda", 3, 40 },
	{ "salmon", "Salmon", 2, 20 },
	{ "bluefin-tuna", "Bluefin Tuna", 50, 600 },
})
add(0, "Reef", "Rare", {
	{ "angelfish", "Angelfish", 0.2, 1.2 },
	{ "parrotfish", "Parrotfish", 0.5, 4 },
	{ "lionfish", "Lionfish", 0.3, 2 },
	{ "hammerhead", "Hammerhead", 80, 450 },
})
add(0, "Open sea", "Rare", {
	{ "lanternfish", "Lanternfish", 0.01, 0.1 },
	{ "flying-fish", "Flying Fish", 0.1, 0.8 },
	{ "mahi-mahi", "Mahi-mahi", 5, 30 },
	{ "swordfish", "Swordfish", 50, 500 },
	{ "sunfish", "Ocean Sunfish", 200, 2000 },
	{ "sea-turtle", "Sea Turtle", 50, 300 },
	{ "dolphin", "Dolphin", 100, 600 },
	{ "sawfish", "Sawfish", 100, 600 },
	{ "great-white", "Great White", 500, 2500 },
	{ "thresher-shark", "Thresher Shark", 150, 500 },
	{ "tiger-shark", "Tiger Shark", 300, 900 },
	{ "beluga", "Beluga", 700, 1600 },
})
add(0, "Reef", "Epic", {
	{ "mandarinfish", "Mandarinfish", 0.05, 0.3 },
	{ "anglerfish", "Anglerfish", 1, 50 },
})
add(0, "Open sea", "Epic", {
	{ "sailfish", "Sailfish", 20, 100 },
	{ "manta-ray", "Manta Ray", 300, 2000 },
	{ "whale-shark", "Whale Shark", 5000, 20000 },
	{ "narwhal", "Narwhal", 800, 1600 },
	{ "orca", "Orca", 2000, 6000 },
})
add(0, "Deep sea", "Epic", {
	{ "oarfish", "Oarfish", 50, 270 },
	{ "giant-squid", "Giant Squid", 100, 900 },
	{ "coelacanth", "Coelacanth", 50, 120 },
	{ "megalodon", "Megalodon", 20000, 60000 },
})
add(0, "Deep sea", "Legendary", {
	{ "kraken", "Royal Kraken", 10000, 50000 },
	{ "golden-turtle", "Golden Turtle", 2000, 8000 },
	{ "blue-whale", "Starcrown Whale", 50000, 150000 },
	{ "crystal-marlin", "Crystal Marlin", 2500, 10000 },
	{ "dragon-arowana", "Dragon Arowana", 2000, 9000 },
	{ "leafy-seadragon", "Leafy Seadragon", 2000, 8000 },
})
add(0, "Deep sea", "Mythic", {
	{ "sea-serpent", "Tidecaller Serpent", 15000, 75000 },
	{ "phoenix-fish", "Phoenix Fish", 10000, 50000 },
	{ "sakura-bream", "Sakura Bream", 10000, 45000 },
	{ "storm-swordfish", "Storm Swordfish", 12000, 60000 },
})

-- Update 1 · Frozen Fjord ----------------------------------------------------
add(1, "Fjord", "Common", {
	{ "polar-cod", "Polar Cod", 0.1, 0.5 },
	{ "arctic-char", "Arctic Char", 0.5, 6 },
	{ "capelin", "Capelin", 0.02, 0.1 },
	{ "silver-herring", "Silver Herring", 0.1, 0.6 },
	{ "ice-goby", "Ice Goby", 0.02, 0.15 },
	{ "snow-sculpin", "Snow Sculpin", 0.1, 1 },
	{ "lumpsucker", "Lumpsucker", 0.5, 5 },
})
add(1, "Fjord", "Uncommon", {
	{ "icefish", "Icefish", 0.2, 2 },
	{ "wolffish", "Wolffish", 2, 20 },
	{ "halibut", "Halibut", 5, 200 },
	{ "rockfish", "Rockfish", 0.5, 6 },
	{ "arctic-grayling", "Arctic Grayling", 0.3, 3 },
	{ "ice-lanternfish", "Ice Lanternfish", 0.01, 0.1 },
})
add(1, "Fjord", "Rare", {
	{ "arctic-skate", "Arctic Skate", 5, 60 },
	{ "lingcod", "Lingcod", 2, 40 },
	{ "snow-grouper", "Snow Grouper", 5, 60 },
	{ "king-salmon", "King Salmon", 5, 50 },
})
add(1, "Fjord", "Epic", {
	{ "greenland-shark", "Greenland Shark", 400, 1400 },
	{ "glacier-sturgeon", "Glacier Sturgeon", 100, 900 },
	{ "frost-barracuda", "Frost Barracuda", 10, 60 },
})
add(1, "Fjord", "Legendary", {
	{ "frost-marlin", "Frost Marlin", 2500, 10000 },
	{ "crystal-swordfish", "Crystal Swordfish", 3000, 12000 },
})
add(1, "Fjord", "Mythic", { { "frost-wyrmfish", "Frost Wyrmfish", 12000, 60000 } })
add(1, "Fjord", "Divine", { { "aurora-leviathan", "Aurora Leviathan", 50000, 200000 } })

-- Update 2 · Abyssal Trench --------------------------------------------------
add(2, "Trench", "Common", {
	{ "hatchetfish", "Hatchetfish", 0.01, 0.05 },
	{ "bristlemouth", "Bristlemouth", 0.005, 0.03 },
	{ "snailfish", "Snailfish", 0.05, 0.5 },
	{ "rattail", "Rattail", 0.3, 3 },
	{ "cusk-eel", "Cusk Eel", 0.5, 5 },
	{ "spookfish", "Spookfish", 0.1, 1 },
	{ "lanternshark", "Lanternshark", 0.1, 1 },
})
add(2, "Trench", "Uncommon", {
	{ "viperfish", "Viperfish", 0.02, 0.2 },
	{ "barreleye", "Barreleye", 0.02, 0.2 },
	{ "blobfish", "Blobfish", 1, 10 },
	{ "loosejaw", "Loosejaw", 0.02, 0.2 },
	{ "ghost-shark", "Ghost Shark", 1, 10 },
	{ "sabertooth-fish", "Sabertooth", 0.05, 0.5 },
})
add(2, "Trench", "Rare", {
	{ "gulper-eel", "Gulper Eel", 1, 10 },
	{ "black-dragonfish", "Black Dragonfish", 0.05, 0.5 },
	{ "tripod-fish", "Tripod Fish", 0.5, 5 },
	{ "sixgill-shark", "Sixgill Shark", 200, 700 },
})
add(2, "Trench", "Epic", {
	{ "fangtooth", "Fangtooth", 0.1, 1 },
	{ "goblin-shark", "Goblin Shark", 100, 450 },
	{ "frilled-shark", "Frilled Shark", 20, 100 },
})
add(2, "Trench", "Legendary", {
	{ "megamouth", "Megamouth", 2000, 9000 },
	{ "angler-king", "Angler King", 2500, 10000 },
})
add(2, "Trench", "Mythic", { { "abyssal-leviathan", "Abyssal Leviathan", 50000, 200000 } })
add(2, "Trench", "Secret", { { "void-fish", "Void Fish", 100000, 400000 } })

local byId: { [string]: Species } = {}
local byRarity: { [string]: { Species } } = {}
for _, s in list do
	assert(byId[s.id] == nil, "duplicate fish id " .. s.id)
	byId[s.id] = s
	local bucket = byRarity[s.rarity]
	if not bucket then
		bucket = {}
		byRarity[s.rarity] = bucket
	end
	table.insert(bucket, s)
end

return table.freeze({
	list = table.freeze(list),
	byId = table.freeze(byId),
	byRarity = table.freeze(byRarity),
})
