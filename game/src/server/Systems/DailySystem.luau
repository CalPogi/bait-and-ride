--!strict
-- Login streak + daily bounties (board 4.12).
-- Streak: claim once per UTC day; claiming the next day continues it (wraps after Day 7),
-- missing a day starts over at Day 1. Bounties reset each UTC day; finishing all three opens a chest.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Daily = require(ReplicatedStorage.Shared.Data.Daily)
local Events = require(ReplicatedStorage.Shared.Data.Events)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local Grant = require(script.Parent.Parent.Grant)
local PlayerData = require(script.Parent.PlayerData)
local Fishing = require(script.Parent.Fishing)

type Profile = Types.PlayerProfile

local DailySystem = {}
local doneEvent = Instance.new("BindableEvent")
DailySystem.BountyDone = doneEvent.Event -- (player) a bounty's reward was taken

-- Bring bounties up to today (new list when the day changed).
local function refresh(profile: Profile)
	local today = Daily.today()
	if profile.bounties.day ~= today then
		profile.bounties = { day = today, list = Daily.bountiesFor(today), chest = false }
	end
end

-- The streak day the player would claim next (1..7), and whether today is already claimed.
function DailySystem.nextDay(profile: Profile): (number, boolean)
	local today = Daily.today()
	local d = profile.daily
	if d.lastDay == today then
		return d.streak, true
	elseif d.lastDay == today - 1 then
		return (d.streak % #Daily.STREAK) + 1, false
	end
	return 1, false
end

local function onClaimDaily(player: Player)
	if not RateLimit.allow(player, "daily", 1) then
		return
	end
	PlayerData.update(player, function(profile)
		local day, claimed = DailySystem.nextDay(profile)
		if claimed then
			return
		end
		Grant.give(profile, Daily.STREAK[day])
		profile.daily = { streak = day, lastDay = Daily.today() }
		Net.notice(player, `Day {day} reward claimed!`)
	end)
end

local function onClaimBounty(player: Player, rawIndex: unknown)
	local index = Guard.num(rawIndex, 1, 3)
	if not index or not RateLimit.allow(player, "bounty", 0.5) then
		return
	end
	local done = false
	PlayerData.update(player, function(profile)
		refresh(profile)
		local b = profile.bounties.list[math.floor(index)]
		if b and not b.claimed and b.progress >= b.target then
			b.claimed = true
			Grant.give(profile, b.reward)
			-- and a pearl
			local dive = Events.is("pearl-dive", workspace:GetServerTimeNow())
			local pearls = Daily.BOUNTY_PEARLS * (if dive then Events.BOUNTY_PEARLS else 1)
			profile.pearls += pearls
			Net.notice(
				player,
				`{b.reward.label} and {pearls} pearl{if pearls == 1 then "" else "s"}!`
			)
			done = true
		end
	end)
	if done then
		doneEvent:Fire(player)
	end
end

local function onClaimChest(player: Player)
	if not RateLimit.allow(player, "bountyChest", 1) then
		return
	end
	PlayerData.update(player, function(profile)
		refresh(profile)
		local list = profile.bounties.list
		if profile.bounties.chest or #list == 0 then
			return
		end
		for _, b in list do
			if not b.claimed then
				return
			end
		end
		profile.bounties.chest = true
		for _, r in Daily.CHEST do
			Grant.give(profile, r)
		end
		Net.notice(player, "Bounty chest opened!")
	end)
end

local function progress(player: Player, match: (Types.Bounty) -> boolean)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	PlayerData.update(player, function(p)
		refresh(p)
		for _, b in p.bounties.list do
			if not b.claimed and b.progress < b.target and match(b) then
				b.progress += 1
			end
		end
	end)
end

function DailySystem.init()
	Net.on(Remotes.ClaimDaily, onClaimDaily)
	Net.on(Remotes.ClaimBounty, onClaimBounty)
	Net.on(Remotes.ClaimBountyChest, onClaimChest)
	PlayerData.loaded:Connect(function(player: Player)
		PlayerData.update(player, refresh)
	end)
	Fishing.Caught:Connect(function(player: Player, item: Types.FishItem)
		local species = Fish.byId[item.speciesId]
		progress(player, function(b)
			if b.kind == "catchSpecies" then
				return b.param == item.speciesId and item.weightKg >= (b.minKg or 0)
			elseif b.kind == "catchRarity" then
				return b.param == species.rarity
			end
			return false
		end)
	end)
	Fishing.Ramp:Connect(function(player: Player)
		progress(player, function(b)
			return b.kind == "ramps"
		end)
	end)
end

return DailySystem
