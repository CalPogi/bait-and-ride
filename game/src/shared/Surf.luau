--!strict
--!native
-- The ride on the big wave, the second part of a fight (Brain/Design/One whole catch.md). Plain numbers and
-- no Roblox services, stepped 120 times a second by shared/Fight, which owns it.
-- s: how high up the wall, 0 the foot, 1 the lip. Left climbs, right drops down. r: how far out.
-- Every few seconds the lip comes over the rider. In that tube there is a clear stretch of wall that
-- slides up and down; out of it for too long and the wave knocks the rider over, which costs a heart.

export type Phase = "open" | "warn" | "tube"
export type Level = "easy" | "medium" | "hard"
type Info = { far: number, first: number, tube: number, gap: number, wide: number, drift: number }

local Surf = {}
Surf.__index = Surf
Surf.STEP = 1 / 120

-- far: studs to ride; first: when the first tube comes; tube: how long it lasts; gap: seconds between two;
-- wide: the clear stretch, as a share of the wall; drift: how fast it slides
local LEVELS: { [Level]: Info } = {
	easy = { far = 540, first = 1.6, tube = 2.0, gap = 9, wide = 0.6, drift = 0.5 },
	medium = { far = 900, first = 3.4, tube = 3.7, gap = 4, wide = 0.52, drift = 0.8 },
	hard = { far = 1250, first = 3.0, tube = 4.0, gap = 2.6, wide = 0.45, drift = 1.05 },
}
Surf.LEVELS = LEVELS
local W = {
	speed = 78, -- studs a second, and while knocked over
	slow = 0.55,
	lock = 1.6, -- seconds until the wave has come in and carries the rider: no jumps before
	climb = 1.15, -- shares of the wall a second
	sink = 0.17, -- a board nobody steers slides down
	warn = 1.3, -- the lip starts to throw this long before the tube
	deep = 36, -- how far back the rider falls into the tube
	inside = 24,
	out = 0.35, -- seconds outside the clear stretch before it hurts
	foot = 0.07, -- down here the white water catches the board
	down = 1.2, -- seconds knocked over
	air = 1.35, -- seconds over the lip
	tubeCoins = 2, -- a second
	hearts = 3,
	drop = 4,
	tug = 0.45, -- how hard a run of the fish pulls the board up or down
}
Surf.RULES = W

export type Coin = { r: number, s: number, hit: number? }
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
	next: number,
	tube: number, -- seconds in this tube
	best: number,
	tubes: number,
	mid: number, -- the middle of the clear stretch, and where it is going
	goal: number,
	outside: number,
	fell: number,
	hearts: number,
	got: number,
	air: number?, -- seconds since leaving the lip
	airs: number,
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

-- rnd: the fight's own luck. hard: the fish's temper, 0 to 1. from: where the ride starts.
function Surf.new(level: Level, hard: number, rnd: () -> number, from: number): Surf
	local L = LEVELS[level]
	local coins: { Coin } = {}
	local turn = rnd() * 6
	local i = 0
	while true do
		local group = floor(i / 5)
		local r = from + 90 + i * 22 + group * 80
		if r > from + L.far - 40 then
			break
		end
		table.insert(
			coins,
			{ r = r, s = 0.5 + 0.34 * sin(group * 2.4 + (i % 5) * 0.53 + turn), hit = nil }
		)
		i += 1
	end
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
			next = L.first,
			tube = 0,
			best = 0,
			tubes = 0,
			mid = 0.5,
			goal = 0.5,
			outside = 0,
			fell = -9,
			hearts = W.hearts,
			got = 0,
			air = nil,
			airs = 0,
			dash = 0,
			dashTo = 0,
			dashAt = 1.5 + rnd(),
			coins = coins,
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

function Surf.inTube(self: Surf): boolean
	return self.pull > W.inside and not self.air and self.t - self.fell > W.down
end

local function phases(self: Surf, dt: number)
	local L, t = self.L, self.t
	local since = t - self.at
	-- no new tube so late that the ride would end in it
	local room = self.r + (W.warn + L.tube + 1.5) * W.speed < self.r0 + L.far
	if self.phase == "open" and t > self.next and not self.air and room then
		self.phase, self.at = "warn", t
		self.mid, self.goal = 0.5, 0.5
		say(self, "lip", nil)
	elseif self.phase == "warn" and since > W.warn then
		self.phase, self.at = "tube", t
		say(self, "tube", nil)
	elseif self.phase == "tube" and since > L.tube then
		self.phase, self.at, self.next = "open", t, t + L.gap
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
	if self.phase == "tube" then
		local half = L.wide / 2
		if abs(self.goal - self.mid) < 0.02 then
			-- far enough from here to matter, and never off the wall
			local low, high = 0.1 + half, 0.95 - half
			repeat
				self.goal = low + (high - low) * self.rnd()
			until abs(self.goal - self.mid) > (high - low) * 0.3
		end
		local way = L.drift * (0.75 + 0.5 * self.hard) * 0.35 * dt
		self.mid += clamp(self.goal - self.mid, -way, way)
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
	self.r += W.speed * (if down then W.slow else 1) * dt

	-- the fish runs up or down the wall and takes the board with it
	if self.dash ~= 0 and t > self.dashTo then
		self.dash = 0
		self.dashAt = t + 1.6 + 1.6 * self.rnd() * (1.2 - 0.4 * self.hard)
	elseif self.dash == 0 and t > self.dashAt then
		self.dash = if self.s > 0.7 then -1 elseif self.s < 0.3 or self.rnd() < 0.5 then 1 else -1
		self.dashTo = t + 0.7
		say(self, "dash", self.dash)
	end

	self.lean += ((if self.air then 0 else steer) - self.lean) * min(1, dt * 9)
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
			else -steer * W.climb
				- (if steer == 0 then W.sink else 0)
				+ self.dash * W.tug * (0.7 + 0.6 * self.hard)
		self.v += (want - self.v) * min(1, dt * 7)
		self.s += self.v * dt
		if self.s < 0.02 then
			self.s, self.v = 0.02, max(0, self.v)
		elseif self.s > 0.93 and self.v > 0.3 and steer < -0.3 and not down and self.pull < 4 then
			self.air = 0 -- over the lip
			self.airs += 1
			say(self, "jump", self.airs)
		end
		self.s = min(self.s, if t < W.lock then 0.85 else 0.97)
	end

	phases(self, dt)
	local foot = self.s < W.foot and not down and not self.air
	local off = foot
	if Surf.inTube(self) then
		self.tube += dt
		local low, high = Surf.clear(self)
		off = self.s < low or self.s > high
	end
	-- at the foot of the open wall there is more time to climb out
	self.outside = if off
		then self.outside + (if foot and self.pull < W.inside then 0.35 else 1) * dt
		else max(0, self.outside - dt)
	if self.outside > W.out then
		self.outside, self.fell, self.tube = 0, t, 0
		self.s, self.v = max(self.s, 0.2), 0.3 -- washed back up
		self.hearts -= 1
		self.got = max(0, self.got - W.drop)
		say(self, "bump", nil)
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
	elseif self.r > self.r0 + self.L.far and not self.air and self.pull < 4 then
		self.over = "tired"
	end
end

return Surf
