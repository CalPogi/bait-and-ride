--!strict
-- Gubernaut, the admin panel: what this game tells it, and how it gives, takes and rewinds here.
-- The kit itself (server/Gubernaut) knows nothing about fish. Brain/Project/Admin panel.md says how it works.
-- With no ADDRESS the kit does nothing at all. The secret is never in this file: it sits in Roblox's secrets
-- store under the name "Gubernaut".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Catch = require(ReplicatedStorage.Shared.Catch)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Events = require(ReplicatedStorage.Shared.Data.Events)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Pets = require(ReplicatedStorage.Shared.Data.Pets)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Sizes = require(ReplicatedStorage.Shared.Data.Sizes)
local StoreData = require(ReplicatedStorage.Shared.Data.Store)
local Styles = require(ReplicatedStorage.Shared.Data.Styles)
local Gubernaut = require(script.Parent.Parent.Gubernaut)
local Net = require(script.Parent.Parent.Net)
local Rewind = require(script.Parent.Parent.Rewind)
local Fishing = require(script.Parent.Fishing)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local StoreSystem = require(script.Parent.StoreSystem)

type Profile = Types.PlayerProfile
type FishItem = Types.FishItem
type Item = Gubernaut.Item

local ADDRESS = "" -- https://... once the panel is online

local SHOWN = 80 -- things of one player the panel takes
local MOMENT_ORDER = 6 -- a catch this rare (Mythic) or rarer is worth a line on the player's page
-- The most coins a minute that no catch, ride, sale or purchase explains: daily and event prizes, codes.
local PRIZES = 50_000_000

-- ---------- what a save holds, in words

local function commas(n: number): string
	local s = tostring(math.floor(n))
	return (
		string.gsub(string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,"))), "^,", "")
	)
end

local function fishItem(item: FishItem): Item
	local species = Fish.byId[item.speciesId]
	return {
		k = "Fish",
		n = if item.mutation then `{item.mutation} {species.name}` else species.name,
		c = 1,
		note = `{commas(item.weightKg)} kg`,
		-- All that is needed to make the same fish again.
		id = `fish:{item.speciesId}:{item.sizeId}:{item.weightKg}:{item.mutation or ""}`,
	}
end

local function named(
	kind: string,
	prefix: string,
	owned: { [string]: any },
	data: { [string]: any },
	on: string?
): { Item }
	local out: { Item } = {}
	for id, n in owned do
		local thing = data[id]
		if thing then
			table.insert(out, {
				k = kind,
				n = thing.name,
				c = if typeof(n) == "number" then n else 1,
				note = if on == id then "In use" else nil,
				id = `{prefix}:{id}`,
			})
		end
	end
	table.sort(out, function(a, b)
		return a.n < b.n
	end)
	return out
end

local AdminPanel = {}

function AdminPanel.read(p: Profile): Gubernaut.Sum
	local things: { Item } = {}
	local function add(list: { Item })
		table.move(list, 1, #list, #things + 1, things)
	end
	add(named("Rod", "rod", p.ownedRods, Gear.rodById, p.rodId))
	add(named("Board", "ride", p.ownedRides, Gear.rideById, p.rideId))
	local pets = named("Pet", "pet", p.pets, Pets.byId)
	for _, pet in pets do
		if table.find(p.petsOut, string.sub(pet.id or "", 5)) then
			pet.note = "Out with them"
		end
	end
	add(pets)
	add(named("Egg", "egg", p.freeEggs, Pets.eggById))
	add(named("Look", "style", p.styles, Styles.byId))
	add(named("Bait", "bait", p.bait, Gear.baitById, p.baitId))
	-- The best fish first, as many as there is room for.
	local fish: { FishItem } = {}
	for _, list in { p.bag, p.tank } do
		for _, item in list do
			if Fish.byId[item.speciesId] then
				table.insert(fish, item)
			end
		end
	end
	local function value(item: FishItem): number
		return Catch.value(Fish.byId[item.speciesId], Sizes.byId[item.sizeId], item.mutation)
	end
	table.sort(fish, function(a, b)
		return value(a) > value(b)
	end)
	for i = 1, math.min(#fish, SHOWN - #things) do
		table.insert(things, fishItem(fish[i]))
	end
	local kinds = 0
	for _ in p.index do
		kinds += 1
	end
	return {
		m = { coins = p.coins, pearls = p.pearls },
		s = { rebirths = p.rebirths, fish = #fish, index = kinds },
		i = things,
	}
end

-- ---------- what is normal

-- The best price a fish can ever get here, so selling one is never a gain.
local bestPets: { number } = {}
for _, pet in Pets.list do
	if pet.kind == "sellValue" then
		table.insert(bestPets, pet.amount)
	end
end
table.sort(bestPets, function(a, b)
	return a > b
end)
local BEST_PRICE = Events.SELL * (1 + (bestPets[1] or 0) + (bestPets[2] or 0))

local function fishWorth(p: Profile, item: FishItem): number
	local species, size = Fish.byId[item.speciesId], Sizes.byId[item.sizeId]
	return if species and size
		then Catch.value(species, size, item.mutation) * Economy.coinMult(p) * BEST_PRICE
		else 0
end

function AdminPanel.worth(p: Profile): ({ [string]: number }, { [string]: number }, string)
	local coins = p.coins + Economy.tankBankAt(p, workspace:GetServerTimeNow())
	for _, list in { p.bag, p.tank } do
		for _, item in list do
			coins += fishWorth(p, item)
		end
	end
	local income = Economy.tankIncomeTotal(p) * 60
	return { coins = coins },
		{ coins = PRIZES + income * 2 },
		`{p.rebirths} {p.passes["2x-coins"]} {p.passes.vip}`
end

-- ---------- giving and taking back

local function giveItem(p: Profile, item: Item): Item
	local part = string.split(item.id or "", ":")
	local kind, id, n = part[1], part[2], math.max(1, math.floor(item.c or 1))
	if kind == "rod" and Gear.rodById[id] then
		p.ownedRods[id] = true
	elseif kind == "ride" and Gear.rideById[id] then
		p.ownedRides[id] = true
	elseif kind == "pet" and Pets.byId[id] then
		p.pets[id] = true
	elseif kind == "style" and Styles.byId[id] then
		p.styles[id] = true
	elseif kind == "egg" and Pets.eggById[id] then
		p.freeEggs[id] = (p.freeEggs[id] or 0) + n
	elseif kind == "bait" and Gear.baitById[id] then
		p.bait[id] = (p.bait[id] or 0) + n
	elseif kind == "fish" and Fish.byId[id] and Sizes.byId[part[3]] and tonumber(part[4]) then
		table.insert(p.bag, {
			uid = tostring(p.nextUid),
			speciesId = id,
			sizeId = part[3] :: any,
			weightKg = tonumber(part[4]) :: number,
			mutation = (if part[5] ~= "" then part[5] else nil) :: any,
		})
		p.nextUid += 1
	else
		error(`This version of the game has no {item.n}.`, 0)
	end
	return item
end

local function less(map: { [string]: number }, id: string, n: number)
	local left = (map[id] or 0) - n
	map[id] = if left > 0 then left else nil
end

local function takeItem(p: Profile, item: Item)
	local part = string.split(item.id or "", ":")
	local kind, id, n = part[1], part[2], item.c or 1
	if kind == "coins" then
		p.coins = math.max(0, p.coins - n)
	elseif kind == "pearls" then
		p.pearls = math.max(0, p.pearls - n)
	elseif kind == "boost" then
		p.boosts[id] = math.max(0, (p.boosts[id] or 0) - n * 60)
	elseif kind == "rod" then
		p.ownedRods[id] = nil
		p.rodId = if p.rodId == id then Gear.STARTER_ROD else p.rodId
	elseif kind == "ride" then
		p.ownedRides[id] = nil
		p.rideId = if p.rideId == id then Gear.STARTER_RIDE else p.rideId
	elseif kind == "pet" then
		p.pets[id] = nil
		local out = table.find(p.petsOut, id)
		if out then
			table.remove(p.petsOut, out)
		end
	elseif kind == "style" then
		p.styles[id] = nil
		for slot, worn in p.wears do
			if worn == id then
				p.wears[slot] = nil
			end
		end
	elseif kind == "egg" then
		less(p.freeEggs, id, n)
	elseif kind == "bait" then
		less(p.bait, id, n)
	elseif kind == "fish" then
		for _, list in { p.bag, p.tank } do
			for i, fish in list do
				if fishItem(fish).id == item.id then
					table.remove(list, i)
					return
				end
			end
		end
	end
end

-- Runs fn on the save, all of it or nothing: an error in it must not leave half a gift behind.
local function change(player: Player, fn: (Profile) -> ())
	local failed: unknown = nil
	local there = PlayerData.update(player, function(p)
		local ok, err = pcall(fn, p)
		failed = if ok then nil else err
	end)
	assert(there, "Their save isn't loaded.")
	if failed then
		error(failed, 0)
	end
end

local KINDS = { ride = "Board", rod = "Rod", bait = "Bait", egg = "Egg", style = "Look" }

local function give(player: Player, items: { Item }, product: string?, receipt: string?): { Item }
	local gave: { Item } = {}
	PlayerData.settleTank(player) -- a pet can raise tank income, but not for time already gone
	change(player, function(p)
		if product then
			local item = StoreData.byId[product]
			assert(item and item.grants, "The store has no such thing any more.")
			if receipt and not StoreSystem.hand(p, item, receipt, item.robux) then
				return -- it did arrive, only the save was missing; that is next
			end
			for _, r in item.grants :: any do
				table.insert(gave, {
					k = KINDS[r.kind] or "Other",
					n = r.label,
					c = r.amount,
					id = `{r.kind}:{r.id or ""}`,
				})
			end
			return
		end
		-- Looked at first, so a wrong one stops everything before anything is given.
		local test = PlayerData.default()
		for _, item in items do
			giveItem(test, item)
		end
		for _, item in items do
			table.insert(gave, giveItem(p, item))
		end
	end)
	return gave
end

local function take(player: Player, items: { Item }, receipt: string?)
	PlayerData.settleTank(player)
	change(player, function(p)
		for _, item in items do
			takeItem(p, item)
		end
		local at = if receipt then table.find(p.receipts, receipt) else nil
		if receipt and at then
			-- Forgotten, so it can be handed out again: they did pay.
			local item = StoreData.byId[p.paid[receipt] or ""]
			table.remove(p.receipts, at)
			p.paid[receipt] = nil
			if item then
				p.robuxSpent -= item.robux
				p.bought[item.id] = nil
			end
		end
	end)
end

-- ---------- the setup

local function words(): { [string]: any }
	local products = {}
	for _, item in StoreData.items do
		if item.grants then
			local gives = {}
			for _, r in item.grants do
				table.insert(
					gives,
					if r.kind == "coins"
						then `{r.label} coins`
						elseif r.kind == "pearls" then `{r.label} pearls`
						else r.label
				)
			end
			table.insert(
				products,
				{ id = item.id, name = item.name, robux = item.robux, gives = gives }
			)
		end
	end
	return {
		name = "Bait & Ride",
		art = "fishing",
		money = {
			{ id = "coins", label = "Coins", one = "coin", many = "coins", maxPerMinute = PRIZES },
			{ id = "pearls", label = "Pearls", one = "pearl", many = "pearls", maxPerMinute = 200 },
		},
		stats = {
			{ id = "rebirths", one = "rebirth", many = "rebirths" },
			{ id = "fish", one = "fish", many = "fish" },
			{ id = "index", one = "kind caught", many = "kinds caught" },
		},
		items = {
			{ id = "Rod", one = "rod", many = "rods", icon = "fishing-rod" },
			{ id = "Board", one = "board", many = "boards", icon = "sailboat" },
			{ id = "Pet", one = "pet", many = "pets", icon = "paw-print" },
			{ id = "Egg", one = "egg", many = "eggs", icon = "egg" },
			{ id = "Look", one = "look", many = "looks", icon = "shirt" },
			{ id = "Bait", one = "bait", many = "bait", icon = "fishing-hook" },
			{ id = "Fish", one = "fish", many = "fish", icon = "fish" },
		},
		parts = {
			Fishing = { name = "Fishing", cant = "can’t fish" },
			Inventory = { name = "The Bag and shops", cant = "can’t sell or buy" },
			DrawSystem = { name = "Hatching eggs", cant = "can’t hatch eggs" },
			StoreSystem = { name = "The Robux Store", cant = "can’t buy" },
			EventSystem = { name = "The weekend event", cant = "don’t get event points" },
			DailySystem = { name = "Daily rewards", cant = "can’t take rewards" },
			PlayerData = { name = "Saving", cant = "may lose progress" },
		},
		products = products,
	}
end

AdminPanel.setup = {
	url = ADDRESS,
	words = words(),
	get = function(player: Player): any?
		-- A throwaway save (theirs couldn't load) is none of the panel's business.
		return if PlayerData.saves(player) then PlayerData.get(player) else nil
	end,
	read = AdminPanel.read,
	worth = AdminPanel.worth,
	replace = function(player: Player, old: any)
		PlayerData.replace(player, old, Rewind.merge)
	end,
	saveNow = PlayerData.saveNow,
	message = Net.notice,
	give = give,
	take = take,
	next = function(): (number?, string?)
		local time = workspace:GetServerTimeNow()
		local event, start = Events.at(time)
		if start <= time then
			event, start = Events.at(time, 1)
		end
		return start, event.name
	end,
} :: Gubernaut.Setup

function AdminPanel.init()
	Inventory.Sold:Connect(function(player: Player, fish: number)
		Gubernaut.did(player, "sold a fish", fish)
	end)
	Fishing.Caught:Connect(function(player: Player, item: FishItem)
		Gubernaut.did(player, "caught a fish")
		local profile = PlayerData.get(player)
		if profile then
			Gubernaut.earned(player, "coins", fishWorth(profile, item))
		end
		local species = Fish.byId[item.speciesId]
		if Rarities.byId[species.rarity].order >= MOMENT_ORDER then
			Gubernaut.moment(player, `Caught a {species.name}, {commas(item.weightKg)} kg`)
		end
	end)
	Gubernaut.start(AdminPanel.setup)
end

return AdminPanel
