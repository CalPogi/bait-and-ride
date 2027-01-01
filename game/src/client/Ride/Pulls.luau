--!strict
--!native
-- How the fish takes the player off the dock: five ways, from the film Kiel approved
-- (tools/mockup/catch/show.js, from LULL to draw_drag). Nobody jumps: every move follows the line.
-- First it goes quiet and the player creeps to the edge; then the fish bolts, and in the end the player
-- stands on the board behind it. What happens is a sum of `s`, seconds since the fish was at the island;
-- only the chips, the dust and the drops have a life of their own.
--
-- Space: the lane's (see Stage). e: seconds since the fish bolted, as in the film.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fight = require(ReplicatedStorage.Shared.Fight)
local Sea = require(script.Parent.Parent.Sea)
local Doll = require(script.Parent.Doll)
local Num = require(script.Parent.Num)
local POSES = require(script.Parent.Poses)
local Stage = require(script.Parent.Stage)

local clamp01, mix, ease, curve = Num.clamp01, Num.mix, Num.ease, Num.curve
local puff, ring = Stage.puff, Stage.ring
local sin, cos, exp, abs, min, max, PI =
	math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.pi

type Pose = Doll.Pose
export type View = { from: Vector3, to: Vector3, fov: number, tilt: number, shake: number }

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local DOCK, DOCK_Y = 247, 4
local LULL, PEEK, BACK = 2.0, -4.1, -5.6 -- the quiet part; how far from the edge the player stands in it
local TAUT, TUGS = 0.36, { 0.36, 0.82 } -- the line snaps tight; the heels lose ground
local OFF, CATCH, SLIPS, EDGE = 1.28, 1.50, { 2.35, 2.78 }, 3.1 -- over the edge, a hand on the post
local GAP, AHEAD = 24, 28 -- the fish from the player, on the dock and when the ride begins
local POST = V(-8.2, 5.75, -249.9) -- the corner post of every dock

-- ---------- poses ----------
local function like(base: string, changes: { [string]: any }): Pose
	local p = table.clone(POSES[base]) :: any
	for k, v in changes do
		p[k] = v
	end
	return p
end
-- stylua: ignore
local P: { [string]: Pose } = {
	reel = like("yank", { lean = 0.45 }),
	flail = like("slack", { hip = V(0, 1.85, 0.95), lean = 0.72, twist = 0.25, nod = -0.25, handR = V(1.5, 4.5, -0.2), handL = V(-2.2, 4.3, 0.5), rodE = 1.75, rodS = 0.35 }),
	save = like("slack", { hip = V(0, 1.45, 0.2), lean = -0.35, twist = -0.2, nod = 0.25, handR = V(1.2, 3.1, -1.5), handL = V(-2.3, 3.1, -0.4), rodE = 0.75, rodS = 0.2, footL = V(-0.75, 0, -0.7), footR = V(0.8, 0, 0.8) }),
	creep = like("wait", { hip = V(0, 1.85, -0.2), lean = -0.42, twist = -0.1, nod = -0.12, handR = V(0.6, 2.5, -1.75), rodE = 0.42, footL = V(-0.5, 0, -0.5), footR = V(0.5, 0, 0.5) }),
	shock = like("flinch", { hip = V(0, 1.55, 0.5), lean = 0.4, nod = 0.1, handR = V(0.7, 3.1, -1.2), handL = V(-2.1, 2.9, -0.5), rodE = 0.9 }),
	dig = like("yank", { hip = V(0, 1.25, 1.55), lean = 0.92, nod = -0.35, handR = V(0.3, 2.6, -0.75), footL = V(-0.75, 0.05, -1.05), footR = V(0.75, 0.05, -0.6), rodE = 0.95 }),
	jerk = like("tug", { hip = V(0, 1.6, -0.1), lean = -0.5, nod = 0.55, handR = V(0.3, 2.7, -2.4), footL = V(-0.7, 0.05, -0.5), footR = V(0.7, 0.05, 0.35), rodE = 0.45 }),
	fall = like("tug", { hip = V(0, 2.1, -0.1), lean = -0.7, nod = 0.7, handR = V(0.6, 3.2, -2.6), handL = V(-2.3, 4.2, 1.0), free = 1, footL = V(-0.5, 0.5, 0.5), footR = V(0.5, 0.1, 0.7), rodE = 0.4 }),
	hang = like("tug", { hip = V(0, 2.3, 0), lean = 0, twist = 0, nod = 0.1, handR = V(3.15, 4.15, 0), handL = V(-3.15, 4.15, 0), free = 1, footL = V(-0.5, 0.2, 0.1), footR = V(0.55, 0.1, 0.1), rodE = 0.2, rodS = 1.5 }),
	reach = like("tug", { hip = V(0, 2.0, -0.1), lean = -0.75, twist = 0.35, nod = 0.2, handR = V(0.6, 3.2, -2.6), handL = V(-2.6, 3.9, 1.4), free = 1, footL = V(-0.5, 0.5, 0.7), footR = V(0.5, 0.1, 1.0), rodE = 0.3 }),
	fly = like("tug", { hip = V(0, 2.3, 0), lean = -0.1, nod = 1.35, handR = V(0.45, 5.75, -0.5), footL = V(-0.45, 0.25, 0.35), footR = V(0.5, 0.1, 0.1), rodE = 1.35, rodS = 0 }),
	belly = like("tug", { hip = V(0, 2.3, 0), lean = -0.1, nod = 1.5, handR = V(0.5, 5.7, -0.25), footL = V(-0.55, 0.2, 0.35), footR = V(0.55, 0.2, 0.2), rodE = 1.35, rodS = 0 }),
	sprint = like("tug", { hip = V(0, 2.2, 0.1), lean = -0.12, nod = 0.05, handR = V(0.35, 3.5, -2.9), footL = V(-0.45, 0.05, 0), footR = V(0.45, 0.05, 0), rodE = 0.35 }),
	kneel = like("coil", { hip = V(0, 1.05, 0.25), lean = -0.25, nod = 0.3, handR = V(0.35, 2.6, -2.1), free = 0, handL = V(0, 0, 0), rodE = 0.35, footL = V(-0.45, 0.22, 0.5), footR = V(0.45, 0.22, -0.55) }),
	wild = like("slam", { hip = V(0.05, 1.4, 0.5), lean = 0.5, twist = 0.3, handR = V(0.6, 3.2, -1.6), handL = V(-2.2, 4.1, 0.2), rodE = 0.4 }),
}
local blend = Doll.mix

-- ---------- one way off the dock ----------
type Pull = {
	name: string,
	rip: number, -- when the dock is behind them
	tugs: { number },
	hip: (e: number) -> Vector3, -- on the dock, for a player of the film's size
	pitch: (e: number) -> number, -- 0 upright, -1.5 flat on the face
	yaw: (e: number) -> number,
	roll: ((e: number) -> number)?,
	side: ((e: number) -> number)?, -- where the fish runs meanwhile
	near: ((e: number) -> number)?,
	fly: { T: number, D: number, H: number }, -- through the air: how long, how far, how high
	wet: { T: number, n: number, H: number, run: boolean? }, -- over the water: how long, how many skips
	marks: number, -- until when the heels scrape
	left: boolean?, -- filmed from the left
	post: boolean?,
	pose: (p: Pose, e: number, tug: number, kick: number) -> Pose,
	view: (e: number, h: Vector3, tug: number) -> View?,
	wood: (e: number, h: Vector3, hit: (number) -> boolean) -> (),
}

local now: Pull
local k = 1 -- how much larger than the film's figure the player is
local RIP, WET, SCOOP, UP, RIDE = 0, 0, 0, 0, 0 -- leaves the dock, hits the water, is on the board, stands, rides
local START = Vector3.zero

local function steps(list: { number }, e: number, each: (number) -> number): number
	local sum = 0
	for _, x in list do
		if e > x then
			sum += each(e - x)
		end
	end
	return sum
end

-- Chips of wood, dust, and drops of water.
type Bit = { kind: number, p: Vector3, v: Vector3, a: number, life: number, s: number, w: Vector3 }
local bits: { Bit } = {}
local luck = Random.new()
local function rr(): number
	return luck:NextNumber()
end
local MOST = 420
local function drop(p: Vector3, v: Vector3, size: number, life: number)
	if #bits < MOST then
		table.insert(
			bits,
			{ kind = 0, p = p, v = v, a = 0, life = life, s = size, w = Vector3.zero }
		)
	end
end
local function grind(p: Vector3, hard: boolean, dusty: number?)
	for _ = 1, if hard then 5 else 2 do
		table.insert(bits, {
			kind = 1,
			p = p,
			v = V(7 * (rr() - 0.5), 2 + (if hard then 8 else 4) * rr(), -3 - 8 * rr()),
			a = 0,
			life = 0.5 + 0.4 * rr(),
			s = 0.7 + 0.9 * rr(),
			w = V(rr() * 9, rr() * 9, rr() * 9),
		})
	end
	for _ = 1, (if hard then 2 else 1) * (dusty or 1) do
		table.insert(bits, {
			kind = 2,
			p = p + V(rr() - 0.5, 0.1, rr() - 0.5),
			v = V(3 * (rr() - 0.5), 1 + 1.6 * rr(), 1.5 - 4 * rr()),
			a = 0,
			life = 0.45 + 0.3 * rr(),
			s = 0.25 + 0.35 * rr(),
			w = Vector3.zero,
		})
	end
end
local function burst(p: Vector3, big: number, n: number)
	local root = math.sqrt(big)
	for _ = 1, n do
		local w, o = rr() * 2 * PI, (2 + 9 * rr()) * big
		drop(
			V(p.X + cos(w) * big * rr() * 2, 0.1, p.Z + sin(w) * big * rr() * 2),
			V(cos(w) * o, (9 + 17 * rr()) * root, sin(w) * o),
			(0.14 + 0.5 * rr() ^ 2.5) * root,
			0.7 + 0.6 * rr()
		)
	end
end
local function planks(p: Vector3, hard: boolean)
	for _, s in { -0.75, 0.75 } do
		grind(V(p.X + s, DOCK_Y + 0.15, p.Z - 0.95), hard)
	end
end

-- ---------- the hand on the post ----------
-- The body whips round it like a pendulum, then hangs stretched between post and fish while the grip goes
-- from elbow to wrist to fingertips.
local function swing(e: number): number -- how far the legs fly out towards the fish
	local a = e - CATCH
	if a < 0 then
		return 0.3 * ease(OFF, CATCH, e)
	end
	return 0.32 * ease(CATCH, CATCH + 0.5, e)
		+ 0.1
		+ 1.3 * exp(-a * 3.6) * sin(a * 9.5 + 0.14)
		+ steps(SLIPS, e, function(x)
			return 0.62 * exp(-x * 5) * sin(x * 13)
		end)
		+ 0.5 * ease(3.22 - 0.36, 3.22, e)
end
local ARM = {
	{ 0, 1.25 },
	{ CATCH, 1.25 },
	{ CATCH + 0.12, 1.5 },
	{ SLIPS[1], 1.5 },
	{ SLIPS[1] + 0.08, 1.72 },
	{ SLIPS[2], 1.74 },
	{ SLIPS[2] + 0.08, 1.9 },
	{ 9, 1.93 },
}
-- The dock gives with the post: pulled after the hand, it shudders at every jerk and springs back.
local LETS_GO = 3.22
local function postLean(e: number): number
	if e < CATCH then
		return 0
	elseif e > LETS_GO then
		return 0.2 * exp((LETS_GO - e) * 3) * cos((e - LETS_GO) * 27)
	end
	local function wobble(x: number, much: number): number
		return if e > x then much * exp((x - e) * 4.5) * sin((e - x) * 24) else 0
	end
	return 0.13 * ease(CATCH, CATCH + 0.1, e)
		+ wobble(CATCH, 0.08)
		+ wobble(SLIPS[1], 0.07)
		+ wobble(SLIPS[2], 0.07)
		+ 0.07 * ease(LETS_GO - 0.35, LETS_GO, e)
end
local function gripAt(e: number): Vector3
	local slipped = 0
	for _, x in SLIPS do
		slipped += 0.3 * ease(x, x + 0.08, e)
	end
	return POST + V(-0.15, -0.05 - 0.25 * slipped, 0.42 - 1.5 * slipped - postLean(e) * 2.1)
end
local YAW = 1.4
local function hangAt(e: number): Vector3
	local turn = CFrame.fromEulerAnglesYXZ(0, YAW, swing(e) * ease(OFF, CATCH, e))
	local sag = curve({ { 0, 0.1 }, { CATCH, 0.1 }, { CATCH + 0.5, 0.22 }, { 9, 0.12 } }, e)
	local shoulder = gripAt(e) + V(0.25, -sag, -1).Unit * curve(ARM, e) * k
	return shoulder - turn * (V(-1.2, 1.72, 0) * k) + V(0, 0.03 * sin(e * 43), 0)
end
local SLID = {
	{ 0, PEEK },
	{ TAUT, PEEK },
	{ TAUT + 0.10, PEEK + 1.5 },
	{ TUGS[2], PEEK + 2.7 },
	{ TUGS[2] + 0.1, PEEK + 4.2 },
	{ OFF - 0.12, EDGE - 0.9 },
	{ OFF, EDGE },
	{ 9, EDGE },
}

-- ---------- helpers for the poses and the cameras ----------
local function flail(p: Pose, much: number, kick: number): Pose
	p = table.clone(p)
	p.footL += V(-0.2 * much * kick, 0.25 * much * max(0, kick), 0.55 * kick)
	p.footR += V(-0.2 * much * kick, 0.25 * much * max(0, -kick), -0.55 * kick)
	return p
end
local function stagger(p: Pose, e: number, tug: number): Pose
	p = blend(p, P.dig, ease(TAUT + 0.08, TAUT + 0.26, e))
	return blend(p, P.jerk, if e > TAUT then clamp01(tug * 1.1) else 0)
end
local function view(from: Vector3, to: Vector3, fov: number, tilt: number, shake: number): View
	return { from = from, to = to, fov = fov, tilt = tilt, shake = shake }
end
local function beside(h: Vector3, tug: number, x: number, y: number, z: number): View
	return view(V(x, y, z), V(h.X * 0.6, h.Y * 0.55 + 2.2, h.Z - 4.5), 50, -0.04, 0.05 + 0.25 * tug)
end

-- ---------- running for it: when each foot lands, how far out, which foot ----------
local RUN = {
	{ 0, PEEK },
	{ TAUT, PEEK },
	{ TAUT + 0.1, -3.1 },
	{ 0.62, -2.3 },
	{ 0.76, -1.5 },
	{ 0.96, -0.5 },
	{ 1.06, 0.1 },
	{ 1.22, 1.6 },
	{ 1.37, 3.2 },
	{ 1.5, 5.0 },
	{ 1.62, 7.2 },
	{ 9, 7.2 },
}
type Step = { t: number, d: number, s: number }
local FALLS: { Step } = {
	{ t = 0, d = PEEK - 0.4, s = 1 },
	{ t = 0, d = PEEK + 0.4, s = -1 },
	{ t = 0.5, d = -2.1, s = 1 },
	{ t = 0.64, d = -1.3, s = -1 },
	{ t = 0.76, d = -0.3, s = 1 },
	{ t = 0.80, d = -0.7, s = -1 },
	{ t = 1.06, d = 1.3, s = 1 },
	{ t = 1.21, d = 2.7, s = -1 },
	{ t = 1.36, d = 3.9, s = 1 },
	{ t = 1.5, d = 6.4, s = -1 }, -- these two come down on nothing
	{ t = 1.63, d = 8.6, s = 1 },
}
local function bob(e: number): number
	local i = 1
	while FALLS[i + 1] and FALLS[i + 1].t <= e do
		i += 1
	end
	local a, b = FALLS[i], FALLS[i + 1]
	return if i < 3
			or not b
			or e > 1.46
		then 0
		else 0.26 * sin(PI * clamp01((e - a.t) / (b.t - a.t)))
end
-- A planted foot stays where it is; the other swings past it, knee high.
local function footAt(e: number, s: number): Vector3
	local a, b: Step?
	a = FALLS[if s > 0 then 1 else 2]
	for _, q in FALLS do
		if q.s == s then
			if q.t <= e then
				a = q
			elseif not b then
				b = q
			end
		end
	end
	local d, y = a.d, 0
	if b then
		local go = max(a.t + 0.02, b.t - min(0.24, (b.t - a.t) * 0.72))
		local u = clamp01((e - go) / (b.t - go))
		if a.t > 0.7 and a.t < 0.9 then -- while braking both plough
			d += curve(RUN, math.clamp(e, 0.78, 0.97)) - curve(RUN, 0.78)
		end
		d = mix(d, b.d, ease(0, 1, u))
		y = 1.35 * sin(PI * u ^ 0.8)
	end
	return V(s * 0.5, DOCK_Y + y, -DOCK - d)
end
local function racing(p: Pose, a: number, much: number): Pose -- legs running on nothing
	p = table.clone(p)
	p.footL = V(-0.45, 0.15 + 1.25 * much * max(0, sin(a)), 1.35 * much * cos(a))
	p.footR = V(0.45, 0.15 + 1.25 * much * max(0, -sin(a)), -1.35 * much * cos(a))
	return p
end

local BELLY = {
	{ 0, PEEK },
	{ TAUT, PEEK },
	{ TAUT + 0.26, PEEK + 2.2 },
	{ 0.85, PEEK + 2.9 },
	{ 0.97, PEEK + 4.6 },
	{ 1.25, PEEK + 5.4 },
	{ 1.4, EDGE - 0.4 },
	{ 1.62, EDGE + 1.5 },
}
local WHIP_X = {
	{ 0, 0 },
	{ TAUT, 0 },
	{ TAUT + 0.12, -1.1 },
	{ 0.72, -4.3 },
	{ 0.94, -4.9 },
	{ 1.08, -3.4 },
	{ 1.34, 4.2 },
	{ 1.52, 5.0 },
	{ 1.66, 4.2 },
	{ 2.02, 0.6 },
}
local WHIP_OUT = {
	{ 0, PEEK },
	{ TAUT, PEEK },
	{ 0.94, PEEK + 1.2 },
	{ 1.34, PEEK + 2.8 },
	{ 1.55, PEEK + 3.4 },
	{ 1.82, EDGE - 0.4 },
	{ 2.02, EDGE + 1.6 },
}
local RUN_TIP = {
	{ 0, 0 },
	{ TAUT, 0 },
	{ TAUT + 0.1, 0.5 },
	{ 0.6, 0.38 },
	{ 0.74, 0.45 },
	{ 0.84, -0.28 },
	{ 0.94, -0.2 },
	{ 1.06, 0.4 },
	{ 1.22, 0.62 },
	{ 1.45, 0.74 },
	{ 1.6, 0.5 },
}
local GLANCE = { -- at the hand, at the fish, at the hand
	{ CATCH, 0 },
	{ CATCH + 0.3, 0 },
	{ CATCH + 0.42, 0.85 },
	{ SLIPS[1] + 0.1, 0.85 },
	{ SLIPS[1] + 0.22, -0.8 },
	{ SLIPS[2] - 0.02, -0.8 },
	{ SLIPS[2] + 0.1, 0.85 },
	{ 3.0, 0.85 },
	{ 3.1, 0 },
	{ 9, 0 },
}

local function zero(): number
	return 0
end

local PULLS: { Pull } = {
	{ -- dragged past the corner post, hooks it with one arm: dead stop, then the grip goes in three jerks
		name = "Grabs the post",
		rip = 3.22,
		tugs = { TUGS[1], TUGS[2], CATCH, SLIPS[1], SLIPS[2] },
		marks = OFF - 0.06,
		post = true,
		left = true,
		hip = function(e)
			local on = V(-6.4 * ease(0.55, OFF, e), DOCK_Y + 2.3, -DOCK - curve(SLID, e))
			if e < OFF then
				return on
			end
			local u = ease(OFF, CATCH, e)
			return on:Lerp(hangAt(e), u) + V(0, 1.1 * sin(u * PI), 0)
		end,
		pitch = function(e)
			return -0.5 * ease(OFF - 0.14, OFF + 0.04, e) * (1 - ease(OFF + 0.06, CATCH, e))
		end,
		yaw = function(e)
			return YAW * ease(OFF, CATCH, e)
		end,
		roll = function(e)
			return swing(e) * ease(OFF, CATCH, e)
		end,
		fly = { T = 0.46, D = 21, H = 0.9 },
		wet = { T = 0.72, n = 3, H = 2.2 },
		pose = function(p, e, tug)
			p = stagger(p, e, if e < OFF then tug else 0)
			p = blend(p, P.reach, ease(OFF - 0.2, OFF + 0.02, e))
			p = blend(p, P.hang, ease(OFF + 0.08, CATCH, e))
			if e > CATCH and e < 3.32 then -- the legs come after the body, and paddle for a foothold that is not there
				p = table.clone(p)
				local lag = math.clamp(swing(e - 0.07) - swing(e), -0.5, 0.5)
				local pad = ease(CATCH + 0.5, CATCH + 0.7, e) * (1 - ease(2.82, 2.97, e))
				local a, up, st = sin(e * 15), ease(2.9, 3.17, e), exp((CATCH - e) * 7)
				p.footL = V(
					-0.45 - 2 * lag + 0.15 * st,
					0.15 + 0.45 * pad * max(0, a) + 0.3 * up,
					0.1 + 0.6 * pad * a
				)
				p.footR = V(
					0.55 - 2.3 * lag + 0.5 * st,
					0.1 + 0.45 * pad * max(0, -a) + 0.2 * up,
					0.1 - 0.6 * pad * a
				)
				p.look, p.nod = curve(GLANCE, e), 0.05 - 0.2 * st
			end
			return p
		end,
		view = function(e, h, tug)
			if e > RIP + 0.02 then
				return nil
			end
			local u, v = ease(OFF - 0.1, CATCH + 0.1, e), ease(CATCH + 0.1, RIP, e)
			return view(
				V(
					mix(h.X - 11, -21.2 + 2.6 * v, u),
					mix(DOCK_Y + 2.6, 5.6 - 0.7 * v, u),
					mix(h.Z - 14, -255.6, u)
				),
				V(mix(h.X, -8, u), mix(DOCK_Y + 1.9, 5.3, u), mix(h.Z - 1.9, -253.2, u)),
				mix(50, 44 - 5 * v, u),
				0.04,
				0.04 + 0.2 * tug
			)
		end,
		wood = function(e, h, hit)
			if e > TAUT and e < OFF then
				planks(h, (e < TAUT + 0.18) or (e > TUGS[2] and e < TUGS[2] + 0.18))
			end
			for i, x in { CATCH, SLIPS[1], SLIPS[2], 3.22 } do
				if hit(x) then
					for _ = 1, if i == 2 or i == 3 then 2 else 4 do
						grind(gripAt(e), true, 0)
					end
				end
			end
			if e > CATCH + 0.4 and e < 3.22 and rr() < 0.25 then
				grind(gripAt(e), false, 0)
			end
		end,
	},
	{ -- no warning: arms and rod go first, the body snaps out flat behind, and skips like a stone
		name = "Ripped off at once",
		rip = TAUT + 0.17,
		tugs = { TAUT },
		marks = 0,
		hip = function(e)
			return V(
				0,
				DOCK_Y + 2.3 + 0.5 * ease(TAUT + 0.05, TAUT + 0.17, e),
				-DOCK - PEEK - 1.1 * ease(TAUT + 0.04, TAUT + 0.17, e)
			)
		end,
		pitch = function(e)
			return -0.5 * ease(TAUT + 0.04, TAUT + 0.17, e)
		end,
		yaw = zero,
		fly = { T = 0.62, D = 26, H = 1.1 },
		wet = { T = 1.15, n = 4, H = 3.4 },
		pose = function(p, e)
			return blend(p, P.jerk, ease(TAUT, TAUT + 0.07, e))
		end,
		view = function(e, h, tug)
			if e > WET + 0.1 then
				return nil
			end
			local q = beside(
				h,
				tug,
				15 + 0.1 * (-h.Z - DOCK),
				DOCK_Y + 2.5 - 2 * ease(RIP, WET, e),
				mix(-DOCK - 8, h.Z - 2, ease(RIP + 0.1, WET, e))
			)
			q.to = h + V(0, -0.4, -3.5)
			return q
		end,
		wood = function(_, h, hit)
			if hit(TAUT + 0.1) then
				for _ = 1, 4 do
					planks(h, true)
				end
			end
		end,
	},
	{ -- flat on the chest, down the planks on the belly, over the edge head first
		name = "Belly slide",
		rip = 1.62,
		tugs = { TAUT, 0.85, 1.25 },
		marks = 0,
		hip = function(e)
			local down = TAUT + 0.28
			local hop = if e > down
				then 0.35 * abs(sin((e - down) * 13)) * exp((down - e) * 5)
				else 0
			return V(
				0.25 * sin(e * 9) * ease(0.6, 0.8, e),
				DOCK_Y
					+ mix(2.3, 0.85, ease(TAUT + 0.02, down, e) ^ 2)
					+ hop
					- 0.7 * ease(1.45, 1.62, e),
				-DOCK - curve(BELLY, e)
			)
		end,
		pitch = function(e)
			return -1.5 * ease(TAUT + 0.02, TAUT + 0.28, e) - 0.45 * ease(1.42, 1.62, e)
		end,
		yaw = zero,
		roll = function(e)
			return 0.18 * sin(e * 17) * ease(0.6, 0.7, e)
		end,
		fly = { T = 0.3, D = 8, H = 0.1 },
		wet = { T = 0.8, n = 2, H = 1.2 },
		pose = function(p, e, _, kick)
			p = blend(p, P.jerk, ease(TAUT, TAUT + 0.07, e))
			p = blend(p, P.belly, ease(TAUT + 0.07, TAUT + 0.26, e))
			return flail(
				p,
				ease(TAUT + 0.3, TAUT + 0.4, e) * 1.3,
				if e > TAUT + 0.3 then kick else 0
			)
		end,
		view = function(e, h, tug)
			if e < 0.84 then
				return view(
					V(h.X - 3.4, DOCK_Y + 1.1, h.Z - 9.5),
					V(h.X, DOCK_Y + 1.5, h.Z),
					50,
					0.06,
					0.05 + 0.2 * tug
				)
			end
			return if e < WET + 0.05 then beside(h, tug, 12.5, DOCK_Y + 1.5, -DOCK - 8.5) else nil
		end,
		wood = function(e, h, hit)
			if hit(TAUT + 0.26) then
				for _ = 1, 5 do
					planks(h, true)
				end
			end
			if e > TAUT + 0.26 and e < 1.45 then
				grind(V(h.X - 0.7, DOCK_Y + 0.15, h.Z - 1.5), true)
				grind(V(h.X + 0.7, DOCK_Y + 0.15, h.Z - 0.5), false)
			end
		end,
	},
	{ -- the fish races left, then right, then out: swept across the planks, whipped back, cracked off the end
		name = "Whipped side to side",
		rip = 2.02,
		tugs = { TAUT, 0.98, 1.62 },
		marks = 0,
		side = function(e)
			return 30 * (-ease(TAUT, TAUT + 0.3, e) + 2 * ease(0.86, 1.2, e) - ease(1.5, 1.85, e))
		end,
		near = function(e)
			return -15 * ease(TAUT, TAUT + 0.3, e) * (1 - ease(1.5, 2.1, e))
		end,
		hip = function(e)
			return V(
				curve(WHIP_X, e),
				DOCK_Y + 2.3 + 0.55 * sin(PI * ease(1.0, 1.34, e)) - 0.25 * ease(1.55, 1.7, e),
				-DOCK - curve(WHIP_OUT, e)
			)
		end,
		pitch = function(e)
			return -0.55 * ease(1.62, 1.95, e)
		end,
		yaw = function(e)
			return 1.35 * ease(TAUT + 0.02, TAUT + 0.22, e)
				- 2.65 * ease(0.98, 1.28, e)
				+ 1.3 * ease(1.58, 1.84, e)
		end,
		roll = function(e)
			return 0.5 * sin(PI * ease(0.98, 1.4, e))
		end,
		fly = { T = 0.5, D = 17, H = 0.7 },
		wet = { T = 0.8, n = 2, H = 1.6 },
		pose = function(p, e, tug, kick)
			p = stagger(p, e, tug)
			p = blend(p, P.fall, ease(0.98, 1.14, e) * (1 - ease(1.34, 1.44, e)))
			if e > 1.0 and e < 1.4 then
				p = flail(p, 1.5, kick)
			end
			return blend(p, P.jerk, ease(1.58, 1.68, e))
		end,
		view = function(e, h, tug)
			if e > WET - 0.05 then
				return nil
			end
			local u = ease(1.5, 2.3, e)
			return view(
				V(
					mix(1.2 + h.X * 0.25, 12.5, u),
					DOCK_Y + mix(3.1, 1.4, u),
					mix(-DOCK - 20.5, h.Z - 7, u)
				),
				V(
					mix(h.X * 0.55, h.X, u),
					mix(DOCK_Y + 1.7, h.Y * 0.7 + 1.4, u),
					mix(h.Z, h.Z - 2.5, u)
				),
				mix(39, 50, u),
				0.04 * (if h.X < 0 then -1 else 1) * (1 - u) * min(1, abs(h.X)),
				0.05 + 0.25 * tug
			)
		end,
		wood = function(e, h, hit)
			if e > TAUT and e < 1.0 then
				for _, s in { -0.75, 0.75 } do
					grind(V(h.X - 0.95, DOCK_Y + 0.15, h.Z + s), e < TAUT + 0.3)
				end
			end
			if e > 1.24 and e < 1.6 then
				grind(V(h.X + 0.8, DOCK_Y + 0.15, h.Z), true)
			end
			if hit(1.34) or hit(1.64) then
				for _ = 1, 4 do
					planks(h, true)
				end
			end
		end,
	},
	{ -- the chest is torn forward and the legs have to run to stay under it; the last foot comes down on nothing
		name = "Runs for it",
		rip = 1.6,
		tugs = { TAUT, 0.96 },
		marks = 0,
		hip = function(e)
			local air = max(0, e - 1.46)
			return V(
				0.12 * sin(e * 11) * ease(0.5, 0.7, e),
				DOCK_Y + 2.12 - 0.35 * exp(-(((e - 0.88) / 0.09) ^ 2)) + bob(e) - 17.5 * air * air,
				-DOCK - curve(RUN, e)
			)
		end,
		pitch = function(e)
			return -curve(RUN_TIP, e)
		end,
		yaw = zero,
		roll = function(e)
			return 0.1 * sin(e * 15) * ease(0.5, 0.6, e)
		end,
		fly = { T = 0.44, D = 10, H = 0 },
		wet = { T = 1.0, n = 9, H = 0.5, run = true },
		pose = function(p, e, _, _)
			p = blend(p, P.jerk, ease(TAUT, TAUT + 0.07, e))
			p = table.clone(blend(p, P.sprint, ease(TAUT + 0.08, TAUT + 0.22, e)))
			local brake, tip = exp(-(((e - 0.88) / 0.08) ^ 2)), -curve(RUN_TIP, e)
			local u = ease(TAUT + 0.08, TAUT + 0.2, e)
			p.lean += 0.25 * brake
			p.nod = mix(p.nod, 0.05 - tip + 0.1 * brake, u)
			p.rodE = mix(p.rodE, 0.16 - tip + 0.35 * brake, u)
			return p
		end,
		view = function(e, h, tug)
			if e > SCOOP + 0.05 then
				return nil
			end
			local u, a, w =
				ease(1.3, WET + 0.25, e),
				ease(SCOOP - 0.5, SCOOP + 0.05, e),
				ease(TAUT + 0.16, 1.3, e)
			return view(
				V(
					mix(mix(6.3, 7, w), h.X + 10.5, u),
					mix(DOCK_Y + 1.5, 3, u),
					h.Z - mix(mix(6.4, 7.4, w), 7.5, u)
				),
				V(
					mix(h.X - 0.2, h.X + 1, u),
					mix(DOCK_Y + 2, mix(h.Y * 0.6 + 0.9, 1.6, a), u),
					h.Z - mix(2.2, 1.7, u)
				),
				mix(61, 54, u),
				mix(-0.04, 0.05, u),
				0.04 + 0.2 * tug + (if e > WET then 0.3 * exp((WET - e) * 6) else 0)
			)
		end,
		wood = function(e, h, hit)
			for _, q in FALLS do
				if q.t > 0 and q.t < 1.4 and hit(q.t) then
					grind(V(h.X + q.s * 0.5, DOCK_Y + 0.15, -DOCK - q.d - 0.2), true)
					grind(V(h.X + q.s * 0.5, DOCK_Y + 0.15, -DOCK - q.d - 0.2), true)
				end
			end
			if e > 0.78 and e < 0.98 then
				planks(V(0, 0, -DOCK - curve(RUN, e) - 0.9), true)
			end
		end,
	},
}

local Pulls = {}
Pulls.COUNT = #PULLS
Pulls.LULL = LULL

-- Which way this time, and how big the player is. Returns how long it takes until the ride begins, when the
-- player leaves the dock and when they are on the board.
function Pulls.set(n: number, size: number): (number, number, number)
	now, k = PULLS[n], size
	RIP = now.rip
	WET = RIP + now.fly.T
	SCOOP = WET + now.wet.T
	UP = SCOOP + 0.58
	RIDE = UP + 0.7
	START = now.hip(RIP)
	table.clear(bits)
	return LULL + RIDE, LULL + RIP, LULL + SCOOP
end
-- What is heard on the way and when, in seconds since the fish was at the island (Show's cues).
export type Hit = { at: number, name: string, loud: number }
function Pulls.hits(): { Hit }
	local list: { Hit } = {}
	local function hit(e: number, name: string, loud: number?)
		table.insert(list, { at = LULL + e, name = name, loud = loud or 1 })
	end
	hit(0.5 - LULL, "creak", 0.7)
	hit(1.4 - LULL, "creak")
	hit(TAUT, "taut")
	hit(TAUT + 0.03, "tug")
	for i, x in now.tugs do
		if i > 1 then
			hit(x, "tug", 0.8)
			if x < RIP then
				hit(x, "strain", 0.8)
			end
		end
	end
	if now.post then
		hit(CATCH, "grab")
		hit(CATCH + 0.1, "strain")
		hit(3.17, "grab", 0.6) -- the last finger
	elseif now.name == "Belly slide" then
		hit(TAUT + 0.26, "body-wood")
	elseif now.name == "Whipped side to side" then
		hit(1.34, "body-wood", 0.8)
		hit(1.64, "body-wood", 0.6)
	elseif now.wet.run then
		for _, q in FALLS do
			if q.t > 0 and q.t < 1.4 then
				hit(q.t, "step-wood")
			end
		end
	end
	hit(WET, "water-hit")
	for i = 1, now.wet.n - 1 do
		hit(WET + (SCOOP - WET) * i / now.wet.n, "skip", if now.wet.run then 0.45 else 0.9)
	end
	return list
end
-- Whether heels or a belly drag over the planks at s.
function Pulls.scrapes(s: number): boolean
	local e = s - LULL
	if now.post then
		return e > TAUT and e < OFF
	elseif now.name == "Belly slide" then
		return e > TAUT + 0.26 and e < 1.45
	elseif now.name == "Whipped side to side" then
		return (e > TAUT and e < 1) or (e > 1.24 and e < 1.6)
	end
	return now.wet.run == true and e > 0.78 and e < 0.98
end
function Pulls.tight(s: number): boolean -- the quiet moment is over
	return s > LULL + TAUT
end
function Pulls.name(): string
	return now.name
end

-- ---------- where everything is ----------
-- How far out from the dock the hips are once they have left it: through the air, then slowed by the water
-- and picked up again, so that the ride starts where and as fast as the fight says.
local function far(e: number): number
	local out, goal = -START.Z - DOCK, Fight.RULES.start - DOCK
	local wet = out + min(now.fly.D, (goal - out) * 0.5)
	if e < WET then
		return mix(out, wet, clamp01((e - RIP) / (WET - RIP)) ^ 1.15)
	end
	local long, u = RIDE - WET, clamp01((e - WET) / (RIDE - WET))
	local a, b = 33 * long, 26 * long -- speeds at both ends
	local most = 3 * (goal - wet)
	a, b = min(a, most), min(b, most)
	return (2 * u ^ 3 - 3 * u * u + 1) * wet
		+ (u ^ 3 - 2 * u * u + u) * a
		+ (3 * u * u - 2 * u ^ 3) * goal
		+ (u ^ 3 - u * u) * b
end
local function flat(): number
	return if now.wet.run then -0.35 else -1.45
end
local function tipped(e: number): number
	if e < RIP then
		return now.pitch(e)
	elseif e < SCOOP then
		return mix(now.pitch(RIP), flat(), ease(RIP, RIP + 0.2, e))
			- (if e > WET then 0.12 * sin((e - WET) * 16) else 0)
	end
	local a = e - UP + 0.1
	return (flat() - 0.12 * sin((SCOOP - WET) * 16) * (1 - ease(SCOOP, SCOOP + 0.15, e)))
			* (1 - ease(SCOOP, UP, e))
		+ (if a > 0 then 0.3 * sin(a * 11) * exp(-a * 4.5) * (1 - ease(RIDE - 0.2, RIDE, e)) else 0)
end
-- In the water the player already steers: left and right, as far as the line lets them. Only to be seen and felt,
-- the ride itself starts from the same place.
local SIDE, PUSH = 9, 20 -- studs to a side, studs a second
local side, sideV = 0, 0
function Pulls.steer(s: number, steer: number, dt: number)
	local e = s - LULL
	if e < WET then
		side, sideV = 0, 0
		return
	end
	local want = steer * PUSH * (if side * steer > 0 then 1 - (side / SIDE) ^ 2 else 1)
	sideV += ((if steer == 0 then -side * 0.8 else want) - sideV) * min(1, dt * 8)
	side = math.clamp(side + sideV * dt, -SIDE, SIDE)
end
function Pulls.side(): number
	return side
end

local function hipAt(e: number): Vector3
	if e < RIP then
		local h = now.hip(e)
		-- a taller player's hips are higher while the feet are on the planks
		return if now.post and e > OFF then h else h + V(0, 2.3 * (k - 1) * cos(now.pitch(e)), 0)
	end
	local function low(x: number): number
		local a = tipped(x)
		return 0.14 + 2.3 * k * cos(a) + 0.55 * abs(sin(a))
	end
	local u, v = clamp01((e - RIP) / (WET - RIP)), clamp01((e - WET) / (SCOOP - WET))
	local skip = if e > WET and e < SCOOP
		then now.wet.H * abs(sin(v * PI * now.wet.n)) * (1 - 0.55 * v)
		else 0
	return V(
		START.X * (1 - ease(RIP, UP + 0.2, e)) + (if e > WET then side else 0),
		if e < WET
			then mix(START.Y, low(WET), u * u) + 4 * now.fly.H * u * (1 - u)
			else low(e) + skip,
		-DOCK - far(e)
	)
end
local LULL_OUT = {
	{ 0, 0 },
	{ 0.16, -1.3 },
	{ 0.34, -3.1 },
	{ 0.52, BACK },
	{ 0.95, BACK },
	{ 1.3, mix(BACK, PEEK, 0.55) },
	{ 1.55, PEEK },
	{ 9, PEEK },
}
local function tugAt(e: number): number
	local m = if e > RIP then exp((RIP - e) * 7) else 0
	for _, x in now.tugs do
		if e > x then
			m = max(m, exp((x - e) * 7))
		end
	end
	return m
end

-- cameIn: how far to the side the fish was when it reached the island.
function Pulls.fish(s: number, cameIn: number): Vector3
	local e = s - LULL
	if e < 0 then -- it dives, and comes back under the dock far bigger than it looked
		local home = ease(0, 0.5, s)
		return V(
			mix(mix(cameIn, -9, home), -1, ease(0.6, LULL, s)),
			-1,
			-DOCK - mix(mix(19, 21, home), 9, ease(0.5, LULL, s))
		)
	end
	local a, g = clamp01(e / TAUT), hipAt(e)
	local home = 1 - ease(UP - 0.5, UP + 0.5, e)
	local x = (if e > TAUT then 4.5 * sin((e - TAUT) * 5.5) * home else 0)
		+ mix(-1, 3, a) * home
		+ g.X * 0.8
		+ (if now.side then now.side(e) else 0)
	return V(
		x,
		-1,
		if e < TAUT
			then -DOCK - mix(9, GAP + PEEK, a * a * 0.6 + a * 0.4)
			else g.Z - (if now.near then now.near(e) else 0) - mix(
				GAP,
				AHEAD,
				ease(RIP, UP, e)
			)
	)
end

local function walk(p: Pose, a: number, on: number): Pose
	p = table.clone(p)
	p.footL = V(p.footL.X, max(0, cos(a)) * 0.55 * on, mix(p.footL.Z, sin(a) * 0.8, on))
	p.footR = V(p.footR.X, max(0, -cos(a)) * 0.55 * on, mix(p.footR.Z, -sin(a) * 0.8, on))
	return p
end
local function wayOf(p: Pose): Vector3
	return V(sin(p.rodS) * cos(p.rodE), sin(p.rodE), -cos(p.rodS) * cos(p.rodE))
end
-- The left hand on the rod, or where the pose has it.
local function settle(p: Pose): Vector3
	local way = wayOf(p)
	p.handL = (p.handR - way * 0.62):Lerp(p.handL, p.free)
	return way
end

-- The player: where the feet are and which way they face, the pose with both hands placed, and the way the
-- rod points (from the player). t: the film's clock, for shivers.
function Pulls.player(s: number, t: number): (CFrame, Pose, Vector3)
	local e = s - LULL
	if e < 0 then
		local quake = ease(1.5, 1.95, s)
		local p = blend(P.reel, P.flail, ease(0, 0.2, s))
		p = blend(p, P.save, ease(0.42, 0.62, s))
		p = blend(p, P.creep, ease(0.8, 1.1, s))
		p = blend(p, P.shock, ease(1.62, 1.76, s))
		p = walk(p, s * 17, ease(0.02, 0.1, s) * (1 - ease(0.44, 0.56, s)))
		p = walk(p, s * 10, 0.6 * ease(0.9, 1, s) * (1 - ease(1.45, 1.58, s)))
		p.look = 0.5 * sin((s - 0.9) * 7) * ease(0.9, 1.05, s) * (1 - ease(1.4, 1.55, s))
		p.hip += V(0.05 * quake * sin(t * 57), 0.04 * quake * sin(t * 71), 0)
		if s > 0.45 and s < 0.9 then
			p.handL += V(0, 0.5 * sin(s * 26) * (1 - ease(0.6, 0.9, s)), 0)
		end
		local way = settle(p)
		return CFrame.new(0, DOCK_Y, -DOCK - curve(LULL_OUT, s)) * CFrame.Angles(
			0,
			0,
			0.12 * sin(s * 13) * (1 - ease(0.5, 0.9, s))
		),
			p,
			way
	end
	local h, pitch, tug, kick = hipAt(e), tipped(e), tugAt(e), sin(e * 27)
	local home = ease(UP + 0.1, RIDE - 0.05, e)
	local running = now.wet.run
	local p = now.pose(P.shock, e, tug, kick)
	p = blend(p, if running then P.sprint else P.fly, ease(RIP - 0.02, RIP + 0.18, e))
	if e > RIP and e < SCOOP then
		if running then
			p = racing(
				p,
				if e < WET then 2.4 + (e - RIP) * 24 else (e - WET) * 9 * PI,
				if e < WET then 0.9 else 0.8
			)
			p.nod = if e < WET
				then mix(
					0.5,
					-0.05,
					ease(RIP - 0.02, RIP + 0.08, e) * (1 - ease(WET - 0.14, WET - 0.06, e))
				)
				else 0.4
		else
			p = flail(p, 1, kick)
		end
	end
	if not running then
		p = blend(p, P.kneel, ease(SCOOP, SCOOP + 0.26, e))
	end
	p = blend(
		p,
		P.wild,
		if running then ease(SCOOP + 0.02, SCOOP + 0.24, e) else ease(SCOOP + 0.34, UP, e)
	)
	p = table.clone(blend(p, POSES.ride, ease(UP + 0.15, RIDE - 0.1, e)))
	if e > UP - 0.1 and e < UP + 0.5 then
		p.handL += V(0, 0.5 * sin(e * 24) * (1 - ease(UP, UP + 0.45, e)), 0)
	end
	if e > 0 and e < WET then -- the head is left behind at every jerk
		p.nod += 0.4 * tugAt(e)
	end
	if e > RIP then -- the rod points along the line, not into the water
		p.rodE = mix(
			p.rodE,
			mix(0.08, 0.3, ease(WET - 0.1, WET, e)) - pitch,
			ease(RIP, RIP + 0.1, e) * (1 - ease(UP - 0.2, UP + 0.1, e))
		)
	end
	local way = settle(p)
	local yaw = if e < RIP then now.yaw(e) else now.yaw(RIP) * (1 - ease(RIP, RIP + 0.22, e))
	local roll = if now.roll then now.roll(min(e, RIP)) * (1 - ease(RIP, RIP + 0.22, e)) else 0
	if e > WET then
		roll -= 0.35 * sideV / PUSH
		yaw -= 0.3 * sideV / PUSH
	end
	if e > RIP and e < UP then
		roll += 0.22 * sin((e - RIP) * 9) * (1 - ease(UP - 0.15, UP, e))
	elseif e > UP then
		roll += 0.14 * sin((e - UP) * 10) * exp((UP - e) * 4) * (1 - home)
	end
	local me = CFrame.new(h)
		* CFrame.fromEulerAnglesYXZ(pitch, yaw, roll)
		* CFrame.new(0, -2.3 * k, 0)
	if now.post and e > OFF - 0.1 and e < RIP + 0.05 then -- one hand on the post, the other out along the line
		local gone = 1 - ease(RIP, RIP + 0.05, e)
		p.handL = p.handL:Lerp(
			me:PointToObjectSpace(gripAt(min(e, RIP))) / k,
			ease(OFF - 0.1, CATCH - 0.02, e) * gone
		)
		local u = ease(OFF + 0.08, CATCH, e) * gone
		local goal = Pulls.fish(s, 0)
		local shoulder = me * (V(1.2, 4.02, 0) * k)
		local d = (V(goal.X, 1.5, goal.Z) - shoulder).Unit
		p.handR = p.handR:Lerp(me:PointToObjectSpace(shoulder + d * 1.9 * k) / k, u)
		way = way:Lerp(me:VectorToObjectSpace((d + V(0, 0.28, 0)).Unit), u).Unit
	elseif running and e > TAUT + 0.05 and e < 1.58 then
		local u = ease(TAUT + 0.05, TAUT + 0.14, e)
		p.footL = p.footL:Lerp(me:PointToObjectSpace(footAt(e, -1)) / k, u)
		p.footR = p.footR:Lerp(me:PointToObjectSpace(footAt(e, 1)) / k, u)
	end
	p.free = 1 -- both hands are placed
	return me, p, way
end

-- The board lies in the water off the dock; the player is dragged onto it.
function Pulls.board(s: number, t: number): CFrame
	local e = s - LULL
	local on = ease(SCOOP - 0.05, SCOOP + 0.08, e)
	local wait, h = hipAt(SCOOP), hipAt(e)
	local home = ease(UP + 0.1, RIDE - 0.05, e)
	local at = if e < SCOOP
		then V(wait.X, 0.12 + 0.08 * sin(t * 2.2), wait.Z)
		else V(h.X, 0.14, h.Z)
	return CFrame.new(at)
		* CFrame.fromEulerAnglesYXZ(
			0.30 * on * (1 - ease(UP, UP + 0.4, e)) + 0.05 * sin(home * PI),
			0.5 * (1 - on) - 0.3 * on * sideV / PUSH,
			-0.35 * on * sideV / PUSH
		)
end

-- The line and the rod: how far it bends, how the line hangs, how red it is, how thick, and how it shivers.
function Pulls.line(s: number, t: number): (number, number, number, number, number)
	local e = s - LULL
	if e < 0 then
		local quake = ease(1.5, 1.95, s)
		return max(0.02, 0.05 + 0.25 * exp(-s * 5) * cos(s * 30) + 0.06 * quake * sin(t * 50)),
			4.5 * (1 - 0.4 * quake),
			0,
			1,
			0
	end
	local home = ease(UP + 0.1, RIDE - 0.05, e)
	local tug = tugAt(e)
	if e < TAUT then
		return 0.08, 2.7 * (1 - e / TAUT), 0, 1.2, 0
	end
	return mix(clamp01(0.86 + 0.14 * tug + 0.05 * sin(t * 47)), 0.61, home),
		0.375 * home,
		(0.62 + 0.38 * tug) * (1 - ease(WET, UP + 0.2, e)),
		mix(1.7, 1, home),
		if e < RIP then sin(t * 70) * 0.12 else 0
end

-- The camera: in front while it is quiet, one shot of its own for each way, then along the water and round
-- behind the player into the ride, without a cut.
local shot: { at: number, view: View, h: Vector3 }? = nil -- a pull's own last shot
function Pulls.view(s: number): View
	local e = s - LULL
	if e < 0 then
		shot = nil
		local d, quake = curve(LULL_OUT, s), ease(1.5, 1.95, s)
		local n = ease(1.1, LULL, s)
		return view(
			V(mix(-8.5, -5.6, n), DOCK_Y + mix(3.6, 2.6, n), -DOCK - mix(11.5, 10, n)),
			V(0.3, DOCK_Y + mix(2.6, 2.3, n), -DOCK - d * 0.75),
			mix(44, 40, ease(0, 0.9, s)),
			0.03,
			0.03 + 0.16 * quake + 0.15 * exp(-s * 6)
		)
	end
	local tug = tugAt(e)
	if e < TAUT + 0.16 then
		return view(
			V(4.4, DOCK_Y + 5.6, -DOCK - PEEK + 10),
			V(0.6, DOCK_Y + 1.4, -DOCK - 12),
			54 - 6 * ease(TAUT, TAUT + 0.1, e),
			0,
			0.06 + 0.3 * tug
		)
	end
	local h = hipAt(e) - (if e > WET then V(0.6 * side, 0, 0) else Vector3.zero) -- the camera follows only partly
	local own = now.view(e, h, tug)
	if own then
		shot = { at = e, view = own, h = h }
		return own
	end
	local u, sd = ease(SCOOP + 0.05, RIDE, e), if now.left then -1 else 1
	local f = if now.left then ease(RIP, RIP + 0.22, e) else 1
	local from = Num.orbit(
		V(h.X + 10.5 * sd, mix(4.9, 3, f), h.Z - mix(4, 7.5, f)),
		V(9.5, 7.6, h.Z + 15.5),
		V(h.X, 0, h.Z),
		u
	)
	local to = V(
		h.X + sd,
		mix(h.Y + 0.6, 1.6 + 0.6 * ease(SCOOP, UP, e), ease(RIP + 0.1, WET + 0.1, e)),
		h.Z - 1.5
	):Lerp(V(-1.5, 2.6, h.Z - 17), u * u)
	local q = view(
		from,
		to,
		mix(52, 66, u),
		0.05 * sd * (1 - u),
		(
			0.03
			+ (if e > WET then 0.4 * exp((WET - e) * 6) else 0)
			+ (if e > SCOOP then 0.25 * exp((SCOOP - e) * 7) else 0)
		)
				* (1 - u)
			+ 0.018 * u
	)
	-- in the water there is no cut: the last shot glides into this one (Kiel, 2027-01-01)
	local a = shot
	if a and e < a.at + 0.55 then
		local g, move = ease(a.at, a.at + 0.55, e), h - a.h
		q.from = Num.orbit(a.view.from + move, q.from, V(h.X, 0, h.Z), g)
		q.to = (a.view.to + move):Lerp(q.to, g)
		q.fov, q.tilt = mix(a.view.fov, q.fov, g), mix(a.view.tilt, q.tilt, g)
	end
	return q
end

-- ---------- the dock that gives ----------
-- Posts and planks are one mesh, so the whole end of the dock moves with the post, on this screen only.
local dock: { [BasePart]: CFrame } = {}
local function dockBack()
	for part, home in dock do
		part.CFrame = home
	end
	table.clear(dock)
end
local function giveDock(e: number)
	if not now.post or e < CATCH or e > RIP + 1.3 then
		if next(dock) then
			dockBack()
		end
		return
	end
	if not next(dock) then
		local map = workspace:FindFirstChild("Map")
		local mid = (Stage.frame * CFrame.new(0, 0, -DOCK + 18)).Position
		for _, p in if map then map:GetDescendants() else {} do
			if p:IsA("MeshPart") and (p.Name == "Dock_W" or p.Name == "Outline") then
				local d = p.Position - mid
				if V(d.X, 0, d.Z).Magnitude < 9 and p.Size.Z > 30 and p.Size.Z < 45 then
					dock[p] = p.CFrame
				end
			end
		end
	end
	local give = Stage.frame:VectorToWorldSpace(V(0, 0, -2.1 * postLean(e)))
	for part, home in dock do
		part.CFrame = home + give
	end
end

-- ---------- chips, dust, drops, scrapes ----------
local CHIPS, DUST = 90, 44
local WOODS = { "f0b35c", "b5652b", "6b3a1e", "ffd08a" }
local chips: { BasePart }, dust: { BasePart }, scrapes: { BasePart } = {}, {}, {}
local built: Folder? = nil
function Pulls.build()
	local f = Stage.folder()
	if built == f then
		return
	end
	built = f
	chips, dust, scrapes = {}, {}, {}
	for i = 1, CHIPS do
		chips[i] = Stage.part({
			Name = "Chip",
			Size = V(0.16, 0.07, 0.5),
			Color = Color3.fromHex(WOODS[i % 4 + 1]),
		})
	end
	for i = 1, DUST do
		local s = 0.7 + 1.3 * (i - 1) / DUST
		dust[i] = Stage.part({
			Name = "Dust",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * s,
			Color = Color3.fromHex("e3c08f"),
			Transparency = 0.55,
		})
	end
	for i = 1, 2 do
		scrapes[i] = Stage.part({
			Name = "Scrape",
			Size = V(0.4, 0.03, 1),
			Color = Color3.fromHex("3d1d0c"),
			Transparency = 0.4,
		})
	end
end

-- before, s: the last frame's moment and this one. dt: film seconds in between.
function Pulls.effects(before: number, s: number, dt: number, cameIn: number)
	local e, was = s - LULL, before - LULL
	local function hit(x: number): boolean
		return was < x and e >= x and e - was < 0.3
	end
	giveDock(e)
	local p = Pulls.fish(s, cameIn)
	if dt > 0 and e - was < 0.3 then
		if e < 0 then
			if s > 1.5 then
				for _ = 1, 2 do
					drop(
						V(p.X + 8 * (rr() - 0.5), 0.1, p.Z + 8 * (rr() - 0.5)),
						V(0, 4 + 6 * rr(), 0),
						0.1 + 0.3 * rr(),
						0.5
					)
				end
			end
		elseif e < RIDE then
			local h = hipAt(e)
			local each = min(1, dt * 30) -- the film threw a handful every thirtieth of a second
			for _ = 1, 7 do
				if rr() < each then
					local w = rr() * 2 * PI
					drop(
						V(p.X + cos(w) * 2.6, 0.1, p.Z + sin(w) * 2.6),
						V(cos(w) * 7 * rr(), 8 + 15 * rr(), sin(w) * 7 * rr() - 8),
						0.2 + 0.8 * rr() ^ 3,
						0.6 + 0.5 * rr()
					)
				end
			end
			if hit(TAUT) then -- the line whips out of the water
				local g = V(0.5, DOCK_Y + 3, h.Z - 7)
				for _ = 1, 60 do
					drop(
						g:Lerp(V(p.X, 0.2, p.Z), 0.1 + 0.9 * rr()),
						V(6 * (rr() - 0.5), 5 + 7 * rr(), 6 * (rr() - 0.5)),
						0.08 + 0.16 * rr(),
						0.7
					)
				end
				burst(p, 2.4, 70)
			end
			for i, x in now.tugs do
				if i > 1 and hit(x) then
					burst(p, 1.8, 50)
				end
			end
			if rr() < each * 1.5 then
				now.wood(e, h, hit)
			else -- one-off hits are never left out
				now.wood(-1, h, hit)
			end
			if hit(WET) then
				burst(h, 2.3, 110)
			end
			for i = 1, now.wet.n - 1 do
				if hit(WET + (SCOOP - WET) * i / now.wet.n) then
					burst(h, 1.5, if now.wet.run then 24 else 55)
				end
			end
			if hit(SCOOP) then
				burst(h, 1.9, 90)
			end
			if e > WET then -- white water off the board
				for _ = 1, if e < UP then 12 else 7 do
					if rr() < each then
						local sd = if rr() < 0.5 then -1 else 1
						drop(
							V(h.X + sd * 0.6, 0.1, h.Z - 1.5 * rr()),
							V(sd * (4 + 10 * rr()), 4 + 11 * rr(), -14 + 8 * rr()),
							0.12 + 0.5 * rr() ^ 2,
							0.5 + 0.3 * rr()
						)
					end
				end
			end
		end
	end
	if e > TAUT then
		for i, x in { TAUT, WET, SCOOP } do
			local at = if i == 1 then Pulls.fish(LULL + TAUT, cameIn) else hipAt(x)
			for _, o in { 0, 0.12 } do
				local a = e - x - o
				if a > 0 and a < 1 and not Sea.ready then -- the real sea has foam there
					ring(at, 2 + a * 13, 0.85 * (1 - a))
				end
			end
		end
	end

	local c, d = 0, 0
	for i = #bits, 1, -1 do
		local q = bits[i]
		q.a += dt
		if q.a > q.life or q.p.Y < -1 then
			bits[i] = bits[#bits]
			bits[#bits] = nil
			continue
		end
		if q.kind ~= 2 then
			q.v -= V(0, 30 * dt, 0)
		end
		q.p += q.v * dt
		local u = q.a / q.life
		if q.kind == 0 then
			puff(q.p.X, q.p.Y, q.p.Z, q.s * min(1, q.a * 14 + 0.3) * (1 - 0.8 * u))
		elseif q.kind == 1 and c < #chips then
			c += 1
			Stage.move(
				chips[c],
				CFrame.new(q.p) * CFrame.Angles(q.w.X * q.a * 2, q.w.Y, q.w.Z * q.a * 2)
			)
		elseif q.kind == 2 and d < #dust then
			-- small ones first, swapped for larger ones as the cloud grows
			d += 1
			Stage.move(dust[d], CFrame.new(q.p))
		end
	end
	for i = c + 1, #chips do
		Stage.hide(chips[i])
	end
	for i = d + 1, #dust do
		Stage.hide(dust[i])
	end
	local a0 = V(0, 0, -DOCK - PEEK - 0.95)
	local a1 = if now.marks > 0 and e > TAUT
		then now.hip(min(e, now.marks)) + V(0, 0, -0.95)
		else a0
	local way = V(a1.X - a0.X, 0, a1.Z - a0.Z)
	for i, m in scrapes do
		if way.Magnitude > 0.2 and e < RIDE then
			local x = if i == 1 then -0.75 else 0.75
			local mid = V((a0.X + a1.X) / 2 + x, DOCK_Y + 0.06, (a0.Z + a1.Z) / 2)
			Stage.scale(m, V(0.4, 0.03, way.Magnitude))
			Stage.move(m, CFrame.lookAt(mid, mid + way))
		else
			Stage.hide(m)
		end
	end
end

-- Chips and dust out of sight.
function Pulls.clear()
	dockBack()
	table.clear(bits)
	for _, list in { chips, dust, scrapes } do
		for _, p in list do
			Stage.hide(p)
		end
	end
end

return Pulls
