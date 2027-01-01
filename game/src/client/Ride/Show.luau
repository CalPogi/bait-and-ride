--!strict
--!native
-- One catch from the first press to the fish in the player's arms: what happens when, where the camera is
-- and how everything moves. It is the film Kiel approved (tools/mockup/ride/film.js) with the server's
-- answers let in: Controllers/Ride tells it what happened (letgo, landed, bite, hook, towing, caught, lost)
-- and calls step() each frame. Times are in film seconds; rate() says how fast those pass.
--
-- Space: the lane's (see Stage). R: the rider, F: the fish in the water, t: the film's clock.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catch = require(ReplicatedStorage.Shared.Catch)
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Fight = require(ReplicatedStorage.Shared.Fight)
local Fish = require(ReplicatedStorage.Shared.Data.Fish)
local FishSize = require(ReplicatedStorage.Shared.FishSize)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Rarities = require(ReplicatedStorage.Shared.Data.Rarities)
local Types = require(ReplicatedStorage.Shared.Types)

local FishModel = require(script.Parent.Parent.Fish.FishModel)
local Sea = require(script.Parent.Parent.Sea)
local Boil = require(script.Parent.Boil)
local Doll = require(script.Parent.Doll)
local Lip = require(script.Parent.Lip)
local Num = require(script.Parent.Num)
local POSES = require(script.Parent.Poses)
local Props = require(script.Parent.Props)
local Pulls = require(script.Parent.Pulls)
local RideHud = require(script.Parent.RideHud)
local Spill = require(script.Parent.Spill)
local Stage = require(script.Parent.Stage)
local Surfing = require(script.Parent.Surfing)
local Tug = require(script.Parent.Tug)

local clamp01, mix, ease, pop, rand, curve =
	Num.clamp01, Num.mix, Num.ease, Num.pop, Num.rand, Num.curve
local puff, splash, ring = Stage.puff, Stage.splash, Stage.ring
local sin, cos, exp, abs, floor, min, max, PI =
	math.sin, math.cos, math.exp, math.abs, math.floor, math.min, math.max, math.pi

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local NEVER = 1e6
local DOCK, DOCK_Y = 247, 4 -- where the player stands, from the middle of the map and above the water
local SIDE = 0.26 -- how long the side camera stays after the throw
local FREEZE = { 0.26, 0.84 } -- of the leap: time stands still in between
local HELD, HOIST, CARD_AT = 3.05, 4.0, 5.7 -- the fish lands in the arms, goes up, and the card opens
local COUNT = 0.9 -- how long the weight takes to count up
local RED = Color3.fromRGB(255, 59, 42)
local WHITE = Color3.new(1, 1, 1)
local LINES = {
	{ 360, "Uncommon" },
	{ 510, "Rare" },
	{ 660, "Epic" },
	{ 810, "Legendary" },
	{ 1010, "Mythic" },
}

-- How long each part takes. chase: from the hook until the reeling starts; quiet, drag: how fast the quiet moment and the pull off the dock run;
-- open: when each pull is asked for;
-- tug: when the line first jerks; fake, swell, out: after the last pull the light goes out, the sea lifts,
-- the fish is out; still: seconds that time stands still; pace: how fast the reveal runs.
type Tier = {
	chase: number,
	quiet: number,
	drag: number,
	open: { number },
	tug: number,
	fake: number,
	swell: number,
	out: number,
	still: number,
	pace: number,
	lift: number,
}
local TIERS: { [string]: Tier } = {
	easy = {
		chase = 0.55,
		quiet = 2.2,
		drag = 1.5,
		open = { 0.6 },
		tug = 0.28,
		fake = 9,
		swell = 0.05,
		out = 0.5,
		still = 0,
		pace = 1.9,
		lift = 1.5,
	},
	medium = {
		chase = 0.65,
		quiet = 1.5,
		drag = 1.2,
		open = { 1.4, 0.7 },
		tug = 1.05,
		fake = 0.5,
		swell = 0.8,
		out = 1.15,
		still = 0.75,
		pace = 1.5,
		lift = 1.4,
	},
	hard = {
		chase = 0.7,
		quiet = 1,
		drag = 1,
		open = { 2.6, 0.8, 0.8 },
		tug = 2.2,
		fake = 0.9,
		swell = 1.7,
		out = 2.25,
		still = 1.6,
		pace = 1.12,
		lift = 1,
	},
}
-- The light under the water: white, then one colour better with every pull.
local BLUE, PURPLE, GOLD, PINK =
	Color3.fromHex("2f7bff"),
	Color3.fromHex("b34dff"),
	Color3.fromHex("ffb80f"),
	Color3.fromHex("ff3f96")
local GLOWS: { [string]: { Color3 } } = {
	Common = { WHITE, Color3.fromHex("cfefff") },
	Uncommon = { WHITE, Color3.fromHex("5fe05a") },
	Rare = { WHITE, Color3.fromHex("8fd0ff"), BLUE },
	Epic = { WHITE, BLUE, PURPLE },
	Legendary = { WHITE, BLUE, PURPLE, GOLD },
	Mythic = { WHITE, PURPLE, GOLD, PINK },
}

type Rider = {
	p: Vector3,
	r: number,
	yaw: number,
	pitch: number,
	roll: number,
	head: number,
	on: Surfing.Place?, -- on the big wave
	e: Fight.Moment?,
}
type Swimmer = { p: Vector3, n: Vector3?, yaw: number, pace: number }

local Show = {}

-- What the controller sets before begin().
Show.lane = CFrame.identity
Show.profile = nil :: Types.PlayerProfile?
Show.steady = false -- no camera shake (Settings)
Show.seen = {} :: { [string]: boolean } -- scenes watched before: these may be skipped
Show.onSeen = function(_: string) end
Show.onRideEnd = function(_: buffer) end
Show.onCard = function() end -- the fish is held up: open the card
Show.onLost = function() end
Show.onCue = function(_: string, _: number?) end -- something worth hearing (Controllers/Soundscape)
Show.hold = false -- stops the clock (the tutorial explains something)

local t = 0
local doll: Doll.Doll? = nil
local shiftX, shiftZ = 0, 0 -- where on the dock the player really stood
local fromView: CFrame? = nil -- the camera before the cast, to glide away from
local fromFov = 70
local clock = 0 -- seconds since begin()

local LETGO, FLY, PLOP, BITE, HOOK = NEVER, NEVER, NEVER, NEVER, NEVER
-- reeling starts; the fish is at the island; the player leaves the dock; is on the board; the ride begins
local RUSH, TURN, LEAVE, SLAM, ON = NEVER, NEVER, NEVER, NEVER, NEVER
local lastPull = 0
local DONE, FAIL, LEAP, CARD = NEVER, NEVER, NEVER, NEVER
local POWER, LAND, LANDED = 0, DOCK + 60, false
local HEAVES: { number } = {}
local C: Tier = TIERS.easy
local glows: { Color3 } = GLOWS.Common
local seaCoin, jumpPay = 0, 0
local run: Fight.Fight? = nil
local log: { Fight.Moment } = {}
local steps: { number } = {} -- the presses, for the server
local lastCode = -1
-- First reeling from the dock first (from RUSH until TURN), then the drag (from ON).
local LIP = NEVER -- a won ride on the big wave: thrown over the lip (Lip draws from here on, until CARD)
local lipOn = false
local ENDED = NEVER -- the ride is over; the wave dies down until DONE or FAIL
local speed = 0 -- of the board after that
local reeled = 0 -- how many steps of the log are the reeling
local cameIn = 0 -- how far to the side the fish is when it reaches the island
local caughtItem: Types.FishItem? = nil
local whyLost = "away"
local fish: FishModel.FishModel? = nil
local fishRest, fishSmall = 1, false
local fishLong = 5
local fishTop = 0 -- how far it reaches above its middle
local fishHold = 2.9 -- how high a small one is held, so that its back stays under the chin
local CHIN = 3.8
local isRecord = false -- this one is the heaviest yet
local cardShown, lostShown = false, false
local nowIn: string? = nil
local cued: { [string]: boolean } = {} -- the cues given in this catch
local hits: { Pulls.Hit } = {} -- what the pull off the dock sounds like
local pulling = false -- chips and drops of the pull are about
local gone = 0 -- how far the caught fish has swum in the air

-- ---------- the clock ----------
local function rate(): number
	if t > TURN and t < ON then
		local quiet = ease(Pulls.LULL - 0.1, Pulls.LULL + 0.1, t - TURN)
		return mix(mix(C.quiet, C.drag, quiet), 1, ease(SLAM, SLAM + 0.3, t)) -- no hurry for the camera's swing
	end
	local a = t - LEAP
	if a < 0 then
		return 1
	end
	if a > FREEZE[1] and a < FREEZE[2] then
		return if C.still > 0 then (FREEZE[2] - FREEZE[1]) / C.still else 6
	end
	return if a > FREEZE[2] and t < CARD then C.pace else 1
end

local function askAt(): number
	return (if #HEAVES > 0 then HEAVES[#HEAVES] else DONE) + (C.open[#HEAVES + 1] or NEVER)
end
local function third(): number
	return HEAVES[#C.open] or NEVER
end
local function heave()
	if DONE == NEVER or FAIL < NEVER or #HEAVES >= #C.open or t < askAt() then
		return
	end
	table.insert(HEAVES, t)
	if #HEAVES == #C.open then
		LEAP = t + C.out
		CARD = LEAP + CARD_AT
	end
end
local function out_(at: number): number -- 1 while the light is out, after the last pull
	return ease(third() + C.fake, third() + C.fake + 0.12, at)
end
local function swell(at: number): number
	return if LEAP < NEVER then ease(third() + C.swell, LEAP, at) else 0
end
local function beat(at: number): number
	local s = 0
	for _, h in HEAVES do
		if at > h then
			s = max(s, ease(0, 0.10, at - h) * exp(-(at - h) * 3.4))
		end
	end
	return s
end
local function lift(at: number): number
	local s = 0
	for _, h in HEAVES do
		s += ease(h, h + 0.35, at)
	end
	return s * C.lift
end

-- ---------- the ride ----------
local function moment(at: number): Fight.Moment?
	if #log == 0 then
		return nil
	end
	if at < ON then -- still on the dock
		local last = if TURN < NEVER then reeled else #log
		return log[math.clamp(floor((at - RUSH) / Fight.STEP) + 1, 1, last)]
	end
	return log[math.clamp(reeled + floor((at - ON) / Fight.STEP) + 1, 1, #log)]
end
local function reeling(at: number): boolean
	return at >= RUSH and at < TURN
end
local function ran(at: number): number
	if at < TURN then
		return DOCK
	elseif at < ON then
		return max(DOCK, -Pulls.player(at - TURN, at).Z)
	end
	local e = moment(at)
	return if e then e.r else Fight.RULES.start
end

local function dying(at: number): number -- 0 to 1: how far the wave has died down
	return clamp01((at - ENDED) / Surfing.SINK)
end
local function waveSize(at: number): number -- it comes up during the pull
	return ease(ON - 2.4, ON + 0.2, at) * (1 - ease(0, 0.8, dying(at)))
end

local function rider(at: number): Rider
	if at < TURN then
		return {
			p = V(0, DOCK_Y, -DOCK),
			r = DOCK,
			yaw = 0,
			pitch = 0,
			roll = 0,
			head = 0,
			on = nil,
			e = if reeling(at) then moment(at) else nil,
		}
	end
	local e = if at >= ON then moment(at) else nil
	if not e then -- on the way from the dock to the board
		local p = Pulls.player(at - TURN, at).Position
		return {
			p = p,
			r = -p.Z,
			yaw = 0,
			pitch = 0,
			roll = 0,
			head = 0,
			on = nil,
			e = nil,
		}
	end
	if at > DONE then -- the board answers every pull, is lifted, thrown up and pushed under by the weight
		local a, n, b, q = at - DONE, lift(at), beat(at), at - LEAP
		local jerk = if a > C.tug then exp((C.tug - a) * 3.2) else 0
		local whirl = max(0, n - 1) * (1 - out_(at))
		local up = swell(at)
		local fly = if q > 0 and q < 1.5 then sin(PI * (q / 1.5) ^ 0.7) else 0
		local sunk = if q > HELD then exp((HELD - q) * 1.7) * cos((q - HELD) * 9) else 0
		local taut = if q < 0 then ease(C.tug, C.tug + 0.1, a) * (1 - out_(at)) else 0
		return {
			p = V(
				Surfing.X + 0.5 * whirl * sin(at * 2.6),
				0.14
					+ 0.06 * sin(at * 2.2)
					+ (if q < 0 then 1.5 * up * up else 1.5 * (1 - ease(0, 0.8, q)))
					+ 3.4 * fly
					- 0.75 * sunk
					- 0.12 * taut,
				-e.r - 1.6 * jerk + 0.5 * b
			),
			r = e.r,
			yaw = 0.22 * whirl * sin(at * 2.1),
			head = 0,
			pitch = -0.10 * taut
				- 0.22 * jerk
				+ 0.16 * b
				+ (if q < 0 then 0.20 * up else 0)
				+ 0.35 * fly * cos(q * 5),
			roll = 0.14 * whirl * sin(at * 3.3) + 0.02 * sin(at * 1.7),
			on = nil,
			e = e,
		}
	end
	local on = Surfing.place(e, at - ON, dying(at))
	return {
		p = on.p,
		r = e.r,
		yaw = 0,
		pitch = 0,
		roll = 0,
		head = 0,
		on = on,
		e = e,
	}
end

-- Hooked far out, it is reeled in to the dock; from there it drags the player out (Pulls).
local function chargeIn(at: number): Vector3
	if at < TURN then -- it comes racing in, and then it is where the tug-of-war has it
		local e = moment(at)
		local dist = if e then e.dist else Fight.DUEL.from
		local far = min(70, max(0, LAND - DOCK - dist)) * (1 - ease(RUSH, RUSH + 0.7, at))
		local wild = if e and e.mood == "thrash" then 1.6 * sin(at * 31) else 0
		return V((if e then e.fx else 0) + wild, -1, -(DOCK + dist + far))
	end
	return Pulls.fish(at - TURN, cameIn)
end

-- The fish under water, ahead of the rider.
local function pull(at: number): Swimmer
	if at < RUSH then -- circling the bobber
		local a = (at - PLOP) * 1.5 + 2.4
		local close = if BITE < NEVER then ease(BITE - 0.15, BITE + 0.15, at) else 0
		local rad = mix(mix(15, 7, ease(PLOP, PLOP + 1.6, at)), 1.2, close)
		return { p = V(cos(a) * rad, -1, -LAND + sin(a) * rad), yaw = -a + PI, pace = 1 }
	end
	local e = if at >= ON then moment(at) else nil
	if not e then
		local ahead = if at < TURN then 0 else 0.02 -- the log does not know what comes next
		local p, q = chargeIn(at - 0.02 + ahead), chargeIn(at + ahead)
		return { p = p, yaw = math.atan2(p.X - q.X, p.Z - q.Z), pace = 3 }
	end
	if at > DONE then -- it sinks out of sight, then something far bigger slides in right under the board
		local a = at - DONE
		if a < 0.45 then
			return { p = V(Surfing.X + 1, -1, -e.r - 11), yaw = 0, pace = 1 }
		end
		local u = if C.tug > 2 then (a - 0.45) / (C.tug - 0.75) else 1
		if u < 1 then
			return {
				p = V(Surfing.X + 2.2 * sin(u * 5), -1, -e.r + mix(27, -27, u)),
				yaw = -0.35 * cos(u * 5),
				pace = 1.4,
			}
		end
		return { p = V(Surfing.X + 1, -1, -e.r - 11), yaw = at * 1.3, pace = 1.2 }
	end
	local p, n = Surfing.fish(e, at, at - ON, dying(at))
	return { p = p, n = n, yaw = 0.25 * sin(at * 1.3), pace = if e.dashRun then 3.4 else 2.2 }
end

local function flyAt(at: number): Vector3
	local u = clamp01((at - FLY) / (PLOP - FLY))
	local w = 1 - (1 - u) ^ 1.25
	return V(
		0,
		mix(12, 0, u) + 4 * mix(24, 62, clamp01((LAND - DOCK) / 650)) * w * (1 - w),
		-mix(DOCK + 8, LAND, w)
	)
end
local function crossAt(r: number): number -- when the bobber passes a buoy line
	local k = clamp01((r - DOCK - 8) / (LAND - DOCK - 8))
	return FLY + (PLOP - FLY) * (1 - (1 - k) ^ 0.8)
end
local function zoneAt(r: number): (number, Types.RarityId)
	local at, name = 0, "Common" :: Types.RarityId
	for _, q in LINES do
		if r > (q[1] :: any) then
			at, name = q[1] :: any, q[2] :: any
		end
	end
	return at, name
end

-- After the fight the board glides to a stop and the fish sinks under it, or swims off if it got away.
local function glide(at: number)
	local p = log[#log]
	local dt = Fight.STEP
	local lost = FAIL < NEVER
	local q = table.clone(p)
	if p.part == "wave" then
		if lost or LIP == NEVER then
			speed = mix(speed, if lost then 4 else 1.2, dt * (if lost then 1.2 else 2.4))
		end
		q.r = p.r + speed * dt
		q.climb = p.climb * 0.97
		q.deep = p.deep * 0.97
		q.air = nil
		if LIP < NEVER then -- won: it shoots up the wall, to be thrown over the lip
			q.s = p.s + (0.96 - p.s) * min(1, 2 * dt / max(dt, LIP - at))
			q.climb = p.climb + (1 - p.climb) * min(1, 9 * dt)
		end
	end
	q.lean = p.lean * 0.97
	q.fell = p.fell + dt
	if lost then -- off it goes
		q.left = min(1.3, p.left + 0.25 * dt)
		q.fx = p.fx + 14 * dt * (if p.fx < 0 then -1 else 1)
		q.dist = p.dist + 46 * dt
		q.T, q.pull, q.wrong, q.mood = 0, 0, false, "turn"
	else
		q.T = mix(p.T, 0.05, dt * 5)
	end
	q.fvx, q.reel, q.steer = 0, false, 0
	q.dashDir, q.dashRun, q.hot = 0, false, 0
	table.insert(log, q)
end

-- The fish is at the island: from here to the ride it pulls the player off the dock, one of five ways.
-- In Studio the player attribute "TestPull" picks the way.
local function pullOut(turn: number)
	local d = doll
	local wanted = if RunService:IsStudio() and Players.LocalPlayer
		then Players.LocalPlayer:GetAttribute("TestPull")
		else nil
	local n = if typeof(wanted) == "number" then wanted else math.random(Pulls.COUNT)
	if n == lastPull and not wanted then -- never the same one twice in a row
		n = n % Pulls.COUNT + 1
	end
	lastPull = n
	local long, leave, board = Pulls.set(n, if d then d.k else 1)
	TURN, LEAVE, SLAM, ON = turn, turn + leave, turn + board, turn + long
	hits = Pulls.hits()
end

local function advance(steer: number, reel: boolean)
	local r = run
	if not r then
		return
	end
	local began = if reeling(t) then RUSH else ON - reeled * Fight.STEP
	local code = Fight.code(steer, reel)
	local s, held = Fight.decode(code)
	while began + #log * Fight.STEP < min(t, LEAP, LIP) do
		local at = began + #log * Fight.STEP
		if r.over then
			glide(at)
			continue
		end
		if code ~= lastCode then
			lastCode = code
			table.insert(steps, r.steps)
			table.insert(steps, code)
		end
		r:step(s, held)
		if r.over then
			speed = Fight.SPEED * (if r.surf then r.surf:pace() else 1)
			if r.over == "tired" and Sea.ready and r.part == "wave" then
				LIP = at + Lip.RISE
				CARD = NEVER -- known once Lip has begun
			elseif r.over == "tired" then
				ENDED, DONE = at, at + Surfing.SINK
			else
				ENDED, FAIL, whyLost = at, at, r.over :: string
			end
			Show.onRideEnd(Fight.pack(steps))
		elseif TURN == NEVER and r.part == "wave" then -- it reached the island
			reeled = #log
			cameIn = log[reeled].fx
			pullOut(at + Fight.STEP)
			return
		end
	end
end

-- ---------- poses ----------
local passed = 0 -- seconds since the last frame, on the film's clock
local function poseAt(at: number): Doll.Pose
	local p: Doll.Pose = POSES.wait
	local function add(when: number, name: string, over: number)
		if at > when then
			p = Doll.mix(p, POSES[name], ease(when, when + over, at))
		end
	end
	add(0, "wind", 0.45)
	add(0.3, "aim", 0.7)
	add(LETGO, "step", 0.20)
	add(FLY - 0.15, "whip", 0.15)
	add(FLY + 0.35, "cast", 0.4)
	add(PLOP, "wait", 0.7)
	add(HOOK, "yank", 0.22)
	add(HOOK + 0.3, "tug", 0.25)
	add(FAIL, "slack", 0.12)
	add(ON - 1, "ride", 0.01)
	if DONE < NEVER then
		add(DONE + min(0.4, C.tug * 0.15), "rest", min(0.5, C.tug * 0.6))
		add(DONE + C.tug, "lurch", 0.09)
		add(DONE + C.tug + 0.32, "haul", 0.3)
	end
	if LEAP < NEVER then
		if C.fake < C.out then
			add(third() + C.fake, "rest", 0.35)
			add(third() + C.swell, "brace", 0.3)
		end
		add(LEAP, "thrown", 0.15)
		add(LEAP + 1.15, "awe", 0.35)
		add(LEAP + HELD - 0.7, "reach", 0.35)
		add(LEAP + HELD - 0.02, "crush", 0.10)
		add(LEAP + HOIST - 0.12, "hoist", 0.16)
	end
	local e = if at > ON and at < DONE then moment(at) else nil
	if e then -- on the wave, and back to the plain way of standing as it dies down
		p = Doll.mix(p, Surfing.pose(e, passed), ease(ON, ON + 0.5, at) * (1 - dying(at)))
	end
	p = table.clone(Doll.mix(p, POSES.heave, beat(at)))
	local since = at - LEAP
	if fishSmall and since > HELD - 0.7 then -- a small fish is held out in both hands
		local k = ease(HELD - 0.7, HELD - 0.2, since)
		local up = ease(HOIST - 0.12, HOIST + 0.06, since)
		local y = fishHold - 0.5 * (1 - up)
		p.handL = p.handL:Lerp(V(-0.42, y, -1.55), k)
		p.handR = p.handR:Lerp(V(0.42, y, -1.55), k)
		p.nod = mix(p.nod, -0.05, k)
		p.hip = V(p.hip.X, mix(p.hip.Y, 1.95, k * 0.6), p.hip.Z)
	end
	if not fishSmall and since > HELD - 0.1 then -- up at its belly, clear of the face
		local k = ease(HELD - 0.1, HELD, since)
		local rise = V(0, k * mix(0.65, 0.35, ease(HOIST - 0.12, HOIST + 0.06, since)), 0)
		p.handL += rise
		p.handR += rise
	end
	if since > HELD and since < HOIST then
		local shaky = 0.07 * sin(at * 44)
		p.handL += V(0, shaky, 0)
		p.handR -= V(0, shaky, 0)
	end
	if at > third() + C.fake + 0.2 and at < third() + C.swell then -- where is it?
		p.look += sin((at - third() - C.fake - 0.2) * 7) * 0.7
	end
	p.hip += V(0, sin(at * 2.4) * 0.02, 0)
	return p
end

-- ---------- camera ----------
local from, to, fov, tilt = Vector3.zero, Vector3.zero, 60, 0
local upward = Vector3.yAxis
local lastPullView: Pulls.View? = nil -- the ride's camera starts from it
local rodeFrom: Vector3? = nil -- where the player was at that moment
local function shake(big: number)
	if Show.steady then
		return
	end
	from += V(sin(t * 61) * big, sin(t * 73 + 1) * big, sin(t * 53 + 2) * big * 0.5)
end

local function shoot(R: Rider, F: Swimmer, leapR: number, leapX: number)
	tilt, upward = 0, Vector3.yAxis
	if t < LETGO then -- over the shoulder, closing in as the power builds
		local c = ease(0, 1.4, t)
		from = V(mix(4.6, 5.2, c), DOCK_Y + mix(8.2, 6.6, c), -DOCK + mix(15, 13.2, c))
		to = V(-0.4 * c, DOCK_Y + mix(3.6, 4.6, c), -DOCK - 14)
		fov = mix(62, 57, c)
		shake(0.035 * ease(0.6, 1, Catch.power(t)) * c)
		return
	end
	if t < FLY + SIDE then -- from the side for the throw: step, whip, gone
		local u = (t - LETGO) / (FLY + SIDE - LETGO)
		local hit = if t > FLY - 0.05 then exp((FLY - 0.05 - t) * 7) else 0
		from = V(12.5 - 1.2 * u, DOCK_Y + 2, -DOCK - 7.5 - 1.5 * u)
		to = V(0, DOCK_Y + 4.3, -DOCK - 1.2 - 4 * ease(0.55, 1, u))
		fov = 54 + 6 * hit
		tilt = -0.05 + 0.07 * ease(0.5, 0.8, u)
		shake(0.22 * hit)
		return
	end
	if t < PLOP - 0.24 then -- racing after the bobber
		local b = flyAt(t)
		local u, g = ease(FLY + SIDE, PLOP - 0.24, t), exp((FLY + SIDE - t) * 4)
		from = b + V(mix(3, 7, u), mix(1.5, 7, u), mix(10, 17, u) + 6 * g)
		from = V(from.X, max(from.Y, 5), from.Z)
		to = b + V(0, 1 - 4 * u, -16)
		fov = 66 + 16 * g
		tilt = 0.10 * sin(u * PI)
		return
	end
	if t < HOOK + 0.12 then -- low on the water as it drops in, then up to see what comes
		local up = ease(PLOP + 0.4, PLOP + 1.15, t)
		local u = 1 - exp(-max(0, t - PLOP) * 0.7)
		local a, d = 0.35 + u * 0.28, mix(24, 14.5, u)
		from = V(
			mix(5.5, sin(a) * d, up),
			mix(2.2, mix(16, 10.5, u), up),
			-LAND + mix(13, cos(a) * d, up)
		)
		to = V(0, mix(1.2 + 3.4 * (1 - ease(PLOP - 0.24, PLOP, t)), 0, up), -LAND - 1)
		fov = mix(56, 52, up)
		if t > BITE then
			shake(0.07)
		end
		shake(if t > PLOP then 0.22 * exp((PLOP - t) * 6) else 0)
		return
	end
	if t <= TURN then -- hooked, then the tug-of-war
		local u = 0.7 * ease(HOOK, HOOK + 0.6, t)
		from = V(mix(-10.5, -8.4, u), DOCK_Y + mix(3.8, 2.2, u), -DOCK - mix(7.5, 8.6, u))
		to = V(0, DOCK_Y + 2.7, -DOCK - 0.6)
		fov = 50
		local e = moment(t)
		if t > RUSH and e then
			local a, b, f, tip, big = Tug.view(e, F.p, t)
			local k = ease(RUSH, RUSH + 1, t) -- it walks round behind the player
			from = Num.orbit(from, a, V(0, 0, -DOCK), k)
			to, fov, tilt = to:Lerp(b, k * k), mix(fov, f, k), tip * k
			shake(big * k)
		end
		return
	end
	if t < ON then -- the pull, and on into the ride without a cut
		local q = Pulls.view(t - TURN)
		lastPullView = q
		from, to, fov, tilt = q.from, q.to, q.fov, q.tilt
		shake(q.shake)
		return
	end
	local on, e = R.on, R.e
	if t < min(DONE, LEAP) and on and e then
		local q = Surfing.view(e, on, waveSize(t), passed)
		from, to, fov, upward = q.from, q.to, q.fov, q.up
		local was = lastPullView
		local join = ease(0, 1.9, t - ON)
		if was and join < 1 then
			-- it goes along with the player in every direction, or a board that climbs at once leaves the picture
			rodeFrom = rodeFrom or on.p
			local along = on.p - (rodeFrom :: Vector3)
			from, to = (was.from + along):Lerp(from, join), (was.to + along):Lerp(to, join)
			fov, tilt = mix(was.fov, fov, join), was.tilt * (1 - join)
			upward = V(0, 1, 0):Lerp(upward, join).Unit
			from = Surfing.dry(from, 4 * waveSize(t))
		end
		local calm = ease(0.1, 1, dying(t)) -- down with the wave, to where the next camera starts
		if calm > 0 then
			local sea = Surfing.water(Surfing.X, -R.r)
			from = from:Lerp(V(Surfing.X * 0.72, 10.2 + sea, -R.r + 16), calm)
			to = to:Lerp(V(Surfing.X * 0.8, 1.4 + sea, -R.r - 16), calm)
			fov = mix(fov, 68, calm)
			upward = upward:Lerp(Vector3.yAxis, calm).Unit
		end
		shake(q.shake * (1 - calm))
		return
	end
	if t < LEAP then
		local a, b = t - DONE, beat(t)
		local e = moment(t) :: Fight.Moment
		local x, k = Surfing.X, -e.r
		local h1, h2, h3 = HEAVES[1] or NEVER, HEAVES[2] or NEVER, HEAVES[3] or NEVER
		-- Behind the player until the fish has given up and hangs still: no cut (Kiel, 2027-01-01). Then for
		-- a small fish on to where it will come up, for a big one round to the side as the line jerks.
		local small = #C.open == 1
		if (small and t < third() + C.fake) or (not small and t < h1 + 0.55) then
			local near = ease(0, if small then 1.3 else min(1.5, C.tug), a)
			from = V(x * 0.72, 10.2, k + 16)
			to = V(x * 0.8, 1.4, k - 16)
			if small then
				from = from:Lerp(V(x + 6.6, 2.7, k + 10.5), near)
				to, fov = to:Lerp(V(x + 0.8, 2.4, k - 9), near), mix(68, 54, near)
				shake(0.2 * b)
				return
			end
			local round = ease(C.tug, C.tug + 0.9, a)
			local w, d = mix(0, 1.99, round), mix(12.5, 13, round)
			from =
				from:Lerp(V(x + sin(w) * d, mix(6, 2.4, round), k + cos(w) * d), max(near, round))
			to = to:Lerp(V(x, mix(1.8, 3, round), k - mix(9, 4.6, round)), max(near, round))
			fov, tilt = mix(68, mix(58, 50, round), near) - 4 * b, -0.06 * b
			shake(0.25 * b + (if a > C.tug then 0.25 * exp((C.tug - a) * 4) else 0))
			return
		end
		if #C.open > 1 and t < h2 + (if #C.open > 2 then 0.55 else C.fake + 0.1) then
			-- from the water, over the light, at the player leaning back
			local u = ease(h1 + 0.55, h1 + 1.7, t)
			from, to = V(x - 4.6 + 0.9 * u, 1.5, k - 12.6 + u), V(x + 0.5, 3, k)
			fov, tilt = 46 - 5 * b, -0.06 - 0.05 * b
			shake(0.05 + 0.28 * b)
			return
		end
		if #C.open > 2 and t < h3 + C.fake + 0.12 then -- circling the whirlpool
			local w, d = 0.55 + (t - h2) * 0.42, 17 - 1.5 * b
			from = V(x + sin(w) * d, 8.6 - 1.2 * b, k - 6.5 + cos(w) * d)
			to = V(x + 0.4, 1, k - 6)
			fov, tilt = 50 - 4 * b, 0.05
			shake(0.06 + 0.34 * b)
			return
		end
		-- nothing at all, then the sea lifts
		local u, up = (t - third() - C.fake) / (C.out - C.fake), swell(t)
		if #C.open == 1 then
			u = 0
		end
		from = V(x + 6.6 - u, 2.7 - 0.6 * up, k + 10.5 - 1.8 * u)
		to = V(x + 0.8, 2.4 + 1.2 * up, k - 9)
		fov = 54 + 6 * up
		shake(0.26 * up * up)
		return
	end
	local a, k, x = t - LEAP, -leapR, leapX
	if a < FREEZE[1] then
		from = V(x + 5.6, 2.1, k + 8.7)
		to = V(x + 1.2, mix(3.6, 7.2, ease(0, 0.2, a)), k - 8)
		fov, tilt = mix(60, 66, a / FREEZE[1]), 0.05
		shake(0.7 * exp(-a * 5))
		return
	end
	-- from the front for the whole reveal: the fish comes at you, then into the player's arms
	local f, g = ease(FREEZE[2], 2.6, a), ease(2.3, HELD + 0.1, a)
	local z, o = ease(HOIST - 0.1, HOIST + 0.25, a), ease(HOIST, CARD_AT, a)
	local stop = clamp01((a - FREEZE[1]) / (FREEZE[2] - FREEZE[1]))
	local turn = 1 - stop -- the camera drifts round while time stands still
	from = V(
		x + mix(mix(-5.2, -1.2, f), 1.2, g) + 2.4 * o - 9 * turn,
		mix(mix(8.4, 7.4, f), 2.8, g),
		k - mix(mix(23.5, 21.5, f), 13.4 - 1.4 * z, g)
	)
	to = V(x + 0.4 * (1 - g), mix(mix(8, 6.9, f), 4.4 + 0.9 * z, g), k - mix(6, 0, g))
	fov, tilt = mix(58, 54, g), mix(-0.06, 0.03, f) * (1 - g)
	if C.still > 0 and a < FREEZE[2] then
		from = V(x + 1 - 9 * turn, 7.6 - 1.6 * turn, k - 24.5 + 2.5 * stop)
		to, fov = V(x + 1, 9.3, k - 11), 52
	end
	if fishSmall then
		-- low enough that a fish held under the chin is in the middle, clear of its name at the bottom
		from = to + (from - to) * 0.72 - V(0, 0.5 * g, 0)
		to -= V(0, (0.9 + 1.3 * z) * g, 0)
	else -- a tall fish overhead: step back until its top is under the words, the board stays at the foot
		local far = math.clamp((5.2 + fishRest + fishTop + 1.1) / 10.5, 1, 2.4)
		local more = 1 + (far - 1) * z
		from = to + (from - to) * more
		local rise = V(0, 6.4 * (more - 1), 0)
		from, to = from + rise * 0.5, to + rise
	end
	if a < FREEZE[2] then
		shake(0.02 + 0.22 * ease(0.7, 1, stop))
	elseif a > HELD then
		shake(0.5 * exp((HELD - a) * 6) + (if a > HOIST then 0.2 * exp((HOIST - a) * 8) else 0))
	else
		shake(0.35 * exp((FREEZE[2] - a) * 7))
	end
end

-- ---------- one moment ----------
-- The torn white water behind the fish, from the reeling until the player rides the wave behind it: the film's
-- wakeOf, on the real sea. It remembers where the fish was in the last seconds.
-- How much higher the board lies than Pulls has it: on the swell, and on top of the foam (Sea/Wake, LIFT). Gone
-- when the ride begins.
local function afloat(): number
	if not Sea.ready then
		return 0
	end
	local at = Pulls.board(t - TURN, t).Position
	return max(0, Surfing.water(at.X, at.Z) + 0.42) * (1 - ease(ON - 0.5, ON, t))
end

local path: { { at: Vector3, t: number, far: number } } = {}
local foamy = false
local function foam(F: Swimmer)
	if not Sea.ready or t <= RUSH or t >= min(ON + 1, FAIL) then
		if foamy then
			foamy = false
			table.clear(path)
			if t <= RUSH or t >= FAIL then
				Sea.Wake.hide()
			end
		end
		return
	end
	foamy = true
	local now = V(F.p.X, 0, F.p.Z)
	local last = path[1]
	if t < ON and (not last or (now - last.at).Magnitude > 0.3) then
		local far = if last then last.far + (now - last.at).Magnitude else 0
		table.insert(path, 1, { at = now, t = t, far = far })
	end
	while #path > 2 and t - path[#path].t > 1.4 do
		table.remove(path)
	end
	local live = 1 - clamp01(t - ON)
	local points = {}
	for i, q in path do
		local a, other = t - q.t, path[i + 1] or path[i - 1]
		if not other then
			break
		end
		local way = if path[i + 1] then q.at - other.at else other.at - q.at
		local wide = 1.4 + 5.8 * a
		-- it leans with the water: lying flat, one half of it went under on a swell
		local side = V(-way.Z, 0, way.X).Unit
		local l, r = q.at - side * wide, q.at + side * wide
		side += V(0, (Surfing.water(r.X, r.Z) - Surfing.water(l.X, l.Z)) / (2 * wide), 0)
		table.insert(points, {
			at = V(q.at.X, Surfing.water(q.at.X, q.at.Z), q.at.Z),
			side = side,
			up = V(0, 1, 0),
			wide = wide * live,
			age = a / 1.4,
			far = q.far * 1.2,
		})
	end
	Sea.wake(Sea.lane(), points)
end

local function drawWater(R: Rider, F: Swimmer)
	local r = run
	local riding = t > ON and t < LEAP + FREEZE[1]
	-- white water behind the board and the fish
	local e = R.e
	if riding and e and not Sea.ready and not e.air and t < ENDED + 1 then
		local across = CFrame.Angles(0, R.head, 0).RightVector
		Props.wake(1, V(R.p.X, 0.12, R.p.Z + 2), 0.8, across)
	elseif not Sea.ready and t > SLAM and t <= ON then
		Props.wake(1, V(R.p.X, 0.12, R.p.Z + 2), 0.8, Vector3.xAxis)
	else
		Props.wake(1, nil)
	end
	if not Sea.ready and t > RUSH and t < min(ENDED, FAIL) then
		local across = CFrame.Angles(0, F.yaw, 0).RightVector
		local wild = if e and e.dashRun then 1.5 else 1
		Props.wake(2, V(F.p.X, 0.10, F.p.Z), mix(1.4, 0.7, ease(ON - 0.7, ON, t)) * wild, across)
	else
		Props.wake(2, nil)
	end
	if t > RUSH and t < TURN + 0.8 then -- the fish as it comes in
		for i = 0, 119 do
			local life = 0.75
			local n = floor(t / life + i / 120)
			local born = (n - i / 120) * life
			local a = t - born
			if born < RUSH or a < 0 or born > TURN then
				continue
			end
			local h = chargeIn(born)
			local w = rand(i + n * 3) * 6.28
			local y = (7 + 12 * rand(i * 7 + n)) * a - 19 * a * a
			if y > 0 then
				puff(
					h.X + cos(w) * (0.6 + 8 * a),
					y,
					h.Z + sin(w) * (0.6 + 8 * a),
					(0.16 + 0.42 * rand(i * 5 + n))
						* (1 - a / life)
						* 1.4
						* (1 + abs(h.Z - from.Z) / 85)
				)
			end
		end
	end
	if e and reeling(t) and e.mood ~= "turn" then
		local since = e.moodAge
		local p = chargeIn(t - since)
		local wild = e.mood == "thrash"
		splash(V(p.X, 0, p.Z), since, if wild then 2.6 else 2, 61, 80)
		local rings: { number } = if Sea.ready then {} else { 0, 0.33, 0.66 }
		for _, o in rings do -- the real sea has foam there
			local a = (t * 1.5 + o) % 1
			ring(
				V(F.p.X, 0, F.p.Z),
				3 + a * (if wild then 15 else 7),
				(1 - a) * (if wild then 0.85 else 0.35)
			)
		end
	end
	if r and t > ON and t < DONE then
		local T = t - ON
		Surfing.draw(r, function(a: number): Fight.Moment
			return moment(max(ON, t - a)) :: Fight.Moment
		end, T, t, waveSize(t))
	end
	foam(F)
end

-- The light from below: a better colour with every pull, boiling before the leap.
local function drawDeep(at: Vector3): Color3
	local tint = glows[1]
	for i, h in HEAVES do
		tint = tint:Lerp(glows[i + 1] or tint, ease(h, h + 0.18, t))
	end
	local calm = t > DONE and t < LEAP
	local since = t - LEAP
	if not calm then
		local aim = ease(FLY + 0.2, FLY + 0.5, t) * (1 - ease(PLOP - 0.08, PLOP + 0.08, t))
		if t > FLY and t < PLOP + 0.1 then -- where the hook will land, in the colour of that water
			local spot = V(0, 0, -LAND)
			local _, name = zoneAt(LAND)
			local color, away = Rarities.byId[name].color, (from - spot).Magnitude
			local size = max(3.2, away * 0.07)
			local u = (t * 1.6) % 1
			Props.lamp(spot, color, 0.8 * aim, size * 0.45, size * 2.2 * ease(15, 110, away), t)
			ring(spot, size, 0.95 * aim, color)
			ring(spot, size * (1 - 0.75 * u), 0.9 * aim * sin(u * PI), color)
			Props.dome(at, 0, tint)
			return tint
		end
		Props.lamp(at, tint, if since > 0 then 1.2 * (1 - ease(1.6, 2.7, since)) else 0, 5, 8, t)
		Props.dome(at, 0, tint)
		return tint
	end
	local n, pulse, near = lift(t), beat(t), swell(t)
	local lit = 1 - out_(t)
	local glow = (0.25 * ease(DONE + C.tug, DONE + C.tug + 0.2, t) + 0.36 * n + 0.5 * pulse) * lit
		+ 1.5 * near
	Props.lamp(
		at,
		tint,
		glow,
		(4.2 + 2.6 * n + 2.4 * pulse + 3 * near) * 0.62,
		3 + 3.4 * n + 5 * pulse + 6 * near,
		t
	)
	Props.dome(at, near, tint)
	local function wave(h: number)
		local a = t - h
		if a > 0 and a < 1.3 then
			ring(at, 1 + a * 7, 0.8 * (1 - a / 1.3))
		end
	end
	wave(DONE + C.tug)
	wave(DONE + C.tug + 0.14)
	wave(third() + C.fake + 0.45)
	for i, h in HEAVES do
		wave(h)
		wave(h + 0.16)
		splash(at, t - h, 0.7 + 0.5 * (i - 1), 70 + i, 16 + 14 * i)
	end
	splash(at, t - DONE - C.tug, 1.5, 81, 50)
	local stir = n * lit
	local many = (if t > DONE + C.tug then 6 else 0) * lit + 40 * stir + 60 * near
	for i = 0, min(150, floor(many)) do
		local life = 0.5 + 0.3 * rand(i)
		local k = floor(t / life + rand(i * 5))
		local born = (k - rand(i * 5)) * life
		local a = t - born
		if born < DONE + C.tug then
			continue
		end
		local w = rand(i * 3 + k * 7) * 6.28 - 2.4 * stir * a
		local d = math.sqrt(rand(i * 7 + k * 3)) * (1.4 + 1.3 * n)
		local y = (2 + 2.6 * n * rand(i + k)) * a - 9 * a * a
		if y > -0.1 then
			puff(
				at.X + cos(w) * d,
				y,
				at.Z + sin(w) * d,
				(0.10 + 0.22 * rand(i * 9)) * sin(clamp01(a / life) * PI) * (1 + 0.3 * n)
			)
		end
	end
	if stir > 0.6 then -- a whirlpool turns round the light
		for i = 0, 35 do
			local a = (t * 0.7 + rand(i * 11)) % 1
			local d = (5 + 2 * n) * (1 - a) + 1.5
			local w = (i % 3) * 2.09 + 0.8 * rand(i * 3) - a * 6 - t * 2
			puff(at.X + cos(w) * d, 0.14, at.Z + sin(w) * d, 0.45 * sin(a * PI))
		end
	end
	return tint
end

local WARP =
	{ { 0, 0 }, { FREEZE[1], 0.32 }, { FREEZE[2], 0.36 }, { 2.4, 1 }, { 2.9, 1.5 }, { 9, 7.6 } }
local OVER =
	{ { 0, 0 }, { FREEZE[1], 0.36 }, { FREEZE[2], 0.39 }, { 2.35, 0.70 }, { HELD, 1 }, { 9, 1 } }

-- Out of the water, over, and down into the player's hands.
local function drawCatch(
	R: Rider,
	at: Vector3,
	leapP: Vector3,
	sit: number,
	tint: Color3,
	dt: number
)
	local since = t - LEAP
	if since <= 0 then
		Props.orb(nil, 0, tint, from, t)
		Props.rays(nil, 1, tint, 0, t)
		return
	end
	local frozen = C.still > 0 and since > FREEZE[1] - 0.02 and since < FREEZE[2]
	local sight = (leapP - from).Unit
	local g, arms = ease(0, 0.3, since), ease(2.2, HELD, since)
	Props.orb(
		if frozen then leapP else nil,
		clamp01((since - FREEZE[1]) / (FREEZE[2] - FREEZE[1])),
		tint,
		from,
		t
	)
	local size = (if fishSmall then 11 else 24) * g * (1 + 0.05 * sin(t * 6))
	Props.rays(leapP + sight * 5, size, tint, if frozen then 0 else g, t)
	for i = 1, Props.STARS do
		local a = ((t + rand(i) * 1.1) % 1.1) / 1.1
		local w = rand(i * 3) * 6.28 + i
		local d = (3.6 + 4 * a * rand(i * 5 + 1)) * (if fishSmall then 0.4 else 1)
		Props.star(
			i,
			if frozen then nil else leapP + V(cos(w) * d, sin(w) * d - a * 1.2, 0.6),
			(0.35 + 0.75 * rand(i * 7)) * sin(a * PI) * g * 1.6
		)
	end
	local f = fish
	if frozen then
		if f then -- a long fish would stick out of the ball: it waits under the sea, still loaded
			f:step(Stage.cf(CFrame.new(leapP - V(0, 80, 0))), gone, 1, 0, t)
		end
		return
	end
	local out = since - FREEZE[2]
	if out > 0 and out < 1.3 then -- the ball of water bursts
		for i = 0, if fishSmall then 90 else 200 do
			local y = 1 - 2 * rand(i * 3 + 5)
			local c = math.sqrt(1 - y * y)
			local w = rand(i * 7 + 2) * 6.28
			local d = 2.4 + (7 + 17 * rand(i * 11)) * (1 - exp(-3.4 * out))
			local py = leapP.Y + y * d - 7 * out * out
			if py > 0 then
				puff(
					leapP.X + cos(w) * c * d,
					py,
					leapP.Z + sin(w) * c * d,
					(0.12 + 0.55 * rand(i * 5) ^ 2.4) * (1 - ease(0.5, 1.3, out))
				)
			end
		end
	end
	if f then
		local lunge = if out > 0 and not fishSmall then sin(clamp01(out / 0.85) * PI) * 5.5 else 0
		local pace = if since > HELD then 1 else 2
		gone += dt * (if since > HELD then 1.2 else 2.4)
		f:step(
			Stage.cf(
				CFrame.new(leapP - sight * lunge)
					* CFrame.fromEulerAnglesYXZ(
						mix(-0.30, -0.30, arms),
						mix(0.45 - 0.3 * ease(FREEZE[2], 2, since), 0, arms),
						PI * 2 * ease(1.45, 2.25, since)
							+ 0.16 * sin((since - FREEZE[2]) * 4) * (1 - arms)
							+ sit * 0.3
					)
			),
			gone,
			pace,
			0,
			t
		)
		if not f.model.Parent then
			f.model.Parent = Stage.folder()
		end
	end
	local W = curve(WARP, since)
	splash(at, W + 0.02, if fishSmall then 1.6 else 4.4, 51, if fishSmall then 60 else 130)
	splash(at, W * 0.8, 2.2, 91, 60)
	for i = 0, 69 do -- water pulled up with it
		local b = 0.02 + i * 0.013
		local a = (W - b) * 0.9
		if a < 0 or a > 1.1 then
			continue
		end
		local y = 9.5 * ease(0, 0.32, b) - 9 * a * a - rand(i * 3) * 1.4
		if y > 0 then
			puff(
				at.X + (rand(i) - 0.5) * 4 + a * 2 * (rand(i * 11) - 0.5),
				y,
				at.Z + (rand(i * 7) - 0.5) * 4,
				(0.10 + 0.2 * rand(i * 5)) * (1 - a / 1.1)
			)
		end
	end
	for _, o in { 0, 0.10, 0.22 } do
		local a = W - o
		if a > 0 and a < 1.6 then
			ring(at, 2 + a * 14, 0.9 * (1 - a / 1.6))
		end
	end
	if since > HELD then
		splash(V(R.p.X, 0, R.p.Z), since - HELD, 2.4, 63, 80)
		for _, o in { 0, 0.15 } do
			local a = clamp01((since - HELD - o) / 1.1)
			ring(R.p, 2.4 + 8 * a, 0.8 * (1 - a))
		end
	end
end

local function drawBobber(tip: Vector3, drawn: number, lag: number)
	if t < FLY then -- it hangs from the tip and swings
		local sway = 0.16 * sin(t * 3.2) - 0.5 * drawn + 0.18 * drawn * sin(t * 5) - 1.3 * lag
		local p = tip + CFrame.Angles(sway, 0, 0):VectorToWorldSpace(V(0, -1.2, 0))
		Props.bobber(CFrame.new(p), 0.42)
		Props.line(tip, p, 0)
		Props.wake(3, nil)
		return
	end
	if t < PLOP then
		local p = flyAt(t)
		Props.bobber(CFrame.new(p) * CFrame.Angles(t * 9, 0, t * 4), 0.95)
		Props.line(tip, p, 3 * ease(FLY, FLY + 0.8, t), nil, 1.3)
		Props.wake(3, p, 0.5, Vector3.xAxis, Color3.fromRGB(190, 214, 240))
		for _, z in LINES do
			local r = z[1] :: any
			local a = t - crossAt(r)
			if r < LAND and a > 0 and a < 0.9 then
				for _, o in { 0, 0.12 } do
					ring(
						V(0, 0, -r),
						3 + max(0, a - o) * 34,
						if a > o then 0.8 * (1 - a / 0.9) else 0
					)
				end
			end
		end
		return
	end
	Props.wake(3, nil)
	if t >= HOOK + 0.12 then
		Props.bobber(nil)
		return
	end
	local bit = t > BITE
	local nib = 0
	for _, at in { PLOP + 0.75, PLOP + 1.5 } do -- it noses at the bait first
		nib += exp(-((t - at) * 9) ^ 2) * 0.55
	end
	local under = if bit then ease(BITE - 0.05, BITE + 0.1, t) * (1.35 + 0.25 * sin(t * 34)) else 0
	local p =
		V(if bit then sin(t * 20) * 0.12 else 0, 0.28 + 0.12 * sin(t * 2.6) - nib - under, -LAND)
	Props.bobber(
		CFrame.new(p) * CFrame.Angles(0.12 * sin(t * 2), 0, 0.15 * sin(t * 1.7) + nib * 0.5),
		1.15
	)
	Props.line(V(4.5, 24, -LAND + 48), p + V(0, 1.55, 0), if bit then 0.2 else 2.6)
	for _, s in
		{ PLOP, PLOP + 0.25, PLOP + 0.5, PLOP + 0.75, PLOP + 1.5, BITE, BITE + 0.35, BITE + 0.7 }
	do
		local a = t - s
		if a > 0 and a < 1.6 then
			ring(p, 1 + a * 5.5, 0.75 * (1 - a / 1.6))
		end
	end
	splash(p, t - PLOP, 1.5, 3, 80)
	splash(p, t - PLOP - 0.28, 0.7, 13, 20)
	splash(p, t - BITE, 1.1, 9, 60)
	splash(p, t - BITE - 0.4, 0.8, 5, 40)
end

local function back(at: number): number -- from where they really stood to the line
	return shiftZ * (1 - ease(0, 0.35, at))
end
-- With the film's sea the water has swells: away from the dock the whole scene floats on them. On the big
-- wave itself Surfing knows the height.
local function swellAt(): number
	if t < HOOK and t > FLY + SIDE then
		return Surfing.water(0, -LAND) * ease(FLY + SIDE, PLOP, t)
	elseif t > LEAVE and t < ON then
		return Surfing.water(0, -ran(t)) * ease(LEAVE, LEAVE + 0.5, t)
	elseif t >= DONE then
		return Surfing.water(Surfing.X, -ran(min(t, LEAP)))
	end
	return 0
end

-- Gives the camera what was worked out for this frame.
local function film()
	local camera = workspace.CurrentCamera
	if camera then
		local view = Stage.cf(CFrame.lookAt(from, to, upward) * CFrame.Angles(0, 0, tilt))
		local glideIn = ease(0, 0.45, clock)
		local before = fromView
		if before and glideIn < 1 then
			view = before:Lerp(view, glideIn)
			fov = mix(fromFov, fov, glideIn)
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = view
		camera.Focus = Stage.cf(CFrame.new(to))
		camera.FieldOfView = fov
	end
end

-- From the moment the player is thrown over the lip of the big wave.
local function drawLip(d: Doll.Doll, dt: number): (Rider, Vector3)
	if not lipOn then
		lipOn = true
		Surfing.calm()
		local e = moment(LIP) :: Fight.Moment
		Surfing.set(e, LIP - ON, 1)
		local R = rider(LIP)
		local on = R.on :: Surfing.Place
		local view = Surfing.view(e, on, 1, 0)
		Lip.begin(
			if C == TIERS.easy then "easy" elseif C == TIERS.medium then "medium" else "hard",
			{
				me = on.me,
				board = on.board,
				pose = poseAt(LIP),
				fish = pull(LIP).p,
				wave = Surfing.wave() :: any,
				view = { from = view.from, to = view.to, up = view.up, fov = view.fov, tilt = 0 },
			},
			glows
		)
		CARD = LIP + Lip.finish
	end
	Stage.frame = Show.lane
	Stage.base().CFrame = Stage.frame
	local view, p, seen = Lip.draw(t - LIP, dt, d, {
		model = fish,
		small = fishSmall,
		hold = fishHold,
		below = fishRest,
		above = fishTop,
		long = fishLong,
	})
	from, to, upward, fov, tilt = view.from, view.to, view.up, view.fov, view.tilt
	Stage.finish()
	film()
	return { p = p, r = -p.Z, yaw = 0, pitch = 0, roll = 0, head = 0, on = nil, e = nil }, seen
end

-- A ride on the big wave that was lost: see Spill.
local spillOn = false
local function spilling(): boolean
	local e = log[#log]
	return FAIL < NEVER and t >= FAIL and FAIL > ON and e ~= nil and e.part == "wave" and Sea.ready
end
local function drawSpill(d: Doll.Doll): (Rider, Vector3)
	local e = t - FAIL
	Stage.frame = Show.lane
	Stage.base().CFrame = Stage.frame
	Stage.begin(from)
	if not spillOn then
		spillOn = true
		local m = moment(FAIL) :: Fight.Moment
		local on = Surfing.place(m, FAIL - ON, 0)
		Spill.begin({
			me = on.me,
			board = on.board,
			pose = poseAt(FAIL),
			moment = m,
			at = FAIL - ON,
			view = { from = from, to = to, up = upward, fov = fov },
		})
	end
	Props.smudge(nil, 0, 1, 0, e)
	local view = Spill.draw(e, d)
	from, to, upward, fov, tilt = view.from, view.to, view.up, view.fov, 0
	Stage.finish()
	film()
	local p = Spill.at(e)
	return { p = p, r = -p.Z, yaw = 0, pitch = 0, roll = 0, head = 0, on = nil, e = nil }, p
end

local function draw(dt: number)
	local d = doll :: Doll.Doll
	passed = dt
	if t >= LIP then
		return drawLip(d, dt)
	end
	if spilling() then
		return drawSpill(d)
	end
	local start = if t > LEAVE and #log > 0 then moment(max(t, ON)) else nil
	if start and t < LEAP + FREEZE[1] then -- the flash of the burst hides the change back to the calm sea
		Surfing.form = if run and run.surf then run.surf.form else nil
		Surfing.set(start, t - ON, waveSize(t))
	elseif t > LEAP then
		Surfing.clear()
	end
	local R, F = rider(min(t, LEAP + 3)), pull(min(t, LEAP))
	local leapT = min(t, LEAP)
	local leapR = ran(leapT)
	local at = moment(leapT)
	local leapX = if t > ON and at then Surfing.X else 0
	-- the player may stand anywhere along the line: they stumble back to the middle when the line goes slack
	local slide = if TURN < NEVER then 1 - ease(TURN, TURN + 1.2, t) else 1
	Stage.frame = Show.lane * CFrame.new(shiftX * slide, swellAt(), 0)
	Stage.base().CFrame = Stage.frame

	local tugging = if reeling(t) then moment(t) else nil
	if tugging then
		Tug.step(tugging, dt, t > FAIL)
	end
	shoot(R, F, leapR, leapX)
	Stage.begin(from)
	local since = t - LEAP
	local hero = since > FREEZE[1]
	local lampAt = V(leapX + 1, 0, -leapR - 11)

	-- player, board and rod
	local shown = not (t > FLY + SIDE and t < HOOK + 0.12)
	local tip = V(0, DOCK_Y + 6, -DOCK - 4)
	local drawn = if t < LETGO then ease(0, 0.9, t) else 0
	local lag = ease(LETGO, FLY - 0.13, t) * (1 - ease(FLY - 0.12, FLY - 0.02, t))
	local push = ease(HOIST - 0.12, HOIST + 0.06, since)
	local sit = if since > HOIST
		then exp((HOIST - since) * 5) * sin((since - HOIST) * 15) * 0.5
		else 0
	local over = curve(OVER, since)
	local leapP = V(
		mix(lampAt.X, R.p.X, over),
		mix(
			-2.6,
			(
				if fishSmall
					then (fishHold - 0.5 * (1 - push)) * d.k + fishRest
					else (4 + 1.45 * push) * d.k + fishRest
			)
				+ max(0, R.p.Y - 0.15) * 0.6
				+ min(0, R.p.Y - 0.15),
			over
		)
			+ 4 * 8.2 * over * (1 - over)
			+ sit * 0.5,
		mix(lampAt.Z, R.p.Z - (if fishSmall then 1.6 else 0.3), over ^ 3)
	)
	if shown then
		local pulled = t >= TURN and t < ON
		local me, pose, way
		if pulled then
			me, pose, way = Pulls.player(t - TURN, t)
			me, pose, way = Tug.leave(ease(0, 0.2, t - TURN), me, pose, way)
			me += V(0, afloat() * ease(SLAM - 0.3, SLAM, t), 0)
		elseif tugging then
			me, pose, way = Tug.player(tugging, t)
			me = CFrame.new(0, 0, back(t)) * me
			local k = ease(RUSH, RUSH + 0.2, t)
			k *= 1 - ease(FAIL, FAIL + 0.15, t)
			pose = Doll.mix(poseAt(t), pose, k)
			pose.handL = pose.handL:Lerp(pose.handR - way * 0.62, 1 - k)
		else
			pose = poseAt(t)
			way =
				V(sin(pose.rodS) * cos(pose.rodE), sin(pose.rodE), -cos(pose.rodS) * cos(pose.rodE))
			pose.handL = (pose.handR - way * 0.62):Lerp(pose.handL, pose.free)
		end
		local yaw, roll = R.yaw, R.roll
		if hero then
			yaw, roll = 0, 0
		end
		local turn = CFrame.fromEulerAnglesYXZ(R.pitch * 0.75, yaw, roll * 0.8)
		local on = R.on
		me = me or (if on then on.me else CFrame.new(R.p + V(0, 0, back(t))) * turn)
		d:put(me, pose)
		if hero then
			Props.hideRod()
		elseif pulled then
			local hold = V(F.p.X, 0.15, F.p.Z)
			local bend, slack, red, wide, shiver = Pulls.line(t - TURN, t)
			tip = Props.rod(d.grip, me:VectorToWorldSpace(way), (hold - d.grip).Unit, bend, d.k)
			Props.line(tip, hold + V(shiver, 0, 0), slack, WHITE:Lerp(RED, red), wide)
		elseif tugging then
			local hold = V(F.p.X, 0.2, F.p.Z)
			local bend, slack, color, wide, shiver = Tug.line(tugging, t)
			if t > FAIL then
				bend = 0.25 * exp((FAIL - t) * 3) * abs(cos((t - FAIL) * 24))
			end
			local toward = (hold - d.grip).Unit
			tip = Props.rod(d.grip, me:VectorToWorldSpace(way), toward, bend, d.k)
			Props.line(if t < FAIL then tip else nil, hold + V(shiver, 0, 0), slack, color, wide)
		else
			local toward, bend = V(0, -0.75, 0.8).Unit, 0.10
			local hold = if t < RUSH
				then V(0, 0.6, -LAND)
				else (if F.n then F.p else V(F.p.X, 0.1, F.p.Z))
			if t < PLOP then
				local sprung = if t > FLY - 0.06
					then exp((FLY - 0.06 - t) * 5) * cos((t - FLY + 0.06) * 17)
					else 0
				if sprung ~= 0 then
					toward = V(0, -0.55, -1).Unit * math.sign(sprung)
					bend = 0.65 * abs(sprung)
				else
					bend = 0.10
						+ 0.22 * drawn * (1 + 0.15 * sin(t * 30) * Catch.power(t))
						+ 0.55 * lag
				end
			else
				if t > LEAP then
					hold = leapP
				elseif t > DONE then
					hold = V(lampAt.X, 0.1, lampAt.Z)
				end
				toward = (hold - d.grip).Unit
				local e = R.e
				if t < HOOK then
					bend = 0.10
				elseif t > FAIL then
					bend = 0.25 * exp((FAIL - t) * 3) * cos((t - FAIL) * 24)
				elseif t > LEAP then
					bend = 0.55
				elseif t > DONE then
					local tug = DONE + C.tug
					bend = 0.08
						+ (1 - out_(t))
							* (0.60 * ease(tug, tug + 0.06, t) + (if t > tug
								then 0.30 * exp((tug - t) * 4) + (0.02 + 0.02 * lift(t)) * sin(
									t * 38
								)
								else 0) + 0.24 * beat(t))
				elseif e then
					bend = 0.30
						+ 0.62 * e.T
						+ 0.03 * sin(t * 9)
						+ (if e.T > 0.84 then 0.03 * sin(t * 47) else 0)
				else
					bend = 0.7
				end
			end
			tip = Props.rod(d.grip, me:VectorToWorldSpace(way), toward, bend, d.k)
			if t >= HOOK + 0.12 then -- the line turns red and shivers when it is about to break
				if t < FAIL then
					local T = if R.e then R.e.T else 0.8
					local slack = 1.5 * (1 - T) * (1 - T)
					if t > LEAP then
						slack = 0.3
					elseif t < RUSH then
						slack = 0.4
					elseif t > DONE then
						slack = 2.2
							* (
								1
								- ease(DONE + C.tug - 0.02, DONE + C.tug + 0.05, t)
									* (1 - out_(t))
							)
					end
					local hot = if t > ON then ease(0.8, 1, T) else 0
					Props.line(
						tip,
						hold + V(sin(t * 70) * 0.10 * hot, 0, 0),
						slack,
						WHITE:Lerp(RED, hot),
						1 + 0.5 * hot
					)
				else
					Props.line(nil, Vector3.zero, 0)
				end
			end
		end
	else
		d:hide()
		Props.hideRod()
	end
	if hero then
		Props.line(nil, Vector3.zero, 0)
	end
	if t > TURN and shown then
		if t < ON then
			Props.board(Pulls.board(t - TURN, t) + V(0, afloat(), 0))
		elseif hero then
			Props.board(CFrame.new(R.p) * CFrame.Angles(0, 1.35, 0))
		elseif R.on then
			Props.board(R.on.board)
		else
			Props.board(CFrame.new(R.p) * CFrame.fromEulerAnglesYXZ(R.pitch, R.yaw, R.roll))
		end
	else
		Props.board(nil)
	end
	drawBobber(tip, drawn, lag)

	-- light gathers at the tip near full power
	local pw = if t < LETGO then Catch.power(t) else POWER
	if since <= 0 then
		for i = 1, Props.STARS do
			if t < FLY and pw > 0.5 then
				local a = (t * 2.4 + rand(i)) % 1
				local w = rand(i * 3) * 6.28 + t * 2
				local o = 1.9 * (1 - a)
				Props.star(
					i,
					tip + V(cos(w) * o, sin(w) * o, 0),
					0.9 * ease(0.5, 0.9, pw) * sin(a * PI)
				)
			else
				Props.star(i, nil, 0)
			end
		end
	end

	-- the unknown fish: a dark shape under the water
	local dark = 0
	if t > PLOP + 0.3 and t < LEAP + 0.1 then
		dark = ease(PLOP + 0.3, PLOP + 1.4, t) * 0.92
		if t > HOOK and t < RUSH then
			dark = 0
		end
		if t > DONE then
			local a = t - DONE
			dark = if a < 0.45
				then dark * (1 - ease(0.05, 0.42, a))
				else max(
					if C.tug > 2
						then 0.95 * ease(0.45, 0.8, a) * (1 - ease(C.tug - 0.5, C.tug - 0.1, a))
						else 0,
					0.25 * lift(t) * (1 - out_(t)) + 0.85 * ease(0.1, 1, swell(t))
				)
		end
		if t > FAIL then
			dark *= 1 - ease(FAIL + 0.4, FAIL + 1.8, t)
		end
	end
	local small = if C == TIERS.easy then 0.6 else 1
	local large = if t > DONE + 0.45
		then (if C.tug > 2 and t < DONE + C.tug - 0.1
			then 3.7
			else (1.4 + 0.5 * lift(t) + 1.4 * swell(t)) * small)
		else (if t > HOOK then 2.1 else 1.4) * small
	Props.smudge(if dark > 0 then F.p else nil, F.yaw, large * 3, clamp01(dark), t, F.n)

	drawWater(R, F)
	if t > TURN and t < ON + 1.2 then
		Pulls.effects(t - dt - TURN, t - TURN, dt, cameIn)
	elseif pulling then
		Pulls.clear()
	end
	pulling = t > TURN and t < ON + 1.2
	local tint = drawDeep(lampAt)
	drawCatch(R, lampAt, leapP, sit, tint, dt)
	Stage.finish()

	film()
	return R, leapP
end

-- ---------- what the screen says ----------
local function words(R: Rider, leapP: Vector3)
	local put, text = RideHud.put, RideHud.text
	local touch = RideHud.touch()
	local lip = t >= LIP
	local since = if lip then Lip.since(t - LIP) else t - LEAP
	local asks = if lip then Lip.asks else C.still > 0
	local r = run
	-- the cast
	put("perfect", t > LETGO and t < LETGO + 1.1, pop(t - LETGO), -4)
	-- distance, and which water it landed in
	local flying = t > FLY + SIDE and t < min(BITE, HOOK)
	if flying then
		local out = -flyAt(min(t, PLOP)).Z
		text("km", Format.distance(max(0, out - DOCK - 8) * 10, true))
		local line, name = zoneAt(out)
		text("band", `{name} water`)
		RideHud.fill("band", Rarities.byId[name].color)
		put("km", true, if t > PLOP then 1 + 0.12 * exp((PLOP - t) * 7) else 1)
		put("band", true, if t > PLOP then pop(t - PLOP) else pop(t - crossAt(line), 0.2))
	else
		put("km", false)
		put("band", false)
	end
	-- the bite
	local bit = t > BITE and t < min(HOOK, BITE + 9) + 0.12
	put("bang", bit, pop(t - BITE), sin(t * 30) * 5)
	text("hook", if touch then "Tap now to hook it!" else "Click now to hook it!")
	put("hook", bit, 1 + 0.06 * sin(t * 16))
	-- the ride
	local e = R.e
	if r and e and t < min(DONE, FAIL) + 0.2 then
		RideHud.press(if t < min(DONE, FAIL) then e.steer else 0)
		RideHud.lives(if e.part == "wave" then e.hearts else nil)
		RideHud.danger(if e.part == "wave" then 0 else Tug.danger(e, t))
		-- the last thing that paid: a jump over the lip, or the coins for a tube
		local since_, what: Fight.Event? = 9, nil
		for i = #r.events, 1, -1 do
			local q = r.events[i]
			if t - ON - q.t > 1.9 or e.part == "reel" then
				break
			end
			if q.name == "jump" or (q.name == "out" and q.p > 0) then
				since_, what = t - ON - q.t, q
				break
			end
		end
		local jump = if what and what.name == "jump" then r.jumps[what.p] else nil
		if what then
			local paid = not jump or what.p <= Config.RAMP_PAID
			text("gain", `+{Format.short(if jump then jumpPay else seaCoin * what.p)}`)
			text(
				"gainNote",
				if not jump
					then "Out of the tube!"
					elseif jump.combo > 1 then `Big air! Combo ×{jump.combo}`
					else "Big air!"
			)
			RideHud.flash("gain", if paid then since_ - 0.2 else -1, 1.6, -5)
			RideHud.flash("gainNote", since_ - 0.28, 1.5, -5)
		else
			put("gain", false)
			put("gainNote", false)
		end
		text("tube", string.format("%.1f s", e.tube))
		put("tube", e.phase == "tube" and e.tube > 0.15)
	else
		RideHud.press(0)
		RideHud.lives(nil)
		RideHud.danger(0)
		for _, id in { "gain", "gainNote", "tube" } do
			put(id, false)
		end
	end
	-- the quiet water and the pulls
	local film = if t > DONE and t < CARD
		then ease(DONE, DONE + 0.6, t) * (1 - ease(LEAP + HOIST - 0.1, LEAP + HOIST + 0.2, t))
		else 0
	RideHud.bars(film)
	RideHud.sheet("dark", if t < LEAP then film * (0.10 + 0.20 * out_(t) * (1 - swell(t))) else 0)
	local ask = t - askAt()
	local asking = DONE < NEVER and #HEAVES < #C.open and ask > 0
	put("pull", asking, pop(ask, 0.16))
	put("pullRing", asking, 1 + 1.1 * max(0, 1 - ask / 0.42))
	-- the ball of water
	local stop = clamp01((since - FREEZE[1]) / (FREEZE[2] - FREEZE[1]))
	local frozen = asks and since > FREEZE[1] and since < FREEZE[2] and stop > 0.1
	if frozen then
		local camera = workspace.CurrentCamera
		if camera then
			local p = camera:WorldToViewportPoint(Stage.at(leapP))
			RideHud.aim("what", p.X / camera.ViewportSize.X, p.Y / camera.ViewportSize.Y)
		end
	end
	put(
		"what",
		frozen,
		1.75 -- text itself can be no larger than 100
			* pop(stop - 0.10, 0.14)
			* (1 + 0.16 * abs(sin(stop * PI * 3)) ^ 6 + 0.35 * ease(0.72, 1, stop)),
		7 * sin(stop * 60) * ease(0.6, 1, stop)
	)
	local flash = 0
	if since > 0 and t < CARD then
		flash = if lip then 0 else (if asks then 1 else 0.5) * (1 - ease(0, 0.16, since))
		if (asks or lip) and since > FREEZE[2] then
			flash = max(flash, 0.9 * (1 - ease(FREEZE[2], FREEZE[2] + 0.16, since)))
		end
	end
	if spilling() then
		flash = Spill.white(t - FAIL)
	end
	RideHud.sheet("white", flash)
	put(
		"rare",
		since > 1.35 and t < CARD,
		if since < 1.52
			then mix(1.9, 1, ease(1.35, 1.52, since))
			else 1 + 0.05 * exp((1.52 - since) * 8) * cos((since - 1.52) * 40),
		-3
	)
	put("caught", since > HOIST + 0.1 and t < CARD, pop(since - HOIST - 0.1, 0.3))
	-- the weight counts up as the fish lands in the arms
	local got = caughtItem
	local weighed = since - HELD
	local shownKg = got ~= nil and weighed > 0 and t < CARD
	if got and shownKg then
		local u = clamp01(weighed / COUNT)
		text(
			"weight",
			Format.weight(if u < 1 then got.weightKg * (1 - (1 - u) ^ 3) else got.weightKg)
		)
	end
	put("weight", shownKg, if weighed > COUNT then 1 + 0.22 * exp((COUNT - weighed) * 9) else 1)
	put("record", shownKg and isRecord and weighed > COUNT, pop(weighed - COUNT, 0.3), 3)
	-- it got away
	local lost = t - FAIL - (if spilling() then Spill.words else 0.15)
	text("lost", if whyLost == "snap" then "The line snapped!" else "It got away!")
	text(
		"lostNote",
		if whyLost == "snap"
			then "Pull away from the fish, and let go while it thrashes"
			elseif
				whyLost == "away"
				and run
				and run.part == "reel"
			then "Hold the side it is not running to"
			elseif whyLost == "hearts" then "You ran out of hearts. Steer past the white water"
			else "It got off the hook"
	)
	put("lost", lost > 0, pop(lost), -3)
	put("lostNote", lost > 0.2, pop(lost - 0.2))
end

-- ---------- scenes a player may skip once they have seen them (never the ride itself) ----------
local function scene(): (string?, number)
	if t > HOOK + 0.15 and t < ON - 0.6 and ON < NEVER then
		return "chase", ON - 0.2
	end
	if
		DONE < NEVER
		and C.open[1] > 1.2
		and #HEAVES == 0
		and t > DONE + 0.3
		and t < askAt() - 0.7
	then
		return "build-up", askAt() - 0.3
	end
	if t > (if LIP < NEVER then LIP + Lip.open + 0.2 else LEAP + 0.15) and t < CARD - 0.4 then
		return "reveal", CARD
	end
	return nil, 0
end

function Show.skip()
	local name, goal = scene()
	if name and Show.seen[name] and not Show.hold then
		t = goal
	end
end

-- ---------- what the controller calls ----------
-- stand: the character's feet, in the world. Call on the first press; the bar starts to fill now.
function Show.begin(character: Model, stand: Vector3): boolean
	local lane = Show.lane
	Stage.open(lane)
	local fluff = Sea.puff
	if fluff then
		Stage.soften(fluff)
	end
	Props.build()
	local wearer = Show.profile
	Props.look(wearer and wearer.rideId, wearer and wearer.wears.rod, wearer and wearer.wears.trail)
	Pulls.build()
	Surfing.build()
	task.spawn(Boil.build)
	Surfing.reset()
	if Sea.ready then
		Sea.setLane(lane)
	end
	RideHud.build(Show.skip)
	local d = Doll.new(character)
	if not d then
		return false
	end
	doll = d
	Sea.busy = true
	local at = lane:PointToObjectSpace(stand)
	shiftX, shiftZ = at.X, at.Z + DOCK
	local camera = workspace.CurrentCamera
	fromView, fromFov = camera and camera.CFrame, camera and camera.FieldOfView or 70
	t, clock = 0, 0
	LETGO, FLY, PLOP, BITE, HOOK = NEVER, NEVER, NEVER, NEVER, NEVER
	RUSH, TURN, LEAVE, SLAM, ON = NEVER, NEVER, NEVER, NEVER, NEVER
	DONE, FAIL, LEAP, CARD, ENDED = NEVER, NEVER, NEVER, NEVER, NEVER
	LIP, lipOn, spillOn = NEVER, false, false
	isRecord = false
	HEAVES, log, steps, lastCode = {}, {}, {}, -1
	run, caughtItem, fish, fishSmall, fishRest = nil, nil, nil, false, 1
	reeled, cameIn = 0, 0
	Tug.reset()
	lastPullView, rodeFrom = nil, nil
	C, cardShown, lostShown, nowIn, whyLost, gone = TIERS.easy, false, false, nil, "away", 0
	LANDED, cued = false, {}
	Show.hold = false
	RideHud.open(true)
	return true
end

-- The player let go. distanceM is a guess until the server answers with landed().
function Show.letgo(power: number, distanceM: number, perfect: boolean)
	if LETGO < NEVER then
		return
	end
	t = max(t, 0.05)
	POWER = power
	LETGO = t
	FLY = LETGO + 0.38
	LAND = DOCK + 8 + distanceM / 10
	PLOP = LETGO + Catch.flight(distanceM)
	RideHud.text("perfect", if perfect then "Perfect cast!" else "")
	if perfect then
		Show.onCue("perfect")
	end
end
function Show.landed(distanceM: number, perfect: boolean)
	if LETGO == NEVER then
		Show.letgo(0.5, distanceM, perfect)
	end
	LANDED = true
	if t <= FLY + 0.05 then
		LAND = DOCK + 8 + distanceM / 10
		PLOP = LETGO + Catch.flight(distanceM)
	end
end
function Show.bite()
	if HOOK == NEVER then
		BITE = max(t, PLOP + 0.2)
	end
end
-- The player pressed on the bite.
function Show.hook()
	if HOOK == NEVER then
		BITE = min(BITE, t)
		HOOK = t
	end
end
-- The server says what is on the line, but not which fish.
function Show.towing(level: Fight.Level, seed: number, tire: number, what: Types.RarityId)
	if HOOK == NEVER then
		HOOK = t
	end
	C = TIERS[level]
	task.spawn(FishModel.preload, what)
	glows = GLOWS[what] or { WHITE, PURPLE, GOLD, Rarities.byId[what].color }
	RUSH = max(t + 0.28, HOOK + C.chase)
	local r = Fight.new(level, seed, tire, true)
	run, log = r, r.log
	jumpPay, seaCoin = 0, 0
	local p = Show.profile
	if p then
		seaCoin = Economy.seaCoin(p, what)
		jumpPay = Economy.rampCoins(p, Gear.rampMult(p.rideId, p.ownedRides), 1, what)
	end
end
function Show.caught(item: Types.FishItem, record: boolean)
	caughtItem, isRecord = item, record
	local species = Fish.byId[item.speciesId]
	local f = FishModel.new(item.speciesId, item.weightKg)
	fish = f
	if f then
		local box = (FishModel.rig(item.speciesId) :: any).box
		fishRest = -box[1][3] * f.scale
		fishTop = box[2][3] * f.scale
		fishLong = (box[2][1] - box[1][1]) * f.scale
		local tall = fishRest + fishTop
		fishSmall = not FishSize.overhead((box[2][1] - box[1][1]) * f.scale, tall)
		fishHold = min(3, CHIN - tall / (if doll then doll.k else 1))
		f:glow(true)
	end
	RideHud.text("rare", `{string.upper(species.rarity)}!`)
	RideHud.tint("rare", Rarities.byId[species.rarity].color)
	RideHud.text("caught", species.name)
end
-- The server ended it without a fish.
function Show.lost(why: string)
	if FAIL == NEVER and caughtItem == nil then
		if run and (t > ON or reeling(t)) then
			FAIL, whyLost = t, why
			DONE, LEAP, CARD, HEAVES = NEVER, NEVER, NEVER, {}
			if LIP < NEVER then
				LIP, lipOn, ENDED = NEVER, false, t
			end
		else
			lostShown = true
			Show.onLost()
		end
	end
end

-- The player left in the middle: what was ridden so far goes to the server, which ends the ride.
function Show.quit()
	local r = run
	if r and not r.over then
		if #steps == 0 then
			steps = { 0, Fight.code(0, false) }
		end
		r.over = "away"
		Show.onRideEnd(Fight.pack(steps))
	end
end

-- Where the real character should be, in the world, so other players and streaming follow the ride.
function Show.where(): CFrame?
	if t < LEAVE or LEAVE == NEVER then
		return nil
	end
	if lipOn then
		return Stage.cf(CFrame.new(Lip.at(t - LIP) + V(0, 3, 0)))
	end
	if spillOn then
		return Stage.cf(CFrame.new(Spill.at(t - FAIL) + V(0, 3, 0)))
	end
	local R = rider(min(t, LEAP + 3))
	return Stage.cf(CFrame.new(R.p + V(0, 3, 0)) * CFrame.Angles(0, R.head, 0))
end

-- What is going on, for the tutorial.
function Show.now(): (string, Fight.Moment?, number)
	if t < LETGO then
		return "charge", nil, t
	elseif t < BITE then
		return "wait", nil, t - LETGO
	elseif t < HOOK then
		return "bite", nil, t - BITE
	elseif t > FAIL then
		return "lost", nil, t - FAIL
	elseif reeling(t) then
		return "ride", moment(t), t - RUSH
	elseif t < ON then
		return "chase", nil, t - HOOK
	elseif t >= LIP then
		return "catch", nil, t - LIP
	elseif t < DONE then
		return "ride", moment(t), t - ON
	elseif t < LEAP then
		return "pull", nil, t - DONE
	end
	return "catch", nil, t - LEAP
end
function Show.fight(): Fight.Fight?
	return run
end

-- Gives each cue once, when its moment comes. A moment that was skipped over stays silent.
local function cue(name: string, key: string, at: number, loud: number?)
	if t >= at and not cued[key] then
		cued[key] = true
		if t - at < 0.5 then
			Show.onCue(name, loud)
		end
	end
end
local TICKS = 9
local function weighing(from: number, long: number) -- the kilos: quick ticks that slow down
	for i = 1, TICKS do
		cue("tick", "tick" .. i, from + long * (i / TICKS) ^ 1.6)
	end
	if isRecord then
		cue("perfect", "record", from + long)
	end
end
local function cues()
	cue("cast", "cast", FLY)
	cue("plop", "plop", PLOP)
	cue("bite", "bite", BITE)
	cue("hook", "hook", HOOK)
	if TURN < NEVER then
		for i, h in hits do
			cue(h.name, "hit" .. i, TURN + h.at, h.loud)
		end
		cue("slam", "slam", SLAM)
	end
	for i, h in HEAVES do
		cue("pull", "pull" .. i, h)
	end
	if LEAP < NEVER then
		cue("leapout", "leapout", LEAP)
		cue("burst", "burst", LEAP + FREEZE[2])
		cue("flap", "flap", LEAP + HELD)
		weighing(LEAP + HELD, COUNT)
	end
	if t >= LIP and LIP < NEVER then
		cue("jump", "lip", LIP)
		cue("launch", "lipwater", LIP)
		cue("leapout", "lipfish", LIP + 0.4)
	end
	if lipOn then
		local hush, open = LIP + Lip.hush, LIP + Lip.open
		if Lip.asks then
			for i, k in Boil.KICKS do
				cue("boil-kick", "kick" .. i, mix(hush, open, k), 0.6 + 0.2 * i)
			end
			cue("suck-in", "suck", open - 0.7)
		end
		cue("burst", "lipburst", open)
		cue("flap", "lipflap", LIP + Lip.hands)
		cue("splashdown", "lipdown", LIP + Lip.down)
		cue("flap", "lipup", LIP + Lip.up, 0.7)
		weighing(LIP + Lip.down, (Lip.up - Lip.down) * COUNT / (HOIST - HELD))
	end
	if spilling() then
		cue("lip-crash", "buried", FAIL + 0.45)
		cue("thrash", "up", FAIL + Spill.rise)
		for i, at in Spill.leaps do
			cue("tug", "off" .. i, FAIL + at, 0.5 - 0.15 * i)
		end
		cue("lost", "lost", FAIL + Spill.words)
	else
		cue("lost", "lost", FAIL + 0.35)
	end
end

-- What goes on and on right now, for Controllers/Soundscape. Everything from 0 to 1.
export type Heard = {
	quiet: boolean, -- the line went dead: no music
	line: number, -- running off the reel
	scrape: number,
	board: number, -- on the water
	wave: number,
	air: number,
	boil: number,
	under: number, -- the player is under water
}
function Show.heard(): Heard
	local h: Heard =
		{ quiet = false, line = 0, scrape = 0, board = 0, wave = 0, air = 0, boil = 0, under = 0 }
	if not doll or Show.hold then
		return h
	end
	local e, s = moment(t), t - TURN
	h.line = if t > FLY and t < PLOP then 1 - 0.6 * clamp01((t - FLY) / (PLOP - FLY)) else 0
	if t >= TURN and t < ON then
		h.quiet = not Pulls.tight(s)
		h.scrape = if Pulls.scrapes(s) then 1 else 0
		h.board = if t > SLAM then 0.8 else 0
	elseif e and reeling(t) and t < FAIL then
		h.line = if e.mood ~= "turn" and not e.reel then 0.7 else 0
	end
	if TURN < NEVER then
		h.wave = if t < LIP then waveSize(t) else mix(1, 0.3, ease(0.3, Lip.down, t - LIP)) -- it breaks on without the player
	end
	if t >= LIP then
		local x = t - LIP
		h.air = if x < Lip.down then (if x > Lip.hush and x < Lip.open then 0.25 else 0.8) else 0
		h.boil = if Lip.asks and x > Lip.hush - 0.3 and x < Lip.open then 1 else 0
	elseif t > ON and e and t < ENDED then
		h.board = if e.air then 0 else 1
		h.air = if e.air then 1 else 0.15
	elseif spilling() then
		local x = t - FAIL
		h.under = ease(0.5, Spill.under, x) * (1 - ease(Spill.rise - 0.1, Spill.rise + 0.1, x))
		h.boil = h.under
		h.wave = 1 - 0.85 * ease(Spill.under, Spill.rise, x) -- it has gone by
	elseif t >= ENDED and TURN < NEVER then
		h.board = 1 - dying(t)
	elseif t > LEAP + FREEZE[1] and t < LEAP + FREEZE[2] then
		h.boil = if C.still > 0 then 1 else 0
	end
	return h
end

-- One frame. pressed: the reel button went down just now.
function Show.step(dt: number, steer: number, reel: boolean, pressed: boolean)
	if not doll then
		return
	end
	dt = min(dt, 0.1)
	clock += dt
	if not Show.hold then
		local before = t
		t += dt * rate()
		-- wait for the server where its answer is needed
		if not LANDED and t > FLY - 0.02 and FLY < NEVER then
			t = FLY - 0.02
		end
		if HOOK < NEVER and not run then
			t = min(t, HOOK + 0.55)
		end
		if LEAP < NEVER and not caughtItem then
			t = min(t, LEAP - 0.01)
		end
		if lipOn and not caughtItem then -- it stays in its ball of water until the server has answered
			t = min(t, LIP + Lip.open - 0.03)
		end
		local name = scene()
		if nowIn and name ~= nowIn and not Show.seen[nowIn] then
			Show.seen[nowIn] = true
			Show.onSeen(nowIn)
		end
		nowIn = name
		cues()
		if t > TURN and t < ON then
			Pulls.steer(t - TURN, steer, t - before)
			Surfing.swung = Pulls.side()
		end
		if t > ON or reeling(t) then
			advance(steer, reel)
			if DONE < NEVER and FAIL == NEVER and #HEAVES < #C.open then
				if (pressed and t > askAt()) or t > askAt() + 2.2 then
					heave()
				end
			end
		end
		dt = t - before
	else
		dt = 0
	end
	local name = scene()
	RideHud.skip(name ~= nil and Show.seen[name] == true)
	local R, leapP = draw(dt)
	words(R, leapP)
	if t >= CARD and not cardShown then
		cardShown = true
		Show.onCard()
	elseif t > FAIL + (if spilling() then Spill.finish else 2.6) and not lostShown then
		lostShown = true
		Show.onLost()
	end
end

-- Puts everything away; the caller gives the camera and the character back.
function Show.stop()
	local d = doll
	if not d then
		return
	end
	doll = nil
	d:destroy()
	Sea.busy = false
	if fish then
		fish:destroy()
		fish = nil
	end
	Surfing.clear()
	Boil.hide()
	Lip.clear()
	Spill.clear()
	Pulls.clear()
	Stage.begin(Vector3.zero)
	Props.clear()
	Stage.finish()
	run = nil
	t = 0
end

return Show
