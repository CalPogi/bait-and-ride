--!strict
-- Rotating bait-shop stock (design board 3.1, "Bait shop stock · Restock 2:14").
-- Every RESTOCK_SECONDS the server rolls 4 paid baits and how many packs of each are in stock.
-- Every player gets that same offer with their own counts, so nobody can buy it out for others.
-- Published for the HUD as ReplicatedStorage attributes:
--   BaitStock  = "bait-spinner:6,bait-fly:3,bait-jig:2,bait-golden-lure:1"
--   BaitRestockAt = server time of the next restock
-- and per player as the attribute BaitBought = "bait-fly:3,..." (packs bought this restock).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage.Shared.Data.Gear)

local RESTOCK_SECONDS = 300
local SLOTS = 4
-- Roll weight per bait (cheap baits show up often, the Golden Lure rarely) and max packs.
local POOL: { { id: string, weight: number, maxPacks: number } } = {
	{ id = "bait-bread", weight = 30, maxPacks = 8 },
	{ id = "bait-pellets", weight = 26, maxPacks = 7 },
	{ id = "bait-spinner", weight = 22, maxPacks = 6 },
	{ id = "bait-fly", weight = 18, maxPacks = 5 },
	{ id = "bait-crankbait", weight = 14, maxPacks = 4 },
	{ id = "bait-popper", weight = 10, maxPacks = 3 },
	{ id = "bait-chum", weight = 8, maxPacks = 3 },
	{ id = "bait-jig", weight = 6, maxPacks = 2 },
	{ id = "bait-golden-lure", weight = 2, maxPacks = 1 },
}

local rng = Random.new()
local stock: { [string]: number } = {} -- bait id → packs offered this restock
local order: { string } = {}
-- By user id and kept when they leave, so joining again gives no second helping.
local bought: { [number]: { [string]: number } } = {}

local BaitStock = {}

local function encode(map: { [string]: number }, keys: { string }): string
	local parts = {}
	for _, id in keys do
		if map[id] then
			table.insert(parts, `{id}:{map[id]}`)
		end
	end
	return table.concat(parts, ",")
end

local function publishPlayer(player: Player)
	local mine = bought[player.UserId] or {}
	local keys = {}
	for id in mine do
		table.insert(keys, id)
	end
	player:SetAttribute("BaitBought", encode(mine, keys))
end

local function roll()
	table.clear(stock)
	table.clear(order)
	local pool = table.clone(POOL)
	for _ = 1, SLOTS do
		local total = 0
		for _, e in pool do
			total += e.weight
		end
		local pick = rng:NextNumber() * total
		for i, e in pool do
			pick -= e.weight
			if pick <= 0 then
				stock[e.id] = rng:NextInteger(1, e.maxPacks)
				table.insert(order, e.id)
				table.remove(pool, i)
				break
			end
		end
	end
	-- Shop order, so the card reads cheap → expensive like the shop.
	table.sort(order, function(a, b)
		return (table.find(Gear.baits, Gear.baitById[a]) :: number)
			< table.find(Gear.baits, Gear.baitById[b]) :: number
	end)
	ReplicatedStorage:SetAttribute("BaitStock", encode(stock, order))
	ReplicatedStorage:SetAttribute("BaitRestockAt", workspace:GetServerTimeNow() + RESTOCK_SECONDS)
	table.clear(bought)
	for _, player in Players:GetPlayers() do
		publishPlayer(player)
	end
end

-- Packs this player can still buy right now.
function BaitStock.remaining(player: Player, baitId: string): number
	local offered = stock[baitId] or 0
	local mine = bought[player.UserId]
	return math.max(0, offered - (if mine then mine[baitId] or 0 else 0))
end

-- Call after a successful purchase.
function BaitStock.take(player: Player, baitId: string, packs: number)
	local mine = bought[player.UserId]
	if not mine then
		mine = {}
		bought[player.UserId] = mine
	end
	mine[baitId] = (mine[baitId] or 0) + packs
	publishPlayer(player)
end

function BaitStock.init()
	roll()
	Players.PlayerAdded:Connect(publishPlayer)
end

function BaitStock.start()
	while true do
		task.wait(RESTOCK_SECONDS)
		roll()
	end
end

return BaitStock
