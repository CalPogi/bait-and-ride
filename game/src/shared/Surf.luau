--!strict
--!native
-- The ride on the big wave, the second part of a fight (Brain/Design/One whole catch.md). Plain numbers and
-- no Roblox services, stepped 120 times a second by shared/Fight, which owns it.
-- s: how high up the wall, 0 the foot, 1 the lip. Left climbs, right drops down. r: how far out.
-- No two rides are alike: every ride is put together from sections, in an order that hangs on the fish's luck
-- (Surf.plan; Kiel, 2027-01-01: "it's the same run every time"). The sections:
--   open     clear wall with a line of coins, time for a jump over the lip
--   tube     the lip comes over the rider; a clear stretch of wall slides up and down in there
--   foam     white water across the wall, one after the other, each with its own way past
--   squeeze  one long lane between white water above and below, that climbs or drops
--   pull     the fish runs up and down the wall again and again and drags the board along
-- White water, or too long outside the tube's clear stretch, knocks the rider over, which costs a heart.

export type Phase = "open" | "warn" | "tube"
export type Level = "easy" | "medium" | "hard"
type Info = {
	long: number,
	rush: number,
	tube: { number },
	wide: number,
	drift: number,
	gap: number,
	beat: number,
	rest: { number },
	foam: { number },
	mix: { [string]: number },
}

local Surf = {}
Surf.__index = Surf
Surf.STEP = 1 / 120

-- long: seconds of the whole ride, a tenth more or less; rush: how much faster it is at the end
-- tube: shortest and longest, in seconds; wide: its clear stretch, as a share of the wall; drift: how fast that slides
-- gap: how wide the way past white water is; beat: seconds from one white water to the next; foam: how many
-- rest: seconds of open wall between the hard parts; mix: how often each kind of section comes
-- stylua: ignore
local LEVELS: { [Level]: Info } = {
	easy = { long = 14.5, rush = 0.12, tube = { 1.4, 2.3 }, wide = 0.56, drift = 0.24, gap = 0.56, beat = 1.6, rest = { 1.0, 1.8 }, foam = { 2, 3 }, mix = { tube = 3, foam = 3, squeeze = 1, pull = 1 } },
	medium = { long = 20, rush = 0.26, tube = { 1.6, 3.6 }, wide = 0.56, drift = 0.3, gap = 0.55, beat = 1.5, rest = { 0.8, 1.7 }, foam = { 2, 4 }, mix = { tube = 3, foam = 3, squeeze = 2, pull = 1.5 } },
	hard = { long = 28, rush = 0.38, tube = { 1.8, 4.2 }, wide = 0.53, drift = 0.36, gap = 0.52, beat = 1.4, rest = { 0.6, 1.6 }, foam = { 2, 5 }, mix = { tube = 3, foam = 3, squeeze = 2.5, pull = 2 } },
}
Surf.LEVELS = LEVELS
local W = {
	speed = 78, -- studs a second, and while knocked over
	slow = 0.55,
	lock = 1.6, -- seconds until the wave has come in and carries the rider: no jumps before
	climb = 1.15, -- shares of the wall a second
	sink = 0.17, -- a board nobody steers slides down, and after a while (idle) twice as fast
	warn = 1.3, -- the lip starts to throw this long before the tube
	deep = 36, -- how far back the rider falls into the tube
	inside = 24,
	out = 0.35, -- seconds outside the clear stretch before it hurts
	head = 0.95,
	foot = 0.07, -- down here the white water catches the board
	down = 1.2, -- seconds knocked over
	air = 1.35, -- seconds over the lip
	tubeCoins = 2, -- a second
	hearts = 3,
	drop = 4,
	tug = 0.45, -- how hard a run of the fish pulls the board up or down
	wild = 1.5, -- and how much harder in a "pull" section
	edge = 0.05, -- white water forgives this much
	heal = 5, -- seconds without a fall until a lost heart comes back
	idle = 1.5, -- but not for someone who has not steered for this long
	again = 1.9, -- seconds after a fall until white water can hurt again
}
Surf.RULES = W

export type Coin = { r: number, s: number, hit: number? }
-- White water on the wall from r to r + long. Only low to top is clear, or, with split, everything but that.
-- turn: how far low and top have moved at its end.
export type Foam =
	{ r: number, long: number, low: number, top: number, turn: number, split: boolean }
type Knot = { r: number, mid: number }
type Tube = { r: number, to: number, path: { Knot } }
export type Form = { seed: number, big: number, steep: number, wild: number }
export type Event = { t: number, name: string, p: any }
type Fields = {
	L: Info,
	hard: number,
	rnd: () -> number,
	steps: number,
	t: number,
	r: number,
	r0: number,
	s: number,
	v: number,
	lean: number,
	pull: number, -- 0 on the open wall, up to W.deep in the tube
	phase: Phase,
	at: number, -- when the phase began
	far: number, -- studs to ride
	form: Form, -- how this ride's wave is built, each 0 to 1 (shared/SeaShape)
	foams: { Foam },
	foam: number, -- the first that is not behind yet
	lanes: { Tube }, -- the tubes still to come, and the one it is in
	lane: number,
	wilds: { Knot }, -- where the fish goes wild: from r to mid
	tube: number, -- seconds in this tube
	best: number,
	tubes: number,
	mid: number, -- the middle of the clear stretch
	outside: number,
	fell: number,
	healed: number, -- when a heart last went or came
	idle: number, -- seconds since the last steering
	hearts: number,
	got: number,
	air: number?, -- seconds since leaving the lip
	airs: number,
	free: boolean, -- it can go over the lip: not again before the left key was let go
	dash: number, -- the fish pulls: -1 down, 1 up, 0 not
	dashTo: number,
	dashAt: number,
	coins: { Coin },
	first: number, -- the first coin that is not behind yet
	events: { Event },
	over: string?, -- "tired" or "hearts"
}
export type Surf = typeof(setmetatable({} :: Fields, Surf))

local clamp, min, max, abs, sin, floor =
	math.clamp, math.min, math.max, math.abs, math.sin, math.floor

type Plan = {
	far: number,
	coins: { Coin },
	foams: { Foam },
	lanes: { Tube },
	wilds: { Knot },
	kinds: { string },
}

-- The whole ride, before it begins: what comes where. Everything in it is rnd's.
function Surf.plan(level: Level, hard: number, rnd: () -> number, from: number): Plan
	local L = LEVELS[level]
	local seconds = L.long * (0.9 + 0.2 * rnd())
	local far = seconds * W.speed * (1 + L.rush / 2)
	local plan: Plan = { far = far, coins = {}, foams = {}, lanes = {}, wilds = {}, kinds = {} }
	local function within(a: number, b: number): number
		return a + (b - a) * rnd()
	end
	local r = from
	local heat = 0 -- 0 at the start of the ride, 1 at its end: everything gets tighter
	local function go(time: number): number -- studs in so many seconds
		return time * W.speed * (1 + L.rush * heat)
	end
	local function coin(at: number, s: number)
		table.insert(plan.coins, { r = at, s = clamp(s, 0.13, 0.87), hit = nil })
	end

	local last = 0.5 -- where the way led last
	local function open(time: number)
		local long, kind = go(time), floor(rnd() * 5)
		local n = floor((long - 10) / 20)
		local s, way = within(0.3, 0.7), if rnd() < 0.5 then -1 else 1
		for i = 0, n - 1 do
			local u = i / max(1, n - 1)
			local at = if kind == 0
				then s -- straight
				elseif kind == 1 then 0.5 + way * 0.32 * sin(u * 6) -- a snake
				elseif kind == 2 then 0.5 + way * 0.36 * (u * 2 - 1) -- a slope
				elseif kind == 3 then 0.3 + 0.55 * u * u -- up to the lip, for a jump
				else s + way * 0.14 * (i % 2 * 2 - 1) -- steps
			coin(r + 10 + i * 20, at)
		end
		r += long
	end

	local function foam(count: number)
		local beat = go(L.beat * (1.12 - 0.24 * hard) * (1.1 - 0.28 * heat))
		local kind = floor(rnd() * 4)
		local way = if last > 0.5 then -1 else 1
		for i = 1, count do
			local gap = L.gap * (1.12 - 0.16 * hard - 0.2 * heat)
			local long = within(14, 34)
			if kind == 3 and i % 2 == 0 then -- an island: past it above or below
				local half = within(0.1, 0.15)
				local mid = within(0.42, 0.58)
				table.insert(plan.foams, {
					r = r,
					long = long,
					low = mid - half,
					top = mid + half,
					turn = 0,
					split = true,
				})
				local side = if rnd() < 0.5 then -1 else 1
				last = if side < 0 then (mid - half) / 2 + 0.03 else (mid + half + 1) / 2 - 0.03
			else
				local low, high = gap / 2, 1 - gap / 2
				local mid = if kind == 0
					then (if way * (i % 2 * 2 - 1) > 0 then high else low) -- up, down, up
					elseif kind == 1 then low + (high - low) * abs(
						((i - 1) * 0.5 * way) % 2 - 1
					) -- stairs
					else within(low, high)
				if kind ~= 0 then
					mid = clamp(mid, last - 0.45, last + 0.45)
				end
				table.insert(plan.foams, {
					r = r,
					long = long,
					low = mid - gap / 2,
					top = mid + gap / 2,
					turn = 0,
					split = false,
				})
				last = mid
			end
			coin(r + long * 0.5 - 9, last)
			coin(r + long * 0.5 + 9, last)
			r += beat
		end
	end

	local function squeeze()
		local gap = L.gap * (1.15 - 0.14 * hard - 0.18 * heat)
		local low, high = gap / 2, 1 - gap / 2
		local mid = clamp(last, low, high)
		for _ = 1, 2 + floor(rnd() * 3) do
			local time = within(0.6, 1)
			local to = clamp(mid + within(-1, 1) * 0.5 * time, low, high)
			local long = go(time)
			table.insert(plan.foams, {
				r = r,
				long = long,
				low = mid - gap / 2,
				top = mid + gap / 2,
				turn = to - mid,
				split = false,
			})
			coin(r + long * 0.3, mid + (to - mid) * 0.3)
			coin(r + long * 0.8, mid + (to - mid) * 0.8)
			mid = to
			r += long
		end
		last = mid
	end

	local function tube(time: number)
		local half = L.wide / 2
		local low, high = 0.1 + half, 0.95 - half
		local kind = floor(rnd() * 4)
		local way = L.drift * (0.75 + 0.5 * hard) * (0.9 + 0.2 * heat)
		local start = r + go(W.warn)
		local to = start + go(time)
		local mid = within(low, high)
		local path: { Knot } = { { r = start + go(0.6), mid = mid } }
		local up = rnd() < 0.5
		while path[#path].r < to do
			local at = path[#path].r
			local goal, hold, quick = within(low, high), within(0, 0.3), 1 -- it wanders
			if kind == 1 then -- from edge to edge, like breathing
				goal, hold = if up then high else low, 0
			elseif kind == 2 then -- stands still, then jumps away
				goal, hold, quick =
					if mid > (low + high) / 2 then low else high, within(0.5, 1), 1.5
			elseif kind == 3 then -- slowly all the way to one side
				goal, hold, quick = if up then high else low, 0.2, 0.65
			end
			up = not up
			if hold > 0 then
				table.insert(path, { r = at + go(hold), mid = mid })
			end
			local long = go(max(0.15, abs(goal - mid) / (way * quick)))
			table.insert(path, { r = at + go(hold) + long, mid = goal })
			mid = goal
		end
		table.insert(plan.lanes, { r = r, to = to, path = path })
		for at = start + go(0.8), to - 8, 30 do
			coin(at, Surf.along(path, at))
		end
		r = to + go(1) -- until the wall is open again
		last = 0.5
	end

	local function pull(time: number)
		table.insert(plan.wilds, { r = r, mid = r + go(time) })
		local side = if rnd() < 0.5 then -1 else 1
		for _ = 1, floor(time / 0.55) do -- coins on one side, then on the other, against the fish
			coin(r + 14, 0.5 + side * within(0.1, 0.3))
			coin(r + 28, 0.5 + side * within(0.1, 0.3))
			side = -side
			r += go(0.55)
		end
	end

	open(W.lock + within(0.4, 1.4))
	local stop = from + far - 1.4 * W.speed
	local before = ""
	while true do
		heat = clamp((r - from) / far, 0, 1)
		local left = (stop - r) / go(1)
		if left < 2 then
			break
		end
		-- what fits into the rest of the ride, and not the same twice
		local kinds, sum = { "tube", "foam", "squeeze", "pull" }, 0
		local size: { [string]: number } =
			{ tube = W.warn + L.tube[1] + 1, foam = L.beat * 2, squeeze = 3, pull = 1.8 }
		for _, k in kinds do
			-- every ride has some white water: nothing else may take up the last room for it
			local dry = #plan.foams == 0
				and (k == "tube" or k == "pull")
				and left - size[k] - 1.5 < L.beat * 2
			if k == before or size[k] > left or dry then
				size[k] = 0
			else
				size[k] = L.mix[k]
			end
			sum += size[k]
		end
		if sum <= 0 then
			break
		end
		local pick, kind = rnd() * sum, "foam"
		for _, k in kinds do
			if size[k] > 0 then
				kind = k
				pick -= size[k]
				if pick <= 0 then
					break
				end
			end
		end
		table.insert(plan.kinds, kind)
		before = kind
		if kind == "tube" then
			tube(min(within(L.tube[1], L.tube[2]), left - W.warn - 1))
		elseif kind == "foam" then
			local most = floor(left / L.beat)
			foam(min(most, L.foam[1] + floor(rnd() * (L.foam[2] - L.foam[1] + 1))))
		elseif kind == "squeeze" then
			squeeze()
		else
			pull(min(left, within(1.8, 3)))
		end
		heat = clamp((r - from) / far, 0, 1)
		open(within(L.rest[1], L.rest[2]) * (1.1 - 0.3 * heat))
	end
	if stop - r > 40 then
		open((stop - r) / go(1))
	end
	table.sort(plan.coins, function(a, b)
		return a.r < b.r
	end)
	return plan
end

-- Where the middle of a tube's clear stretch is at r.
function Surf.along(path: { Knot }, r: number): number
	local a = path[1]
	for _, b in path do
		if b.r >= r then
			return a.mid + (b.mid - a.mid) * clamp((r - a.r) / max(1e-6, b.r - a.r), 0, 1)
		end
		a = b
	end
	return a.mid
end

-- rnd: the fight's own luck. hard: the fish's temper, 0 to 1. from: where the ride starts.
function Surf.new(level: Level, hard: number, rnd: () -> number, from: number): Surf
	local L = LEVELS[level]
	local plan = Surf.plan(level, hard, rnd, from)
	local function apart(): number -- more often far from the middle, so that two waves look different
		local u = rnd() * 2 - 1
		return 0.5 + 0.5 * math.sign(u) * abs(u) ^ 0.6
	end
	local form = { seed = rnd(), big = apart(), steep = apart(), wild = apart() }
	return setmetatable(
		{
			L = L,
			hard = hard,
			rnd = rnd,
			steps = 0,
			t = 0,
			r = from,
			r0 = from,
			s = 0.55,
			v = 0,
			lean = 0,
			pull = 0,
			phase = "open" :: Phase,
			at = 0,
			far = plan.far,
			form = form,
			foams = plan.foams,
			foam = 1,
			lanes = plan.lanes,
			lane = 1,
			wilds = plan.wilds,
			tube = 0,
			best = 0,
			tubes = 0,
			mid = 0.5,
			outside = 0,
			fell = -9,
			healed = 0,
			idle = 0,
			hearts = W.hearts,
			got = 0,
			air = nil,
			airs = 0,
			free = true,
			dash = 0,
			dashTo = 0,
			dashAt = 1.5 + rnd(),
			coins = plan.coins,
			first = 1,
			events = {},
			over = nil,
		} :: Fields,
		Surf
	)
end

local function say(self: Surf, name: string, p: any)
	table.insert(self.events, { t = self.t, name = name, p = p })
end

-- The clear stretch of wall in the tube: its lower and upper edge.
function Surf.clear(self: Surf): (number, number)
	local half = self.L.wide * (1.1 - 0.2 * self.hard) / 2
	return self.mid - half, self.mid + half
end

-- The edges of a white water at r.
function Surf.edges(f: Foam, r: number): (number, number)
	local more = f.turn * clamp((r - f.r) / f.long, 0, 1)
	return f.low + more, f.top + more
end
function Surf.wet(f: Foam, r: number, s: number): boolean
	if r < f.r or r > f.r + f.long then
		return false
	end
	local low, top = Surf.edges(f, r)
	if f.split then
		return s > low + W.edge and s < top - W.edge
	end
	return s < low - W.edge or s > top + W.edge
end

-- How fast it goes now, next to the start of the ride.
function Surf.pace(self: Surf): number
	return 1 + self.L.rush * clamp((self.r - self.r0) / self.far, 0, 1)
end

function Surf.inTube(self: Surf): boolean
	return self.pull > W.inside and not self.air and self.t - self.fell > W.down
end

local function phases(self: Surf, dt: number)
	local t = self.t
	local since = t - self.at
	local lane = self.lanes[self.lane]
	if self.phase == "open" and lane and self.r >= lane.r and not self.air then
		self.phase, self.at = "warn", t
		say(self, "lip", nil)
	elseif self.phase == "warn" and since > W.warn then
		self.phase, self.at = "tube", t
		say(self, "tube", nil)
	elseif self.phase == "tube" and self.r > lane.to then
		self.phase, self.at = "open", t
		self.lane += 1
		if self.tube > 1 then
			local n = floor(self.tube * W.tubeCoins)
			self.got += n
			self.tubes += 1
			self.best = max(self.best, self.tube)
			say(self, "out", n)
		end
		self.tube = 0
	end
	local goal = if self.phase == "tube" then W.deep else 0
	self.pull += (goal - self.pull) * min(1, dt * 1.7)
	if self.phase ~= "open" then
		self.mid = Surf.along(lane.path, self.r)
	end
end

-- One 120th of a second. steer: -1 climbs, 1 drops down the wall.
function Surf.step(self: Surf, steer: number)
	if self.over then
		return
	end
	local dt = Surf.STEP
	self.steps += 1
	self.t += dt
	local t = self.t
	local down = t - self.fell < W.down
	self.r += W.speed * Surf.pace(self) * (if down then W.slow else 1) * dt
	local wild = false
	for _, k in self.wilds do
		wild = wild or (self.r > k.r and self.r < k.mid)
	end

	-- the fish runs up or down the wall and takes the board with it
	if self.dash ~= 0 and t > self.dashTo then
		self.dash = 0
		self.dashAt = t + (if wild then 0.2 else 1.6) * (1 + self.rnd() * (1.2 - 0.4 * self.hard))
	elseif self.dash == 0 and (t > self.dashAt or (wild and t > self.dashAt - 1.2)) then
		self.dash = if self.s > 0.7 then -1 elseif self.s < 0.3 or self.rnd() < 0.5 then 1 else -1
		self.dashTo = t + (if wild then 0.5 else 0.7)
		say(self, "dash", self.dash)
	end

	self.lean += ((if self.air then 0 else steer) - self.lean) * min(1, dt * 9)
	self.free = self.free or steer > -0.3
	local air = self.air
	if air then
		air += dt
		self.air = air
		if air >= W.air then
			self.air, self.s, self.v = nil, 0.55, 0.5
			say(self, "land", self.airs)
		end
	else
		local want = if down
			then -steer * W.climb * 0.5 -- knocked over, but A and D still work (Kiel, 2027-01-01)
			else -steer * W.climb - (if steer ~= 0
				then 0
				elseif self.idle > W.idle then 2 * W.sink
				else W.sink) + self.dash * W.tug * (if wild then W.wild else 1) * (0.7 + 0.6 * self.hard)
		self.v += (want - self.v) * min(1, dt * 7)
		self.s += self.v * dt
		if self.s < 0.02 then
			self.s, self.v = 0.02, max(0, self.v)
		elseif
			self.s > 0.93
			and self.v > 0.3
			and steer < -0.3
			and self.free
			and not down
			and self.pull < 4
		then
			self.air = 0 -- over the lip
			self.airs += 1
			self.free = false
			say(self, "jump", self.airs)
		end
		self.s = min(self.s, if t < W.lock then 0.85 else 0.97)
	end

	phases(self, dt)
	local foot = self.s < W.foot and not down and not self.air
	-- nor can it hang on to the lip by holding the key
	local off = foot or (self.s > W.head and not self.free and not down and not self.air)
	if Surf.inTube(self) then
		self.tube += dt
		local low, high = Surf.clear(self)
		off = self.s < low or self.s > high
	end
	-- at the foot of the open wall there is more time to climb out
	self.outside = if off
		then self.outside + (if self.pull < W.inside then 0.6 else 1) * dt
		else max(0, self.outside - dt)
	local hit = false
	for i = self.foam, #self.foams do
		local f = self.foams[i]
		if f.r > self.r then
			break
		end
		if self.r > f.r + f.long then
			self.foam = i + 1
		elseif not self.air and t - self.fell > W.again and Surf.wet(f, self.r, self.s) then
			hit = true
		end
	end
	if self.outside > W.out or hit then
		self.outside, self.fell, self.tube = 0, t, 0
		self.s, self.v = max(self.s, 0.2), 0.3 -- washed back up
		self.hearts -= 1
		self.healed = t
		self.got = max(0, self.got - W.drop)
		say(self, "bump", nil)
	end

	self.idle = if steer == 0 then self.idle + dt else 0
	if self.idle > W.idle then
		self.healed += dt
	end
	if self.hearts > 0 and self.hearts < W.hearts and t - self.healed > W.heal then
		self.hearts += 1
		self.healed = t
		say(self, "heart", self.hearts)
	end

	for i = self.first, #self.coins do
		local c = self.coins[i]
		if c.r > self.r + 3.4 then
			break
		end
		if c.r < self.r - 3.4 then
			self.first = i + 1
		elseif not c.hit and not self.air and abs(c.s - self.s) < 0.15 then
			c.hit = t
			self.got += 1
			say(self, "coin", nil)
		end
	end

	if self.hearts <= 0 then
		self.over = "hearts"
	elseif self.r > self.r0 + self.far and not self.air and self.pull < 4 then
		self.over = "tired"
	end
end

return Surf
