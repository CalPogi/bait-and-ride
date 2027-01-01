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
	if reward.kind == "style" then
		giveStyle(profile, reward.id or "")
		return
	end
	if reward.kind == "coins" then
		profile.coins += reward.amount
	elseif reward.kind == "pearls" then
		profile.pearls += reward.amount
	elseif reward.kind == "spirit" and reward.id then
		profile.spirits[reward.id] = true
	elseif reward.kind == "rod" and reward.id then
		profile.ownedRods[reward.id] = true
	elseif reward.kind == "ride" and reward.id then
		profile.ownedRides[reward.id] = true
	elseif reward.kind == "bait" and reward.id then
		profile.bait[reward.id] = (profile.bait[reward.id] or 0) + reward.amount
	elseif reward.kind == "fish" and reward.id then
		Grant.fish(profile, reward.id)
	elseif reward.kind == "boost" and reward.id then
		-- Stacks: buying a boost while one runs adds to the remaining time.
		local now = workspace:GetServerTimeNow()
		local from = math.max(now, profile.boosts[reward.id] or 0)
		profile.boosts[reward.id] = from + reward.amount * 60
	end
end

function Grant.boostActive(profile: Profile, id: string): boolean
	return (profile.boosts[id] or 0) > workspace:GetServerTimeNow()
end

return table.freeze(Grant)
