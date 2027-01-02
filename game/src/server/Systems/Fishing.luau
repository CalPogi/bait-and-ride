--!strict
-- The core loop, server side: charge → cast lands → bite → hook → ride → catch.
-- The server times every phase and rolls every catch. The ride is played on the client, so it answers at
-- once; at its end the client sends every press, and the server plays the same ride again from the same
-- seed (shared/Fight.replay). Only what that replay did counts: fish, jumps and coins.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Types = require(ReplicatedStorage.Shared.Types)
local CastZone = require(ReplicatedStorage.Shared.CastZone)
local Config = require(ReplicatedStorage.Shared.Config)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Events = require(ReplicatedStorage.Shared.Data.Events)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Pets = require(ReplicatedStorage.Shared.Data.Pets)
local Catch = require(ReplicatedStorage.Shared.Catch)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Fight = require(ReplicatedStorage.Shared.Fight)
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
	level: Fight.Level,
	seed: number,
	tire: number,
	rideStart: number,
	home: Part?, -- where the player stood when the fish was hooked
}

local rng = Random.new()
local states: { [Player]: State } = {}

local Fishing = {}

-- Other systems (daily bounties, leaderboards) listen to these.
local caughtEvent = Instance.new("BindableEvent")
local rampEvent = Instance.new("BindableEvent")
local phaseEvent = Instance.new("BindableEvent")
Fishing.Caught = caughtEvent.Event -- (player, item: FishItem)
Fishing.Ramp = rampEvent.Event -- (player)
Fishing.PhaseChanged = phaseEvent.Event -- (player, phase, data) after the client is told; Analytics

local function stateOf(player: Player): State
	local s = states[player]
	if not s then
		local new: State = {
			phase = "Idle",
			token = 0,
			chargeStart = 0,
			distanceM = 0,
			perfect = false,
			luck = 0,
			weightBonus = 0,
			pending = nil,
			level = "easy",
			seed = 0,
			tire = 1,
			rideStart = 0,
			home = nil,
		}
		states[player] = new
		return new
	end
	return s
end

local function setPhase(player: Player, s: State, phase: Phase, data: { [string]: any }?)
	s.phase = phase
	s.token += 1
	Net.fire(player, Remotes.FishingState, phase, data or {})
	phaseEvent:Fire(player, phase, data or {})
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

local function finishCatch(player: Player, s: State, result: CatchResult)
	local item: Types.FishItem
	local isNew, isBest, value, pearls = false, false, 0, 0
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
		if rng:NextNumber() < Pets.PEARL_CHANCE then
			pearls = Pets.PEARLS[result.rarity] or 0
			profile.pearls += pearls
		end
	end)
	setPhase(player, s, "Idle")
	if not saved then
		return -- profile gone (player left mid-tow)
	end
	Net.fire(player, Remotes.Caught, item, value, isNew, isBest)
	if pearls > 0 then
		Net.notice(player, `It had {pearls} pearl{if pearls == 1 then "" else "s"}!`)
	end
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
	if not RateLimit.allow(player, "cast", 0.15) then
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
	local timed = Catch.power(os.clock() - s.chargeStart)
	local claimed = Guard.num(rawPower, 0, 1)
	local power = if claimed and math.abs(claimed - timed) <= Config.CAST_POWER_TOLERANCE
		then claimed
		else timed

	local rod = Gear.rodById[profile.rodId] or Gear.rodById[Gear.STARTER_ROD]
	local bait = Gear.baitById[profile.baitId] or Gear.baitById[Gear.STARTER_BAIT]

	-- Use one bait; fall back to Worm when the stack runs out.
	-- Lily Frog: a chance the cast doesn't use the bait.
	local keepBait = rng:NextNumber() < Pets.perk(profile, "baitSave")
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
		+ Pets.perk(profile, "luck")
	s.weightBonus = (if bait.perk == "weight" then 0.25 else 0)
		+ (if Grant.boostActive(profile, "weight") then 0.25 else 0)
		+ Pets.perk(profile, "weight")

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
	task.delay(Catch.flight(distanceM) + delay, onBite, player, s, s.token)
end

-- The ride goes so far out that the dock would stream out, and Roblox pauses the game when the player is back before
-- the dock is. So the dock stays loaded during the ride and until the player is surely home.
local BACK = 20 -- seconds from the end of the ride
local function dropHome(player: Player, s: State)
	local home = s.home
	if home then
		s.home = nil
		player:RemoveReplicationFocus(home)
		home:Destroy()
	end
end
local function keepHome(player: Player, s: State)
	dropHome(player, s)
	local character = player.Character
	if not character then
		return
	end
	local home = Instance.new("Part")
	home.Name = "Home"
	home.Anchored, home.Transparency = true, 1
	home.CanCollide, home.CanTouch, home.CanQuery = false, false, false
	home.Size = Vector3.one
	home.CFrame = character:GetPivot()
	home.Parent = workspace
	player:AddReplicationFocus(home)
	s.home = home
end

local function onHook(player: Player)
	local s = stateOf(player)
	if s.phase ~= "Bite" then
		return
	end
	local event = Events.on(workspace:GetServerTimeNow())
	local result = Catch.roll({
		distanceM = s.distanceM,
		perfect = s.perfect,
		luck = s.luck,
		weightBonus = s.weightBonus,
		weatherId = WeatherSystem.current(),
		up = WeatherSystem.up(),
		event = if event then event.id else nil,
		maxUpdate = Config.RELEASED_UPDATE,
	}, rng)
	-- Playtests in Studio pick what bites (player attribute "TestRarity"); never in the real game.
	local wanted = if RunService:IsStudio() then player:GetAttribute("TestRarity") else nil
	if typeof(wanted) == "string" and Rarities.byId[wanted :: any] then
		repeat
			result = Catch.roll({
				distanceM = Rarities.byId[wanted :: any].minKm * 1000 + 500,
				perfect = true,
				luck = 0,
				weightBonus = 0,
				weatherId = WeatherSystem.current(),
				up = WeatherSystem.up(),
				maxUpdate = Config.RELEASED_UPDATE,
			}, rng)
		until result.rarity == wanted
	end
	s.pending = result
	local rarity = Rarities.byId[result.rarity]
	local profile = PlayerData.get(player)
	-- The Fast Reel pass and the Snorkel Cat tire the fish faster.
	local tire = 1
	if profile then
		if profile.passes["fast-reel"] then
			tire /= 0.7
		end
		tire /= 1 - math.min(0.5, Pets.perk(profile, "towTime"))
	end
	s.level = Fight.levelFor(rarity.order)
	s.seed = rng:NextInteger(1, 2 ^ 26)
	s.tire = tire
	s.rideStart = os.clock()
	keepHome(player, s)
	-- The kind of fish stays a secret until it is caught; its rarity decides how the ride looks.
	setPhase(player, s, "Towing", {
		level = s.level,
		seed = s.seed,
		tire = tire,
		rarity = result.rarity,
	})
	local rider = PlayerData.get(player)
	player:SetAttribute("RideLook", if rider then rider.rideId else nil)
	player:SetAttribute("Riding", true) -- others see the board (client/Controllers/Riders)
	local token = s.token
	task.delay(Config.RIDE_TIMEOUT, function()
		if s.token == token then
			s.pending = nil
			player:SetAttribute("Riding", nil)
			dropHome(player, s)
			setPhase(player, s, "Idle", { lost = "away" })
		end
	end)
end

-- Coins of a finished ride: every jump, and what was picked up on the way. Paid for a lost fish too.
local function payRide(player: Player, ride: Fight.Fight, rarity: Types.RarityId)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local boardPays = Gear.rampMult(profile.rideId, profile.ownedRides)
	local amount = ride.got * Economy.seaCoin(profile, rarity)
	for i in ride.jumps do
		amount += Economy.rampCoins(profile, boardPays, i, rarity)
	end
	if amount > 0 then
		PlayerData.update(player, function(p)
			p.coins += amount
		end)
	end
	for _ in ride.jumps do
		rampEvent:Fire(player)
	end
end

local function onRideEnd(player: Player, presses: unknown)
	local s = stateOf(player)
	local result = s.pending
	if s.phase ~= "Towing" or not result or typeof(presses) ~= "buffer" then
		return
	end
	if buffer.len(presses) > 20_000 then
		return
	end
	s.pending = nil
	player:SetAttribute("Riding", nil)
	local home = s.home
	task.delay(BACK, function()
		if s.home == home then
			dropHome(player, s)
		end
	end)
	local ride = Fight.replay(s.level, s.seed, s.tire, presses)
	-- A ride can't be over before it could have been played.
	if not ride or ride.steps * Fight.STEP > os.clock() - s.rideStart + 0.5 then
		setPhase(player, s, "Idle", { lost = "away" })
		return
	end
	payRide(player, ride, result.rarity)
	-- Rounding may differ a hair between computers, so a fish that is all but worn out counts as caught.
	if
		ride.over == "tired"
		or (ride.left < 0.03 and ride.part ~= "reel" and ride.over ~= "hearts")
	then
		finishCatch(player, s, result)
	else
		setPhase(player, s, "Idle", { lost = ride.over or "away" })
	end
end

local SEEN = { "chase", "build-up", "reveal", "tutorial" }
local function onSeen(player: Player, what: unknown)
	local name = Guard.oneOf(what, SEEN)
	local profile = PlayerData.get(player)
	if name and profile and not profile.seen[name] then
		PlayerData.update(player, function(p)
			p.seen[name] = true
		end)
	end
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
	Net.on(Remotes.RideEnd, onRideEnd)
	Net.on(Remotes.Seen, onSeen)
	Players.PlayerRemoving:Connect(function(player)
		local s = states[player]
		if s then
			s.token += 1 -- cancel pending timers
			dropHome(player, s)
		end
		states[player] = nil
	end)
end

return Fishing
