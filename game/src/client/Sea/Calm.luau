--!strict
--!native
-- The sea of the whole game: SeaShape.height on a grid that goes along with the camera, fine close by and
-- coarse far out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SeaShape = require(ReplicatedStorage.Shared.SeaShape)
local Pictures = require(script.Parent.Pictures)
local Sheet = require(script.Parent.Sheet)

-- studs between points at the camera, how fast that grows, how far
-- (all is plain haze from 1600 on: Sky)
local FINE, GROW, REACH = 7, 1.17, 1850
if Pictures.light then
	FINE, GROW = 13, 1.34
end
local SNAP = 20 -- the grid moves in steps, or the water would seem to crawl

local create = vector.create
local sin, cos, sqrt, max, floor = math.sin, math.cos, math.sqrt, math.max, math.floor

local line: { number } = { 0 }
do
	local x, step = 0, FINE
	while x < REACH do
		x += step
		step *= GROW
		table.insert(line, x)
		table.insert(line, 1, -x)
	end
end
local N = #line

-- Beyond the haze the sheet is one flat colour: there it is raised to the camera's height, so that its edge
-- lies on the horizon from anywhere and never shows.
-- Ahead the grid leans over, so that its fine middle columns run out below the sun: the sun's path is narrow.
local lean: { number } = {}
for j = 1, N do
	lean[j] = 0.62 * math.clamp(-line[j], 0, 700)
end
local rim: { number } = table.create(N * N, 0)
-- From high places (the lookout) the haze is complete (1600 studs: Sky) well below the horizon, and a plain strip would
-- lie between the water and the sky. So from there the water rises earlier, still beyond all the islands.
local rise: { number } = table.create(N * N, 0)
for j = 1, N do
	for i = 1, N do
		local n = (j - 1) * N + i
		local away = sqrt((line[i] + lean[j]) ^ 2 + line[j] ^ 2)
		rim[n] = SeaShape.ease(1600, 1850, away)
		rise[n] = (1 - rim[n]) * SeaShape.ease(900, 1600, away)
	end
end

local Calm = {}

-- Foam lace lies close by, most of it left of the dock as in the film; far out only the ripples are left.
local function ease(a: number, b: number, x: number): number
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
local sheet = Sheet.new(N, N, function(j, i)
	local x, z = (line[i] + line[i + 1] + lean[j] + lean[j + 1]) / 2, (line[j] + line[j + 1]) / 2
	local away = sqrt(x * x + z * z)
	local clean = Pictures.sunny(x, z) or Pictures.far(away)
	if clean then
		return clean
	end
	-- From the dock nobody sees what is behind the camera. The scenes that look back at the dock do: white water there
	local back = ease(0, 30, z)
	local bare = max(ease(60, 200, away), 0.6 * ease(-45, 40, x) * (1 - back))
	local step = floor(Pictures.CLEAN * bare + 0.5)
	return if step < 1 then "0" else string.sub(Pictures.GREENS, step, step)
end)
Calm.sheet = sheet
do
	local first, last = 1, N
	while line[first] < -170 do
		first += 1
	end
	while line[last] > 170 do
		last -= 1
	end
	sheet:near(first, last, first, last, if Pictures.light then N // 2 + 1 else nil)
	sheet.slow = true
end

local NAVY, GREEN = create(0.045, 0.085, 0.20), create(0.05, 0.46, 0.45)
local C, S = { {}, {}, {}, {} } :: { { number } }, { {}, {}, {}, {} } :: { { number } } -- each train, by column
local midX, midZ = 0, 0

-- eye: the camera in the lane's space
function Calm.fill(eye: Vector3, t: number, all: boolean)
	local cx, cz = floor(eye.X / SNAP + 0.5) * SNAP, floor(eye.Z / SNAP + 0.5) * SNAP
	all = all or cx ~= midX or cz ~= midZ
	midX, midZ = cx, cz
	local ahead = Sheet.ahead
	sheet:begin(all, if ahead > 0.85 then 2 elseif ahead < -0.85 then 1 else 0)
	local T = SeaShape.TRAINS
	local T1, T2, T3, T4 = T[1], T[2], T[3], T[4]
	for a, q in T do
		local c, s = C[a], S[a]
		for i = 1, N do
			local p = q.kx * (cx + line[i])
			c[i], s[i] = cos(p), sin(p)
		end
	end
	local c1, c2, c3, c4, s1, s2, s3, s4 = C[1], C[2], C[3], C[4], S[1], S[2], S[3], S[4]
	local a1, a2, a3, a4, b1, b2, b3, b4 = T1.a, T2.a, T3.a, T4.a, T1.b, T2.b, T3.b, T4.b
	local flat = b1 + b2 + b3 + b4
	local shelter, shore = SeaShape.shelter, SeaShape.shore
	local at, uv, base = sheet.at, sheet.uv, sheet.base
	local tile, wrap = Sheet.TILE, Sheet.WRAP
	-- the ripples drift slowly with the long swell
	local u0 = (cx - floor(cx / wrap) * wrap - (t * 2.2 - Sheet.drift) % wrap) / tile
	local v0 = (cz - floor(cz / wrap) * wrap + (t * 0.7) % wrap) / tile
	local height = max(0, eye.Y)
	local high = height * SeaShape.ease(25, 45, height) -- never in a ride: the wave's sheet does not do this
	for j = 1, N do
		local first, last = sheet:range(j)
		if last == 0 then
			continue
		end
		local z, over = cz + line[j], lean[j]
		local p = T1.kx * over + T1.kz * z - T1.w * t + T1.ph
		local r1, i1 = cos(p), sin(p)
		p = T2.kx * over + T2.kz * z - T2.w * t + T2.ph
		local r2, i2 = cos(p), sin(p)
		p = T3.kx * over + T3.kz * z - T3.w * t + T3.ph
		local r3, i3 = cos(p), sin(p)
		p = T4.kx * over + T4.kz * z - T4.w * t + T4.ph
		local r4, i4 = cos(p), sin(p)
		local v = v0 + line[j] / tile
		for i = first, last do
			local n = (j - 1) * N + i
			local out = line[i] + over
			local x = cx + out
			local w1, w2 = c1[i] * r1 - s1[i] * i1, c2[i] * r2 - s2[i] * i2
			local w3, w4 = c3[i] * r3 - s3[i] * i3, c4[i] * r4 - s4[i] * i4
			local y = w1 * (a1 + 2 * b1 * w1)
				+ w2 * (a2 + 2 * b2 * w2)
				+ w3 * (a3 + 2 * b3 * w3)
				+ w4 * (a4 + 2 * b4 * w4)
				- flat
			local r = sqrt(x * x + z * z)
			if r < 700 then
				y *= shelter(r)
				if r > 235 then
					local far = 1 / max(r, 1)
					local crest = shore(r, x * far, z * far, t)
					y += crest
					-- light shines through the top of the small waves
					local thin = if crest > 0.8 then (crest - 0.8) * 0.4 else 0
					base[n] = NAVY + (GREEN - NAVY) * thin
				else
					base[n] = NAVY
				end
			else
				base[n] = NAVY
			end
			at[n] = create(out, y + rim[n] * height + rise[n] * high, line[j])
			uv[n] = Vector2.new(u0 + out / tile, v)
		end
	end
	sheet:light(create(eye.X - cx, eye.Y, eye.Z - cz))
end

function Calm.build(folder: Instance)
	sheet:build(folder, "Sea")
end

function Calm.step(lane: CFrame, eye: Vector3, t: number, all: boolean)
	Calm.fill(eye, t, all)
	sheet:send(lane * CFrame.new(midX, 0, midZ))
end

function Calm.free()
	sheet:free()
end

return Calm
