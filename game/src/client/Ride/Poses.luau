--!strict
-- Every pose of a catch, from tools/mockup/ride/film.js. What the numbers mean: see Doll.

local Doll = require(script.Parent.Doll)

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- stylua: ignore
local POSES: { [string]: Doll.Pose } = {
	wait = { hip = v(0, 2.32, 0), lean = 0, side = 0, twist = -0.12, look = 0, nod = 0, handR = v(0.75, 2.75, -1.35), handL = v(0, 0, 0), free = 0, footL = v(-0.52, 0, -0.1), footR = v(0.55, 0, 0.25), rodE = 0.75, rodS = -0.05, toes = 0 },
	wind = { hip = v(0.1, 2.2, 0.15), lean = 0.22, side = -0.05, twist = -0.55, look = 0, nod = 0.12, handR = v(1.25, 4.35, 0.35), handL = v(0, 0, 0), free = 0, footL = v(-0.55, 0, -0.7), footR = v(0.6, 0, 0.7), rodE = 2.35, rodS = 0.1, toes = 0 },
	aim = { hip = v(0.15, 1.92, 0.5), lean = 0.30, side = -0.08, twist = -0.85, look = 0, nod = 0.08, handR = v(1.35, 4.15, 1.0), handL = v(-0.75, 4.0, -1.75), free = 1, footL = v(-0.55, 0, -0.95), footR = v(0.7, 0, 1.05), rodE = 2.2, rodS = 0.35, toes = 0 },
	step = { hip = v(0.05, 2.05, -0.2), lean = 0.28, side = -0.05, twist = -0.65, look = 0, nod = 0.05, handR = v(1.2, 4.8, 0.55), handL = v(-1.5, 3.2, -0.9), free = 1, footL = v(-0.55, 0.35, -1.35), footR = v(0.6, 0, 0.95), rodE = 2.6, rodS = 0.1, toes = 0 },
	whip = { hip = v(0, 1.72, -0.65), lean = -0.55, side = 0, twist = 0.45, look = 0, nod = 0.3, handR = v(0.5, 3.3, -2.4), handL = v(-1.7, 2.3, 0.9), free = 1, footL = v(-0.55, 0, -1.35), footR = v(0.6, 0.35, 1.05), rodE = 0.12, rodS = 0, toes = 0 },
	slack = { hip = v(0, 1.95, 0.75), lean = 0.42, side = 0, twist = 0, look = 0, nod = -0.1, handR = v(0.6, 3.2, -1.0), handL = v(-1.7, 3.0, -0.2), free = 1, footL = v(-0.6, 0, 0.1), footR = v(0.6, 0, 1.2), rodE = 1.15, rodS = 0, toes = 0 },
	peer = { hip = v(0, 2.2, -0.15), lean = -0.12, side = 0, twist = -0.1, look = 0, nod = 0.05, handR = v(0.75, 2.75, -1.35), handL = v(-0.45, 4.95, -1.15), free = 1, footL = v(-0.55, 0, -0.45), footR = v(0.55, 0, 0.3), rodE = 0.8, rodS = 0.1, toes = 0 },
	flinch = { hip = v(0, 1.5, 0.55), lean = 0.3, side = 0.05, twist = -0.2, look = 0, nod = -0.1, handR = v(0.9, 3.2, -0.7), handL = v(-1.0, 3.7, -1.1), free = 1, footL = v(-0.6, 0, -0.3), footR = v(0.6, 0, 0.9), rodE = 1.2, rodS = 0.1, toes = 0 },
	tug = { hip = v(0, 1.75, -0.45), lean = -0.6, side = 0, twist = 0.1, look = 0, nod = 0.45, handR = v(0.45, 2.4, -2.5), handL = v(0, 0, 0), free = 0, footL = v(-0.6, 0, -0.7), footR = v(0.6, 0, 0.6), rodE = 0.05, rodS = 0, toes = 0 },
	cast = { hip = v(0, 2.15, -0.25), lean = -0.32, side = 0, twist = 0.3, look = 0, nod = 0.1, handR = v(0.55, 3.15, -2.05), handL = v(0, 0, 0), free = 0, footL = v(-0.55, 0, -0.8), footR = v(0.6, 0, 0.75), rodE = 0.22, rodS = 0, toes = 0 },
	yank = { hip = v(0, 1.75, 0.55), lean = 0.5, side = 0, twist = 0, look = 0, nod = -0.05, handR = v(0.35, 2.6, -1.25), handL = v(0, 0, 0), free = 0, footL = v(-0.6, 0, -0.95), footR = v(0.6, 0, -0.7), rodE = 0.95, rodS = 0, toes = 0 },
	hop = { hip = v(0, 2.35, 0), lean = -0.05, side = 0, twist = 0, look = 0, nod = 0.1, handR = v(0.7, 3.6, -1.5), handL = v(-2.0, 4.0, 0.1), free = 1, footL = v(-0.45, 0.95, -0.75), footR = v(0.5, 0.45, 0.7), rodE = 0.35, rodS = 0, toes = 0 },
	coil = { hip = v(0, 1.25, 0.35), lean = -0.45, side = 0, twist = 0, look = 0, nod = 0.35, handR = v(0.6, 2.2, -1.5), handL = v(-1.5, 1.4, 0.9), free = 1, footL = v(-0.6, 0, -0.55), footR = v(0.6, 0, 0.55), rodE = 0.5, rodS = 0, toes = 0 },
	tuck = { hip = v(0, 2.3, 0), lean = -0.55, side = 0, twist = 0, look = 0, nod = -0.1, handR = v(0.75, 2.9, -1.35), handL = v(-0.7, 1.9, -1.0), free = 1, footL = v(-0.45, 1.15, -0.75), footR = v(0.45, 1.15, -0.55), rodE = 0.5, rodS = 0, toes = 0 },
	open = { hip = v(0, 2.35, 0), lean = 0.1, side = 0, twist = 0.5, look = 0, nod = -0.25, handR = v(1.5, 4.0, -0.7), handL = v(-2.0, 3.8, 0.2), free = 1, footL = v(-0.1, 0.22, 1.05), footR = v(0.1, 0.22, -0.95), rodE = 1.0, rodS = 0.3, toes = 0.9 },
	slam = { hip = v(0.05, 1.05, 0.1), lean = -0.35, side = 0, twist = 0.65, look = 0, nod = 0.3, handR = v(1.2, 2.3, -1.2), handL = v(-1.7, 2.6, 0.8), free = 1, footL = v(-0.1, 0.22, 1.15), footR = v(0.1, 0.22, -1.05), rodE = 0.35, rodS = 0.15, toes = 0.9 },
	ride = { hip = v(0.05, 2.05, 0.1), lean = -0.12, side = 0, twist = 0.72, look = 0, nod = 0.05, handR = v(0.75, 3.1, -1.75), handL = v(-1.75, 3.5, 0.5), free = 1, footL = v(-0.1, 0.22, 0.95), footR = v(0.1, 0.22, -0.85), rodE = 0.7, rodS = 0.05, toes = 0.9 },
	grab = { hip = v(0.05, 1.42, 0.05), lean = -0.25, side = 0, twist = 0.7, look = 0.1, nod = 0.15, handR = v(1.35, 3.3, -0.75), handL = v(-0.75, 0.55, -0.35), free = 1, footL = v(-0.1, 0.22, 1.05), footR = v(0.1, 0.22, -0.95), rodE = 0.9, rodS = 0.5, toes = 0.9 },
	star = { hip = v(0.05, 1.95, 0), lean = 0.1, side = 0, twist = 0.4, look = 0, nod = 0.1, handR = v(1.6, 4.1, -0.6), handL = v(-1.9, 4.2, 0.3), free = 1, footL = v(-0.1, 0.22, 1.05), footR = v(0.1, 0.22, -0.95), rodE = 1.0, rodS = 0.4, toes = 0.9 },
	haul = { hip = v(0.05, 1.6, 0.5), lean = 0.55, side = 0, twist = 0.3, look = 0, nod = 0.1, handR = v(0.55, 3.2, -0.75), handL = v(0, 0, 0), free = 0, footL = v(-0.1, 0.22, 1.05), footR = v(0.1, 0.22, -0.95), rodE = 1.25, rodS = 0, toes = 0.9 },
	heave = { hip = v(0.05, 1.32, 1.0), lean = 0.95, side = -0.08, twist = 0.22, look = 0, nod = 0.3, handR = v(0.6, 3.0, 0.15), handL = v(0, 0, 0), free = 0, footL = v(-0.1, 0.22, 1.05), footR = v(0.1, 0.22, -0.95), rodE = 1.55, rodS = 0, toes = 0.9 },
	rest = { hip = v(0.05, 1.95, 0.05), lean = -0.12, side = 0, twist = 0.35, look = 0, nod = -0.32, handR = v(0.7, 2.7, -1.4), handL = v(0, 0, 0), free = 0, footL = v(-0.1, 0.22, 1.0), footR = v(0.1, 0.22, -0.9), rodE = 0.35, rodS = 0, toes = 0.9 },
	lurch = { hip = v(0.05, 1.45, -0.75), lean = -0.95, side = 0, twist = 0.15, look = 0, nod = 0.75, handR = v(0.45, 1.9, -2.6), handL = v(0, 0, 0), free = 0, footL = v(-0.1, 0.22, 1.15), footR = v(0.1, 0.22, -1.05), rodE = -0.12, rodS = 0, toes = 0.9 },
	brace = { hip = v(0.05, 1.15, 0.25), lean = 0.1, side = 0, twist = 0.2, look = 0, nod = -0.2, handR = v(1.7, 2.4, -0.7), handL = v(-1.8, 2.6, -0.3), free = 1, footL = v(-0.35, 0.22, 1.2), footR = v(0.35, 0.22, -1.1), rodE = 0.7, rodS = 0.5, toes = 0.9 },
	thrown = { hip = v(0, 2.1, 0.1), lean = 0.35, side = 0.1, twist = 0, look = 0, nod = 0.45, handR = v(2.0, 4.4, 0.2), handL = v(-2.0, 4.6, 0.1), free = 1, footL = v(-0.8, 0.5, -0.3), footR = v(0.8, 0.35, 0.2), rodE = 1.2, rodS = 0.5, toes = 0 },
	awe = { hip = v(0, 2.1, 0.1), lean = 0.22, side = 0, twist = 0, look = 0, nod = 0.5, handR = v(1.6, 2.0, -0.2), handL = v(-1.6, 2.0, -0.2), free = 1, footL = v(-0.6, 0.22, 0.1), footR = v(0.6, 0.22, 0.1), rodE = 1.2, rodS = 0.5, toes = 0 },
	reach = { hip = v(0, 1.7, 0.1), lean = 0.12, side = 0, twist = 0, look = 0, nod = 0.55, handR = v(1.2, 4.6, -0.5), handL = v(-1.2, 4.6, -0.5), free = 1, footL = v(-0.75, 0.22, 0.1), footR = v(0.75, 0.22, 0.1), rodE = 1.2, rodS = 0.5, toes = 0 },
	crush = { hip = v(0, 0.95, 0.1), lean = -0.12, side = 0, twist = 0, look = 0, nod = -0.05, handR = v(1.25, 3.35, -0.35), handL = v(-1.25, 3.35, -0.35), free = 1, footL = v(-0.95, 0.22, 0.1), footR = v(0.95, 0.22, 0.1), rodE = 1.2, rodS = 0.5, toes = 0 },
	hoist = { hip = v(0, 2.05, 0), lean = 0.10, side = 0, twist = 0, look = 0, nod = 0.22, handR = v(1.35, 5.0, -0.35), handL = v(-1.35, 5.0, -0.35), free = 1, footL = v(-0.62, 0.22, 0.1), footR = v(0.62, 0.22, 0.1), rodE = 1.3, rodS = 0.3, toes = 0 },
	cheer = { hip = v(0.05, 2.15, 0.05), lean = 0.15, side = 0, twist = 0.15, look = 0, nod = 0.3, handR = v(1.2, 4.75, -0.4), handL = v(-1.35, 4.85, -0.2), free = 1, footL = v(-0.1, 0.22, 1.0), footR = v(0.1, 0.22, -0.9), rodE = 1.3, rodS = 0.3, toes = 0.9 },
}

return POSES
