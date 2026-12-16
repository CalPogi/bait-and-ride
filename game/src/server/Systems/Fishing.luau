--!strict
-- The core loop, server side: charge → cast lands → bite → hook → tow (ramps) → catch.
-- The server times every phase and rolls every catch. The client only says when the player
-- pressed/released, hooked or hit a ramp; each of those is checked against the current phase.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local CastZone = require(ReplicatedStorage.Shared.CastZone)
local Config = require(ReplicatedStorage.Shared.Config)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Spirits = require(ReplicatedStorage.Shared.Data.Spirits)
local Catch = require(ReplicatedStorage.Shared.Catch)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Net = require(script.Parent.Parent.Net)
local RateLimit = require(script.Parent.Parent.RateLimit)
local Guard = require(script.Parent.Parent.Guard)
local PlayerData = require(script.Parent.PlayerData)
local WeatherSystem = require(script.Parent.WeatherSystem)
local Grant = require(script.Parent.Parent.Grant)

type Phase = Types.FishingPhase
type CatchResult = Catch.CatchResult

type State = {
	phase: Phase,
	token: number, -- bumps on every phase change; stale timers check it and do nothing
	chargeStart: number,
	distanceM: number,
	perfect: boolean,
	luck: number,
	weightBonus: number,
	pending: CatchResult?,
	ramps: number,
	lastRamp: number,
}

local rng = Random.new()
local states: { [Player]: State } = {}

local Fishing = {}

-- Other systems (daily bounties, leaderboards) listen to these.
local caughtEvent = Instance.new("BindableEvent")
local rampEvent = Instance.new("BindableEvent")
Fishing.Caught = caughtEvent.Event -- (player, item: FishItem)
Fishing.Ramp = rampEvent.Event -- (player)

local function stateOf(player: Player): State
	local s = states[player]
	if not s then
		s = {
			phase = "Idle",
			token = 0,
			chargeStart = 0,
			distanceM = 0,
			perfect = false,
			luck = 0,
			weightBonus = 0,
			pending = nil,
			ramps = 0,
			lastRamp = 0,
		}
		states[player] = s
	end
	return s
end

local function setPhase(player: Player, s: State, phase: Phase, data: { [string]: any }?)
	s.phase = phase
	s.token += 1
	Net.fire(player, Remotes.FishingState, phase, data or {})
end

-- Water band name for the landed distance ("Epic water"), without revealing the fish.
local function bandAt(distanceM: number): string
	local km = distanceM / 1000
	local name = Rarities.list[1].id
	for _, r in Rarities.list do
		if km > r.minKm and r.order <= 6 + Config.RELEASED_UPDATE then
			name = r.id
		end
	end
	return name
end

local function finishCatch(player: Player, s: State, token: number)
	if s.token ~= token or s.phase ~= "Towing" then
		return
	end
	local result = s.pending
	s.pending = nil
	if not result then
		setPhase(player, s, "Idle")
		return
	end

	local item: Types.FishItem
	local isNew, isBest, value = false, false, 0
	local saved = PlayerData.update(player, function(profile)
		item = {
			uid = tostring(profile.nextUid),
			speciesId = result.speciesId,
			sizeId = result.sizeId,
			weightKg = result.weightKg,
			mutation = result.mutation,
		}
		profile.nextUid += 1
		table.insert(profile.bag, item)

		local entry = profile.index[result.speciesId]
		if not entry then
			isNew, isBest = true, true
			profile.index[result.speciesId] = { count = 1, bestKg = result.weightKg }
		else
			entry.count += 1
			if result.weightKg > entry.bestKg then
				entry.bestKg = result.weightKg
				isBest = true
			end
		end
		profile.heaviestKg = math.max(profile.heaviestKg, result.weightKg)
		value = Economy.sellValue(profile, item)
	end)
	setPhase(player, s, "Idle")
	if not saved then
		return -- profile gone (player left mid-tow)
	end
	Net.fire(player, Remotes.Caught, item, value, isNew, isBest)
	caughtEvent:Fire(player, item)
end

local function onBiteTimeout(player: Player, s: State, token: number)
	if s.token == token and s.phase == "Bite" then
		setPhase(player, s, "Idle", { escaped = true })
	end
end

local function onBite(player: Player, s: State, token: number)
	if s.token ~= token or s.phase ~= "Waiting" then
		return
	end
	setPhase(player, s, "Bite", { window = Config.HOOK_WINDOW })
	local biteToken = s.token
	-- A little extra on the server side so lag doesn't eat a fair hook.
	task.delay(Config.HOOK_WINDOW + 0.35, onBiteTimeout, player, s, biteToken)
end

local function onCastStart(player: Player)
	if not RateLimit.allow(player, "cast", 0.4) then
		return
	end
	local profile = PlayerData.get(player)
	local s = stateOf(player)
	if not profile or s.phase ~= "Idle" then
		return
	end
	-- Only from the throwing line (the HUD shows Cast only there; the server re-checks, with lag slack).
	if not CastZone.playerNear(player, CastZone.MARGIN + CastZone.SERVER_SLACK) then
		return
	end
	if #profile.bag >= Economy.bagSize(profile) then
		Net.notice(player, "Your Bag is full. Sell or place some fish first.")
		return
	end
	s.chargeStart = os.clock()
	setPhase(player, s, "Charging")
	-- A client that never sends the release (or lost it) shouldn't lock the player in Charging.
	local token = s.token
	task.delay(Config.CAST_CHARGE_TIME + 5, function()
		if s.token == token and s.phase == "Charging" then
			setPhase(player, s, "Idle")
		end
	end)
end

local function onCastRelease(player: Player, rawPower: unknown)
	local s = stateOf(player)
	if s.phase ~= "Charging" then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end

	-- Server-timed power, with the client's value accepted only if it's close (lag allowance).
	local timed = math.clamp((os.clock() - s.chargeStart) / Config.CAST_CHARGE_TIME, 0, 1)
	local claimed = Guard.num(rawPower, 0, 1)
	local power = if claimed and math.abs(claimed - timed) <= Config.CAST_POWER_TOLERANCE
		then claimed
		else timed

	local rod = Gear.rodById[profile.rodId] or Gear.rodById[Gear.STARTER_ROD]
	local bait = Gear.baitById[profile.baitId] or Gear.baitById[Gear.STARTER_BAIT]

	-- Use one bait; fall back to Worm when the stack runs out.
	-- Fog Ghostlight: a chance the cast doesn't use the bait.
	local keepBait = rng:NextNumber() < Spirits.perk(profile, "baitSave")
	PlayerData.update(player, function(p)
		if not bait.infinite and not keepBait then
			local left = (p.bait[bait.id] or 0) - 1
			p.bait[bait.id] = if left > 0 then left else nil
			if left <= 0 then
				p.baitId = Gear.STARTER_BAIT
			end
		end
	end)

	local distanceM, perfect = Catch.distance(power, rod.reachKm)
	s.distanceM, s.perfect = distanceM, perfect
	s.luck = rod.luck
		+ bait.luck
		+ (if profile.passes["lucky-charm"] then 0.25 else 0)
		+ (if Grant.boostActive(profile, "luck") then 1 else 0)
		+ Spirits.perk(profile, "luck")
	s.weightBonus = (if bait.perk == "weight" then 0.25 else 0)
		+ (if Grant.boostActive(profile, "weight") then 0.25 else 0)
		+ Spirits.perk(profile, "weight")

	if distanceM > profile.bestCastM then
		PlayerData.update(player, function(p)
			p.bestCastM = distanceM
		end)
	end

	setPhase(player, s, "Waiting", {
		distanceM = distanceM,
		perfect = perfect,
		band = bandAt(distanceM),
		bestCastM = profile.bestCastM,
	})
	local delay = rng:NextNumber(Config.BITE_DELAY_MIN, Config.BITE_DELAY_MAX)
	if WeatherSystem.current() == "rain" then
		delay *= 0.85
	end
	task.delay(delay, onBite, player, s, s.token)
end

local function onHook(player: Player)
	local s = stateOf(player)
	if s.phase ~= "Bite" then
		return
	end
	local result = Catch.roll({
		distanceM = s.distanceM,
		perfect = s.perfect,
		luck = s.luck,
		weightBonus = s.weightBonus,
		weatherId = WeatherSystem.current(),
		zoneUpdate = 0,
		maxUpdate = Config.RELEASED_UPDATE,
	}, rng)
	s.pending = result
	s.ramps = 0
	s.lastRamp = 0
	local order = Rarities.byId[result.rarity].order
	local seconds = Config.TOW_SECONDS[order] or 5
	local towProfile = PlayerData.get(player)
	if towProfile and towProfile.passes["fast-reel"] then
		seconds = math.max(2, math.floor(seconds * 0.7))
	end
	if towProfile then
		-- Foam Puff: shorter tows.
		seconds = math.max(2, seconds * (1 - Spirits.perk(towProfile, "towTime")))
	end
	setPhase(player, s, "Towing", { seconds = seconds })
	task.delay(seconds, finishCatch, player, s, s.token)
end

local function onRampHit(player: Player)
	local s = stateOf(player)
	if s.phase ~= "Towing" or s.ramps >= Config.RAMP_MAX_PER_TOW then
		return
	end
	local t = os.clock()
	if t - s.lastRamp < Config.RAMP_MIN_GAP then
		return
	end
	s.lastRamp = t
	s.ramps += 1
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local ride = Gear.rideById[profile.rideId] or Gear.rideById[Gear.STARTER_RIDE]
	local rarity = if s.pending then s.pending.rarity else "Common"
	local amount = Economy.rampCoins(profile, ride.rampMult, s.ramps, rarity)
	PlayerData.update(player, function(p)
		p.coins += amount
	end)
	Net.fire(player, Remotes.RampCoins, amount, math.min(s.ramps, Config.RAMP_MAX_COMBO))
	rampEvent:Fire(player)
end

local function onReel(player: Player)
	local s = stateOf(player)
	if s.phase == "Charging" or s.phase == "Waiting" or s.phase == "Bite" then
		setPhase(player, s, "Idle")
	end
end

function Fishing.phase(player: Player): Phase
	local s = states[player]
	return if s then s.phase else "Idle"
end

function Fishing.init()
	Net.on(Remotes.CastStart, onCastStart)
	Net.on(Remotes.CastRelease, onCastRelease)
	Net.on(Remotes.Hook, onHook)
	Net.on(Remotes.Reel, onReel)
	Net.on(Remotes.RampHit, onRampHit)
	Players.PlayerRemoving:Connect(function(player)
		local s = states[player]
		if s then
			s.token += 1 -- cancel pending timers
		end
		states[player] = nil
	end)
end

return Fishing
