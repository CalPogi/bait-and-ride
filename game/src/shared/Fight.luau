--!strict
--!native
-- The fight for a fish, in two parts (Kiel's idea, 2026-12-28): first "reel", from the island, a tug-of-war
-- to the left and right; then "wave", a ride on the big wave with three hearts (shared/Surf). Plain numbers
-- and no Roblox services, so the client plays it, the server plays the same presses again to check the
-- result (Fight.replay), and tools/studio-tests/fight_test.luau can play it hundreds of times.
-- Rules: Brain/Design/One whole catch.md. It is stepped 120 times a second.

local Surf = require("./Surf")

export type Level = Surf.Level
export type Jump = { combo: number }
export type Event = { t: number, name: string, p: any }
export type Part = "reel" | "wave"
-- While it is reeled in: it swings round, runs to one side, or thrashes on the spot.
export type Mood = "turn" | "run" | "thrash"
-- One kept moment, for drawing. The fields of the other part keep their resting values.
export type Moment = {
	part: Part,
	hearts: number,
	left: number, -- 1 to 0: how much of this part is left
	steer: number,
	dashDir: number, -- reeling: where the fish runs, -1 left, 1 right. On the wave: -1 down, 1 up the wall
	dashRun: boolean,
	dashAge: number,
	-- reeling
	T: number, -- how worn the line is, 1 breaks it
	hot: number, -- 0 while the line is fine, up to 1 where it breaks
	high: number, -- from here on the line creaks
	reel: boolean, -- the line is coming in
	mood: Mood,
	moodAge: number, -- seconds
	side: number, -- where it runs: -1 left, 1 right. Hold the other side
	dist: number, -- studs from the dock
	fx: number, -- how far to the side it is, and how fast that changes
	fvx: number,
	pull: number, -- 0 to 1: how much the rod is winning
	wrong: boolean, -- what the player does is wearing the line
	-- the wave, see shared/Surf
	r: number, -- how far out from the middle of the map
	s: number, -- how high up the wall
	climb: number, -- and how fast that changes
	lean: number,
	deep: number, -- 0 on the open wall, 36 in the tube
	phase: Surf.Phase,
	tube: number, -- seconds in this tube
	low: number, -- the clear stretch of wall in the tube
	top: number,
	air: number?, -- seconds since leaving the lip
	fell: number, -- seconds since the last fall
}

local Fight = {}
Fight.__index = Fight

Fight.STEP = Surf.STEP
Fight.SPEED = Surf.RULES.speed
Fight.RULES = { start = 315, hearts = Surf.RULES.hearts } -- where the ride starts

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

type LevelInfo = { haul: number } -- how fast it comes in: a common fish makes a short fight
local LEVELS: { [Level]: LevelInfo } = {
	easy = { haul = 1.45 },
	medium = { haul = 1.2 },
	hard = { haul = 1 },
}

-- The level of a rarity, by its order (1 = Common).
function Fight.levelFor(order: number): Level
	return if order <= 2 then "easy" elseif order <= 4 then "medium" else "hard"
end

local clamp, abs, sign, floor, min, max =
	math.clamp, math.abs, math.sign, math.floor, math.min, math.max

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

type Fields = {
	L: LevelInfo,
	level: Level,
	events: { Event },
	jumps: { Jump }, -- over the lip; the combo counts those since the last fall
	combo: number,
	log: { Moment },
	keep: boolean,
	tire: number,
	part: Part,
	surf: Surf.Surf?, -- once the ride has begun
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
	t: number, -- starts again at 0 when the ride begins
	over: string?, -- "tired" (caught), "snap" (the line), "away" (too far out), "hearts" (none left)
	got: number, -- coins picked up
	fx: number,
	fvx: number,
	T: number,
	left: number,
}
export type Fight = typeof(setmetatable({} :: Fields, Fight))

-- tire: how much faster the fish tires (a pass and a spirit give this). keep: remember every step.
function Fight.new(level: Level, seed: number, tire: number, keep: boolean): Fight
	local rnd = Fight.luck(seed)
	return setmetatable(
		{
			L = LEVELS[level],
			level = level,
			part = "reel" :: Part,
			surf = nil,
			hard = Fight.luck(seed * 13 + 7)(),
			mood = "turn" :: Mood,
			moodAt = 0,
			moodTo = 0.9, -- a moment to see where it goes
			moods = 0,
			side = if rnd() < 0.5 then -1 else 1,
			dist = D.from,
			grip = 0,
			pull = 0,
			hearts = Fight.RULES.hearts,
			events = {},
			jumps = {},
			combo = 0,
			log = {},
			keep = keep,
			tire = tire,
			rnd = rnd,
			steps = 0,
			t = 0,
			over = nil,
			got = 0,
			fx = 0,
			fvx = 0,
			T = 0,
			left = 1,
		} :: Fields,
		Fight
	)
end

local function say(self: Fight, name: string, p: any)
	if self.keep then
		table.insert(self.events, { t = self.t, name = name, p = p })
	end
end

local function record(self: Fight, steer: number, wrong: boolean)
	if not self.keep then
		return
	end
	if self.over then
		say(self, self.over, nil)
	end
	local w, t = self.surf, self.t
	local low, top = 0, 1
	if w then
		low, top = w:clear()
	end
	local since = t - self.moodAt
	table.insert(self.log, {
		part = self.part,
		hearts = self.hearts,
		left = self.left,
		steer = steer,
		dashDir = if w then w.dash elseif self.mood == "thrash" then 0 else self.side,
		dashRun = if w then w.dash ~= 0 else self.mood == "run",
		dashAge = if w then (if w.dash ~= 0 then t - w.dashAt else 0) else since,
		T = self.T,
		hot = if w then 0 else clamp((self.T - D.creak) / (1 - D.creak), 0, 1),
		high = if w then 1 else D.creak,
		reel = self.pull > 0.1,
		mood = self.mood,
		moodAge = since,
		side = self.side,
		dist = self.dist,
		fx = self.fx,
		fvx = self.fvx,
		pull = self.pull,
		wrong = wrong,
		r = if w then w.r else Fight.RULES.start,
		s = if w then w.s else 0.55,
		climb = if w then w.v else 0,
		lean = if w then w.lean else 0,
		deep = if w then w.pull else 0,
		phase = if w then w.phase else "open" :: Surf.Phase,
		tube = if w then w.tube else 0,
		low = low,
		top = top,
		air = if w then w.air else nil,
		fell = if w then t - w.fell else 9,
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
	record(self, steer, wrong)
	if self.dist <= D.near and not self.over then -- it is at the island: now it drags the player out
		say(self, "drag", nil)
		self.part = "wave"
		self.surf = Surf.new(self.level, hard, self.rnd, Fight.RULES.start)
		self.t, self.left, self.T = 0, 1, 0.5
		self.fx, self.fvx = 0, 0
		self.mood, self.moodAt, self.pull = "turn", 0, 0
	end
end

-- What happened on the wave, told again in the fight's own words. Named as in shared/Surf: "lip", "tube",
-- "out" (coins for the tube), "jump", "land", "bump", "dash" and "coin".
local function stepWave(self: Fight, w: Surf.Surf, steer: number)
	local before = #w.events
	w:step(steer)
	self.hearts, self.got, self.over = w.hearts, w.got, w.over
	self.left = clamp(1 - (w.r - w.r0) / w.L.far, 0, 1)
	for i = before + 1, #w.events do
		local e = w.events[i]
		if e.name == "jump" then
			self.combo += 1
			table.insert(self.jumps, { combo = self.combo })
		elseif e.name == "bump" then
			self.combo = 0
		end
		say(self, e.name, e.p)
	end
	self.T += ((if w.dash ~= 0 then 0.8 else 0.5) - self.T) * min(1, Fight.STEP * 5) -- only for the rod
	record(self, steer, false)
end

-- One 120th of a second. steer: -1 left to 1 right. The second press (reel) is not used any more.
function Fight.step(self: Fight, steer: number, _reel: boolean)
	if self.over then
		return
	end
	self.steps += 1
	self.t += Fight.STEP
	local w = self.surf
	if w then
		stepWave(self, w, steer)
	else
		stepReel(self, steer)
	end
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
