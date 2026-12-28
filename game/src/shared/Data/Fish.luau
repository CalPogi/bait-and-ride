--!strict
-- Every catchable species (base 66 + Update 1 Frozen Fjord 24 + Update 2 Abyssal Trench 24).
-- id matches the icon file in assets/art/icons. A catch rolls a weight inside its range and the model
-- scales with it. Nothing weighs under 5 kg, because lighter fish can't be seen in a tank: small kinds
-- are heavier than real ones, in about their real order. Minimums rise with rarity: Legendary from
-- 2,000 kg, Mythic from 10,000, Divine from 50,000, Secret from 100,000.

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
	{ "clownfish", "Clownfish", 11, 35 },
	{ "blue-tang", "Blue Tang", 14, 35 },
	{ "yellow-tang", "Yellow Tang", 11, 35 },
	{ "damselfish", "Damselfish", 9.5, 28 },
	{ "wrasse", "Wrasse", 11, 40 },
	{ "pipefish", "Pipefish", 5.5, 22 },
	{ "grouper", "Grouper", 21, 125 },
})
add(0, "Shallows", "Common", {
	{ "goatfish", "Goatfish", 14, 40 },
	{ "red-snapper", "Red Snapper", 16, 70 },
	{ "goby", "Goby", 6.5, 27 },
	{ "flounder", "Flounder", 13, 65 },
})
add(0, "Open sea", "Common", {
	{ "cod", "Cod", 15, 75 },
	{ "sardine", "Sardine", 9.5, 24 },
	{ "mackerel", "Mackerel", 13, 45 },
})
add(0, "Reef", "Uncommon", {
	{ "butterflyfish", "Butterflyfish", 12, 30 },
	{ "moorish-idol", "Moorish Idol", 11, 35 },
	{ "triggerfish", "Triggerfish", 15, 50 },
	{ "cowfish", "Cowfish", 11, 40 },
	{ "pufferfish", "Pufferfish", 15, 45 },
	{ "seahorse", "Seahorse", 6, 16 },
	{ "frogfish", "Frogfish", 9.5, 50 },
	{ "moray-eel", "Moray Eel", 23, 105 },
	{ "octopus", "Octopus", 18, 90 },
	{ "cuttlefish", "Cuttlefish", 15, 75 },
})
add(0, "Open sea", "Uncommon", {
	{ "stingray", "Stingray", 23, 140 },
	{ "moon-jelly", "Moon Jelly", 13, 50 },
	{ "barracuda", "Barracuda", 25, 120 },
	{ "salmon", "Salmon", 24, 95 },
	{ "bluefin-tuna", "Bluefin Tuna", 50, 600 },
})
add(0, "Reef", "Rare", {
	{ "angelfish", "Angelfish", 14, 40 },
	{ "parrotfish", "Parrotfish", 17, 60 },
	{ "lionfish", "Lionfish", 15, 45 },
	{ "hammerhead", "Hammerhead", 80, 450 },
})
add(0, "Open sea", "Rare", {
	{ "lanternfish", "Lanternfish", 5.5, 22 },
	{ "flying-fish", "Flying Fish", 11, 40 },
	{ "mahi-mahi", "Mahi-mahi", 35, 100 },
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
	{ "mandarinfish", "Mandarinfish", 9.5, 28 },
	{ "anglerfish", "Anglerfish", 22, 130 },
})
add(0, "Open sea", "Epic", {
	{ "sailfish", "Sailfish", 50, 135 },
	{ "manta-ray", "Manta Ray", 300, 2000 },
	{ "whale-shark", "Whale Shark", 5000, 20000 },
	{ "narwhal", "Narwhal", 800, 1600 },
	{ "orca", "Orca", 2000, 6000 },
})
add(0, "Deep sea", "Epic", {
	{ "oarfish", "Oarfish", 50, 270 },
	{ "giant-squid", "Giant Squid", 100, 900 },
	{ "coelacanth", "Coelacanth", 60, 145 },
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

-- An update has no Commons: its own fish from Uncommon to Mythic, and its top rarity (Data/Odds).
-- Update 1 · Frozen Fjord ----------------------------------------------------
add(1, "Fjord", "Uncommon", {
	{ "polar-cod", "Polar Cod", 12, 30 },
	{ "arctic-char", "Arctic Char", 16, 70 },
	{ "capelin", "Capelin", 7.5, 20 },
	{ "silver-herring", "Silver Herring", 11, 35 },
	{ "ice-goby", "Ice Goby", 7, 24 },
	{ "snow-sculpin", "Snow Sculpin", 10, 40 },
	{ "lumpsucker", "Lumpsucker", 16, 65 },
	{ "icefish", "Icefish", 13, 50 },
	{ "wolffish", "Wolffish", 24, 95 },
	{ "halibut", "Halibut", 30, 190 },
	{ "rockfish", "Rockfish", 16, 70 },
	{ "arctic-grayling", "Arctic Grayling", 14, 55 },
	{ "ice-lanternfish", "Ice Lanternfish", 5.5, 22 },
})
add(1, "Fjord", "Rare", {
	{ "arctic-skate", "Arctic Skate", 29, 130 },
	{ "lingcod", "Lingcod", 21, 125 },
	{ "snow-grouper", "Snow Grouper", 29, 130 },
	{ "king-salmon", "King Salmon", 30, 120 },
})
add(1, "Fjord", "Epic", {
	{ "greenland-shark", "Greenland Shark", 400, 1400 },
	{ "glacier-sturgeon", "Glacier Sturgeon", 100, 900 },
	{ "frost-barracuda", "Frost Barracuda", 40, 120 },
})
add(1, "Fjord", "Legendary", {
	{ "frost-marlin", "Frost Marlin", 2500, 10000 },
	{ "crystal-swordfish", "Crystal Swordfish", 3000, 12000 },
})
add(1, "Fjord", "Mythic", { { "frost-wyrmfish", "Frost Wyrmfish", 12000, 60000 } })
add(1, "Fjord", "Divine", { { "aurora-leviathan", "Aurora Leviathan", 50000, 200000 } })

-- Update 2 · Abyssal Trench --------------------------------------------------
add(2, "Trench", "Uncommon", {
	{ "hatchetfish", "Hatchetfish", 6, 16 },
	{ "bristlemouth", "Bristlemouth", 5, 15 },
	{ "snailfish", "Snailfish", 8.5, 35 },
	{ "rattail", "Rattail", 14, 55 },
	{ "cusk-eel", "Cusk Eel", 16, 65 },
	{ "spookfish", "Spookfish", 10, 40 },
	{ "lanternshark", "Lanternshark", 10, 40 },
	{ "viperfish", "Viperfish", 6.5, 27 },
	{ "barreleye", "Barreleye", 6.5, 27 },
	{ "blobfish", "Blobfish", 20, 80 },
	{ "loosejaw", "Loosejaw", 6.5, 27 },
	{ "ghost-shark", "Ghost Shark", 20, 80 },
	{ "sabertooth-fish", "Sabertooth", 8.5, 35 },
})
add(2, "Trench", "Rare", {
	{ "gulper-eel", "Gulper Eel", 20, 80 },
	{ "black-dragonfish", "Black Dragonfish", 8.5, 35 },
	{ "tripod-fish", "Tripod Fish", 16, 65 },
	{ "sixgill-shark", "Sixgill Shark", 200, 700 },
})
add(2, "Trench", "Epic", {
	{ "fangtooth", "Fangtooth", 10, 40 },
	{ "goblin-shark", "Goblin Shark", 100, 450 },
	{ "frilled-shark", "Frilled Shark", 50, 135 },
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
