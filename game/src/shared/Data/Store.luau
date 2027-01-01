--!strict
-- Robux store (board 4.11 / 5.5). Fish and rarities are never for sale; everything here is speed or style.
-- robloxId is the Game Pass id (passes) or Developer Product id (products). 0 = not created yet:
-- the store shows the item but the button says "Soon" and nothing is sold.

local Types = require(script.Parent.Parent.Types)

export type StoreItem = {
	id: string,
	kind: "pass" | "product",
	tab: "Packs" | "Passes" | "Boosts" | "Coins" | "Pearls",
	name: string,
	meta: string,
	icon: string,
	robux: number,
	robloxId: number,
	rarity: string, -- card colour
	tag: string?,
	once: boolean?, -- one per player
	newPlayers: boolean?, -- only before the first rebirth
	endsAt: number?, -- unix time a limited pack leaves the Store; set it when the pack goes on sale
	grants: { Types.Reward }?, -- products only
}

local items: { StoreItem } = {
	-- Packs (Brain/Design/Packs and offers.md): everything inside is shown before buying, nothing random.
	-- The icons are stand-ins until the pack pictures are uploaded.
	{
		id = "starter-pack",
		kind = "product",
		tab = "Packs",
		name = "Starter Pack",
		meta = "Clownfish Board and rod skin, 25M coins, 10 Spinners.",
		icon = "clownfish",
		robux = 99,
		robloxId = 0,
		rarity = "Rare",
		tag = "New players",
		once = true,
		newPlayers = true,
		grants = {
			{
				kind = "ride",
				id = "ride-clownfish-board",
				amount = 1,
				label = "Board",
				icon = "ride-clownfish-board",
			},
			{
				kind = "style",
				id = "rodskin-clownfish",
				amount = 1,
				label = "Rod skin",
				icon = "rodskin-clownfish",
			},
			{
				kind = "coins",
				amount = 25_000_000,
				label = "25M",
				icon = "coins",
			},
			{
				kind = "bait",
				id = "bait-spinner",
				amount = 10,
				label = "×10",
				icon = "bait-spinner",
			},
		},
	},
	{
		id = "kraken-pack",
		kind = "product",
		tab = "Packs",
		name = "Kraken Pack",
		meta = "Kraken Board, rod skin and ink splash trail.",
		icon = "kraken",
		robux = 499,
		robloxId = 0,
		rarity = "Legendary",
		tag = "Limited",
		once = true,
		grants = {
			{
				kind = "ride",
				id = "ride-kraken-board",
				amount = 1,
				label = "Board",
				icon = "ride-kraken-board",
			},
			{
				kind = "style",
				id = "rodskin-kraken",
				amount = 1,
				label = "Rod skin",
				icon = "rodskin-kraken",
			},
			{
				kind = "style",
				id = "trail-ink",
				amount = 1,
				label = "Ink trail",
				icon = "trail-ink",
			},
		},
	},
	{
		id = "lucky-pack",
		kind = "product",
		tab = "Packs",
		name = "Lucky Pack",
		meta = "45 min of 2× Luck and 2× Weight, 5 Golden Lures.",
		icon = "boost-luck",
		robux = 199,
		robloxId = 0,
		rarity = "Uncommon",
		tag = "-49%",
		grants = {
			{
				kind = "boost",
				id = "luck",
				amount = 45,
				label = "45 min",
				icon = "boost-luck",
			},
			{
				kind = "boost",
				id = "weight",
				amount = 45,
				label = "45 min",
				icon = "boost-weight",
			},
			{
				kind = "bait",
				id = "bait-golden-lure",
				amount = 5,
				label = "×5",
				icon = "bait-golden-lure",
			},
		},
	},
	{
		id = "vip",
		kind = "pass",
		tab = "Passes",
		name = "VIP",
		meta = "Golden name tag, +10% coins.",
		icon = "pass-vip",
		robux = 499,
		robloxId = 0,
		rarity = "Legendary",
		tag = "Best seller",
	},
	{
		id = "2x-coins",
		kind = "pass",
		tab = "Passes",
		name = "2× Coins",
		meta = "Earn twice the coins from fishing.",
		icon = "pass-2x-coins",
		robux = 399,
		robloxId = 0,
		rarity = "Common",
	},
	{
		id = "lucky-charm",
		kind = "pass",
		tab = "Passes",
		name = "Lucky Charm",
		meta = "+25% luck: a higher chance of rare fish.",
		icon = "pass-lucky-charm",
		robux = 299,
		robloxId = 0,
		rarity = "Uncommon",
	},
	{
		id = "auto-collect",
		kind = "pass",
		tab = "Passes",
		name = "Auto-Collect",
		meta = "Automatically collects your tank coins.",
		icon = "pass-auto-collect",
		robux = 199,
		robloxId = 0,
		rarity = "Rare",
	},
	{
		id = "bigger-bag",
		kind = "pass",
		tab = "Passes",
		name = "Bigger Bag",
		meta = "+40 bag space to hold more fish.",
		icon = "ui-bag",
		robux = 249,
		robloxId = 0,
		rarity = "Epic",
	},
	{
		id = "fast-reel",
		kind = "pass",
		tab = "Passes",
		name = "Fast Reel",
		meta = "Shorter tows: reel in fish much faster.",
		icon = "pass-fast-reel",
		robux = 149,
		robloxId = 0,
		rarity = "Legendary",
	},
	{
		id = "boost-luck",
		kind = "product",
		tab = "Boosts",
		name = "2× Luck",
		meta = "15 minutes",
		icon = "boost-luck",
		robux = 49,
		robloxId = 0,
		rarity = "Uncommon",
		grants = {
			{ kind = "boost", id = "luck", amount = 15, label = "15 min", icon = "boost-luck" },
		},
	},
	{
		id = "boost-weight",
		kind = "product",
		tab = "Boosts",
		name = "2× Weight",
		meta = "15 minutes · heavier catches",
		icon = "boost-weight",
		robux = 49,
		robloxId = 0,
		rarity = "Uncommon",
		grants = {
			{ kind = "boost", id = "weight", amount = 15, label = "15 min", icon = "boost-weight" },
		},
	},
	{
		id = "golden-lures",
		kind = "product",
		tab = "Boosts",
		name = "Golden Lure ×5",
		meta = "The best bait in the game",
		icon = "bait-golden-lure",
		robux = 99,
		robloxId = 0,
		rarity = "Legendary",
		grants = {
			{
				kind = "bait",
				id = "bait-golden-lure",
				amount = 5,
				label = "×5",
				icon = "bait-golden-lure",
			},
		},
	},
	{
		id = "coin-pouch",
		kind = "product",
		tab = "Coins",
		name = "Coin Pouch",
		meta = "25M coins",
		icon = "coins-pouch",
		robux = 49,
		robloxId = 0,
		rarity = "Uncommon",
		grants = { { kind = "coins", amount = 25_000_000, label = "25M", icon = "coins" } },
	},
	{
		id = "coin-chest",
		kind = "product",
		tab = "Coins",
		name = "Coin Chest",
		meta = "300M coins",
		icon = "coins-chest",
		robux = 399,
		robloxId = 0,
		rarity = "Legendary",
		grants = { { kind = "coins", amount = 300_000_000, label = "300M", icon = "coins" } },
	},
	-- Pearls (premium currency, Brain/Design/Pearls.md). Bigger packs add a bonus.
	{
		id = "pearls-handful",
		kind = "product",
		tab = "Pearls",
		name = "Handful of Pearls",
		meta = "20 pearls",
		icon = "pearl",
		robux = 25,
		robloxId = 0,
		rarity = "Uncommon",
		grants = { { kind = "pearls", amount = 20, label = "20", icon = "pearl" } },
	},
	{
		id = "pearls-pouch",
		kind = "product",
		tab = "Pearls",
		name = "Pearl Pouch",
		meta = "110 pearls (+10%)",
		icon = "pearl",
		robux = 125,
		robloxId = 0,
		rarity = "Rare",
		grants = { { kind = "pearls", amount = 110, label = "110", icon = "pearl" } },
	},
	{
		id = "pearls-chest",
		kind = "product",
		tab = "Pearls",
		name = "Pearl Chest",
		meta = "600 pearls (+20%)",
		icon = "pearl",
		robux = 625,
		robloxId = 0,
		rarity = "Epic",
		tag = "Popular",
		grants = { { kind = "pearls", amount = 600, label = "600", icon = "pearl" } },
	},
	{
		id = "pearls-treasure",
		kind = "product",
		tab = "Pearls",
		name = "Pearl Treasure",
		meta = "1,300 pearls (+30%)",
		icon = "pearl",
		robux = 1250,
		robloxId = 0,
		rarity = "Legendary",
		tag = "Best value",
		grants = { { kind = "pearls", amount = 1300, label = "1.3K", icon = "pearl" } },
	},
}

local byId: { [string]: StoreItem } = {}
local byRobloxId: { [number]: StoreItem } = {}
for _, item in items do
	byId[item.id] = item
	if item.robloxId ~= 0 then
		byRobloxId[item.robloxId] = item
	end
end

-- Why this player can't buy the item now, or nil. The client greys the button with it, the server refuses with it.
local function blocked(profile: Types.PlayerProfile, item: StoreItem, now: number): string?
	if item.once and profile.bought[item.id] then
		return "You already have this"
	elseif item.newPlayers and profile.rebirths > 0 then
		return "Only for new players"
	elseif item.endsAt and now >= item.endsAt then
		return "This pack is gone"
	end
	return nil
end

return table.freeze({
	blocked = blocked,
	items = items,
	byId = byId,
	byRobloxId = byRobloxId,
})
