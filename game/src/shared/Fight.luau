--!strict
--!native
-- The fight for a fish, in two parts (Kiel's idea, 2026-12-28): first "reel", from the island, a tug-of-war
-- to the left and right (Brain/Design/One whole catch.md); then "drag", out on the water, only steering, with three hearts. Plain numbers and no Roblox services, so
-- the client plays it, the server plays the same presses again to check the result (Fight.replay), and
-- tools/studio-tests/fight_test.luau can play it hundreds of times. Rules: Brain/Design/Ride and catch.md.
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
export type Part = "reel" | "drag"
-- While it is reeled in: it swings round, runs to one side, or thrashes on the spot.
export type Mood = "turn" | "run" | "thrash"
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
	T: number, -- reeling: how worn the line is, 1 breaks it. Dragging: only how bent the rod looks
	hot: number, -- 0 while the line is fine, up to 1 where it breaks
	high: number, -- from here on the line creaks
	left: number,
	reel: boolean, -- the line is coming in
	mood: Mood, -- these six are for reeling only
	moodAge: number, -- seconds
	side: number, -- where it runs: -1 left, 1 right. Hold the other side
	dist: number, -- studs from the dock
	pull: number, -- 0 to 1: how much the rod is winning
	wrong: boolean, -- what the player does is wearing the line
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
	warn = 0.70, -- a dash shows this long before it starts, and lasts this long
	run = 1.25,
	start = 315, -- where the ride starts
	jump = { 70, 78 }, -- a jump goes further at speed
	high = { 11, 14 },
	rush = 0.22, -- how much faster the fish runs by the time it is worn out
	smash = { slow = 0.8, coins = 3 }, -- breaking crates
	bump = { slow = 0.5, safe = 1.1 }, -- hitting something
	hearts = 3, -- of a drag; every hit takes one, and some of the coins picked up
	drop = 4,
}
Fight.RULES = F

-- Reeling. Hold the side away from the fish's run and the rod drags it in; let go while it thrashes.
-- Pairs of numbers: at the start of the fight, and with the fish at the dock.
local D = {
	from = 56, -- studs from the dock: where the fight starts, where it is won, where the fish is gone
	near = 19,
	away = 84,
	turn = 0.5, -- seconds
	run = { 1.7, 1.15 },
	thrash = { 1.0, 0.8 },
	grip = 0.22, -- until the rod bites
	haul = 12, -- studs a second won, and lost
	slip = 4,
	drag = 5,
	same = 0.44, -- shares of the line a second: pulling with the run, pulling in a thrash, and healing
	tear = 0.6,
	heal = 0.06,
	grace = 0.3, -- a change of mood can be answered this late without harm
	wide = 25, -- how far to the side it runs
	creak = 0.45,
}
Fight.DUEL = D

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
	every: { number },
	gap: { number },
	pair: number,
	drift: number,
	kinds: { Kind },
	haul: number, -- how fast it comes in: a common fish makes a short fight
	drag: number, -- how hard a dash pulls the board to its side
	far: number, -- how far it drags the player
}

local LEVELS: { [Level]: LevelInfo } = {
	easy = {
		speed = 44,
		haul = 1.45,
		drag = 4,
		far = 80,
		every = { 3.2, 4.4 },
		gap = { 60, 50 },
		pair = 0,
		drift = 0,
		kinds = { "rock", "crates", "barrel" } :: { Kind },
	},
	medium = {
		speed = 55,
		haul = 1.2,
		drag = 12,
		far = 367,
		every = { 3.0, 4.2 },
		gap = { 48, 36 },
		pair = 0.6,
		drift = 1,
		kinds = { "rock", "crates", "barrel", "rope", "boat", "shark", "whirl" } :: { Kind },
	},
	hard = {
		speed = 66,
		haul = 1,
		drag = 24,
		far = 747,
		every = { 2.4, 3.4 },
		gap = { 40, 26 },
		pair = 0.8,
		drift = 1.35,
		kinds = { "rock", "barrel", "rope", "boat", "shark", "whirl", "tentacle", "crates" } :: { Kind },
	},
}
Fight.LEVELS = LEVELS

-- Where the things on the water end: some way behind the end of the drag, so it does not look empty there.
function Fight.finish(L: LevelInfo): number
	return F.start + L.far + 160
end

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
		coin(326 + i * 5, sin((326 + i * 5) * 0.013) * 6, 2.4, i)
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
	local finish = Fight.finish(L)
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
		-- nor where the drag ends: the board glides on there, and the pulls are filmed from close by
		local over = F.start + L.far
		return (r > 700 and r < 790) or (r > over - 4 and r < over + 115)
	end
	local r = 372
	while r < finish do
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
		r += (wide + (tight - wide) * (r - 372) / (finish - 372)) * (0.85 + 0.3 * any())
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
	hard: number, -- 0 to 1: this fish's temper. Any fish can have any, whatever its rarity
	mood: Mood,
	moodAt: number, -- when it began, and when it ends
	moodTo: number,
	moods: number, -- runs so far
	side: number,
	dist: number,
	grip: number,
	pull: number,
	hearts: number,
	rnd: () -> number,
	steps: number,
	t: number, -- starts again at 0 when the drag begins
	over: string?, -- "tired" (caught), "snap" (the line), "away" (too far out), "hearts" (none left)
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
	f: Flight?,
	up: number?,
	dash: Dash?,
	next: number,
	chain: number,
}
export type Fight = typeof(setmetatable({} :: Fields, Fight))

-- tire: how much faster the fish tires (a pass and a spirit give this). keep: remember every step.
function Fight.new(level: Level, seed: number, tire: number, keep: boolean): Fight
	local L = LEVELS[level]
	local ramps, coins, blocks = course(L, seed)
	local rnd = Fight.luck(seed)
	return setmetatable(
		{
			L = L,
			part = "reel",
			hard = Fight.luck(seed * 13 + 7)(),
			mood = "turn",
			moodAt = 0,
			moodTo = 0.9, -- a moment to see where it goes
			moods = 0,
			side = if rnd() < 0.5 then -1 else 1,
			dist = D.from,
			grip = 0,
			pull = 0,
			hearts = F.hearts,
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
			v = 28,
			x = 0,
			vx = 0,
			lean = 0,
			y = 0.15,
			fx = 0,
			fvx = 0,
			ahead = 28,
			T = 0,
			left = 1,
			f = nil,
			up = nil,
			dash = nil,
			next = 0, -- set when the drag begins
			chain = 0,
		} :: Fields,
		Fight
	)
end

local function say(self: Fight, name: string, p: any)
	if self.keep then
		table.insert(self.events, { t = self.t, name = name, p = p })
	end
end

local function record(self: Fight, steer: number, reel: boolean, wrong: boolean)
	if not self.keep then
		return
	end
	if self.over then
		say(self, self.over, nil)
	end
	local now, dash, t = self.f, self.dash, self.t
	local reeling = self.part == "reel"
	local run = if reeling then self.mood == "run" else dash ~= nil and t >= dash.at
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
		hot = if reeling then clamp((self.T - D.creak) / (1 - D.creak), 0, 1) else 0,
		high = if reeling then D.creak else 1,
		left = self.left,
		reel = reel,
		mood = self.mood,
		moodAge = t - self.moodAt,
		side = self.side,
		dist = self.dist,
		pull = self.pull,
		wrong = wrong,
		steer = steer,
		combo = self.combo,
		bump = if t < self.safe then F.bump.safe - (self.safe - t) else nil,
		f = if now then table.clone(now) else nil,
		dashDir = if reeling
			then (if self.mood == "thrash" then 0 else self.side)
			elseif dash then dash.dir
			else 0,
		dashRun = run,
		dashAge = if reeling
			then t - self.moodAt
			elseif dash then t - (if run then dash.at else dash.at - F.warn)
			else 0,
	})
end

local function between(p: { number }, u: number): number
	return p[1] + (p[2] - p[1]) * u
end

local function setMood(self: Fight, mood: Mood, long: number)
	self.mood, self.moodAt, self.moodTo = mood, self.t, self.t + long
	say(self, if mood == "run" then "dash" elseif mood == "turn" then "warn" else mood, self.side)
end

-- Reeling it in from the island: a tug-of-war to the left and right.
local function stepReel(self: Fight, steer: number)
	local dt, t, hard = Fight.STEP, self.t, self.hard
	local u = clamp((D.from - self.dist) / (D.from - D.near), 0, 1)
	if t > self.moodTo then
		local quick = 1.12 - 0.24 * hard
		if self.mood == "turn" then
			setMood(self, "run", between(D.run, u) * quick * (0.85 + 0.3 * self.rnd()))
		else
			if self.mood == "run" then
				self.moods += 1
			end
			if self.mood == "run" and self.moods % 3 == 2 then
				setMood(self, "thrash", between(D.thrash, u))
			else
				-- mostly to the other side; a wild one fools you more often
				if self.rnd() > 0.08 + 0.2 * hard then
					self.side = -self.side
				end
				setMood(self, "turn", D.turn * quick)
			end
		end
	end
	local mood, side = self.mood, self.side
	local hand = if abs(steer) < 0.3 then 0 else sign(steer)
	local right = mood == "run" and hand == -side
	local late = t - self.moodAt > D.grace
	local wrong = late and ((mood == "thrash" and hand ~= 0) or (mood == "run" and hand == side))

	self.grip = if right then min(1, self.grip + dt / D.grip) else max(0, self.grip - dt * 5)
	self.pull += ((if right then self.grip else 0) - self.pull) * min(1, dt * 12)
	if right then
		self.dist -= D.haul * self.L.haul * self.tire * self.grip * (1 - 0.2 * hard) * dt
	elseif mood == "run" then
		self.dist += D.slip * dt
	elseif mood == "thrash" then
		self.dist += D.drag * dt
	end
	self.T = if wrong
		then self.T + (if mood == "thrash" then D.tear else D.same) * (0.8 + 0.5 * hard) * dt
		else max(0, self.T - D.heal * dt)

	local want = if mood == "run"
		then side * D.wide * (if right then 0.62 else 1)
		elseif mood == "thrash" then self.fx
		else self.fx * 0.7
	self.fvx += ((want - self.fx) * 3.2 - self.fvx) * min(1, dt * 5)
	self.fx += self.fvx * dt
	self.left = clamp((self.dist - D.near) / (D.from - D.near), 0, 1)
	if self.T >= 1 then
		self.over = "snap"
	elseif self.dist > D.away then
		self.over = "away"
	end
	record(self, steer, self.pull > 0.1, wrong)
	if self.dist <= D.near and not self.over then -- it is at the island: now it drags the player out
		say(self, "drag", nil)
		self.part = "drag"
		self.t, self.left, self.next, self.T = 0, 1, 1.2 + self.rnd(), 0.5
		self.fx, self.fvx = 0, 0
		self.mood, self.moodAt, self.pull = "turn", 0, 0
	end
end

-- One 120th of a second. steer: -1 left to 1 right. The second press (reel) is not used any more.
function Fight.step(self: Fight, steer: number, _reel: boolean)
	if self.over then
		return
	end
	local dt = Fight.STEP
	local L = self.L
	self.steps += 1
	self.t += dt
	if self.part == "reel" then
		stepReel(self, steer)
		return
	end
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

	-- the rider: steering, plus the pull of the fish
	self.lean += (steer - self.lean) * min(1, dt * 7)
	local tow = if run
		then clamp(self.fx - self.x, -1, 1) * L.drag
		else clamp((self.fx - self.x) * 0.45, -6, 6)
	self.vx += (steer * 25 * (L.speed / 46) ^ 0.6 + tow - self.vx) * min(
		1,
		dt * (if air then 1.2 else 6)
	)
	local wide = room(self.r)
	self.x = clamp(self.x + self.vx * dt, -wide, wide)
	self.v += (L.speed * (1 + F.rush * (1 - self.left)) + (if run then 17 else 0) + (if air
		then 6
		else 0) - self.v) * min(1, dt * 2.2)
	local from = self.r
	self.r += self.v * dt
	self.ahead += ((if run then 32 else 28) - self.ahead) * min(1, dt * 2)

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
		for _, q in self.ramps do -- along the side of a ramp, never through it
			local d = self.x - q.x
			if self.r > q.base and self.r < q.top and abs(d) < q.half + 1.5 then
				local s = if d < 0 then -1 else 1
				self.x += (q.x + s * (q.half + 1.5) - self.x) * min(1, dt * 9)
				self.vx = if self.vx * s < 0 then 0 else self.vx
			end
		end
	end

	-- what stands in the way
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
			self.v *= F.smash.slow
			self.got += F.smash.coins
			say(self, "smash", o.kind)
			continue
		end
		self.v *= F.bump.slow
		self.vx = (if d < 0 then -1 else 1) * 16
		self.hearts -= 1
		self.got = max(0, self.got - F.drop)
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

	-- no line to watch: it is worn out when it has dragged the player far enough
	self.T += ((if run then 0.8 else 0.5) - self.T) * min(1, dt * 5) -- only for the look of the rod
	self.left = clamp(1 - (self.r - F.start) / L.far, 0, 1)
	if self.hearts <= 0 then
		self.over = "hearts"
	elseif self.left <= 0 and not self.f and not self.up then
		self.over = "tired"
	end
	record(self, steer, false, false)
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
function Fight.replay(level: Level, seed: number, tire: number, b: buffer): Fight?
	local n = buffer.len(b) // 3
	if n < 1 or n * 3 ~= buffer.len(b) or n > MAX_STEPS or buffer.readu16(b, 0) ~= 0 then
		return nil
	end
	local fight = Fight.new(level, seed, tire, false)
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
