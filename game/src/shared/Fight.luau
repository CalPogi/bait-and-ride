--!strict
--!native
-- The fight on the ride: steer, reel, and keep the line in the gold. Plain numbers and no Roblox services,
-- so the client plays it, the server plays the same presses again to check the result (Fight.replay), and
-- tools/studio-tests/fight_test.luau can ride it hundreds of times. Rules: Brain/Design/Ride and catch.md.
-- The two-part catch (Kiel's idea, 2026-12-28, a test behind a switch) is the last argument of Fight.new:
-- first "reel", from the island, only the line; then "drag", out on the water, only steering, with hearts.
-- It is stepped 120 times a second. r: how far out from the middle of the map; x: to the right of the lane.

export type Level = "easy" | "medium" | "hard"
export type Kind =
	"rock"
	| "crates"
	| "barrel"
	| "rope"
	| "boat"
	| "crystal"
	| "shark"
	| "whirl"
	| "ice"
	| "tentacle"

type KindInfo = {
	half: number, -- how wide it is to each side
	clear: number?, -- how far a careful player stays from its middle
	drift: number?, -- how far and how fast it moves from side to side
	pace: number?,
	soft: boolean?, -- breaks when hit
}

export type Ramp = {
	r: number,
	x: number,
	s: number,
	base: number,
	top: number,
	h: number,
	half: number,
}
export type Coin = { r: number, x: number, y: number, i: number, hit: number? }
export type Block = {
	kind: Kind,
	r: number,
	x: number,
	half: number,
	clear: number,
	drift: number,
	pace: number,
	ph: number,
	hit: number?, -- when, and where across the lane, the board ran into it
	at: number,
	woke: number?, -- a tentacle: when its bubbles started
}
export type Jump = {
	i: number,
	t: number,
	x: number,
	combo: number,
	down: number?,
	downR: number,
	downX: number,
}
export type Flight = { i: number, n: number, len: number, high: number, u: number }
export type Dash = { dir: number, at: number, to: number, said: boolean }
export type Event = { t: number, name: string, p: any }
export type Part = "ride" | "reel" | "drag" -- "ride": steering and reeling at once, the first version
-- One kept moment, for drawing.
export type Moment = {
	part: Part,
	hearts: number,
	r: number,
	v: number,
	x: number,
	vx: number,
	lean: number,
	y: number,
	fx: number,
	fvx: number,
	ahead: number,
	T: number,
	hot: number, -- how close the line is to breaking: 1 breaks it
	jerk: number, -- seconds since a hit jerked the line
	low: number, -- the gold zone on the bar
	high: number,
	left: number,
	reel: boolean,
	steer: number,
	combo: number,
	bump: number?, -- seconds since the board hit something
	f: Flight?,
	dashDir: number, -- 0 when the fish is not dashing
	dashRun: boolean,
	dashAge: number,
}

local Fight = {}
Fight.__index = Fight

Fight.STEP = 1 / 120

local F = {
	gold = { 0.62, 0.86 }, -- tension that tires the fish fastest
	red = 0.90, -- where the line starts to give
	air = 1.5, -- reeling during a jump tires it this much faster
	reel = 0.38, -- how fast tension rises while reeling and falls when you let go, per second
	rest = 0.55,
	warn = 0.70, -- a dash shows this long before it starts, and lasts this long
	run = 1.25,
	start = 262, -- where the ride starts
	jump = { 70, 78 }, -- a jump goes further at speed
	high = { 11, 14 },
	rampHit = 0.09, -- strength a jump takes off the fish
	rush = 0.22, -- how much faster the fish runs by the time it is worn out
	smash = { line = 0.10, slow = 0.8, coins = 3 }, -- breaking crates
	bump = { line = 0.20, slow = 0.5, heal = 0.04, safe = 1.1 }, -- hitting something
	hearts = 3, -- of a drag; every hit takes one, and some of the coins picked up
	drop = 4,
	loose = 4, -- seconds a slack line holds the fish while reeling it in
	drift = 0.03, -- how fast a dash takes it away from the island again
}
Fight.RULES = F

local KINDS: { [Kind]: KindInfo } = {
	rock = { half = 4.3 },
	crates = { half = 2.9, soft = true },
	barrel = { half = 2.7, drift = 5, pace = 1.5 },
	rope = { half = 8 }, -- a string of floats across one side: go round the open end
	boat = { half = 4.4, drift = 9, pace = 0.8 },
	crystal = { half = 3.5 }, -- in Rare and Epic water
	shark = { half = 2.3, drift = 15, pace = 1.15 }, -- a fin that patrols the whole lane
	whirl = { half = 2.4, clear = 7.5 }, -- drags the board in; only the middle hurts
	ice = { half = 4.4, drift = 3, pace = 0.5 }, -- in Legendary water
	tentacle = { half = 2.6 }, -- bubbles first, then it bursts up
}
Fight.KINDS = KINDS
local ROPE_OFF, WHIRL_PULL, WHIRL_REACH, WAKES = 7, 34, 13, 2.4

type LevelInfo = {
	speed: number,
	finish: number, -- deep water: the fish gets away here
	tire: number,
	pull: number,
	quick: number,
	snap: number, -- seconds at full tension before the line breaks
	every: { number },
	move: { wide: number, from: number, to: number, wait: { number }, pace: number }?,
	gap: { number },
	pair: number,
	drift: number,
	kinds: { Kind },
	-- the two-part catch only
	near: number?, -- how much closer a second in the gold brings it: 1 is all the way
	tug: number?, -- how hard a dash pulls on the line
	drag: number?, -- how hard a dash pulls the board to its side
	far: number?, -- how far it drags the player
}

local LEVELS: { [Level]: LevelInfo } = {
	easy = {
		speed = 44,
		finish = 860,
		tire = 0.23,
		pull = 0.42,
		quick = 1,
		snap = 0.4,
		every = { 3.2, 4.4 },
		move = nil,
		gap = { 96, 70 },
		pair = 0,
		drift = 0,
		kinds = { "rock", "crates", "barrel" } :: { Kind },
	},
	medium = {
		speed = 55,
		finish = 1300,
		tire = 0.110,
		pull = 0.85,
		quick = 1.15,
		snap = 0.5,
		every = { 3.0, 4.2 },
		move = { wide = 0.23, from = 0.46, to = 0.76, wait = { 2.3, 3.4 }, pace = 0.18 },
		gap = { 78, 46 },
		pair = 0.6,
		drift = 1,
		kinds = { "rock", "crates", "barrel", "rope", "boat", "shark", "whirl" } :: { Kind },
	},
	hard = {
		speed = 66,
		finish = 1700,
		tire = 0.058,
		-- easier since 2026-12-28 (Kiel: too hard): it was pull 1.18, snap 0.4 and a faster gold zone, and
		-- made-up beginners lost half their fish to a snapped line
		pull = 1.05,
		quick = 1.35,
		snap = 0.7,
		every = { 2.4, 3.4 },
		move = { wide = 0.20, from = 0.40, to = 0.77, wait = { 1.5, 2.4 }, pace = 0.26 },
		gap = { 66, 34 },
		pair = 0.8,
		drift = 1.35,
		kinds = { "rock", "barrel", "rope", "boat", "shark", "whirl", "tentacle", "crates" } :: { Kind },
	},
}
Fight.LEVELS = LEVELS

local function with(level: Level, changes: { [string]: any }): LevelInfo
	local L: any = table.clone(LEVELS[level])
	for key, value in changes do
		L[key] = value
	end
	return L
end
-- The same water and gold zone, but only one thing to do at a time.
local TWO: { [Level]: LevelInfo } = {
	easy = with("easy", { near = 0.5, tug = 0.2, drag = 4, far = 130, gap = { 60, 50 } }),
	medium = with(
		"medium",
		{ near = 0.24, tug = 0.55, snap = 0.25, drag = 12, far = 420, gap = { 48, 36 } }
	),
	hard = with(
		"hard",
		{ near = 0.18, tug = 0.58, snap = 0.25, drag = 24, far = 800, gap = { 40, 26 } }
	),
}
for _, L in TWO do
	L.finish = F.start + (L.far :: number) + 160
end
Fight.TWO = TWO

-- How a fish fights while it is reeled in: long runs, quick jerks, or calm and then all at once.
export type Style = "long" | "jerks" | "sly"
local STYLES: { [Style]: { warn: number, run: number, tug: number, every: number } } = {
	long = { warn = 0.7, run = 1.7, tug = 0.9, every = 1.1 },
	jerks = { warn = 0.45, run = 0.5, tug = 1.25, every = 0.5 },
	sly = { warn = 0.35, run = 1.1, tug = 1.1, every = 1 },
}
local STYLE_IDS: { Style } = { "long", "jerks", "sly" }

-- The level of a rarity, by its order (1 = Common).
function Fight.levelFor(order: number): Level
	return if order <= 2 then "easy" elseif order <= 4 then "medium" else "hard"
end

local clamp, abs, sin, sign, floor, min, max =
	math.clamp, math.abs, math.sin, math.sign, math.floor, math.min, math.max

-- 32-bit multiply that keeps the low bits, so the numbers match the mockup's.
local function imul(a: number, b: number): number
	local ah, al = bit32.rshift(a, 16), bit32.band(a, 0xffff)
	local bh, bl = bit32.rshift(b, 16), bit32.band(b, 0xffff)
	return bit32.band(al * bl + bit32.lshift(bit32.band(ah * bl + al * bh, 0xffff), 16), 0xffffffff)
end

-- The same row of numbers for the same seed, on every computer.
function Fight.luck(seed: number): () -> number
	local s = seed % 4294967296
	return function()
		s = (s + 0x6D2B79F5) % 4294967296
		local t = imul(bit32.bxor(s, bit32.rshift(s, 15)), bit32.bor(1, s))
		t = bit32.bxor(
			(t + imul(bit32.bxor(t, bit32.rshift(t, 7)), bit32.bor(61, t))) % 4294967296,
			t
		)
		return bit32.bxor(t, bit32.rshift(t, 14)) / 4294967296
	end
end

-- How far to the side there is room: the giant bones stand at 745.
local function room(r: number): number
	return 20 - 9 * clamp((r - 670) / 50, 0, 1) * clamp((800 - r) / 30, 0, 1)
end

-- Ramps on the way out: distance, side and size.
local RAMP_AT = {
	{ 435, 8, 1.15 },
	{ 600, -8, 1.3 },
	{ 860, 9, 1.3 },
	{ 1000, -7, 1.3 },
	{ 1180, 8, 1.3 },
	{ 1360, -8, 1.3 },
	{ 1540, 7, 1.3 },
}

-- What stands on the water, closer together further out. Every kind comes by once before any comes again.
local function course(L: LevelInfo, seed: number): ({ Ramp }, { Coin }, { Block })
	local any = Fight.luck(seed * 31 + 17)
	local far = L.speed / 46
	local ramps: { Ramp }, coins: { Coin }, blocks: { Block } = {}, {}, {}
	for _, q in RAMP_AT do
		local r, x, s = q[1], q[2], q[3]
		table.insert(ramps, {
			r = r,
			x = x,
			s = s,
			base = r - 10 * s,
			top = r + 10 * s,
			h = 6.9 * s,
			half = 6 * s,
		})
	end
	local function coin(r: number, x: number, y: number, i: number)
		table.insert(coins, { r = r, x = x, y = y, i = i, hit = nil })
	end
	for i = 0, 6 do
		coin(292 + i * 7, sin((292 + i * 7) * 0.013) * 6, 2.4, i)
	end
	for n, q in ramps do
		for i = 0, 5 do
			coin(q.base - 58 + i * 8, q.x * clamp((i + 1) / 5, 0, 1), 2.4, i)
		end
		local k = (n - 1) % 2 + 1
		for i = 1, 7 do
			local u = i / 8
			coin(
				q.top + F.jump[k] * far * u,
				q.x,
				q.h * (1 - u) + 4 * F.high[k] * u * (1 - u) + 2.6,
				i
			)
		end
	end

	local wide, tight = L.gap[1], L.gap[2]
	local side = if any() < 0.5 then 1 else -1
	local bag: { Kind } = {}
	local function nextKind(): Kind
		if #bag == 0 then
			bag = table.clone(L.kinds)
			for i = #bag, 2, -1 do
				local j = floor(any() * i) + 1
				bag[i], bag[j] = bag[j], bag[i]
			end
		end
		return table.remove(bag) :: Kind
	end
	local function add(kind: Kind, r: number, x: number)
		if kind == "rock" then
			kind = if r > 880 then "ice" elseif r > 520 then "crystal" else "rock"
		end
		local K = KINDS[kind]
		table.insert(blocks, {
			kind = kind,
			r = r,
			x = x,
			half = K.half,
			clear = K.clear or K.half,
			drift = (K.drift or 0) * L.drift,
			pace = K.pace or 0,
			ph = any() * 6,
			hit = nil,
			at = 0,
			woke = nil,
		})
	end
	-- never where a ramp starts, where a jump comes down, or between the giant bones
	local function closed(r: number): boolean
		for _, q in ramps do
			if
				(r > q.base - 34 and r < q.top + 8)
				or (r > q.top + 58 * far and r < q.top + 78 * far + 34)
			then
				return true
			end
		end
		return r > 700 and r < 790
	end
	local r = 345
	while r < L.finish do
		if closed(r) then
			r += 4
			continue
		end
		side = -side
		local x = side * (1 + 8 * any())
		local kind = nextKind()
		if kind == "rock" and any() < L.pair then -- a gap to aim for
			add("rock", r, x - 11)
			add("rock", r + 4, x + 11)
		else
			add(
				kind,
				r,
				if kind == "rope" then side * ROPE_OFF elseif kind == "shark" then 0 else x
			)
		end
		r += (wide + (tight - wide) * (r - 345) / (L.finish - 345)) * (0.85 + 0.3 * any())
	end
	return ramps, coins, blocks
end

-- Where a block is across the lane at the moment t.
function Fight.blockX(o: Block, t: number): number
	return o.x + (if o.drift ~= 0 then o.drift * sin(t * o.pace + o.ph) else 0)
end
local blockX = Fight.blockX

type Fields = {
	L: LevelInfo,
	ramps: { Ramp },
	coins: { Coin },
	blocks: { Block },
	events: { Event },
	jumps: { Jump },
	log: { Moment },
	keep: boolean,
	tire: number,
	part: Part,
	style: Style,
	hearts: number,
	loose: number, -- how long the line has been slack
	rnd: () -> number,
	steps: number,
	t: number, -- starts again at 0 when the drag begins
	over: string?, -- "tired" (caught), "snap", "away", "slack" or "hearts"
	got: number, -- coins picked up
	combo: number,
	safe: number,
	r: number,
	v: number,
	x: number,
	vx: number,
	lean: number,
	y: number,
	fx: number,
	fvx: number,
	ahead: number,
	T: number,
	left: number,
	hot: number,
	f: Flight?,
	up: number?,
	dash: Dash?,
	next: number,
	chain: number,
	mid: number,
	goal: number,
	slide: number,
	shift: number,
	jerk: number, -- when the last hit jerked the line
}
export type Fight = typeof(setmetatable({} :: Fields, Fight))

-- tire: how much faster the fish tires (a pass and a spirit give this). keep: remember every step.
-- two: the two-part catch.
function Fight.new(level: Level, seed: number, tire: number, keep: boolean, two: boolean?): Fight
	local L = if two then TWO[level] else LEVELS[level]
	local ramps, coins, blocks = course(L, seed)
	local rnd = Fight.luck(seed)
	-- its own row of numbers, so the first version's rides stay as they were
	local style: Style = if two and level ~= "easy"
		then STYLE_IDS[floor(Fight.luck(seed * 13 + 7)() * #STYLE_IDS) + 1]
		else "long"
	return setmetatable(
		{
			L = L,
			part = if two then "reel" else "ride",
			style = style,
			hearts = F.hearts,
			loose = 0,
			ramps = ramps,
			coins = coins,
			blocks = blocks,
			events = {},
			jumps = {},
			log = {},
			keep = keep,
			tire = tire,
			rnd = rnd,
			steps = 0,
			t = 0,
			over = nil,
			got = 0,
			combo = 0,
			safe = 0,
			r = F.start,
			v = 24,
			x = 0,
			vx = 0,
			lean = 0,
			y = 0.15,
			fx = 0,
			fvx = 0,
			ahead = 28,
			T = 0.3,
			left = 1,
			hot = 0,
			f = nil,
			up = nil,
			dash = nil,
			next = 1.6 + rnd(),
			chain = 0,
			mid = 0.74,
			goal = 0.74,
			slide = 0,
			shift = 1.6,
			jerk = -9,
		} :: Fields,
		Fight
	)
end

local function say(self: Fight, name: string, p: any)
	if self.keep then
		table.insert(self.events, { t = self.t, name = name, p = p })
	end
end

local function slideGold(self: Fight, dt: number): (number, number)
	-- the gold zone slides to a new place now and then
	local M, t = self.L.move, self.t
	local half = if M then M.wide / 2 else 0.12
	if M then
		if t > self.shift then
			repeat
				self.goal = M.from + (M.to - M.from) * self.rnd()
			until abs(self.goal - self.mid) >= 0.12
			self.shift = t + M.wait[1] + (M.wait[2] - M.wait[1]) * self.rnd()
		end
		self.slide += (clamp((self.goal - self.mid) * 5, -M.pace, M.pace) - self.slide) * min(
			1,
			dt * 6
		)
		self.mid += self.slide * dt
	end
	return self.mid - half, self.mid + half
end

local function stretch(self: Fight, going: number, jolt: number, dt: number)
	self.T = clamp(self.T + going * dt + jolt, 0, 1)
	if jolt > 0 then
		self.jerk = self.t
	end
	self.hot = if self.T >= 0.999 then self.hot + dt else 0
end

local function record(self: Fight, steer: number, reel: boolean, a: number, b: number)
	if not self.keep then
		return
	end
	if self.over then
		say(self, self.over, nil)
	end
	local now, dash, t = self.f, self.dash, self.t
	local style = STYLES[self.style]
	local warn = if self.part == "reel" then style.warn else F.warn
	local run = dash ~= nil and t >= dash.at
	table.insert(self.log, {
		part = self.part,
		hearts = self.hearts,
		r = self.r,
		v = self.v,
		x = self.x,
		vx = self.vx,
		lean = self.lean,
		y = self.y,
		fx = self.fx,
		fvx = self.fvx,
		ahead = self.ahead,
		T = self.T,
		hot = min(1, self.hot / self.L.snap),
		jerk = t - self.jerk,
		low = a,
		high = b,
		left = self.left,
		reel = reel,
		steer = steer,
		combo = self.combo,
		bump = if t < self.safe then F.bump.safe - (self.safe - t) else nil,
		f = if now then table.clone(now) else nil,
		dashDir = if dash then dash.dir else 0,
		dashRun = run,
		dashAge = if dash then t - (if run then dash.at else dash.at - warn) else 0,
	})
end

-- Reeling it in from the island. Only the line counts: closest in the gold, and a dash is waited out.
local function stepReel(self: Fight, reel: boolean)
	local dt, L, S, t = Fight.STEP, self.L, STYLES[self.style], self.t
	if not self.dash and t > self.next then
		local dir = if abs(self.fx) > 7 then -sign(self.fx) elseif self.rnd() < 0.5 then -1 else 1
		self.dash = { dir = dir, at = t + S.warn, to = t + S.warn + S.run, said = false }
		say(self, "warn", dir)
	end
	local dash = self.dash
	if dash and t > dash.to then
		self.next = t + (L.every[1] + (L.every[2] - L.every[1]) * self.rnd()) * S.every
		self.dash, dash = nil, nil
	end
	local run = dash ~= nil and t >= dash.at
	if dash and run and not dash.said then
		dash.said = true
		say(self, "dash", dash.dir)
	end
	local want = if dash and run then dash.dir * 17 else sin(t * 0.9) * 6
	self.fvx += (clamp((want - self.fx) * 2.4, -24, 24) - self.fvx) * min(1, dt * 5)
	self.fx = clamp(self.fx + self.fvx * dt, -19, 19)

	local a, b = slideGold(self, dt)
	-- letting go always slackens the line, even in the hardest dash
	local going = (if reel then F.reel else -F.rest) * L.quick
		+ (if run then (L.tug or 0) * S.tug else 0)
	stretch(self, going, 0, dt)
	local T, near = self.T, L.near or 1
	local pull = if T >= a and T <= b
		then near
		elseif T > b then near * 0.45
		elseif reel then near * 0.30
		else 0
	self.left = clamp(self.left - pull * self.tire * dt + (if run then F.drift * dt else 0), 0, 1)
	self.loose = if reel then 0 elseif T <= 0.02 then self.loose + dt else self.loose
	if self.hot > L.snap then
		self.over = "snap"
	elseif self.loose > F.loose then
		self.over = "slack"
	end
	record(self, 0, reel, a, b)
	if self.left <= 0 and not self.over then -- it is at the island: now it drags the player out
		say(self, "drag", nil)
		self.part = "drag"
		self.t, self.left, self.dash, self.next, self.T, self.hot, self.jerk =
			0, 1, nil, 1.2 + self.rnd(), 0.5, 0, -9
		self.fx, self.fvx = 0, 0
	end
end

-- One 120th of a second. steer: -1 left to 1 right.
function Fight.step(self: Fight, steer: number, reel: boolean)
	if self.over then
		return
	end
	local dt = Fight.STEP
	local L = self.L
	self.steps += 1
	self.t += dt
	if self.part == "reel" then
		stepReel(self, reel)
		return
	end
	local drag = self.part == "drag"
	reel = reel and not drag
	local t = self.t
	local air = self.f ~= nil

	-- the fish: it wanders, and now and then dashes to one side
	if not self.dash and t > self.next then
		local dir = if abs(self.fx) > 9 then -sign(self.fx) elseif self.rnd() < 0.5 then -1 else 1
		self.dash = { dir = dir, at = t + F.warn, to = t + F.warn + F.run, said = false }
		say(self, "warn", dir)
	end
	local dash = self.dash
	if dash and t > dash.to then
		local angry = self.left < 0.4
		self.chain = if angry and self.chain == 0 then 1 else 0
		self.next = t
			+ (
					if self.chain == 1
						then 0.25
						else L.every[1] + (L.every[2] - L.every[1]) * self.rnd()
				)
				* (if angry then 0.8 else 1)
		self.dash = nil
		dash = nil
	end
	local run = dash ~= nil and t >= dash.at
	if dash and run and not dash.said then
		dash.said = true
		say(self, "dash", dash.dir)
	end
	local want = if dash and run
		then clamp(self.fx + dash.dir * 12, -19, 19)
		else sin(self.r * 0.013) * 6
	local pull = if run then 30 else 9
	self.fvx += (clamp((want - self.fx) * 2.4, -pull, pull) - self.fvx) * min(1, dt * 5)
	local wideF = room(self.r + self.ahead)
	self.fx = clamp(self.fx + self.fvx * dt, -wideF, wideF)

	-- the rider: steering, plus a little pull from the line
	self.lean += (steer - self.lean) * min(1, dt * 7)
	local tow = clamp((self.fx - self.x) * 0.45, -6, 6)
	if drag and run then
		tow = clamp(self.fx - self.x, -1, 1) * (L.drag or 6)
	end
	self.vx += (steer * 25 * (L.speed / 46) ^ 0.6 + tow - self.vx) * min(
		1,
		dt * (if air then 1.2 else 6)
	)
	local wide = room(self.r)
	self.x = clamp(self.x + self.vx * dt, -wide, wide)
	self.v += (L.speed * (1 + F.rush * (1 - self.left)) + (if run then 17 else 0) - (if reel
		then 4
		else 0) + (if air then 6 else 0) - self.v) * min(1, dt * 2.2)
	local from = self.r
	self.r += self.v * dt
	self.ahead += ((if run then 32 elseif reel then 25 else 28) - self.ahead) * min(1, dt * 2)

	-- ramps
	for i, q in self.ramps do
		if from < q.base and self.r >= q.base and abs(self.x - q.x) < q.half then
			self.up = i
			say(self, "ramp", i)
		end
		if self.up == i and self.r >= q.top then
			self.up = nil
			local n = #self.jumps + 1
			local k = (n - 1) % 2 + 1
			self.f = { i = i, n = n, len = F.jump[k] * L.speed / 46, high = F.high[k], u = 0 }
			self.combo += 1
			table.insert(self.jumps, {
				i = i,
				t = t,
				x = self.x,
				combo = self.combo,
				down = nil,
				downR = 0,
				downX = 0,
			})
			if not drag then
				self.left = max(0, self.left - F.rampHit)
			end
			say(self, "jump", n)
		end
	end
	local f = self.f
	if self.up then
		local q = self.ramps[self.up]
		local w = q.half - 2
		self.x += (clamp(self.x, q.x - w, q.x + w) - self.x) * min(1, dt * 9)
		self.y = 0.15 + (self.r - q.base) / (q.top - q.base) * q.h
	elseif f then
		local q = self.ramps[f.i]
		f.u = (self.r - q.top) / f.len
		if f.u >= 1 then
			self.f = nil
			local j = self.jumps[f.n]
			j.down, j.downR, j.downX = t, self.r, self.x
			say(self, "land", f.n)
		else
			self.y = q.h * (1 - f.u) + 4 * f.high * f.u * (1 - f.u) + 0.15
		end
	else
		self.y = 0.14 + 0.10 * sin(t * 5.1) + 0.06 * sin(t * 8.3)
	end

	-- what stands in the way
	local jolt = 0
	for _, o in self.blocks do
		if o.r < from - WHIRL_REACH then
			continue
		end
		if o.r > self.r + 260 then
			break -- they are in order, further and further out
		end
		if o.kind == "tentacle" and not o.woke and o.r - self.r < self.v * WAKES then
			o.woke = t
		end
		if
			o.kind == "whirl"
			and not air
			and not self.up
			and abs(o.r - self.r) < WHIRL_REACH
			and abs(o.x - self.x) < WHIRL_REACH
		then
			self.vx += sign(o.x - self.x) * WHIRL_PULL * dt
			self.v -= 10 * dt
		end
	end
	for _, o in self.blocks do
		if o.hit or from >= o.r or self.r < o.r or self.y >= 3.6 or t <= self.safe or self.up then
			continue
		end
		local d = self.x - blockX(o, t)
		if abs(d) > o.half + 0.8 then
			continue
		end
		o.hit = t
		o.at = blockX(o, t)
		if KINDS[o.kind].soft then
			jolt = F.smash.line
			self.v *= F.smash.slow
			self.got += F.smash.coins
			say(self, "smash", o.kind)
			continue
		end
		jolt = F.bump.line
		self.v *= F.bump.slow
		self.vx = (if d < 0 then -1 else 1) * 16
		if drag then
			self.hearts -= 1
			self.got = max(0, self.got - F.drop)
		else
			self.left = min(1, self.left + F.bump.heal)
		end
		self.safe = t + F.bump.safe
		self.combo = 0
		say(self, "bump", o.kind)
	end
	for _, c in self.coins do
		if
			not c.hit
			and from < c.r
			and self.r >= c.r
			and abs(self.x - c.x) < 3.4
			and abs(self.y + 2.4 - c.y) < 4.5
		then
			c.hit = t
			self.got += 1
			say(self, "coin", nil)
		end
	end

	if drag then -- no line to watch: it is worn out when it has dragged the player far enough
		self.T += ((if run then 0.8 else 0.5) - self.T) * min(1, dt * 5) -- only for the look of the rod
		self.left = clamp(1 - (self.r - F.start) / (L.far or 1), 0, 1)
		if self.hearts <= 0 then
			self.over = "hearts"
		elseif self.left <= 0 and not self.f and not self.up then
			self.over = "tired"
		end
		record(self, steer, false, 0, 1)
		return
	end

	local a, b = slideGold(self, dt)

	-- the line: a dash pulls hardest when the fish is far off to one side. Only things the player can see may
	-- move it (reel, dash, a hit): it once also swayed by itself, and felt inaccurate (Kiel, 2026-12-28)
	local side = min(1, abs(self.fx - self.x) / 13)
	local tug = if run and not air then (0.22 + 0.78 * side) * L.pull else 0
	local going = (if reel then F.reel else -F.rest) * L.quick + tug
	stretch(self, going, jolt, dt)

	-- the fish tires
	local T = self.T
	local tire = if T >= a and T <= b
		then L.tire
		elseif T > b then L.tire * 0.45
		elseif reel then L.tire * 0.30
		elseif T < 0.2 then -0.022
		else 0
	if tire > 0 then
		tire *= self.tire * (if air then F.air else 1)
	end
	self.left = clamp(self.left - tire * dt, 0, 1)
	if self.hot > L.snap then
		self.over = "snap"
	elseif self.left <= 0 and not air and not self.f and not self.up then
		self.over = "tired"
	elseif self.r > L.finish then
		self.over = "away"
	end
	record(self, steer, reel, a, b)
end

-- ---- the presses of one ride, packed small: 3 bytes each time the player changes what they do ----
-- Steering is kept in quarters, so a thumbstick sends no more than keys do.
local MAX_STEPS = 120 * 60

function Fight.code(steer: number, reel: boolean): number
	return (math.round(clamp(steer, -1, 1) * 4) + 4) * 2 + (if reel then 1 else 0)
end
function Fight.decode(code: number): (number, boolean)
	return (floor(code / 2) - 4) / 4, code % 2 == 1
end

-- presses: { step, code, step, code, ... }; the first is step 0.
function Fight.pack(presses: { number }): buffer
	local n = #presses // 2
	local b = buffer.create(n * 3)
	for i = 0, n - 1 do
		buffer.writeu16(b, i * 3, presses[i * 2 + 1])
		buffer.writeu8(b, i * 3 + 2, presses[i * 2 + 2])
	end
	return b
end

-- Plays a packed ride again from the start. nil for something no ride could send.
function Fight.replay(level: Level, seed: number, tire: number, b: buffer, two: boolean?): Fight?
	local n = buffer.len(b) // 3
	if n < 1 or n * 3 ~= buffer.len(b) or n > MAX_STEPS or buffer.readu16(b, 0) ~= 0 then
		return nil
	end
	local fight = Fight.new(level, seed, tire, false, two)
	local at, steer, reel, due = 0, 0, false, 0
	for step = 0, MAX_STEPS do
		while at < n and due <= step do
			local code = buffer.readu8(b, at * 3 + 2)
			if code > 17 then
				return nil
			end
			steer, reel = Fight.decode(code)
			at += 1
			due = if at < n then buffer.readu16(b, at * 3) else 0
		end
		fight:step(steer, reel)
		if fight.over then
			break
		end
	end
	return fight
end

return Fight
