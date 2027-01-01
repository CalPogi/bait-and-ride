--!strict
--!native
-- The end of a won ride on the big wave, from the film Kiel approved (tools/mockup/catch/show.js, draw_catch):
-- the player shoots up over the lip, the fish breaks out behind them in a ball of water, time nearly stops
-- for the "?", it bursts, and the player lands on the calm side with the fish in their arms.
-- In the lane's space. Only where the film's sea runs; on flat water Show has its own ending.
--
--   e: real seconds since the throw. c: the same on the slowed clock that moves the bodies and the water.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FishModel = require(script.Parent.Parent.Fish.FishModel)
local SeaShape = require(ReplicatedStorage.Shared.SeaShape)
local Sea = require(script.Parent.Parent.Sea)
local Boil = require(script.Parent.Boil)
local Doll = require(script.Parent.Doll)
local Num = require(script.Parent.Num)
local POSES = require(script.Parent.Poses)
local Props = require(script.Parent.Props)
local Stage = require(script.Parent.Stage)

local clamp01, mix, ease, rand, curve = Num.clamp01, Num.mix, Num.ease, Num.rand, Num.curve
local sin, cos, exp, max, min, PI = math.sin, math.cos, math.exp, math.max, math.min, math.pi
local puff, splash = Stage.puff, Stage.splash
local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local SHINE, GOLD = Color3.fromRGB(120, 190, 255), Color3.fromRGB(255, 214, 70) -- the light behind the "?" and the fish

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

export type View = { from: Vector3, to: Vector3, up: Vector3, fov: number, tilt: number }
-- How things stood in the last frame of the ride.
export type Start = {
	me: CFrame,
	board: CFrame,
	pose: Doll.Pose,
	fish: Vector3,
	wave: Sea.Ride,
	view: View,
}
export type Catch = {
	model: FishModel.FishModel?,
	small: boolean, -- held out in both hands, not overhead
	hold: number, -- how high a small one is held
	below: number, -- how far it reaches under and over its middle
	above: number,
	long: number,
}

local Lip = {}
Lip.RISE = 0.45 -- seconds the board shoots up the wall before the throw
local OUT, HUSH = 0.55, 1.0
local CATCH, DOWN = 1.95, 2.5 -- on the slowed clock: the fish is in the hands, the board is on the water
local LANDS = 205 -- studs in front of the crest
local TURNED = -PI / 2 -- the player ends up facing the camera, which is on the calm side
local SETTLE = 1.7 -- seconds the camera takes from behind the player to the side
local KICKS, LAST = Boil.KICKS, Boil.LAST -- of the "?": the fish fights in there, then a held breath
-- hold: seconds the "?" lasts; slow: how long everything after it takes
local LENGTHS = {
	easy = { hold = 0.05, slow = 0.75 }, -- no "?": straight out
	medium = { hold = 2, slow = 1 },
	hard = { hold = 2, slow = 1 },
}

local start: Start
local glows: { Color3 } = { WHITE }
Lip.open, Lip.hands, Lip.down, Lip.up, Lip.finish = 3, 4.8, 5.4, 6, 7.7
Lip.hush = HUSH -- the "?" begins
Lip.asks = true -- there is a "?"
local CLOCK: { { number } } = {}
local SINCE: { { number } } = {}
local gone = 0

function Lip.begin(level: "easy" | "medium" | "hard", s: Start, tints: { Color3 })
	local L = LENGTHS[level]
	start, glows, gone = s, tints, 0
	Lip.asks = L.hold > 0.5
	Lip.open = HUSH + L.hold
	Lip.hands = Lip.open + 1.8 * L.slow
	Lip.down = Lip.open + 2.4 * L.slow
	Lip.up = Lip.open + 3 * L.slow
	Lip.finish = Lip.up + 1.7
	CLOCK = {
		{ 0, 0 },
		{ OUT, 0.55 },
		{ HUSH, 0.95 },
		{ Lip.open, 0.97 },
		{ Lip.open + 1.3 * L.slow, 1.42 },
		{ Lip.hands, CATCH },
		{ Lip.down, DOWN },
	}
	-- the words on the screen were timed for the other ending: this is that clock
	SINCE = {
		{ 0, 0 },
		{ HUSH, 0.26 },
		{ Lip.open, 0.84 },
		{ Lip.down, 3.05 },
		{ Lip.up, 4 },
		{ Lip.finish, 5.7 },
	}
end

local function story(e: number): number
	return if e > Lip.down then DOWN + e - Lip.down else curve(CLOCK, e)
end
function Lip.since(e: number): number
	return curve(SINCE, e)
end

-- The water under a place while the wave runs on without the player.
local function waveAt(c: number, z: number): Sea.Ride
	local w = table.clone(start.wave)
	w.t += c
	w.z = mix(w.z, z + 90, ease(0.2, 2, c))
	return w
end

local function riderZ(c: number): number
	return start.me.Z - 40 * 0.8 * (1 - exp(-c * 0.62)) / 0.62
end
-- Without the swell of the sea.
local function riderAt(c: number): Vector3
	local p = start.me.Position
	local g = 27
	local y = if c < DOWN
		then max(0.16, p.Y + (g * DOWN / 2 - p.Y / DOWN) * c - g * c * c / 2)
		else 0.16 + 0.10 * sin(c * 3) - 0.9 * exp((DOWN - c) * 5) * sin((c - DOWN) * 9)
	return V(
		mix(
			p.X + 9 * ease(0, 0.16, c),
			SeaShape.HOME + LANDS + max(0, 1.25 * SeaShape.wider, SeaShape.high - SeaShape.H),
			ease(0, 2.6, c)
		),
		y,
		riderZ(c)
	)
end
local function floating(c: number): (Vector3, number, Sea.Ride)
	local R = riderAt(c)
	local w = waveAt(c, R.Z)
	-- on top of the water, whose sheet is coarser than the board
	local wet = (SeaShape.around(w, R.X, R.Z) + 0.6) * ease(1.9, DOWN, c)
	return R + V(0, wet, 0), wet, w
end

-- Where the player is, for the real character.
function Lip.at(e: number): Vector3
	return (floating(story(e)))
end

local function heldAt(R: Vector3, f: Catch, k: number, c: number, push: number): Vector3
	if f.small then
		return R + V(1.6, (f.hold - 0.5 * (1 - push)) * k + f.below, 0)
	end
	local sag = 0.55 * ease(2.45, 2.55, c) * (1 - push)
	return R + V(0.1, (4.55 + 1.45 * push - sag) * k + f.below, 0)
end

-- The thick cloud of spray where the wave has broken, at the left of the picture while the player shows the fish.
local BANK = 34 -- puffs a second
local cloud: ParticleEmitter? = nil
local function bank(on: boolean, w: Sea.Ride)
	local puffs = Sea.puff
	local c = cloud
	if not on then
		if c and c.Enabled then
			c.Enabled = false
			c:Clear()
		end
		return
	end
	if not puffs then
		return
	end
	if not c or not c:IsDescendantOf(workspace) then
		local part = Stage.part({ Name = "Cloud", Size = V(60, 34, 150), Transparency = 1 })
		local e = Instance.new("ParticleEmitter") :: any
		e.TextureContent = puffs
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = Enum.NormalId.Top
		e.Rate, e.Lifetime, e.Speed = BANK, NumberRange.new(2.4, 3.6), NumberRange.new(2, 6)
		e.Size = NumberSequence.new(24, 40)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.45),
			NumberSequenceKeypoint.new(0.7, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Color, e.LightInfluence = ColorSequence.new(Color3.fromRGB(205, 211, 220)), 0.1
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-12, 12)
		e.Enabled = false
		e.Parent = part
		cloud, c = e, e
	end
	local e = c :: ParticleEmitter
	Stage.move(e.Parent :: BasePart, CFrame.new(SeaShape.crestX(w) + 120, 24, riderZ(DOWN) + 150))
	e.Rate = BANK * Stage.share
	e.Enabled = true
end

-- One frame. Returns the camera, where the player is, and the middle of the fish.
function Lip.draw(e: number, dt: number, d: Doll.Doll, f: Catch): (View, Vector3, Vector3)
	local c = story(e)
	local R, wet, w = floating(c)
	Sea.ride(w)
	Sea.Wake.hide()
	bank(e > Lip.open - 1.5, w)
	local hero = e >= Lip.open - 0.02 -- it has burst: the fish is there to see
	local held = c > CATCH
	local push = ease(Lip.up - 0.12, Lip.up + 0.06, e)
	local jolt = if e > Lip.up then 0.25 * exp((Lip.up - e) * 5) * sin((e - Lip.up) * 15) else 0
	local u = clamp01((e - HUSH) / (Lip.open - HUSH))
	local out = e - Lip.open

	-- where the fish is: out through the lip behind the player, over in an arc, into the hands
	local p0 = start.me.Position
	local function flight(at: number): Vector3
		local k = clamp01((at - 0.42) / (CATCH - 0.42))
		local a = V(p0.X - 6, p0.Y - 5, p0.Z - 30)
		local b = heldAt((floating(CATCH)), f, d.k, CATCH, 0)
		return a:Lerp(b, k) + V(0, 52 * k * (1 - k), 0)
	end
	local at = if held then heldAt(R, f, d.k, c, push) + V(0, jolt, 0) else flight(c)

	-- the player: arms up on the rod, then open hands, then the weight comes down on them
	local pose = Doll.mix(POSES.star, POSES.hop, 0.4)
	pose = Doll.mix(pose, POSES.haul, ease(0.1, 0.5, c))
	if hero then
		pose = Doll.mix(pose, POSES.awe, ease(Lip.open, Lip.open + 0.3, e))
		pose = Doll.mix(pose, POSES.reach, ease(1.35, 1.8, c))
		pose = Doll.mix(pose, POSES.crush, ease(2.44, 2.56, c))
		pose = Doll.mix(pose, POSES.hoist, ease(Lip.up - 0.15, Lip.up + 0.05, e))
	end
	pose = table.clone(Doll.mix(start.pose, pose, ease(0, 0.35, e)))
	local way = V(sin(pose.rodS) * cos(pose.rodE), sin(pose.rodE), -cos(pose.rodS) * cos(pose.rodE))
	if not hero and e > 0.35 then
		pose.handL = (pose.handR - way * 0.62):Lerp(pose.handL, pose.free)
	end
	local grip = ease(1.6, CATCH, c)
	if f.small and hero then
		local y = f.hold - 0.5 * (1 - push)
		pose.handL = pose.handL:Lerp(V(-0.42, y, -1.55), grip)
		pose.handR = pose.handR:Lerp(V(0.42, y, -1.55), grip)
		pose.nod = mix(pose.nod, -0.05, grip)
	elseif hero then -- up at its belly, clear of the face
		local rise = V(0, mix(0.65, 0.35, push) * ease(CATCH, DOWN, c), 0)
		pose.handL += rise
		pose.handR += rise
	end
	if e > Lip.down and e < Lip.up then
		local shaky = V(0, 0.07 * sin(e * 44), 0)
		pose.handL += shaky
		pose.handR -= shaky
	end
	local flying = 1 - ease(2.3, DOWN, c)
	local turn, sway = TURNED * ease(0.5, 1.5, c), 0.16 * sin(c * 5) * flying
	local aside = if hero then 1.35 else 0.4
	local me = CFrame.new(R)
		* CFrame.fromEulerAnglesYXZ(0.22 * cos(c * 2.2) * flying, turn, sway * 0.6)
	local board = CFrame.new(R)
		* CFrame.fromEulerAnglesYXZ(sway * 0.7, turn + aside * ease(0.5, 1.5, c), sway)
	if e < 0.45 then
		local k = ease(0, 0.45, e)
		me = CFrame.new(R) * start.me.Rotation:Lerp(me.Rotation, k)
		board = CFrame.new(R + (start.board.Position - p0) * (1 - k))
			* start.board.Rotation:Lerp(board.Rotation, k)
	end

	-- ---- the camera: swings from behind the player to the side, closer with every kick, then the fish
	local middle = R + V(0, 3, 0)
	local near = if f.small then 0.62 else 1
	local close = math.clamp(f.long / 11, math.min(0.85, near), near) -- near enough for the fish to be large, with the player still in view
	-- a large fish overhead: step back until all of it is under the words
	local far = if f.small then 1 else math.clamp((7.1 + f.below + f.above) / 10.5, 1, 2.4)
	local from, to, fov, tilt, big
	local upward = UP
	if e < Lip.open then
		local n, hit = 0, 0
		for i, k in KICKS do
			n += ease(k, k + 0.035, u)
			hit = max(hit, if u > k then (0.15 + 0.2 * i) * exp((k - u) * 16) else 0)
		end
		if not Lip.asks then
			n, hit = 0, 0
		end
		local a = mix(0.62, 1, ease(0, 1, u))
		-- at first the whole whirlpool down to the sea, then in on the ball as the fish fights
		local wide = if Lip.asks then 1 - ease(0.3, 0.8, u) else 0
		local far_ = mix(23, 19.5, u) - 1.7 * n - 1.6 * ease(LAST, 0.97, u) + 11 * wide
		from = at + V(cos(a) * far_, 1.2 * u - 3.2 + 6 * wide, -sin(a) * far_)
		to = at:Lerp(middle, 0.3 * (1 - ease(0.1, 1, u))) - V(0, 9 * wide, 0)
		fov, tilt = 56 - 4 * u + 8 * wide, 0.05 * cos(n * PI) * -ease(0, 0.1, u)
		if e < SETTLE then
			local k, was = ease(0, SETTLE, e), start.view
			local arc = sin(PI * k)
			from = (R + was.from - p0):Lerp(from, k) + V(13 * arc, 2 * arc, 0)
			to = (R + was.to - p0):Lerp(to, ease(0, SETTLE * 0.8, e))
			fov, tilt = mix(was.fov, fov, k), mix(was.tilt, tilt, k)
			upward = was.up:Lerp(UP, k).Unit
		end
		big = 0.03 + hit + 0.3 * ease(0.86, 1, u)
	elseif e < Lip.hands then
		local v = clamp01(out / (Lip.hands - Lip.open))
		from = V(mix(at.X + 17, R.X + 20, v), mix(at.Y - 5, R.Y + 2, v), mix(at.Z, R.Z, v) - 6)
		to = at:Lerp(R + V(0, 4, 0), 0.3 + 0.25 * v)
		from = to + (from - to) * mix(close, near * far, v)
		fov, tilt = mix(64, 62, v), 0.05 * (1 - v)
		big = 0.4 * exp(-out * 6)
	else
		local v = ease(Lip.hands, Lip.down + 0.15, e)
		local z, o = ease(Lip.up - 0.1, Lip.up + 0.25, e), ease(Lip.up, Lip.up + 2.8, e)
		from = V(
			R.X + mix(20, 18 - 1.4 * z, v),
			mix(R.Y + 2, wet + 3.6, v),
			R.Z - mix(6, 2.2, v) + 4.4 * o
		)
		to = V(R.X, mix(R.Y + 4, wet + 4.9 + 0.9 * z, v), R.Z + 0.2 * v)
		to = at:Lerp(R + V(0, 4, 0), 0.55):Lerp(to, v) -- goes on from the view before
		from = to + (from - to) * (near * far) + V(0, 3.2 * (far - 1) * v, 0)
		to += V(0, 6.4 * (far - 1) * v, 0)
		fov, tilt = mix(62, 56, v), 0
		big = 0.03
			+ (if e > Lip.down then 0.6 * exp((Lip.down - e) * 6) else 0)
			+ (if e > Lip.up then 0.2 * exp((Lip.up - e) * 8) else 0)
	end
	from += V(sin(e * 61), sin(e * 73 + 1), sin(e * 53 + 2) * 0.5) * big
	if e > 0.6 then
		from = V(from.X, max(from.Y, SeaShape.around(w, from.X, from.Z) + 1.6), from.Z)
	end
	Stage.begin(from)

	-- ---- the player, the board, the rod and the line
	d:put(me, pose)
	Props.board(board)
	if hero then
		Props.hideRod()
		Props.line(nil, Vector3.zero, 0)
	else
		local hold = if c > 0.42 then at else start.fish:Lerp(flight(0.42), c / 0.42)
		local tip = Props.rod(d.grip, me:VectorToWorldSpace(way), (hold - d.grip).Unit, 0.8, d.k)
		Props.line(tip, hold, 0, WHITE)
	end
	Props.smudge(nil, 0, 1, 0, e)

	-- ---- the ball of water
	local tint = glows[#glows]
	local frozen = Lip.asks and e >= HUSH and not hero
	local kick, ball = 0, 4
	if frozen and Boil.ready then
		local hit, _, size = Boil.draw(u, at, SeaShape.around(w, at.X, at.Z), glows, from, e)
		kick, ball = hit, size
	elseif frozen then
		local n = 1
		for _, k in KICKS do
			n += if u > k then 1 else 0
		end
		Props.orb(at, u, glows[min(n, #glows)], from, e)
	else
		Props.orb(nil, 0, tint, from, e)
		Boil.hide()
	end
	if not hero and not frozen and c > 0.40 then
		-- it comes out inside a ball of white water: nobody can tell yet what it is
		local k = clamp01((c - 0.42) / 0.5)
		for i = 0, 139 do
			local y = 1 - 2 * rand(i * 3 + 5)
			local s, a = math.sqrt(1 - y * y), rand(i * 7 + 2) * 6.28 + e * 2
			local wide = i % 3 == 0
			local r = if wide then 3.6 + 4.5 * rand(i * 11) * k else 1 + 2.7 * rand(i * 11) ^ 0.5
			puff(
				at.X + cos(a) * s * r,
				at.Y + y * r * 1.25,
				at.Z + sin(a) * s * r,
				if wide then 0.12 + 0.35 * rand(i * 5) ^ 2 else 0.45 + 0.75 * rand(i * 5)
			)
		end
		for i = 0, 119 do -- and pulls a tail of it out of the wave
			local b = rand(i) * k
			local q, a = flight(0.42 + b * 0.5), k - b
			puff(
				q.X + (rand(i * 3) - 0.5) * (4 + 9 * a),
				q.Y - 16 * a * a + (rand(i * 9) - 0.5) * 4,
				q.Z + (rand(i * 7) - 0.5) * (4 + 9 * a),
				(0.2 + 0.9 * rand(i * 5) ^ 2) * (1 - 0.6 * a)
			)
		end
	end
	if out > 0 and out < 1.3 then -- it bursts
		local o = at
		for i = 0, if f.small then 90 else 200 do
			local y = 1 - 2 * rand(i * 3 + 5)
			local s, a = math.sqrt(1 - y * y), rand(i * 7 + 2) * 6.28
			local r = 2.4 + (7 + 17 * rand(i * 11)) * (1 - exp(-3.4 * out))
			puff(
				o.X + cos(a) * s * r,
				o.Y + y * r - 7 * out * out,
				o.Z + sin(a) * s * r,
				(0.12 + 0.55 * rand(i * 5) ^ 2.4) * (1 - ease(0.5, 1.3, out))
			)
		end
	end

	-- ---- the fish and the light behind it
	local g = ease(0, 0.25, out)
	local seen = at
	if hero and not held then -- it jumps at the camera
		-- as near as it takes to fill half the picture
		local lunge = math.clamp(1 - 0.85 * f.long / (from - at).Magnitude, 0.2, 0.62)
			* ease(0, 0.13, out)
			* (1 - ease(0.16, 0.95, out))
		seen = at:Lerp(from, lunge)
	end
	local model = f.model
	if model then
		if not model.model.Parent then
			model.model.Parent = Stage.folder()
		end
		gone += dt * (if held then 1.2 else 2.4)
		local spin = PI * 2 * ease(Lip.open + 0.7, max(Lip.open + 0.9, Lip.hands - 0.1), e)
		local facing = CFrame.fromEulerAnglesYXZ(
			mix(0.55 * cos(out * 1.6), 0, ease(1.6, CATCH, c)),
			TURNED - 1.15 + spin + (if held then 0.10 * sin(e * 3) else 0),
			0.2 * sin(out * 3) * (if held then 0.3 else 1)
		)
		-- until then it waits under the sea, already loaded
		local cf = if hero then CFrame.new(seen) * facing else CFrame.new(at.X, -80, at.Z)
		model:step(Stage.cf(cf), gone, if held then 1 else 2.2, 0, e)
	end
	if frozen and Boil.ready then
		local back = at + (at - from).Unit * 6
		Props.rays(
			back,
			ball * (4.5 + 3 * kick),
			SHINE,
			0.3 + 0.6 * kick + 0.3 * ease(0.84, 1, u),
			e,
			0.04 + 0.08 * kick + 0.08 * ease(0.84, 1, u)
		)
	else
		local size = (if f.small then 9 else 15) * g * (1 + 0.05 * sin(e * 6))
		Props.rays(if hero then seen + (seen - from).Unit * 5 else nil, size, GOLD, 0.45 * g, e)
	end
	for i = 1, Props.STARS do
		local a = ((e + rand(i) * 1.1) % 1.1) / 1.1
		local v = rand(i * 3) * 6.28 + i
		local r = (3.6 + 4 * a * rand(i * 5 + 1)) * (if f.small then 0.4 else 1)
		Props.star(
			i,
			if hero then seen + V(0.6, sin(v) * r - a * 1.2, cos(v) * r) else nil,
			(0.35 + 0.75 * rand(i * 7)) * sin(a * PI) * g * 1.6
		)
	end
	local landed = e - Lip.down
	if landed > 0 then
		local q = V(R.X, wet, riderZ(DOWN))
		splash(q, landed, 5.2, 21, 150)
		splash(q, landed - 0.12, 2.4, 63, 70)
	end
	return { from = from, to = to, up = upward, fov = fov, tilt = tilt }, R, seen
end

function Lip.clear()
	local c = cloud
	if c then
		c.Enabled = false
		c:Clear()
	end
end

return Lip
