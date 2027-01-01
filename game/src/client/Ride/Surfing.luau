--!strict
--!native
-- How the ride on the big wave looks: where the player, the fish and the coins are on the wall, the camera,
-- the spray. The rules are in shared/Surf, the shape of the wave in shared/SeaShape, and the water itself is
-- drawn by client/Sea. From the film Kiel approved (tools/mockup/surf/ride-kit.js). In the lane's space.
--
-- Where the film's sea cannot run (Sea.ready is false) the same ride happens on flat water: up the wall
-- becomes left, down becomes right.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fight = require(ReplicatedStorage.Shared.Fight)
local SeaShape = require(ReplicatedStorage.Shared.SeaShape)
local Surf = require(ReplicatedStorage.Shared.Surf)
local Sea = require(script.Parent.Parent.Sea)
local Doll = require(script.Parent.Doll)
local Num = require(script.Parent.Num)
local Stage = require(script.Parent.Stage)

local clamp01, mix, ease, rand = Num.clamp01, Num.mix, Num.ease, Num.rand
local sin, cos, abs, exp, max, min, floor, PI =
	math.sin, math.cos, math.abs, math.exp, math.max, math.min, math.floor, math.pi
local puff, splash = Stage.puff, Stage.splash
local UP, OUT = Vector3.yAxis, -Vector3.zAxis

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

type Moment = Fight.Moment
export type Place = {
	p: Vector3, -- on the water, under the board
	n: Vector3, -- which way the wall faces there
	up: Vector3, -- up the wall
	board: CFrame,
	me: CFrame,
}

local Surfing = {}
Surfing.LOCK = Surf.RULES.lock -- seconds of the ride until the wave has come in from the left and carries the player
Surfing.SINK = 1.6 -- and how long it takes to die down when the ride is over
Surfing.X = -8 -- where the board then lies, to the side of the lane's middle

-- stylua: ignore
local POSES: { [string]: Doll.Pose } = {
	carve = { hip = V(0.1, 1.75, 0.15), lean = -0.38, side = 0, twist = 0.95, look = 0.1, nod = 0.05, handR = V(1.55, 2.5, -1.7), handL = V(-1.75, 2.9, 1.1), free = 1, footL = V(-0.12, 0.3, 1.35), footR = V(0.12, 0.3, -1.05), rodE = 0.5, rodS = 0.25, toes = 1.15 },
	tuck = { hip = V(0.1, 1.5, 0.25), lean = -0.55, side = 0, twist = 0.95, look = 0.1, nod = 0.1, handR = V(1.4, 2.0, -1.8), handL = V(-1.7, 2.4, 1.1), free = 1, footL = V(-0.12, 0.3, 1.35), footR = V(0.12, 0.3, -1.05), rodE = 0.4, rodS = 0.2, toes = 1.15 },
	grab = { hip = V(0.1, 1.9, 0.2), lean = -0.75, side = 0.1, twist = 0.9, look = 0.2, nod = 0.2, handR = V(1.2, 0.7, -0.9), handL = V(-2.1, 4.1, 0.9), free = 1, footL = V(-0.12, 0.4, 1.3), footR = V(0.12, 0.4, -1.05), rodE = 0.5, rodS = 0.3, toes = 1.15 },
}

-- ---------- the wave ----------
local wave: SeaShape.Wave? = nil
local lockAt = 0 -- on the sea's clock
Surfing.form = nil :: Surf.Form? -- how this ride's wave is built (Show)

-- How high the water stands at a place. 0 where the sea is the flat one.
function Surfing.water(x: number, z: number): number
	if not Sea.ready then
		return 0
	end
	local w = wave
	return if w then SeaShape.around(w, x, z) else SeaShape.height(x, z, Sea.now())
end

-- Every frame from the pull until the fish is out. T: seconds since the ride began, size: 0 to 1.
function Surfing.set(m: Moment, T: number, size: number)
	local now = Sea.now()
	if T < Surfing.LOCK or not wave then
		lockAt = now + max(0, Surfing.LOCK - T)
	end
	local z = -m.r
	local inside = m.deep > Surf.RULES.inside - 12
	local w = {
		z = SeaShape.breakAt(z, m.deep, now - lockAt, Surfing.form),
		t = now,
		lock = lockAt,
		size = size,
		form = Surfing.form,
		rider = z,
		tube = ease(12, 30, m.deep),
		low = if inside then m.low else nil,
		high = if inside then m.top else nil,
	}
	wave = w
	if Sea.ready then
		Sea.ride(w)
	end
end
-- The wave as it was drawn last, for the throw over the lip (Lip).
function Surfing.wave(): SeaShape.Wave?
	return wave
end
local stopClouds: () -> ()
local hideCoins: () -> ()
function Surfing.clear()
	wave = nil
	stopClouds()
	hideCoins()
	if Sea.ready then
		Sea.ride(nil)
		Sea.Wake.hide()
		Sea.Froth.hide()
	end
end

-- A place on the wall: at z along the lane, s up the wall.
local function wall(z: number, s: number): (Vector3, Vector3)
	local w = wave
	if not w or not Sea.ready then
		return V(mix(14, -14, s), 0.1, z), UP
	end
	local x, y, sz, nx, ny, nz = SeaShape.face(w, z - w.z, math.clamp(s, 0, 1))
	return V(x, y, sz), V(nx, ny, nz)
end

-- The water under a place beside the wall, while the wave is still coming in: from the foot up, the first
-- point of the wall that is over x.
local function under(x: number, z: number): (Vector3, Vector3)
	local w = wave :: SeaShape.Wave
	local last: Vector3? = nil
	for i = 0, 15 do
		local sx, sy, sz = SeaShape.skin(w, z - w.z, 15.9 - i * 0.5)
		local p = V(sx, sy, sz)
		if sx <= x then
			if not last then
				break
			end
			local u = clamp01((last.X - x) / max(1e-3, last.X - sx))
			local slope = (p - last) * V(1, 1, 0)
			local n = V(-slope.Y, slope.X, 0)
			if n.Magnitude < 1e-3 then
				return last:Lerp(p, u), UP
			end
			return last:Lerp(p, u), if n.Y < 0 then -n.Unit else n.Unit
		end
		last = p
	end
	return V(x, SeaShape.around(w, x, z), z), UP
end

local function frame(up: Vector3, way: Vector3): CFrame
	local back = -(way - up * way:Dot(up)).Unit
	return CFrame.fromMatrix(Vector3.zero, up:Cross(back).Unit, up)
end

-- Steering counts from the first moment, also while the wave is still coming in. swung: how far to the side the
-- player was when the ride began (Pulls.side).
Surfing.swung = 0
local function aside(z: number, x: number, T: number): number
	return (x - wall(z, 0.55).X + Surfing.swung) * (1 - ease(0, Surfing.LOCK, T))
end

-- m: the moment; T: seconds since the ride began; dying: 0 to 1 once it is over.
function Surfing.place(m: Moment, T: number, dying: number): Place
	local z, air = -m.r, m.air
	local u = if air then clamp01(air / Surf.RULES.air) else 0
	local s = if air then mix(mix(m.s, 0.97, ease(0, 0.15, u)), 0.55, ease(0.1, 1, u)) else m.s
	local p, n = wall(z, s)
	if Sea.ready and T < Surfing.LOCK then
		local goal = p.X + SeaShape.SPEED * max(0, Surfing.LOCK - T)
		p, n = under(mix(0, goal, ease(0, Surfing.LOCK, T)) + aside(z, p.X, T), z)
		p = p:Lerp(wall(z, s), ease(Surfing.LOCK - 0.25, Surfing.LOCK, T))
	elseif not Sea.ready then
		p = V(p.X * ease(0, 0.9, T), p.Y, z)
	end
	if dying > 0 then
		local k = ease(0.35, 1, dying)
		p = p:Lerp(V(Surfing.X, Surfing.water(Surfing.X, z), z), k)
		n = n:Lerp(UP, k).Unit
	end
	local live = 1 - dying
	local right = if Sea.ready then n else V(0.3, 1, 0).Unit
	local flat = (OUT - right * OUT:Dot(right)).Unit
	local up = flat:Cross(-right).Unit -- up the wall, towards the crest
	if up.X > 0 then
		up = -up
	end
	local yaw = if air then 0 else 0.75 * math.clamp(m.climb, -1, 1) * live
	local way = (flat * cos(yaw) + up * sin(yaw)).Unit
	local steep = 1 - clamp01(n.Y)
	local stand = n:Lerp(UP, 0.62 * steep).Unit
	local at = p + n * (1.5 * steep + mix(0.3, 0.14, if steep < 0.02 then 1 else 0))
	local hurt = if m.fell < 1.2 then 1 - m.fell / 1.2 else 0
	local roll = (m.lean * -0.3 + 0.5 * hurt * sin(m.fell * 14)) * live
	local own = frame(stand, way) * CFrame.Angles(0, 0, roll)
	local board, me = own, own
	if air then -- off the lip: up, out over the water, once round
		local g = ease(0, 0.18, u) * (1 - ease(0.8, 0.98, u))
		local keep = 1 - ease(0, 0.2, u) * (1 - ease(0.8, 1, u))
		local high = if Sea.ready then 1.75 else 0.9
		at += V(
			(if Sea.ready then 20 else 0) * sin(PI * u ^ 0.8),
			high * max(0, 31 * air - 23 * air * air),
			0
		)
		own = frame(UP:Lerp(n, keep).Unit, V(way.X * keep, 0, -1).Unit)
		me = own
			* CFrame.fromEulerAnglesYXZ(-0.25 * g, ease(0.08, 0.86, u) * PI * 2, 0.35 * g)
			* CFrame.new(0, 0.25 * g, 0)
		board = own * CFrame.fromEulerAnglesYXZ(-0.35 * g, ease(0.05, 0.88, u) * PI * 2, -0.5 * g)
	end
	return {
		p = at,
		n = n,
		up = up,
		board = CFrame.new(at) * board,
		me = CFrame.new(at) * me,
	}
end

-- ---------- out of the water ----------
-- A camera that got into the wave, or too close to it, is put back in front of its skin: what is under an odd
-- number of its folds is water. In the tube there are two over you, so there it stays.
function Surfing.dry(at: Vector3, need: number): Vector3
	local w = wave
	if not w or not Sea.ready then
		return at
	end
	local q = at.Z - w.z
	local folds, best = 0, math.huge
	local nx, ny = at.X, at.Y
	local ax, ay = SeaShape.skin(w, q, 0)
	for i = 1, 48 do
		local bx, by = SeaShape.skin(w, q, i / 3)
		if (ax > at.X) ~= (bx > at.X) and mix(ay, by, (at.X - ax) / (bx - ax)) > at.Y then
			folds += 1
		end
		local dx, dy = bx - ax, by - ay
		local u = clamp01(((at.X - ax) * dx + (at.Y - ay) * dy) / max(1e-6, dx * dx + dy * dy))
		local x, y = ax + dx * u, ay + dy * u
		local d = (x - at.X) ^ 2 + (y - at.Y) ^ 2
		if d < best then
			best, nx, ny = d, x, y
		end
		ax, ay = bx, by
	end
	local sunk = folds % 2 == 1
	local d = math.sqrt(best)
	local x, y = at.X, at.Y
	if sunk or d < need then
		local k = (if sunk then need else -need) / max(d, 0.01)
		x, y = nx + (nx - x) * k, ny + (ny - y) * k
	end
	return V(x, max(y, SeaShape.around(w, x, at.Z) + 2.5), at.Z)
end

-- ---------- the player ----------
local pose: Doll.Pose = POSES.carve
function Surfing.pose(m: Moment, dt: number): Doll.Pose
	local goal = if m.air or m.fell < 1.2
		then POSES.grab
		elseif m.deep > 12 then POSES.tuck
		else POSES.carve
	pose = Doll.mix(pose, goal, 1 - exp(-13 * dt))
	local p = table.clone(pose)
	p.side += m.lean * 0.12
	return p
end

-- The fish, a shadow on the wall ahead: where it is, which way the wall faces there, and how it turns.
function Surfing.fish(m: Moment, t: number, T: number, dying: number): (Vector3, Vector3)
	local run = if m.dashRun
		then 0.12 * m.dashDir * ease(0, 0.2, 0.7 - abs(m.dashAge + 0.35))
		else 0
	local s = math.clamp(0.62 + 0.13 * sin(t * 1.15 + 0.6) + 0.06 * sin(t * 2.7) + run, 0.16, 0.86)
	local ahead = mix(30, 11, dying) + 3.5 * sin(t * 0.9) + 1.5 * sin(t * 2.3)
	local z = -m.r - ahead
	local p, n = wall(z, s)
	if Sea.ready and T < Surfing.LOCK then
		local goal = p.X + SeaShape.SPEED * (Surfing.LOCK - T)
		p, n = under(mix(0, goal, ease(0, Surfing.LOCK, T)), z)
	end
	if dying > 0 then
		p = p:Lerp(V(Surfing.X + 1, Surfing.water(Surfing.X + 1, z), z), ease(0.35, 1, dying))
		n = n:Lerp(UP, dying).Unit
	end
	return p + n * 0.3, n
end

-- ---------- the camera ----------
-- Behind the player, leaning with the wall, close in the tube, further back in the air. It lags a little, and
-- the horizon stays nearly level. All numbers are the approved film's (ride-kit.js with patch-kit.py, 30 pictures
-- a second).
export type View = { from: Vector3, to: Vector3, up: Vector3, fov: number, shake: number }
local camFrom, camTo, camUp = Vector3.zero, Vector3.zero, UP
local fresh = true
function Surfing.reset()
	fresh, pose = true, POSES.carve
end
local EDGE = 0.38 -- radians off the middle of the picture, which shows 0.58 up and down
function Surfing.view(m: Moment, at: Place, size: number, dt: number): View
	local air = if m.air then sin(PI * clamp01(m.air / Surf.RULES.air)) else 0
	local tk = ease(4, 24, m.deep)
	local climb = math.clamp(m.climb, -1, 1)
	local up = UP:Lerp(at.n, 0.22 * (1 - air)).Unit
	local way = V(-climb * 0.22 + 0.1 * tk, 0.12 * climb - 0.16 * air, -1).Unit
	local mid = at.p + up * 2.6 + V(0, 0, m.r) -- from here on along with the player
	local wantFrom = mid - way * (mix(21, 20, tk) + 5 * air) + up * (4.6 + 2 * air)
	local wantTo = mid + way * 14 + up * 1.2
	if fresh then
		fresh = false
		camFrom, camTo, camUp = wantFrom, wantTo, up
	else
		camFrom = camFrom:Lerp(wantFrom, 1 - exp(-4.5 * dt))
		camTo = camTo:Lerp(wantTo, 1 - exp(-5.6 * dt))
		camUp = camUp:Lerp(up, 1 - exp(-3.8 * dt))
	end
	local from, to = camFrom - V(0, 0, m.r), camTo - V(0, 0, m.r)
	local w = wave
	if w and Sea.ready and air < 0.05 then -- never under the water
		local near, best = nil :: Vector3?, math.huge
		local side = UP
		for i = 0, 10 do
			local q, n = wall(from.Z, i / 10)
			local d = (q - from).Magnitude
			if d < best then
				near, best, side = q, d, n
			end
		end
		if near then
			local d, need = (from - near):Dot(side), 5.5 * size
			if d < need then
				from += side * (need - d)
			end
		end
		from = V(from.X, max(from.Y, SeaShape.around(w, from.X, from.Z) + 2.5), from.Z)
	end
	-- it lags behind a dive after a jump: the player never gets nearer to the picture's edge than this
	local look, him = to - from, at.p + UP * 1.5 - from
	local off = look:Angle(him)
	if off > EDGE then
		to = from + look.Unit:Lerp(him.Unit, 1 - EDGE / off).Unit * look.Magnitude
	end
	return {
		from = from,
		to = to,
		up = UP:Lerp(camUp, 0.22).Unit,
		fov = mix(66, 76, tk),
		shake = 0.05 + 0.1 * tk + 0.5 * max(0, 1 - m.fell / 0.6),
	}
end

-- ---------- water off the board, the trail, the coins ----------
-- Soft spray behind the board and round the fish, as in the film (ride2.js, ride-kit.js). The film's drops fall
-- back at about half the ride's speed, so they fly along with the other half.
local CREST = 130 -- puffs a second off the top of the wave
local clouds: {
	board: ParticleEmitter,
	rail: ParticleEmitter,
	fish: ParticleEmitter,
	crest: ParticleEmitter,
}? =
	nil
-- soft foam standing up from the white water (Sea/Froth), one for each place in its mesh: the wall ahead is seen
-- almost along its face, so what lies flat on it shows too late
local heaps: { ParticleEmitter } = {}
local heapTurn = 0 -- each is put in its place every fourth frame
local HEAPS = 65 -- puffs a second from each
local STANDS = 3.5 -- studs in front of the wall: the white water itself is about that thick
local function cloud(
	puff: Content,
	box: Vector3,
	rate: number,
	life: NumberRange,
	size: NumberSequence,
	along: NumberRange,
	spread: number,
	clear: number
): ParticleEmitter
	local part = Stage.part({ Name = "Cloud", Size = box, Transparency = 1 })
	local e = Instance.new("ParticleEmitter") :: any
	e.TextureContent = puff
	e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	e.EmissionDirection = Enum.NormalId.Front
	e.Rate, e.Lifetime, e.Speed = rate, life, along
	e.SpreadAngle = Vector2.new(spread, spread)
	e.Acceleration = V(0, -12, 0)
	e.Size = size
	e.Transparency = NumberSequence.new(clear, 1)
	e.Color, e.LightInfluence = ColorSequence.new(Color3.fromRGB(238, 244, 250)), 0
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
	e.Enabled = false
	e.Parent = part
	return e
end
local function grow(a: number, b: number, more: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, a, a * more),
		NumberSequenceKeypoint.new(1, b, b * more),
	})
end
local function still()
	local c = clouds
	if c then
		c.board.Enabled, c.rail.Enabled, c.fish.Enabled, c.crest.Enabled =
			false, false, false, false
	end
	for _, e in heaps do
		e.Enabled = false
	end
end
stopClouds = still
local function mist(m: Moment, t: number, T: number, dying: number)
	local c = clouds
	if not c then
		return
	end
	local p, face = wall(-m.r, m.s)
	local hard = 1 + min(1, abs(m.climb)) + (if m.fell < 0.5 then 1 else 0)
	c.board.Enabled, c.fish.Enabled = not m.air, true
	c.rail.Enabled = not m.air and abs(m.climb) > 0.25 -- fine drops off the edge, only in a turn
	local share = Stage.share
	c.rail.Rate = 200 * min(1, abs(m.climb)) * share
	c.board.Rate, c.fish.Rate = 90 * hard * share, (if m.dashRun then 260 else 160) * share
	c.crest.Rate = CREST * share
	local behind = CFrame.new(p + face * 0.8 + V(0, 0, 3.5))
	Stage.move(c.board.Parent :: BasePart, behind)
	Stage.move(c.rail.Parent :: BasePart, behind)
	c.crest.Enabled = T > Surfing.LOCK and m.deep < 4 -- blown off the top of the open wall, not in the tube
	local top = wall(-m.r - 34, 0.97)
	Stage.move(c.crest.Parent :: BasePart, CFrame.new(top + UP))
	local q, n = Surfing.fish(m, t, T, dying)
	Stage.move(c.fish.Parent :: BasePart, CFrame.new(q + n))
end

local function spray(moment: (number) -> Moment, T: number, t: number)
	for i = 0, 59 do -- off the rail, thrown down the wall
		local life = 0.6
		local n = floor(t / life + i / 60)
		local a = t - (n - i / 60) * life
		if a > T then
			continue
		end
		local m = moment(a)
		if m.air or m.part ~= "wave" then
			continue
		end
		local p, face = wall(-m.r, m.s)
		local hard = 0.5 + min(1.4, abs(m.climb) * 1.2) + (if m.fell < 0.5 then 1 else 0)
		local d = rand(i + n * 7)
		local out = face * ((2 + 6 * d) * hard * a)
			+ V(3 * (rand(i * 5 + n) - 0.5), (3 + 4 * d) * hard * a - 13 * a * a, 5 * a)
		local q = p + out
		puff(q.X, q.Y, q.Z + 1.4, (0.14 + 0.34 * rand(i * 9 + n)) * (1 - a / life) * hard)
	end
	local now = moment(0)
	for i = 0, 39 do -- and where the fish cuts through the wall
		local life = 0.55
		local n = floor(t / life + i / 40)
		local a = t - (n - i / 40) * life
		local p, face = Surfing.fish(now, t, T, 0)
		local wild = if now.dashRun then 1.6 else 1
		local w = rand(i + n * 3) * 6.28
		local q = p
			+ face * ((5 + 7 * rand(i * 7 + n)) * wild * a - 15 * a * a)
			+ V(0, cos(w) * 4 * a, sin(w) * 3 * a + 24 * a)
		puff(q.X, q.Y, q.Z, (0.14 + 0.4 * rand(i * 5 + n)) * (1 - a / life) * wild)
	end
end

-- The game's one coin (Kiel, 2027-01-01: "only one coin design in the whole game"): bright ring, orange gold face,
-- and a raised star on both sides. MARK draws the star: another mark is another list of corners.
type Gold = { gold: BasePart, rim: BasePart, mark: BasePart? }
local MARK: { Vector2 } = {}
for i = 0, 9 do
	local w, long = i * PI / 5, if i % 2 == 0 then 0.92 else 0.44
	MARK[i + 1] = Vector2.new(sin(w) * long, cos(w) * long)
end
local MARK_THICK = 0.66
local markMade: BasePart? = nil
local function mark(): BasePart?
	if markMade then
		return markMade:Clone()
	end
	local ok, part = pcall(function(): BasePart
		local mesh = AssetService:CreateEditableMesh()
		assert(mesh, "no memory left")
		local sides = {}
		for side = 1, 2 do
			local x = (if side == 1 then 0.5 else -0.5) * MARK_THICK
			local rim = {}
			for i, c in MARK do
				rim[i] = mesh:AddVertex(V(x, c.Y, c.X))
			end
			sides[side] = { middle = mesh:AddVertex(V(x, 0, 0)), rim = rim }
		end
		local a, b = sides[1], sides[2]
		for i = 1, #MARK do
			local j = i % #MARK + 1
			mesh:AddTriangle(a.middle, a.rim[j], a.rim[i])
			mesh:AddTriangle(b.middle, b.rim[i], b.rim[j])
			mesh:AddTriangle(a.rim[i], a.rim[j], b.rim[j])
			mesh:AddTriangle(a.rim[i], b.rim[j], b.rim[i])
		end
		local q = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
			CollisionFidelity = Enum.CollisionFidelity.Box,
		})
		q.Name, q.Anchored, q.CastShadow, q.DoubleSided = "Mark", true, false, true
		q.CanCollide, q.CanQuery, q.CanTouch = false, false, false
		q.Material = Enum.Material.Neon
		q.Color = Stage.neon(Color3.fromHex("fde51e"))
		return q
	end)
	if not ok then
		return nil -- without mesh permission the coin is plain
	end
	markMade = part
	return part:Clone()
end
local gold: { Gold } = {}
local COINS = 26
function Surfing.build()
	local puff = Sea.puff
	if puff and not (clouds and clouds.board.Parent and clouds.board:IsDescendantOf(workspace)) then
		clouds = {
			board = cloud(
				puff,
				V(2.5, 1, 2),
				300,
				NumberRange.new(0.25, 0.5),
				grow(0.2, 0.55, 0.5),
				NumberRange.new(44, 54), -- gone before it reaches the camera
				16,
				0.62
			),
			rail = cloud(
				puff,
				V(2, 0.6, 2.5),
				320,
				NumberRange.new(0.35, 0.7),
				grow(0.34, 0.5, 0.6),
				NumberRange.new(36, 56),
				24,
				0.15
			),
			fish = cloud(
				puff,
				V(4.5, 1.5, 7),
				280,
				NumberRange.new(0.3, 0.6),
				grow(0.25, 0.7, 0.4),
				NumberRange.new(40, 56),
				26,
				0.55
			),
			crest = cloud(
				puff,
				V(5, 3, 64),
				CREST,
				NumberRange.new(0.5, 0.9),
				grow(0.5, 1.8, 0.6),
				NumberRange.new(34, 50), -- slower than the ride, so it drifts back past the player
				18,
				0.3
			),
		}
		for i = 1, Sea.Froth.BANDS do
			local e = cloud(
				puff,
				Vector3.one,
				HEAPS,
				NumberRange.new(0.5, 0.9),
				grow(3, 7, 0.35),
				NumberRange.new(3, 10), -- away from the wall
				20,
				0.12
			)
			e.EmissionDirection = Enum.NormalId.Top
			heaps[i] = e
		end
	end
	local folder = Stage.folder()
	for i = 1, COINS do
		if not gold[i] or not gold[i].gold.Parent then
			local star = mark()
			if star then
				star.Parent = folder
			end
			gold[i] = {
				mark = star,
				gold = Stage.part({
					Shape = Enum.PartType.Cylinder,
					Size = V(0.5, 2.3, 2.3),
					Color = Stage.neon(Color3.fromHex("f9a90a")),
					Material = Enum.Material.Neon, -- its face is upright, so shade makes it dull
				}),
				rim = Stage.part({
					Shape = Enum.PartType.Cylinder,
					Size = V(0.4, 2.8, 2.8),
					Color = Stage.neon(Color3.fromHex("f7c80c")),
					Material = Enum.Material.Neon,
				}),
			}
		end
	end
end
local function coins(w: Surf.Surf?, r: number, t: number, size: number)
	local used = 0
	if w and size > 0.95 then
		for i = max(1, w.first - 3), #w.coins do
			local c = w.coins[i]
			local ahead = c.r - r
			if ahead > 240 or used >= COINS then
				break
			end
			local since = if c.hit then w.t - c.hit else -1
			if ahead < -8 or since > 0.3 then
				continue
			end
			used += 1
			local p, n = wall(-c.r, c.s)
			local cf = CFrame.new(p + n * (1.9 + max(0, since) * 22))
				* CFrame.Angles(0, t * 3 + i * 0.3, 0)
			Stage.move(gold[used].gold, cf)
			Stage.move(gold[used].rim, cf)
			if gold[used].mark then
				Stage.move(gold[used].mark :: BasePart, cf)
			end
		end
	end
	for i = used + 1, #gold do
		Stage.hide(gold[i].gold)
		Stage.hide(gold[i].rim)
		if gold[i].mark then
			Stage.hide(gold[i].mark :: BasePart)
		end
	end
end

hideCoins = function()
	coins(nil, 0, 0, 0)
end

-- The white water to get past. It lies thin along the lip and the foot at first, then it comes down and up the wall
-- and leaves only the way past; the last of it is there a second before the player is.
local function froth(w: Surf.Surf?, r: number, t: number)
	local bands: { [number]: any } = {}
	if w then
		local used = 0
		for i = max(1, w.foam - 1), #w.foams do
			local f = w.foams[i]
			local ahead = f.r - r
			if ahead > 270 or used >= 5 then
				break
			end
			if ahead + f.long < -25 then
				continue
			end
			used += 1
			local come = ease(250, 130, ahead)
			local seen = ease(270, 225, ahead)
			local function band(side: number, low: number, top: number)
				local lowTurn = if side == 1 then f.turn else 0
				local topTurn = if side == 0 then f.turn else 0
				if max(top - low, top + topTurn - low - lowTurn) < 0.05 then
					return
				end
				local id = i * 2 + side
				bands[id % 10 + 1] = {
					id = id,
					from = f.r,
					long = f.long,
					low = low,
					top = top,
					lowTurn = lowTurn,
					topTurn = topTurn,
					seen = seen,
				}
			end
			if f.split then
				local mid, half = (f.low + f.top) / 2, (f.top - f.low) / 2 * mix(0.3, 1, come)
				band(0, mid - half, mid + half)
			else
				band(0, mix(-0.1, 0, come), mix(0.06, f.low, come))
				band(1, mix(0.94, f.top, come), mix(1.1, 1, come))
			end
		end
	end
	heapTurn += 1
	for i, e in heaps do
		local b = bands[i]
		-- what lies above the player stays in the picture longer
		local gone = if b and b.low > 0.5 then 16 else 4
		e.Enabled = b ~= nil and b.seen > 0.5 and b.from + b.long > r - gone and Sea.ready
		if b and e.Enabled and (i + heapTurn) % 4 == 0 then
			local far, up = b.from + b.long / 2, (b.lowTurn + b.topTurn) / 4
			local foot, n = wall(-far, clamp01(b.low + up))
			local head, m = wall(-far, clamp01(b.top + up))
			local part = e.Parent :: BasePart
			local size = V(max(1, (head - foot).Magnitude - 3), 0.5, b.long * 0.8)
			if (part.Size - size).Magnitude > 1 then
				part.Size = size
			end
			local face = (n + m).Unit
			Stage.move(
				part,
				CFrame.fromMatrix((foot + head) / 2 + face * STANDS, (foot - head).Unit, face)
			)
			e.Rate = HEAPS * Stage.share * math.clamp(size.X * size.Z / 400, 0.3, 1.6)
		end
	end
	if Sea.ready then
		Sea.Froth.draw(Sea.lane(), bands, function(far: number, s: number): (Vector3, Vector3)
			return wall(-far, s)
		end, r, t)
		return
	end
	for _, b in bands do -- flat water: heaps of round foam
		for i = 0, 23 do
			local u, v = rand(i + b.id), rand(i * 7 + b.id)
			local p =
				wall(-(b.from + b.long * u), mix(b.low + b.lowTurn * u, b.top + b.topTurn * u, v))
			puff(p.X, 0.3 + 0.7 * abs(sin(t * 6 + i)), p.Z, 1.1 * b.seen)
		end
	end
end

-- moment(a): the moment a seconds ago. size: of the wave.
function Surfing.draw(
	f: Fight.Fight,
	moment: (number) -> Moment,
	T: number,
	t: number,
	size: number
)
	local m = moment(0)
	coins(f.surf, m.r, t, if T > Surfing.LOCK then size else 0)
	froth(if T > Surfing.LOCK and size > 0.95 then f.surf else nil, m.r, t)
	if T < Surfing.LOCK * 0.5 or size < 0.3 or m.part ~= "wave" then
		still()
	end
	if T < 0 or size < 0.3 then
		if Sea.ready then
			Sea.Wake.hide()
		end
		return
	end
	if T > Surfing.LOCK * 0.5 and clouds then
		mist(m, t, T, 0)
	elseif T > Surfing.LOCK then
		spray(moment, T, t)
	end
	if Sea.ready then
		local trail = {}
		for i = 0, 20 do
			local a = i * 0.07
			if a > T - Surfing.LOCK then
				break
			end
			local q = moment(a)
			if q.air or q.part ~= "wave" then
				break -- nothing is drawn while it flies, and the trail starts anew where it lands
			end
			local p, n = wall(-q.r, q.s)
			table.insert(trail, {
				at = p,
				side = V(0, 0, 1):Cross(n).Unit,
				up = n,
				wide = 0.6 + 3.6 * (i / 20) ^ 0.6,
				age = i / 20,
				far = q.r * 1.6, -- so that the holes in the foam come out a little long, as the film's
			})
		end
		Sea.wake(Sea.lane(), trail)
	else -- on flat water the clear stretch of the tube is two lines of white water
		if m.deep > 12 then
			for i = 0, 35 do
				local z = -m.r - 4 * i + 20 + (t * 30) % 4
				for _, s in { m.low, m.top } do
					local p = wall(z, s)
					puff(p.X + rand(i) - 0.5, 0.3 + 0.6 * abs(sin(t * 7 + i)), z, 0.7)
				end
			end
		end
	end
	-- leaving the lip, landing, falling
	for i = #f.events, max(1, #f.events - 24), -1 do
		local e = f.events[i]
		local a = T - e.t
		if a > 1.2 then
			break
		end
		if a >= 0 and (e.name == "jump" or e.name == "land" or e.name == "bump") then
			local q = moment(0)
			local p = wall(-q.r + a * 40, if e.name == "jump" then 0.95 else q.s)
			splash(p, a, if e.name == "bump" then 3 else 2.2, 31 + i, 60)
		end
	end
end

Surfing.calm = still -- no more spray: the board has left the water

return Surfing
