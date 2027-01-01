--!strict
-- The weekend event (Data/Events, page Screens/Events): counts each player's points and hands out the prizes.
-- A prize that was reached but not taken when the weekend ends is given at the next refresh, so none is lost.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Events = require(ReplicatedStorage.Shared.Data.Events)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local Grant = require(script.Parent.Parent.Grant)
local PlayerData = require(script.Parent.PlayerData)
local Fishing = require(script.Parent.Fishing)
local Inventory = require(script.Parent.Inventory)
local DailySystem = require(script.Parent.DailySystem)

type Profile = Types.PlayerProfile

local EventSystem = {}

-- Gives every prize reached and not taken yet, up to the last-th. Returns their names.
local function give(p: Profile, event: Events.Event, last: number): { string }
	local given = {}
	while p.event.claimed < math.min(last, #event.prizes) do
		local prize = event.prizes[p.event.claimed + 1]
		if p.event.points < prize.at then
			break
		end
		p.event.claimed += 1
		Grant.give(p, prize.reward)
		table.insert(given, prize.label)
	end
	return given
end

-- A new weekend: what was left of the old one is given, then the count starts at 0.
local function refresh(player: Player, p: Profile)
	local _, start = Events.at(workspace:GetServerTimeNow())
	if p.event.start == start then
		return
	end
	if p.event.start > 0 then
		local event = Events.from(p.event.start)
		local given = give(p, event, #event.prizes)
		if #given > 0 then
			Net.notice(player, `From {event.name}: {table.concat(given, ", ")}`)
		end
	end
	p.event = { start = start, points = 0, claimed = 0 }
end

local function count(player: Player, id: string, points: number)
	if points <= 0 or not Events.is(id, workspace:GetServerTimeNow()) then
		return
	end
	PlayerData.update(player, function(p)
		refresh(player, p)
		local event = Events.from(p.event.start)
		local most = event.prizes[#event.prizes].at
		local before = p.event.points
		p.event.points = math.min(most, before + points)
		for _, prize in event.prizes do
			if before < prize.at and p.event.points >= prize.at then
				Net.notice(player, `{event.name}: {prize.label} is ready on the Events page!`)
				break
			end
		end
	end)
end

local function onClaim(player: Player, raw: unknown)
	local index = Guard.num(raw, 1, 10)
	if not index or not RateLimit.allow(player, "event", 0.5) then
		return
	end
	PlayerData.update(player, function(p)
		refresh(player, p)
		local given = give(p, Events.from(p.event.start), index)
		if #given > 0 then
			Net.notice(player, `You got {table.concat(given, ", ")}!`)
		end
	end)
end

function EventSystem.init()
	Net.on(Remotes.ClaimEvent, onClaim)
	PlayerData.loaded:Connect(function(player: Player)
		PlayerData.update(player, function(p)
			refresh(player, p)
		end)
	end)
	Fishing.Caught:Connect(function(player: Player, item: Types.FishItem)
		count(player, "kraken-hunt", 1)
		if item.sizeId ~= "Small" and item.sizeId ~= "Normal" then
			count(player, "giant-tide", 1)
		end
	end)
	Inventory.Sold:Connect(function(player: Player, fish: number)
		count(player, "coin-rush", fish)
	end)
	DailySystem.BountyDone:Connect(function(player: Player)
		count(player, "pearl-dive", 1)
	end)
end

return EventSystem
