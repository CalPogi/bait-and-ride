--!strict
-- Bag, tank, shops and rebirth. Every request is validated against the profile on the server;
-- prices and values come from shared data, never from the client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Styles = require(ReplicatedStorage.Shared.Data.Styles)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Sizes = require(ReplicatedStorage.Shared.Data.Sizes)
local Rebirth = require(ReplicatedStorage.Shared.Data.Rebirth)
local Tanks = require(ReplicatedStorage.Shared.Data.Tanks)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SettingsRules = require(ReplicatedStorage.Shared.SettingsRules)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local PlayerData = require(script.Parent.PlayerData)
local Fishing = require(script.Parent.Fishing)
local BaitStock = require(script.Parent.BaitStock)

type Profile = Types.PlayerProfile
type FishItem = Types.FishItem

local KINDS = { "rod", "bait", "ride" }
local WEARABLE = { "rod", "bait", "ride", "style" }
local RARITY_IDS: { string } = {}
for _, r in Rarities.list do
	table.insert(RARITY_IDS, r.id)
end
local SIZE_IDS: { string } = {}
for _, s in Sizes.list do
	table.insert(SIZE_IDS, s.id)
end

local Inventory = {}
local soldEvent = Instance.new("BindableEvent")
Inventory.Sold = soldEvent.Event -- (player, how many fish)

local function findIndex(list: { FishItem }, uid: string): number?
	for i, item in list do
		if item.uid == uid then
			return i
		end
	end
	return nil
end

-- Record holder for its species: protected from the bulk filter. Only counts once the species has
-- been caught more than once (the Index already remembers every first catch, so firsts can be sold).
local function isBest(profile: Profile, item: FishItem): boolean
	local entry = profile.index[item.speciesId]
	return entry ~= nil and entry.count > 1 and item.weightKg >= entry.bestKg
end

local function sellWhere(player: Player, keep: (Profile, FishItem) -> boolean)
	local sold, earned = 0, 0
	PlayerData.update(player, function(profile)
		local kept: { FishItem } = {}
		for _, item in profile.bag do
			if keep(profile, item) then
				table.insert(kept, item)
			else
				sold += 1
				earned += Economy.sellValue(profile, item)
			end
		end
		profile.bag = kept
		profile.coins += earned
	end)
	if sold > 0 then
		soldEvent:Fire(player, sold)
		Net.notice(player, `Sold {sold} fish for {earned} coins`)
	end
end

local function onSellFish(player: Player, rawUids: unknown)
	if not RateLimit.allow(player, "sell", 0.25) then
		return
	end
	local uids = Guard.strList(rawUids, 100, 12)
	if not uids then
		return
	end
	local wanted: { [string]: boolean } = {}
	for _, uid in uids do
		wanted[uid] = true
	end
	sellWhere(player, function(_, item)
		return not wanted[item.uid]
	end)
end

local function onSellFilter(player: Player, rawFilter: unknown)
	if not RateLimit.allow(player, "sell", 0.25) or typeof(rawFilter) ~= "table" then
		return
	end
	local filter = rawFilter :: { [string]: unknown }
	local rarities = Guard.strList(filter.rarities, #RARITY_IDS, 16) or {}
	local sizes = Guard.strList(filter.sizes, #SIZE_IDS, 16) or {}
	local keepBest = filter.keepBest ~= false
	sellWhere(player, function(profile, item)
		local rarity = Fish.byId[item.speciesId].rarity
		local match = table.find(rarities, rarity) ~= nil and table.find(sizes, item.sizeId) ~= nil
		return not match or (keepBest and isBest(profile, item))
	end)
end

local function onPlaceFish(player: Player, rawUid: unknown)
	local uid = Guard.str(rawUid, 12)
	if not uid or not RateLimit.allow(player, "tank", 0.15) then
		return
	end
	PlayerData.settleTank(player) -- bank income at the old rate before the tank changes
	PlayerData.update(player, function(profile)
		local i = findIndex(profile.bag, uid)
		if not i then
			return
		end
		if #profile.tank >= profile.tankSlots then
			Net.notice(player, "Your tank is full. Upgrade it to hold more fish.")
			return
		end
		table.insert(profile.tank, table.remove(profile.bag, i) :: FishItem)
	end)
end

local function onUnplaceFish(player: Player, rawUid: unknown)
	local uid = Guard.str(rawUid, 12)
	if not uid or not RateLimit.allow(player, "tank", 0.15) then
		return
	end
	PlayerData.settleTank(player)
	PlayerData.update(player, function(profile)
		local i = findIndex(profile.tank, uid)
		if not i then
			return
		end
		if #profile.bag >= Economy.bagSize(profile) then
			Net.notice(player, "Your Bag is full.")
			return
		end
		table.insert(profile.bag, table.remove(profile.tank, i) :: FishItem)
	end)
end

local function onCollectTank(player: Player)
	if not RateLimit.allow(player, "collect", 0.5) then
		return
	end
	PlayerData.settleTank(player)
	PlayerData.update(player, function(profile)
		local whole = math.floor(profile.tankBank)
		profile.coins += whole
		profile.tankBank -= whole
	end)
end

local function onBuy(player: Player, rawKind: unknown, rawId: unknown, rawPacks: unknown)
	if not RateLimit.allow(player, "buy", 0.3) then
		return
	end
	local kind = Guard.oneOf(rawKind, KINDS)
	local id = Guard.str(rawId, 40)
	if not kind or not id then
		return
	end
	PlayerData.update(player, function(profile)
		if kind == "rod" then
			local rod = Gear.rodById[id]
			if not rod or rod.limited or profile.ownedRods[id] or profile.coins < rod.price then
				return
			end
			profile.coins -= rod.price
			profile.ownedRods[id] = true
		elseif kind == "ride" then
			local ride = Gear.rideById[id]
			if not ride or ride.limited or profile.ownedRides[id] or profile.coins < ride.price then
				return
			end
			profile.coins -= ride.price
			profile.ownedRides[id] = true
		else
			local bait = Gear.baitById[id]
			local packs = math.floor(Guard.num(rawPacks, 1, 10) or 1)
			if not bait or bait.infinite then
				return
			end
			if BaitStock.remaining(player, id) < packs then
				Net.notice(player, `{bait.name} is sold out until the next restock`)
				return
			end
			local cost = bait.price * Gear.BAIT_PACK * packs
			if profile.coins < cost then
				return
			end
			profile.coins -= cost
			profile.bait[id] = (profile.bait[id] or 0) + Gear.BAIT_PACK * packs
			BaitStock.take(player, id, packs)
		end
	end)
end

local function onSetting(player: Player, rawName: unknown, rawValue: unknown)
	local name, value = SettingsRules.check(rawName, rawValue)
	if not name or value == nil or not RateLimit.allow(player, "setting " .. name, 0.1) then
		return
	end
	local profile = PlayerData.get(player)
	if not profile or (profile.settings :: any)[name] == value then
		return -- nothing changes: no save and no new profile sent
	end
	PlayerData.update(player, function(p)
		(p.settings :: any)[name] = value
	end)
end

local function onEquip(player: Player, rawKind: unknown, rawId: unknown)
	local kind = Guard.oneOf(rawKind, WEARABLE)
	local id = Guard.str(rawId, 40)
	if not kind or not id or not RateLimit.allow(player, "equip", 0.2) then
		return
	end
	if Fishing.phase(player) ~= "Idle" then
		return -- no gear swaps mid-cast
	end
	PlayerData.update(player, function(profile)
		if kind == "rod" and profile.ownedRods[id] then
			profile.rodId = id
		elseif kind == "ride" and profile.ownedRides[id] then
			profile.rideId = id
		elseif kind == "style" then
			local style = Styles.byId[id]
			if style and profile.styles[id] then
				profile.wears[style.slot] = if profile.wears[style.slot] == id then nil else id
			end
		elseif kind == "bait" then
			local bait = Gear.baitById[id]
			if bait and (bait.infinite or (profile.bait[id] or 0) > 0) then
				profile.baitId = id
			end
		end
	end)
end

function Inventory.canRebirth(profile: Profile): (boolean, string?)
	if profile.coins < Rebirth.cost(profile.rebirths) then
		return false, "Not enough coins"
	end
	if not profile.ownedRods[Rebirth.REQUIRED_ROD] then
		return false, "You need the Trident Rod"
	end
	local species = Rebirth.species(profile.rebirths)
	if Economy.speciesCaught(profile) < species then
		return false, `Catch {species} different species first`
	end
	return true, nil
end

local function keepLimited(owned: { [string]: boolean }, byId: { [string]: any }, starter: string)
	local out = { [starter] = true }
	for id in owned do
		local item = byId[id]
		if item and item.limited then
			out[id] = true
		end
	end
	return out
end

local function onRebirth(player: Player)
	if not RateLimit.allow(player, "rebirth", 2) or Fishing.phase(player) ~= "Idle" then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local ok, why = Inventory.canRebirth(profile)
	if not ok then
		Net.notice(player, why :: string)
		return
	end
	PlayerData.settleTank(player)
	PlayerData.update(player, function(p)
		-- Keeps: tank fish, index, passes, pearls, pets, tank slots and limited gear
		-- (equipped limited gear stays equipped). Resets the rest.
		p.coins = 0
		p.tankBank = 0 -- coins waiting in the tank are coins too; no saving them for after
		p.ownedRods = keepLimited(p.ownedRods, Gear.rodById, Gear.STARTER_ROD)
		p.ownedRides = keepLimited(p.ownedRides, Gear.rideById, Gear.STARTER_RIDE)
		p.rodId = if p.ownedRods[p.rodId] then p.rodId else Gear.STARTER_ROD
		p.rideId = if p.ownedRides[p.rideId] then p.rideId else Gear.STARTER_RIDE
		p.baitId = Gear.STARTER_BAIT
		p.bait = {}
		p.bag = {}
		p.rebirths += 1
		p.pearls += Rebirth.PEARLS_PER_REBIRTH
	end)
	Net.notice(player, `Rebirth {profile.rebirths} complete!`)
end

local function onUpgradeTank(player: Player)
	if not RateLimit.allow(player, "slot", 0.5) then
		return
	end
	PlayerData.update(player, function(profile)
		local tank = Tanks.sizes[Tanks.indexFor(profile.tankSlots) + 1]
		if not tank then
			return
		end
		if profile.rebirths < tank.rebirth then
			Net.notice(player, `Needs Rebirth {tank.rebirth}`)
			return
		end
		if profile.coins < tank.price then
			return
		end
		profile.coins -= tank.price
		profile.tankSlots = tank.holds
	end)
end

function Inventory.init()
	Net.on(Remotes.SellFish, onSellFish)
	Net.on(Remotes.SellFilter, onSellFilter)
	Net.on(Remotes.PlaceFish, onPlaceFish)
	Net.on(Remotes.UnplaceFish, onUnplaceFish)
	Net.on(Remotes.CollectTank, onCollectTank)
	Net.on(Remotes.Buy, onBuy)
	Net.on(Remotes.Equip, onEquip)
	Net.on(Remotes.Setting, onSetting)
	Net.on(Remotes.Rebirth, onRebirth)
	Net.on(Remotes.UpgradeTank, onUpgradeTank)
end

return Inventory
