--!strict
--!native
-- Reeling as a tug-of-war, from the film Kiel approved (tools/mockup/catch/show.js, draw_duel): the body
-- leans against the fish, the rod laid over to the side that is pressed. The line says it all: gold while
-- it wins ground, red while it wears. The rules are in shared/Fight; this is only how it looks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fight = require(ReplicatedStorage.Shared.Fight)
local Doll = require(script.Parent.Doll)
local Num = require(script.Parent.Num)
local POSES = require(script.Parent.Poses)

local clamp01, mix, ease = Num.clamp01, Num.mix, Num.ease
local sin, cos, exp, abs = math.sin, math.cos, math.exp, math.abs

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
local DOCK, DOCK_Y = 247, 4
local GOLD, RED, WHITE = Color3.fromHex("ffc21a"), Color3.fromRGB(255, 59, 42), Color3.new(1, 1, 1)

local function like(base: string, changes: { [string]: any }): Doll.Pose
	local p = table.clone(POSES[base]) :: any
	for k, v in changes do
		p[k] = v
	end
	return p
end
-- stylua: ignore
local SET = like("yank", { hip = V(0, 1.95, 0.4), lean = 0.32, footL = V(-0.75, 0, -0.85), footR = V(0.75, 0, 0.35), handR = V(0.35, 2.75, -1.35), nod = -0.1 })
-- stylua: ignore
local HAUL = like("yank", { hip = V(0, 1.78, 0.85), lean = 0.58, footL = V(-0.8, 0, -1.0), footR = V(0.8, 0, 0.1), handR = V(0.4, 3.0, -0.7), nod = 0.05 })
-- stylua: ignore
local GIVE = like("tug", { hip = V(0, 1.7, -0.4), lean = -0.55, footL = V(-0.7, 0, -0.9), footR = V(0.7, 0, 0.7), nod = 0.35 })

local Tug = {}

local lean, thrash, hot, bend, across, kick, slide, crank, cutT, near =
	0, 0, 0, 0.5, 0, 0, 0, 0, 0, 0
local pose: Doll.Pose = POSES.yank
local mood = ""
local last: { me: CFrame, pose: Doll.Pose, way: Vector3 }? = nil

function Tug.reset()
	lean, thrash, hot, bend, across, kick, slide, crank, cutT, near = 0, 0, 0, 0.5, 0, 0, 0, 0, 0, 0
	pose, mood, last = POSES.yank, "", nil
end

local function go(a: number, b: number, rate: number, dt: number): number
	return mix(a, b, 1 - exp(-rate * dt))
end

-- lost: the fish is gone, so the camera comes back to the player.
function Tug.step(e: Fight.Moment, dt: number, lost: boolean)
	local wild = e.mood == "thrash"
	local hand = if lost or abs(e.steer) < 0.3 then 0 else math.sign(e.steer)
	if e.mood ~= mood then
		mood = e.mood
		kick = if wild then 1 elseif mood == "run" then 0.8 else kick
	end
	kick = math.max(0, kick - dt * 3)
	lean = go(lean, hand * (0.45 + 0.55 * e.pull), 10, dt)
	thrash = go(thrash, if wild then 1 else 0, 12, dt)
	hot = go(hot, if e.wrong then 1 else 0, 12, dt)
	bend =
		go(bend, if wild then (if hand ~= 0 then 0.95 else 0.22) else 0.55 + 0.45 * e.pull, 12, dt)
	across = go(across, if lost then 0 else e.fx, 3.2, dt)
	near = clamp01((Fight.DUEL.from - e.dist) / (Fight.DUEL.from - Fight.DUEL.near))
	slide = go(slide, -0.55 * (1 - e.pull) * (if mood == "run" then 1 else 0.3), 4, dt)
	crank += dt * 12 * e.pull
	cutT = if wild and e.moodAge > 0.06 then cutT + dt else 0
	pose = Doll.mix(pose, Doll.mix(Doll.mix(SET, HAUL, e.pull), GIVE, thrash), 1 - exp(-18 * dt))
end

-- Where the player stands, the pose with both hands placed, and the way of the rod.
function Tug.player(e: Fight.Moment, t: number): (CFrame, Doll.Pose, Vector3)
	local w, L = e.pull, lean
	local pump = sin(crank) * w
	local p = table.clone(pose)
	p.side -= 0.42 * L
	p.twist -= 0.5 * L
	p.look = math.clamp(-0.35 * L + 0.02 * e.fx, -0.8, 0.8)
	p.hip += V(0.55 * L, 0.06 * sin(t * 9) * w - 0.08 * pump, 0.1 * pump)
	p.lean += 0.1 * pump + 0.04 * sin(t * 31) * (w + thrash)
	p.handR += V(1.0 * L, -0.1 * abs(L), 0)
	p.rodS = 1.02 * L
	p.rodE = mix(0.72, 0.42, abs(L)) + 0.35 * thrash * (if abs(e.steer) >= 0.3 then 1 else -0.8)
	local way = V(sin(p.rodS) * cos(p.rodE), sin(p.rodE), -cos(p.rodS) * cos(p.rodE))
	p.handL = p.handR - way * 0.62 + V(-0.25, 0.05 + 0.2 * sin(crank) * w, 0.2 * cos(crank) * w)
	p.free = 1
	local me = CFrame.new(0, DOCK_Y, -DOCK + slide)
		* CFrame.Angles(0, -math.atan2(e.fx, e.dist) * 0.55, 0)
	last = { me = me, pose = p, way = way }
	return me, p, way
end

-- From the last moment of the tug-of-war into whatever comes next. u: 0 to 1.
function Tug.leave(u: number, me: CFrame, p: Doll.Pose, way: Vector3): (CFrame, Doll.Pose, Vector3)
	local a = last
	if not a or u >= 1 then
		return me, p, way
	end
	return a.me:Lerp(me, u), Doll.mix(a.pose, p, u), a.way:Lerp(way, u).Unit
end

-- How far the rod bends, how the line hangs, its colour, how thick, how it shivers.
function Tug.line(e: Fight.Moment, t: number): (number, number, Color3, number, number)
	local w = e.pull
	local strain = clamp01(0.72 * e.T + 0.7 * hot)
	return clamp01(bend + 0.03 * sin(t * 43)),
		if thrash > 0.5 and abs(e.steer) < 0.3 then 1.2 else 0,
		WHITE:Lerp(GOLD, clamp01(w * 1.2) * (1 - hot)):Lerp(RED, strain),
		1 + 0.6 * w + 0.5 * hot,
		sin(t * 70) * 0.14 * strain
end

-- Behind the shoulder, swinging with the fish; when it thrashes, down on the water beside it with the
-- player hanging on beyond. Returns from, to, fov, tilt, shake.
function Tug.view(
	e: Fight.Moment,
	F: Vector3,
	t: number
): (Vector3, Vector3, number, number, number)
	local w = e.pull
	local shake = 0.03 + 0.10 * w + 0.3 * hot + 0.22 * kick
	if cutT > 0 then
		local sg = if F.X > 0 then 1 else -1
		return V(F.X + sg * (13 - cutT * 3), 5.6, F.Z - 13 + cutT * 3),
			V(mix(F.X, 0, 0.4), 3.4, mix(F.Z, -DOCK, 0.4)),
			44,
			0.07 * sg,
			0.16 + 0.3 * kick
	end
	return V(
		4.8 * math.tanh(across / 7),
		DOCK_Y + mix(6.6, 7.6, near),
		-DOCK + mix(10.5, 11.5, near)
	),
		V(across * 0.42, DOCK_Y + mix(2.2, 0.4, near), -DOCK - 14),
		mix(47, 60, near) - 4 * w,
		-0.05 * lean + 0.02 * hot * sin(t * 40),
		shake
end

-- The edge of the screen reddens as the line wears.
function Tug.danger(e: Fight.Moment, t: number): number
	return clamp01(e.T * 1.3 - 0.25) * 0.8 * (0.75 + 0.25 * sin(t * 22)) * ease(0, 0.2, e.T)
end

return Tug
