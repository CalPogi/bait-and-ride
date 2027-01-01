--!strict
-- Hands a Reward to a player (daily streak, bounties, codes, store products).
-- Call inside PlayerData.update so the change saves and replicates.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Styles = require(ReplicatedStorage.Shared.Data.Styles)
local Sizes = require(ReplicatedStorage.Shared.Data.Sizes)
local Catch = require(ReplicatedStorage.Shared.Catch)

type Profile = Types.PlayerProfile
type Reward = Types.Reward

local rng = Random.new()

local Grant = {}

function Grant.fish(profile: Profile, speciesId: string, sizeId: Types.SizeId?): Types.FishItem?
	local species = Fish.byId[speciesId]
	if not species then
		return nil
	end
	local size = Sizes.byId[sizeId or "Normal"]
	local item: Types.FishItem = {
		uid = tostring(profile.nextUid),
		speciesId = speciesId,
		sizeId = size.id,
		weightKg = Catch.rollWeight(species, size, rng),
	}
	profile.nextUid += 1
	-- Gifted fish may go over the Bag limit; the player can sell or place them.
	table.insert(profile.bag, item)
	local entry = profile.index[speciesId]
	if entry then
		entry.count += 1
		entry.bestKg = math.max(entry.bestKg, item.weightKg)
	else
		profile.index[speciesId] = { count = 1, bestKg = item.weightKg }
	end
	profile.heaviestKg = math.max(profile.heaviestKg, item.weightKg)
	return item
end

local function giveStyle(profile: Profile, id: string)
	profile.styles[id] = true
	local style = Styles.byId[id]
	if style then
		profile.wears[style.slot] = id -- new things are put on at once
	end
end

function Grant.give(profile: Profile, reward: Reward)
	local kind, id, amount = reward.kind, reward.id, reward.amount
	if kind == "style" then
		giveStyle(profile, id or "")
		return
	end
	if kind == "coins" then
		profile.coins += amount
	elseif kind == "pearls" then
		profile.pearls += amount
	elseif kind == "egg" and id then
		profile.freeEggs[id] = (profile.freeEggs[id] or 0) + amount
	elseif kind == "rod" and id then
		profile.ownedRods[id] = true
	elseif kind == "ride" and id then
		profile.ownedRides[id] = true
	elseif kind == "bait" and id then
		profile.bait[id] = (profile.bait[id] or 0) + amount
	elseif kind == "fish" and id then
		Grant.fish(profile, id)
	elseif kind == "boost" and id then
		-- Stacks: buying a boost while one runs adds to the remaining time.
		local now = workspace:GetServerTimeNow()
		local from = math.max(now, profile.boosts[id] or 0)
		profile.boosts[id] = from + amount * 60
	end
end

function Grant.boostActive(profile: Profile, id: string): boolean
	return (profile.boosts[id] or 0) > workspace:GetServerTimeNow()
end

return table.freeze(Grant)
