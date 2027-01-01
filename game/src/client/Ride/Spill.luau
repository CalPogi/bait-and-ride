--!strict
-- The end of a lost ride on the big wave (Kiel, 2027-01-01, on the stiff rider it replaces: "wtf is this animation").
-- The player is thrown off the board and tumbles down the wall, the lip comes down on them, and everything is white
-- water. Behind that white the wave has gone by: they come up next to the floating board on the calm sea, shake the
-- water off and see the fish swim away.
-- In the lane's space, and only where the film's sea runs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fight = require(ReplicatedStorage.Shared.Fight)
local SeaShape = require(ReplicatedStorage.Shared.SeaShape)
local Sea = require(script.Parent.Parent.Sea)
local Doll = require(script.Parent.Doll)
local Num = require(script.Parent.Num)
local POSES = require(script.Parent.Poses)
local Props = require(script.Parent.Props)
local Stage = require(script.Parent.Stage)
local Surfing = require(script.Parent.Surfing)

local clamp01, mix, ease, rand = Num.clamp01, Num.mix, Num.ease, Num.rand
local sin, cos, exp, max, PI = math.sin, math.cos, math.exp, math.max, math.pi
local puff, splash = Stage.puff, Stage.splash
local UP = Vector3.yAxis

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

type View = { from: Vector3, to: Vector3, up: Vector3, fov: number }
-- How things stood in the last frame of the ride.
export type Start = {
	me: CFrame,
	board: CFrame,
	pose: Doll.Pose,
	moment: Fight.Moment,
	at: number, -- seconds into the ride
	view: View,
}

local Spill = {}
local WHITE, RISE = 1.0, 1.45 -- the picture is all white; the head comes up
local LEAPS = { 2.35, 3.25 } -- the fish jumps on its way out
Spill.words, Spill.finish = 1.9, 4.7 -- when the screen says what happened, and when it is over

-- stylua: ignore
local LIMP: { Doll.Pose } = { -- in turns while tumbling
	{ hip = V(0, 2.2, 0), lean = 0.5, side = 0.3, twist = 0.3, look = 0.2, nod = 0.4, handR = V(2.3, 4.6, 0.5), handL = V(-2.2, 3.9, 0.9), free = 1, footL = V(-0.9, 0.5, -0.9), footR = V(0.9, 0.1, 0.9), rodE = 1, rodS = 0.5, toes = 0 },
	{ hip = V(0, 2.2, 0), lean = -0.6, side = -0.3, twist = -0.4, look = -0.2, nod = -0.3, handR = V(1.7, 2.2, -1.9), handL = V(-2.3, 4.8, -0.3), free = 1, footL = V(-0.7, 0.9, 0.8), footR = V(0.9, 0.8, -0.8), rodE = 1, rodS = 0.5, toes = 0 },
}
-- stylua: ignore
local SWIM: Doll.Pose = { hip = V(0, 2.1, 0.1), lean = -0.12, side = 0, twist = 0, look = 0, nod = 0.1, handR = V(1.7, 3.5, -0.9), handL = V(-1.7, 3.75, -0.7), free = 1, footL = V(-0.5, 0.3, 0.2), footR = V(0.5, 0.1, -0.2), rodE = 1, rodS = 0.5, toes = 0 }

Spill.under, Spill.rise, Spill.leaps = WHITE, RISE, LEAPS -- for the sounds (Show)

local start: Start
local cloud: ParticleEmitter? = nil
local calm = false

local function foam(on: boolean, at: Vector3)
	local c, puffs = cloud, Sea.puff
	if not on or not puffs then
		if c then
			c.Enabled = false
		end
		return
	end
	if not c or not c:IsDescendantOf(workspace) then
		local part = Stage.part({ Name = "Cloud", Size = V(16, 9, 16), Transparency = 1 })
		local e = Instance.new("ParticleEmitter") :: any
		e.TextureContent = puffs
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = Enum.NormalId.Top
		e.Lifetime, e.Speed = NumberRange.new(0.5, 0.9), NumberRange.new(4, 16)
		e.Size = NumberSequence.new(5, 13)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(0.25, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Color, e.LightInfluence = ColorSequence.new(Color3.fromRGB(240, 245, 250)), 0
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
		e.Parent = part
		cloud, c = e, e
	end
	local e = c :: ParticleEmitter
	Stage.move(e.Parent :: BasePart, CFrame.new(at))
	e.Rate = 150 * Stage.share
	e.Enabled = true
end

function Spill.begin(s: Start)
	start, calm = s, false
	Surfing.calm()
	Sea.Wake.hide()
end

-- How white the whole screen is.
function Spill.white(e: number): number
	-- from 0.56 s on: after that the camera sees the straight edge between two waters behind the broken wave
	return ease(WHITE - 0.44, WHITE - 0.16, e) * (1 - ease(WHITE + 0.12, WHITE + 0.75, e))
end

-- Without the swell: the middle of the body while it falls, then where the feet are in the water.
local function gone(e: number): number
	return Fight.SPEED * (1 - exp(-1.5 * e)) / 1.5
end
local function rest(): (number, number)
	return Surfing.X, start.me.Z - gone(WHITE)
end
function Spill.at(e: number): Vector3
	local x, z = rest()
	if e > WHITE then
		return V(x, 0, z)
	end
	return V(mix(start.me.X, x, e / WHITE), start.me.Y, start.me.Z - gone(e))
end

local function fall(e: number, d: Doll.Doll): View
	local m = table.clone(start.moment)
	-- the wave keeps its speed and the player does not: the break goes by, and its lip comes down over them
	m.deep = mix(m.deep, 36, ease(0, 0.55, e))
	local p0 = start.me * V(0, 2.6 * d.k, 0)
	local z = p0.Z - gone(e)
	m.r = -z + 26 * e * e
	m.air, m.dashRun = nil, false
	Surfing.set(m, start.at + e, 1)
	local w = Surfing.wave() :: SeaShape.Wave
	local out = start.me.UpVector * V(1, 0, 0)
	local x = p0.X + (9 + 6 * out.X) * (1 - exp(-2.2 * e))
	local wet = SeaShape.around(w, x, z)
	local y = max(wet + 0.4, p0.Y + 15 * e - 34 * e * e)
	local mid = V(x, y, z)

	-- over the nose, a turn and a half, arms and legs anywhere
	local roll = -PI * 2.6 * (1 - exp(-1.9 * e))
	local turn = CFrame.fromEulerAnglesYXZ(roll, 0.9 * sin(e * 4), 0.5 * sin(e * 6.5))
	local flail = 0.5 - 0.5 * cos(e * 13)
	local pose = Doll.mix(start.pose, Doll.mix(LIMP[1], LIMP[2], flail), ease(0, 0.16, e))
	local was = start.me.Rotation
	d:put(CFrame.new(mid) * was * turn * CFrame.new(0, -2.6 * d.k, 0), pose)
	Props.hideRod()
	Props.line(nil, Vector3.zero, 0)
	-- the board shoots away up the wall, spinning
	local b = start.board.Position
	Props.board(
		CFrame.new(b.X - 7 * e, max(wet, b.Y + 27 * e - 30 * e * e), b.Z - gone(e) * 0.93 - 9 * e)
			* start.board.Rotation
			* CFrame.fromEulerAnglesYXZ(5.5 * e, 7 * e, 3 * e)
	)

	splash(start.me.Position - V(0, 0, gone(e) * 0.6), e, 3.2, 11, 60)
	local near = ease(0.45, 0.95, e) -- not before the throw has been seen
	for i = 1, 60 do -- white water closes in from all sides
		local a, h = rand(i * 3) * 6.28 + e * 3, rand(i * 7)
		local far = mix(15, 2.5, near) * (0.6 + 0.8 * rand(i * 11))
		puff(
			mid.X + cos(a) * far,
			mid.Y + (h * 9 - 3) * (1.3 - near * 0.6),
			mid.Z + sin(a) * far,
			(0.25 + 0.7 * rand(i * 5)) * near
		)
	end
	foam(e > 0.6, mid + V(0, 1, -2))

	local view = start.view
	local along = V(0, 0, -gone(e))
	local back = ease(0, WHITE, e)
	local from = view.from + along + V(3, 1.5, 4) * back
	from = Surfing.dry(from, 4)
	local big = 0.25 + 0.5 * back
	from += V(sin(e * 61), sin(e * 73 + 1), sin(e * 53 + 2) * 0.5) * big
	return {
		from = from,
		to = (view.to + along):Lerp(mid, ease(0, 0.3, e)),
		up = view.up:Lerp(UP, back).Unit,
		fov = mix(view.fov, 62, back),
	}
end

local function float(e: number, d: Doll.Doll): View
	if not calm then
		calm = true
		Surfing.clear()
	end
	foam(false, Vector3.zero)
	local x, z = rest()
	local now = Sea.now()
	local function wet(px: number, pz: number): number
		return SeaShape.height(px, pz, now)
	end
	local a = e - RISE
	-- up like a cork, then it bobs
	local deep = -3.5 * d.k
		- 4 * (1 - ease(-0.25, 0.3, a))
		+ (if a > 0 then 0.9 * exp(-3 * a) * sin(a * 7) else 0)
		+ 0.12 * sin(e * 2.3)
	local pose = table.clone(SWIM)
	local shake = ease(0.35, 0.5, a) * (1 - ease(0.95, 1.15, a)) -- shakes the water off
	local sad = ease(2.1, 2.7, a) -- and lets the head hang
	pose.look = 0.75 * shake * sin(a * 27)
	pose.nod = mix(mix(0.45, 0.1, ease(0.2, 0.9, a)), -0.45, sad)
	pose.lean -= 0.12 * sad
	pose.handR += V(0.35 * cos(e * 4.2), 0.12 * sin(e * 4.2), 0.35 * sin(e * 4.2)) * (1 - 0.6 * sad)
	pose.footL += V(0, 0.3 * sin(e * 6), 0.5 * cos(e * 6))
	pose.footR -= V(0, 0.3 * sin(e * 6), 0.5 * cos(e * 6))
	local me = CFrame.new(x, wet(x, z) + deep, z) * CFrame.Angles(0, -0.15, 0.05 * sin(e * 1.9))
	d:put(me, pose)
	Props.hideRod()
	Props.line(nil, Vector3.zero, 0)
	-- the left hand lies on the board
	local bx, bz = x - 2.7 * d.k, z - 1.2
	Props.board(
		CFrame.new(bx, wet(bx, bz) + 0.25 - 0.1 * sad, bz)
			* CFrame.fromEulerAnglesYXZ(0.05 * sin(e * 2), 0.25, 0.07 * sin(e * 2.6) + 0.06)
	)
	splash(V(x, wet(x, z), z), a + 0.12, 1.5, 5, 46)

	-- what the wave left behind: foam that drifts apart and goes
	local left = 1 - ease(1.6, 4.4, e)
	for i = 1, 64 do
		local w, far = rand(i * 3) * 6.28, 2.6 + 15 * rand(i * 7) + 1.1 * (e - WHITE)
		local px, pz = x + cos(w) * far, z + sin(w) * far
		puff(px, wet(px, pz) + 0.05, pz, (0.25 + 0.6 * rand(i * 5)) * left)
	end

	-- the fish is off, out to sea, and jumps twice
	local s = e - RISE
	local function path(at: number): Vector3
		local u = at - RISE
		return V(x + 5 + 3.5 * sin(u * 1.7), 0, z - 15 - 21 * max(0, u))
	end
	local q = path(e)
	Props.smudge(
		if s > 0 then V(q.X, wet(q.X, q.Z) + 0.35, q.Z) else nil,
		0.35 * cos(s * 1.7),
		4.2,
		0.9 * ease(0, 0.4, s) * (1 - ease(2.2, 3.1, s)),
		e,
		UP
	)
	for i = 1, 16 do -- its wake
		local old = i * 0.05
		if s > old then
			local r = path(e - old)
			local side = (if i % 2 == 0 then 1 else -1) * old * 3
			puff(r.X + side, wet(r.X, r.Z) + 0.1, r.Z, 0.45 * (1 - old))
		end
	end
	for i, at in LEAPS do
		local r = path(at)
		splash(V(r.X, wet(r.X, r.Z), r.Z), e - at, 2.6, 40 + i, 50)
	end

	-- low over the water, slowly round from behind the player to the side; the fish stays in the picture
	local u = ease(WHITE, Spill.finish, e)
	local way = mix(0.45, 0.95, u)
	local from = V(x + sin(way) * 13, 0, z + cos(way) * 13)
	from = V(from.X, max(wet(from.X, from.Z), wet(x, z)) + mix(4.6, 3.4, u), from.Z)
	return {
		from = from,
		to = V(x - 0.5, wet(x, z) + 2.3, z - mix(4, 2, u)),
		up = UP,
		fov = 58,
	}
end

-- One frame, e seconds after the last heart. Returns the camera.
function Spill.draw(e: number, d: Doll.Doll): View
	return if e < WHITE then fall(e, d) else float(e, d)
end

function Spill.clear()
	foam(false, Vector3.zero)
end

return Spill
